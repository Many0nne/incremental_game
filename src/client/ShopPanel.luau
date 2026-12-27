-- Ce qu'on lit devant une étagère : en bas, deux flèches et un bouton qui dit l'état de l'article ; à droite, sa fiche, courte ; en haut, de quoi
-- sortir. Rien d'autre. Ne décide de rien : ShopView lui dit quoi montrer.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))
local Format = require(Shared:WaitForChild("Format"))
local HudLayout = require(Shared:WaitForChild("HudLayout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Rarity = require(Shared:WaitForChild("Rarity"))
local LeaveButton = require(script.Parent:WaitForChild("LeaveButton"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local ShopPanel = {}

local INK, PAPER, RED = ModelKit.INK, ModelKit.PAPER, ModelKit.PAINTS[1]
local TAPE = Color3.fromRGB(255, 233, 168)
-- Couleur du bouton selon son genre (ShopCard.button)
local TINTS = {
	buy = Color3.fromRGB(86, 214, 110),
	poor = Color3.fromRGB(255, 92, 92),
	mine = Color3.fromRGB(184, 220, 255),
	wait = Color3.fromRGB(214, 214, 224),
}
local SHOES = { "objets/baskets", "objets/patins", "objets/bottes_fusees" }
-- Fiche et barre du bas, en unités
local CARD, PICTURE = 292, 132
-- En dessous de cette largeur, en unités, la fiche touche la barre du bas
local NARROW = 1400
local ARROW, BUY = 84, 310
-- Un glissement du doigt compte à partir de tant de pixels
local SWIPE = 44
-- Un refus se lit pendant tant de secondes
local TOLD = 1.6

local gui: ScreenGui, scale: UIScale, frame: Frame, swipe: TextButton
local ui: any = {}
local clock, shakeUntil, toldUntil, bumpAt = 0, 0, 0, -10
local told, toldMood = "", "poor"
local shownKey = ""
local portrait: Model? = nil
-- Celui à qui la fiche est prêtée (CoatView) : ses boutons passent avant ceux des boutiques
local guest: { [string]: () -> () }? = nil

-- Cette méthode permet de poser le nom de la touche sur un bouton ; rien au doigt.
local function cap(parent: Instance): TextLabel
	local label = Ui.text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(0, 26),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 0,
		BackgroundColor3 = PAPER,
		TextSize = 18,
		ZIndex = 8,
	}, parent)
	Ui.felt(label, 7, 2)
	Ui.new("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) }, label)
	return label
end

-- Cette méthode permet de construire une flèche de la barre ; `side` : -1 à gauche, 1 à droite.
local function buildArrow(bar: Instance, side: number, onPress: () -> ())
	local button = Ui.new("TextButton", {
		Name = if side < 0 then "Previous" else "Next",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, side * (BUY / 2 + 14 + ARROW / 2), 0.5, 0),
		BackgroundColor3 = PAPER,
		AutoButtonColor = false,
		Selectable = false,
		Text = "",
		Rotation = side * 2,
		ZIndex = 4,
	}, bar)
	Ui.felt(button, 20, 5)
	local arrow = Paper.image(button, "monde/fleche_sol", 5)
	arrow.AnchorPoint, arrow.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	arrow.Size = UDim2.fromScale(0.86, 0.86)
	arrow.ImageColor3 = ModelKit.PAINTS[2]
	arrow.Rotation = side * 90
	button.Activated:Connect(onPress)
	return { button = button, key = cap(button) }
end

-- Cette méthode permet de construire la barre du bas : flèche, bouton, flèche.
local function buildBar(on)
	ui.bar = Ui.new("Frame", {
		Name = "Bar",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -34),
		Size = UDim2.fromOffset(BUY + 2 * ARROW + 28, ARROW),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, frame)
	local bar = ui.bar
	ui.left, ui.right = buildArrow(bar, -1, on.previous), buildArrow(bar, 1, on.next)
	ui.buy = Ui.new("TextButton", {
		Name = "Buy",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		AutoButtonColor = false,
		Selectable = false,
		Text = "",
		ZIndex = 4,
	}, bar)
	Ui.felt(ui.buy, 22, 5)
	ui.buyScale = Ui.new("UIScale", {}, ui.buy)
	ui.buyText = Ui.text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -28, 0, 44),
		TextScaled = true,
		ZIndex = 5,
	}, ui.buy, true)
	Ui.new("UITextSizeConstraint", { MaxTextSize = 36, MinTextSize = 14 }, ui.buyText)
	ui.buyKey = cap(ui.buy)
	ui.buy.Activated:Connect(on.buy)
