-- Plan du terrain vague, partagé par la simulation, le décor et le client : la page de carnet est centrée sur l'origine,
-- l'atelier au sud, la rivière et son pont au nord, derrière la spirale.
local Layout = {
	GROUND_Y = 0,
	-- Demi-dimensions de la page, et hauteur de son dessus
	PAGE = { halfX = 70, halfZ = 54 },
	PAGE_Y = 0.4,
	-- Côté d'un motif du papier, en studs : 16 lignes de cahier par motif
	PAGE_TILE = 48,
	-- Place du grand dessin sur la page
	BIG = { x = 0, z = -20 },
	SPAWN = { x = 0, z = 46 },
	-- Premier dessin d'un nouveau joueur, droit devant lui : hors de portée de pinceau tant qu'il n'a pas marché, et assez loin
	-- pour dépasser au-dessus de sa tête à l'écran
	WELCOME = { x = 0, z = 26 },

	WORKSHOP = { x = 0, z = 96, radius = 30 },
	POUR = { x = 0, z = 95, radius = 8 },
	VAT = { x = 0, z = 114 },
	-- Devant le vieux bus : une fois colorié, on y verse aussi son encre (Layout.vatAt). Tout près de la page, sans y toucher
	BUS_POUR = { x = -55.5, z = -62.8, radius = 7 },
	STANDS = {
		pot = { x = -21, z = 85 },
		brush = { x = -21, z = 103 },
		notch = { x = -12.5, z = 115 },
		scribble = { x = 21, z = 103 },
	},

	-- Distributeur de boulettes, à droite de la cuve ; `z` : sa façade, tournée vers la page
	DISPENSER = { x = 12.5, z = 113 },

	-- Personnages à compléter : `radius` est la distance à laquelle on leur rend une quête ; `places` : là où une allure
	-- (QuestList, `pose`) les emmène, sur sa rampe pour Sket, hors du passage pour Pigeon ; `name` : leur nom à l'écran ;
	-- `desk` : là où l'on rend la quête, si ce n'est pas autour de lui
	CHARACTERS = {
		sket = { name = "Sket", x = 30, z = -71, radius = 12, places = { skating = { x = 48, z = -70, radius = 14 } } },
		-- À l'entrée du tapis, à la hauteur du mur et de la palissade : plus au nord, ils le cacheraient depuis la page. Écarté, il se
		-- tient à côté du tapis
		pigeon = {
			name = "Pigeon",
			x = 2.4,
			z = -69,
			radius = 14,
			-- Tout le tapis, jusqu'au bout du pont : qui peint en marchant ne revient pas sur ses pas
			desk = { x = 8, z = -79, radius = 17 },
			places = {
				aside = { x = -1.9, z = -63.6, radius = 9 },
				-- Sa tête retrouvée, il ne se remet pas en travers
				head = { x = -1.9, z = -63.6, radius = 9 },
			},
		},
		-- Entre son bus et son silo, à la hauteur de leurs façades
		mamie = {
			name = "Mamie Bombe",
			x = -70.5,
			z = -63.5,
			radius = 8.5,
			-- Jusque devant le bus : qui le colorie, ou y verse son encre, est déjà chez elle, où qu'il soit sur le rond
			desk = { x = -60, z = -69.2, radius = 15 },
		},
	},
	-- Le silo de Mamie Bombe, à l'ouest du bus : sa fresque se voit de la page. `width` : largeur du dessin en studs
	SILO = { x = -92, z = -77, turn = 26, width = 34 },
	-- Le mur des grands dessins, entre la page et la rivière, à gauche du chemin du pont
	WALL = { x = -25.5, z = -66, slots = 3 },

	-- Rivière d'est en ouest ; seul le pont la franchit
	RIVER = { z = -96, halfWidth = 7 },
	EDGE = { minX = -150, maxX = 150, minZ = -172, maxZ = 146 },
	-- Le quai, de l'autre côté du pont : son plancher et la hauteur de son dessus ; `north` : le bord du bassin, sur toute la carte
	QUAY = { minX = -46, maxX = 92, south = -104, north = -131, y = 0.5 },
	-- La jetée, dans l'axe du pont, mène au pied de la vanne
	JETTY = { x = 8, halfWidth = 5, north = -141 },
	-- La vanne et son barrage (`y` : le dessus) ; `width` : largeur du dessin vu de la page (Sluice.pose)
	SLUICE = { x = 8, y = 6.2, z = -150, width = 50 },

	-- Décor à colorier : `radius` est la distance à laquelle le pinceau le touche, `turn` son orientation en degrés ; `reach` : de
	-- combien la peinture l'atteint au-delà (Balance.sceneryReach sinon) ; `leap` : saut hors norme par-dessus la rivière, vers sa façade
	-- (`side` = -1 : vers son dos), qui retombe toujours au même endroit ; `spill` : rayon de sa tache de couleur
	SCENERY = {
		{ id = "ramp1", kind = "ramp", x = 48, z = -74, radius = 10, turn = 0, scale = 1 },
		{ id = "ramp2", kind = "ramp", x = 98, z = -18, radius = 11, turn = -60, scale = 1.1 },
		-- La méga rampe de Sket, à côté de la sienne : prise depuis la page, elle lance jusque sur les planches du quai, à droite de ramp4.
		-- Courte portée : elle ne se peint pas
		{
			id = "ramp3",
			kind = "ramp",
			x = 77,
			z = -68,
			radius = 10,
			turn = 0,
			scale = 1.35,
			reach = 1,
			leap = { distance = 48, height = 38, side = -1 },
		},
		{ id = "bus", kind = "bus", x = -54, z = -74, radius = 12, turn = 14, scale = 1 },
		{ id = "bridge", kind = "bridge", x = 8, z = -96, radius = 12, turn = 0, scale = 1 },
		-- Entre l'atelier et la page : à courte portée, pour ne pas boire l'encre de qui passe
		{ id = "truck", kind = "truck", x = -46, z = 74, radius = 11, turn = 14, scale = 0.85, reach = 5 },
		{ id = "hoop", kind = "hoop", x = -97, z = -38, radius = 11, turn = 60, scale = 1.2 },
		{ id = "speakers", kind = "speakers", x = 95, z = 26, radius = 12, turn = -62, scale = 1 },
		{ id = "tower", kind = "tower", x = 104, z = -68, radius = 9, turn = -24, scale = 1 },
		-- Le raccourci du quai : elle renvoie le joueur sur la page, à deux pas de la méga rampe
		{
			id = "ramp4",
			kind = "ramp",
			x = 50,
			z = -117.5,
			radius = 10,
			turn = 0,
			scale = 1,
			leap = { distance = 72, height = 24 },
			spill = 12.5,
		},
	},

	-- Petits décors en couleur, par petites scènes : `image` de assets/art/ambiance, `turn` en degrés : la
	-- façade au repos, vers la page et l'atelier (PropView la fait pivoter au besoin) ; `y` : hauteur de son pied, le sol sinon.
	-- On passe à travers
	PROPS = {
		-- Le salon, au coin de la page
		{ image = "canape", x = 56, z = 71, turn = -132, scale = 1.35 },
		{ image = "lampadaire", x = 65, z = 67, turn = -122, scale = 1.5 },
		{ image = "caddie", x = 45, z = 77, turn = -150, scale = 1.2 },
		-- Le chantier abandonné, à l'ouest
		{ image = "pneus", x = -92, z = 48, turn = 100, scale = 1.4 },
		{ image = "cone", x = -84, z = 52, turn = 112, scale = 1.3 },
		{ image = "cone", x = -99, z = 41, turn = 96, scale = 1.1 },
		{ image = "poubelle", x = -103, z = 50, turn = 104, scale = 1.4 },
		-- La borne qui fuit arrose la botte, à côté de l'atelier
		{ image = "borne", x = 38, z = 100, turn = -30, scale = 1.3 },
		{ image = "botte", x = 45, z = 103, turn = -36, scale = 1.2 },
		-- Le ménage de Sket, à l'ouest du silo
		{ image = "poubelle", x = -112, z = -64, turn = 48, scale = 1.4 },
		{ image = "caddie", x = -120, z = -58, turn = 54, scale = 1.3 },
		-- Au pied du son
		{ image = "cone", x = 84, z = 47, turn = -108, scale = 1.2 },
		{ image = "pneus", x = 91, z = 51, turn = -102, scale = 1.3 },
		-- Derrière le camion, loin de la caméra de qui vient y manger
		{ image = "lampadaire", x = -72, z = 88, turn = 60, scale = 1.5 },
		{ image = "poubelle", x = -78, z = 92, turn = 66, scale = 1.3 },
		-- Le quai : un canapé pour pêcher, et la prise du jour au bout de la ligne (QuayView tient la canne)
		{ image = "canape", x = -25, z = -125, turn = 14, scale = 1.4 },
		{ image = "lampadaire", x = -37, z = -126, turn = 14, scale = 1.5 },
		{ image = "botte", x = -15, z = -137, y = 2.2, turn = 10, scale = 1.1 },
		-- Le caddie tombé à l'eau, sous les yeux de la borne qui fuit
		{ image = "borne", x = 34, z = -125, turn = -8, scale = 1.3 },
		{ image = "caddie", x = 42, z = -137, y = -1.6, turn = -14, scale = 1.3 },
	},

	-- Sols en hauteur hors des pages (toits, rampes d'accès), alignés sur les axes : { x, z, halfX, halfZ, y }, `y` au centre ; `climbX`,
	-- `climbZ` : ce qu'on monte par stud vers +x et vers +z. Aucun dans la carte d'aujourd'hui
	TERRACES = {} :: { Terrace },
}

type Terrace = {
	x: number,
	z: number,
	halfX: number,
	halfZ: number,
	y: number,
	climbX: number?,
	climbZ: number?,
}

-- Un compagnon ne se tient pas sur un sol à plus de tant de studs au-dessus ou au-dessous de celui de son joueur
local LEDGE = 3
-- Feuilles des pages, données par Fields au chargement : `groundAt` les connaît sans que les deux modules se demandent l'un l'autre
local sheets: { Terrace } = {}

-- Cette méthode permet de déclarer les pages du monde, dont le dessus porte joueurs, troupe et ombres.
function Layout.setSheets(list: { Terrace })
	sheets = list
end

-- Numéro de chaque élément du décor à colorier, par son nom
Layout.SCENERY_INDEX = {}
for index, spot in Layout.SCENERY do
	Layout.SCENERY_INDEX[spot.id] = index
end

-- Cette méthode permet de savoir si un point est dans un disque du plan lorsque le joueur se déplace.
function Layout.inside(zone: { x: number, z: number, radius: number }, x: number, z: number): boolean
	local dx, dz = x - zone.x, z - zone.z
	return dx * dx + dz * dz <= zone.radius * zone.radius
end

-- Cette méthode permet de savoir dans quelle cuve verse un joueur en (x, z) : "pour" (l'atelier), "bus" s'il l'a colorié
-- (`hasBus`), ou nil.
function Layout.vatAt(x: number, z: number, hasBus: boolean): string?
	if Layout.inside(Layout.POUR, x, z) then
		return "pour"
	end
	return if hasBus and Layout.inside(Layout.BUS_POUR, x, z) then "bus" else nil
end

-- Cette méthode permet de trouver la cuve la plus proche de (x, z), mêmes noms que `vatAt`, lorsque les pots sont pleins.
function Layout.nearestVat(x: number, z: number, hasBus: boolean): string
	local shop, bus = Layout.POUR, Layout.BUS_POUR
	local isBusNearer = (x - bus.x) ^ 2 + (z - bus.z) ^ 2 < (x - shop.x) ^ 2 + (z - shop.z) ^ 2
	return if hasBus and isBusNearer then "bus" else "pour"
end

-- Cette méthode permet de savoir si un point est sur la première page, à une marge près ; pour une page quelconque : Fields.covers.
function Layout.onPage(x: number, z: number, margin: number?): boolean
	local extra = margin or 0
	return math.abs(x) <= Layout.PAGE.halfX + extra and math.abs(z) <= Layout.PAGE.halfZ + extra
end

-- Cette méthode permet de savoir si un point est sur les planches du quai ou de sa jetée.
function Layout.onQuay(x: number, z: number): boolean
	local quay, jetty = Layout.QUAY, Layout.JETTY
	local isOnJetty = math.abs(x - jetty.x) <= jetty.halfWidth and z <= quay.north and z >= jetty.north
	return isOnJetty or (x >= quay.minX and x <= quay.maxX and z <= quay.south and z >= quay.north)
end

-- Cette méthode permet de connaître la hauteur de ce qui porte un décor posé en un point : les planches du quai, sinon le terrain.
function Layout.floorAt(x: number, z: number): number
	return if Layout.onQuay(x, z) then Layout.QUAY.y else Layout.GROUND_Y
end

-- Cette méthode permet de savoir si un point est sur le tablier du pont, au-dessus de l'eau.
local function onBridge(x: number, z: number): boolean
	local bridge = Layout.SCENERY[Layout.SCENERY_INDEX.bridge]
	return math.abs(x - bridge.x) <= 5 and z < Layout.RIVER.z + Layout.RIVER.halfWidth and z > bridge.z - 11
end

-- Cette méthode permet de trouver parmi des sols celui qui porte un point ; renvoie sa hauteur à cet endroit, ou nil.
local function topOf(list: { Terrace }, x: number, z: number): number?
	for _, ground in list do
		local dx, dz = x - ground.x, z - ground.z
		if math.abs(dx) <= ground.halfX and math.abs(dz) <= ground.halfZ then
			return ground.y + dx * (ground.climbX or 0) + dz * (ground.climbZ or 0)
		end
	end
	return nil
end

-- Cette méthode permet de connaître la hauteur du sol sous un point (page, terrasse, pont, quai ou terrain) lorsqu'on y pose une ombre
-- ou un gribouillis.
function Layout.groundAt(x: number, z: number): number
	local top = topOf(sheets, x, z) or topOf(Layout.TERRACES, x, z)
	if top then
		return top
	elseif onBridge(x, z) then
		return 1
	end
	return Layout.floorAt(x, z) + 0.1
end

-- Cette méthode permet de trouver l'élément de décor que touche un pinceau dont la pointe est en (x, z) ; renvoie son numéro.
-- `extra` : tolérance en plus de la portée, pour qui ne connaît que la place du joueur.
function Layout.sceneryAt(x: number, z: number, reach: number, extra: number?): number?
	local best, bestDistance = nil, math.huge
	for index, spot in Layout.SCENERY do
		local distance = math.sqrt((x - spot.x) ^ 2 + (z - spot.z) ^ 2) - spot.radius
		if distance <= (spot.reach or reach) + (extra or 0) and distance <= bestDistance then
			best, bestDistance = index, distance
		end
	end
	return best
end

-- Cette méthode permet de placer le n-ième gribouillis autour de son joueur lorsqu'il le suit, au même endroit pour la
-- simulation et pour l'affichage : quatre tout près, puis des cercles de plus en plus larges de 8 et de 16.
function Layout.followOffset(index: number): (number, number)
	local count, radius, start = 4, 6.5, 45
	while index > count do
		index -= count
		count, radius, start = count * 2, radius + 4, start / 2
	end
	local angle = math.rad(start + (index - 1) * 360 / count)
	return math.cos(angle) * radius, math.sin(angle) * radius
end

-- Cette méthode permet de situer le n-ième gribouillis qui suit un joueur en (x, z) : à sa place autour de lui, ou serré contre lui quand
-- elle tombe dans le vide (rampe étroite, bord d'un toit).
function Layout.followSpot(index: number, x: number, z: number): (number, number)
	local dx, dz = Layout.followOffset(index)
	if math.abs(Layout.groundAt(x + dx, z + dz) - Layout.groundAt(x, z)) > LEDGE then
		return x + dx * 0.3, z + dz * 0.3
	end
	return x + dx, z + dz
end

-- Cette méthode permet de placer le n-ième gribouillis au bord d'un dessin lorsqu'il le peint : la troupe l'entoure
-- au lieu de s'empiler.
function Layout.workOffset(index: number, radius: number): (number, number)
	local angle = math.rad(20 + (index - 1) * 105)
	return math.cos(angle) * radius * 0.75, math.sin(angle) * radius * 0.75
end

return table.freeze(Layout)
