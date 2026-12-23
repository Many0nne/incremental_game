-- Le coin de Sket, à gauche de sa rampe : une palissade à son nom, ses pneus, sa palette, un lampadaire. Tout est en papier
-- blanc, puis prend ses couleurs quête après quête, comme le reste du monde. Vu par son seul joueur.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Story = require(Shared:WaitForChild("Story"))

local Effects = require(script.Parent:WaitForChild("Effects"))

local RUBBER, RUBBER_TOP = Color3.fromRGB(58, 50, 84), Color3.fromRGB(96, 86, 130)
local STEEL = Color3.fromRGB(96, 106, 138)
local WOOD = Color3.fromRGB(235, 178, 112)
local PLANKS = {
	ModelKit.PAINTS[2],
	Color3.fromRGB(40, 196, 150),
	ModelKit.PAINTS[2],
	Color3.fromRGB(150, 100, 240),
}
local SPILL = Color3.fromRGB(196, 226, 255)
-- La palissade : bord gauche, pas entre deux planches, profondeur
local LEFT, PITCH, FENCE_Z = 15.6, 2.35, -80
local HEIGHTS = { 9.4, 10.6, 9.8, 11.4, 10.2, 11, 9.6, 10.8, 8.8 }
-- Une pièce prend sa couleur en tant de secondes ; la vague avance de Sket vers les bords
local FADE_SECONDS, WAVE_SPEED = 0.35, 16

local SketCorner = {}
local home = Layout.CHARACTERS.sket
-- Pièces à colorier : { part, color, stage, delay }, et images : { line, fill, stage, delay }
local pieces, tags = {}, {}
local stage, waveAt, spill, cone = 0, nil, nil, nil
local kit

-- Cette méthode permet d'ajouter une pièce de papier qui prendra la couleur `spec.color` à l'étape `at`.
local function add(at: number, spec)
	local color = spec.color
	spec.color = ModelKit.PAPER
	local part = kit:add(spec)
	local distance = math.abs(part.Position.X - home.x)
	table.insert(pieces, { part = part, color = color, stage = at, delay = distance / WAVE_SPEED })
	return part
end

-- Cette méthode permet de peindre un dessin du jeu sur la palissade : au trait, puis en couleur à l'étape `at`.
local function addTag(at: number, name: string, x: number, y: number, size: number, tilt: number)
	local part = Paper.part("Tag", Vector3.new(size, size, 0.05))
	part.CFrame = CFrame.new(x, y, FENCE_Z + 0.75) * CFrame.Angles(0, 0, math.rad(tilt))
	local canvas = Paper.canvas(part, Enum.NormalId.Back, size, size)
	local line, fill = Paper.image(canvas, name .. "_trait", 1), Paper.image(canvas, name .. "_rempli", 2)
	fill.Visible = false
	part.Parent = kit.model
	table.insert(tags, { line = line, fill = fill, stage = at, delay = math.abs(x - home.x) / WAVE_SPEED })
end

-- Cette méthode permet d'écrire le nom de Sket sur la palissade, à la bombe : gris d'abord, puis rouge vif.
local function addName(at: number, x: number, y: number)
	local part = Paper.part("Name", Vector3.new(12.5, 5.4, 0.05))
	part.CFrame = CFrame.new(x, y, FENCE_Z + 0.8) * CFrame.Angles(0, 0, math.rad(4))
	local canvas = Paper.canvas(part, Enum.NormalId.Back, 12.5, 5.4)
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.LuckiestGuy
	text.Text = "SKET"
	text.TextScaled = true
	text.TextColor3 = ModelKit.PAPER
	text.Parent = canvas
	local edge = Instance.new("UIStroke")
	edge.Thickness = 7
	edge.Color = ModelKit.INK
	edge.Parent = text
	part.Parent = kit.model
	table.insert(tags, { text = text, stage = at, delay = math.abs(x - home.x) / WAVE_SPEED })
end

-- Cette méthode permet de poser un pneu, à plat ou debout selon `turn`.
local function addTire(at: number, place: CFrame, turn: CFrame)
	add(at, {
		shape = "tube",
		size = Vector3.new(1.9, 5.6, 5.6),
		at = place * turn,
		color = RUBBER,
		outline = 0.26,
		name = "Tire",
		collide = true,
	})
	add(at, {
		shape = "tube",
		size = Vector3.new(2, 2.6, 2.6),
		at = place * turn,
		color = RUBBER_TOP,
		outline = 0.16,
		name = "TireHole",
	})
end

