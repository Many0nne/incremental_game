-- Interface : jauge d'encre et pièces en haut, consigne en bas (l'horizon reste libre : Sket et le mur y sont), page en cours à gauche, prochain achat à droite, bouton de
-- peinture au pouce.
-- Dessinée en 720 px de haut puis mise à l'échelle, pour rester lisible sur un téléphone.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Drawings = require(Shared:WaitForChild("Drawings"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Format = require(script.Parent:WaitForChild("Format"))
local Paper = require(Shared:WaitForChild("Paper"))
local QuestCard = require(script.Parent:WaitForChild("QuestCard"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local new, felt, text = Ui.new, Ui.felt, Ui.text

local PAPER, GOLD = ModelKit.PAPER, ModelKit.GOLD
local FULL = Color3.fromRGB(255, 84, 60)

local player = Players.LocalPlayer
local tierOf = Upgrades.reader(player)
-- Pièces que donne une unité d'encre une fois versée
local INK_VALUE = Balance.workshop.coinsPerInk * Balance.testCoinMultiplier
local Hud = {}
local ui = {}
local shown = { ink = 0, coins = 0, bump = 0, zones = -1, pageBump = 0, color = ModelKit.PAINTS[1], fullShake = 0 }

-- Cette méthode permet de construire la jauge d'encre et le compteur de pièces.
local function buildTop(root: Instance)
	local top = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(590, 56),
		BackgroundTransparency = 1,
	}, root)
	local bar = new("Frame", { Size = UDim2.fromOffset(370, 54), BackgroundColor3 = PAPER }, top)
	felt(bar, 18, 4)
	local clip = new(
		"CanvasGroup",
		{ Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundTransparency = 1 },
		bar
	)
	new("UICorner", { CornerRadius = UDim.new(0, 14) }, clip)
	ui.fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = shown.color, BorderSizePixel = 0 }, clip)
	new("Frame", {
		Position = UDim2.fromScale(0, 0.12),
		Size = UDim2.fromScale(1, 0.18),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.65,
		BorderSizePixel = 0,
	}, ui.fill)
	ui.ink = text({ Size = UDim2.fromScale(1, 1), TextSize = 30, ZIndex = 3 }, bar)
	ui.bar = bar

	local coins = new(
		"Frame",
		{ Position = UDim2.fromOffset(388, 0), Size = UDim2.fromOffset(200, 54), BackgroundColor3 = PAPER },
		top
	)
	felt(coins, 27, 4)
	local coin = new(
		"Frame",
		{ Position = UDim2.fromOffset(9, 9), Size = UDim2.fromOffset(36, 36), BackgroundColor3 = GOLD },
		coins
	)
	felt(coin, 18, 3)
	text({ Size = UDim2.fromScale(1, 1), Text = "C", TextSize = 22, TextColor3 = Color3.fromRGB(190, 120, 0) }, coin)
	ui.coins = text({
		Position = UDim2.fromOffset(52, 0),
		Size = UDim2.new(1, -62, 1, 0),
		TextSize = 30,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, coins)
	ui.coinsFrame = coins
	ui.coinsScale = new("UIScale", {}, coins)

	ui.objective = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -94),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 42),
		BackgroundColor3 = GOLD,
		Rotation = -1,
	}, root)
	felt(ui.objective, 12, 4)
	new("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, ui.objective)
	ui.objectiveText =
		text({ AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), TextSize = 25 }, ui.objective)

	ui.cheer = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 72),
		Size = UDim2.fromOffset(290, 36),
		BackgroundColor3 = Color3.fromRGB(255, 176, 32),
		Visible = false,
	}, root)
	felt(ui.cheer, 18, 3)
	ui.cheerText = text({ Size = UDim2.fromScale(1, 1), TextSize = 22 }, ui.cheer)
end

