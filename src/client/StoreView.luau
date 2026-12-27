-- La boutique en Robux : un panneau de papier que le joueur ouvre lui-même (bouton de gauche, Hud), jamais tout seul. Un article par morceau de papier : image,
-- nom, ce qu'il fait en une ligne, temps qui reste, et son bouton ; tout le morceau se touche. Ne décide de rien : le serveur vend (server/Checkout), puis répond
-- par l'événement "store". Articles, prix et durées : shared/Premium.
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Premium = require(Shared:WaitForChild("Premium"))
local StoreLayout = require(Shared:WaitForChild("StoreLayout"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local ScrollCue = require(script.Parent:WaitForChild("ScrollCue"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local StoreView = { isOpen = false }

local INK, PAPER, GOLD, SOFT = ModelKit.INK, ModelKit.PAPER, ModelKit.GOLD, Color3.fromRGB(110, 100, 145)
-- Couleur du bouton d'un article selon son genre (Premium.button), et celle d'un refus
local TINTS = {
	buy = Color3.fromRGB(86, 214, 110),
	use = GOLD,
	mine = Color3.fromRGB(184, 220, 255),
	soon = Color3.fromRGB(214, 214, 224),
}
local REFUSED = Color3.fromRGB(255, 92, 92)
-- Ce que dit le bouton après un refus du serveur
local WHY = {
	soon = "Soon",
	owned = "Yours!",
	policy = "Not available here",
	empty = "None left",
}
-- Image d'un article, son bouton, et le temps d'un refus à l'écran
local PICTURE, BUTTON_WIDE, BUTTON_TALL, TOLD = 72, 150, 30, 1.6

local gui, scale, veil, panel, list, cue
local on: any = nil
local cards: { [string]: any } = {}
-- [article] = son prix d'après Roblox
local prices: { [string]: number } = {}
local clock, shownKey = 0, ""
-- [article] = { words, untilAt } : le refus que montre son bouton
local told: { [string]: any } = {}

-- Cette méthode permet de demander à Roblox le vrai prix d'un article qui a son identifiant : lui seul connaît celui de ce joueur.
local function askPrice(item: Premium.Item)
	if item.robloxId == 0 or prices[item.id] then
		return
	end
	task.spawn(function()
		local kind = if item.kind == "pass" then Enum.InfoType.GamePass else Enum.InfoType.Product
		local ok, info = pcall(function()
			return (MarketplaceService :: any):GetProductInfoAsync(item.robloxId, kind)
		end)
		if ok and info and info.PriceInRobux then
			prices[item.id], shownKey = info.PriceInRobux, ""
		end
	end)
end

-- Cette méthode permet de poser une image sans ses marges, au milieu de `x`, `y`.
local function picture(parent: Instance, name: string, x: number, y: number, side: number, tilt: number): ImageLabel
	local image = Paper.image(parent, name, 3)
	image.AnchorPoint, image.Position = Vector2.new(0.5, 0.5), UDim2.new(0, x, 0.5, y)
	image.Size, image.ScaleType, image.Rotation = UDim2.fromOffset(side, side), Enum.ScaleType.Fit, tilt
	local pixels, box = Art.size(name), Art.box(name)
	image.ImageRectOffset = Vector2.new(box.x * pixels.X, box.y * pixels.Y)
	image.ImageRectSize = Vector2.new(box.width * pixels.X, box.height * pixels.Y)
	return image
end

-- Cette méthode permet de dessiner ce que contient le pack : une pièce, une bombe, trois de chaque, et l'arc-en-ciel de sa traînée. Renvoie sa largeur.
local function drawPack(parent: Instance, item: Premium.Item): number
	for index, name in item.images do
		local x = 48 + (index - 1) * 78
		picture(parent, name, x, -2, 62, index * 6 - 9)
		Ui.text({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, x + 22, 0.5, 26),
			Size = UDim2.fromOffset(40, 28),
			Text = "x3",
			TextSize = 25,
			ZIndex = 5,
		}, parent, true)
	end
	local colors = Premium.pack.streak
	for index, color in colors do
		local stripe = Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, 206, 0.5, (index - (#colors + 1) / 2) * 11),
			Size = UDim2.fromOffset(70, 12),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Rotation = -8,
			ZIndex = 3,
		}, parent)
		Ui.new("UICorner", { CornerRadius = UDim.new(0, 5) }, stripe)
	end
	return 252
end

-- Cette méthode permet de presser un article : le déclencher s'il y en a en réserve, sinon demander l'achat ; à lui ou pas encore en vente, il ne fait rien.
local function press(item: Premium.Item)
	local _, mood = Premium.button(item, Premium.read(on.read), prices[item.id], RunService:IsStudio())
	if mood == "use" then
		on.use(item.id)
	elseif mood == "buy" then
		Audio.play("coin", 0.9)
		on.buy(item.id)
	elseif mood == "soon" then
		StoreView.refuse(item.id, "soon")
	end
end

-- Cette méthode permet de fabriquer le morceau de papier d'un article.
local function newCard(item: Premium.Item, order: number)
	local isPack = item.id == "pack"
	local card = Ui.new("TextButton", {
		Name = item.id,
		BackgroundColor3 = if isPack then Color3.fromRGB(255, 226, 120) else PAPER,
		AutoButtonColor = false,
		Selectable = true,
		SelectionOrder = order,
		Text = "",
	}, list)
	Ui.felt(card, 16, 4)
	local left
	if isPack then
		left = drawPack(card, item)
	else
		picture(card, item.images[1], 12 + PICTURE / 2, 0, PICTURE, -4)
		left = PICTURE + 24
	end
	-- Cette méthode permet d'ajouter une ligne de texte, calée à gauche.
	local function line(y: number, tall: number, size: number, color: Color3): TextLabel
		local label = Ui.text({
			Position = UDim2.fromOffset(left, y),
			Size = UDim2.new(1, -left - 10, 0, tall),
			TextColor3 = color,
			TextScaled = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 3,
		}, card)
		Ui.new("UITextSizeConstraint", { MaxTextSize = size, MinTextSize = 12 }, label)
		return label
	end
	-- La phrase finit au-dessus du bouton : elle passe devant lui en largeur, jamais dessous
	line(0, 26, 26, INK).Text = item.name
	local words = line(25, 21, 21, INK)
	words.Name, words.Text = "Words", item.words
	local timer = line(58, 26, 22, SOFT)
	timer.Name = "Timer"
	local button = Ui.new("Frame", {
		Name = "Button",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -7, 1, -5),
		Size = UDim2.fromOffset(BUTTON_WIDE, BUTTON_TALL),
		BackgroundColor3 = TINTS.buy,
		ZIndex = 4,
	}, card)
	Ui.felt(button, 11, 3)
	local price = Ui.text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -12, 1, -4),
		TextScaled = true,
		ZIndex = 5,
	}, button, true)
	Ui.new("UITextSizeConstraint", { MaxTextSize = 26, MinTextSize = 12 }, price)
	card.Activated:Connect(function()
		press(item)
	end)
	return { frame = card, timer = timer, button = button, words = price }
