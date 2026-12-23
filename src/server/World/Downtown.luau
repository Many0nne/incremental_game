-- Downtown, la petite ville au centre de la cuvette : des rues, des trottoirs et des immeubles alignés autour d'un parc, dont la page est la pelouse ;
-- la place des ateliers au sud, l'Art Shop et le kiosque à ses deux bouts, la ruelle à l'ouest, le skatepark à l'est, la rivière au nord.
-- Les façades des ateliers, propres à qui les occupe, sont au client (WorkshopView).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local SceneryModel = require(Shared:WaitForChild("Models"):WaitForChild("SceneryModel"))
local CardModel = require(Shared:WaitForChild("Models"):WaitForChild("CardModel"))
local Build = require(ServerScriptService:WaitForChild("Server"):WaitForChild("World"):WaitForChild("Build"))

local Downtown = {}

-- Palette de assets/art/vues/ambiance_downtown.png
local SOIL = Color3.fromRGB(241, 233, 214)
local ROAD, WALK = Color3.fromRGB(143, 150, 168), Color3.fromRGB(224, 215, 196)
local PLAZA, LAWN = Color3.fromRGB(250, 243, 226), Color3.fromRGB(166, 222, 138)
local CONCRETE, COURT = Color3.fromRGB(196, 202, 216), Color3.fromRGB(255, 196, 140)
local LINE = Build.LINE
-- Largeur de la palette de l'Art Shop, et de combien elle s'écarte vers le sud : au milieu, elle cacherait la porte de la fête
local SIGN, SIGN_ASIDE = 15, 7
local LAYER = Build.LAYER

-- Dalles, de la plus basse à la plus haute : { x de, à, z de, à, hauteur, couleur }
local SLABS = {
	-- La place des ateliers, d'une boutique à l'autre
	{ -132, 134, 78, 134, LAYER.walk, PLAZA },
	-- Le parc : la page est posée sur sa pelouse
	{ -76, 76, -61, 62, LAYER.walk, LAWN },
	-- Les trottoirs des deux rues, et la promenade le long de la rivière
	{ -76, 190, 62, 66, LAYER.walk, WALK },
	{ -94, -90, -86, 66, LAYER.walk, WALK },
	{ -146, 184, -87, -61, LAYER.walk, WALK },
	-- La ruelle, et le terrain de basket devant le panier
	{ -148, -94, -12, 32, LAYER.walk, CONCRETE },
	{ -114, -94, -52, -28, LAYER.road, COURT },
	-- Le skatepark : une cuvette de béton
	{ 90, 182, -45, 25, LAYER.road, CONCRETE },
	-- Le vide-grenier, sur son tapis
	{ -136, -94, 52, 80, LAYER.walk, Color3.fromRGB(255, 214, 196) },
	-- Au pied de la grande rampe
	{ 180, 190, 46, 80, LAYER.road, Color3.fromRGB(206, 188, 255) },
	-- Du parc au pont
	{ 3, 13, -61, -58, LAYER.road, WALK },
}
-- Les deux rues : la grande passe devant les ateliers et mène à la rampe de la fête, l'autre longe la ruelle jusqu'à la rivière
local ROADS = { { -90, 180, 66, 78 }, { -90, -78, -60, 66 } }
-- Passages piétons : { milieu x, z, longueur le long de la rue, la rue va-t-elle vers x }
local CROSSINGS = {
	{ x = -30, z = 72, long = 14, isAlongX = true },
	{ x = 30, z = 72, long = 14, isAlongX = true },
	{ x = 108, z = 72, long = 14, isAlongX = true },
	{ x = -84, z = 10, long = 14, isAlongX = false },
}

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
			{ "orange", "bd", "d1c1", "a", 1 },
			{ "blue", "d", "a2c1", "a", 1 },
			{ "yellow", "bd", "b3", "b", 2 },
			{ "pink", "a", "d2", "b", 1 },
			{ "green", "dc", "a2d2", "a", 1 },
			{ "orange", "d", "c1a1", "b", 1 },
			{ "purple", "cd", "b2", "a", 2 },
			{ "yellow", "a", "d3c1", "b", 1 },
			{ "blue", "db", "a3", "a", 1 },
			{ "pink", "d", "c2", "b", 1 },
			{ "orange", "ad", "d2a2", "b", 2 },
			{ "green", "c", "b2", "a", 1 },
			-- Derrière le kiosque
			{ "blue", "ad", "c2", "b", 1 },
			{ "pink", "d", "a1", "a", 1 },
		},
	},
	-- Le long de la rue de l'ouest, au fond de la ruelle
	{
		x = -149,
		z = -2,
		turn = 90,
		list = {
			{ "orange", "dc", "a3", "a", 1 },
			{ "blue", "b", "b4", "b", 1 },
			{ "pink", "ad", "d3c1", "a", 2 },
			{ "yellow", "d", "a2", "b", 1 },
			{ "purple", "bd", "c2d1", "b", 1 },
			{ "green", "c", "b3", "a", 1 },
			{ "orange", "da", "d3", "b", 2 },
			{ "blue", "d", "a2c1", "a", 1 },
			{ "pink", "c", "b2", "b", 1 },
		},
	},
	-- Derrière le kiosque
	{
		x = -135,
		z = 116,
		turn = 90,
		list = {
			{ "yellow", "dc", "a2", "a", 2 },
			{ "green", "b", "d3", "b", 1 },
			{ "purple", "ad", "c2", "a", 1 },
		},
	},
	-- Les deux murs de la ruelle : bas, on voit la rue par-dessus
	{
		x = -124,
		z = -13,
		turn = 0,
		isBoth = true,
		list = { { "pink", "db", "c1", "a", 1 }, { "blue", "d", "a1", nil, 1 } },
	},
	{ x = -130, z = 33, turn = 180, isBoth = true, list = { { "green", "bd", "d1", "b", 2 } } },
	-- Le coin nord-ouest, au bord de l'eau
	{ x = -127, z = -62, turn = 0, list = { { "purple", "c", "a2", "a", 1 }, { "orange", "db", "b1", "b", 1 } } },
	-- À l'est de l'Art Shop : bas, en retrait, pour ne pas cacher la porte de la fête
	{ x = 161, z = 104, turn = 180, list = { { "blue", "ad", "a1", "a", 1 }, { "yellow", "dc", "d1", "b", 2 } } },
	-- Au pied de la falaise
	{
		x = 213,
		z = 86,
		turn = 180,
		list = {
			{ "pink", "dc", "c1a1", "b", 1 },
			{ "purple", "b", "d1", "a", 1 },
			{ "orange", "d", "a2", "b", 1 },
		},
	},
	{ x = 213, z = -44, turn = 0, list = {
		{ "green", "ad", "a1", "a", 2 },
		{ "blue", "dc", "b2", "b", 1 },
	} },
}