end

-- Cette méthode permet de construire la fiche, scotchée à droite : image, nom, effet, prix ; pour la boulette, ses chances.
local function buildCard(onOdds: () -> ())
	local card = Ui.new("Frame", {
		Name = "Card",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -26, 0.44, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromOffset(CARD, 0),
		BackgroundColor3 = ModelKit.PAGE,
		Rotation = 1.5,
		ZIndex = 3,
	}, frame)
	Ui.felt(card, 18, 5)
	for _, spot in { { 0.12, -18 }, { 0.88, 16 } } do
		local tape = Ui.tape(card, 84, TAPE, nil, 9)
		tape.Position, tape.Rotation = UDim2.fromScale(spot[1], 0), spot[2]
	end
	local list = Ui.new("Frame", {
		Name = "Lines",
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromScale(1, 0),
		BackgroundTransparency = 1,
		ZIndex = 4,
	}, card)
	Ui.new("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 6),
	}, list)
	Ui.new("UIPadding", {
		PaddingTop = UDim.new(0, 18),
		PaddingBottom = UDim.new(0, 16),
		PaddingLeft = UDim.new(0, 14),
		PaddingRight = UDim.new(0, 14),
	}, list)
	ui.picture = Ui.new("Frame", {
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, PICTURE),
		BackgroundColor3 = PAPER,
		ZIndex = 4,
	}, list)
	Ui.felt(ui.picture, 12, 3)
	ui.image = Paper.image(ui.picture, "", 5)
	ui.image.ScaleType = Enum.ScaleType.Fit
	ui.viewport = Ui.new("ViewportFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(205, 205, 215),
		LightColor = Color3.fromRGB(110, 110, 110),
		LightDirection = Vector3.new(-0.4, -1, -0.6),
		ZIndex = 5,
	}, ui.picture)
	ui.eye = Ui.new("Camera", { FieldOfView = 30 }, ui.viewport)
	ui.viewport.CurrentCamera = ui.eye
	-- Pour la boulette : ses chances en détail (OddsView). Un mot, pas un « i » seul : la règle de Roblox le demande
	ui.details = Ui.new("TextButton", {
		Name = "Odds",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -5, 1, -5),
		BackgroundColor3 = Color3.fromRGB(184, 220, 255),
		AutoButtonColor = false,
		Selectable = false,
		Text = "",
		Visible = false,
		ZIndex = 7,
	}, ui.picture)
	Ui.felt(ui.details, 11, 3)
	ui.detailsText = Ui.text({ Size = UDim2.fromScale(1, 1), Text = "Odds", TextSize = 26, ZIndex = 8 }, ui.details)
	ui.details.Activated:Connect(onOdds)

	-- Cette méthode permet d'ajouter une ligne à la fiche.
	local function line(order: number, tall: number, size: number): TextLabel
		local label = Ui.text(
			{ LayoutOrder = order, Size = UDim2.new(1, 0, 0, tall), TextScaled = true, TextWrapped = true, ZIndex = 5 },
			list
		)
		Ui.new("UITextSizeConstraint", { MaxTextSize = size, MinTextSize = 12 }, label)
		return label
	end
	ui.name = line(2, 38, 34)
	ui.effect = line(3, 30, 25)
	ui.odds = Ui.new(
		"Frame",
		{ LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 84), BackgroundTransparency = 1, ZIndex = 5 },
		list
	)
	ui.chances = {}
	for index, rarity in Rarity.LIST do
		local chip = Ui.text({
			Position = UDim2.new((index - 1) / #Rarity.LIST, 2, 0, 0),
			Size = UDim2.new(1 / #Rarity.LIST, -4, 0, 30),
			BackgroundTransparency = 0,
			BackgroundColor3 = rarity.color,
			Text = rarity.chance,
			TextColor3 = Color3.new(1, 1, 1),
			TextSize = 21,
			ZIndex = 6,
		}, ui.odds)
		Ui.felt(chip, 9, 2)
		ui.chances[index] = chip
	end
	ui.sure = Ui.text(
		{ Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 24), TextSize = 19, ZIndex = 6 },
		ui.odds
	)
	ui.promise = Ui.text(
		{ Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 0, 24), TextSize = 19, ZIndex = 6 },
		ui.odds
	)
	ui.price = Ui.new(
		"Frame",
		{ LayoutOrder = 5, Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, ZIndex = 5 },
		list
	)
	Ui.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 8),
	}, ui.price)
	ui.coin = Paper.image(ui.price, "interface/piece", 5)
	ui.coin.Size = UDim2.fromOffset(40, 40)
	ui.priceText = Ui.text({
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		LayoutOrder = 2,
		TextSize = 36,
		ZIndex = 5,
	}, ui.price)