end

-- Cette méthode permet de ranger les articles à montrer dans l'écran du moment.
local function relayout(shelf: { Premium.Item })
	local size = gui.AbsoluteSize
	scale.Scale = math.clamp(math.min(size.Y / 720, size.X / 1060), 0.58, 1.25)
	local ratio = scale.Scale
	local hasBanner = shelf[1] ~= nil and shelf[1].id == "pack"
	local fit = StoreLayout.fit(#shelf, hasBanner, size.X / ratio, size.Y / ratio, ratio)
	panel.Size = UDim2.fromOffset(fit.wide, fit.tall)
	list.Size = UDim2.new(1, -StoreLayout.PAD, 0, fit.shown + 6)
	list.CanvasSize = UDim2.fromOffset(0, fit.list + 6)
	list.ScrollBarThickness = if fit.list > fit.shown + 1 then 8 else 0
	for _, card in cards do
		card.frame.Visible = false
	end
	for index, item in shelf do
		local card, place = cards[item.id], fit.places[index]
		card.frame.Visible = true
		-- Le trait déborde du papier : quatre unités pour lui
		card.frame.Position = UDim2.fromOffset(place.x + 4, place.y + 4)
		card.frame.Size = UDim2.fromOffset(place.wide - 8, place.tall - 8)
	end
end

-- Cette méthode permet de construire le panneau, fermé, lorsque le client démarre ; `calls` : read (lit un attribut du joueur), buy et use (demandent un article au
-- serveur), seen (la boutique vient d'être ouverte).
function StoreView.start(calls: { [string]: (...any) -> ...any })
	on = calls
	gui = Ui.new("ScreenGui", {
		Name = "Store",
		ResetOnSpawn = false,
		DisplayOrder = 9,
		Enabled = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	})
	-- Un appui à côté ferme
	veil = Ui.new("TextButton", {
		Name = "Veil",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = INK,
		BackgroundTransparency = 0.6,
		AutoButtonColor = false,
		Selectable = false,
		Text = "",
	}, gui)
	veil.Activated:Connect(StoreView.close)
	local root = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, gui)
	scale = Ui.new("UIScale", {}, root)
	panel = Ui.new("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = ModelKit.PAGE,
	}, root)
	Ui.stopPresses(panel)
	Ui.felt(panel, 20, 5)
	Ui.text({
		Position = UDim2.fromOffset(StoreLayout.PAD + 6, 4),
		Size = UDim2.fromOffset(260, 42),
		Text = "Super Shop",
		TextSize = 38,
		TextXAlignment = Enum.TextXAlignment.Left,
		Rotation = -1.5,
	}, panel)
	Ui.text({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -72, 0, 11),
		Size = UDim2.fromOffset(300, 30),
		Text = "STUDIO TEST: nothing is charged",
		TextSize = 19,
		TextColor3 = SOFT,
		TextXAlignment = Enum.TextXAlignment.Right,
		Visible = RunService:IsStudio(),
	}, panel)
	Ui.close(panel, 60, StoreView.close)
	list = Ui.new("ScrollingFrame", {
		Name = "List",
		Position = UDim2.fromOffset(StoreLayout.PAD - 3, StoreLayout.HEAD - 3),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarImageColor3 = INK,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Selectable = false,
	}, panel)
	cue = ScrollCue.new(list)
	for order, item in Premium.LIST do
		cards[item.id] = newCard(item, order)
		askPrice(item)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		shownKey = ""
	end)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