-- Mobilier : une raison chacun. L'ombre d'un arbre au bord de la pelouse, une lampe à chaque coin de rue, un banc face à la page
local FURNITURE = {
	{ image = "ville/arbre", x = -74, z = -50, width = 11, solid = 1 },
	{ image = "ville/arbre", x = -74, z = -24, width = 10, solid = 1 },
	{ image = "ville/arbre", x = -74, z = 26, width = 11, solid = 1 },
	{ image = "ville/arbre", x = -73, z = 58, width = 12, solid = 1 },
	{ image = "ville/arbre", x = -60, z = -58, width = 10, solid = 1 },
	{ image = "ville/arbre", x = 74, z = 58, width = 12, solid = 1 },
	{ image = "ville/arbre", x = 58, z = -59, width = 10, solid = 1 },
	{ image = "ville/arbre", x = 170, z = 44, width = 12, solid = 1 },
	{ image = "ville/arbre", x = 140, z = 48, width = 11, solid = 1 },
	{ image = "ville/arbre", x = 206, z = 32, width = 12, solid = 1 },
	{ image = "ville/arbre", x = 226, z = 20, width = 11, solid = 1 },
	{ image = "ville/arbre", x = 204, z = -24, width = 11, solid = 1 },
	{ image = "ville/arbre", x = 132, z = 90, width = 11, solid = 1 },
	{ image = "ville/banc", x = -73.5, z = -6, turn = 90, width = 7, solid = 1.6 },
	{ image = "ville/banc", x = -73.5, z = 42, turn = 90, width = 7, solid = 1.6 },
	{ image = "ville/banc", x = 73.5, z = 32, turn = -90, width = 7, solid = 1.6 },
	{ image = "ville/banc", x = 73.5, z = -30, turn = -90, width = 7, solid = 1.6 },
	{ image = "ville/banc", x = 150, z = 34, width = 7, solid = 1.6 },
	{ image = "ville/reverbere", x = -92, z = 62, width = 5, solid = 0.6 },
	{ image = "ville/reverbere", x = -92, z = -20, width = 5, solid = 0.6 },
	{ image = "ville/reverbere", x = -92, z = -62, width = 5, solid = 0.6 },
	{ image = "ville/reverbere", x = -15, z = 64, width = 5, solid = 0.6 },
	{ image = "ville/reverbere", x = 48, z = 64, width = 5, solid = 0.6 },
	{ image = "ville/reverbere", x = 90, z = 80, width = 5, solid = 0.6 },
	{ image = "ville/reverbere", x = -90, z = 81, width = 5, solid = 0.6 },
	{ image = "ville/reverbere", x = 178, z = 46, width = 5, solid = 0.6 },
	{ image = "ville/reverbere", x = 178, z = 82, width = 5, solid = 0.6 },
	-- Le bus de Mamie passait par là
	{ image = "ville/arret_bus", x = 62, z = 64, width = 13, solid = 2 },
	-- Une poubelle pleine au fond de la ruelle : elle a des yeux
	{ image = "ambiance/poubelle", x = -145, z = -5, width = 5, solid = 1.4 },
	{ image = "ville/kiosque", x = Layout.SHOPS.kiosk.x, z = Layout.SHOPS.kiosk.z, turn = 90, width = 17, solid = 5 },
}
-- Clôtures : le long de l'eau, d'où l'on tomberait ; et un côté du parc, celui de la rue
local FENCES = {
	{ -149, -87.4, -0.6, -87.4 },
	{ 16.6, -87.4, 188, -87.4 },
	{ -76.4, -46, -76.4, -2 },
	{ -76.4, 20, -76.4, 54 },
}
-- Ce qui est derrière un décor est plein, sans qu'on le voie : { x de, à, z de, à }. À chaque ouverture, un muret ou une clôture dit pourquoi on
-- ne passe pas
local FILLS = {
	{ -170, -149, -89, 80 },
	{ -170, -135.5, 80.8, 150 },
	{ -86, 86, 120.3, 135 },
	{ -137, 150, 147, 150 },
	{ 136.8, 250, 116, 150 },
	{ 188, 250, 98, 116 },
	{ 238, 250, 87, 98 },
	{ 188.8, 250, -89, -45 },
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
-- Panneaux : au départ, au carrefour, et là où l'on hésite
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
	{ x = 0, z = 88, signs = { "docks", "fair" } },
	{ x = -76, z = 82, signs = { "balls", "alley" } },
	{ x = 86, z = 60, signs = { "fair", "skate", "shop" } },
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
		Build.slab(kit, slab[1], slab[2], slab[3], slab[4], slab[5], slab[6])
	end
	for _, road in ROADS do
		Build.slab(kit, road[1], road[2], road[3], road[4], LAYER.road, ROAD, true)
	end
	-- La grande rue passe par-dessus le trait de l'autre, à leur carrefour
	Build.slab(kit, -89.6, -78.4, 64, 70, LAYER.road + 0.005, ROAD)
	for _, spot in CROSSINGS do
		-- Des bandes blanches, en travers de la rue
		local count = 5
		for band = 1, count do
			local shift = (band - (count + 1) / 2) * spot.long / count
			local x, z = spot.x + (if spot.isAlongX then shift else 0), spot.z + (if spot.isAlongX then 0 else shift)
			local halfX, halfZ = if spot.isAlongX then 0.85 else 4.8, if spot.isAlongX then 4.8 else 0.85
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

-- Cette méthode permet de bâtir l'Art Shop : une salle de 24 × 20 studs ouverte sur la place, un auvent rayé et sa palette géante.
local function buildArtShop(stage)
	local kit = Build.object(stage, "ArtShop")
	local shop = Layout.SHOPS.art
	local at = Build.place(shop.x, shop.z, shop.turn)
	local color, wide, deep, tall = Build.WALLS.pink, 24, 20, 11
	-- Sol en damier large, trois murs pleins, plafond : on y entre à pied par toute la façade
	Build.slab(kit, shop.x - deep / 2, shop.x + deep / 2, shop.z - wide / 2, shop.z + wide / 2, LAYER.road, WALK)
	for _, side in { -1, 1 } do
		kit:add({
			shape = "box",
			size = Vector3.new(1, tall, deep),
			at = at * CFrame.new(side * (wide / 2 + 0.5), tall / 2, 0),
			color = color,
			name = "Wall",
			collide = true,
		})
	end
	kit:add({
		shape = "box",
		size = Vector3.new(wide + 2, tall, 1),
		at = at * CFrame.new(0, tall / 2, -deep / 2 - 0.5),
		color = Color3.fromRGB(255, 226, 170),
		name = "BackWall",
		collide = true,
	})
	-- Un seul niveau : plus haut, elle cacherait la porte de la fête aux ateliers
	kit:add({
		shape = "box",
		size = Vector3.new(wide + 3, 1.2, deep + 2),
		at = at * CFrame.new(0, tall + 0.6, -0.5),
		color = color,
		outline = LINE,
		name = "Roof",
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
	-- L'auvent : des bandes jaunes et blanches, penchées sur la rue
	local bands = 8
	for band = 1, bands do
		kit:add({
			shape = "box",
			size = Vector3.new((wide + 2) / bands, 0.3, 5),
			at = at
				* CFrame.new((band - (bands + 1) / 2) * (wide + 2) / bands, tall - 0.9, deep / 2 + 2.1)
				* CFrame.Angles(math.rad(20), 0, 0),
			color = if band % 2 == 0 then ModelKit.PAPER else Color3.fromRGB(255, 214, 10),
			outline = 0.1,
			name = "Awning",
		})
	end
	-- Le comptoir, au fond ; les étagères viendront le long des murs
	kit:add({
		shape = "box",
		size = Vector3.new(12, 3.4, 2.4),
		at = at * CFrame.new(0, 1.7, -deep / 2 + 3.4),
		color = Build.WOOD,
		outline = Build.THIN,
		name = "Till",
		collide = true,
	})
	-- La palette, au bord arrière du toit ; son nom sur la banderole (reperes.texte du manifeste)
	local sign = CardModel.build({
		image = "ville/artshop_enseigne",
		at = at * CFrame.new(SIGN_ASIDE, tall + 1.1, -deep / 2 + 1),
		width = SIGN,
		fixed = true,
		both = true,
	})
	sign.Parent = kit.model
	local plate = kit:add({
		shape = "box",
		size = Vector3.new(SIGN * 642 / 1024, SIGN * 124 / 1024, 0.06),
		at = sign.CFrame * CFrame.new(0, (684 / 2 - 570) * SIGN / 1024, 0.1),
		color = ModelKit.PAPER,
		transparency = 1,
		name = "SignText",
	})
	Build.write(plate, Enum.NormalId.Back, "ART SHOP", ModelKit.INK)
end

-- Cette méthode permet de poser le disque de chaque atelier et ce qui arrête le joueur derrière sa façade.
local function buildWorkshops(kit)
	for index, shop in Layout.WORKSHOPS do
		Build.disc(kit, shop.x, shop.z, shop.radius - 1, Build.WORKSHOPS[index], "PourZone")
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

-- Cette méthode permet de poser les présentoirs d'aujourd'hui, en attendant les étagères ; le client y met l'article suivant et son prix.
local function buildStands(kit, stands: Model)
	for _, id in { "art", "kiosk" } do
		local counter = Layout.SHOPS[id].counter
		Build.disc(kit, counter.x, counter.z, 5, ModelKit.GOLD, "Counter")
	end
	-- Les présentoirs : le client y pose l'article suivant et son prix
	local tints = {
		notch = Color3.fromRGB(255, 190, 60),
		pot = Color3.fromRGB(96, 206, 160),
		brush = Color3.fromRGB(255, 120, 120),
		scribble = Color3.fromRGB(176, 134, 255),
	}
	for kind, spot in Layout.STANDS do
		Build.disc(kit, spot.x, spot.z, 5, ModelKit.GOLD, "StandZone")
		kit:add({
			shape = "tube",
			size = Vector3.new(2, 6, 6),
			at = CFrame.new(spot.x, 1, spot.z) * ModelKit.UPRIGHT,
			color = tints[kind],
			outline = LINE,
			name = "Stand",
			collide = true,
			shadow = true,
		})
		local top = kit:add({
			shape = "tube",
			size = Vector3.new(0.4, 6.6, 6.6),
			at = CFrame.new(spot.x, 2.1, spot.z) * ModelKit.UPRIGHT,
			color = ModelKit.PAPER,
			outline = LINE,
			name = kind,
			collide = true,
		})

		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "Buy"
		prompt.ActionText = "Buy"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 11
		prompt.RequiresLineOfSight = false
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
		prompt:SetAttribute("Kind", kind)
		prompt.Parent = top
		top.Parent = stands
	end
end

-- Cette méthode permet de fermer l'arrière des ateliers et des immeubles : du plein invisible, et une clôture entre deux ateliers.
local function buildBacks(stage)
	for _, fill in FILLS do
		stage.ground:add({
			shape = "box",
			size = Vector3.new(fill[2] - fill[1], 110, fill[4] - fill[3]),
			at = CFrame.new((fill[1] + fill[2]) / 2, 55, (fill[3] + fill[4]) / 2),
			color = ModelKit.INK,
			transparency = 1,
			name = "Fill",
			collide = true,
		})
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

-- Cette méthode permet de bâtir la ville lorsque le serveur démarre ; `stands` : le modèle où vont les présentoirs.
function Downtown.build(stage, stands: Model)
	local kit = stage.ground
	kit:add({
		shape = "box",
		size = Vector3.new(1300, 4, 1200),
		at = CFrame.new(135, -2, -90),
		color = SOIL,
		name = "Ground",
		collide = true,
	})
	buildStreets(kit)
	buildRiver(kit, stage.ground.model)
	buildWorkshops(kit)
	buildStands(kit, stands)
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
