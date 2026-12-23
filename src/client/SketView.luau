-- Sket, le squelette skateur, tel que son joueur l'a complété : assis sans jambes, debout, puis sur sa rampe pour toujours.
-- Sa bulle montre ce qu'il veut. Un autocollant toujours face à la caméra, comme les gribouillis.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Framing = require(Shared:WaitForChild("Framing"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Story = require(Shared:WaitForChild("Story"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local QuestCard = require(script.Parent:WaitForChild("QuestCard"))
local SceneryView = require(script.Parent:WaitForChild("SceneryView"))
local WallView = require(script.Parent:WaitForChild("WallView"))

-- Moitié plus grand que la taille conseillée : il doit se voir depuis la page
local WIDTH, HEIGHT = 8.8, 11
-- Hauteur de la palette de bois où il attend (SketCorner)
local PEDESTAL = 1.5
local IMAGES =
	{ sitting = "personnages/sket_assis", legs = "personnages/sket_debout", skating = "personnages/sket_skate" }
-- Haut de la tête dans l'image, en part de sa hauteur : la bulle s'y pose
local HEADS = { sitting = 0.7, legs = 0.88, skating = 0.94 }
-- Sur sa rampe, la bulle se place autour de toute la rampe au lieu de rouler avec lui
local RAMP_SIZE = Vector3.new(25, 13.5, 6)
-- Place que prend le joueur, son pinceau et ses bocaux, que la bulle ne couvre pas
local PLAYER_SIZE = Vector3.new(5, 7, 3)
-- La façade de la rampe est à tant de studs devant lui
local FRONT = 5
-- Aller et retour dans la cuvette, et tous les combien il s'envole du bord en vrille
local RIDE_SECONDS, TRICK_EVERY = 3.4, 3
-- La réplique se lit de près, quelques secondes ; on n'est plus devant lui qu'un peu plus loin, pour ne pas hésiter à la limite
local TALK_NEAR, TALK_FAR, TALK_SECONDS = 24, 29, 6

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
local anchor: BasePart
local gui, fill, card, words, tail
local talkUntil, isNear, talked = 0, false, nil
local bubblePlace: number? = nil

-- Cette méthode permet de fabriquer la bulle : un fond étirable, sa pointe, la demande et la réplique.
local function buildBubble()
	gui = Instance.new("BillboardGui")
	gui.Name = "SketBubble"
	anchor = Paper.part("SketBubbleAnchor", Vector3.new(0.2, 0.2, 0.2))
	anchor.Parent = workspace
	gui.Adornee = anchor
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Enabled = false
	fill = Paper.image(gui, "interface/bulle_fond", 1)
	fill.ScaleType = Enum.ScaleType.Slice
	fill.SliceCenter = Rect.new(64, 64, 192, 192)
	tail = Paper.image(gui, "interface/bulle_queue", 2)
	tail.AnchorPoint = Vector2.new(0.5, 0.5)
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

-- Cette méthode permet de savoir si le joueur est devant Sket : il voit sa bulle, le reste de l'interface n'a pas à la répéter.
function SketView.isNear(): boolean
	return isNear
end

-- Cette méthode permet de connaître le rectangle qu'un volume occupe à l'écran, en pixels ; nil derrière la caméra.
local function rectOf(at: CFrame, size: Vector3)
	local camera = workspace.CurrentCamera
	local rect = nil
	for _, x in { -0.5, 0.5 } do
		for _, y in { -0.5, 0.5 } do
			for _, z in { -0.5, 0.5 } do
				local seen = camera:WorldToViewportPoint(at * (size * Vector3.new(x, y, z)))
				if seen.Z <= 0 then
					return nil
				end
				rect = rect or { left = seen.X, right = seen.X, top = seen.Y, bottom = seen.Y }
				rect.left, rect.right = math.min(rect.left, seen.X), math.max(rect.right, seen.X)
				rect.top, rect.bottom = math.min(rect.top, seen.Y), math.max(rect.bottom, seen.Y)
			end
		end
	end
	return rect
end

-- Cette méthode permet de lister ce que la bulle ne doit pas couvrir : ce que Sket demande, le joueur, puis les boutons.
local function kept(quest, from: Vector3?, boxes)
	local list = table.clone(boxes)
	local wanted = nil
	if quest.goal.scenery then
		wanted = rectOf(SceneryView.box(quest.goal.scenery))
	elseif quest.posters then
		wanted = rectOf(WallView.box())
	end
	if wanted then
		wanted.weight = 3
		table.insert(list, wanted)
	end
	local player = from and rectOf(CFrame.new(from), PLAYER_SIZE)
	if player then
		player.weight = 3
		table.insert(list, player)
	end
	return list
end

