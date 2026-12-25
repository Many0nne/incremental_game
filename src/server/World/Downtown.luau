-- Downtown, la petite ville au centre de la cuvette : des rues, des trottoirs et des immeubles alignés autour d'un parc, dont la page est la pelouse ;
-- la place des ateliers au sud, l'Art Shop et le kiosque à ses deux bouts, la ruelle à l'ouest, le skatepark à l'est, la rivière au nord.
-- Les façades des ateliers, propres à qui les occupe, sont au client (WorkshopView).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Glide = require(Shared:WaitForChild("Glide"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Zones = require(Shared:WaitForChild("Zones"))
local SceneryModel = require(Shared:WaitForChild("Models"):WaitForChild("SceneryModel"))
local CardModel = require(Shared:WaitForChild("Models"):WaitForChild("CardModel"))
local Here = ServerScriptService:WaitForChild("Server"):WaitForChild("World")
local Build = require(Here:WaitForChild("Build"))
local Scenes = require(Here:WaitForChild("Scenes"))

local Downtown = {}

-- Palette de assets/art/vues/ambiance_downtown.png
local SOIL = Color3.fromRGB(241, 233, 214)
-- Trois matières franches, cernées d'un trait ; la page reste ce qu'il y a de plus clair
local ROAD, WALK = Color3.fromRGB(128, 136, 158), Color3.fromRGB(188, 178, 166)
local TILE, TILE_ALT = Color3.fromRGB(247, 188, 122), Color3.fromRGB(232, 160, 92)
local LAWN = Color3.fromRGB(132, 206, 104)
local CONCRETE, COURT = Color3.fromRGB(170, 178, 198), Color3.fromRGB(255, 170, 104)
-- Les tuiles de l'Art Shop, un rang sur deux : le violet de sa porte
local ROOF, ROOF_DARK = Color3.fromRGB(150, 108, 250), Color3.fromRGB(124, 82, 226)
local LINE = Build.LINE
-- Largeur de la palette de l'Art Shop, et de combien elle s'écarte vers le nord : au milieu, elle cacherait la porte de la fête
local SIGN, SIGN_ASIDE = 13, -9
local LAYER = Build.LAYER

-- Dalles, de la plus basse à la plus haute : { x de, à, z de, à, hauteur, couleur, cernée ? }
local SLABS = {
	-- Le parc : la page est posée sur sa pelouse, qui court jusqu'au pied de la falaise
	{ -85, 249, -69, 69, 0.03, LAWN },
	-- Les trottoirs : le long de la grande rue, à l'ouest, au bord de l'eau, et entre le parc et le skatepark
	{ -85, 190, 68.5, 72, LAYER.walk, WALK, true },
	{ -149, -93.5, -69, 84, LAYER.walk, WALK, true },
	{ -149, 188, -87.4, -69, LAYER.walk, WALK, true },
	-- La ruelle, et le terrain de basket devant le panier
	{ -148, -94, -12, 32, LAYER.road, CONCRETE, true },
	{ -114, -94, -52, -28, LAYER.road, COURT, true },
	-- Le skatepark : une cuvette de béton
	{ 89, 182, -45, 25, LAYER.road, CONCRETE, true },
	-- Le vide-grenier, sur son tapis
	{ -136, -96, 52, 80, LAYER.road, Color3.fromRGB(255, 150, 150), true },
	-- Au pied de la grande rampe
	{ 180, 190, 46, 84, LAYER.road, Color3.fromRGB(176, 146, 255) },
	-- Du parc au pont
	{ 3, 13, -69, -58, LAYER.road, WALK },
	-- La place des ateliers, d'une boutique à l'autre
	{ -135.5, 136, 84, 135, LAYER.walk, TILE, true },
	-- Un square à chaque bout de leur rangée
	{ -87, -58, 104, 134, LAYER.road + 0.01, LAWN, true },
	{ 58, 87, 104, 134, LAYER.road + 0.01, LAWN, true },
}
-- Ses grandes dalles, une sur deux : coin, côté, colonnes et rangs
local TILES = { x = -133, z = 85, side = 16.8, columns = 16, rows = 3 }
-- Les deux rues : la grande passe devant les ateliers et mène à la rampe de la fête, l'autre longe la ruelle jusqu'à la rivière
local ROADS = { { -93.5, 180, 72, 84 }, { -93.5, -85.4, -69, 72 } }
-- Passages piétons : { milieu x, z, longueur le long de la rue, demi-largeur de la rue, la rue va-t-elle vers x }
local CROSSINGS = {
	{ x = -30, z = 78, long = 14, half = 4.8, isAlongX = true },
	{ x = 30, z = 78, long = 14, half = 4.8, isAlongX = true },
	{ x = 108, z = 78, long = 14, half = 4.8, isAlongX = true },
	{ x = -89.4, z = 10, long = 14, half = 3.2, isAlongX = false },
}

-- Un seul regard à la fois dans le cadre : le balcon (étage c), le garage (rez-de-chaussée b) et le chat du toit (a) ont des yeux, d'où leur rareté.
-- Un seul motif d'étage par immeuble, sauf derrière les ateliers : chaque motif de plus est un appel de rendu de plus, vu de l'arrivée.
-- Rangées d'immeubles : `x`, `z` le milieu de la rangée, façade tournée vers `turn`. Chaque immeuble : { couleur, rez-de-chaussée (une lettre par
-- colonne), étages « lettre + nombre », toit, sa colonne }. Vers le nord-est, rien de haut : la vue va de la place à la fête et au volcan
local ROWS = {
	-- Derrière les ateliers : la silhouette de la ville
	{
		x = 6.25,
		z = 135,
		turn = 180,
		list = {
			-- Derrière l'Art Shop
			{ "purple", "ad", "a2", "b", 2 },
			{ "orange", "bd", "d1a1", "b", 1 },
			{ "blue", "d", "a2b1", "a", 1 },
			{ "yellow", "cd", "b3", nil, 2 },
			{ "pink", "a", "d2", "b", 1 },
			{ "green", "dc", "a2d2", "b", 1 },
			{ "orange", "d", "c1a1", nil, 1 },
			{ "purple", "cd", "b2", "b", 2 },
			{ "yellow", "a", "d3b1", "b", 1 },
			{ "blue", "da", "a3", nil, 1 },
			{ "pink", "d", "a2", "b", 1 },
			{ "orange", "ad", "d2a2", "b", 2 },
			{ "green", "c", "b2", nil, 1 },
			-- Derrière le kiosque
			{ "blue", "ad", "b2", "b", 1 },
			{ "pink", "d", "a1", "b", 1 },
		},
	},
	-- Le long de la rue de l'ouest, au fond de la ruelle
	{
		x = -149,
		z = -2,
		turn = 90,
		list = {
			{ "orange", "dc", "a3", "a", 1 },
			{ "blue", "c", "b4", nil, 1 },
			{ "pink", "ad", "d4", "b", 2 },
			{ "yellow", "d", "a2", "b", 1 },
			{ "purple", "ad", "b3", nil, 1 },
			{ "green", "c", "b3", "b", 1 },
			{ "orange", "da", "d3", "b", 2 },
			{ "blue", "d", "a3", nil, 1 },
			{ "pink", "c", "b2", "b", 1 },
		},
	},
	-- Derrière le kiosque
	{
		x = -135,
		z = 116,
		turn = 90,
		list = {
			{ "yellow", "dc", "a2", "b", 2 },
			{ "green", "c", "d3", nil, 1 },
			{ "purple", "ad", "b2", "b", 1 },
		},
	},
	-- Les deux murs de la ruelle : bas, on voit la rue par-dessus
	{
		x = -124,
		z = -13,
		turn = 0,
		isBoth = true,
		list = { { "pink", "da", "a1", "a", 1 }, { "blue", "d", "a1", nil, 1 } },
	},
	{ x = -130, z = 33, turn = 180, isBoth = true, list = { { "green", "cd", "d1", "b", 2 } } },
	-- Le coin nord-ouest, au bord de l'eau
	{ x = -127, z = -62, turn = 0, list = { { "purple", "c", "a2", nil, 1 }, { "orange", "da", "b1", "b", 1 } } },
	-- À l'est de l'Art Shop : bas, en retrait, pour ne pas cacher la porte de la fête
	{ x = 161, z = 104, turn = 180, list = { { "blue", "ad", "a1", "b", 1 }, { "yellow", "dc", "d1", nil, 2 } } },
	-- Au pied de la falaise
	{
		x = 213,
		z = 86,
		turn = 180,
		list = {
			{ "pink", "dc", "b2", "b", 1 },
			{ "purple", "c", "d1", "b", 1 },
			{ "orange", "d", "a2", nil, 1 },
		},
	},
	{ x = 213, z = -44, turn = 0, list = {
		{ "green", "ad", "a1", "b", 2 },
		{ "blue", "dc", "b2", "b", 1 },
	} },
}

