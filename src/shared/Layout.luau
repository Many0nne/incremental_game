-- Plan du monde, partagé par la simulation, le décor et le client : une cuvette de papier. Au centre, la ville et sa page de carnet,
-- centrée sur l'origine ; au nord, la rivière et les quais, puis, sous le niveau de la mer, The Deep End ; à l'est, la fête foraine, plus haut ; au nord-est, la
-- colline, plus haut encore.
-- Toutes les coordonnées du jeu sont ici, et nulle part ailleurs : `lune run tools/carte.luau` en dessine le schéma (docs/design/carte.svg).
-- Studs, le nord vers -z, `turn` en degrés : la façade regarde le sud à 0, l'est à 90, l'ouest à -90, le nord à 180.
local Layout = {
	GROUND_Y = 0,
	-- Demi-dimensions de la première page, et hauteur de son dessus
	PAGE = { halfX = 70, halfZ = 54 },
	PAGE_Y = 0.4,
	-- Côté d'un motif du papier, en studs : 16 lignes de cahier par motif
	PAGE_TILE = 48,
	-- Place du grand dessin sur la page
	BIG = { x = 0, z = -20 },
	-- Premier dessin d'un nouveau joueur : au bord de la page, droit devant son atelier (Layout.welcomeAt) ; `reach` : pas plus loin du milieu
	WELCOME = { z = 41, reach = 60 },

	-- Bords du monde
	EDGE = { minX = -170, maxX = 440, minZ = -335, maxZ = 155 },
	-- Emprise de chaque zone, et sa porte : milieu, façade, largeur du passage (règles d'ouverture : shared/Zones). Hors de toute zone, le
	-- passage est libre : pont, rampes. La ville va jusqu'au pied de la falaise ; ses rues s'arrêtent à x = 180
	ZONES = {
		downtown = { minX = -170, maxX = 250, minZ = -88, maxZ = 150 },
		-- `shore` : là où finissent les planches ; au nord, l'eau
		docks = {
			minX = -170,
			maxX = 150,
			minZ = -190,
			maxZ = -104,
			shore = -172,
			gate = { x = 8, z = -104, turn = 0, width = 10 },
		},
		fair = { minX = 250, maxX = 440, minZ = -60, maxZ = 155, gate = { x = 250, z = 60, turn = -90, width = 20 } },
		hill = { minX = 175, maxX = 440, minZ = -335, maxZ = -130, gate = { x = 320, z = -130, turn = 0, width = 24 } },
		-- Le fond de la mer. `isBare` : sa porte est la vanne elle-même, sans arche ni vitre (Zones.isComing : pas encore bâtie)
		deep = {
			minX = -120,
			maxX = 150,
			minZ = -335,
			maxZ = -190,
			gate = { x = 8, z = -190, turn = 0, width = 14, isBare = true },
		},
	},

	-- Ateliers : un par joueur, en rang au sud, façade à `door`. `x`, `z`, `radius` : le disque où l'on verse ; `spawn` : là où l'on arrive,
	-- face au parc ; `room` : rayon, autour du seuil, où l'on change son équipe
	WORKSHOPS = {
		{ x = -45, z = 104, radius = 8, door = 118, spawn = 92, room = 14 },
		{ x = -15, z = 104, radius = 8, door = 118, spawn = 92, room = 14 },
		{ x = 15, z = 104, radius = 8, door = 118, spawn = 92, room = 14 },
		{ x = 45, z = 104, radius = 8, door = 118, spawn = 92, room = 14 },
	},
	-- Couleur de chaque atelier, dans l'ordre du rang : un arc-en-ciel
	WORKSHOP_TINTS = {
		Color3.fromRGB(255, 138, 31),
		Color3.fromRGB(255, 214, 10),
		Color3.fromRGB(75, 224, 75),
		Color3.fromRGB(31, 143, 255),
	},
	-- Place commune de secours, pour qui arrive quand les quatre sont pris : à montrer seulement ce jour-là. À l'écart du milieu, où poussera le haricot
	-- (Sky.SITES)
	SPARE = { x = 30, z = 78, radius = 7, door = 84, spawn = 66, room = 10 },

	-- Boutiques : `x`, `z`, `turn` : le bâtiment et sa façade ; `counter` : là où « E » montre les étagères, et jusqu'où l'on achète. Dans une
	-- boutique où l'on entre, c'est le milieu de la salle ; au kiosque, devant l'étal. Les étagères et leurs articles : Shelves
	SHOPS = {
		art = { x = 115, z = 96, turn = -90, counter = { x = 115, z = 96, radius = 14 } },
		kiosk = { x = -115, z = 96, turn = 90, counter = { x = -102, z = 94, radius = 17 } },
		prize = { x = 290, z = 141, turn = 180, counter = { x = 290, z = 141, radius = 14 } },
		fossil = { x = 401, z = -147, turn = -90, counter = { x = 401, z = -147, radius = 14 } },
		wreck = { x = -70, z = -210, turn = 180, counter = { x = -70, z = -210, radius = 14 } },
	},
	-- Distributeur de boulettes, au kiosque ; `x`, `z` : sa façade, tournée vers la place comme celle du kiosque
	DISPENSER = { x = -104, z = 106, turn = 90 },

	-- Devant le vieux bus de Mamie, sur les quais : une fois colorié, on y verse aussi son encre (Layout.vatAt)
	BUS_POUR = { x = -119.5, z = -122.8, radius = 7 },

	-- Lance-pierres : on y monte (`x`, `z`, `radius`), et l'on retombe en (`land`). Ils sont sur la place, près de l'Art Shop, mènent aux zones hautes, et
	-- portent le chiffre de leur zone `to`. Aucun ne ramène : on rentre à pied
	SLINGS = {
		{ id = "toFair", zone = "downtown", to = "fair", x = 100, z = 62, radius = 5, land = { x = 262, z = 60 } },
		{ id = "toHill", zone = "downtown", to = "hill", x = 116, z = 62, radius = 5, land = { x = 320, z = -144 } },
	},

	-- Personnages à compléter : `radius` est la distance à laquelle on leur rend une quête ; `places` : là où une allure
	-- (QuestList, `pose`) les emmène, sur sa rampe pour Sket, hors du passage pour Pigeon ; `name` : leur nom à l'écran ;
	-- `desk` : là où l'on rend la quête, si ce n'est pas autour de lui
	CHARACTERS = {
		-- Entre le parc et le skatepark
		sket = { name = "Sket", x = 82, z = -66, radius = 12, places = { skating = { x = 100, z = -65, radius = 14 } } },
		-- À l'entrée du tapis, à la hauteur du mur et de la palissade : plus au nord, ils le cacheraient depuis la page. Écarté, il se
		-- tient à côté du tapis
		pigeon = {
			name = "Pigeon",
			x = 2.4,
			z = -69,
			radius = 14,
			-- Tout le tapis, jusqu'au bout du pont : on lui parle aussi en revenant des quais
			desk = { x = 8, z = -79, radius = 17 },
			places = {
				aside = { x = -1.9, z = -63.6, radius = 9 },
				-- Sa tête retrouvée, il ne se remet pas en travers
				head = { x = -1.9, z = -63.6, radius = 9 },
			},
		},
		-- À l'ouest des quais, entre son bus et son silo
		mamie = {
			name = "Mamie Bombe",
			x = -134.5,
			z = -123.5,
			radius = 8.5,
			-- Jusque devant le bus : qui le colorie, ou y verse son encre, est déjà chez elle, où qu'il soit sur le rond
			desk = { x = -124, z = -129.2, radius = 15 },
		},
		-- À l'entrée de la fête : la première chose qu'on y voit
		zaza = { name = "Zaza", x = 266, z = 96, radius = 9 },
		-- En haut de la rampe, sur le chemin du nid
		rocky = { name = "Rocky", x = 288, z = -147, radius = 9 },
		-- À l'angle de l'immeuble vert, au bord de la ruelle : il n'est pas là (docs/design/explorer.md)
		smudge = { name = "Smudge", x = -113.5, z = 33, radius = 7 },
		-- En bas de la rampe, à gauche : la première chose qu'on voit au fond
		bob = { name = "Captain Bob", x = -36, z = -224, radius = 9 },
	},
	-- Là où retombe qui s'envole quand la baleine éternue : au bout du récif, pas plus près de l'atelier que la langue (Balance.sneeze)
	SNEEZE = { x = -84, z = -270 },
	-- Le silo de Mamie Bombe, à l'ouest du bus. `width` : largeur du dessin en studs
	SILO = { x = -152, z = -146, turn = 26, width = 34 },
	-- Le mur des grands dessins, entre la page et la rivière, à gauche du chemin du pont. `late` : celui qui n'a son cadre qu'une fois sa zone ouverte
	WALL = { x = -28.4, z = -66, slots = 6, late = { leviathan = "deep", dragonvolant = "sky" } },

	-- Rivière d'est en ouest ; seul le pont la franchit
	RIVER = { z = -96, halfWidth = 7 },
	-- Le pont, là depuis toujours : `halfWidth` du passage, `reach` : demi-longueur du tablier
	BRIDGE = { x = 8, z = -96, halfWidth = 5, reach = 11 },
	-- Les quais, de l'autre côté du pont : leur plancher et la hauteur de son dessus ; `north` : le bord du bassin, sur toute leur largeur
	QUAY = { minX = -170, maxX = 150, south = -104, north = -172, y = 0.5 },
	-- La jetée, dans l'axe du pont, mène au pied de la vanne ; la suite, une fois The Deep End bâtie : TERRACES, `deepJetty` et `deepSill`
	JETTY = { x = 8, halfWidth = 5, north = -184 },
	-- La vanne et son barrage (`y` : le dessus) ; `width` : largeur du dessin vu de la page (Sluice.pose)
	SLUICE = { x = 8, y = 6.2, z = -194, width = 50 },

	-- Grands repères, un par zone, visibles de la ville : milieu et rayon au sol. Rien d'autre ne s'y pose
	LANDMARKS = {
		{ id = "crane", zone = "docks", x = -70, z = -164, radius = 7 },
		{ id = "wheel", zone = "fair", x = 406, z = 2, radius = 28 },
		{ id = "volcano", zone = "hill", x = 208, z = -280, radius = 30 },
		-- Fixe et tournée vers le sud ; `wide`, `tall` : la taille de l'image, debout sur le fond
		{ id = "whale", zone = "deep", x = 92, z = -309, radius = 9, wide = 110, tall = 62 },
	},
	-- Terrains réservés aux immeubles et aux décors de fond : ni page, ni passage, ni personnage n'y tombe
	BLOCKS = {
		{ zone = "downtown", minX = -170, maxX = -148, minZ = -84, maxZ = 80 },
		{ zone = "downtown", minX = -100, maxX = 100, minZ = 134, maxZ = 150 },
		{ zone = "downtown", minX = 136, maxX = 186, minZ = 80, maxZ = 150 },
		{ zone = "downtown", minX = 186, maxX = 240, minZ = -84, maxZ = -40 },
		{ zone = "downtown", minX = 186, maxX = 240, minZ = 80, maxZ = 150 },
		{ zone = "fair", minX = 310, maxX = 436, minZ = 126, maxZ = 152 },
		{ zone = "hill", minX = 250, maxX = 436, minZ = -332, maxZ = -314 },
	},

	-- Décor à colorier : `radius` est la distance à laquelle le pinceau le touche, `turn` son orientation en degrés ; `reach` : de
	-- combien la peinture l'atteint au-delà (Balance.sceneryReach sinon) ; `leap` : saut hors norme par-dessus la rivière, vers sa façade
	-- (`side` = -1 : vers son dos), qui retombe toujours au même endroit, dans la zone `to` si elle est ouverte ; `spill` : rayon de sa
	-- tache de couleur ; `flat` : un raccourci, dessiné à plat là où il servira, de (x, z) à `top` ; peint, il se lève et l'on y monte
	SCENERY = {
		{ id = "ramp1", kind = "ramp", x = 100, z = -69, radius = 10, turn = 0, scale = 1 },
		-- Entre le parc et le skatepark : elle lance d'une page sur l'autre, dans les deux sens
		{ id = "ramp2", kind = "ramp", x = 81.5, z = 2, radius = 9, turn = 90, scale = 1.1, reach = 1 },
		-- La méga rampe de Sket : prise depuis la ville, elle lance jusque sur la page du quai. Courte portée : elle ne se peint pas
		{
			id = "ramp3",
			kind = "ramp",
			x = 34,
			z = -71,
			radius = 10,
			turn = 0,
			scale = 1.35,
			reach = 1,
			leap = { distance = 48, height = 44, side = -1, to = "docks" },
		},
		{ id = "bus", kind = "bus", x = -118, z = -134, radius = 12, turn = 14, scale = 1 },
		-- Entre les ateliers et la page : à courte portée, pour ne pas boire l'encre de qui passe
		{ id = "truck", kind = "truck", x = -60, z = 74, radius = 11, turn = 14, scale = 0.85, reach = 5 },
		{ id = "hoop", kind = "hoop", x = -97, z = -38, radius = 11, turn = 60, scale = 1.2 },
		-- La sono de la fête, entre ses deux pages : on choisit où farmer
		{ id = "speakers", kind = "speakers", x = 392, z = 57, radius = 12, turn = -90, scale = 1 },
		{ id = "tower", kind = "tower", x = 152, z = -64, radius = 9, turn = -24, scale = 1 },
		-- Le raccourci du quai : elle renvoie le joueur sur le parc, par-dessus la page et la rivière
		{
			id = "ramp4",
			kind = "ramp",
			x = -12,
			z = -161.5,
			radius = 6,
			turn = 0,
			scale = 1,
			reach = 3,
			leap = { distance = 118, height = 40, to = "downtown" },
			spill = 9,
		},
		-- Du pied de la falaise à la fête (il faut quand même sa porte)
		{
			id = "ladder",
			kind = "ladder",
			x = 238,
			z = -12,
			radius = 6,
			turn = 90,
			scale = 1,
			flat = true,
			top = { x = 251, z = -12 },
			width = 7,
		},
		-- Du bout des quais au toit des conteneurs
		{
			id = "planks",
			kind = "planks",
			x = 30,
			z = -164,
			radius = 6,
			turn = 90,
			scale = 1,
			reach = 3,
			flat = true,
			top = { x = 71, z = -164 },
			width = 7,
		},
	},

	-- Petits décors en couleur, par petites scènes : `image` de assets/art/ambiance, `turn` en degrés : la
	-- façade au repos, vers la page et l'atelier (PropView la fait pivoter au besoin) ; `y` : hauteur de son pied, le sol sinon.
	-- On passe à travers
	PROPS = {
		-- Le vide-grenier, devant le kiosque : tout est à vendre, personne n'achète
		{ image = "canape", x = -122, z = 62, turn = 62, scale = 1.35 },
		{ image = "lampadaire", x = -131, z = 68, turn = 66, scale = 1.5 },
		{ image = "pneus", x = -110, z = 56, turn = 40, scale = 1.4 },
		{ image = "caddie", x = -127, z = 76, turn = 76, scale = 1.2 },
		-- La borne qui fuit arrose la botte, à côté
		{ image = "borne", x = -104, z = 66, turn = 40, scale = 1.3 },
		{ image = "botte", x = -97, z = 62, turn = 34, scale = 1.2 },
		-- Le quai : un canapé pour pêcher, et la prise du jour au bout de la ligne (QuayView tient la canne)
		{ image = "canape", x = -48, z = -166, turn = 14, scale = 1.4 },
		{ image = "botte", x = -38, z = -178, y = 2.2, turn = 10, scale = 1.1 },
		-- Le caddie tombé à l'eau, sous les yeux de la borne qui fuit
		{ image = "borne", x = 20, z = -168, turn = -8, scale = 1.3 },
		{ image = "caddie", x = 28, z = -179, y = -1.6, turn = -14, scale = 1.3 },
	},

	-- Sols en hauteur hors des pages (toits, rampes d'accès), alignés sur les axes : { x, z, halfX, halfZ, y }, `y` au centre ; `climbX`,
	-- `climbZ` : ce qu'on monte par stud vers +x et vers +z. Le premier qui porte un point l'emporte : du plus petit au plus grand ; `id`,
	-- `zone` : pour le constructeur de la carte
	TERRACES = {
		-- La jetée jusqu'à la vanne, le seuil sous elle, puis la descente au fond de la mer
		{ id = "deepJetty", zone = "deep", x = 8, z = -187, halfX = 5, halfZ = 3, y = 0.5 },
		{ id = "deepSill", zone = "deep", x = 8, z = -193.5, halfX = 8, halfZ = 3.5, y = 0.5 },
		{ id = "deepRamp", zone = "deep", x = 8, z = -218.5, halfX = 8, halfZ = 21.5, y = -5.75, climbZ = 12.5 / 43 },
		-- Le nid, perché au bord de la colline, et sa passerelle depuis la prairie
		{ id = "nest", zone = "hill", x = 205.5, z = -178.5, halfX = 30.5, halfZ = 36.5, y = 43.6 },
		{ id = "nestWalk", zone = "hill", x = 251, z = -150, halfX = 15, halfZ = 5, y = 39.8, climbX = -7.6 / 30 },
		-- Les conteneurs, leur escalier le long du quai et son palier
		{ id = "containers", zone = "docks", x = 110, z = -139, halfX = 40, halfZ = 33, y = 11.6 },
		{ id = "stairsTop", zone = "docks", x = 65.25, z = -153, halfX = 4.75, halfZ = 3, y = 11.6 },
		{ id = "stairs", zone = "docks", x = 65.25, z = -129, halfX = 4.75, halfZ = 21, y = 6.05, climbZ = -11.1 / 42 },
		-- Les deux grandes rampes, et ce où elles mènent
		{ id = "fairRamp", x = 220, z = 60, halfX = 30, halfZ = 10, y = 8, climbX = 16 / 60 },
		{ id = "hillRamp", x = 320, z = -95, halfX = 12, halfZ = 35, y = 26, climbZ = -20 / 70 },
		{ id = "fair", zone = "fair", x = 345, z = 47.5, halfX = 95, halfZ = 107.5, y = 16 },
		{ id = "hill", zone = "hill", x = 307.5, z = -232.5, halfX = 132.5, halfZ = 102.5, y = 36 },
		{ id = "deep", zone = "deep", x = 15, z = -266.5, halfX = 135, halfZ = 68.5, y = -12 },
	} :: { Terrace },

	-- Le bas des murs invisibles, sous le fond de la mer : partis de 0, on passerait dessous
	WALL_LOW = -20,
	-- Murs invisibles, du sol au ciel : { name, x de ... à, z de ... à }. "Bank" s'ouvre le temps d'un saut par-dessus la rivière (BoostView).
	-- `glide` : s'ouvre pendant un vol en planeur (GlideView), entre la colline, la ville, la fête et les quais ; le tour du monde, le bassin et le fond de la
	-- mer restent fermés. `untilBuilt` : tombe quand cette zone est bâtie. La liste du moment : Zones.walls
	WALLS = {
		{ name = "Edge", minX = -175, maxX = -170, minZ = -190, maxZ = 155 },
		{ name = "Edge", minX = -170, maxX = 250, minZ = 150, maxZ = 155 },
		{ name = "Edge", minX = 250, maxX = 440, minZ = 155, maxZ = 160 },
		{ name = "Edge", minX = 440, maxX = 445, minZ = -335, maxZ = 160 },
		{ name = "Edge", minX = 170, maxX = 445, minZ = -340, maxZ = -335 },
		{ name = "Edge", minX = 170, maxX = 175, minZ = -335, maxZ = -125, glide = true },
		{ name = "Edge", minX = 150, maxX = 155, minZ = -190, maxZ = -103, glide = true },
		{ name = "Bank", minX = -170, maxX = 3, minZ = -103, maxZ = -89, glide = true },
		{ name = "Bank", minX = 13, maxX = 255, minZ = -103, maxZ = -89, glide = true },
		{ name = "Basin", minX = -170, maxX = 3, minZ = -190, maxZ = -172 },
		{ name = "Basin", minX = 13, maxX = 150, minZ = -190, maxZ = -172 },
		{ name = "Basin", minX = 3, maxX = 13, minZ = -190, maxZ = -184, untilBuilt = "deep" },
		-- Le vide entre la ville, la fête et la colline
		{ name = "Edge", minX = 250, maxX = 255, minZ = -89, maxZ = -60, glide = true },
		{ name = "Edge", minX = 250, maxX = 308, minZ = -65, maxZ = -60, glide = true },
		{ name = "Edge", minX = 332, maxX = 440, minZ = -65, maxZ = -60, glide = true },
		{ name = "Edge", minX = 303, maxX = 308, minZ = -130, maxZ = -60, glide = true },
		{ name = "Edge", minX = 332, maxX = 337, minZ = -130, maxZ = -60, glide = true },
		{ name = "Edge", minX = 175, maxX = 308, minZ = -130, maxZ = -125, glide = true },
		{ name = "Edge", minX = 332, maxX = 440, minZ = -130, maxZ = -125, glide = true },
		-- Autour du fond de la mer ; au sud, il ne s'ouvre que sous la vanne. Le dernier : on ne passe pas derrière la baleine, son image cacherait le joueur ;
		-- il s'arrête au bord de sa langue, là où elle monte dans sa gueule
		{ name = "Deep", minX = -125, maxX = -120, minZ = -340, maxZ = -190 },
		{ name = "Deep", minX = 150, maxX = 155, minZ = -340, maxZ = -190 },
		{ name = "Deep", minX = -120, maxX = 150, minZ = -340, maxZ = -335 },
		{ name = "Deep", minX = -120, maxX = 0, minZ = -198, maxZ = -190 },
		{ name = "Deep", minX = 16, maxX = 150, minZ = -198, maxZ = -190 },
		{ name = "Deep", minX = 37, maxX = 150, minZ = -335, maxZ = -301 },
	},
}

type Terrace = {
	x: number,
	z: number,
	halfX: number,
	halfZ: number,
	y: number,
	climbX: number?,
	climbZ: number?,
	id: string?,
	zone: string?,
}

-- Un compagnon ne se tient pas sur un sol à plus de tant de studs au-dessus ou au-dessous de celui de son joueur
local LEDGE = 3
-- Feuilles des pages, données par Fields au chargement : `groundAt` les connaît sans que les deux modules se demandent l'un l'autre
local sheets: { Terrace } = {}
-- Le ciel (shared/Sky), s'il est là : son emprise `area`, sa cuve `vat`, la hauteur `y` de ses îles, et `holds(x, z)`, ce que la route peinte y porte en ce moment
local air: any = nil
-- Hors des îles et de la route, le sol du ciel est à tant de studs plus bas : personne ne s'y tient
local VOID = 60

-- Cette méthode permet de déclarer les pages du monde, dont le dessus porte joueurs, troupe et ombres.
function Layout.setSheets(list: { Terrace })
	sheets = list
end

-- Cette méthode permet de déclarer le ciel, où seuls portent les îles et la route.
function Layout.setAir(place: { area: any, vat: any, y: number })
	air = { area = place.area, vat = place.vat, y = place.y, holds = nil }
end

-- Cette méthode permet de dire au plan ce que porte la route peinte : `holds(x, z)`, celle que connaît ce serveur, ou ce client.
function Layout.setRoad(holds: (number, number) -> boolean)
	if air then
		air.holds = holds
	end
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

-- Cette méthode permet de connaître l'atelier d'un joueur par son numéro ; la place commune s'il n'en a pas (0, ou pas encore connu).
function Layout.workshop(index: number?)
	return Layout.WORKSHOPS[index or 0] or Layout.SPARE
end

-- Cette méthode permet de savoir si un joueur est chez lui, là où il change son équipe.
function Layout.atHome(x: number, z: number, index: number?): boolean
	local shop = Layout.workshop(index)
	return Layout.inside({ x = shop.x, z = (shop.z + shop.door) / 2, radius = shop.room }, x, z)
end

-- Cette méthode permet de situer le premier dessin d'un nouveau joueur, au bord de la page, devant son atelier.
function Layout.welcomeAt(index: number?): { x: number, z: number }
	local welcome = Layout.WELCOME
	return { x = math.clamp(Layout.workshop(index).x, -welcome.reach, welcome.reach), z = welcome.z }
end

-- Cette méthode permet de savoir dans quelle cuve verse un joueur en (x, z) : "home" (son atelier, `index`), "bus" s'il l'a colorié
-- (`hasBus`), "sky" sur l'île de départ du ciel, ou nil.
function Layout.vatAt(x: number, z: number, hasBus: boolean, index: number?): string?
	if Layout.inside(Layout.workshop(index), x, z) then
		return "home"
	elseif air and Layout.inside(air.vat, x, z) then
		return "sky"
	end
	return if hasBus and Layout.inside(Layout.BUS_POUR, x, z) then "bus" else nil
end

-- Cette méthode permet de trouver la cuve la plus proche de (x, z), mêmes noms que `vatAt`, lorsque les pots sont pleins.
function Layout.nearestVat(x: number, z: number, hasBus: boolean, index: number?): string
	local shop, bus = Layout.workshop(index), Layout.BUS_POUR
	local isBusNearer = (x - bus.x) ^ 2 + (z - bus.z) ^ 2 < (x - shop.x) ^ 2 + (z - shop.z) ^ 2
	return if hasBus and isBusNearer then "bus" else "home"
end

-- Cette méthode permet de trouver la boutique dont le comptoir est à portée d'un joueur en (x, z) ; nil : aucune.
function Layout.shopAt(x: number, z: number): string?
	for id, shop in Layout.SHOPS do
		if Layout.inside(shop.counter, x, z) then
			return id
		end
	end
	return nil
end

-- Au bord commun de deux zones, la plus lointaine l'emporte : c'est là qu'est sa porte
local FAR_FIRST = { "sky", "deep", "hill", "fair", "docks", "downtown" }

-- Cette méthode permet de savoir dans quelle zone est un point ; nil entre deux zones (pont, rampes).
function Layout.zoneAt(x: number, z: number): string?
	for _, id in FAR_FIRST do
		local zone = (Layout.ZONES :: any)[id]
		-- Le ciel n'est là que dans Studio
		if zone and x >= zone.minX and x <= zone.maxX and z >= zone.minZ and z <= zone.maxZ then
			return id
		end
	end
	return nil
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

-- Cette méthode permet de savoir si un point est sur le tablier du pont, au-dessus de l'eau.
local function onBridge(x: number, z: number): boolean
	local bridge = Layout.BRIDGE
	return math.abs(x - bridge.x) <= bridge.halfWidth
		and z < Layout.RIVER.z + Layout.RIVER.halfWidth
		and z > bridge.z - bridge.reach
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

-- Cette méthode permet de savoir si un point est sur un vrai sol en hauteur, page, terrasse ou île : là, le pinceau ne pose pas de route.
function Layout.hasFloor(x: number, z: number): boolean
	return topOf(sheets, x, z) ~= nil or topOf(Layout.TERRACES, x, z) ~= nil
end

-- Cette méthode permet de savoir si un point est dans l'emprise du ciel.
local function inAir(x: number, z: number): boolean
	local area = air and air.area
	return area ~= nil and x >= area.minX and x <= area.maxX and z >= area.minZ and z <= area.maxZ
end

-- Cette méthode permet de connaître la hauteur de ce qui porte un décor posé en un point : une terrasse, les planches du quai, sinon le terrain.
function Layout.floorAt(x: number, z: number): number
	return topOf(Layout.TERRACES, x, z) or if Layout.onQuay(x, z) then Layout.QUAY.y else Layout.GROUND_Y
end

-- Cette méthode permet de situer le haut de la pente d'un raccourci (SCENERY, `flat`) : là où commence le sol d'en haut, pas un pas plus loin, sinon on
-- buterait sur le bord. Renvoie x, z et la hauteur.
function Layout.slopeTop(spot): (number, number, number)
	local top = spot.top
	local high = Layout.floorAt(top.x, top.z)
	for step = 1, 200 do
		local x, z = spot.x + (top.x - spot.x) * step / 200, spot.z + (top.z - spot.z) * step / 200
		if Layout.floorAt(x, z) >= high - 0.01 then
			return x, z, high
		end
	end
	return top.x, top.z, high
end

-- Cette méthode permet de connaître la hauteur du sol sous un point (page, terrasse, pont, quai ou terrain) lorsqu'on y pose une ombre
-- ou un gribouillis.
function Layout.groundAt(x: number, z: number): number
	local top = topOf(sheets, x, z) or topOf(Layout.TERRACES, x, z)
	if top then
		return top
	elseif inAir(x, z) then
		return if air.holds and air.holds(x, z) then air.y else air.y - VOID
	elseif onBridge(x, z) then
		return 1
	end
	return (if Layout.onQuay(x, z) then Layout.QUAY.y else Layout.GROUND_Y) + 0.1
end

-- Cette méthode permet de savoir si quelque chose porte un point : toujours, sauf dans le vide du ciel, hors des îles et de la route.
function Layout.isHeld(x: number, z: number): boolean
	return not inAir(x, z) or Layout.hasFloor(x, z) or (air.holds ~= nil and air.holds(x, z))
end

-- Cette méthode permet de connaître la hauteur où marche un gribouillis : le sol, sauf au-dessus du vide du ciel, qu'il franchit d'un bond sans tomber.
function Layout.treadAt(x: number, z: number): number
	if inAir(x, z) and not Layout.hasFloor(x, z) then
		return air.y
	end
	return Layout.groundAt(x, z)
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
