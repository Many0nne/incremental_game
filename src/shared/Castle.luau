-- Le château du ciel, en volume (docs/design/ciel.md, partie 2) : la place de ses murs, de sa façade et de ses tours, et quand chacun s'efface pour ne jamais
-- cacher le joueur. Les gradins et les escaliers viennent de shared/Sky. Calcul pur, testé hors Roblox : le serveur en tire ce qui arrête
-- (World/Islands), l'écran ce qu'on voit (client/CastleView).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CloudShop = require(Shared:WaitForChild("CloudShop"))
local Sky = require(Shared:WaitForChild("Sky"))

export type Box = { minX: number, maxX: number, minY: number, maxY: number, minZ: number, maxZ: number }
-- `storey` : l'étage dont la couleur est la sienne ; `side` : -1 à gauche, 1 à droite, 0 au milieu ; `slant` : d'une pièce de biais, sa boîte au
-- plus juste, avant de tourner de `turn` degrés autour de (`x`, `z`) ; `box` n'en est que la place
export type Slant = { box: Box, turn: number, x: number, z: number }
export type Piece = { id: string, kind: string, storey: number, side: number, box: Box, slant: Slant? }

local COUNT = 6
local HALF = Sky.gradin(0).halfX
local SOUTH = Sky.gradin(0).z + Sky.gradin(0).halfZ
local NORTH = Sky.gradin(COUNT).z - Sky.gradin(COUNT).halfZ
-- Épaisseur des murs, et leur haut au-dessus du gradin qu'ils bordent
local THICK, TALL = 2, 16
-- La façade : sa hauteur, puis sa porte (demi-largeur, hauteur). Grande ouverte : de la cour, on voit la marche en cours, sa couleur, et celles d'au-dessus
local FRONT, DOOR, LINTEL = 26, 27, 22.5
-- Tours : rayon, et ce dont elles dépassent la façade, ou le mur du fond
local TOWER, ABOVE = 6, 14
-- Ce qui arrête monte bien plus haut que ce qu'on voit : du haut d'un escalier, on sauterait par-dessus le mur
local STOP = 40

