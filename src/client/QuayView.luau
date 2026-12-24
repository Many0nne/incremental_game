-- Le quai, derrière le pont : des planches, des bittes d'amarrage et leurs cordages, un coin pêche, des barils d'encre, le bassin et le
-- barrage de la vanne. Tout est en papier blanc ; quand la zone s'ouvre, la couleur traverse le pont et gagne le quai. Vu par son seul
-- joueur, comme le reste du décor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Zones = require(Shared:WaitForChild("Zones"))
local CardModel = require(Shared:WaitForChild("Models"):WaitForChild("CardModel"))

local Effects = require(script.Parent:WaitForChild("Effects"))

local QUAY, JETTY, SLUICE = Layout.QUAY, Layout.JETTY, Layout.SLUICE
local WOODS = {
	Color3.fromRGB(236, 180, 116),
	Color3.fromRGB(222, 160, 98),
	Color3.fromRGB(246, 200, 142),
	Color3.fromRGB(208, 146, 90),
}
local BEAM = Color3.fromRGB(150, 98, 62)
local STEEL, CONCRETE = Color3.fromRGB(96, 106, 138), Color3.fromRGB(188, 194, 212)
local ROPE = Color3.fromRGB(250, 214, 140)
local GREEN = Color3.fromRGB(64, 200, 120)
-- Ce que retient le barrage tant que The Deep End est en chantier ; bâtie, la mer est à SeaView
local INK_SEA = Color3.fromRGB(40, 34, 92)
-- Planches : largeur visée et fente entre elles, en studs
local PITCH, GAP = 4.3, 0.3
-- Une pièce prend sa couleur en tant de secondes ; la vague part du bout du pont (studs/s)
local FADE_SECONDS, WAVE_SPEED = 0.35, 42
local WAVE_FROM = Vector3.new(JETTY.x, 0, QUAY.south)

local QuayView = {}
local kit
-- Ce qui prendra sa couleur : { part, paper, color, delay }
local pieces = {}
-- Barils à la dérive : { pieces, at, phase }
local floats = {}
local waveAt: number? = nil
local clock = 0

-- Cette méthode permet d'ajouter une pièce de papier qui prendra la couleur `spec.color` quand la vague l'atteindra.
local function add(spec)
	local color, paper = spec.color, spec.paper or ModelKit.PAPER
	spec.color = paper
	local part = kit:add(spec)
	local delay = (part.CFrame.Position - WAVE_FROM).Magnitude / WAVE_SPEED
	table.insert(pieces, { part = part, paper = paper, color = color, delay = delay })
	return part
end

