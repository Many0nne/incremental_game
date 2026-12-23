-- Sket, le squelette skateur, tel que son joueur l'a complété : assis sans jambes, debout, puis sur sa rampe pour toujours.
-- Sa bulle montre ce qu'il veut. Un autocollant toujours face à la caméra, comme les gribouillis.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Story = require(Shared:WaitForChild("Story"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local QuestCard = require(script.Parent:WaitForChild("QuestCard"))

-- Un tiers plus grand que la taille conseillée : il doit se voir depuis la page
local WIDTH, HEIGHT = 7.5, 9.4
-- Hauteur de la palette de bois où il attend (SketCorner)
local PEDESTAL = 1.5
local IMAGES =
	{ sitting = "personnages/sket_assis", legs = "personnages/sket_debout", skating = "personnages/sket_skate" }
-- Haut de la tête dans l'image, en part de sa hauteur : la bulle s'y pose
local HEADS = { sitting = 0.7, legs = 0.88, skating = 0.94 }
-- Aller et retour dans la cuvette, et tous les combien il s'envole du bord en vrille
local RIDE_SECONDS, TRICK_EVERY = 3.4, 3
-- La réplique se lit de près, quelques secondes
local TALK_NEAR, TALK_SECONDS = 24, 6

local SketView = {}
local home = Layout.CHARACTERS.sket
local ramp
for _, spot in Layout.SCENERY do
	ramp = if spot.id == "ramp1" then spot else ramp
end

local clock = 0
local part: BasePart, shadow: BasePart
local faces = {}
local pose, shownPose = "sitting", nil
local joyUntil, morphAt = 0, -10
local gui, fill, card, words, tail
local talkUntil, wasNear, talked = 0, false, nil

-- Cette méthode permet de fabriquer la bulle : un fond étirable, sa pointe, la demande et la réplique.
local function buildBubble()
	gui = Instance.new("BillboardGui")
	gui.Name = "SketBubble"
	gui.Adornee = part
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Enabled = false
	fill = Paper.image(gui, "interface/bulle_fond", 1)
	fill.ScaleType = Enum.ScaleType.Slice
	fill.SliceCenter = Rect.new(64, 64, 192, 192)
	tail = Paper.image(gui, "interface/bulle_queue", 2)
	tail.AnchorPoint = Vector2.new(0.5, 0)
	card = QuestCard.new(fill)
	words = Instance.new("TextLabel")
	words.BackgroundTransparency = 1
	words.Font = Enum.Font.FredokaOne
	words.TextColor3 = ModelKit.INK
	words.TextWrapped = true
	words.ZIndex = 5
	words.Parent = fill
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

-- Cette méthode permet d'installer Sket lorsque le client démarre.
function SketView.start()
	part = Paper.part("Sket", Vector3.new(WIDTH, HEIGHT, 0.05))
	local canvas = Paper.canvas(part, Enum.NormalId.Front, WIDTH, HEIGHT)
	for name, image in IMAGES do
		faces[name] = Paper.image(canvas, image, 1)
		faces[name].Visible = false
	end
	part.Parent = workspace
	shadow = ModelKit.blob(5)
	shadow.Parent = workspace
	buildBubble()
end

-- Cette méthode permet de connaître la poitrine de Sket lorsque des pièces en jaillissent.
function SketView.position(): Vector3
	return part.Position
end

-- Cette méthode permet de le faire sauter de joie, et changer d'allure s'il vient de gagner quelque chose. `silent` : il
-- l'avait déjà quand le joueur a chargé.
function SketView.setQuest(id: string, silent: boolean)
	local _, gained = Story.progress("sket", id)
	pose = gained or "sitting"
	if silent then
		shownPose = pose
	elseif pose ~= shownPose then
		morphAt = clock
	end
	if not silent then
		joyUntil = clock + 2.2
	end
end

-- Cette méthode permet de placer Sket dans la cuvette : renvoie ses pieds et la pente qu'il suit. Tous les trois passages,
-- il s'envole du bord et fait un tour complet.
local function ride(): (Vector3, number)
	local turn = clock / RIDE_SECONDS
	local swing = math.sin(turn * math.pi * 2)
	local angle = math.rad(72) * swing
	-- Même courbe que la rampe (SceneryModel)
	local x = 7.6 * math.sin(angle)
	local y = 0.9 + 8.3 * (1 - math.cos(angle)) / (1 - math.cos(math.rad(80)))
	local lean = angle * 0.8
	-- Le sommet d'un côté : `turn` vaut un quart de tour
	local peak = math.abs((turn + 0.25) % 1 - 0.5) / 0.13
	if math.floor(turn + 0.25) % TRICK_EVERY == 0 and peak < 1 then
		local air = (1 - peak * peak)
		y += 5.5 * air
		local through = ((turn + 0.25) % 1 - 0.5) / 0.26 + 0.5
		lean += math.pi * 2 * through * through * (3 - 2 * through)
	end
	return Vector3.new(ramp.x + x * ramp.scale, Layout.GROUND_Y + y * ramp.scale, ramp.z + 1.5), lean
end