local Castle = {
	COUNT = COUNT,
	SOUTH = SOUTH,
	NORTH = NORTH,
	-- Nom de chaque salle, écrit sur sa marche
	NAMES = { "Hangar", "Treasure Room", "Cloud Room", "Bedroom", "Observatory", "Rooftop" },
	TINTS = {
		Color3.fromRGB(255, 138, 31),
		Color3.fromRGB(255, 172, 0),
		Color3.fromRGB(255, 94, 174),
		Color3.fromRGB(143, 91, 255),
		Color3.fromRGB(48, 128, 255),
		Color3.fromRGB(255, 77, 94),
	},
	FRONT = FRONT,
	DOOR = DOOR,
	LINTEL = LINTEL,
	TOWER = TOWER,
	-- Le dessin de chaque marche : son image (« _trait », « _rempli »), et sa moitié, en pixels. Il se répète `TIMES` fois sur la largeur
	WALLS = {
		{ image = "chateau/marches_hangar_tresor", rect = { 0, 4, 1024, 439 } },
		{ image = "chateau/marches_hangar_tresor", rect = { 0, 452, 1024, 439 } },
		{ image = "chateau/marches_nuages_chambre", rect = { 0, 4, 1024, 439 } },
		{ image = "chateau/marches_nuages_chambre", rect = { 0, 452, 1024, 439 } },
		{ image = "chateau/marches_observatoire_terrasse", rect = { 0, 4, 1024, 439 } },
		{ image = "chateau/marches_observatoire_terrasse", rect = { 0, 452, 1024, 439 } },
	},
	TIMES = 3,
	-- Les morceaux de son visage dans `chateau/visage` ; `size` en studs, `x` : écart au milieu de la façade, `y` : leur haut au-dessus du sol. Dessinés pour
	-- la gauche, retournés à droite. Il dort ; tout peint, il ouvre les yeux
	FACE = {
		asleep = { rect = { 0, 0, 400, 397 }, size = { 10.6, 10.5 }, x = 33.3, y = 25 },
		awake = { rect = { 400, 0, 400, 397 }, size = { 10.6, 10.5 }, x = 33.3, y = 25 },
		cheek = { rect = { 800, 0, 224, 210 }, size = { 6, 5.6 }, x = 33.3, y = 13.4 },
		asleepTeeth = { rect = { 0, 404, 1024, 76 }, size = { 54, 4 }, x = 0, y = LINTEL },
		awakeTeeth = { rect = { 0, 488, 1024, 76 }, size = { 54, 4 }, x = 0, y = LINTEL },
	},
	-- Le toit de chaque tour : taille, et son pied sous le haut de sa pièce ; le fût dépasse à peine dedans
	ROOF = { width = 18, tall = 20.8, under = 8, sunk = 1.5 },
	-- Le bonnet de nuit, sur sa tour : taille, écart au milieu, pied au-dessus du sol de l'île ; et la fenêtre ronde : hauteur, rayon
	HAT = { width = 46, tall = 35.5, x = 2.5, y = 104, window = 98, radius = 4 },
	-- Ce qui meuble chaque salle : son image, et sa largeur. Au hangar, c'est Loopy et l'avion qu'elle porte ; la terrasse a sa page
	GOODS = {
		[2] = { image = "chateau/meuble_or", width = 14 },
		[3] = { image = "chateau/meuble_etal", width = 14 },
		[4] = { image = "chateau/meuble_lit", width = 14 },
		[5] = { image = "chateau/meuble_longuevue", width = 9 },
	},
	-- La plaque d'un étage peint, au bord de sa marche : taille, et son milieu au-dessus du bord. Pas sur le mur : trois dessins sur six n'ont aucun vide assez
	-- large, et le texte y passait sur les yeux d'un coffre. Basse : le joueur se voit par-dessus
	PLATE = { wide = 10.5, tall = 3.2, up = 2.1 },
	-- Le lit : on y rebondit, assez haut pour l'étagère au-dessus. `halfX`, `halfZ` : là où l'on rebondit ; `lift` : vitesse vers le haut, en studs par seconde ;
	-- `shelf` : l'étagère, à tant de studs du sol, trop haute pour un saut
	BED = { halfX = 6.2, halfZ = 2.6, lift = 78, shelf = 14 },
	-- Le réveil : la caméra devant le château, au-dessus de la cour, d'où l'on voit tout, visage et bonnet compris
	WAKE = { eye = Vector3.new(0, 118, -700), look = Vector3.new(0, 122, -800) },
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
-- La tour du bonnet, derrière le mur du fond : on n'y va pas, elle n'arrête rien
add("cap", "cap", COUNT, 0, box(-17, 17, Sky.Y, Sky.Y + 110, NORTH - 10, NORTH - 2))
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
	if storey == CloudShop.STOREY then
		-- L'étal de la Cloud Shop : de l'autre côté, au fond, tourné vers qui arrive (shared/CloudShop). Il s'efface d'après une boîte qui
		-- suit ses planches : droite, elle couvrait la place de l'acheteur, et la boutique disparaissait dès qu'on s'en approchait. Devant, elle
		-- s'arrête à `CLEAR` du bord du comptoir : avec la marge du retour, elle va juste jusqu'à lui, et l'acheteur au contact le voit encore
		local shop = CloudShop.PLACE
		add(
			"goods3",
			"goods",
			storey,
			-far,
			box(shop.x - 8, shop.x + 8, ground.y, ground.y + 9.5, shop.z - 8, shop.z + 8)
		)
		Castle.BY_ID.goods3.slant = {
			box = box(shop.x - 11, shop.x + 11, ground.y, ground.y + 9.5, shop.z - 4.5, shop.z + 1.9),
			turn = shop.turn,
			x = shop.x,
			z = shop.z,
		}
		continue
	end
	add(
		`goods{storey}`,
		"goods",
		storey,
		far,
		box(far * 33 - 7, far * 33 + 7, ground.y, ground.y + 9, south - 12, south - 1.5)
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
-- Un mur s'efface aussi s'il passe à moins de tant de studs de la vue : collé contre lui, le joueur dépasse à peine
local BESIDE = 1.6
-- Caméra au nord, une marche plus haute que lui part tant de studs avant de couper la vue : son fondu est fini quand elle y arrive
local AHEAD = 6
-- La façade part dès qu'il est à tant de studs de la porte, pour ne pas le cacher le temps du fondu
local EARLY = 5
-- Un sol à moins de tant de studs au-dessus de ses pieds est encore le sien : il le porte
local SOLE = 0.8

-- Cette méthode permet de savoir si une marche porte le joueur, ou est plus basse que lui : elle arrête alors la caméra au lieu de s'effacer.
function Castle.isUnder(piece: Piece, body: Vector3): boolean
	return piece.kind == "step" and piece.box.maxY <= body.Y - 3 + SOLE
end

-- Cette méthode permet de situer un point par rapport à une pièce de biais, comme si elle était droite.
local function straighten(slant: Slant, at: Vector3): Vector3
	local angle = math.rad(slant.turn)
	local dx, dz, cos, sin = at.X - slant.x, at.Z - slant.z, math.cos(angle), math.sin(angle)
	return Vector3.new(slant.x + dx * cos - dz * sin, at.Y, slant.z + dx * sin + dz * cos)
end

-- Cette méthode permet de décider si une pièce s'efface pour ce joueur ; `eye` : la caméra, `body` : le milieu de son corps, `wasAway` : elle l'est déjà.
function Castle.isAway(piece: Piece, eye: Vector3, body: Vector3, wasAway: boolean): boolean
	local own = piece.box
	if Castle.isUnder(piece, body) then
		return false
	end
	if piece.slant then
		own, eye, body = piece.slant.box, straighten(piece.slant, eye), straighten(piece.slant, body)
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
	local grow = (if wasAway then CLEAR else 0)
		+ (if piece.kind == "wall" then BESIDE elseif piece.kind == "step" and eye.Z < body.Z then AHEAD else 0)
	return Castle.cuts(own, eye, body + Vector3.new(0, HEAD, 0), grow)
		or Castle.cuts(own, eye, body - Vector3.new(0, FEET, 0), grow)
end

-- Vu de plus loin que `FAR` studs, il ne rapetisse plus à l'écran, jusqu'à être montré `MOST` fois plus grand : de la ville, on le remarque. Partout dans
-- la cité on est plus près : il a sa vraie taille. Rien ne bascule jamais, donc rien ne se voit, ni en vol, ni après une chute ou un KO.
local FAR, MOST = 456, 2
-- Il grandit autour du pied de sa façade : elle reste au bord de la cour
Castle.PIVOT = Vector3.new(0, Sky.Y, SOUTH)

-- Cette méthode permet de savoir combien de fois plus grand montrer le château à une caméra en (x, z).
function Castle.swell(x: number, z: number): number
	local far = math.sqrt((x - Castle.PIVOT.X) ^ 2 + (z - Castle.PIVOT.Z) ^ 2)
	return math.clamp(far / FAR, 1, MOST)
end

-- Grossi, il monte aussi d'autant de studs au plus : de la ville, les nuages de l'île d'arrivée cachaient sa façade et ses deux premiers étages
local RISE = 34

-- Cette méthode permet de situer un point du château quand il est montré `swell` fois plus grand.
function Castle.place(at: Vector3, swell: number): Vector3
	return Castle.PIVOT + (at - Castle.PIVOT) * swell + Vector3.new(0, RISE * (swell - 1), 0)
end

-- La brume de la ville, et la part de sa couleur qu'elle met sur le château montré deux fois plus grand (réglé à l'œil depuis la place).
-- Les images, qu'on ne peut que multiplier, viraient au brun : `warm` en fait bien moins
local HAZE, VEIL = Color3.fromRGB(214, 234, 247), 0.55

-- Cette méthode permet de donner à une pièce la couleur qui, vue à travers la brume, redonne la sienne ; à sa vraie taille, elle ne change pas.
function Castle.vivid(color: Color3, swell: number): Color3
	local clear = 1 - VEIL * (swell - 1)
	-- Cette fonction retire la brume d'une des trois teintes.
	local function lift(own: number, haze: number): number
		return math.clamp(haze + (own - haze) / clear, 0, 1)
	end
	return Color3.new(lift(color.R, HAZE.R), lift(color.G, HAZE.G), lift(color.B, HAZE.B))
end

-- Cette méthode permet de donner à une image ce qui la multiplie pour la même raison : plus sombre et plus chaude, la brume l'éclaircit et la bleuit.
function Castle.warm(swell: number): Color3
	local part = VEIL * (swell - 1)
	return Color3.new(1 - part * 0.24, 1 - part * 0.28, 1 - part * 0.31)
end

-- Cette méthode permet de savoir comment se montre un étage : "real" (peint) ou "paper" (blanc, au trait). Tous sont en volume : du bas, on voit le sommet.
function Castle.look(storey: number, floors: number): string
	return if storey <= floors then "real" else "paper"
end

-- Paliers d'un étage : dès le premier, le bas de ses murs se colore et ses fenêtres s'allument ; au second, ses murs entiers, et ce qui le meuble au trait
local STAGES = { 1 / 3, 2 / 3 }

-- Cette méthode permet de savoir combien de paliers a passés un étage dont la part `part` est versée : 0, 1 ou 2.
function Castle.stage(part: number): number
	local stage = 0
	for index, need in STAGES do
		stage = if part >= need then index else stage
	end
	return stage
end

-- Cette méthode permet de savoir combien de marches de son escalier, encore à plat, ont pris leur couleur : `count` marches en tout. La dernière attend
-- que l'étage soit plein.
function Castle.treads(part: number, count: number): number
	return math.clamp(math.floor(part * count + 1e-6), 0, count - 1)
end

-- Cette méthode permet de situer le lit : le milieu de son pied.
function Castle.bed(): Vector3
	local own = Castle.BY_ID.goods4.box
	return Vector3.new((own.minX + own.maxX) / 2, own.minY, (own.minZ + own.maxZ) / 2)
end

-- Ce qui est écrit sur la marche en cours : écart avec le joueur vu de côté, et bord à ne pas dépasser
local SIGN_X, SIGN_AWAY, SIGN_EDGE = 21, 17, 33
-- Vue de côté : la caméra est à plus de cette part de sa distance sur la gauche ou sur la droite
local ASIDE = 0.55

-- Cette méthode permet de situer le milieu de ce qui est écrit sur la marche d'un étage : à l'opposé de son escalier.
function Castle.signX(storey: number): number
	return -math.sign(Sky.CASTLE[storey].x) * SIGN_X
end

-- Cette méthode permet de placer l'encre qui reste à verser, au bord de la marche, pour qu'on la lise en peignant : à l'opposé de l'escalier vue d'en
-- face ; caméra de côté, un peu plus loin que le joueur, jamais entre elle et lui.
function Castle.signAt(storey: number, eye: Vector3, body: Vector3): number
	local dx, dz = body.X - eye.X, body.Z - eye.Z
	local far = math.sqrt(dx * dx + dz * dz)
	if far < 0.1 or math.abs(dx) < far * ASIDE then
		return Castle.signX(storey)
	end
	return math.clamp(body.X + math.sign(dx) * SIGN_AWAY, -SIGN_EDGE, SIGN_EDGE)
end

-- Cette méthode permet de placer le n-ième des `count` gribouillis qui grimpent à une marche du château : répartis tout du long.
function Castle.perch(index: number, count: number): number
	return (HALF - 3) * (2 * (index - 0.5) / math.max(count, 1) - 1)
end

return table.freeze(Castle)