-- Cette méthode permet de construire tout le coin en papier lorsque le client démarre.
function SketCorner.start()
	kit = ModelKit.new("SketCorner")
	-- Étape 1 : la palissade, de travers comme montée à la main, et sa palette
	for index, height in HEIGHTS do
		local lean = math.rad(((index * 37) % 7 - 3) * 0.7)
		add(1, {
			shape = "box",
			size = Vector3.new(2.15, height, 0.7),
			at = CFrame.new(LEFT + (index - 0.5) * PITCH, height / 2, FENCE_Z) * CFrame.Angles(0, 0, lean),
			color = PLANKS[index % #PLANKS + 1],
			outline = 0.26,
			name = "Plank",
			collide = true,
		})
	end
	add(1, {
		shape = "box",
		size = Vector3.new(8, 1.4, 5.5),
		at = CFrame.new(home.x, 0.7, home.z),
		color = WOOD,
		outline = 0.26,
		name = "Pallet",
		collide = true,
	})
	addTag(1, "page/crane", 20.4, 5.4, 8.6, -6)
	addName(1, 30, 6.6)

	-- Étape 2 : les pneus
	for level, slide in { 0, 0.5, -0.3 } do
		addTire(2, CFrame.new(17.6 + slide, level * 1.95 - 0.95, -73.5), ModelKit.UPRIGHT)
	end
	addTire(2, CFrame.new(22.2, 2.8, -76) * CFrame.Angles(0, 0.5, 0), CFrame.Angles(0, math.pi / 2, 0))
	addTag(2, "page/skate", 31.5, 2.9, 5.6, 3)

	-- Étape 3 : le lampadaire s'allume sur lui
	local pole = CFrame.new(14.2, 0, -78)
	for _, spec in
		{
			{ shape = "tube", size = Vector3.new(15, 0.9, 0.9), at = pole * CFrame.new(0, 7.5, 0) * ModelKit.UPRIGHT },
			{ shape = "tube", size = Vector3.new(6, 0.8, 0.8), at = pole * CFrame.new(2.8, 14.8, 0) },
			{ shape = "box", size = Vector3.new(3.4, 1.1, 2.4), at = pole * CFrame.new(6, 14.4, 0) },
		}
	do
		(spec :: any).color, (spec :: any).outline, (spec :: any).name = STEEL, 0.24, "Lamp"
		add(3, spec)
	end
	add(3, {
		shape = "ball",
		size = Vector3.new(2.6, 1.6, 2),
		at = pole * CFrame.new(6, 13.7, 0),
		color = ModelKit.GOLD,
		outline = 0.16,
		name = "Bulb",
	})
	cone = kit:add({
		shape = "tube",
		size = Vector3.new(0.05, 11, 11),
		at = CFrame.new(20.2, 0.14, -75) * ModelKit.UPRIGHT,
		color = Color3.fromRGB(255, 236, 150),
		transparency = 1,
		name = "LampLight",
	})
	-- La couleur déborde au sol, un peu plus à chaque quête
	spill = kit:add({
		shape = "tube",
		size = Vector3.new(0.05, 1, 1),
		at = CFrame.new(25, 0.04, -73.5) * ModelKit.UPRIGHT,
		color = SPILL,
		transparency = 1,
		name = "Spill",
	})
	kit.model.Parent = workspace
end

-- Cette méthode permet de mettre une pièce ou un dessin à sa couleur finale, à la part `t` (0 à 1).
local function paint(t: number, piece, tag)
	if piece then
		piece.part.Color = ModelKit.PAPER:Lerp(piece.color, t)
	elseif tag.text then
		tag.text.TextColor3 = ModelKit.PAPER:Lerp(ModelKit.PAINTS[1], t)
	else
		tag.fill.Visible = t > 0
		tag.fill.ImageTransparency = 1 - t
	end
end

-- Cette méthode permet de colorier ce que la quête en cours prouve comme gagné. `silent` : déjà gagné au chargement.
function SketCorner.setQuest(id: string, silent: boolean)
	local done = Story.progress("sket", id)
	if done == stage then
		return
	end
	stage = done
	waveAt = if silent then -100 else 0
end

-- Cette méthode permet d'avancer la vague de couleur à chaque image ; rien à faire une fois qu'elle est passée.
function SketCorner.step(dt: number)
	if not waveAt then
		return
	end
	local before = waveAt
	waveAt = if waveAt < 0 then 100 else waveAt + dt
	local isOver = true
	for _, list in { pieces, tags } do
		for _, item in list do
			local t = if item.stage <= stage then math.clamp((waveAt - item.delay) / FADE_SECONDS, 0, 1) else 0
			if item.shown ~= t and item.stage <= stage and (item.shown or 0) < 1 then
				paint(t, if item.part then item else nil, item)
				if (item.shown or 0) == 0 and t > 0 and before >= 0 then
					local at = if item.part then item.part.Position else nil
					if at then
						Effects.burst(at, { item.color, Color3.new(1, 1, 1) }, 3, 3.5)
					end
				end
				item.shown = t
			end
			isOver = isOver and (item.stage > stage or t >= 1)
		end
	end
	local flood = math.clamp(waveAt / 1.4, 0, 1)
	local radius = (8 + 2.6 * stage) * (1 - (1 - flood) ^ 3)
	spill.Transparency = 0
	spill.Size = Vector3.new(0.05, radius * 2, radius * 2)
	cone.Transparency = if stage >= 3 then 1 - 0.55 * flood else 1
	if isOver and flood >= 1 then
		waveAt = nil
	end
end

return SketCorner