-- Cette méthode permet d'ouvrir la boutique lorsque le joueur le demande.
function StoreView.open()
	if StoreView.isOpen then
		return
	end
	StoreView.isOpen, gui.Enabled, shownKey = true, true, ""
	table.clear(told)
	list.CanvasPosition = Vector2.zero
	for _, item in Premium.LIST do
		askPrice(item)
	end
	Audio.play("page", 1.4)
	on.seen()
	StoreView.step(0)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		local first = Premium.shelf(Premium.read(on.read))[1]
		GuiService.SelectedObject = first and cards[first.id].frame
	end
end

-- Cette méthode permet de fermer la boutique.
function StoreView.close()
	if not StoreView.isOpen then
		return
	end
	StoreView.isOpen, gui.Enabled = false, false
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
		GuiService.SelectedObject = nil
	end
	Audio.play("page", 1.7)
end

-- Cette méthode permet de dire un refus sur le bouton de l'article, un instant.
function StoreView.refuse(id: string, reason: string?)
	told[id] = { words = WHY[reason or ""] or "Try again", untilAt = clock + TOLD }
	Audio.play("deny")
end

-- Cette méthode permet de tenir l'écran à jour tant qu'il est ouvert ; rien n'est réécrit tant que rien n'a changé.
function StoreView.step(dt: number)
	clock += dt
	if not StoreView.isOpen then
		return
	end
	local view = Premium.read(on.read)
	local shelf = Premium.shelf(view)
	local isStudio = RunService:IsStudio()
	local shapes = `{gui.AbsoluteSize.X}x{gui.AbsoluteSize.Y}`
	for _, item in shelf do
		shapes ..= "|" .. item.id
	end
	if shapes ~= shownKey then
		shownKey = shapes
		relayout(shelf)
	end
	cue(scale.Scale)
	for _, item in shelf do
		local card = cards[item.id]
		local words, mood = Premium.button(item, view, prices[item.id], isStudio)
		local refusal = told[item.id]
		local isRefused = refusal ~= nil and clock < refusal.untilAt
		card.words.Text = if isRefused then refusal.words else words
		card.button.BackgroundColor3 = if isRefused and mood ~= "soon" then REFUSED else TINTS[mood]
		local left = view.left[item.id]
		card.timer.Text = if left then `{Premium.clock(left)} left` elseif item.isOnce then "Only once!" else ""
	end
end

return StoreView
