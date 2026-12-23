-- Interface : page, encre, pièces et prochain achat sur une ligne, dans le bandeau de Roblox (HudLayout) ; dessous, à gauche, la collection
-- et la quête ; la consigne en bas (l'horizon reste libre : Sket et le mur y sont) et le bouton de peinture au pouce.
-- Dessinée en 720 px de haut puis mise à l'échelle, pour rester lisible sur un téléphone.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Drawings = require(Shared:WaitForChild("Drawings"))
local HudLayout = require(Shared:WaitForChild("HudLayout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Album = require(Shared:WaitForChild("Album"))
local Format = require(script.Parent:WaitForChild("Format"))
local Paper = require(Shared:WaitForChild("Paper"))
local QuestCard = require(script.Parent:WaitForChild("QuestCard"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local new, felt, text = Ui.new, Ui.felt, Ui.text

local PAPER, GOLD, GREEN = ModelKit.PAPER, ModelKit.GOLD, Color3.fromRGB(86, 214, 110)
-- Hauteur d'une jauge du bandeau
local TALL = HudLayout.HEIGHT
local FULL = Color3.fromRGB(255, 84, 60)

local player = Players.LocalPlayer
local tierOf = Upgrades.reader(player)
-- Pièces que donne une unité d'encre une fois versée
local INK_VALUE = Balance.workshop.coinsPerInk * Balance.testCoinMultiplier
local Hud = {}
local ui: any = {}
local shown = {
	ink = 0,
	coins = 0,
	bump = 0,
	zones = -1,
	pageBump = 0,
	color = ModelKit.PAINTS[1],
	fullShake = 0,
	swell = { ink = 0, coins = 0 },
}

-- Cette méthode permet de poser une jauge vide sur la ligne du bandeau ; HudLayout règle sa place et sa largeur.
local function gauge(row: Instance, name: string, color: Color3, radius: number): Frame
	local frame = new("Frame", { Name = name, Size = UDim2.fromOffset(200, TALL), BackgroundColor3 = color }, row)
	felt(frame, radius, HudLayout.EDGE)
	return frame
end

-- Cette méthode permet de construire la jauge d'encre et le compteur de pièces.
local function buildInk(row: Instance)
	local bar = gauge(row, "Ink", PAPER, 18)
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
	ui.barScale = new("UIScale", {}, bar)

	local coins = gauge(row, "Coins", PAPER, 27)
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
end

-- Cette méthode permet de construire la consigne, en bas, et l'annonce de la boombox, sous le bandeau.
local function buildWords(root: Instance)
	ui.objective = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -94),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 42),
		BackgroundColor3 = GOLD,
		Rotation = -1,
		Visible = false,
	}, root)
	felt(ui.objective, 12, 4)
	new("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, ui.objective)
	ui.objectiveText =
		text({ AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), TextSize = 25 }, ui.objective)

	ui.cheer = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(290, 36),
		BackgroundColor3 = Color3.fromRGB(255, 176, 32),
		Visible = false,
	}, root)
	felt(ui.cheer, 18, 3)
	ui.cheerText = text({ Size = UDim2.fromScale(1, 1), TextSize = 22 }, ui.cheer)
end

