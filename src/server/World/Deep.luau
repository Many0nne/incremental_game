-- The Deep End, le fond de la mer vidée : la fosse derrière le barrage, la rampe qui y descend, la mer qui tient debout tout autour, la baleine et sa
-- langue, l'épave-boutique. Bâti seulement quand la zone a son vrai chiffre (Zones.isComing). Ce que chacun voit à sa façon est au client : la vanne
-- (SluiceView), la nappe d'encre qui recouvre tout tant qu'elle est fermée, et l'écume des parois (SeaView).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Fields = require(Shared:WaitForChild("Fields"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Sluice = require(Shared:WaitForChild("Sluice"))
local Here = ServerScriptService:WaitForChild("Server"):WaitForChild("World")
local Build = require(Here:WaitForChild("Build"))
local Docks = require(Here:WaitForChild("Docks"))
local Scenes = require(Here:WaitForChild("Scenes"))

local Deep = {}

local FLOOR = -12
-- Du sable mouillé : ni le papier clair des pages, ni le bleu de la baleine
Deep.SOIL = Color3.fromRGB(178, 128, 82)
local WET, PATH, MUD = Color3.fromRGB(146, 100, 66), Color3.fromRGB(214, 170, 112), Color3.fromRGB(120, 86, 66)
local PUDDLE, SHINE = Color3.fromRGB(70, 150, 236), Color3.fromRGB(150, 208, 255)
local CONCRETE, STEEL = Color3.fromRGB(188, 194, 212), Color3.fromRGB(96, 106, 138)
local WOOD, YELLOW = Color3.fromRGB(222, 160, 98), Color3.fromRGB(255, 214, 10)
-- La mer debout, plus sombre que la baleine : le fond, puis deux rangs d'écailles, { bord, cœur } de chacun
local ABYSS = Color3.fromRGB(22, 40, 104)
local HIGH = { Color3.fromRGB(34, 74, 170), Color3.fromRGB(48, 98, 200) }
local LOW = { Color3.fromRGB(26, 54, 134), Color3.fromRGB(34, 70, 160) }
-- La baleine et sa langue : les couleurs de son image
local WHALE, TONGUE = Color3.fromRGB(31, 143, 255), Color3.fromRGB(255, 94, 174)
-- L'épave : la coque et le bois de sa façade
local HULL, PLANK = Color3.fromRGB(184, 115, 58), Color3.fromRGB(160, 96, 46)

-- Décors : { image, x, z, largeur, rayon qui arrête }. Pas plus de 16 studs de haut : la mer d'une zone encore fermée doit les recouvrir. Hauts, ils
-- restent au nord des pages : au sud, ils passeraient entre le joueur et sa caméra
local PLANTS = {
	-- Au pied de la rampe, de part et d'autre : le fond se lit dès le haut. À l'écart des chemins : près d'eux, elles cachaient le joueur à sa caméra
	-- (WorldDeep.spec le garde)
	{ "abysses/algue", -11, -209, 9, 1.4 },
	{ "abysses/corail", 28, -228, 11, 1.8 },
	{ "abysses/algue", 33, -224, 9, 1.4 },
	-- Le fond du récif : trois touffes de tailles inégales, et de vrais vides entre elles
	{ "abysses/algue", -91, -331, 16.4, 2.2 },
	{ "abysses/corail", -80.5, -327.5, 9, 1.4 },
	{ "abysses/algue", -75, -330.5, 11, 1.6 },
	{ "abysses/corail", -37, -330.5, 16, 2.6 },
	{ "abysses/algue", -27, -327.5, 8.5, 1.4 },
	-- Entre le récif et la langue
	{ "abysses/algue", 4, -322.5, 12, 1.8 },
	-- Un trombone est caché derrière (Clips, `bathPlug`) : on doit le voir de l'ouest et du sud-ouest
	{ "abysses/bouchon", 25.5, -322.5, 12, 3.6 },
	{ "abysses/algue", 42, -328, 15.5, 2 },
	-- Autour de l'épave
	{ "abysses/corail", -92, -212, 12, 2 },
	{ "abysses/algue", -99, -222, 10, 1.6 },
	{ "abysses/algue", -50, -204, 10, 1.6 },
	-- Le coin de l'ancre
	-- De même derrière elle (`bigAnchor`) : vu du nord et de l'ouest
	{ "abysses/ancre_geante", 135.5, -213.5, 14.5, 3 },
	{ "abysses/algue", 125, -219, 11, 1.8 },
	{ "docks/bouee", 40, -207, 9, 1.8 },
	-- Ce que le port a laissé couler, en deux tas : autour d'un conteneur (RELICS), puis d'une grosse bouée
	{ "ambiance/canape", 83, -217, 11, 2 },
	{ "ambiance/pneus", 57, -219, 5 },
	{ "docks/bouee", 105, -209, 12.4, 2.4 },
	{ "ambiance/caddie", 96.5, -214.5, 7 },
	{ "abysses/corail", 112, -217, 7.5, 1.2 },
}

