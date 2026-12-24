-- Le planeur (docs/design/fossil.md) : quand il peut s'ouvrir, comment il avance, et où l'on a le droit de se poser. Calcul pur, le même pour le client de
-- son joueur, qui le fait voler, et pour le serveur, qui juge (server/Glider). Réglages dans Balance.glide.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Fields = require(Shared:WaitForChild("Fields"))
local Layout = require(Shared:WaitForChild("Layout"))
local Sky = require(Shared:WaitForChild("Sky"))

local settings = Balance.glide

local Glide = {
	-- Étiquette des murs invisibles qui s'ouvrent pendant un vol (Layout.WALLS, `glide`, et un bloc de la ville)
	TAG = "GlideWall",
}

-- Le vide compte jusqu'à tant de studs devant : au bord de la colline, un mur invisible retient encore le joueur
local AHEAD = 14
-- On n'y mène pas : on descend au fond de la mer par sa vanne
local NEVER = { deep = true, [Sky.ID] = true }
-- Les deux seuls endroits de la carte, toits compris, d'où un joueur tombé du ciel ne sortirait pas à pied (tests/specs/GliderWorld) : la cour derrière les
-- ateliers, et le pied de la colline, derrière ses immeubles
local PITS = {
	{ minX = -14, maxX = 26, minZ = 134, maxZ = 150 },
	{ minX = 191, maxX = 250, minZ = -88, maxZ = -47 },
}
-- Le nuage repose un joueur sur une page, à tant de studs de son bord
local INSET = 4

-- Cette méthode permet de savoir si le planeur peut s'ouvrir : `feet`, hauteur des pieds, est loin au-dessus du sol, sous le joueur ou devant lui
-- (`dirX`, `dirZ`, de longueur 1). `slack` : studs pardonnés, au serveur qui voit le joueur en retard. Jamais dans le ciel : trop de vent.
function Glide.canOpen(x: number, z: number, feet: number, dirX: number, dirZ: number, slack: number?): boolean
	if Sky.covers(x, z) then
		return false
	end
	local need = settings.height - (slack or 0)
	for step = 0, AHEAD, 2 do
		local ground = Layout.groundAt(x + dirX * step, z + dirZ * step)
		if ground > feet + 1 then
			-- Une falaise devant : au-delà, ce n'est plus son vide
			return false
		elseif feet - ground > need then
			return true
		end
	end
	return false
end

-- Cette méthode permet de tourner un cap vers là où le joueur se dirige, sans à-coup ; sans direction (`wishX`, `wishZ` à zéro), il file droit.
function Glide.steer(dirX: number, dirZ: number, wishX: number, wishZ: number, dt: number): (number, number)
	if wishX * wishX + wishZ * wishZ < 0.01 then
		return dirX, dirZ
	end
	local gap = math.atan2(dirX * wishZ - dirZ * wishX, dirX * wishX + dirZ * wishZ)
	local turn = math.clamp(gap, -settings.turn * dt, settings.turn * dt)
	local cos, sin = math.cos(turn), math.sin(turn)
	return dirX * cos - dirZ * sin, dirX * sin + dirZ * cos
end

-- Cette méthode permet de connaître la vitesse à l'horizontale, `age` secondes après l'ouverture : de celle qu'il avait (`from`) à celle du planeur.
function Glide.speedAt(age: number, from: number): number
	local part = math.clamp(age / settings.launch, 0, 1)
	return from + (settings.speed - from) * part
end

-- Cette méthode permet de savoir si un joueur a le droit de se poser en (x, z) : une zone ouverte, là où l'on marche. Ni la rivière, ni le ravin, ni le
-- bassin, ni les deux trous de PITS, d'où l'on ne ressortirait pas à pied.
function Glide.canLand(open: { [string]: boolean }, x: number, z: number): boolean
	local zone = Layout.zoneAt(x, z)
	if not zone then
		-- Entre deux zones : le pont et les rampes seulement
		local bridge = Layout.BRIDGE
		local isOnBridge = math.abs(x - bridge.x) <= bridge.halfWidth and math.abs(z - bridge.z) <= bridge.reach
		return isOnBridge or Layout.hasFloor(x, z)
	elseif NEVER[zone] or not open[zone] then
		return false
	elseif zone == "docks" and not Layout.onQuay(x, z) and not Layout.hasFloor(x, z) then
		return false
	end
	for _, pit in PITS do
		if x >= pit.minX and x <= pit.maxX and z >= pit.minZ and z <= pit.maxZ then
			return false
		end
	end
	return true
end

-- Cette méthode permet de savoir si un joueur en vol est là où il n'a pas le droit d'être : au-dessus d'une zone fermée, du fond de la mer, ou hors du monde.
function Glide.isForbidden(open: { [string]: boolean }, x: number, z: number): boolean
	local edge = Layout.EDGE
	if x < edge.minX or x > edge.maxX or z < edge.minZ or z > edge.maxZ then
		return true
	end
	local zone = Layout.zoneAt(x, z)
	return zone ~= nil and (NEVER[zone] == true or not open[zone])
end

-- Cette méthode permet de savoir si un joueur est à pied là où l'on ne marche jamais (la rivière, le ravin…) : un vol l'y a laissé. Une zone fermée ou le fond
-- de la mer ne regardent pas le planeur.
function Glide.isLost(open: { [string]: boolean }, x: number, z: number): boolean
	local zone = Layout.zoneAt(x, z)
	return (zone == nil or not NEVER[zone] and open[zone] == true) and not Glide.canLand(open, x, z)
end

-- Cette méthode permet de trouver où le nuage repose un joueur tombé là où l'on ne marche pas : au plus près, sur une page d'une zone ouverte. Rien de
-- solide ne traîne jamais sur une page.
function Glide.refuge(open: { [string]: boolean }, x: number, z: number): (number, number)
	local bestX, bestZ, bestGap = 0, 0, math.huge
	for _, field in Fields.LIST do
		local zone = field.zone or "downtown"
		if open[zone] and not NEVER[zone] then
			local reachX, reachZ = field.halfX - INSET, field.halfZ - INSET
			local nearX = math.clamp(x, field.x - reachX, field.x + reachX)
			local nearZ = math.clamp(z, field.z - reachZ, field.z + reachZ)
			local gap = (nearX - x) ^ 2 + (nearZ - z) ^ 2
			if gap < bestGap then
				bestX, bestZ, bestGap = nearX, nearZ, gap
			end
		end
	end
	return bestX, bestZ
end

return table.freeze(Glide)
