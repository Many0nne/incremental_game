-- L'allure de chaque espèce de monstre (shared/Species), et rien que des données : en ajouter une, c'est ajouter une entrée ici, au même `id`, et
-- ses trois images dans assets/art. MonsterView n'en connaît aucune en particulier.
--
-- `art` : début du nom de ses images, suivi de `_repos`, `_attaque` et `_touche`, toutes au même cadrage. `side` : côté de l'image, en studs.
-- `faces` : -1 si, sur ses images, il regarde vers la gauche.
-- `gait` : sa façon de marcher (MonsterPoses.GAITS) ; `perStud` : ce que sa marche avance par stud, un pas tous les pi ; `isHeavy` : ses pas
-- soulèvent la poussière. `lunge` : studs dont il se jette sur le joueur en frappant.
-- `death` : sa façon de mourir (MonsterPoses.ACTS) ; `tint` : sa couleur ; `chips` : ce qui vole quand on le tape et quand il meurt.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ModelKit = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelKit"))

local WHITE = Color3.new(1, 1, 1)
local PINK = Color3.fromRGB(255, 94, 174)
local ORANGE = Color3.fromRGB(255, 138, 31)
local SKY = Color3.fromRGB(110, 190, 240)
local GREEN = Color3.fromRGB(76, 214, 84)
local STEEL = Color3.fromRGB(200, 206, 222)
local WOOD = Color3.fromRGB(255, 222, 170)
local NIGHT = Color3.fromRGB(58, 74, 140)

export type Style = {
	art: string,
	side: number,
	faces: number,
	gait: string,
	perStud: number,
	isHeavy: boolean?,
	lunge: number,
	death: string,
	tint: Color3,
	-- Fausse moustache (#77) : son milieu, sa largeur et son penché, en pixels de l'image `_attaque` (512) et en degrés
	mustache: { x: number, y: number, wide: number, turn: number },
	chips: { Color3 },
	-- Trous qu'il se fait en mourant : milieu et largeur, en pixels de l'image `_touche` (512), et moment, en part de sa mort
	holes: { { x: number, y: number, wide: number, at: number } }?,
}

local STYLES: { [string]: Style } = {
	-- La gomme bondit, et s'use jusqu'au bout en frottant le papier
	eraser = {
		mustache = { x = 257, y = 262, wide = 176, turn = -5 },
		art = "monstres/gomme",
		side = 9,
		faces = 1,
		gait = "bound",
		perStud = 0.42,
		lunge = 2.6,
		death = "rub",
		tint = PINK,
		chips = { PINK, PINK, WHITE },
	},
	-- Le crabe va de travers à petits pas pressés, et finit sur le dos, pattes en l'air
	crab = {
		mustache = { x = 249, y = 336, wide = 190, turn = 0 },
		art = "monstres/crabe",
		side = 9.5,
		faces = 1,
		gait = "scuttle",
		perStud = 0.7,
		lunge = 3.2,
		death = "flip",
		tint = ORANGE,
		chips = { ORANGE, STEEL, WHITE },
	},
	-- Le ballon flotte au bout de sa ficelle, et se dégonfle en zigzag dans le ciel
	clown = {
		mustache = { x = 268, y = 262, wide = 220, turn = 4 },
		art = "monstres/clown",
		side = 9.5,
		faces = 1,
		gait = "float",
		perStud = 0.4,
		lunge = 3,
		death = "deflate",
		tint = SKY,
		chips = { SKY, ORANGE, ModelKit.PAINTS[3] },
	},
	-- Le dinosaure pèse lourd, et se taille lui-même jusqu'au dernier copeau
	sharpener = {
		mustache = { x = 240, y = 176, wide = 176, turn = -6 },
		art = "monstres/crayosaure",
		side = 13,
		faces = -1,
		gait = "stomp",
		perStud = 0.34,
		isHeavy = true,
		lunge = 3,
		death = "grind",
		tint = GREEN,
		chips = { WOOD, WOOD, ModelKit.PAINTS[1], ModelKit.PAINTS[3] },
	},
	-- Punch Fish se dandine sur deux pattes trop courtes, et se perfore lui-même jusqu'au dernier confetti. Dessiné un peu plus petit dans son
	-- image que les autres, pour y loger sa queue : 8,8 studs ici en valent 8
	punch = {
		mustache = { x = 232, y = 288, wide = 190, turn = 0 },
		art = "monstres/perfo",
		side = 8.8,
		faces = -1,
		gait = "waddle",
		perStud = 0.5,
		lunge = 3,
		death = "punch",
		tint = NIGHT,
		chips = { NIGHT, ModelKit.PAINTS[1], ModelKit.PAINTS[2], ModelKit.PAINTS[3], WHITE },
		-- La queue, le flanc, puis le front
		holes = {
			{ x = 432, y = 262, wide = 66, at = 0.14 },
			{ x = 326, y = 292, wide = 48, at = 0.38 },
			{ x = 228, y = 246, wide = 74, at = 0.62 },
		},
	},
	-- Les deux du ciel (shared/SkyFolk) portent l'image d'un autre, sa marche et sa mort, tant que les leurs ne sont pas envoyées : le ballon pour le
	-- cerf-volant, le dinosaure pour l'orage. Les leurs : monstres/kite (512 × 512), et monstres/grumble, plus large que haute (768 × 640)
	kite = {
		mustache = { x = 268, y = 262, wide = 220, turn = 4 },
		art = "monstres/clown",
		side = 10.5,
		faces = 1,
		gait = "float",
		perStud = 0.4,
		lunge = 3.4,
		death = "deflate",
		tint = ModelKit.PAINTS[1],
		chips = { ModelKit.PAINTS[1], ModelKit.PAINTS[3], WHITE },
	},
	grumble = {
		-- Aucune moustache ne lui va (server/Pocket)
		mustache = { x = 240, y = 176, wide = 176, turn = -6 },
		art = "monstres/crayosaure",
		side = 18,
		faces = -1,
		gait = "stomp",
		perStud = 0.3,
		isHeavy = true,
		lunge = 3,
		death = "grind",
		tint = NIGHT,
		chips = { NIGHT, STEEL, WHITE },
	},
}

return table.freeze(STYLES)