-- Un conteneur tombé du quai, à demi enfoui, et un bidon : { x, y, z, tourné de, penché de }. Le conteneur reste au pied du barrage, et bas : du haut de la
-- rampe, le barrage doit le cacher en entier ; plus loin, un coin rouge dépassait seul
local RELICS = {
	container = { 66, FLOOR - 2, -205.5, 8, 8 },
	barrel = { 90.5, FLOOR + 1.6, -207, 52, 0 },
}

-- Flaques oubliées par la mer : { x, z, largeur, profondeur }
local PUDDLES = {
	{ 30, -262, 15, 9 },
	{ 22, -292, 20, 12 },
	{ -22, -209, 16, 9 },
	{ 72, -226, 24, 9 },
	{ 122, -223, 13, 8 },
	{ 145, -262, 6, 14 },
	{ -104, -234, 11, 7 },
	{ 36, -242, 9, 6 },
}

-- Cette méthode permet de creuser la fosse : son sol, la descente et son seuil, et le pied du barrage, percé sous la vanne.
local function buildPit(kit, terraces)
	local pit, ramp, sill, jetty = terraces.deep, terraces.deepRamp, terraces.deepSill, terraces.deepJetty
	Build.terrace(kit, pit, -16, Deep.SOIL, MUD)
	Build.ramp(kit, ramp, FLOOR, WOOD, CONCRETE, YELLOW)
	-- Les planches de la rampe
	local slope = math.atan(ramp.climbZ)
	local tilted = CFrame.new(ramp.x, ramp.y, ramp.z) * CFrame.Angles(-slope, 0, 0)
	for row = -4, 4 do
		kit:add({
			shape = "box",
			size = Vector3.new(ramp.halfX * 2 - 2, 0.04, 0.3),
			at = tilted * CFrame.new(0, 0.02, row * 4.7),
			color = PLANK,
			name = "Seam",
		})
	end
	-- La dalle sombre qui porte les planches du client (QuayView), jusque sous la vanne
	for _, ground in { sill, jetty } do
		local tall = if ground == sill then ground.y - FLOOR else 1
		kit:add({
			shape = "box",
			size = Vector3.new(ground.halfX * 2, tall, ground.halfZ * 2),
			at = CFrame.new(ground.x, ground.y - 0.06 - tall / 2, ground.z),
			color = ModelKit.INK,
			name = "Deck",
			collide = true,
		})
	end
	local west, east = pit.x - pit.halfX, pit.x + pit.halfX
	for _, span in { { west - 2, sill.x - sill.halfX }, { sill.x + sill.halfX, east + 2 } } do
		kit:add({
			shape = "box",
			size = Vector3.new(span[2] - span[1], -FLOOR + 0.5, 5),
			at = CFrame.new((span[1] + span[2]) / 2, (FLOOR - 0.5) / 2, -195.5),
			color = CONCRETE,
			outline = Build.LINE,
			name = "DamFoot",
			collide = true,
		})
	end
	for _, x in { -112, -34, 30, 78, 116 } do
		kit:add({
			shape = "box",
			size = Vector3.new(6, 12, 3),
			at = CFrame.new(x, FLOOR / 2, -198),
			color = STEEL,
			outline = Build.LINE,
			name = "DamRib",
		})
	end