-- Mobilier : une raison chacun. L'ombre d'un arbre au bord de la pelouse, une lampe à chaque coin de rue, un banc face à la page
local FURNITURE = {
	{ image = "ville/arbre", x = -80, z = -52, width = 9.6, solid = 1 },
	{ image = "ville/arbre", x = -79, z = -26, width = 8.8, solid = 1 },
	{ image = "ville/arbre", x = -80, z = 24, width = 9.6, solid = 1 },
	{ image = "ville/arbre", x = -79, z = 61, width = 10.4, solid = 1 },
	{ image = "ville/arbre", x = -60, z = -63, width = 8.8, solid = 1 },
	-- Pas plus à l'ouest : il cacherait qui est au pied du haricot (Sky.SITES)
	{ image = "ville/arbre", x = 128, z = 40, width = 10.4, solid = 1 },
	{ image = "ville/arbre", x = 60, z = -64, width = 8, solid = 1 },
	{ image = "ville/arbre", x = 170, z = 44, width = 9.6, solid = 1 },
	{ image = "ville/arbre", x = 140, z = 48, width = 8.8, solid = 1 },
	{ image = "ville/arbre", x = 206, z = 32, width = 9.6, solid = 1 },
	{ image = "ville/arbre", x = 226, z = 20, width = 8.8, solid = 1 },
	{ image = "ville/arbre", x = 204, z = -24, width = 8.8, solid = 1 },
	{ image = "ville/arbre", x = 132, z = 90, width = 8.8, solid = 1 },
	-- Les deux squares : leurs arbres au fond, sinon ils couperaient la vue de qui arrive ; le banc regarde le parc
	{ image = "ville/arbre", x = -65, z = 129, width = 10.4, solid = 1 },
	{ image = "ville/arbre", x = -80, z = 127, width = 9.6, solid = 1 },
	{ image = "ville/banc", x = -72.5, z = 118, turn = 180, width = 7, solid = 1.6 },
	{ image = "ville/arbre", x = 65, z = 129, width = 10.4, solid = 1 },
	{ image = "ville/arbre", x = 80, z = 127, width = 9.6, solid = 1 },
	{ image = "ville/banc", x = 72.5, z = 118, turn = 180, width = 7, solid = 1.6 },
	{ image = "ville/banc", x = -76.5, z = -6, turn = 90, width = 7, solid = 1.6 },
	{ image = "ville/banc", x = -76.5, z = 42, turn = 90, width = 7, solid = 1.6 },
	{ image = "ville/banc", x = 77, z = 18, turn = -90, width = 7, solid = 1.6 },
	{ image = "ville/banc", x = 77, z = -30, turn = -90, width = 7, solid = 1.6 },
	{ image = "ville/banc", x = 150, z = 34, width = 7, solid = 1.6 },
	{ image = "ville/reverbere", x = -96, z = 48, width = 5, solid = 0.6 },
	{ image = "ville/reverbere", x = -96, z = -22, width = 5, solid = 0.6 },
	{ image = "ville/reverbere", x = -96, z = -56, width = 5, solid = 0.6 },
	{ image = "ville/reverbere", x = -46, z = 70.4, width = 5, solid = 0.6 },
	{ image = "ville/reverbere", x = 46, z = 70.4, width = 5, solid = 0.6 },
	{ image = "ville/reverbere", x = 88, z = 86, width = 5, solid = 0.6 },
	{ image = "ville/reverbere", x = -90, z = 86, width = 5, solid = 0.6 },
	{ image = "ville/reverbere", x = 178, z = 46, width = 5, solid = 0.6 },
	{ image = "ville/reverbere", x = 178, z = 87, width = 5, solid = 0.6 },
	-- Le bus de Mamie passait par là
	{ image = "ville/arret_bus", x = 62, z = 70, width = 13, solid = 2 },
	-- Une poubelle pleine au fond de la ruelle : elle a des yeux
	{ image = "ambiance/poubelle", x = -145, z = -5, width = 5, solid = 1.4 },
	{ image = "ville/kiosque", x = Layout.SHOPS.kiosk.x, z = Layout.SHOPS.kiosk.z, turn = 90, width = 17, solid = 5 },
}
-- Clôtures : le long de l'eau, d'où l'on tomberait ; et un côté du parc, celui de la rue
local FENCES = {
	{ -149, -87.4, -0.6, -87.4 },
	{ 16.6, -87.4, 188, -87.4 },
	{ -84.4, -60, -84.4, 2 },
	{ -84.4, 18, -84.4, 60 },
}
-- Au pied de la colline, bien plus haut que ses immeubles : un planeur passe par-dessus eux (Glide.TAG)
local HILL_FILL = { 188.8, 250, -89, -45 }
-- Ce qui est derrière un décor est plein, sans qu'on le voie : { x de, à, z de, à }. À chaque ouverture, un muret ou une clôture dit pourquoi on
-- ne passe pas
local FILLS = {
	{ -170, -149, -89, 80 },
	{ -170, -135.5, 80.8, 150 },
	{ -56, 56, 120.3, 135 },
	{ -137, 150, 147, 150 },
	{ 136.8, 250, 116, 150 },
	{ 188, 250, 98, 116 },
	{ 238, 250, 87, 98 },
	HILL_FILL,
}
-- Murets : ceux du skatepark, tagués, puis ceux qui ferment la ville entre deux rangées ; { x, z, longueur, turn, dessins }
local LOW_WALLS = {
	{ x = 128, z = -45, long = 58, turn = 0, tags = { "crane", "boombox", "oeil", "skate", "rat" } },
	{ x = 182, z = -8, long = 56, turn = -90, tags = { "bombe", "requin", "crane", "truck" } },
	{ x = -142, z = 80, long = 14, turn = 180, tags = { "chat" } },
	{ x = 136, z = 119.5, long = 31, turn = -90, tags = { "rat", "banane" } },
	{ x = 187.4, z = 95, long = 18, turn = -90, tags = { "oeil" } },
	{ x = 244, z = 86, long = 12, turn = 180, tags = { "crane" } },
	{ x = 188, z = -71.6, long = 31, turn = -90, tags = { "requin", "skate" } },
	{ x = 244, z = -44, long = 12, turn = 0, tags = { "bombe" } },
}
-- Panneaux : aux carrefours, et là où l'on hésite ; aucun devant les ateliers, on y arrive pour voir le monde
local GATES = Layout.ZONES
local SIGNS = {
	docks = { text = "DOCKS", x = GATES.docks.gate.x, z = GATES.docks.gate.z, color = Build.ZONES.docks },
	fair = { text = "FAIR", x = GATES.fair.gate.x, z = GATES.fair.gate.z, color = Build.ZONES.fair },
	shop = { text = "ART SHOP", x = Layout.SHOPS.art.x, z = Layout.SHOPS.art.z, color = Color3.fromRGB(255, 154, 168) },
	balls = {
		text = "PAPER BALLS",
		x = Layout.SHOPS.kiosk.x,
		z = Layout.SHOPS.kiosk.z,
		color = Color3.fromRGB(160, 110, 255),
	},
	skate = { text = "SKATEPARK", x = 135, z = -10, color = Color3.fromRGB(255, 138, 31) },
	alley = { text = "ALLEY", x = -118, z = 10, color = Color3.fromRGB(110, 118, 142) },
}
local POSTS = {
	{ x = -84, z = 87, signs = { "balls", "alley" } },
	{ x = 92, z = 66, signs = { "fair", "skate", "shop" } },
	{ x = 20, z = -80, signs = { "docks" } },
}

