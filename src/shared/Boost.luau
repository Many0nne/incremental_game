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

-- Cette méthode permet de mesurer la place libre devant un point avant le bord de la carte ou la rivière.
local function room(x: number, z: number, dirX: number, dirZ: number): number
	local edge, river = Layout.EDGE, Layout.RIVER
	-- La rivière coupe la carte en deux : on reste sur la rive d'où l'on part
	local north = z > river.z
	local minZ = if north then river.z + river.halfWidth else edge.minZ
	local maxZ = if north then edge.maxZ else river.z - river.halfWidth
	local free = math.huge
	if math.abs(dirX) > 1e-6 then
		free = math.min(free, ((if dirX > 0 then edge.maxX else edge.minX) - x) / dirX)
	end
	if math.abs(dirZ) > 1e-6 then
		free = math.min(free, ((if dirZ > 0 then maxZ else minZ) - z) / dirZ)
	end
	return math.max(free - settings.margin, 0)
end

-- Cette méthode permet de calculer le saut d'un décor franchi dans le sens `side` : vitesse de départ (studs/s), durée du
-- vol et point de chute. La hauteur est toujours la même ; la longueur se réduit quand la place manque.
function Boost.launch(spot, side: number)
	local dirX, dirZ = axis(spot)
	dirX, dirZ = dirX * side, dirZ * side
	local up = math.sqrt(2 * settings.gravity * settings.height)
	local seconds = 2 * up / settings.gravity
	local fromX, fromZ = Boost.origin(spot)
	local distance = math.min(settings.distance, room(fromX, fromZ, dirX, dirZ))
	local speed = distance / seconds
	return {
		x = dirX * speed,
		y = up,
		z = dirZ * speed,
		speed = speed,
		seconds = seconds,
		landX = fromX + dirX * distance,
		landZ = fromZ + dirZ * distance,
	}
end

return table.freeze(Boost)
