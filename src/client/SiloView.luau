-- Le silo de Mamie Bombe, gris dès le début, avec ses repères : il ne se colorie pas au pinceau, c'est elle qui le peint. Une fois son bras
-- retrouvé, elle y trace son esquisse sous les yeux du joueur, à grands jets de bombe. Vu par son seul joueur.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local SiloModel = require(Shared:WaitForChild("Models"):WaitForChild("SiloModel"))
local Story = require(Shared:WaitForChild("Story"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))

local WOOD = Color3.fromRGB(235, 178, 112)
local SPOT = Layout.SILO
local BASE = CFrame.new(SPOT.x, Layout.GROUND_Y, SPOT.z) * CFrame.Angles(0, math.rad(SPOT.turn), 0)
-- Quêtes rendues à Mamie qu'il faut pour que l'esquisse soit là
local SKETCH_AFTER = 2
-- Elle fête d'abord son bras, puis trace ; une giclée tous les `SPRAY_EVERY`
local WAIT_SECONDS, TRACE_SECONDS, SPRAY_EVERY = 2.3, 3, 0.07
-- Bords de la fresque, en pixels du dessin
local LEFT, TOP, RIGHT, BOTTOM = 211, 321, 815, 900

local SiloView = {}
local sketch: UIGradient, pixelAt: (number, number) -> Vector3
-- Âge du tracé (nil : rien en cours) ; `isKnown` : la sauvegarde est lue
local age: number?, nextSpray, isDone = nil, 0, false

-- Cette méthode permet de dévoiler l'esquisse, de 0 à 1 : le dégradé court sur toute la façade, plus large que la fresque.
local function show(amount: number)
	local from, to = (LEFT - 100) / 860, (RIGHT - 100) / 860
	Paper.wipe(sketch, if amount <= 0 then 0 elseif amount >= 1 then 1 else from + (to - from) * amount)
end

-- Cette méthode permet de poser le coin de Mamie : la caisse où elle se perche, et ses bombes vides autour.
local function buildCorner()
	local home = Layout.CHARACTERS.mamie
	local base = CFrame.new(home.x, Layout.GROUND_Y, home.z) * CFrame.Angles(0, math.rad(8), 0)
	local kit = ModelKit.new("MamieCorner")
	-- Un peu en arrière : elle se tient au bord, et ses chaussures passent devant
	kit:add({
		shape = "box",
		size = Vector3.new(7.4, 2.3, 4.4),
		at = base * CFrame.new(0, 1.15, -1.4),
		color = WOOD,
		outline = 0.24,
		name = "Crate",
	})
	for _, y in { 0.62, 1.68 } do
		kit:add({
			shape = "box",
			size = Vector3.new(7.5, 0.16, 4.5),
			at = base * CFrame.new(0, y, -1.4),
			color = ModelKit.INK,
			name = "Slat",
		})
	end
	-- Debout, debout, et une qui a roulé
	for index, can in
		{
			{ at = CFrame.new(5, 1.1, 0.4) * ModelKit.UPRIGHT },
			{ at = CFrame.new(6.6, 1.1, -0.8) * ModelKit.UPRIGHT },
			{ at = CFrame.new(-5.4, 0.7, 1) * CFrame.Angles(0, 0.5, 0) },
		}
	do
		kit:add({
			shape = "tube",
			size = Vector3.new(2.2, 1.4, 1.4),
			at = base * can.at,
			color = ModelKit.PAINTS[index],
			outline = 0.18,
			name = "Can",
		})
		kit:add({
			shape = "tube",
			size = Vector3.new(0.7, 0.8, 0.8),
			at = base * can.at * CFrame.new(1.4, 0, 0),
			color = Color3.new(1, 1, 1),
			outline = 0.14,
			name = "Nozzle",
		})
	end
	kit.model.Parent = workspace
end

-- Cette méthode permet de connaître la place et la taille de la fresque lorsque rien ne doit la couvrir à l'écran.
function SiloView.box(): (CFrame, Vector3)
	local low, high = pixelAt(LEFT, BOTTOM), pixelAt(RIGHT, TOP)
	return BASE * CFrame.new(low:Lerp(high, 0.5)), Vector3.new(high.X - low.X, high.Y - low.Y, 0.1)
end

-- Cette méthode permet de dresser le silo lorsque le client démarre.
function SiloView.start()
	buildCorner()
	local kit
	kit, sketch, pixelAt = SiloModel.build(SPOT.width)
	for _, piece in kit.pieces do
		piece.part.CFrame = BASE * piece.offset
	end
	-- Un seul mur invisible : la caméra bondirait sur le joueur derrière une pièce visible et solide
	local wall = Instance.new("Part")
	wall.Name = "Collider"
	wall.Size = Vector3.new(SPOT.width * 0.8, 30, 11)
	wall.CFrame = BASE * CFrame.new(0, 15, 0)
	wall.Transparency = 1
	wall.Anchored = true
	wall.CanTouch = false
	wall.CanQuery = false
	wall.CastShadow = false
	wall.Parent = kit.model
	show(0)
	kit.model.Parent = workspace
end

-- Cette méthode permet de mettre le silo au point où en est Mamie. `silent` : déjà gagné au chargement ; sinon, elle trace devant nous.
function SiloView.setQuest(id: string, silent: boolean)
	local isEarned = Story.progress("mamie", id) >= SKETCH_AFTER
	if not isEarned or isDone then
		return
	end
	isDone = true
	if silent then
		show(1)
	else
		age, nextSpray = -WAIT_SECONDS, 0
	end
end

-- Cette méthode permet de tracer l'esquisse à chaque image ; `from` : la bombe de Mamie.
function SiloView.step(dt: number, from: () -> Vector3)
	if not age then
		return
	end
	age += dt
	local t = math.clamp(age / TRACE_SECONDS, 0, 1)
	show(t)
	if age >= 0 and age >= nextSpray and t < 1 then
		nextSpray = age + SPRAY_EVERY
		-- La peinture monte et descend le long du bord qui avance
		local sweep = 0.5 + 0.5 * math.sin(age * 9)
		local goal = BASE * pixelAt(LEFT + (RIGHT - LEFT) * t, TOP + (BOTTOM - TOP) * sweep)
		Effects.drop(from(), function()
			return goal
		end, ModelKit.PAINTS[1], 0.25, 2, 1.1)
		if math.random() < 0.3 then
			Audio.play("stroke", 0.8 + math.random() * 0.5)
		end
	end
	if t >= 1 then
		age = nil
		Audio.play("cheer")
	end
end

return SiloView
