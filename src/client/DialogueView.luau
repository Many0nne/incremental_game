-- La boîte de dialogue, en bas de l'écran : le portrait de celui qui parle, son nom, ce qu'il dit, et un bouton pour accepter. Ce qui se dit
-- et comment ça s'enchaîne : Dialogue. Le joueur peut marcher pendant ce temps, mais son pinceau se tait.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Dialogue = require(Shared:WaitForChild("Dialogue"))
local DialogueLayout = require(Shared:WaitForChild("DialogueLayout"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Audio = require(script.Parent:WaitForChild("Audio"))
local Keys = require(script.Parent:WaitForChild("Keys"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local new, felt, text = Ui.new, Ui.felt, Ui.text

local DialogueView = {}

local GREEN = Color3.fromRGB(86, 214, 110)
local Key = Enum.KeyCode
-- À gauche de E ; en AZERTY, elle porte un A. Suivre la lettre Q la mettrait sur la touche qui fait marcher à gauche
local SHOP_KEY, SHOP_LETTER = Keys.at("Q")
-- L'appui qui ouvre la boîte ne compte pas pour la première réplique
local DEAF_SECONDS = 0.2
-- Bord droit des boutons du haut de la boîte, et place que prend un nom, en unités
local EDGE, NAME = 18, 110
-- Après l'avoir fermée, l'invite « Talk » attend : le même appui ne la rouvre pas
local REST_SECONDS = 0.5
-- Temps que la boîte passe à couvrir celui qui parle avant de changer de côté
local HIDE_SECONDS = 0.4

local gui: ScreenGui, scale: UIScale, box: TextButton
local portrait: ImageLabel, name: TextLabel, words: TextLabel, nextKey: TextLabel
local accept: TextButton, acceptText: TextLabel, acceptScale: UIScale
-- Ce qu'on peut faire d'autre (Dialogue.extras) : [nom] = { button, key }
local extras: { [string]: any } = {}
local onExtra: any = nil
local context: InputContext
local send: any = nil
local talk: any = nil
-- Dernière avancée connue (voir Dialogue), pour les appuis entre deux images
local known: any = nil
local clock, openedAt, closedAt, hiddenFor = 0, 0, -10, 0
local isTop = false

-- Cette méthode permet de savoir si une conversation est en cours.
function DialogueView.isOpen(): boolean
	return talk ~= nil
end

-- Cette méthode permet de savoir si l'on peut à nouveau parler à quelqu'un.
function DialogueView.isFree(): boolean
	return talk == nil and clock - closedAt > REST_SECONDS
end

-- Cette méthode permet de connaître celui qui parle, et le carnet de quêtes du joueur quand ils ont commencé ; nil si personne.
function DialogueView.speaker(): (string?, any)
	if talk then
		return talk.npc, talk.firstBook
	end
	return nil, nil
end

-- Cette méthode permet de répondre à un appui sur la boîte, son bouton ou la touche.
local function press()
	if talk and clock - openedAt > DEAF_SECONDS then
		if Dialogue.canAccept(talk) and not talk.waiting then
			Audio.play("coin", 0.7)
		end
		Dialogue.press(talk, known)
	end
end

-- Cette méthode permet de choisir une autre issue que la suite du dialogue : il se ferme, et `onExtra` s'en charge.
local function choose(id: string)
	if talk and not talk.waiting and clock - openedAt > DEAF_SECONDS and Dialogue.extras(talk, known)[id] then
		Audio.play("coin", 0.7)
		DialogueView.close()
		onExtra(id)
	end
end

-- Cette méthode permet de fabriquer un petit bouton à cheval sur le bord du haut, avec sa touche ; `right` : son bord droit, depuis celui de la boîte.
local function newExtra(id: string, label: string, letter: string, right: number, wide: number, color: Color3)
	local button = new("TextButton", {
		Name = id,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -right, 0, -14),
		Size = UDim2.fromOffset(wide, 50),
		BackgroundColor3 = color,
		AutoButtonColor = false,
		Selectable = false,
		Text = "",
		Visible = false,
		ZIndex = 6,
	}, box)
	felt(button, 16, 4)
	text({ Size = UDim2.fromScale(1, 1), Text = label, TextSize = 24, ZIndex = 7 }, button, true)
	local key = text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(30, 26),
		BackgroundTransparency = 0,
		BackgroundColor3 = ModelKit.PAPER,
		Text = letter,
		TextSize = 18,
		ZIndex = 8,
	}, button)
	felt(key, 7, 2)
	button.Activated:Connect(function()
		choose(id)
	end)
	extras[id] = { button = button, key = key, letter = letter }
end

-- Cette méthode permet de déclarer les touches de la conversation. Celles du pinceau n'y sont pas : gardées ici, leur relâchement se
-- perdrait et l'appui suivant serait avalé. C'est `canPaint` (init.client) qui arrête le pinceau.
local function buildInputs()
	context = new("InputContext", { Name = "Dialogue", Priority = 2500, Sink = true, Enabled = false })
	local action = new("InputAction", { Name = "Next", Type = Enum.InputActionType.Bool }, context)
	for _, key in { Key.E, Key.ButtonX } do
		new("InputBinding", { Name = key.Name, KeyCode = key }, action)
	end
	action.Pressed:Connect(press)
	for id, keys in { shop = { SHOP_KEY, Key.ButtonY }, drop = { Key.R, Key.ButtonB } } do
		local extra = new("InputAction", { Name = id, Type = Enum.InputActionType.Bool }, context)
		for _, key in keys do
			new("InputBinding", { Name = key.Name, KeyCode = key }, extra)
		end
		extra.Pressed:Connect(function()
			choose(id)
		end)
	end
	context.Parent = ReplicatedStorage
end

-- Cette méthode permet de construire la boîte, cachée, lorsque le client démarre ; `onOrder` : envoie au serveur « accept » ou « finish »
-- et le nom de la quête ; `onOther` : reçoit le bouton choisi à la place, "shop" ou "drop" (Dialogue.extras), la boîte déjà fermée.
function DialogueView.start(onOrder: (order: string, questId: string) -> (), onOther: ((name: string) -> ())?)
	send, onExtra = onOrder, onOther
	gui = new("ScreenGui", {
		Name = "Dialogue",
		ResetOnSpawn = false,
		DisplayOrder = 5,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
		Enabled = false,
	})
	-- Toute la boîte se touche : au doigt, pas besoin de viser
	box = new("TextButton", {
		Name = "Box",
		BackgroundColor3 = ModelKit.PAPER,
		AutoButtonColor = false,
		Selectable = false,
		Text = "",
	}, gui)
	scale = new("UIScale", {}, box)
	felt(box, 22, 5)
	box.Activated:Connect(press)

	local side = DialogueLayout.PORTRAIT
	local frame = new("Frame", {
		Position = UDim2.fromOffset(14, -16),
		Size = UDim2.fromOffset(side, side),
		BackgroundColor3 = ModelKit.PAGE,
		Rotation = -2,
		ZIndex = 2,
	}, box)
	felt(frame, 18, 4)
	portrait = Paper.image(frame, "", 3)
	portrait.ScaleType = Enum.ScaleType.Fit
	portrait.AnchorPoint = Vector2.new(0.5, 0.5)

	name = text({
		Name = "Who",
		Position = UDim2.fromOffset(side + 28, -20),
		Size = UDim2.fromOffset(0, 38),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 0,
		BackgroundColor3 = ModelKit.GOLD,
		Rotation = -1,
		TextSize = 25,
		ZIndex = 4,
	}, box)
	felt(name, 12, 4)
	new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, name)

	words = text({
		Position = UDim2.fromOffset(side + 30, 24),
		Size = UDim2.new(1, -side - 30 - 22, 1, -24 - 16),
		TextScaled = true,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 3,
	}, box)
	new("UITextSizeConstraint", { MaxTextSize = 27, MinTextSize = 16 }, words)

	nextKey = text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -30, 1, -4),
		Size = UDim2.fromOffset(38, 32),
		BackgroundTransparency = 0,
		BackgroundColor3 = ModelKit.PAPER,
		TextSize = 21,
		ZIndex = 8,
	}, box)
	felt(nextKey, 9, 3)

	-- À cheval sur le bord du haut, à droite : ni sur les mots, ni sous le pouce du saut
	accept = new("TextButton", {
		Name = "Accept",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -18, 0, -14),
		BackgroundColor3 = GREEN,
		AutoButtonColor = false,
		Selectable = false,
		Text = "",
		Visible = false,
		ZIndex = 6,
	}, box)
	felt(accept, 18, 4)
	acceptScale = new("UIScale", {}, accept)
	acceptText = text({ Size = UDim2.fromScale(1, 1), TextSize = 29, ZIndex = 7 }, accept, true)
	accept.Activated:Connect(press)
	newExtra("shop", "Show me", SHOP_LETTER, EDGE, 140, ModelKit.GOLD)
	newExtra("drop", "Another one", "R", EDGE, 180, Color3.fromRGB(255, 150, 110))

	buildInputs()
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

