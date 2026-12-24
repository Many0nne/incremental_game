-- Quand le toit et la façade d'une boutique doivent s'effacer pour un joueur : il est dedans, sa caméra y est, ou la boîte du toit passe entre les deux.
-- Calcul pur, testé hors Roblox, dans le repère de la boutique (Shelves.frame) : +Z vers la rue. Bâti par Scenes.roof et Scenes.shop, effacé par
-- client/RoofView. Toute boutique a sa boîte ici : sans elle, le client s'arrête.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local Shelves = require(Shared:WaitForChild("Shelves"))

local SLUICE = Layout.SLUICE

local Roofs = {
	-- Étiquette du modèle qui s'efface, et l'attribut qui dit sa boutique
	TAG = "Roof",
	SHOP = "Shop",
	-- Tout ce qui s'efface tient dans cette boîte : demi-largeur, bas et haut, fond et devant. `door` : on est « dedans » dès cette distance du milieu ;
	-- plus tôt à l'Art Shop, ouvert sur toute sa façade
	BOX = {
		art = { wide = 14.4, low = 9, top = 20.6, back = -12.6, front = 15.4, door = 12 },
		prize = { wide = 14.2, low = 10.6, top = 23.5, back = -12.4, front = 10.8, door = 10.8 },
		fossil = { wide = 15, low = 9.6, top = 21.2, back = -12.2, front = 10.6, door = 10.8 },
		wreck = { wide = 14.6, low = 9.6, top = 21.2, back = -12.6, front = 10.8, door = 10.8 },
	},
}

-- Une fois effacé, il attend qu'on soit sorti de tant de studs, de face puis de côté, et que la vue passe à un stud de lui : pas de clignotement au seuil
local OUT, ASIDE, CLEAR = 3, 1.5, 1

-- Cette méthode permet de savoir si le segment de `a` à `b` traverse la boîte, agrandie de `grow`.
local function crosses(box, a: Vector3, b: Vector3, grow: number): boolean
	local first, last = 0, 1
	for _, axis in
		{
			{ a.X, b.X, -box.wide, box.wide },
			{ a.Y, b.Y, box.low, box.top },
			{ a.Z, b.Z, box.back, box.front },
		}
	do
		local start, way, low, high = axis[1], axis[2] - axis[1], axis[3] - grow, axis[4] + grow
		if math.abs(way) < 1e-6 then
			if start < low or start > high then
				return false
			end
		else
			local one, two = (low - start) / way, (high - start) / way
			first, last = math.max(first, math.min(one, two)), math.min(last, math.max(one, two))
		end
	end
	return first <= last
end

-- Le barrage du quai, vu du fond de la mer : un pan de chaque côté de la passe, du pied au haut des contreforts, des renforts côté mer au seuil côté quai.
-- `back` dépasse le pied plein : une caméra que Roblox y a arrêtée est dedans, et l'efface aussi.
local DAMS = {}
for _, span in { { Layout.QUAY.minX, SLUICE.x - 7 }, { SLUICE.x + 7, Layout.QUAY.maxX } } do
	table.insert(DAMS, {
		middle = (span[1] + span[2]) / 2,
		wide = (span[2] - span[1]) / 2,
		low = -12.5,
		top = SLUICE.y + 1.3,
		back = SLUICE.z - 5.6,
		front = SLUICE.z + 5.6,
	})
end
-- Le joueur est côté mer dès tant de studs derrière le milieu du barrage ; effacé, il attend qu'il soit remonté plus près
local SEAWARD, RETURNED = 3, 1

-- Cette méthode permet de décider si le barrage s'efface : le joueur est au fond, et le mur passe entre lui et sa caméra, placée plus au sud.
function Roofs.isDamAway(eye: Vector3, body: Vector3, wasAway: boolean): boolean
	-- Du quai, de la jetée, ou en regardant le barrage depuis la fosse : il reste plein
	if body.Z > SLUICE.z - (if wasAway then RETURNED else SEAWARD) or eye.Z <= body.Z then
		return false
	end
	local grow = if wasAway then CLEAR else 0
	for _, box in DAMS do
		local shift = Vector3.new(box.middle, 0, 0)
		local from, at = eye - shift, body - shift
		if
			crosses(box, from, at + Vector3.new(0, 2, 0), grow)
			or crosses(box, from, at - Vector3.new(0, 2.5, 0), grow)
		then
			return true
		end
	end
	return false
end

-- Cette méthode permet de savoir si un point, dans le repère de la boutique, est dans la salle ou sur son seuil.
local function isIn(box, at: Vector3, aside: number, out: number): boolean
	local room = Shelves.ROOM
	return math.abs(at.X) <= room.halfX + aside and at.Z >= -room.halfZ - 0.5 and at.Z <= box.door + out
end

-- Cette méthode permet de décider si le toit de `shop` s'efface ; `eye` : la caméra, `body` : le milieu du joueur, `wasAway` : il l'est déjà.
function Roofs.isAway(shop: string, eye: Vector3, body: Vector3, wasAway: boolean): boolean
	local box = (Roofs.BOX :: any)[shop]
	local inverse = Shelves.frame(shop):Inverse()
	local from, at = inverse * eye, inverse * body
	if at.Y < box.top and isIn(box, at, if wasAway then ASIDE else 0, if wasAway then OUT else 0) then
		return true
	end
	-- La caméra d'une étagère : elle est sous le toit, même quand le joueur est resté sur le seuil
	if from.Y < box.low and from.Y > 0 and isIn(box, from, 0, 0) then
		return true
	end
	-- Sa tête, puis ses pieds
	local grow = if wasAway then CLEAR else 0
	return crosses(box, from, at + Vector3.new(0, 2, 0), grow) or crosses(box, from, at - Vector3.new(0, 2.5, 0), grow)
end

return table.freeze(Roofs)