end

-- Cette méthode permet de dresser un pan de mer, de `from` à `to` ({ x, z }) : un mur plein et ses écailles de vagues, en deux rangs. `turn` : ce qu'il
-- regarde ; `hidden` : ce qu'on n'en voit jamais, en studs depuis `from`.
local function buildSea(kit, from, to, turn: number, hidden: { number }?)
	local length = math.sqrt((to[1] - from[1]) ^ 2 + (to[2] - from[2]) ^ 2)
	local at = CFrame.new((from[1] + to[1]) / 2, 0, (from[2] + to[2]) / 2) * CFrame.Angles(0, math.rad(turn), 0)
	-- Sous la nappe d'une zone fermée (Sluice.SEA), pour qu'elle recouvre tout
	local top = Sluice.SEA.y - 0.2
	kit:add({
		shape = "box",
		size = Vector3.new(length + 4, top - FLOOR + 0.5, 2),
		at = at * CFrame.new(0, (top + FLOOR - 0.5) / 2, -1),
		color = ABYSS,
		name = "SeaWall",
		collide = true,
	})
	local radius = 7.4
	local count = math.round(length / 12.4)
	local pitch = length / count
	for row, look in { { y = top - radius, out = 0.8, tints = HIGH }, { y = top - radius - 7, out = 1.5, tints = LOW } } do
		-- Le rang de devant, plus bas, se glisse entre les écailles de l'autre
		for index = 1, count + 1 - row % 2 do
			local along = (index - (if row == 1 then 0.5 else 1)) * pitch
			if hidden and along > hidden[1] and along < hidden[2] then
				continue
			end
			for layer, wide in { radius, radius * 0.58 } do
				kit:add({
					shape = "tube",
					size = Vector3.new(look.out + layer * 0.12, wide * 2, wide * 2),
					at = at * CFrame.new(along - length / 2, look.y, (look.out + layer * 0.12) / 2) * ModelKit.FORWARD,
					color = look.tints[layer],
					outline = if layer == 1 then Build.THIN else nil,
					name = "Swell",
				})
			end
		end
	end
end

-- Cette méthode permet d'étendre la mer au-delà des parois, jusqu'à un horizon reculé : la baleine a la vue pour elle.
local function buildHorizon(stage, pit)
	local west, east, north = pit.x - pit.halfX, pit.x + pit.halfX, pit.z - pit.halfZ
	local low, high = -3, Sluice.SEA.y
	for _, area in
		{
			{ -515, west - 2, -690, -196 },
			{ west - 2, east + 2, -690, north - 2 },
			{ east + 2, 175, -690, -196 },
		}
	do
		stage.ground:add({
			shape = "box",
			size = Vector3.new(area[2] - area[1], high - low, area[4] - area[3]),
			at = CFrame.new((area[1] + area[2]) / 2, (high + low) / 2, (area[3] + area[4]) / 2),
			color = Sluice.SEA.color,
			name = "Sea",
		})
	end
	Scenes.hills(stage, { Color3.fromRGB(58, 74, 140), Color3.fromRGB(46, 58, 116) }, {
		{ -260, -500, 240, 50, 120 },
		{ -90, -540, 260, 66, 130 },
		{ 90, -560, 240, 52, 120 },
		{ -420, -330, 150, 54, 260 },
	})
end