-- Cette méthode permet de creuser la rivière et d'y jeter le pont.
local function buildRiver(kit, folder: Folder)
	local z, half = Layout.RIVER.z, Layout.RIVER.halfWidth
	local land = Layout.ZONES.downtown
	local span, middle = land.maxX - land.minX + 60, (land.minX + land.maxX) / 2
	kit:add({
		shape = "box",
		size = Vector3.new(span, 0.06, half * 2),
		at = CFrame.new(middle, 0.04, z),
		color = ModelKit.RIVER_PAPER,
		name = "River",
	})
	local random = Random.new(3)
	for _, bank in { -1, 1 } do
		-- Berges au trait, un peu tremblées
		local x, y = middle - span / 2, z + bank * half
		while x < middle + span / 2 do
			local nextX, nextY = x + 9, z + bank * half + random:NextNumber(-0.6, 0.6)
			Build.groundLine(kit, x, y, nextX, nextY, 0.45, Color3.fromRGB(47, 134, 221))
			x, y = nextX, nextY
		end
	end
	for _ = 1, 46 do
		local x, waveZ = middle + random:NextNumber(-span / 2, span / 2), z + random:NextNumber(-half + 1.5, half - 1.5)
		Build.groundLine(kit, x, waveZ, x + 2, waveZ + 0.5, 0.25, Color3.fromRGB(110, 180, 240))
		Build.groundLine(kit, x + 2, waveZ + 0.5, x + 4, waveZ, 0.25, Color3.fromRGB(110, 180, 240))
	end

	local bridge = Layout.BRIDGE
	local model = SceneryModel.build("bridge")
	model.model.Name = "Bridge"
	for _, piece in model.pieces do
		piece.part.CFrame += Vector3.new(bridge.x, 0, bridge.z)
	end
	model.model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.model.Parent = folder