-- Cette méthode permet de fermer la boîte, où qu'en soit la conversation : rien n'est perdu, le serveur a déjà payé ou n'a rien accepté.
function DialogueView.close()
	if talk then
		talk, closedAt = nil, clock
		gui.Enabled, context.Enabled = false, false
	end
end

-- Cette méthode permet de commencer à parler à `npc` ; `view` : son carnet de quêtes (QuestBook), `visit` : combien de fois il lui a parlé.
function DialogueView.open(npc: string, view, visit: number)
	known = view
	talk = Dialogue.open(npc, view, visit)
	talk.firstBook = view
	openedAt, hiddenFor, isTop = clock, 0, false
	name.Text = Layout.CHARACTERS[npc].name
	gui.Enabled, context.Enabled = true, true
end

-- Cette méthode permet de ranger la boîte selon l'écran et la place de celui qui parle (`body` : son rectangle à l'écran, nil hors de vue ;
-- `roof` : bas des jauges, comme lui depuis le haut de l'écran).
local function place(dt: number, body, roof: number)
	local screen = workspace.CurrentCamera.ViewportSize
	local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local fit = DialogueLayout.fit(screen.X, screen.Y, isTouch)
	if body then
		local wanted = DialogueLayout.isTop(isTop, body, fit, screen.X, screen.Y, roof)
		hiddenFor = if wanted ~= isTop then hiddenFor + dt else 0
		-- Dès la première image, sans attendre : elle n'a encore rien montré ailleurs
		if hiddenFor > HIDE_SECONDS or (wanted ~= isTop and clock - openedAt < 0.05) then
			isTop, hiddenFor = wanted, 0
		end
	end
	-- Elle arrive en glissant de son bord
	local slide = 1 - math.min((clock - openedAt) / 0.16, 1)
	local away = slide * slide * 60
	scale.Scale = fit.scale
	box.AnchorPoint = Vector2.new(0.5, if isTop then 0 else 1)
	box.Size = UDim2.fromOffset(fit.width / fit.scale, DialogueLayout.TALL)
	-- `roof` part du haut de l'écran, la boîte du bas du bandeau de Roblox
	local inset = roof - GuiService:GetGuiInset().Y
	box.Position = if isTop
		then UDim2.new(0.5, 0, 0, math.max(inset, 0) + fit.margin + DialogueLayout.OVER * fit.scale - away)
		else UDim2.new(0.5, 0, 1, away - fit.margin)
	accept.Size = UDim2.fromOffset(212, DialogueLayout.thumb(56, fit.scale))
	for id, extra in extras do
		extra.button.Size = UDim2.fromOffset(extra.button.Size.X.Offset, DialogueLayout.thumb(50, fit.scale))
		extra.key.Visible = not isTouch
		local isPad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
		extra.key.Text = if not isPad then extra.letter elseif id == "shop" then "Y" else "B"
	end
	nextKey.Text = if isTouch
		then "TAP"
		elseif UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then "X"
		else "E"
	nextKey.Size = UDim2.fromOffset(if isTouch then 56 else 38, 32)