-- Cette méthode permet de poser la baleine, face au sud, et sa langue, qui sort de sa gueule et porte la page. Le modèle « Whale » contient sa carte :
-- c'est elle dont le client changera le visage.
local function buildWhale(kit, page)
	local mark = Scenes.mark("whale")
	local at = CFrame.new(mark.x, FLOOR, mark.z)
	local whale = ModelKit.new("Whale")
	Build.card(whale, { image = "abysses/baleine_repos", at = at, width = mark.wide, fixed = true, both = true })
	-- Un corps derrière son image : de la colline et du bout du récif, elle n'est pas en carton
	whale:add({
		shape = "ball",
		size = Vector3.new(82, 84, 26),
		at = at * CFrame.new(0, 0, -13.6),
		color = WHALE,
		outline = 0.5,
		name = "Body",
	})
	whale.model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	whale.model.Parent = kit.model

	-- La langue, un peu plus large que la page : son bout arrondi au sud, puis tout droit jusque sous la gueule
	local west, east = page.x - page.halfX - 5, page.x + page.halfX + 5
	local south, round = page.z + page.halfZ + 7, 10
	local lip = mark.z + 0.2
	for layer, look in { { 0.45, -11.94, ModelKit.INK }, { 0, -11.87, TONGUE } } do
		local grow, top, color = look[1] :: number, look[2] :: number, look[3] :: Color3
		local thick = 0.2
		for _, area in
			{
				{ west - grow, east + grow, lip, south - round },
				{ west + round, east - round, south - round, south + grow },
			}
		do
			kit:add({
				shape = "box",
				size = Vector3.new(area[2] - area[1], thick, area[4] - area[3]),
				at = CFrame.new((area[1] + area[2]) / 2, top - thick / 2, (area[3] + area[4]) / 2),
				color = color,
				name = "Tongue",
			})
		end
		for _, x in { west + round, east - round } do
			kit:add({
				shape = "tube",
				size = Vector3.new(thick, (round + grow) * 2, (round + grow) * 2),
				at = CFrame.new(x, top - thick / 2 - layer * 0.002, south - round) * ModelKit.UPRIGHT,
				color = color,
				name = "Tongue",
			})
		end
	end
	-- Elle se bombe en entrant dans la gueule, jusqu'à la langue dessinée
	local high, deep = 7, mark.z - (page.z - page.halfZ - 1.2)
	kit:add({
		shape = "ball",
		size = Vector3.new(80, high * 2, -deep * 2),
		at = CFrame.new(mark.x, FLOOR, mark.z),
		color = TONGUE,
		name = "TongueRoot",
	})
	-- Le sillon, du même trait que sur l'image, le long de la bosse
	local steps = 5
	for step = 1, steps do
		local from, to = (step - 1) / steps * math.pi / 2, step / steps * math.pi / 2
		local fromY, fromZ = math.cos(from) * high, -math.sin(from) * deep
		local toY, toZ = math.cos(to) * high, -math.sin(to) * deep
		local run, fall = toZ - fromZ, fromY - toY
		kit:add({
			shape = "box",
			size = Vector3.new(0.5, 0.1, math.sqrt(run * run + fall * fall) + 0.1),
			at = CFrame.new(mark.x, FLOOR + (fromY + toY) / 2 + 0.06, mark.z + (fromZ + toZ) / 2)
				* CFrame.Angles(math.atan2(fall, run), 0, 0),
			color = ModelKit.INK,
			name = "Groove",
		})
	end
	-- Une rangée de dents basses de chaque côté
	for _, side in { west - 1.4, east + 1.4 } do
		for tooth = 0, 8 do
			local width = if tooth % 3 == 1 then 4 else 3.4
			Build.card(kit, { image = "abysses/dent", at = CFrame.new(side, FLOOR, -299 + tooth * 5.6), width = width })
		end
	end
end

-- Cette méthode permet de bâtir l'épave-boutique : une coque renversée, sa quille en l'air pour toit.
local function buildShop(stage)
	local roof, at = Scenes.shop(stage, "wreck", {
		image = "abysses/wreckshop_devanture",
		wall = HULL,
		floor = Color3.fromRGB(214, 164, 104),
		name = "WRECK SHOP",
		ink = ModelKit.INK,
		door = { 399, 501, 624 },
		text = { 292, 98, 441, 103 },
		roof = {
			across = "x",
			profile = {
				{ -13.6, 11 },
				{ -11.6, 13.2 },
				{ -7, 14.6 },
				{ 0, 15.2 },
				{ 7, 14.4 },
				{ 11.6, 12.6 },
				{ 13.6, 11 },
			},
			from = -11.6,
			to = 10.2,
			colors = { HULL, PLANK },
			wall = PLANK,
			walls = { -12.6, 12.6 },
			ends = { -10.55, 9.9, 11 },
		},
	})
	roof:add({
		shape = "box",
		size = Vector3.new(1.4, 1.2, 21.8),
		at = at * CFrame.new(0, 15.7, -0.7),
		color = PLANK,
		outline = Build.THIN,
		name = "Keel",
	})
