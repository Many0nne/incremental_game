-- La cité du ciel (docs/design/ciel.md, issue #141) : ses îles, le vide entre elles, qu'on traverse sur la route que l'on peint (shared/Road), et le château
-- en gradins. Elle est au nord du monde et bien plus haut, jamais au-dessus de lui : chaque point de la carte garde ainsi un seul sol.
--
-- Elle n'existe que dans Studio : `install` l'ajoute, avec ceux qui y vivent (SkyFolk), aux listes du jeu (Zones, Layout, Fields) avant qu'on ne les lise. Ailleurs, rien d'elle n'est nulle
-- part. Son chiffre est encore Zones.NEVER : seul le panneau d'essai (server/TrialStart) y mène.
--
-- Les gradins sont des sols comme les autres, à la même hauteur pour tous ; seul le droit d'y monter dépend du joueur (shared/City).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local CloudShop = require(Shared:WaitForChild("CloudShop"))
local Fields = require(Shared:WaitForChild("Fields"))
local Layout = require(Shared:WaitForChild("Layout"))
local SkyFolk = require(Shared:WaitForChild("SkyFolk"))
local Zones = require(Shared:WaitForChild("Zones"))

-- Hauteur des îles et de la route
local Y = 80
-- Dessins des pages : les siens, et deux ou trois de la ville. Sans boombox sur une petite page, où la fête n'en finirait pas
local KINDS = { "saucer", "paperplane", "bird", "delta", "balloon", "shark", "spray" }
local PARTY = { "saucer", "paperplane", "bird", "delta", "balloon", "shark", "boombox", "spray" }

-- Le château : `count` étages au-dessus du vestibule, chacun plus haut de `rise` et plus au nord de `deep` ; `south` : là où commence le vestibule ;
-- `last` : profondeur de la terrasse. L'escalier est au fond de chaque gradin, une fois à gauche, une fois à droite, et monte vers le mur de côté
local CASTLE = { south = -796, halfX = 42, deep = 26, last = 50, rise = 12, count = 6 }
-- L'escalier touche le mur : entre les deux, on se coincerait. Assez large pour qu'on le prenne sans viser. `reach` : on peint la marche de presque toute la
-- salle ; plus court, tenir le pinceau au milieu ne faisait rien, sans que rien ne le dise
local STAIR = { x = 25.5, halfX = 16.5, halfZ = 4.5 }
local REACH = 16

local Sky = {
	ID = "sky",
	-- Gribouillis à trouver pour y entrer : le vrai chiffre, prêt à servir ; le jeu en a dix-huit sans aucun néon (ciel.md, partie 5). Il remplacera
	-- Zones.NEVER dans `install` quand la zone sera finie : Flash (shared/Characters) apparaîtra alors aussi
	NEED = 17,
	Y = Y,
	-- Là où l'on arrive, et où le nuage ramène
	START = { x = 12, z = -518 },
	-- Son emprise, avec assez de vide autour des îles pour qu'on y tombe
	AREA = { minX = -260, maxX = 260, minZ = -1090, maxZ = -400 },
	-- La cuve, sur l'île d'arrivée : on y vend son encre sans redescendre
	VAT = { x = 64, z = -514, radius = 7 },
	-- En ville, au pied du haricot : la feuille qui monte. Sur l'île d'arrivée, à côté de la cuve : le toboggan qui redescend (shared/Lift)
	LEAF = { x = 82, z = 41, radius = 3.5 },
	-- Là-haut, le bout de la tige dépasse des nuages, juste devant l'arrivée : on voit par où l'on est monté (client/SiteView)
	TIP = { x = -6, z = -491, tall = 15 },
	SLIDE = { x = 36, z = -506, radius = 4 },
	-- À côté de Loopy : son avion en papier, qui emmène au plus haut étage peint (shared/Lift)
	PLANE = { x = -38, z = -508, radius = 4 },
	-- Au bord de la terrasse : le toboggan géant, qui file jusqu'à côté de la cuve (shared/Lift) ; `x`, `z` de son arrivée
	TOP = { x = 33, z = -958, radius = 4, toX = 78, toZ = -512 },
	-- Le chemin de l'orage : une boucle au bord de la ligne droite vers le château ; milieu et demi-axes
	STORM = { x = 24, z = -669, halfX = 22, halfZ = 6 },
}

Sky.ISLANDS = {
	{ id = "skyTown", zone = "sky", x = 0, z = -560, halfX = 96, halfZ = 64, y = Y },
	{ id = "skyCastle", zone = "sky", x = 0, z = -863, halfX = 72, halfZ = 149, y = Y },
	{ id = "skyLight", zone = "sky", x = 150, z = -690, halfX = 22, halfZ = 22, y = Y },
	{ id = "skyBell", zone = "sky", x = -150, z = -700, halfX = 22, halfZ = 22, y = Y },
	-- Deux îlots vers le château : un détour, à l'écart de l'orage
	{ id = "skyStoneA", zone = "sky", x = -50, z = -656, halfX = 12, halfZ = 10, y = Y, isStone = true },
	{ id = "skyStoneB", zone = "sky", x = -58, z = -692, halfX = 10, halfZ = 9, y = Y, isStone = true },
}

-- Gradins (`isStep`) et escaliers du château. `storey` : l'étage qu'il faut avoir peint pour y être, 0 pour le vestibule ; un escalier est de l'étage où il
-- mène. Les escaliers d'abord : ils sont posés sur un gradin, et le premier sol qui porte un point l'emporte
Sky.CASTLE = {}
for storey = 1, CASTLE.count do
	local side = if storey % 2 == 1 then -1 else 1
	table.insert(Sky.CASTLE, {
		id = `skyStair{storey}`,
		zone = "sky",
		x = side * STAIR.x,
		z = CASTLE.south - storey * CASTLE.deep + STAIR.halfZ,
		halfX = STAIR.halfX,
		halfZ = STAIR.halfZ,
		y = Y + (storey - 0.5) * CASTLE.rise,
		climbX = side * CASTLE.rise / (STAIR.halfX * 2),
		storey = storey,
	})
end
for storey = 0, CASTLE.count do
	local deep = if storey == CASTLE.count then CASTLE.last else CASTLE.deep
	table.insert(
		Sky.CASTLE,
		{
			id = `skyStep{storey}`,
			zone = "sky",
			x = 0,
			z = CASTLE.south - storey * CASTLE.deep - deep / 2,
			halfX = CASTLE.halfX,
			halfZ = deep / 2,
			y = Y + storey * CASTLE.rise,
			storey = storey,
			isStep = true,
		} :: any
	)
end

-- Ce que l'on peint, bâtiment par bâtiment ; le château : `site`. `halfX`, `halfZ` : sa place au sol ; `reach` : portée du pinceau, si ce n'est pas celle
-- d'un décor. Celle du haricot est courte : il est entre deux pages, la ville et le skatepark. `body` : rayon de ce qui arrête le joueur, au milieu
Sky.SITES = {
	bean = { x = 82, z = 34, halfX = 4, halfZ = 4, reach = 3, body = 1.6 },
	mill = { x = -74, z = -574, halfX = 9, halfZ = 9, body = 7 },
	light = { x = 156, z = -696, halfX = 8, halfZ = 8, body = 5 },
	bell = { x = -156, z = -706, halfX = 8, halfZ = 8, body = 5.5 },
}

-- Les vingt-six petites maisons blanches (client/SiteView) : ni prix, ni statistique ; chacune prend ses couleurs quand l'étage `floor` du bâtiment `by` est
-- plein. `kind` : son dessin ; une sur deux est retournée. Près d'un bord est ou ouest, elles sont à la jointure de deux tronçons de nuage (SPLIT) : vues du sud
-- comme du nord, elles passent devant lui, sinon il les coupait en deux. Au plus 12 studs de haut : plus grandes, elles cacheraient la page derrière elles
Sky.SPLIT = { skyTown = 6, skyCastle = 7 } :: { [string]: number }
Sky.HOUSES = {
	{ kind = "a", by = "mill", floor = 1, x = -87, z = -602.7 },
	{ kind = "c", by = "mill", floor = 1, x = -64, z = -604 },
	{ kind = "b", by = "mill", floor = 1, x = -87, z = -560 },
	{ kind = "a", by = "mill", floor = 1, x = -72, z = -538.7 },
	{ kind = "c", by = "mill", floor = 1, x = -86, z = -517.3 },
	{ kind = "b", by = "mill", floor = 2, x = 76, z = -602.7 },
	{ kind = "a", by = "mill", floor = 2, x = 89, z = -602.7 },
	{ kind = "c", by = "mill", floor = 2, x = 81, z = -581.3 },
	{ kind = "b", by = "mill", floor = 2, x = 88, z = -560 },
	{ kind = "a", by = "mill", floor = 2, x = 81, z = -538.7 },
	{ kind = "b", by = "light", floor = 1, x = 141, z = -707 },
	{ kind = "c", by = "light", floor = 2, x = 166, z = -677 },
	{ kind = "a", by = "bell", floor = 1, x = -141, z = -717 },
	{ kind = "b", by = "bell", floor = 2, x = -166, z = -687 },
} :: { any }
-- De chaque côté de la cour et du château, deux par étage, en remontant vers le nord
for storey = 1, CASTLE.count do
	for _, side in { -1, 1 } do
		table.insert(Sky.HOUSES, {
			kind = ({ "a", "b", "c" })[(storey + (side + 1) // 2) % 3 + 1],
			by = "castle",
			floor = storey,
			x = side * (if storey % 2 == 0 then 63 else 59),
			z = CASTLE.south + 82 - storey * 298 / Sky.SPLIT.skyCastle,
		})
	end
end

-- Une page est à 16 studs au moins du bord de son île, plus loin que ne porte le pinceau : peindre un dessin ne pose jamais de route
Sky.PAGES = {
	{
		id = "kites",
		zone = "sky",
		x = 10,
		z = -568,
		halfX = 60,
		halfZ = 38,
		y = Y + Layout.PAGE_Y,
		small = 14,
		medium = 7,
		big = { x = 0, z = -20 },
		bigs = { "dragonvolant", "dragon", "roirat", "gorille" },
		star = "dragonvolant",
		kinds = PARTY,
		work = 4.6,
		gain = 1.4,
		prize = 11600,
	},
	-- La plus riche du monde, mais sans cuve : on y remplit ses pots pour le château
	{
		id = "court",
		zone = "sky",
		x = 0,
		z = -760,
		halfX = 42,
		halfZ = 30,
		y = Y + Layout.PAGE_Y,
		small = 10,
		medium = 5,
		kinds = KINDS,
		work = 5,
		gain = 1.7,
	},
	-- Sur la terrasse, au sommet du château
	{
		id = "roof",
		zone = "sky",
		x = 0,
		z = -980,
		halfX = 30,
		halfZ = 17,
		y = Y + CASTLE.count * CASTLE.rise + Layout.PAGE_Y,
		small = 7,
		medium = 3,
		kinds = KINDS,
		work = 5,
		gain = 1.7,
	},
}

local isInstalled = false

-- Cette méthode permet d'ajouter la cité au jeu, dans Studio, avant tout autre module qui lit ces listes ; sans effet la deuxième fois.
function Sky.install()
	if isInstalled then
		return
	end
	isInstalled = true
	-- Le panneau d'essai y mène : sa boutique est garnie, même si son chiffre n'est pas encore le vrai
	local zone = { id = Sky.ID, name = "The Sky", need = Zones.NEVER, isStocked = true }
	table.insert(Zones.LIST, zone)
	Zones.BY_ID[Sky.ID] = zone;
	(Layout.ZONES :: any)[Sky.ID] = Sky.AREA
	-- Le château avant son île : du plus petit au plus grand
	for _, list in { Sky.CASTLE, Sky.ISLANDS } :: { any } do
		for _, ground in list do
			table.insert(Layout.TERRACES, ground)
		end
	end
	for _, field in Sky.PAGES do
		table.insert(Fields.LIST, field :: any)
	end
	Layout.setAir({ area = Sky.AREA, vat = Sky.VAT, y = Y })
	SkyFolk.install()
	CloudShop.install()
end

-- Cette méthode permet de savoir si la cité est dans cette partie.
function Sky.isOn(): boolean
	return isInstalled
end

-- Cette méthode permet de situer l'orage à l'instant `clock` : le même calcul pour tous, à partir de la même horloge.
function Sky.stormAt(clock: number): (number, number)
	local turn = clock / Balance.road.storm.lap * math.pi * 2
	local path = Sky.STORM
	return path.x + math.cos(turn) * path.halfX, path.z + math.sin(turn) * path.halfZ
end

-- Cette méthode permet de savoir si un point est dans le ciel, îles comprises.
function Sky.covers(x: number, z: number): boolean
	return isInstalled and Layout.zoneAt(x, z) == Sky.ID
end

-- Cette méthode permet de nommer l'île qui porte un point ; nil au-dessus du vide, sur un îlot, et hors du ciel.
function Sky.islandAt(x: number, z: number): string?
	for _, island in if isInstalled then Sky.ISLANDS else {} do
		if not island.isStone and math.abs(x - island.x) <= island.halfX and math.abs(z - island.z) <= island.halfZ then
			return island.id
		end
	end
	return nil
end

-- Cette méthode permet de connaître l'étage du château qui porte un point, 0 pour le vestibule ; nil hors du château. Un escalier est de l'étage où il mène.
function Sky.storeyAt(x: number, z: number): number?
	if not Sky.covers(x, z) then
		return nil
	end
	for _, ground in Sky.CASTLE do
		if math.abs(x - ground.x) <= ground.halfX and math.abs(z - ground.z) <= ground.halfZ then
			return ground.storey
		end
	end
	return nil
end

-- Cette méthode permet de trouver le gradin d'un étage du château, 0 pour le vestibule.
function Sky.gradin(storey: number): any
	return Sky.CASTLE[CASTLE.count + 1 + storey]
end

-- Cette méthode permet de situer ce que l'on peint pour l'étage `floor` d'un bâtiment ; au château, la marche entière, depuis le gradin `from`.
function Sky.site(id: string, floor: number): any
	if id ~= "castle" then
		return Sky.SITES[id]
	end
	return {
		x = 0,
		z = CASTLE.south - floor * CASTLE.deep,
		halfX = CASTLE.halfX,
		halfZ = 0,
		from = floor - 1,
		reach = REACH,
	}
end

return Sky