end

-- Cette méthode permet de poser le sol de la ville : dalles, rues cernées d'un trait, passages piétons.
local function buildStreets(kit)
	for _, slab in SLABS do
		Build.slab(kit, slab[1], slab[2], slab[3], slab[4], slab[5], slab[6], slab[7])
	end
	for row = 0, TILES.rows - 1 do
		for column = 0, TILES.columns - 1 do
			if (row + column) % 2 == 0 then
				local x, z = TILES.x + column * TILES.side, TILES.z + row * TILES.side
				Build.slab(kit, x, x + TILES.side, z, z + TILES.side - 0.4, LAYER.road, TILE_ALT)
			end
		end
	end
	for _, road in ROADS do
		Build.slab(kit, road[1], road[2], road[3], road[4], LAYER.road, ROAD, true)
	end
	-- La grande rue passe par-dessus le trait de l'autre, à leur carrefour
	Build.slab(kit, -93.1, -85.8, 70, 75, LAYER.road + 0.005, ROAD)
	for _, spot in CROSSINGS do
		-- Des bandes blanches, en travers de la rue
		local count = 5
		for band = 1, count do
			local shift = (band - (count + 1) / 2) * spot.long / count
			local x, z = spot.x + (if spot.isAlongX then shift else 0), spot.z + (if spot.isAlongX then 0 else shift)
			local halfX, halfZ = if spot.isAlongX then 0.85 else spot.half, if spot.isAlongX then spot.half else 0.85
			Build.slab(kit, x - halfX, x + halfX, z - halfZ, z + halfZ, LAYER.mark, ModelKit.PAPER)
		end
	end
