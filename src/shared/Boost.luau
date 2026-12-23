-- Élan des décors coloriés : franchir le fond d'une rampe lance le joueur en l'air, dans son axe ; entrer dans la gueule du
-- panier le recrache vers la page. Calculs purs, les mêmes pour le client, qui fait sauter son personnage, et pour le serveur,
-- qui vérifie qu'il y est bien passé.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Layout = require(Shared:WaitForChild("Layout"))

local settings = Balance.boost

local Boost = {}

-- Cette méthode permet de connaître l'axe de traversée d'une rampe : la direction de sa façade.
local function axis(spot): (number, number)
	local angle = math.rad(spot.turn)
	return math.sin(angle), math.cos(angle)
end

-- Cette méthode permet de savoir si un pas de (x0, z0) à (x1, z1) franchit le milieu d'une rampe, entre ses deux tours.
-- Renvoie 1 vers sa façade, -1 vers son dos, ou nil. Un pas trop long est une téléportation, pas une traversée.
function Boost.crosses(spot, x0: number, z0: number, x1: number, z1: number): number?
	if (x1 - x0) ^ 2 + (z1 - z0) ^ 2 > settings.longestStep ^ 2 then
		return nil
	end
	local dirX, dirZ = axis(spot)
	local before = (x0 - spot.x) * dirX + (z0 - spot.z) * dirZ
	local after = (x1 - spot.x) * dirX + (z1 - spot.z) * dirZ
	if (before < 0) == (after < 0) then
		return nil
	end
	local t = before / (before - after)
	local x, z = x0 + (x1 - x0) * t - spot.x, z0 + (z1 - z0) * t - spot.z
	if math.abs(x * dirZ - z * dirX) > settings.halfWidth * spot.scale then
		return nil
	end
	return if after > before then 1 else -1
end

-- Cette méthode permet de situer le point d'où part le saut : le milieu d'une rampe, ou la gueule du panier.
function Boost.origin(spot): (number, number)
	if spot.kind ~= "hoop" then
		return spot.x, spot.z
	end
	local dirX, dirZ = axis(spot)
	local mouth = settings.mouth
	-- La droite de la façade est à un quart de tour de son axe
	return spot.x + (dirX * mouth.z + dirZ * mouth.x) * spot.scale,
		spot.z + (dirZ * mouth.z - dirX * mouth.x) * spot.scale
end

-- Cette méthode permet de savoir si un pas de (x0, z0) à (x1, z1) déclenche l'élan d'un décor colorié : 1 vers sa façade, -1 vers
-- son dos, ou nil. Le panier ne recrache que vers la page, et il faut d'abord être sorti de sa gueule.
function Boost.enters(spot, x0: number, z0: number, x1: number, z1: number): number?
	if spot.kind == "ramp" then
		return Boost.crosses(spot, x0, z0, x1, z1)
	elseif spot.kind ~= "hoop" or (x1 - x0) ^ 2 + (z1 - z0) ^ 2 > settings.longestStep ^ 2 then
		return nil
	end
	local x, z = Boost.origin(spot)
	local reach = (settings.mouth.radius * spot.scale) ^ 2
	local isIn, wasIn = (x1 - x) ^ 2 + (z1 - z) ^ 2 <= reach, (x0 - x) ^ 2 + (z0 - z) ^ 2 <= reach
	return if isIn and not wasIn then 1 else nil
end

-- Cette méthode permet de mesurer la place libre devant un point avant le bord de sa zone (rivière, falaise, bassin du quai) : un saut
-- ordinaire n'en sort jamais.
local function room(x: number, z: number, dirX: number, dirZ: number): number
	local land = Layout.ZONES[Layout.zoneAt(x, z) or ""] or Layout.EDGE
	local free = math.huge
	if math.abs(dirX) > 1e-6 then
		free = math.min(free, ((if dirX > 0 then land.maxX else land.minX) - x) / dirX)
	end
	if math.abs(dirZ) > 1e-6 then
		free = math.min(free, ((if dirZ > 0 then land.maxZ else land.shore or land.minZ) - z) / dirZ)
	end
	return math.max(free - settings.margin, 0)
end

-- Cette méthode permet de savoir si un décor franchi dans le sens `side` lance par-dessus la rivière ; renvoie son `leap`. `open` : les
-- zones ouvertes du joueur (Zones) ; tant que celle où il retomberait est fermée, il reste de son côté. Absent : toutes ouvertes.
function Boost.leap(spot, side: number, open: { [string]: boolean }?)
	local leap = spot.leap
	if not leap or side ~= (leap.side or 1) or (open and not open[leap.to]) then
		return nil
	end
	return leap
end

-- Cette méthode permet de calculer le saut d'un décor franchi dans le sens `side` : vitesse de départ (studs/s), durée du
-- vol et point de chute. La hauteur est toujours la même, sauf pour un décor à `leap` ; la longueur se réduit quand la place manque.
-- `open` : voir Boost.leap ; `fromX`, `fromZ` : d'où il part vraiment. Un grand saut vise toujours le même point de chute.
function Boost.launch(spot, side: number, open: { [string]: boolean }?, fromX: number?, fromZ: number?)
	local dirX, dirZ = axis(spot)
	dirX, dirZ = dirX * side, dirZ * side
	local leap = Boost.leap(spot, side, open)
	local up = math.sqrt(2 * settings.gravity * (if leap then leap.height else settings.height))
	local seconds = 2 * up / settings.gravity
	local originX, originZ = Boost.origin(spot)
	local distance = if leap then leap.distance else math.min(settings.distance, room(originX, originZ, dirX, dirZ))
	local landX, landZ = originX + dirX * distance, originZ + dirZ * distance
	local speedX, speedZ = dirX * distance / seconds, dirZ * distance / seconds
	if leap and fromX and fromZ then
		speedX, speedZ = (landX - fromX) / seconds, (landZ - fromZ) / seconds
	end
	return {
		x = speedX,
		y = up,
		z = speedZ,
		speed = math.sqrt(speedX * speedX + speedZ * speedZ),
		seconds = seconds,
		landX = landX,
		landZ = landZ,
	}
end

-- Cette méthode permet de trouver un lance-pierres par son nom ; nil s'il n'existe pas.
function Boost.sling(id: any)
	for _, sling in Layout.SLINGS do
		if sling.id == id then
			return sling
		end
	end
	return nil
end

-- Cette méthode permet de calculer le vol d'un lance-pierres pour un joueur en (x, z) : mêmes champs que `launch`. Il retombe toujours au même
-- endroit ; sans `land`, devant l'atelier du joueur (`workshop`).
function Boost.fling(sling, workshop: number?, x: number, z: number)
	local shop = Layout.workshop(workshop)
	local landX = if sling.land then sling.land.x else shop.x
	local landZ = if sling.land then sling.land.z else shop.spawn
	local seconds = settings.slingSeconds
	local climb = Layout.groundAt(landX, landZ) - Layout.groundAt(x, z)
	local speedX, speedZ = (landX - x) / seconds, (landZ - z) / seconds
	return {
		x = speedX,
		y = climb / seconds + settings.gravity * seconds / 2,
		z = speedZ,
		speed = math.sqrt(speedX * speedX + speedZ * speedZ),
		seconds = seconds,
		landX = landX,
		landZ = landZ,
	}
end

return table.freeze(Boost)