-- Cette méthode permet de poser les planches d'un plancher, d'un coin à l'autre, sur la dalle sombre du décor commun (server/World/Docks), qui les
-- porte et fait les fentes. De vraies pièces : peintes sur une toile, elles passeraient devant les décors en carton posés dessus.
local function addDeck(x1: number, x2: number, z1: number, z2: number, random: Random)
	local rows = math.round((x2 - x1) / PITCH)
	local pitch, depth = (x2 - x1) / rows, z2 - z1
	for row = 1, rows do
		-- Deux planches bout à bout, le joint jamais au même endroit ; une seule sur la jetée, trop courte
		local joint = if depth > 15 then random:NextNumber(0.3, 0.7) else 1
		for index, span in { { 0, joint }, { joint, 1 } } do
			if span[2] - span[1] < 0.01 then
				continue
			end
			local x, z = x1 + (row - 0.5) * pitch, z1 + depth * (span[1] + span[2]) / 2
			add({
				shape = "box",
				size = Vector3.new(pitch - GAP, 0.12, depth * (span[2] - span[1]) - GAP),
				at = CFrame.new(x, QUAY.y - 0.06, z) * CFrame.Angles(0, math.rad(random:NextNumber(-0.35, 0.35)), 0),
				color = WOODS[(row * 3 + index + random:NextInteger(0, 1)) % #WOODS + 1],
				name = "Plank",
			})
		end
	end
end

-- Cette méthode permet de planter une bitte d'amarrage : une carte (client/CardView la tourne), et ce qui arrête le joueur, invisible pour sa caméra.
local function addBollard(x: number, z: number)
	local at = CFrame.new(x, QUAY.y, z)
	CardModel.build({ image = "docks/bitte", at = at, width = 4.4 }).Parent = kit.model
	kit:add({
		shape = "box",
		size = Vector3.new(1.7, 2.6, 1.7),
		at = at * CFrame.new(0, 1.3, 0),
		color = ModelKit.INK,
		transparency = 1,
		name = "Collider",
		collide = true,
	})
end

-- Cette méthode permet de laisser pendre un cordage entre deux bittes.
local function addRope(from: Vector3, to: Vector3)
	local links = 4
	-- Cette méthode permet de situer un point du cordage, d'un bout (0) à l'autre (1).
	local function along(t: number): Vector3
		return from:Lerp(to, t) - Vector3.new(0, 4 * 1.1 * t * (1 - t), 0)
	end
	for link = 1, links do
		local a, b = along((link - 1) / links), along(link / links)
		add({
			shape = "box",
			size = Vector3.new((b - a).Magnitude + 0.1, 0.4, 0.4),
			at = CFrame.lookAt(a:Lerp(b, 0.5), b) * ModelKit.FORWARD,
			color = ROPE,
			-- Du papier blanc sur du papier blanc ne se verrait pas
			paper = Color3.fromRGB(196, 194, 206),
			name = "Rope",
		})
	end
end

-- Cette méthode permet de border le quai et la jetée : bittes, cordages entre elles, sauf devant la jetée.
local function buildEdge()
	local z = QUAY.north + 1.5
	local west, east = JETTY.x - JETTY.halfWidth - 1.6, JETTY.x + JETTY.halfWidth + 1.6
	for _, list in { { -160, -130, -100, -60, -34, west }, { east, 27, 44, 58, 73, 90, 120, 142 } } do
		for index, x in list do
			addBollard(x, z)
			-- Pas de cordage devant le canapé : on y pêche
			if list[index + 1] and x ~= -60 then
				addRope(Vector3.new(x, 2.5, z), Vector3.new(list[index + 1], 2.5, z))
			end
		end
	end
	if Zones.isComing("deep") then
		-- Le bout de la jetée ; plus tard, elles gêneraient qui passe sous la vanne
		for _, side in { -1, 1 } do
			addBollard(JETTY.x + side * (JETTY.halfWidth - 1.3), JETTY.north + 1.5)
		end
	end
end

-- Cette méthode permet de fabriquer un baril d'encre debout en `at` (son milieu), cerclé, et de connaître ses pièces.
local function addBarrel(at: CFrame, color: Color3)
	local first = #kit.pieces + 1
	add({
		shape = "tube",
		size = Vector3.new(4.2, 3.4, 3.4),
		at = at * ModelKit.UPRIGHT,
		color = color,
		outline = 0.22,
		name = "Barrel",
	})
	add({
		shape = "tube",
		size = Vector3.new(0.6, 3.7, 3.7),
		at = at * ModelKit.UPRIGHT,
		color = Color3.new(1, 1, 1),
		name = "BarrelBand",
	})
	return table.move(kit.pieces, first, #kit.pieces, 1, {})
end

-- Cette méthode permet de meubler le quai : la canne à pêche du canapé, les barils empilés, et ceux qui dérivent.
local function buildScenes()
	-- La canne sort de derrière l'accoudoir ; au bout de la ligne, une botte (Layout.PROPS)
	local grip, tip = Vector3.new(-43.6, 2.2, -168), Vector3.new(-38, 10.6, -177.8)
	add({
		shape = "tube",
		size = Vector3.new((tip - grip).Magnitude, 0.42, 0.42),
		at = CFrame.lookAt(grip:Lerp(tip, 0.5), tip) * ModelKit.FORWARD,
		color = BEAM,
		outline = 0.12,
		name = "Rod",
	})
	kit:add({
		shape = "tube",
		size = Vector3.new(tip.Y - 7, 0.12, 0.12),
		at = CFrame.new(tip.X, (tip.Y + 7) / 2, tip.Z) * ModelKit.UPRIGHT,
		color = ModelKit.INK,
		name = "Line",
	})
	local floor = QUAY.y + 2.1
	addBarrel(CFrame.new(-92, floor, -160), ModelKit.PAINTS[1])
	addBarrel(CFrame.new(-87.4, floor, -161.5), ModelKit.PAINTS[2])
	addBarrel(CFrame.new(-89.8, floor + 4.3, -160.9) * CFrame.Angles(0, 0.4, 0), ModelKit.PAINTS[3])
	for index, spot in { { -30, -181, 3 }, { 45, -180, 1 }, { 92, -182, 2 } } do
		local at = CFrame.new(spot[1], 0.5, spot[2]) * CFrame.Angles(0, index * 1.7, 0)
		local list =
			addBarrel(at * CFrame.Angles(0, 0, math.pi / 2), if index == 1 then GREEN else ModelKit.PAINTS[spot[3]])
		table.insert(floats, { pieces = list, at = at, phase = index * 2.1 })
	end
end

-- Cette méthode permet de poser l'eau du bassin, le barrage et la mer d'encre qu'il retient.
local function buildBasin()
	local wide, front = QUAY.maxX - QUAY.minX, SLUICE.z + 3
	local middle = (QUAY.minX + QUAY.maxX) / 2
	add({
		shape = "box",
		size = Vector3.new(wide, 0.06, QUAY.north - front + 2),
		at = CFrame.new(middle, 0.05, (QUAY.north + front) / 2),
		color = ModelKit.RIVER,
		paper = ModelKit.RIVER_PAPER,
		name = "Basin",
	})
	local random = Random.new(11)
	for index = 1, 12 do
		local x = -130 + index * 20 + random:NextNumber(-6, 6)
		add({
			shape = "box",
			size = Vector3.new(random:NextNumber(3, 5), 0.05, 0.35),
			at = CFrame.new(x, 0.1, random:NextNumber(front + 4, QUAY.north - 3)),
			color = Color3.new(1, 1, 1),
			paper = Color3.fromRGB(110, 180, 240),
			name = "Wave",
		})
	end
	-- D'un seul tenant, ou percé sous la vanne quand on y passe ; de même pour le seuil, au ras de l'eau
	local isWhole = Zones.isComing("deep")
	local west, east = SLUICE.x - 8, SLUICE.x + 8
	local dams: { { number } } = { { QUAY.minX, QUAY.maxX } }
	local sills: { { number } } = { { west - 8, east + 8 } }
	if not isWhole then
		dams, sills = { { QUAY.minX, west }, { east, QUAY.maxX } }, { { west - 8, west }, { east, east + 8 } }
	end
	for _, span in dams do
		add({
			shape = "box",
			size = Vector3.new(span[2] - span[1], SLUICE.y - 0.8, 4),
			at = CFrame.new((span[1] + span[2]) / 2, (SLUICE.y - 0.8) / 2, SLUICE.z),
			color = CONCRETE,
			outline = 0.3,
			name = "Dam",
		})
	end
	for _, span in sills do
		add({
			shape = "box",
			size = Vector3.new(span[2] - span[1], 1, 6),
			at = CFrame.new((span[1] + span[2]) / 2, 0.5, SLUICE.z + 2.6),
			color = CONCRETE,
			outline = 0.24,
			name = "DamSill",
		})
	end
	-- Les contreforts
	for _, x in { -100, -62, 78, 116 } do
		add({
			shape = "box",
			size = Vector3.new(6, SLUICE.y + 1, 6),
			at = CFrame.new(x, (SLUICE.y + 1) / 2, SLUICE.z + 0.5),
			color = STEEL,
			outline = 0.3,
			name = "Buttress",
		})
	end
	if isWhole then
		kit:add({
			shape = "box",
			size = Vector3.new(wide, 0.1, 66),
			at = CFrame.new(middle, SLUICE.y - 1.6, SLUICE.z - 34),
			color = INK_SEA,
			name = "InkSea",
		})
	end
end

-- Ce qui fait le barrage vu du fond de la mer : bâti ici ; son pied, ses renforts, la berge et son chiffre rangé, par le serveur (World)
local DAM_HERE = { "Dam", "DamSill", "Buttress", "Basin", "Wave" }
local DAM_THERE = { "DamFoot", "DamRib", "DamBank" }
local damPieces: { Instance }? = nil

-- Cette méthode permet de relever les pièces du barrage, traits compris ; gardées dès que le décor du serveur est arrivé.
function QuayView.dam(): { Instance }
	if damPieces then
		return damPieces
	end
	local list = {}
	-- Cette méthode permet de retenir ce qui porte l'un de ces noms, ou son trait.
	local function keep(item: Instance, names: { string })
		if table.find(names, (string.gsub(item.Name, "Line$", ""))) then
			table.insert(list, item)
		end
	end
	for _, item in kit.model:GetChildren() do
		keep(item, DAM_HERE)
	end
	local here = #list
	local world = workspace:FindFirstChild("World")
	if world then
		for _, item in world:GetDescendants() do
			keep(item, DAM_THERE)
		end
		local number = world:FindFirstChild("SluiceNumber", true)
		if number and #list > here then
			for _, item in number:GetDescendants() do
				table.insert(list, item)
			end
			damPieces = list
		end
	end
	return list
end

-- Cette méthode permet de construire tout le quai en papier lorsque le client démarre.
function QuayView.start()
	kit = ModelKit.new("Quay")
	local random = Random.new(5)
	addDeck(QUAY.minX, QUAY.maxX, QUAY.north, QUAY.south, random)
	addDeck(JETTY.x - JETTY.halfWidth, JETTY.x + JETTY.halfWidth, JETTY.north, QUAY.north, random)
	if not Zones.isComing("deep") then
		-- Jusque sous la vanne (Layout.TERRACES)
		for _, ground in Layout.TERRACES do
			if ground.id == "deepJetty" or ground.id == "deepSill" then
				addDeck(
					ground.x - ground.halfX,
					ground.x + ground.halfX,
					ground.z - ground.halfZ,
					ground.z + ground.halfZ,
					random
				)
			end
		end
	end
	buildBasin()
	buildEdge()
	buildScenes()
	kit.model.Parent = workspace
end

-- Cette méthode permet de colorier le quai lorsque sa zone s'ouvre. `silent` : elle l'était déjà quand le joueur a chargé.
function QuayView.color(silent: boolean)
	if silent then
		for _, piece in pieces do
			piece.part.Color = piece.color
		end
	else
		waveAt = 0
	end
end

-- Cette méthode permet d'avancer la vague de couleur, avec quelques gouttes sur son passage.
local function stepWave(dt: number)
	local now = (waveAt :: number) + dt
	waveAt = now
	local isOver = true
	for index, piece in pieces do
		local t = math.clamp((now - piece.delay) / FADE_SECONDS, 0, 1)
		if t > 0 and piece.shown ~= 1 then
			piece.part.Color = piece.paper:Lerp(piece.color, t)
			if not piece.shown and index % 6 == 0 then
				Effects.burst(
					piece.part.CFrame.Position + Vector3.new(0, 1, 0),
					{ piece.color, Color3.new(1, 1, 1) },
					3,
					4
				)
			end
			piece.shown = t
		end
		isOver = isOver and t >= 1
	end
	if isOver then
		waveAt = nil
	end
end

-- Cette méthode permet d'animer le quai à chaque image : la couleur qui le gagne, les barils qui dansent sur l'eau quand on y est.
function QuayView.step(dt: number, from: Vector3?)
	clock += dt
	if waveAt then
		stepWave(dt)
	end
	if not from or from.Z > Layout.RIVER.z + 30 then
		return
	end
	for _, float in floats do
		local beat = clock * 1.3 + float.phase
		local at = float.at
			* CFrame.new(math.sin(beat * 0.4) * 1.5, math.sin(beat) * 0.3, 0)
			* CFrame.Angles(math.sin(beat * 0.8) * 0.14, 0, math.cos(beat) * 0.09)
		local toFloat = at * float.at:Inverse()
		for _, piece in float.pieces do
			piece.part.CFrame = toFloat * piece.offset
		end
	end
end

return QuayView