-- Cette méthode permet de construire l'encart de la page : son numéro, et une case par zone du grand dessin.
local function buildPage(root: Instance)
	local card = new("Frame", {
		Position = UDim2.fromOffset(12, 62),
		Size = UDim2.fromOffset(222, 66),
		BackgroundColor3 = ModelKit.PAGE,
	}, root)
	felt(card, 16, 4)
	ui.pageText = text({
		Position = UDim2.fromOffset(14, 5),
		Size = UDim2.new(1, -28, 0, 28),
		TextSize = 24,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, card)
	ui.zones = {}
	for zone = 1, Drawings.BIG_ZONES do
		local box = new("Frame", {
			Position = UDim2.fromOffset(14 + (zone - 1) * 19.6, 38),
			Size = UDim2.fromOffset(16, 16),
			BackgroundColor3 = PAPER,
		}, card)
		felt(box, 5, 2)
		ui.zones[zone] = box
	end
	ui.pageScale = new("UIScale", {}, card)
	ui.pageCard = card
end

-- Cette méthode permet de construire le rappel de la quête, sous l'encart de la page : le dessin voulu et ses cases.
local function buildQuest(root: Instance)
	local frame = new("Frame", {
		Position = UDim2.fromOffset(12, 138),
		Size = UDim2.fromOffset(100, 62),
		BackgroundColor3 = PAPER,
		Visible = false,
	}, root)
	felt(frame, 16, 4)
	ui.quest = frame
	ui.questCard = QuestCard.new(frame)
	ui.questScale = new("UIScale", {}, frame)
end

-- Cette méthode permet de construire un gros bouton carré de la collection : une image, et la touche qui fait pareil.
local function bigButton(root: Instance, name: string, x: number, image: string, onPress: () -> ())
	local button = new("TextButton", {
		Name = name,
		-- Sous la quête, avec la place de la tête qui dépasse du carnet
		Position = UDim2.fromOffset(x, 240),
		Size = UDim2.fromOffset(88, 88),
		BackgroundColor3 = PAPER,
		AutoButtonColor = false,
		Text = "",
		Selectable = false,
	}, root)
	felt(button, 20, 4)
	local picture = Paper.image(button, image, 2)
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.Position = UDim2.fromScale(0.5, 0.5)
	picture.Size = UDim2.fromScale(0.84, 0.84)
	local key = text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, 2),
		Size = UDim2.fromOffset(34, 26),
		BackgroundTransparency = 0,
		BackgroundColor3 = PAPER,
		TextSize = 20,
		ZIndex = 5,
	}, button)
	felt(key, 8, 2)
	button.Activated:Connect(onPress)
	return { button = button, picture = picture, key = key, scale = new("UIScale", {}, button) }
end

-- Cette méthode permet de construire le bouton du carnet, avec la tête de qui attend une case, et celui des boulettes offertes.
local function buildCollection(root: Instance, onNotebook: () -> (), onGift: () -> ())
	ui.notebook = bigButton(root, "NotebookButton", 12, "interface/carnet", onNotebook)
	ui.waiting = Ui.sticker(ui.notebook.button, true, 4)
	ui.waiting.frame.Size = UDim2.fromOffset(56, 56)
	ui.alert = text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -2, 0, 4),
		Size = UDim2.fromOffset(36, 36),
		BackgroundTransparency = 0,
		BackgroundColor3 = ModelKit.PAINTS[1],
		TextSize = 28,
		ZIndex = 6,
	}, ui.notebook.button, true)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ui.alert)
	ui.gift = bigButton(root, "GiftButton", 120, "boulettes/boulette_scotchee", onGift)
	-- La boulette n'occupe que le bas de son image
	ui.gift.picture.Size, ui.gift.picture.Position = UDim2.fromScale(1.6, 1.6), UDim2.fromScale(0.5, 0.14)
	ui.gift.button.BackgroundColor3 = GOLD
	ui.giftCount = text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -2, 0, 4),
		Size = UDim2.fromOffset(36, 36),
		BackgroundTransparency = 0,
		BackgroundColor3 = ModelKit.PAINTS[1],
		TextSize = 24,
		ZIndex = 6,
	}, ui.gift.button, true)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ui.giftCount)
end

-- Cette méthode permet de construire le message d'attente de la sauvegarde.
local function buildLoading(root: Instance)
	ui.loading = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(380, 72),
		BackgroundColor3 = PAPER,
		Rotation = -1,
		Visible = false,
	}, root)
	felt(ui.loading, 18, 4)
	ui.loadingText = text({ Size = UDim2.fromScale(1, 1), TextSize = 30 }, ui.loading)
end

