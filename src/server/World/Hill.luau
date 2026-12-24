-- Dino Hill, la préhistoire : sa terrasse à 36 studs, la grande rampe depuis la fête, sa porte, le volcan qui domine la prairie et suit le joueur du
-- regard, le squelette, le nid perché face à la ville et le Fossil Shop.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Motion = require(Shared:WaitForChild("Motion"))
local Here = ServerScriptService:WaitForChild("Server"):WaitForChild("World")
local Build = require(Here:WaitForChild("Build"))
local Scenes = require(Here:WaitForChild("Scenes"))

local Hill = {}

-- Palette de assets/art/vues/ambiance_prehistoire.png, plus soutenue : en jeu la lumière pâlit les sols, et la page doit rester le plus clair du cadre
Hill.SOIL = Color3.fromRGB(108, 194, 80)
local MEADOW, DARK = Color3.fromRGB(82, 162, 64), Color3.fromRGB(66, 138, 58)
local BODY = Color3.fromRGB(150, 92, 46)
local ROCKS = { Color3.fromRGB(184, 115, 58), Color3.fromRGB(166, 101, 50), Color3.fromRGB(200, 134, 76) }
local RAMP, EDGE = Color3.fromRGB(226, 166, 88), Color3.fromRGB(75, 224, 75)
local PATH = Color3.fromRGB(204, 148, 84)
-- Le Fossil Shop : sa pierre, et les feuilles de son toit, celles de sa façade
local STONE = Color3.fromRGB(184, 192, 212)
local LEAF, LEAF_DARK = Color3.fromRGB(75, 224, 75), Color3.fromRGB(56, 190, 66)
local SMOKE, BONE = Color3.fromRGB(200, 205, 220), Color3.fromRGB(248, 242, 226)

-- Plantes et pierres : { image, x, z, largeur, rayon qui arrête, y? }. Hautes, elles restent au nord et à l'est des pages : au sud, elles
-- passeraient entre le joueur et sa caméra
local PLANTS = {
	-- De part et d'autre de la porte, comme un rideau qu'on écarte
	{ "fougere", 297, -134.5, 11 },
	{ "fougere", 338, -134.5, 11 },
	{ "rocher", 364, -137, 11, 3.6 },
	{ "palmier", 429, -152, 18, 1.2 },
	-- Le pied du volcan
	{ "fougere", 233, -309, 13 },
	{ "rocher", 186, -238, 14, 4.6 },
	{ "fougere", 228, -238, 10 },
	{ "palmier", 184, -322, 20, 1.2 },
	-- Le fond de la prairie : des géants, pour qu'on se sente petit au milieu d'une si grande page
	{ "fougere", 268, -317, 36, 3 },
	{ "palmier", 291, -328, 26, 1.4 },
	{ "rocher", 384, -319, 30, 9 },
	{ "fougere", 409, -316, 38, 3 },
	-- Le bord est
	{ "rocher", 432, -288, 24, 7 },
	{ "fougere", 431, -262, 34, 3 },
	{ "fougere", 432, -198, 30, 3 },
	{ "palmier", 434, -174, 28, 1.4 },
	-- Le nid, et ce qui l'entoure
	{ "nid", 189, -153, 19, 6.4 },
	{ "fougere", 181, -161, 9 },
	{ "fougere", 213, -150, 6 },
	{ "fougere", 228, -161, 5 },
	{ "rocher", 206, -160, 5, 1.8 },
	-- Des touffes et des cailloux le long du chemin, bas : la caméra passe au-dessus
	{ "fougere", 299, -158, 5 },
	{ "fougere", 306, -160, 4 },
	{ "rocher", 338, -159, 5, 1.8 },
	{ "fougere", 344, -160, 5 },
	{ "fougere", 367, -158, 6 },
	{ "rocher", 279, -138, 7, 2.4 },
	{ "fougere", 285, -137, 5 },
	-- Le ravin, sous la grande rampe : des cimes à hauteur des yeux
	{ "palmier", 289, -92, 30, nil, 0 },
	{ "palmier", 357, -84, 27, nil, 0 },
	{ "palmier", 372, -108, 34, nil, 0 },
	{ "palmier", 271, -112, 32, nil, 0 },
	-- La rivière sort de sous une pierre
	{ "rocher", 270, -96, 34, nil, 0 },
	{ "fougere", 254, -106, 14, nil, 0 },
	{ "fougere", 344, -104, 20, nil, 0 },
	{ "fougere", 297, -76, 16, nil, 0 },
}