end

-- Cette méthode permet de suivre un balayage du doigt ou de la souris : vers la gauche, l'article suivant.
local function listenSwipe(on)
	local from: Vector3? = nil
	local pressed: InputObject? = nil
	swipe.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			from, pressed = input.Position, input
		end
	end)
	-- Le doigt peut se lever ailleurs que sur la zone où il s'est posé
	UserInputService.InputEnded:Connect(function(input)
		if not from or input ~= pressed then
			return
		end
		local dx, dy = input.Position.X - from.X, input.Position.Y - from.Y
		from, pressed = nil, nil
		if gui.Enabled and math.abs(dx) >= SWIPE and math.abs(dx) > math.abs(dy) then
			if dx < 0 then
				on.next()
			else
				on.previous()
			end
		end
	end)
end

-- Cette méthode permet d'adapter tailles et touches à l'écran et à l'appareil.
local function relayout()
	local size = gui.AbsoluteSize
	local device = UserInputService.PreferredInput
	local isTouch, isPad = device == Enum.PreferredInput.Touch, device == Enum.PreferredInput.Gamepad
	scale.Scale = LeaveButton.scaleOf(size)
	frame.Size = UDim2.fromScale(1 / scale.Scale, 1 / scale.Scale)
	local arrow = HudLayout.thumb(ARROW, scale.Scale)
	for _, entry in { ui.left, ui.right } do
		entry.button.Size = UDim2.fromOffset(arrow, arrow)
		entry.key.Visible = not isTouch
	end
	ui.left.key.Text, ui.right.key.Text = "←", "→"
	ui.buy.Size = UDim2.fromOffset(BUY, HudLayout.thumb(76, scale.Scale))
	-- Au doigt, aucune touche à écrire : la barre descend d'autant et découvre l'article
	-- Écran étroit : la barre se pousse un peu, sinon la fiche, plus haute pour une boulette, mord sur la flèche de droite
	local aside = if size.X / scale.Scale < NARROW then -20 else 0
	ui.bar.Position = UDim2.new(0.5, aside, 1, if isTouch then -12 else -34)
	ui.buyKey.Visible = not isTouch
	ui.buyKey.Text = if isPad then "A" else "Enter"
	ui.details.Size = UDim2.fromOffset(if isTouch then 92 else 116, HudLayout.thumb(40, scale.Scale))
	ui.detailsText.Text = if isTouch then "Odds" elseif isPad then "Odds (Y)" else "Odds (O)"
	ui.fitExit(scale.Scale)
end

-- Cette méthode permet de construire l'écran, caché, lorsque le client démarre ; `on` : previous, next, buy, leave, odds.
function ShopPanel.start(own: { [string]: () -> () })
	local on = {}
	for name, run in own do
		on[name] = function()
			local lent = guest and guest[name]
			if lent then
				lent()
			else
				run()
			end
		end
	end
	gui = Ui.new("ScreenGui", {
		Name = "Shop",
		ResetOnSpawn = false,
		DisplayOrder = 6,
		Enabled = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	})
	-- La moitié droite seulement : à gauche, le pouce marche
	swipe = Ui.new("TextButton", {
		Name = "Swipe",
		Position = UDim2.fromScale(0.42, 0),
		Size = UDim2.fromScale(0.58, 0.78),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Selectable = false,
		Text = "",
	}, gui)
	frame = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, gui)
	scale = Ui.new("UIScale", {}, frame)
	buildBar(on)
	buildCard(on.odds)
	-- En haut à gauche : au milieu, il couvrirait le haut des articles
	ui.fitExit = LeaveButton.new(frame, on.leave)
	listenSwipe(on)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(relayout)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	relayout()
end

-- Cette méthode permet de prêter la fiche à un autre vendeur, avec ses propres boutons (les mêmes noms) ; nil : elle revient aux boutiques.
function ShopPanel.lend(on: { [string]: () -> () }?)
	guest, shownKey = on, ""
end

-- Cette méthode permet de montrer ou de cacher l'écran.
function ShopPanel.setShown(isShown: boolean)
	if gui.Enabled ~= isShown then
		gui.Enabled = isShown
		shownKey = if isShown then shownKey else ""
	end
end