-- Cette méthode permet de construire l'encart du prochain achat.
local function buildNext(root: Instance)
	local card = new("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 8),
		Size = UDim2.fromOffset(236, 84),
		BackgroundColor3 = PAPER,
	}, root)
	felt(card, 16, 4)
	ui.nextTitle = text({
		Position = UDim2.fromOffset(14, 6),
		Size = UDim2.new(1, -28, 0, 20),
		TextSize = 17,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(120, 112, 150),
	}, card)
	ui.nextName = text({
		Position = UDim2.fromOffset(14, 24),
		Size = UDim2.new(1, -28, 0, 26),
		TextSize = 25,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, card)
	local track = new("Frame", {
		Position = UDim2.fromOffset(12, 54),
		Size = UDim2.new(1, -24, 0, 20),
		BackgroundColor3 = Color3.fromRGB(226, 224, 236),
	}, card)
	new("UICorner", { CornerRadius = UDim.new(0, 10) }, track)
	ui.nextFill = new(
		"Frame",
		{ Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(86, 214, 110), BorderSizePixel = 0 },
		track
	)
	new("UICorner", { CornerRadius = UDim.new(0, 10) }, ui.nextFill)
	ui.nextText = text({ Size = UDim2.fromScale(1, 1), TextSize = 17, ZIndex = 2 }, track)
	ui.nextCard = card
end

-- Cette méthode permet de construire les boutons du bas : peinture (tactile), retour au champ, et l'aide clavier.
local function buildBottom(root: Instance, onBookmark: () -> ())
	local paint = new("TextButton", {
		Name = "PaintButton",
		AnchorPoint = Vector2.new(1, 1),
		Size = UDim2.fromOffset(136, 136),
		BackgroundColor3 = PAPER,
		Text = "",
		AutoButtonColor = false,
		Visible = false,
	}, root)
	felt(paint, 68, 5)
	ui.paintDot = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(62, 62),
		BackgroundColor3 = shown.color,
	}, paint)
	felt(ui.paintDot, 31, 4)
	ui.paintText = text(
		{ Position = UDim2.fromScale(0, 0.68), Size = UDim2.fromScale(1, 0.22), TextSize = 21, Text = "PAINT" },
		paint
	)
	ui.paint = paint

	local back = new("TextButton", {
		Name = "BackButton",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -18),
		Size = UDim2.fromOffset(250, 62),
		BackgroundColor3 = ModelKit.PAINTS[1],
		Text = "",
		Visible = false,
	}, root)
	felt(back, 18, 4)
	text({ Size = UDim2.fromScale(1, 1), TextSize = 28, Text = "Back to the page" }, back, true)
	back.Activated:Connect(onBookmark)
	ui.back = back

	ui.hint = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -26),
		Size = UDim2.fromOffset(430, 48),
		BackgroundColor3 = PAPER,
		Visible = false,
	}, root)
	felt(ui.hint, 16, 4)
	ui.hintText = text({ Size = UDim2.fromScale(1, 1), TextSize = 23 }, ui.hint)
end

-- Cette méthode permet d'adapter taille et commandes affichées lorsque l'écran ou l'appareil de jeu change.
local function layout(scale: UIScale)
	local viewport = workspace.CurrentCamera.ViewportSize
	scale.Scale = math.clamp(math.min(viewport.Y / 720, viewport.X / 1060), 0.58, 1.25)
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	ui.paint.Visible = touch
	-- Le bouton de saut de Roblox occupe le coin : 70 px sur petit écran, 120 sinon
	local small = math.min(viewport.X, viewport.Y) <= 500
	ui.paint.Position = if small
		then UDim2.new(1, -112 / scale.Scale, 1, -22 / scale.Scale)
		else UDim2.new(1, -186 / scale.Scale, 1, -80 / scale.Scale)
	ui.hintText.Text = if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
		then "R2: hold to paint, tap to keep painting"
		else "Click or F: hold to paint, tap to keep painting"
	ui.touch = touch
	local isPad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	ui.notebook.key.Visible, ui.gift.key.Visible = not touch, not touch
	ui.notebook.key.Text, ui.gift.key.Text = if isPad then "Y" else "N", if isPad then "↑" else "G"
end

