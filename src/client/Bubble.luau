-- La bulle de celui qui demande quelque chose : sa réplique quelques secondes, puis sa demande en images. Une seule pour tous les
-- personnages, puisqu'un seul demande à la fois.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Framing = require(Shared:WaitForChild("Framing"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))

local QuestCard = require(script.Parent:WaitForChild("QuestCard"))
local SceneryView = require(script.Parent:WaitForChild("SceneryView"))
local SiloView = require(script.Parent:WaitForChild("SiloView"))
local WallView = require(script.Parent:WaitForChild("WallView"))

-- Place que prend le joueur, son pinceau et ses bocaux, que la bulle ne couvre pas
local PLAYER_SIZE = Vector3.new(5, 7, 3)

local Bubble = {}
local anchor: BasePart
local gui, fill, card, words, tail
local bubblePlace: number? = nil
-- Vrai quand la bulle se lit à l'écran : la carte de quête, qui dit la même chose, s'efface
local isSeen = false
-- Part de la bulle dans l'écran pour qu'elle se lise, et celle sous laquelle elle ne se lit plus : la carte ne clignote pas entre les deux
local READ, LOST = 0.95, 0.7

-- Cette méthode permet de fabriquer la bulle : un fond étirable, sa pointe, la demande et la réplique.
function Bubble.start()
	gui = Instance.new("BillboardGui")
	gui.Name = "QuestBubble"
	anchor = Paper.part("QuestBubbleAnchor", Vector3.new(0.2, 0.2, 0.2))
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

-- Cette méthode permet de cacher la bulle lorsque personne ne demande rien.
function Bubble.hide()
	gui.Enabled = false
	isSeen = false
end

-- Cette méthode permet de savoir si la bulle se lit à l'écran.
function Bubble.isSeen(): boolean
	return isSeen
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

-- Cette méthode permet de connaître la place d'un personnage à l'écran (`body` : x, z, size).
local function rectOfBody(body)
	return rectOf(CFrame.new(body.x, body.size.Y / 2, body.z), body.size)
end

-- Cette méthode permet de lister ce que la bulle ne doit pas couvrir : ce qui est demandé, la fresque du silo, le bus-cuve, les autres personnages (`others`), le
-- joueur, puis les boutons.
local function kept(quest, from: Vector3?, boxes, others)
	local list = table.clone(boxes)
	for _, body in others do
		local rect = rectOfBody(body)
		if rect then
			rect.isWhole = true
			table.insert(list, rect)
		end
	end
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
	-- Ce que cette quête fera gagner : la méga rampe de Sket
	for id, cost in Balance.scenery do
		local prize = cost.quest and cost.quest == quest.id and rectOf(SceneryView.box(id))
		if prize then
			prize.weight = 2
			table.insert(list, prize)
		end
	end
	-- La fresque de Mamie, qui se regarde de la page
	local mural = rectOf(SiloView.box())
	if mural then
		mural.weight = 3
		table.insert(list, mural)
	end
	-- Les vitres du bus, où l'on voit monter l'encre qu'on verse
	local bus = SceneryView.level("bus") >= 1 and rectOf(SceneryView.box("bus"))
	if bus then
		bus.weight = 2
		table.insert(list, bus)
	end
	local player = from and rectOf(CFrame.new(from), PLAYER_SIZE)
	if player then
		player.weight = 3
		table.insert(list, player)
	end
	return list
end