end

-- Cette méthode permet de lire un immeuble écrit en court (ROWS) et de le monter à sa place dans la rangée.
local function buildRow(stage, row)
	local total = 0
	for _, house in row.list do
		total += #house[2] * Build.COLUMN
	end
	local middle = Build.place(row.x, row.z, row.turn)
	local along = -total / 2
	for index, house in row.list do
		local columns = #house[2]
		local width = columns * Build.COLUMN
		local at = middle * CFrame.new(along + width / 2, 0, 0)
		along += width
		local shop, floors = {}, {}
		for letter in string.gmatch(house[2], ".") do
			table.insert(shop, "ville/rdc_" .. letter)
		end
		for letter, count in string.gmatch(house[3], "(%a)(%d)") do
			table.insert(floors, { "ville/etage_" .. letter, tonumber(count) })
		end
		Build.tower(stage, {
			x = at.X,
			z = at.Z,
			turn = row.turn,
			color = house[1],
			columns = columns,
			shop = shop,
			floors = floors,
			roof = if house[4] then { "ville/toit_" .. house[4], house[5] } else nil,
			sides = index == 1 or index == #row.list,
			back = row.isBoth,
		})
	end
end

-- Cette méthode permet de monter les murets du skatepark, avec des dessins du jeu peints dessus.
local function buildLowWall(stage, wall)
	local kit = Build.object(stage, "LowWall")
	local at = Build.place(wall.x, wall.z, wall.turn)
	kit:add({
		shape = "box",
		size = Vector3.new(wall.long, 6, 1.4),
		at = at * CFrame.new(0, 3, -0.7),
		color = CONCRETE,
		outline = LINE,
		name = "LowWall",
		collide = true,
	})
	kit:add({
		shape = "box",
		size = Vector3.new(wall.long, 0.7, 2),
		at = at * CFrame.new(0, 6.2, -0.7),
		color = Color3.fromRGB(255, 138, 31),
		outline = Build.THIN,
		name = "Coping",
	})
	for index, tag in wall.tags do
		Build.card(kit, {
			image = `page/{tag}_rempli`,
			at = at
				* CFrame.new((index - (#wall.tags + 1) / 2) * wall.long / #wall.tags, 3, 0.06)
				* CFrame.Angles(0, 0, math.rad(if index % 2 == 0 then 7 else -6)),
			width = 5.4,
			fixed = true,
			hangs = true,
		})
	end
end

-- Cette méthode permet de bâtir l'Art Shop : une salle de 24 × 20 studs ouverte sur la place, son toit, un auvent rayé sur la rue et sa palette géante.
local function buildArtShop(stage)
	local kit = Build.object(stage, "ArtShop")
	local shop = Layout.SHOPS.art
	local at = Build.place(shop.x, shop.z, shop.turn)
	local color, wide, deep, tall = Build.WALLS.pink, 24, 20, 11
	-- Sol en damier large, trois murs pleins : on y entre à pied par toute la façade
	Build.slab(kit, shop.x - deep / 2, shop.x + deep / 2, shop.z - wide / 2, shop.z + wide / 2, LAYER.road, WALK)
	for _, side in { -1, 1 } do
		kit:add({
			shape = "box",
			size = Vector3.new(1, tall, deep),
			at = at * CFrame.new(side * (wide / 2 + 0.5), tall / 2, 0),
			color = color,
			outline = Build.THIN,
			name = "Wall",
			collide = true,
		})
	end
	kit:add({
		shape = "box",
		size = Vector3.new(wide + 2, tall, 1),
		at = at * CFrame.new(0, tall / 2, -deep / 2 - 0.5),
		color = Color3.fromRGB(255, 226, 170),
		outline = Build.THIN,
		name = "BackWall",
		collide = true,
	})
	-- La vitrine, sur le flanc que voient les ateliers et sur celui du parc
	for _, side in { -1, 1 } do
		Build.card(kit, {
			image = "ville/artshop_devanture",
			at = at * CFrame.new(side * (wide / 2 + 1.06), 0, 0) * CFrame.Angles(0, side * math.pi / 2, 0),
			width = 20,
			fixed = true,
		})
	end
	-- Le toit, et tout ce qui surplombe l'entrée : de la rue, un magasin fermé ; pour qui entre, tout s'efface (Scenes.roof)
	local roof = Scenes.roof(kit, "art", at, {
		across = "z",
		profile = Scenes.gable({ -11.7, 10.6 }, { 0, 16 }, { 11.2, 10.9 }, 3),
		from = -13.9,
		to = 13.9,
		colors = { ROOF, ROOF_DARK },
		wall = color,
		walls = { -11, 10 },
		ends = { -12.95, 12.95, tall },
	})
	roof:add({
		shape = "box",
		size = Vector3.new(28.2, 0.9, 1.3),
		at = at * CFrame.new(0, 16.6, 0),
		color = ROOF_DARK,
		outline = Build.THIN,
		name = "Ridge",
	})
	-- Le linteau, au-dessus de l'entrée
	roof:add({
		shape = "box",
		size = Vector3.new(wide, 1.7, 0.8),
		at = at * CFrame.new(0, tall - 0.85, deep / 2 - 0.5),
		color = color,
		outline = Build.THIN,
		name = "Lintel",
	})
	-- L'auvent : des bandes jaunes et blanches, penchées sur la rue
	local bands = 8
	for band = 1, bands do
		roof:add({
			shape = "box",
			size = Vector3.new((wide + 2) / bands, 0.3, 5),
			at = at
				* CFrame.new((band - (bands + 1) / 2) * (wide + 2) / bands, tall - 0.8, deep / 2 + 2.6)
				* CFrame.Angles(math.rad(20), 0, 0),
			color = if band % 2 == 0 then ModelKit.PAPER else Color3.fromRGB(255, 214, 10),
			outline = 0.1,
			name = "Awning",
		})
	end
	-- Le comptoir, au fond ; les étagères sont au client (ShelfView)
	kit:add({
		shape = "box",
		size = Vector3.new(12, 3.4, 2.4),
		at = at * CFrame.new(0, 1.7, -deep / 2 + 3.4),
		color = Build.WOOD,
		outline = Build.THIN,
		name = "Till",
		collide = true,
	})
	-- La palette, debout sur l'auvent ; son nom sur la banderole (reperes.texte du manifeste)
	local sign = CardModel.build({
		image = "ville/artshop_enseigne",
		at = at * CFrame.new(SIGN_ASIDE, tall + 0.2, deep / 2 + 1.8),
		width = SIGN,
		fixed = true,
		both = true,
	})
	sign.Parent = roof.model
	local plate = roof:add({
		shape = "box",
		size = Vector3.new(SIGN * 642 / 1024, SIGN * 124 / 1024, 0.06),
		at = sign.CFrame * CFrame.new(0, (684 / 2 - 570) * SIGN / 1024, 0.12),
		color = ModelKit.PAPER,
		name = "SignText",
	})
	Build.write(plate, Enum.NormalId.Back, "ART SHOP", ModelKit.INK)
end

-- Cette méthode permet de poser le disque de chaque atelier et ce qui arrête le joueur derrière sa façade.
local function buildWorkshops(kit)
	for index, shop in Layout.WORKSHOPS do
		Build.disc(kit, shop.x, shop.z, shop.radius - 1, Build.WORKSHOPS[index], "PourZone", 0.75, TILE)
		kit:add({
			shape = "box",
			size = Vector3.new(21, 22, 9),
			at = CFrame.new(shop.x, 11, shop.door + 4.8),
			color = ModelKit.INK,
			transparency = 1,
			name = "Workshop",
			collide = true,
		})
	end
end

-- Cette méthode permet de marquer d'un disque les deux comptoirs de la ville.
local function buildCounters(kit)
	for _, id in { "art", "kiosk" } do
		local counter = (Layout.SHOPS :: any)[id].counter
		Build.disc(kit, counter.x, counter.z, 5, ModelKit.GOLD, "Counter")
	end
end

-- Cette méthode permet de fermer l'arrière des ateliers et des immeubles : du plein invisible, et une clôture entre deux ateliers.
local function buildBacks(stage)
	for _, fill in FILLS do
		local part = stage.ground:add({
			shape = "box",
			size = Vector3.new(fill[2] - fill[1], 110, fill[4] - fill[3]),
			at = CFrame.new((fill[1] + fill[2]) / 2, 55, (fill[3] + fill[4]) / 2),
			color = ModelKit.INK,
			transparency = 1,
			name = "Fill",
			collide = true,
		})
		if fill == HILL_FILL then
			CollectionService:AddTag(part, Glide.TAG)
		end
	end
	local half, z = 10.6, 120
	local last
	for _, shop in Layout.WORKSHOPS do
		if last then
			Build.fence(stage, last + half, z, shop.x - half, z)
		end
		last = shop.x
	end
	local edge = Layout.WORKSHOPS[#Layout.WORKSHOPS].x + half
	for _, side in { -1, 1 } do
		Build.fence(stage, side * edge, z, side * edge, 135)
	end
end

-- Cette méthode permet d'annoncer le vide-grenier d'une pancarte plantée au bord de son tapis.
local function buildYardSale(stage)
	local kit = Build.object(stage, "YardSale")
	local at = Build.place(-95.5, 72, 60)
	kit:add({
		shape = "tube",
		size = Vector3.new(5, 0.5, 0.5),
		at = at * CFrame.new(0, 2.5, -0.3) * ModelKit.UPRIGHT,
		color = Build.WOOD,
		outline = 0.12,
		name = "Stake",
	})
	local board = kit:add({
		shape = "box",
		size = Vector3.new(7.6, 3.2, 0.3),
		at = at * CFrame.new(0, 5.4, 0) * CFrame.Angles(0, 0, math.rad(-4)),
		color = Color3.fromRGB(214, 170, 116),
		outline = 0.16,
		name = "Board",
	})
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		Build.write(board, face, "YARD SALE", ModelKit.INK)
	end
end

-- Le terrain, en dalles { x de ... à, z de ... à } : d'un seul tenant, ou sans la mer, une fois The Deep End creusée derrière son barrage
local WHOLE = { { -515, 785, -690, 510 } }
-- La berge sous le bassin, entre le barrage et le plancher du quai, est à part : vue du fond, elle cache le joueur et s'efface avec lui (QuayView.dam)
local BANK = { -515, 785, -193, Layout.QUAY.north }
local PIERCED = { { -515, 785, Layout.QUAY.north, 510 }, BANK, { 152, 785, -690, -193 } }

-- Cette méthode permet de bâtir la ville lorsque le serveur démarre.
function Downtown.build(stage)
	local kit = stage.ground
	local slabs = if Zones.isComing("deep") then WHOLE else PIERCED
	for _, area in slabs do
		kit:add({
			shape = "box",
			size = Vector3.new(area[2] - area[1], 4, area[4] - area[3]),
			at = CFrame.new((area[1] + area[2]) / 2, -2, (area[3] + area[4]) / 2),
			color = SOIL,
			name = if area == BANK then "DamBank" else "Ground",
			collide = true,
		})
	end
	buildStreets(kit)
	buildRiver(kit, stage.ground.model)
	buildWorkshops(kit)
	buildCounters(kit)
	buildArtShop(stage)
	buildYardSale(stage)
	buildBacks(stage)
	for _, row in ROWS do
		buildRow(stage, row)
	end
	for _, wall in LOW_WALLS do
		buildLowWall(stage, wall)
	end
	Build.cards(stage, FURNITURE)
	for _, fence in FENCES do
		Build.fence(stage, fence[1], fence[2], fence[3], fence[4])
	end
	for _, post in POSTS do
		local signs = {}
		for _, id in post.signs do
			table.insert(signs, SIGNS[id])
		end
		Build.signpost(stage, post.x, post.z, signs)
	end
end

return Downtown