-- Cette méthode permet d'afficher l'interface lorsque le client démarre ; `on` : bookmark, notebook, gift, les fonctions de ses
-- boutons. Renvoie le bouton tactile du pinceau.
function Hud.start(on: { [string]: () -> () }): GuiButton
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	local gui = new("ScreenGui", {
		Name = "Hud",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	})
	local scaled = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
	local scale = new("UIScale", {}, scaled)
	buildTop(scaled)
	buildPage(scaled)
	buildQuest(scaled)
	buildLoading(scaled)
	buildNext(scaled)
	buildBottom(scaled, on.bookmark)
	buildCollection(scaled, on.notebook, on.gift)

	-- Cette méthode permet de garder le cadre à la taille de l'écran malgré son échelle.
	local function relayout()
		layout(scale)
		scaled.Size = UDim2.fromScale(1 / scale.Scale, 1 / scale.Scale)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(relayout)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(relayout)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(relayout)
	relayout()
	gui.Parent = player:WaitForChild("PlayerGui")
	return ui.paint
end

-- Cette méthode permet de connaître le bas des encarts du haut de l'écran, en pixels, lorsqu'une étiquette du monde ne
-- doit pas se cacher derrière eux.
function Hud.bottom(): number
	local lowest = 0
	for _, frame in { ui.pageCard, ui.cheer } do
		if frame.Visible then
			lowest = math.max(lowest, frame.AbsolutePosition.Y + frame.AbsoluteSize.Y)
		end
	end
	return lowest
end

-- Cette méthode permet de connaître le bas de ce qui occupe le haut et le milieu de l'écran (jauge, boombox), en pixels.
function Hud.top(): number
	local frame = if ui.cheer.Visible then ui.cheer else ui.bar
	return frame.AbsolutePosition.Y + frame.AbsoluteSize.Y + GuiService:GetGuiInset().Y
end

-- Cette méthode permet de donner à la jauge la couleur du dernier dessin fini.
function Hud.tint(color: Color3)
	shown.color = color
end

-- Cette méthode permet de secouer la jauge lorsque de l'encre est perdue parce que les bocaux sont pleins.
function Hud.shakeFull()
	shown.fullShake = 0.3
end

-- Cette méthode permet de faire défiler un compteur vers sa vraie valeur lorsqu'elle change.
local function chase(value: number, goal: number, dt: number): number
	local gap = goal - value
	if math.abs(gap) < 1 then
		return goal
	end
	return value + gap * math.min(dt * 12, 1)
end

-- Cette méthode permet d'afficher le rappel de la quête en cours, qui bat quand elle est à rendre ; caché s'il n'y en a pas.
local function stepQuest(quest, count: number, isReady: boolean)
	ui.quest.Visible = quest ~= nil
	if quest then
		local width = QuestCard.show(ui.questCard, quest, count, isReady, 12, 8, 46)
		ui.quest.Size = UDim2.fromOffset(width + 24, 62)
		ui.quest.BackgroundColor3 = if isReady then GOLD else PAPER
		ui.questScale.Scale = if isReady then 1 + 0.05 * math.sin(os.clock() * 8) else 1
	end
end