-- Cette méthode permet de placer la bulle, de `wide` sur `tall` pixels, autour de celui qui parle (`body` : x, z, size, front), sous
-- l'interface du haut (`view.roof`) et là où elle ne couvre rien d'utile. Renvoie son côté (Framing.bubble) et où il est, en pixels
-- depuis son bord gauche.
local function place(
	quest,
	body,
	others,
	wide: number,
	tall: number,
	hop: number,
	from: Vector3?,
	view
): (string, number)
	local camera = workspace.CurrentCamera
	local x, z = body.x, body.z
	local rect = rectOfBody(body)
	if not rect then
		-- Derrière la caméra : rien à montrer
		anchor.CFrame = CFrame.new(x, -50, z)
		isSeen = false
		return "above", wide / 2
	end
	local screen = camera.ViewportSize
	local area = { left = 8, top = view.roof + 6, right = screen.X - 8, bottom = screen.Y - 8 }
	local avoid = kept(quest, from, view.boxes, others)
	local centerX, centerY, side, index = Framing.bubble(rect, wide, tall, area, avoid, bubblePlace)
	bubblePlace = index
	local shownX = math.min(centerX + wide / 2, screen.X) - math.max(centerX - wide / 2, 0)
	local shownY = math.min(centerY + tall / 2, screen.Y) - math.max(centerY - tall / 2, 0)
	local share = math.max(shownX, 0) * math.max(shownY, 0) / (wide * tall)
	isSeen = share > (if isSeen then LOST else READ)
	-- Le saut vient après le choix : il ne fait pas changer de côté
	centerY -= hop * tall * 0.12
	-- Accrochée assez près de la caméra pour que ni le sol, ni la rampe ne la coupent, comme les étiquettes du décor
	local through = camera:ViewportPointToRay(centerX, centerY).Direction
	local low = camera:ViewportPointToRay(centerX, centerY + tall / 2).Direction
	local foot = Vector3.new(x, Layout.GROUND_Y, z + body.front)
	local reach = Framing.reach(camera.CFrame, through, low, foot, foot, Layout.PAGE_Y + 0.2)
	anchor.CFrame = CFrame.new(camera.CFrame.Position + through * reach)
	return side, (rect.left + rect.right) / 2 - centerX + wide / 2
end

-- Cette méthode permet d'afficher la bulle à une taille lisible à l'écran, de près comme depuis la page : la réplique (`wantsTalk`),
-- sinon la demande en images, toujours petite. Prête à rendre, elle saute sur place. `body` : celui qui parle, `others` : les autres
-- (CharacterView.body) ; `view` : voir Cast.step.
function Bubble.step(
	clock: number,
	quest,
	count: number,
	isReady: boolean,
	wantsTalk: boolean,
	body,
	others,
	from,
	view
)
	gui.Enabled = true
	local screen = workspace.CurrentCamera.ViewportSize.Y
	local height = math.clamp(math.round(screen * 0.085), 40, 84)
	-- Dès qu'il peint ce qu'on lui demande, il a compris : la place est au décor qui se remplit
	local hasBegun = isReady or (quest.goal.scenery ~= nil and SceneryView.level(quest.goal.scenery) > 0)
	local isTalking = wantsTalk and quest.line ~= nil and not hasBegun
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
	local side, ownerAt = place(quest, body, others, width + spike * 2, tall + spike, hop, from, view)
	fill.Position = UDim2.fromOffset(spike, if side == "below" then spike else 0)
	tail.Size = UDim2.fromOffset(112 * scale * 1.3, 80 * scale * 1.3)
	-- Elle montre celui qui parle : vers le bas, vers le haut, ou vers lui quand la bulle est à côté
	tail.Rotation = if side == "above" then 0 elseif side == "below" then 180 elseif side == "right" then 90 else -90
	local along = math.clamp(ownerAt, spike + 90 * scale, spike + width - 90 * scale)
	tail.Position = if side == "above"
		then UDim2.fromOffset(along, tall + 14 * scale)
		elseif side == "below" then UDim2.fromOffset(along, spike - 14 * scale)
		elseif side == "right" then UDim2.fromOffset(spike * 0.62, tall * 0.55)
		else UDim2.fromOffset(width + spike * 1.38, tall * 0.55)
	fill.ImageColor3 = if isReady
		then Color3.new(1, 1, 1):Lerp(ModelKit.GOLD, 0.45 + 0.25 * math.sin(clock * 8))
		else Color3.new(1, 1, 1)
	tail.ImageColor3 = fill.ImageColor3
end

return Bubble
