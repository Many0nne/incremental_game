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

-- Cette méthode permet de dresser le silo lorsque le client démarre.
function SiloView.start()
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
		Effects.label(BASE * pixelAt(512, 700) + Vector3.new(0, 0, 3), "TO BE PAINTED...", ModelKit.PAINTS[1], true)
	end
end

return SiloView