-- Os géants plantés au bord de la page : { x, z, hauteur, penché de (degrés), tourné de }
local BONES = {
	{ 312, -316, 27, 11, 20 },
	{ 429, -230, 31, -9, 75 },
	{ 244, -159, 13, 14, 40 },
}

-- Bouffées au-dessus du cratère : { x, y, taille }, depuis le pied du volcan
local PUFFS = { { 1, 66, 15 }, { 8, 74, 11 }, { 14, 81, 7 } }

-- Cette méthode permet de planter un os géant : son fût et les deux bosses de son bout, l'autre est sous terre.
local function buildBone(stage, row)
	local kit = Build.object(stage, "Bone")
	local tall = row[3]
	local wide = tall * 0.15
	local at = Build.place(row[1], row[2], row[5]) * CFrame.Angles(0, 0, math.rad(row[4]))
	kit:add({
		shape = "tube",
		size = Vector3.new(tall, wide, wide),
		at = at * CFrame.new(0, tall / 2 - 1.5, 0) * ModelKit.UPRIGHT,
		color = BONE,
		outline = Build.LINE,
		name = "Shaft",
	})
	for _, side in { -1, 1 } do
		kit:add({
			shape = "ball",
			size = Vector3.new(wide * 1.7, wide * 1.6, wide * 1.5),
			at = at * CFrame.new(side * wide * 0.62, tall - 1.5, 0),
			color = BONE,
			outline = Build.LINE,
			name = "Knob",
		})
	end
	-- Un bourrelet de terre au pied, et ce qui arrête le joueur, invisible pour sa caméra
	kit:add({
		shape = "ball",
		size = Vector3.new(wide * 2.6, 2, wide * 2.6),
		at = Build.place(row[1], row[2]),
		color = ROCKS[1],
		outline = Build.THIN,
		name = "Mound",
	})
	kit:add({
		shape = "tube",
		size = Vector3.new(14, wide * 1.6, wide * 1.6),
		at = Build.place(row[1], row[2]) * CFrame.new(0, 7, 0) * ModelKit.UPRIGHT,
		color = ModelKit.INK,
		transparency = 1,
		name = "Collider",
		collide = true,
	})
end

-- Cette méthode permet de dresser le volcan et sa fumée, qui flotte doucement.
local function buildVolcano(stage)
	local at = Scenes.landmark(stage, "volcano", -29, "prehistoire/volcan", 90)
	local kit = Build.object(stage, "Smoke")
	kit.model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	for index, puff in PUFFS do
		local first = #kit.pieces + 1
		kit:add({
			shape = "ball",
			size = Vector3.new(puff[3] * 1.35, puff[3] * 0.85, puff[3]),
			at = CFrame.new(at.Position + Vector3.new(puff[1], puff[2], 0)),
			color = SMOKE,
			outline = 0.5,
			name = "Puff",
		})
		for piece = first, #kit.pieces do
			Motion.mark(kit.pieces[piece].part, "smoke", at, index * 0.9)
		end
	end
end