-- Cette méthode permet d'afficher la bulle à une taille lisible à l'écran, de près comme depuis la page ; `near` : distance
-- du joueur. Prête à rendre, elle saute sur place.
local function stepBubble(quest, count: number, isReady: boolean, near: number)
	gui.Enabled = quest ~= nil and quest.npc == "sket" and clock > joyUntil - 1
	if not gui.Enabled then
		return
	end
	if near < TALK_NEAR and not wasNear and talked ~= quest then
		talked, talkUntil = quest, clock + TALK_SECONDS
	end
	wasNear = near < TALK_NEAR

	local screen = workspace.CurrentCamera.ViewportSize.Y
	local height = math.clamp(math.round(screen * 0.085), 40, 84) * (if near > 60 then 0.85 else 1)
	local pad = height * 0.36
	local isTalking = clock < talkUntil and quest.line ~= nil
	local speech = if isTalking then height * 0.95 else 0
	local wide = QuestCard.show(card, quest, count, isReady, 0, 0, height)
	local inner = math.max(wide, if isTalking then height * 3.6 else 0)
	QuestCard.show(card, quest, count, isReady, pad + (inner - wide) / 2, pad + speech, height)
	words.Visible = isTalking
	if isTalking then
		words.Text = quest.line
		words.TextSize = math.round(height * 0.33)
		words.Position = UDim2.fromOffset(pad, pad * 0.8)
		words.Size = UDim2.fromOffset(inner, speech)
	end
	local width, tall = inner + pad * 2, height + speech + pad * 2
	-- L'épaisseur du trait suit la taille de la bulle
	local scale = height / 150
	fill.SliceScale = scale
	fill.Size = UDim2.fromOffset(width, tall)
	tail.Size = UDim2.fromOffset(112 * scale * 1.3, 80 * scale * 1.3)
	tail.Position = UDim2.fromOffset(width / 2, tall - 30 * scale)
	local whole = tall + 46 * scale
	gui.Size = UDim2.fromOffset(width, whole)
	local hop = if isReady then math.abs(math.sin(clock * 5)) * 1.3 else math.sin(clock * 2.2) * 0.2
	-- Au-dessus de sa tête : la bulle grandit vers le haut, quelle que soit la distance
	gui.SizeOffset = Vector2.new(0, 0.5)
	gui.StudsOffsetWorldSpace = Vector3.new(0, HEIGHT * (HEADS[pose] - 0.5) + 0.4 + hop, 0)
	fill.ImageColor3 = if isReady
		then Color3.new(1, 1, 1):Lerp(ModelKit.GOLD, 0.45 + 0.25 * math.sin(clock * 8))
		else Color3.new(1, 1, 1)
	tail.ImageColor3 = fill.ImageColor3
end

-- Cette méthode permet d'animer Sket et sa bulle à chaque image. `quest` : la quête en cours (nil : plus aucune), `count`
-- ses cases cochées, `isReady` : à rendre ; `from` : position du joueur.
function SketView.step(dt: number, quest, count: number, isReady: boolean, from: Vector3?)
	clock += dt
	if not shownPose then
		-- Sauvegarde pas encore là : on ne sait pas à quoi il ressemble
		return
	end
	-- Il change d'allure au milieu de l'éclat, tassé sur lui-même
	local morph = (clock - morphAt) / 0.5
	if shownPose ~= pose and morph >= 0.5 then
		shownPose = pose
		Audio.play("rise")
		Effects.burst(
			part.Position,
			{ ModelKit.GOLD, ModelKit.PAINTS[1], ModelKit.PAINTS[2], Color3.new(1, 1, 1) },
			26,
			9
		)
	end
	for name, face in faces do
		face.Visible = name == shownPose
	end

	local camera = workspace.CurrentCamera.CFrame
	local flat = Vector3.new(camera.LookVector.X, 0, camera.LookVector.Z)
	local look = if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis
	local pitch = math.clamp(-camera.LookVector.Y, 0, 0.9) * 0.45
	-- La face avant (-Z) regarde la caméra, un peu renversée quand elle plonge
	local facing = CFrame.lookAt(Vector3.zero, -look) * CFrame.Angles(pitch, 0, 0)

	local joyful = clock < joyUntil
	local feet, lean, squash = nil, 0, 0
	local ground = Layout.GROUND_Y + 0.12
	if shownPose == "skating" and morph >= 1 then
		feet, lean = ride()
		-- Vu de dos, la pente s'inverse
		lean *= if camera.RightVector.X >= 0 then 1 else -1
		if joyful then
			feet += Vector3.new(0, math.abs(math.sin(clock * 9)) * 0.8, 0)
		end
	else
		local beat = if isReady or joyful then 9 else 3
		local hop = if joyful then 2.4 elseif isReady then 1.2 else 0
		feet = Vector3.new(home.x, Layout.GROUND_Y + PEDESTAL + math.abs(math.sin(clock * beat)) * hop, home.z)
		squash = 0.035 * math.sin(clock * beat * 2)
		-- Il hoche la tête en rythme : sûr de lui, même sans jambes
		lean = math.sin(clock * beat) * (if hop > 0 then 0.12 else 0.045)
		ground += PEDESTAL
	end
	if morph < 1 then
		squash += 0.55 * math.sin(math.clamp(morph, 0, 1) * math.pi)
	end
	local tall, wide = HEIGHT * (1 - squash), WIDTH * (1 + squash * 0.7)
	part.Size = Vector3.new(wide, tall, 0.05)
	-- Penché autour de ses pieds ; un tour complet se fait autour de son ventre
	local pivot = if math.abs(lean) > 1.4 then tall * 0.45 else 0
	part.CFrame = CFrame.new(feet + Vector3.new(0, pivot, 0))
		* facing
		* CFrame.Angles(0, 0, -lean)
		* CFrame.new(0, tall / 2 - pivot, 0)
	shadow.CFrame = CFrame.new(feet.X, ground, feet.Z) * ModelKit.UPRIGHT

	stepBubble(quest, count, isReady, if from then (from - feet).Magnitude else math.huge)
end

return SketView