-- Cette méthode permet de construire l'encart de la page : son numéro, et une case par zone du grand dessin.
local function buildPage(row: Instance)
	local card = gauge(row, "Page", ModelKit.PAGE, 16)
	ui.pageText = text({
		Position = UDim2.fromOffset(12, 4),
		Size = UDim2.new(1, -24, 0, 27),
		TextSize = 25,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, card)
	ui.zones = {}
	local strip = new(
		"Frame",
		{ Position = UDim2.fromOffset(12, 34), Size = UDim2.new(1, -24, 0, 13), BackgroundTransparency = 1 },
		card
	)
	for zone = 1, Drawings.BIG_ZONES do
		local box = new("Frame", {
			Position = UDim2.fromScale((zone - 1) / Drawings.BIG_ZONES, 0),
			Size = UDim2.new(1 / Drawings.BIG_ZONES, -4, 1, 0),
			BackgroundColor3 = PAPER,
		}, strip)
		felt(box, 4, 2)
		ui.zones[zone] = box
	end
	ui.pageScale = new("UIScale", {}, card)
	ui.pageCard = card
end

-- Cette méthode permet de construire le rappel de la quête, sous les boutons de la collection : le dessin voulu et ses cases.
local function buildQuest(root: Instance)
	local frame = new("Frame", {
		-- Sous les boutons : en haut à gauche, elle cachait le silo et sa fresque sur un téléphone
		Position = UDim2.fromOffset(12, 232),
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
		-- L'horizon reste libre au-dessus, avec la place de la tête qui dépasse du carnet
		Position = UDim2.fromOffset(x, 122),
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

-- Cette méthode permet de construire l'encart du prochain achat : son nom, et une barre de ce qu'on a déjà pour le payer.
local function buildNext(row: Instance)
	local card = gauge(row, "Next", PAPER, 16)
	ui.nextName = text({
		Position = UDim2.fromOffset(12, 3),
		Size = UDim2.new(1, -24, 0, 25),
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, card)
	-- « Triple Tanks » tient sur un petit téléphone, « Jam Jar » n'y devient pas énorme
	new("UITextSizeConstraint", { MaxTextSize = 24 }, ui.nextName)
	local track = new("Frame", {
		Position = UDim2.fromOffset(10, 29),
		Size = UDim2.new(1, -20, 0, 20),
		BackgroundColor3 = Color3.fromRGB(226, 224, 236),
	}, card)
	new("UICorner", { CornerRadius = UDim.new(0, 10) }, track)
	ui.nextFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GREEN, BorderSizePixel = 0 }, track)
	new("UICorner", { CornerRadius = UDim.new(0, 10) }, ui.nextFill)
	ui.nextText = text({ Size = UDim2.fromScale(1, 1), TextSize = 19, ZIndex = 2 }, track)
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

-- Cette méthode permet de ranger les jauges dans la place que Roblox laisse libre en haut de l'écran, ou juste dessous s'il n'y en a pas.
local function layoutBand(scale: number)
	local free = GuiService.TopbarInset
	local band =
		HudLayout.band({ x = free.Min.X, width = free.Width, height = free.Height }, ui.screen.AbsoluteSize.X, scale)
	ui.band.Parent = if band.isBelow then ui.screen else ui.topbar
	ui.bandScale.Scale = band.scale
	-- Centrée dans la hauteur du bandeau
	local top = if band.isBelow then 6 else (free.Height - TALL * band.scale) / 2
	ui.band.Position = UDim2.fromOffset(0, top)
	for name, frame in { page = ui.pageCard, ink = ui.bar, coins = ui.coinsFrame, next = ui.nextCard } do
		frame.Position = UDim2.fromOffset(band[name].x / band.scale, 0)
		frame.Size = UDim2.fromOffset(band[name].width / band.scale, TALL)
	end
	-- Sous une ligne descendue, le reste descend aussi
	ui.root.Position = UDim2.fromOffset(0, if band.isBelow then TALL * band.scale + 12 else 0)
end

-- Cette méthode permet d'adapter taille et commandes affichées lorsque l'écran ou l'appareil de jeu change.
local function layout(scale: UIScale)
	local viewport = workspace.CurrentCamera.ViewportSize
	scale.Scale = math.clamp(math.min(viewport.Y / 720, viewport.X / 1060), 0.58, 1.25)
	layoutBand(scale.Scale)
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	ui.paint.Visible = touch
	-- Le bouton de saut de Roblox occupe le coin : 70 px sur petit écran, 120 sinon
	local small = math.min(viewport.X, viewport.Y) <= 500
	ui.paint.Position = if small
		then UDim2.new(1, -112 / scale.Scale, 1, -22 / scale.Scale)
		else UDim2.new(1, -186 / scale.Scale, 1, -80 / scale.Scale)
	-- Un bouton assez haut pour un pouce, et la consigne juste au-dessus
	local back = HudLayout.thumb(62, scale.Scale)
	ui.back.Size = UDim2.fromOffset(250, back)
	ui.objective.Position = UDim2.new(0.5, 0, 1, -18 - back - 14)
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
	-- Le bandeau de Roblox, moins ses boutons et l'encoche du téléphone
	ui.topbar = new("ScreenGui", {
		Name = "HudTop",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets,
	})
	ui.screen = gui
	ui.band = new("Frame", { Name = "Band", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, ui.topbar)
	ui.bandScale = new("UIScale", {}, ui.band)
	buildPage(ui.band)
	buildInk(ui.band)
	buildNext(ui.band)
	local scaled = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
	ui.root = scaled
	local scale = new("UIScale", {}, scaled)
	buildWords(scaled)
	buildQuest(scaled)
	buildLoading(scaled)
	buildBottom(scaled, on.bookmark)
	buildCollection(scaled, on.notebook, on.gift)

	-- Cette méthode permet de garder le cadre à la taille de l'écran malgré son échelle.
	local function relayout()
		layout(scale)
		scaled.Size = UDim2.new(1 / scale.Scale, 0, 1 / scale.Scale, -scaled.Position.Y.Offset / scale.Scale)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(relayout)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(relayout)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(relayout)
	gui.Parent = player:WaitForChild("PlayerGui")
	ui.topbar.Parent = gui.Parent
	relayout()
	return ui.paint
end

-- Cette méthode permet de connaître le bas de ce qui occupe le haut et le milieu de l'écran (jauges, boombox), en pixels sous le
-- bandeau de Roblox, lorsqu'une étiquette du monde ne doit pas se cacher derrière.
function Hud.bottom(): number
	local frame = if ui.cheer.Visible then ui.cheer else ui.bar
	return math.max(frame.AbsolutePosition.Y + frame.AbsoluteSize.Y, 0)
end

-- Cette méthode permet de connaître la même limite depuis le haut de l'écran, bandeau compris.
function Hud.top(): number
	local frame = if ui.cheer.Visible then ui.cheer else ui.bar
	return frame.AbsolutePosition.Y + frame.AbsoluteSize.Y + GuiService:GetGuiInset().Y
end

-- Cette méthode permet de connaître la place des boutons et du rappel de quête à l'écran, bandeau compris, en pixels, pour qu'une bulle du
-- monde ne se glisse pas dessous.
function Hud.boxes()
	local list = {}
	local inset = GuiService:GetGuiInset()
	for _, frame in { ui.quest, ui.notebook.button, ui.gift.button, ui.paint, ui.back } do
		if frame.Visible then
			local at, size = frame.AbsolutePosition + inset, frame.AbsoluteSize
			table.insert(list, { left = at.X, top = at.Y, right = at.X + size.X, bottom = at.Y + size.Y, weight = 5 })
		end
	end
	return list
end

-- Cette méthode permet de connaître le milieu d'une jauge ("ink" ou "coins"), en pixels depuis le coin de l'écran, lorsqu'un effet du
-- monde y entre ou en sort.
function Hud.spot(name: string): Vector2
	local frame = if name == "ink" then ui.bar else ui.coinsFrame
	return frame.AbsolutePosition + frame.AbsoluteSize / 2 + GuiService:GetGuiInset()
end

-- Cette méthode permet de gonfler une jauge un instant lorsque quelque chose y arrive, ou qu'on y boit.
function Hud.swell(name: string)
	shown.swell[name] = 1
end

-- Cette méthode permet de connaître la couleur de l'encre dans la jauge.
function Hud.inkColor(): Color3
	return shown.color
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

-- Cette méthode permet d'afficher le rappel de la quête en cours, qui bat quand elle est à rendre, ou la promesse de la suivante (`promise` :
-- face, page) ; caché s'il n'y a ni l'une ni l'autre.
local function stepQuest(quest, count: number, isReady: boolean, promise)
	ui.quest.Visible = quest ~= nil or promise ~= nil
	if promise then
		local width = QuestCard.wait(ui.questCard, promise.face, promise.page, 12, 6, 50)
		ui.quest.Size = UDim2.fromOffset(width + 24, 62)
		ui.quest.BackgroundColor3, ui.questScale.Scale = PAPER, 1
	elseif quest then
		local width = QuestCard.show(ui.questCard, quest, count, isReady, 12, 8, 46)
		ui.quest.Size = UDim2.fromOffset(width + 24, 62)
		ui.quest.BackgroundColor3 = if isReady then GOLD else PAPER
		ui.questScale.Scale = if isReady then 1 + 0.05 * math.sin(os.clock() * 8) else 1
	end
end

-- Cette méthode permet de montrer, sans ouvrir le carnet, qu'un gribouillis attend une case à la portée du joueur (Album.call), ou
-- qu'une boulette offerte est à ouvrir.
local function stepCollection(album, coins: number)
	local clock = os.clock()
	local call = Album.call(album, coins)
	local id = if call then album.waiting[1] else nil
	Ui.showSticker(ui.waiting, id)
	-- Il passe la tête au-dessus du carnet, et saute quand une case l'attend
	local isUrgent = call == "place"
	local hop = if isUrgent then math.abs(math.sin(clock * 7)) * 12 else math.max(math.sin(clock * 2.4), 0) * 4
	ui.waiting.frame.Position = UDim2.fromOffset(22, -8 - hop)
	ui.alert.Visible = call ~= nil
	ui.alert.Text = if isUrgent then "!" else "+"
	ui.alert.BackgroundColor3 = if isUrgent then ModelKit.PAINTS[1] else GREEN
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
-- loading (secondes d'attente de la sauvegarde, ou nil), quest, questCount, questReady, promise (quête à venir : face, page), album, isOpening
-- (une boulette s'ouvre : le bas de l'écran lui laisse la place), isReading (le carnet est ouvert : il a ses propres consignes).
function Hud.step(dt: number, view)
	-- Un chargement court ne montre rien : le message clignoterait
	ui.loading.Visible = view.loading ~= nil and view.loading > 1
	if ui.loading.Visible then
		ui.loadingText.Text = "Loading your save" .. string.rep(".", math.floor(view.loading * 2) % 4)
	end
	stepQuest(view.quest, view.questCount, view.questReady, view.promise)
	stepCollection(view.album, player:GetAttribute("Coins") or 0)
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
	for name, value in shown.swell do
		shown.swell[name] = math.max(0, value - dt * 2.6)
	end
	-- Un ressort : elle gonfle, dépasse, puis revient
	local gulp = shown.swell.ink
	ui.barScale.Scale = 1 + 0.14 * gulp * math.abs(math.sin(gulp * 12))
	ui.bar.Rotation = if shown.fullShake > 0 then math.sin(os.clock() * 60) * 2.2 else 0
	ui.coins.Text = Format.number(shown.coins)
	ui.coinsScale.Scale = 1 + shown.bump * 0.1 + 0.3 * shown.swell.coins ^ 2

	local kind, item = Upgrades.cheapest(tierOf)
	ui.nextCard.Visible = kind ~= nil
	if item then
		local ready = coins >= item.price
		-- L'encre des bocaux compte dans la barre : on voit qu'il est temps de rentrer sans attendre qu'ils soient pleins
		local worth = shown.coins + shown.ink * INK_VALUE
		local pourable = not ready and worth >= item.price
		-- La couleur dit le reste : vert, à prendre à l'atelier ; jaune, il suffit de verser son encre
		ui.nextName.Text = if ready then `{item.name}: ready!` else `Next: {item.name}`
		ui.nextFill.Size = UDim2.fromScale(math.clamp(worth / item.price, 0, 1), 1)
		ui.nextText.Text = `{Format.number(math.min(worth, item.price))} / {Format.number(item.price)}`
		ui.nextCard.BackgroundColor3 = if ready
			then Color3.fromRGB(214, 255, 214)
			elseif pourable then Color3.fromRGB(255, 240, 190)
			else PAPER
	end

	ui.objective.Visible = view.objective ~= "" and not view.isOpening and not view.isReading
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
			box.BackgroundColor3 = if zone <= done then GREEN else PAPER
		end
	end
	shown.pageBump = math.max(0, shown.pageBump - dt * 4)
	ui.pageScale.Scale = 1 + shown.pageBump * 0.12
	ui.pageText.Text = `Page {(player:GetAttribute("PagesTurned") or 0) + 1}`
end

return Hud