-- Cette méthode permet de montrer, sans ouvrir le carnet, qu'un gribouillis attend, qu'une case est vide, ou qu'une boulette
-- offerte est à ouvrir.
local function stepCollection(album)
	local clock = os.clock()
	local id = album.waiting[1]
	Ui.showSticker(ui.waiting, id)
	-- Il passe la tête au-dessus du carnet, et saute quand une case l'attend
	local isUrgent = id ~= nil and album.empty ~= nil
	local hop = if isUrgent then math.abs(math.sin(clock * 7)) * 12 else math.max(math.sin(clock * 2.4), 0) * 4
	ui.waiting.frame.Position = UDim2.fromOffset(22, -8 - hop)
	ui.alert.Visible = album.empty ~= nil or id ~= nil
	ui.alert.Text = if isUrgent then "!" elseif id then tostring(#album.waiting) else "+"
	ui.alert.BackgroundColor3 = if isUrgent then ModelKit.PAINTS[1] elseif id then ModelKit.PAINTS[2] else GOLD
	ui.notebook.scale.Scale = if isUrgent then 1 + 0.06 * math.sin(clock * 9) else 1

	ui.gift.button.Visible = album.gifts > 0
	if album.gifts > 0 then
		ui.giftCount.Visible = album.gifts > 1
		ui.giftCount.Text = tostring(album.gifts)
		ui.gift.picture.Rotation = math.sin(clock * 11) * 9 * math.max(math.sin(clock * 2.2), 0)
		ui.gift.scale.Scale = 1.04 + 0.06 * math.sin(clock * 6)
	end
end

-- Cette méthode permet de rafraîchir l'interface à chaque image ; `view` : objective, inWorkshop, showHint, painting,
-- loading (secondes d'attente de la sauvegarde, ou nil), quest, questCount, questReady, album, isOpening
-- (une boulette s'ouvre : le bas de l'écran lui laisse la place).
function Hud.step(dt: number, view)
	-- Un chargement court ne montre rien : le message clignoterait
	ui.loading.Visible = view.loading ~= nil and view.loading > 1
	if ui.loading.Visible then
		ui.loadingText.Text = "Loading your save" .. string.rep(".", math.floor(view.loading * 2) % 4)
	end
	stepQuest(view.quest, view.questCount, view.questReady)
	stepCollection(view.album)
	local ink, capacity = player:GetAttribute("Ink") or 0, player:GetAttribute("Capacity") or 1
	local coins = player:GetAttribute("Coins") or 0
	shown.ink = chase(shown.ink, ink, dt)
	if coins > shown.coins then
		shown.bump = 1
	end
	shown.coins = chase(shown.coins, coins, dt)
	shown.bump = math.max(0, shown.bump - dt * 5)
	shown.fullShake = math.max(0, shown.fullShake - dt)

	local full = ink >= capacity
	ui.fill.Size = UDim2.fromScale(math.clamp(shown.ink / capacity, 0, 1), 1)
	ui.fill.BackgroundColor3 = ui.fill.BackgroundColor3:Lerp(if full then FULL else shown.color, math.min(dt * 8, 1))
	ui.ink.Text = if full
		then `FULL! {Format.number(capacity)}`
		else `{Format.number(shown.ink)} / {Format.number(capacity)}`
	ui.bar.Rotation = if shown.fullShake > 0 then math.sin(os.clock() * 60) * 2.2 else 0
	ui.coins.Text = Format.number(shown.coins)
	ui.coinsScale.Scale = 1 + shown.bump * 0.1

	local kind, item = Upgrades.cheapest(tierOf)
	ui.nextCard.Visible = kind ~= nil
	if item then
		local ready = coins >= item.price
		-- L'encre des bocaux compte dans la barre : on voit qu'il est temps de rentrer sans attendre qu'ils soient pleins
		local worth = shown.coins + shown.ink * INK_VALUE
		local pourable = not ready and worth >= item.price
		ui.nextTitle.Text = if ready
			then "READY AT THE WORKSHOP"
			elseif pourable then "POUR YOUR INK TO GET IT"
			else "NEXT"
		ui.nextName.Text = item.name
		ui.nextFill.Size = UDim2.fromScale(math.clamp(worth / item.price, 0, 1), 1)
		ui.nextText.Text = `{Format.number(math.min(worth, item.price))} / {Format.number(item.price)}`
		ui.nextCard.BackgroundColor3 = if ready
			then Color3.fromRGB(214, 255, 214)
			elseif pourable then Color3.fromRGB(255, 240, 190)
			else PAPER
	end

	ui.objective.Visible = view.objective ~= "" and not view.isOpening
	ui.objectiveText.Text = view.objective
	ui.back.Visible = view.inWorkshop and not view.isOpening
	ui.hint.Visible = view.showHint and not ui.touch and not view.inWorkshop and not view.isOpening
	ui.paint.BackgroundColor3 = if view.painting then GOLD else PAPER
	ui.paintText.Text = if view.painting then "PAINTING" else "PAINT"
	ui.paintDot.BackgroundColor3 = shown.color

	local stacks, left = player:GetAttribute("BeatStacks") or 0, player:GetAttribute("BeatLeft") or 0
	ui.cheer.Visible = stacks > 0
	ui.cheerText.Text = `Boombox! Fast crew x{stacks}  {left}s`

	local done = player:GetAttribute("ZonesDone") or 0
	if done ~= shown.zones then
		shown.zones = done
		shown.pageBump = 1
		for zone, box in ui.zones do
			box.BackgroundColor3 = if zone <= done then Color3.fromRGB(86, 214, 110) else PAPER
		end
	end
	shown.pageBump = math.max(0, shown.pageBump - dt * 4)
	ui.pageScale.Scale = 1 + shown.pageBump * 0.12
	ui.pageText.Text = `Page {(player:GetAttribute("PagesTurned") or 0) + 1}  {done}/{#ui.zones}`
end

return Hud