end

-- Cette méthode permet de tracer les chemins, le tour mouillé du récif et les flaques.
local function buildFloor(kit, reef)
	local layer = Build.LAYER
	Build.slab(
		kit,
		reef.x - reef.halfX - 5,
		reef.x + reef.halfX + 5,
		reef.z - reef.halfZ - 5,
		reef.z + reef.halfZ + 5,
		layer.walk,
		WET
	)
	-- De la rampe à la boutique, puis vers la langue
	Build.slab(kit, -75, 14, -236.5, -229, layer.road, PATH, true)
	Build.slab(kit, -75, -65, -229, -221, layer.road, PATH, true)
	Build.slab(kit, 2, 14, -262, -236.5, layer.road, PATH, true)
	Build.slab(kit, 14, 44, -262, -252, layer.road, PATH, true)
	for _, puddle in PUDDLES do
		for index, look in { { 0.5, ModelKit.INK }, { 0, PUDDLE }, { -2.4, SHINE } } do
			local grow = look[1] :: number
			kit:add({
				shape = "drum",
				size = Vector3.new(0.06, puddle[3] + grow * 2, puddle[4] + grow * 2),
				at = CFrame.new(puddle[1], FLOOR + 0.05 + index * 0.02, puddle[2]) * ModelKit.UPRIGHT,
				color = look[2] :: Color3,
				name = "Puddle",
			})
		end
	end
end

-- Cette méthode permet de coucher dans le sable ce qui est tombé du port : le conteneur et le bidon de RELICS.
local function buildRelics(stage)
	-- Cette méthode permet de situer un objet couché, tourné puis penché.
	local function lay(row: { number }): CFrame
		return CFrame.new(row[1], row[2], row[3]) * CFrame.Angles(0, math.rad(row[4]), math.rad(row[5]))
	end
	local long = 23
	local size = Vector3.new(long, long / 2.5, long / 2.5)
	local box = Build.object(stage, "Relic")
	-- Un trait : on le voit par ses faces nues, d'en haut
	box:edge("box", size, lay(RELICS.container) * CFrame.new(0, size.Y / 2, 0), Build.THIN)
	Docks.container(
		box,
		lay(RELICS.container),
		size,
		Color3.fromRGB(255, 51, 85),
		{ Enum.NormalId.Front, Enum.NormalId.Left, Enum.NormalId.Right }
	)
	local barrel = Build.object(stage, "Relic")
	for index, look in { { 4.4, 3.4, YELLOW }, { 0.6, 3.7, Color3.new(1, 1, 1) } } do
		barrel:add({
			shape = "tube",
			size = Vector3.new(look[1], look[2], look[2]),
			at = lay(RELICS.barrel),
			color = look[3],
			outline = if index == 1 then Build.THIN else nil,
			name = "Barrel",
		})
	end
end

-- Cette méthode permet de bâtir la zone lorsque le serveur démarre ; `terraces` : celles de Layout, par leur nom.
function Deep.build(stage, terraces)
	local kit, pit = stage.ground, terraces.deep
	local west, east = pit.x - pit.halfX, pit.x + pit.halfX
	local north, south = pit.z - pit.halfZ, pit.z + pit.halfZ
	buildPit(kit, terraces)
	buildSea(kit, { west, south }, { west, north }, 90)
	-- Derrière la baleine, personne ne la voit
	buildSea(kit, { west, north }, { east, north }, 0, { 178, 246 })
	buildSea(kit, { east, north }, { east, south }, -90)
	buildHorizon(stage, pit)
	buildFloor(kit, Fields.find("reef") :: Fields.Field)
	buildWhale(kit, Fields.find("tongue") :: Fields.Field)
	buildShop(stage)
	buildRelics(stage)
	for _, row in PLANTS do
		Build.cards(stage, { { image = row[1], x = row[2], z = row[3], width = row[4], solid = row[5] } })
	end
end

return Deep
