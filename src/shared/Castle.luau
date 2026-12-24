-- Le château du ciel, en volume (docs/design/ciel.md, partie 2) : la place de ses murs, de sa façade et de ses tours, et quand chacun s'efface pour ne jamais
-- cacher le joueur. Les gradins et les escaliers viennent de shared/Sky. Calcul pur, testé hors Roblox : le serveur en tire ce qui arrête
-- (World/Islands), l'écran ce qu'on voit (client/CastleView).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sky = require(Shared:WaitForChild("Sky"))

export type Box = { minX: number, maxX: number, minY: number, maxY: number, minZ: number, maxZ: number }
-- `storey` : l'étage dont la couleur est la sienne ; `side` : -1 à gauche, 1 à droite, 0 au milieu
export type Piece = { id: string, kind: string, storey: number, side: number, box: Box }

local COUNT = 6
local HALF = Sky.gradin(0).halfX
local SOUTH = Sky.gradin(0).z + Sky.gradin(0).halfZ
local NORTH = Sky.gradin(COUNT).z - Sky.gradin(COUNT).halfZ
-- Épaisseur des murs, et leur haut au-dessus du gradin qu'ils bordent
local THICK, TALL = 2, 16
-- La façade : sa hauteur, puis sa porte (demi-largeur, hauteur)
local FRONT, DOOR, LINTEL = 24, 9, 14
-- Tours : rayon, et ce dont elles dépassent la façade, ou le mur du fond
local TOWER, ABOVE = 6, 14
-- Ce qui arrête monte bien plus haut que ce qu'on voit : du haut d'un escalier, on sauterait par-dessus le mur
local STOP = 40

local Castle = {
	COUNT = COUNT,
	-- Étages toujours en volume, même blancs ; au-dessus, un simple trait, jusqu'à ce que vienne leur tour
	VOLUME = 3,
	SOUTH = SOUTH,
	NORTH = NORTH,
	-- Nom de chaque salle, écrit sur sa marche
	NAMES = { "Hangar", "Treasure Room", "Cloud Room", "Bedroom", "Observatory", "Rooftop" },
	TINTS = {
		Color3.fromRGB(255, 138, 31),
		Color3.fromRGB(255, 214, 10),
		Color3.fromRGB(255, 94, 174),
		Color3.fromRGB(143, 91, 255),
		Color3.fromRGB(48, 128, 255),
		Color3.fromRGB(255, 77, 94),
	},
	FRONT = FRONT,
	DOOR = DOOR,
	LINTEL = LINTEL,
	TOWER = TOWER,
}

-- Cette méthode permet de décrire une boîte par ses bords.
local function box(minX: number, maxX: number, minY: number, maxY: number, minZ: number, maxZ: number): Box
	return { minX = minX, maxX = maxX, minY = minY, maxY = maxY, minZ = minZ, maxZ = maxZ }
end

-- Tout ce qui se dresse, chacun s'effaçant pour lui-même
Castle.PIECES = {} :: { Piece }
Castle.BY_ID = {} :: { [string]: Piece }

-- Cette méthode permet d'inscrire une pièce du château.
local function add(id: string, kind: string, storey: number, side: number, own: Box)
	local piece = { id = id, kind = kind, storey = storey, side = side, box = own }
	table.insert(Castle.PIECES, piece)
	Castle.BY_ID[id] = piece
end

add("front", "front", 1, 0, box(-HALF - THICK, HALF + THICK, Sky.Y, Sky.Y + FRONT, SOUTH, SOUTH + THICK))
add("back", "back", COUNT, 0, box(-HALF - THICK, HALF + THICK, Sky.Y, Sky.gradin(COUNT).y + TALL, NORTH - THICK, NORTH))
for _, side in { -1, 1 } do
	local x = side * (HALF + THICK + TOWER * 0.4)
	for _, corner in
		{ { "front", 1, SOUTH + THICK, Sky.Y + FRONT }, { "back", COUNT, NORTH, Sky.gradin(COUNT).y + TALL } }
	do
		local z, top = corner[3] :: number, corner[4] :: number
		add(
			`{corner[1]}Tower{side}`,
			"tower",
			corner[2] :: number,
			side,
			box(x - TOWER, x + TOWER, Sky.Y, top + ABOVE, z - TOWER, z + TOWER)
		)
	end
	for storey = 0, COUNT do
		local ground = Sky.gradin(storey)
		local near = if side < 0 then -HALF - THICK else HALF
		-- Le vestibule est à tous : ses murs prennent la couleur du premier étage
		add(
			`wall{storey}{side}`,
			"wall",
			math.max(storey, 1),
			side,
			box(near, near + THICK, Sky.Y, ground.y + TALL, ground.z - ground.halfZ, ground.z + ground.halfZ)
		)
	end
end
for storey = 1, COUNT do
	local ground, stair = Sky.gradin(storey), Sky.CASTLE[storey]
	add(
		`step{storey}`,
		"step",
		storey,
		0,
		box(-HALF, HALF, Sky.Y, ground.y, ground.z - ground.halfZ, ground.z + ground.halfZ)
	)
	add(
		`stair{storey}`,
		"stair",
		storey,
		math.sign(stair.x),
		box(
			stair.x - stair.halfX,
			stair.x + stair.halfX,
			Sky.gradin(storey - 1).y,
			ground.y,
			stair.z - stair.halfZ,
			stair.z + stair.halfZ
		)
	)
	-- Ce qui meuble la salle : contre un mur de côté, à l'opposé de l'arrivée, jamais au milieu
	local far = -math.sign(stair.x)
	local south = ground.z + ground.halfZ
	add(
		`goods{storey}`,
		"goods",
		storey,
		far,
		box(far * 33 - 7, far * 33 + 7, ground.y, ground.y + 9, south - 13, south - 2)
	)