-- Cette méthode permet de placer la bulle, de `wide` sur `tall` pixels, autour de Sket, sous l'interface du haut (`view.roof`) et là
-- où elle ne couvre rien d'utile. Renvoie son côté ("above", "left" ou "right") et où est Sket, en pixels depuis son bord gauche.
local function placeBubble(quest, wide: number, tall: number, hop: number, from: Vector3?, view): (string, number)
	local camera = workspace.CurrentCamera
	local isRiding = shownPose == "skating"
	local x, z = if isRiding then ramp.x else home.x, if isRiding then ramp.z else home.z
	local high = if isRiding then RAMP_SIZE.Y else PEDESTAL + HEIGHT * HEADS[pose]
	local size = if isRiding then RAMP_SIZE else Vector3.new(WIDTH * 0.65, high, 0.1)
	local body = rectOf(CFrame.new(x, high / 2, z), size)
	if not body then
		-- Derrière la caméra : rien à montrer
		anchor.CFrame = CFrame.new(x, -50, z)
		return "above", wide / 2
	end
	local screen = camera.ViewportSize
	local area = { left = 8, top = view.roof + 6, right = screen.X - 8, bottom = screen.Y - 8 }
	local avoid = kept(quest, from, view.boxes)
	local centerX, centerY, side, place = Framing.bubble(body, wide, tall, area, avoid, bubblePlace)
	bubblePlace = place
	-- Le saut vient après le choix : il ne fait pas changer de côté
	centerY -= hop * tall * 0.12
	-- Accrochée assez près de la caméra pour que ni le sol, ni la rampe ne la coupent, comme les étiquettes du décor
	local through = camera:ViewportPointToRay(centerX, centerY).Direction
	local low = camera:ViewportPointToRay(centerX, centerY + tall / 2).Direction
	local foot = Vector3.new(x, Layout.GROUND_Y, z + FRONT)
	local reach = Framing.reach(camera.CFrame, through, low, foot, foot, Layout.PAGE_Y + 0.2)
	anchor.CFrame = CFrame.new(camera.CFrame.Position + through * reach)
	return side, (body.left + body.right) / 2 - centerX + wide / 2
end

-- Cette méthode permet d'afficher la bulle à une taille lisible à l'écran, de près comme depuis la page : sa réplique quelques
-- secondes, sinon sa demande en images, toujours petite. Prête à rendre, elle saute sur place. `view` : voir SketView.step.
local function stepBubble(quest, count: number, isReady: boolean, from: Vector3?, view)
	gui.Enabled = quest ~= nil and quest.npc == "sket" and clock > joyUntil - 1
	if not gui.Enabled then
		return
	end
	local screen = workspace.CurrentCamera.ViewportSize.Y
	local height = math.clamp(math.round(screen * 0.085), 40, 84)
	-- Dès qu'il peint ce qu'on lui demande, il a compris : la place est au décor qui se remplit
	local hasBegun = isReady or (quest.goal.scenery ~= nil and SceneryView.level(quest.goal.scenery) > 0)
	local isTalking = clock < talkUntil and quest.line ~= nil and not hasBegun
	local inner, inside
	if isTalking then
		inner, inside = height * 3.6, height * 1.1
	else
		height *= 0.85
		inside = height
	end
	local pad = height * 0.36
	words.Visible = isTalking
	if isTalking then
		QuestCard.hide(card)
		words.Text = quest.line
		words.TextSize = math.round(height * 0.36)
		words.Position = UDim2.fromOffset(pad, pad)
		words.Size = UDim2.fromOffset(inner, inside)
	else
		inner = QuestCard.show(card, quest, count, isReady, pad, pad, height)
	end
	local width, tall = inner + pad * 2, inside + pad * 2
	-- L'épaisseur du trait suit la taille de la bulle
	local scale = height / 150
	fill.SliceScale = scale
	fill.Size = UDim2.fromOffset(width, tall)
	-- Place pour la pointe, en bas ou sur un côté
	local spike = 46 * scale
	gui.Size = UDim2.fromOffset(width + spike * 2, tall + spike)
	local hop = if isReady then math.abs(math.sin(clock * 5)) else 0
	local side, sketAt = placeBubble(quest, width + spike * 2, tall + spike, hop, from, view)
	fill.Position = UDim2.fromOffset(spike, 0)
	tail.Size = UDim2.fromOffset(112 * scale * 1.3, 80 * scale * 1.3)
	-- Elle montre Sket : vers le bas, ou vers lui quand la bulle est à côté
	tail.Rotation = if side == "above" then 0 elseif side == "right" then 90 else -90
	tail.Position = if side == "above"
		then UDim2.fromOffset(math.clamp(sketAt, spike + 90 * scale, spike + width - 90 * scale), tall + 14 * scale)
		elseif side == "right" then UDim2.fromOffset(spike * 0.62, tall * 0.55)
		else UDim2.fromOffset(width + spike * 1.38, tall * 0.55)
	fill.ImageColor3 = if isReady
		then Color3.new(1, 1, 1):Lerp(ModelKit.GOLD, 0.45 + 0.25 * math.sin(clock * 8))
		else Color3.new(1, 1, 1)
	tail.ImageColor3 = fill.ImageColor3
end

-- Cette méthode permet de savoir si le joueur arrive devant Sket ou le quitte ; il dit sa réplique une fois par quête.
local function stepNear(quest, from: Vector3?)
	local spot = if shownPose == "skating" then ramp else home
	local gap = if from then math.sqrt((from.X - spot.x) ^ 2 + (from.Z - spot.z) ^ 2) else math.huge
	local wasNear = isNear
	isNear = gap < (if isNear then TALK_FAR else TALK_NEAR)
	if quest and isNear and not wasNear and talked ~= quest then
		talked, talkUntil = quest, clock + TALK_SECONDS
	end
end

-- Cette méthode permet d'animer Sket et sa bulle à chaque image. `quest` : la quête en cours (nil : plus aucune), `count`
-- ses cases cochées, `isReady` : à rendre ; `from` : position du joueur ; `view` : roof (bas de l'interface du haut, en pixels) et boxes
-- (rectangles de ses boutons à l'écran).
function SketView.step(dt: number, quest, count: number, isReady: boolean, from: Vector3?, view)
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

	stepNear(quest, from)
	stepBubble(quest, count, isReady, from, view)
end

return SketView