end

-- Cette méthode permet d'afficher la conversation à chaque image. `view` : le carnet de quêtes du joueur, `face` : image et cadre du portrait
-- (Cast.face), `body` et `roof` : voir `place`, `isNear` : le joueur est resté à portée ; sinon la boîte se ferme.
function DialogueView.step(dt: number, view, isNear: boolean, face, body, roof: number)
	clock += dt
	if not talk then
		return
	elseif not isNear then
		DialogueView.close()
		return
	end
	known = view
	local order, questId = Dialogue.step(talk, dt, view)
	if order then
		send(order, questId)
	end
	if talk.isOver then
		DialogueView.close()
		return
	end
	place(dt, body, roof)
	words.Text = talk.lines[talk.at]
	local isWritten = Dialogue.isWritten(talk)
	words.MaxVisibleGraphemes = if isWritten then -1 else math.floor(talk.typed)
	if face then
		if portrait.Name ~= face.image then
			Paper.setImage(portrait, face.image)
		end
		portrait.ImageRectOffset = Vector2.new(face.rect[1], face.rect[2])
		portrait.ImageRectSize = Vector2.new(face.rect[3], face.rect[4])
	end
	-- Il s'agite tant qu'il parle
	local chat = if isWritten then 0 else math.abs(math.sin(clock * 16))
	portrait.Size = UDim2.fromScale(0.92 + 0.03 * chat, 0.92 - 0.04 * chat)
	portrait.Position = UDim2.fromScale(0.5, 0.52 - 0.03 * chat)
	portrait.Rotation = if isWritten then 0 else 3 * math.sin(clock * 9)

	local canAccept = Dialogue.canAccept(talk)
	accept.Visible = canAccept
	if canAccept then
		acceptText.Text = talk.button
		acceptScale.Scale = if talk.waiting then 0.94 else 1 + 0.035 * math.sin(clock * 7)
	end
	local others = Dialogue.extras(talk, view)
	for id, extra in extras do
		extra.button.Visible = others[id] and not talk.waiting
	end
	-- Son étal se range à côté de l'autre bouton, ou prend sa place ; sur un petit téléphone, les deux ne laissent plus celle du nom
	local beside = if canAccept then 212 elseif others.drop then 180 else 0
	local right = EDGE + (if beside > 0 then beside + 14 else 0)
	extras.shop.button.Position = UDim2.new(1, -right, 0, -14)
	local free = box.Size.X.Offset - right - extras.shop.button.Size.X.Offset
	name.Visible = not others.shop or free > name.Position.X.Offset + NAME
	nextKey.Visible = isWritten and not talk.waiting
	-- La touche se pose sur ce qu'elle fait : la suite, ou l'accord
	nextKey.Position = if canAccept
		then UDim2.new(1, -24, 0, 12)
		else UDim2.new(1, -30, 1, -4 + 3 * math.sin(clock * 7))
end

return DialogueView