end

-- Cette méthode permet de lister ce qui arrête le joueur, en plus des gradins et des escaliers : murs, façade percée de sa porte, tours.
function Castle.solids(): { Box }
	local list = {}
	for _, piece in Castle.PIECES do
		local own = piece.box
		if piece.kind == "front" then
			table.insert(list, box(own.minX, -DOOR, own.minY, own.maxY + STOP, own.minZ, own.maxZ))
			table.insert(list, box(DOOR, own.maxX, own.minY, own.maxY + STOP, own.minZ, own.maxZ))
			table.insert(list, box(-DOOR, DOOR, own.minY + LINTEL, own.maxY + STOP, own.minZ, own.maxZ))
		elseif piece.kind == "wall" or piece.kind == "back" or piece.kind == "tower" then
			table.insert(list, box(own.minX, own.maxX, own.minY, own.maxY + STOP, own.minZ, own.maxZ))
		end
	end
	return list
end

-- Cette méthode permet de savoir si le segment de `a` à `b` traverse une boîte, agrandie de `grow`.
function Castle.cuts(own: Box, a: Vector3, b: Vector3, grow: number): boolean
	local first, last = 0, 1
	for _, axis in
		{ { a.X, b.X, own.minX, own.maxX }, { a.Y, b.Y, own.minY, own.maxY }, { a.Z, b.Z, own.minZ, own.maxZ } }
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

-- Du milieu du corps à la tête, puis aux pieds ; effacée, une pièce attend que la vue passe à un stud d'elle
local HEAD, FEET, CLEAR = 2, 2.5, 1
-- La façade part dès qu'il est à tant de studs de la porte, pour ne pas le cacher le temps du fondu
local EARLY = 5
-- Un sol à moins de tant de studs au-dessus de ses pieds est encore le sien : il le porte
local SOLE = 0.8

-- Cette méthode permet de savoir si une marche porte le joueur, ou est plus basse que lui : elle arrête alors la caméra au lieu de s'effacer.
function Castle.isUnder(piece: Piece, body: Vector3): boolean
	return piece.kind == "step" and piece.box.maxY <= body.Y - 3 + SOLE
end

-- Cette méthode permet de décider si une pièce s'efface pour ce joueur ; `eye` : la caméra, `body` : le milieu de son corps, `wasAway` : elle l'est déjà.
function Castle.isAway(piece: Piece, eye: Vector3, body: Vector3, wasAway: boolean): boolean
	local own = piece.box
	if Castle.isUnder(piece, body) then
		return false
	end
	if piece.kind == "stair" then
		-- Il est dessus : c'est son sol
		if body.X > own.minX - 1 and body.X < own.maxX + 1 and body.Z > own.minZ - 1 and body.Z < own.maxZ + 1 then
			return false
		end
	elseif
		piece.kind == "front"
		and body.Z > NORTH
		and (body.Z < SOUTH and math.abs(body.X) < HALF or body.Z < own.maxZ + EARLY and math.abs(body.X) < DOOR)
	then
		-- Entré, la caméra dehors : la salle se voit tout entière, pas seulement lui
		if eye.Z > SOUTH - (if wasAway then CLEAR else 0) and eye.Y < own.maxY + 20 then
			return true
		end
	end
	local grow = if wasAway then CLEAR else 0
	return Castle.cuts(own, eye, body + Vector3.new(0, HEAD, 0), grow)
		or Castle.cuts(own, eye, body - Vector3.new(0, FEET, 0), grow)
end

-- Cette méthode permet de savoir comment se montre un étage : "real" (peint), "paper" (blanc, en volume) ou "line" (au trait seulement).
function Castle.look(storey: number, floors: number): string
	if storey <= floors then
		return "real"
	end
	return if storey <= math.max(Castle.VOLUME, floors + 1) then "paper" else "line"
end

-- Largeur que prend l'encre qui reste à verser, au milieu de son panneau : la troupe n'y grimpe pas
local SIGN_X, SIGN_HALF = 21, 11

-- Cette méthode permet de situer le milieu de ce qui est écrit sur la marche d'un étage : à l'opposé de son escalier.
function Castle.signX(storey: number): number
	return -math.sign(Sky.CASTLE[storey].x) * SIGN_X
end

-- Cette méthode permet de placer le n-ième des `count` gribouillis qui grimpent à la marche d'un étage : tout du long, sauf devant ce qui y est écrit.
function Castle.perch(storey: number, index: number, count: number): number
	local sign = Castle.signX(storey)
	local from, to = -HALF + 3, HALF - 3
	local free = to - from - SIGN_HALF * 2
	local x = from + free * (index - 0.5) / math.max(count, 1)
	return if x > sign - SIGN_HALF then x + SIGN_HALF * 2 else x
end

return table.freeze(Castle)
