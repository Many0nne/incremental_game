-- Point d'entrée client : branche les événements du serveur sur l'affichage et envoie les coups de pinceau.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Grid = require(Shared:WaitForChild("Grid"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Objective = require(Shared:WaitForChild("Objective"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))

local Audio = require(script:WaitForChild("Audio"))
local BubbleView = require(script:WaitForChild("BubbleView"))
local Effects = require(script:WaitForChild("Effects"))
local FieldView = require(script:WaitForChild("FieldView"))
local GearView = require(script:WaitForChild("GearView"))
local Hud = require(script:WaitForChild("Hud"))
local PaintInput = require(script:WaitForChild("PaintInput"))
local ShopView = require(script:WaitForChild("ShopView"))
local Trail = require(script:WaitForChild("Trail"))
local TroopView = require(script:WaitForChild("TroopView"))

local player = Players.LocalPlayer
local WHITE = Color3.new(1, 1, 1)
local VAT_TOP = Vector3.new(Layout.VAT.x, 8.2, Layout.VAT.z)

-- Ce que le joueur a déjà fait, pour ne lui montrer que la consigne suivante
local progress = { strokes = 0, pops = 0, doubles = 0, bubblesTaken = 0, hasBought = false }
local nextStroke, nextPourDrop, combo, comboAt = 0, 0, 0, 0

-- Cette méthode permet de montrer une fleur qui éclate : gouttes vers les bocaux, nombre, et fête dorée si elle paie double.
local function onPop(event)
	local at = FieldView.position(event.cell)
	local color = FieldView.color(event.cell)
	progress.pops += 1
	GearView.tint(player, color)
	Hud.tint(color)
	if event.full then
		Hud.shakeFull()
		Effects.label(at, "FULL!", Color3.fromRGB(255, 120, 90))
		return
	end
	-- Les fleurs enchaînées montent la gamme
	combo = if os.clock() - comboAt < 0.7 then math.min(combo + 1, 14) else 0
	comboAt = os.clock()
	for _ = 1, if event.double then 5 else 2 do
		Effects.drop(at + Vector3.new(0, 1, 0), function()
			return GearView.potTop(player)
		end, if event.double then ModelKit.GOLD else color, 0.5 + math.random() * 0.2, 3 + math.random() * 3, 0.55)
	end
	if event.double then
		progress.doubles += 1
		Audio.play("double", 1 + combo * 0.04)
		Effects.burst(at, { ModelKit.GOLD, color, WHITE }, 7, 3.4)
		Effects.label(at, `x2  +{event.ink}`, ModelKit.GOLD, true)
	else
		Audio.play("pop", 1 + combo * 0.04)
		Effects.label(at, `+{event.ink}`, WHITE)
	end
end

-- Cette méthode permet de montrer le pouvoir d'une bulle lorsqu'elle est attrapée.
local function onBubbleGone(event)
	local kind, at = BubbleView.remove(event.id)
	if not (event.taken and kind and at) then
		return
	end
	progress.bubblesTaken += 1
	local style = BubbleView.STYLES[kind]
	if kind == "splash" then
		Audio.play("splash")
		Effects.ring(at, style.color, Balance.bubble.splashRadius)
		Effects.burst(at, ModelKit.PAINTS, 26, Balance.bubble.splashRadius)
		Effects.label(at, "SPLASH!", style.color, true)
	else
		Audio.play("cheer")
		Effects.burst(at, { ModelKit.GOLD, ModelKit.PAINTS[1], ModelKit.PAINTS[2], WHITE }, 22, 7)
		Effects.label(at, "HOORAY!", style.color, true)
		TroopView.cheer(player.UserId, nil, 1.3)
	end
end

-- Cette méthode permet de fêter un achat, ou d'expliquer un refus, lorsque le serveur a répondu.
local function onBuy(event)
	local at = ShopView.position(event.kind)
	if event.ok then
		progress.hasBought = true
		Audio.play("buy")
		Effects.burst(at, { ModelKit.GOLD, ModelKit.PAINTS[1], ModelKit.PAINTS[2], WHITE }, 30, 8)
		Effects.label(at + Vector3.new(0, 3, 0), "NEW!", ModelKit.GOLD, true)
		TroopView.cheer(player.UserId, nil, 1.8)
	else
		Audio.play("deny")
		Effects.label(at + Vector3.new(0, 3, 0), "Not enough coins", Color3.fromRGB(255, 120, 90))
	end
end

local HANDLERS = {
	pop = onPop,
	scribble = TroopView.onEvent,
	bubble = function(event)
		BubbleView.add(event)
		Audio.play("bubble")
	end,
	bubbleGone = onBubbleGone,
	buy = onBuy,
	poured = function()
		Audio.play("buy", 1.2)
		Effects.burst(VAT_TOP, { ModelKit.GOLD, WHITE }, 18, 7)
		TroopView.cheer(player.UserId, nil, 1)
	end,
}

-- Cette méthode permet de donner un coup de pinceau lorsque le bouton est actif et que la cadence le permet.
local function paint(root: BasePart)
	if not PaintInput.active or os.clock() < nextStroke then
		return
	end
	nextStroke = os.clock() + Balance.stroke.interval
	GearView.swing(player)
	local position, look = root.Position, root.CFrame.LookVector
	if Grid.contains(Balance.field, position.X, position.Z, 5) then
		progress.strokes += 1
		Remotes.Stroke:FireServer(position.X, position.Z, look.X, look.Z)
		Audio.play("stroke", 0.95 + math.random() * 0.15)
	end
end

-- Cette méthode permet de faire couler l'encre des bocaux vers la cuve lorsque le joueur verse.
local function pourDrops(root: BasePart)
	if os.clock() < nextPourDrop then
		return
	end
	nextPourDrop = os.clock() + 0.06
	Effects.drop(GearView.potTop(player), function()
		return VAT_TOP
	end, ModelKit.PAINTS[math.random(1, 3)], 0.5, 5, 0.8)
	Effects.drop(VAT_TOP, function()
		return root.Position
	end, ModelKit.GOLD, 0.55, 4, 0.55)
	Audio.play("coin", 0.9 + math.random() * 0.3)
end

-- Cette méthode permet de résumer l'état du joueur lorsque la consigne et l'interface se rafraîchissent.
local function describe(root: BasePart?)
	local x, z = 0, 0
	if root then
		x, z = root.Position.X, root.Position.Z
	end
	local kind, item = Upgrades.cheapest(function(name)
		return player:GetAttribute(Upgrades.FIELDS[name]) or 1
	end)
	return {
		ink = player:GetAttribute("Ink") or 0,
		capacity = player:GetAttribute("Capacity") or 1,
		coins = player:GetAttribute("Coins") or 0,
		nextKind = kind,
		nextName = item and item.name,
		nextPrice = item and item.price,
		hasBought = progress.hasBought,
		inWorkshop = Layout.inside(Layout.WORKSHOP, x, z),
		inPour = Layout.inside(Layout.POUR, x, z),
		pops = progress.pops,
		doubles = progress.doubles,
		bubbles = BubbleView.count,
		bubblesTaken = progress.bubblesTaken,
	}
end

-- Cette méthode permet de cadrer le champ de haut lorsque le personnage apparaît : on voit son chemin, les fleurs
-- fraîches et la troupe. Le joueur garde ensuite la main sur la caméra.
local function frameCamera(character: Model)
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	player.CameraMinZoomDistance = 23
	task.wait(0.3)
	local camera = workspace.CurrentCamera
	local look = root.CFrame.LookVector
	camera.CFrame = CFrame.lookAt(camera.CFrame.Position, camera.CFrame.Position + Vector3.new(look.X, -0.68, look.Z))
	task.wait(0.3)
	player.CameraMinZoomDistance = 8
end

-- Direction (z) vers laquelle la caméra se tourne, tant que le joueur n'a pas bougé
local cameraTurn: number? = nil
local hasTurned = false

-- Cette méthode permet de tourner doucement la caméra vers le nord (-1) ou l'atelier (1) lorsque le joueur est immobile :
-- sans cela, rentrer à reculons laisse la cuve entre lui et la caméra. Elle s'interrompt quand il bouge : tourner
-- pendant qu'il marche inverserait ses commandes.
local function turnCamera(dt: number, moving: boolean)
	if not cameraTurn or moving then
		return
	end
	local camera = workspace.CurrentCamera
	local look = camera.CFrame.LookVector
	local heading, goal = math.atan2(look.X, look.Z), if cameraTurn > 0 then 0 else math.pi
	local gap = (goal - heading + math.pi) % (math.pi * 2) - math.pi
	if math.abs(gap) < 0.05 then
		cameraTurn = nil
		return
	end
	camera.CFrame = CFrame.Angles(0, gap * math.min(dt * 5, 1), 0) * camera.CFrame.Rotation + camera.CFrame.Position
end

player.CharacterAdded:Connect(frameCamera)
if player.Character then
	task.spawn(frameCamera, player.Character)
end

Audio.start()
PaintInput.start(Hud.start(function()
	Remotes.Bookmark:FireServer()
end))
ShopView.start()

Remotes.Cells.OnClientEvent:Connect(FieldView.apply)
Remotes.Events.OnClientEvent:Connect(function(events)
	for _, event in events do
		local handler = HANDLERS[event.type]
		if handler then
			handler(event)
		end
	end
end)
Players.PlayerRemoving:Connect(function(leaving)
	TroopView.remove(leaving)
	GearView.remove(leaving)
end)
FieldView.prepare()
Remotes.Ready:FireServer()

local onBookmark = false
RunService.RenderStepped:Connect(function(dt)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local state = describe(root)
	local objective, goal = Objective.pick(state)
	if root then
		paint(root)
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local moving = humanoid ~= nil and humanoid.MoveDirection.Magnitude > 0.05
		if state.inPour and state.ink > 0 then
			pourDrops(root)
			if not moving and not hasTurned then
				cameraTurn, hasTurned = 1, true
			end
		end
		if not state.inWorkshop then
			hasTurned, cameraTurn = false, nil
		end
		turnCamera(dt, moving)
		-- Marcher sur le marque-page suffit ; un seul envoi par passage
		local standing = Layout.inside(Layout.BOOKMARK, root.Position.X, root.Position.Z)
		if standing and not onBookmark then
			Remotes.Bookmark:FireServer()
		end
		onBookmark = standing
	end
	FieldView.step(dt)
	TroopView.step(dt)
	GearView.step(dt)
	BubbleView.step(dt)
	ShopView.step(dt)
	Effects.step(dt)
	Trail.step(dt, root and root.Position, goal)
	Hud.step(dt, {
		objective = objective,
		inWorkshop = state.inWorkshop,
		showHint = progress.strokes < 4,
		painting = PaintInput.active,
	})
end)