-- Cette méthode permet de dire non : le bouton tremble, et porte `words` un instant s'il y a quelque chose à expliquer.
function ShopPanel.refuse(words: string?)
	shakeUntil = clock + 0.35
	if words then
		told, toldMood, toldUntil, shownKey = words, "poor", clock + TOLD, ""
	end
end

-- Cette méthode permet de fêter un achat : le bouton rebondit une fois, et dit un instant ce qu'il apporte (`words`), s'il y a de quoi.
function ShopPanel.cheer(words: string?)
	bumpAt = clock
	told, toldMood, toldUntil, shownKey = words or "", "buy", if words then clock + TOLD else 0, ""
end

-- Cette méthode permet de poser l'image de l'article dans sa fiche : un dessin, ou une vignette de son modèle (`model`, posé en `stand`).
local function drawPicture(article, place, model: Model?, stand: CFrame)
	if portrait then
		portrait:Destroy()
		portrait = nil
	end
	ui.viewport.Visible, ui.image.Visible = model ~= nil, model == nil
	-- La boulette se pousse : le bouton de ses chances est à droite
	ui.image.Position = UDim2.fromScale(if article.kind == "ball" then -0.22 else 0, 0)
	if model then
		portrait, model.Parent = model, ui.viewport
		local tall = math.max(place.tall, place.wide * PICTURE / (CARD - 28))
		local middle = stand * CFrame.new(0, place.tall / 2, 0)
		local eye = (middle * CFrame.new(0, tall * 0.35, tall * 2.35)).Position
		ui.eye.CFrame = CFrame.lookAt(eye, middle.Position)
	elseif article.kind == "shoes" then
		Paper.setImage(ui.image, SHOES[article.tier])
	elseif article.image then
		Paper.setImage(ui.image, article.image)
	elseif article.kind == "ball" then
		Paper.setImage(ui.image, "boulettes/boulette_froissee")
	else
		Paper.setImage(ui.image, if article.id then Characters.BY_ID[article.id].rest else "atelier/case_vide")
	end
end

-- Cette méthode permet de rafraîchir l'écran à chaque image. `view` : article (Upgrades.shelf), key (change quand la fiche doit être refaite),
-- effect, button et mood (ShopCard), pity, chances (celles de la prochaine boulette, par rareté : Odds), promise (Album.promise), et `picture()` : le modèle, sa place et son pied. `isAlone` : un seul article, donc pas de flèches.
-- Un article peut porter son image (`image`) et celle de sa monnaie (`coin`).
function ShopPanel.step(dt: number, view)
	clock += dt
	if not gui.Enabled then
		return
	end
	if toldUntil > 0 and clock >= toldUntil then
		toldUntil, shownKey = 0, ""
	end
	local article = view.article
	local chances = view.chances or {}
	local key = `{view.key}|{view.button}|{view.effect}|{view.pity}|{table.concat(chances, " ")}|{view.promise}`
	if shownKey ~= key then
		local isNewItem = string.split(shownKey, "|")[1] ~= view.key
		shownKey = key
		if isNewItem then
			drawPicture(article, view.picture())
			Paper.setImage(ui.coin, article.coin or "interface/piece")
			ui.left.button.Visible, ui.right.button.Visible = not view.isAlone, not view.isAlone
		end
		ui.name.Text, ui.effect.Text = article.name, view.effect
		local isTold = toldUntil > 0
		ui.buyText.Text = if isTold then told else view.button
		ui.buy.BackgroundColor3 = TINTS[if isTold then toldMood else view.mood]
		-- À lui : le prix ne le regarde plus
		ui.price.Visible = view.mood ~= "mine"
		ui.priceText.Text = Format.number(article.price or 0)
		ui.priceText.TextColor3 = if view.mood == "poor" then RED else INK
		ui.odds.Visible = article.kind == "ball"
		ui.details.Visible = article.kind == "ball"
		for rank, chip in ui.chances do
			chip.Text = chances[rank] or ""
		end
		ui.promise.Text = view.promise
		local left = Balance.boulettes.sureAfter - view.pity
		ui.sure.Text = if left <= 1
			then `{Rarity.BY_ID[Balance.boulettes.sure].name} for sure!`
			else `{Rarity.BY_ID[Balance.boulettes.sure].name} for sure in {left}`
	end
	ui.buy.Rotation = if clock < shakeUntil then math.sin(clock * 60) * 2.5 else 0
	local bump = math.max(1 - (clock - bumpAt) / 0.3, 0)
	ui.buyScale.Scale = 1 + 0.12 * bump * math.sin(bump * math.pi)
end

return ShopPanel