-- Cette méthode permet de bâtir la zone lorsque le serveur démarre ; `terraces` : celles de Layout, par leur nom.
function Hill.build(stage, terraces)
	local kit = stage.ground
	Build.terrace(kit, terraces.hill, 0, Hill.SOIL, BODY)
	Build.terrace(kit, terraces.nest, 36, Hill.SOIL, BODY)
	Build.ramp(kit, terraces.nestWalk, 36, RAMP, BODY, EDGE)
	Build.ramp(kit, terraces.hillRamp, 0, RAMP, BODY, EDGE)
	-- Face à la ville, puis aux quais ; le grand passage est au bout de la rampe
	Build.cliff(kit, { 175, -130 }, { 440, -130 }, 0, 0, 36, ROCKS, { { 131, 159 } }, 7)
	Build.cliff(kit, { 175, -335 }, { 175, -130 }, -90, 0, 36, ROCKS, nil, 8)
	-- Le socle du nid, vu de la prairie ; sa passerelle y arrive
	Build.cliff(kit, { 175, -142 }, { 236, -142 }, 0, 36, 43.6, ROCKS, nil, 9)
	Build.cliff(kit, { 236, -142 }, { 236, -215 }, 90, 36, 43.6, ROCKS, { { 2, 14 } }, 10)
	Build.cliff(kit, { 236, -215 }, { 175, -215 }, 180, 36, 43.6, ROCKS, nil, 11)
	Build.gate(stage)

	-- Les chemins de terre : de la porte à la boutique, et au nid
	Build.slab(kit, 266, 394, -152.5, -143.5, Build.LAYER.walk, PATH, true)
	Build.slab(kit, 314, 326, -143.5, -131, Build.LAYER.walk, PATH)
	Build.slab(kit, 316, 324, -164, -152.5, Build.LAYER.walk, PATH)
	-- Le ravin, entre la fête et la colline
	for _, side in { { 256, 307 }, { 333, 440 } } do
		Build.slab(kit, side[1], side[2], -129.8, -60.2, Build.LAYER.walk, DARK)
	end
	Build.slab(kit, 175.2, 256, -129.8, -103.5, Build.LAYER.walk, DARK)

	buildVolcano(stage)
	Build.cards(stage, { { image = "prehistoire/squelette", x = 347, z = -322, width = 60, solid = 6 } })
	for _, row in PLANTS do
		Build.cards(stage, {
			{
				image = "prehistoire/" .. row[1],
				x = row[2],
				z = row[3],
				width = row[4],
				solid = row[5],
				y = row[6],
			},
		})
	end
	for _, row in BONES do
		buildBone(stage, row)
	end
	local roof, at = Scenes.shop(stage, "fossil", {
		image = "prehistoire/fossilshop_devanture",
		wall = STONE,
		floor = Color3.fromRGB(202, 146, 88),
		name = "FOSSIL SHOP",
		ink = ModelKit.INK,
		door = { 399, 501, 624 },
		text = { 292, 98, 441, 103 },
		-- Une voûte de grandes feuilles, dans la courbe de celle de la façade
		roof = {
			across = "x",
			profile = {
				{ -13.8, 12.2 },
				{ -9.2, 14.5 },
				{ -3.2, 15.8 },
				{ 3.2, 15.8 },
				{ 9.2, 14.5 },
				{ 13.8, 12.2 },
			},
			from = -11.6,
			to = 10.2,
			colors = { LEAF, LEAF_DARK },
			wall = STONE,
			walls = { -12.6, 12.6 },
			ends = { -10.55, 9.9, 11 },
		},
	})
	-- Sous la voûte, le haut des deux longs murs, puis la pointe des feuilles qui pendent
	for _, side in { -1, 1 } do
		roof:add({
			shape = "box",
			size = Vector3.new(0.6, 1.9, 20.6),
			at = at * CFrame.new(side * 12.55, 11.9, -0.1),
			color = STONE,
			name = "Gable",
		})
		for index = 1, 6 do
			roof:add({
				shape = "box",
				size = Vector3.new(0.4, 1.9, 1.9),
				at = at * CFrame.new(side * 13.5, 11.25, index * 3.5 - 12.9) * CFrame.Angles(math.pi / 4, 0, 0),
				color = if index % 2 == 0 then LEAF else LEAF_DARK,
				outline = Build.THIN,
				name = "Leaf",
			})
		end
	end
	-- Le bord sud, au-dessus du ravin, de part et d'autre de la porte
	Build.fence(stage, 238, -131.5, 300, -131.5, Color3.fromRGB(255, 244, 214))
	Build.fence(stage, 340, -131.5, 388, -131.5, Color3.fromRGB(255, 244, 214))
	Scenes.plain(stage, 175, 785, -690, -335, DARK)
	Scenes.plain(stage, 440, 785, -335, -62, DARK)
	Scenes.hills(stage, { MEADOW, DARK }, {
		{ 190, -470, 210, 70, 130 },
		{ 345, -490, 230, 88, 140 },
		{ 500, -455, 190, 66, 130 },
		{ 585, -330, 130, 82, 210 },
		{ 580, -170, 130, 62, 190 },
	})
end

return Hill
