-- Interface : en haut, dans le bandeau de Roblox, l'encre et les pièces (HudLayout), et la vie dessous quand il en manque (LifeGauge) ; à gauche, trois
-- petits boutons dessinés (carnet, quêtes, boulette offerte s'il y en a une) et celui de la musique, plus petit (MusicView) ; à droite, ce qui agit sur le
-- joueur (BuffView) ; la consigne en bas, et le bouton de peinture au pouce. Le milieu reste libre : aucun texte ne s'y pose.
-- Rien ne bat ni ne réclame : le joueur doit pouvoir jouer sans qu'on lui demande rien.
-- Dessinée en 720 px de haut puis mise à l'échelle, pour rester lisible sur un téléphone.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local ClipArt = require(Shared:WaitForChild("ClipArt"))
local HudLayout = require(Shared:WaitForChild("HudLayout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local QuestLog = require(Shared:WaitForChild("QuestLog"))
local BuffView = require(script.Parent:WaitForChild("BuffView"))
local Format = require(script.Parent:WaitForChild("Format"))
local InkGauge = require(script.Parent:WaitForChild("InkGauge"))
local LifeGauge = require(script.Parent:WaitForChild("LifeGauge"))
local Keys = require(script.Parent:WaitForChild("Keys"))
local MusicView = require(script.Parent:WaitForChild("MusicView"))
local PocketView = require(script.Parent:WaitForChild("PocketView"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local new, felt, text = Ui.new, Ui.felt, Ui.text

local PAPER, GOLD = ModelKit.PAPER, ModelKit.GOLD
-- Côté d'un bouton de gauche, écart entre deux, et leur haut : sous les boutons de Roblox, l'horizon reste libre
local BUTTON, BUTTON_GAP, BUTTONS_TOP = 76, 10, 118
-- Côté du bouton de la musique, et écart avec la rangée du dessus quand la touche du carnet y dépasse ; au doigt, l'écart ordinaire
local MUSIC, MUSIC_GAP = 50, 22
-- Une avancée de quête s'annonce pendant tant de secondes, puis plus rien
local TOAST = 1.1

local player = Players.LocalPlayer
local Hud = {}
local ui: any = {}
local shown = {
	ink = 0,
	coins = 0,
	bump = 0,
	color = ModelKit.PAINTS[1],
	fullShake = 0,
	swell = { ink = 0, coins = 0 },
	-- Avancée connue de chaque quête, pour n'annoncer que ce qui vient d'être gagné
	counts = {} :: { [string]: number },
	toastAt = -10,
}

-- Cette méthode permet de construire la jauge d'encre peinte et le compteur de pièces, sans cadre : le texte cerné se lit sur le monde.
local function buildInk(row: Instance)
	ui.gauge = InkGauge.new(row)
	ui.bar = ui.gauge.frame
	ui.barScale = new("UIScale", {}, ui.bar)
	ui.life = LifeGauge.new(row)

	local coins = new("Frame", { Name = "Coins", Size = UDim2.fromOffset(170, 48), BackgroundTransparency = 1 }, row)
	local coin = Paper.image(coins, "interface/piece", 1)
	coin.Size = UDim2.fromOffset(48, 48)
	ui.coins = text({
		Position = UDim2.fromOffset(54, 0),
		Size = UDim2.new(1, -54, 1, 0),
		TextSize = 34,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, coins, true)
	ui.coinsFrame = coins
	ui.coinsScale = new("UIScale", {}, coins)
end

-- Cette méthode permet de construire la consigne, en bas.
local function buildWords(root: Instance)
	ui.objective = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -26),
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
end

-- Cette méthode permet de construire un petit bouton dessiné de la colonne de gauche : son image seule, et la touche qui fait pareil.
local function drawnButton(root: Instance, name: string, image: string, onPress: () -> ())
	local button = new("ImageButton", {
		Name = name,
		BackgroundTransparency = 1,
		Image = "",
		AutoButtonColor = false,
		Selectable = false,
	}, root)
	local picture = Paper.image(button, image, 2)
	local key = text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, -2),
		Size = UDim2.fromOffset(30, 24),
		BackgroundTransparency = 0,
		BackgroundColor3 = PAPER,
		TextSize = 18,
		ZIndex = 5,
	}, button)
	felt(key, 7, 2)
	button.Activated:Connect(onPress)
	return { button = button, picture = picture, key = key }
end

-- Cette méthode permet de poser une pastille ronde sur le coin d'un bouton : fixe, elle ne bat pas.
local function dot(button: Instance, words: string): TextLabel
	local label = text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -8, 0, 10),
		Size = UDim2.fromOffset(26, 26),
		BackgroundTransparency = 0,
		BackgroundColor3 = ModelKit.PAINTS[1],
		Text = words,
		TextSize = 19,
		Visible = false,
		ZIndex = 6,
	}, button, true)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, label)
	return label
end

-- Cette méthode permet de construire les boutons de gauche : le carnet, les quêtes, et la boulette offerte, qui n'existe que s'il y en a une.
local function buildButtons(root: Instance, on: { [string]: () -> () })
	ui.notebook = drawnButton(root, "NotebookButton", "interface/carnet", on.notebook)
	ui.quests = drawnButton(root, "QuestsButton", "interface/quetes", on.quests)
	ui.questDot = dot(ui.quests.button, "")
	ui.questToast = text({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, 12),
		Size = UDim2.fromOffset(120, 26),
		TextSize = 24,
		Visible = false,
	}, ui.quests.button, true)
	ui.gift = drawnButton(root, "GiftButton", "boulettes/boulette_scotchee", on.gift)
	-- La boulette n'occupe que le bas de son image
	ui.gift.picture.AnchorPoint = Vector2.new(0.5, 0.5)
	ui.gift.picture.Size, ui.gift.picture.Position = UDim2.fromScale(1.7, 1.7), UDim2.fromScale(0.5, 0.12)
	ui.giftCount = dot(ui.gift.button, "")
	-- La poche n'existe qu'avec un objet dedans ; avant la boulette, qui va et vient
	ui.pocket = drawnButton(root, "PocketButton", ClipArt.stencil, on.pocket)
	ui.pocketCount = dot(ui.pocket.button, "")
	ui.pocket.button.Visible = false
	ui.buttons = { ui.notebook, ui.quests, ui.pocket, ui.gift }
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

-- Cette méthode permet de construire le bouton de peinture au pouce (tactile).
local function buildPaint(root: Instance)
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
end

-- Cette méthode permet de ranger l'encre et les pièces dans la place que Roblox laisse libre en haut de l'écran, ou juste dessous s'il n'y en a pas.
local function layoutBand(scale: number)
	local free = GuiService.TopbarInset
	local band =
		HudLayout.band({ x = free.Min.X, width = free.Width, height = free.Height }, ui.screen.AbsoluteSize.X, scale)
	ui.band.Parent = if band.isBelow then ui.screen else ui.topbar
	-- La jauge garde ses proportions : c'est sa largeur qui fixe l'échelle de la ligne
	local size = band.ink.width / HudLayout.INK_WIDE
	ui.bandScale.Scale = size
	ui.band.Position = UDim2.fromOffset(0, band.top)
	ui.bar.Position = UDim2.fromOffset(band.ink.x / size, 0)
	LifeGauge.place(ui.life, band.ink.x / size)
	ui.coinsFrame.Position = UDim2.fromOffset(band.coins.x / size, HudLayout.INK_TOP + HudLayout.INK_BODY / 2 - 24)
	ui.coinsFrame.Size = UDim2.fromOffset(band.coins.width / size, 48)
	-- Sous une ligne descendue, le reste descend aussi
	ui.root.Position = UDim2.fromOffset(0, if band.isBelow then band.tall + 8 else 0)
end

-- Cette méthode permet d'adapter taille et commandes affichées lorsque l'écran ou l'appareil de jeu change.
local function layout(scale: UIScale)
	local viewport = workspace.CurrentCamera.ViewportSize
	scale.Scale = math.clamp(math.min(viewport.Y / 720, viewport.X / 1060), 0.58, 1.25)
	layoutBand(scale.Scale)
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	ui.isTouch = touch
	-- Le bouton de saut de Roblox occupe le coin : 70 px sur petit écran, 120 sinon
	local small = math.min(viewport.X, viewport.Y) <= 500
	ui.paint.Position = if small
		then UDim2.new(1, -112 / scale.Scale, 1, -22 / scale.Scale)
		else UDim2.new(1, -186 / scale.Scale, 1, -80 / scale.Scale)
	-- Trois petits boutons alignés, assez gros pour un pouce sur le plus petit écran
	local side = HudLayout.thumb(BUTTON, scale.Scale)
	for index, entry in ui.buttons do
		entry.button.Size = UDim2.fromOffset(side, side)
		entry.button.Position = UDim2.fromOffset(12 + (index - 1) * (side + BUTTON_GAP), BUTTONS_TOP)
		entry.key.Visible = not touch
	end
	local isPad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	ui.notebook.key.Text = if isPad then "Y" else "N"
	ui.quests.key.Text = if isPad then "←" else "J"
	ui.gift.key.Text = if isPad then "↑" else "G"
	-- Au clavier, 1, 2 et 3 s'en servent directement
	ui.pocket.key.Text = if isPad then "L1" else "1-3"
	-- Sous son bouton : à gauche, celui de la musique reste découvert. Au doigt, à côté : dessous, un petit téléphone coupait la dernière ligne
	local pocketX = ui.pocket.button.Position.X.Offset
	PocketView.layout(
		if touch then pocketX + side + BUTTON_GAP else pocketX,
		if touch then BUTTONS_TOP else BUTTONS_TOP + side + 22
	)
	local lesser = HudLayout.thumb(MUSIC, scale.Scale)
	local _, musicKey = Keys.of("M")
	MusicView.layout(
		12 + (side - lesser) / 2,
		BUTTONS_TOP + side + (if touch then BUTTON_GAP else MUSIC_GAP),
		lesser,
		if touch then nil elseif isPad then "↓" else musicKey
	)
end

-- Cette méthode permet d'afficher l'interface lorsque le client démarre ; `on` : notebook, quests, gift, pocket, les fonctions de ses
-- boutons, et use, qui reçoit l'objet de poche choisi ; `saveMusic` : garde le choix de la musique. Renvoie le bouton tactile du pinceau.
function Hud.start(on: { [string]: (...any) -> () }, saveMusic: (boolean) -> ()): GuiButton
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	-- Le pinceau est toujours en main : rien à ranger
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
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
	buildInk(ui.band)
	local scaled = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
	ui.root = scaled
	local scale = new("UIScale", {}, scaled)
	buildWords(scaled)
	buildLoading(scaled)
	buildPaint(scaled)
	buildButtons(scaled, on)
	BuffView.start(scaled)
	PocketView.start(scaled, on.use)
	MusicView.start(scaled, saveMusic)

	-- Cette méthode permet de garder le cadre à la taille de l'écran malgré son échelle.
	local function relayout()
		layout(scale)
		scaled.Size = UDim2.new(1 / scale.Scale, 0, 1 / scale.Scale, -scaled.Position.Y.Offset / scale.Scale)
		BuffView.layout(gui.AbsoluteSize.X / scale.Scale, scale.Scale)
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

-- Cette méthode permet de connaître le bas de la traînée d'encre à l'écran, ou de celle de la vie si on la voit, sans la marge vide de son image.
local function inkBottom(): number
	local frame = if ui.life.frame.Visible then ui.life.frame else ui.bar
	local body = (HudLayout.INK_TOP + HudLayout.INK_BODY) / HudLayout.INK_TALL
	return frame.AbsolutePosition.Y + frame.AbsoluteSize.Y * body
end

-- Cette méthode permet de connaître le bas de ce qui occupe le haut et le milieu de l'écran (la jauge), en pixels sous le bandeau de Roblox,
-- lorsqu'une étiquette du monde ne doit pas se cacher derrière.
function Hud.bottom(): number
	return math.max(inkBottom(), 0)
end

-- Cette méthode permet de connaître la même limite depuis le haut de l'écran, bandeau compris.
function Hud.top(): number
	return inkBottom() + GuiService:GetGuiInset().Y
end

-- Cette méthode permet de connaître le milieu de l'encre ("ink") ou des pièces ("coins"), en pixels depuis le coin de l'écran, lorsqu'un
-- effet du monde y entre ou en sort.
function Hud.spot(name: string): Vector2
	if name == "ink" then
		return ui.bar.AbsolutePosition + ui.bar.AbsoluteSize / 2 + GuiService:GetGuiInset()
	end
	return ui.coinsFrame.AbsolutePosition + ui.coinsFrame.AbsoluteSize / 2 + GuiService:GetGuiInset()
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

-- Cette méthode permet de secouer la jauge un tiers de seconde lorsque de l'encre est perdue parce que les bocaux sont pleins.
function Hud.shakeFull()
	shown.fullShake = 0.3
end

-- Cette méthode permet de lire un attribut du joueur, pour ses effets.
local function readAttribute(name: string): any
	return player:GetAttribute(name)
end

-- Cette méthode permet de faire défiler un compteur vers sa vraie valeur lorsqu'elle change.
local function chase(value: number, goal: number, dt: number): number
	local gap = goal - value
	if math.abs(gap) < 1 then
		return goal
	end
	return value + gap * math.min(dt * 12, 1)
end

-- Cette méthode permet de tenir le bouton des quêtes à jour : une pastille fixe s'il y en a une à rendre, et l'avancée qui vient d'être
-- gagnée, écrite en petit une seconde. `quests` : celles que le joueur a acceptées (voir QuestLog.entries).
local function stepQuests(quests)
	ui.questDot.Visible = QuestLog.hasReady(quests)
	local known = {}
	for _, item in quests do
		local id, count = item.quest.id, item.count or 0
		local before = shown.counts[id]
		if before and count > before and not item.isReady then
			shown.toastAt = os.clock()
			ui.questToast.Text = `{count} / {item.quest.goal.count or 1}`
		end
		known[id] = count
	end
	shown.counts = known
	local age = os.clock() - shown.toastAt
	ui.questToast.Visible = age < TOAST
	if age < TOAST then
		-- Elle s'efface sur son dernier tiers
		local fade = math.clamp((age - TOAST * 0.66) / (TOAST * 0.34), 0, 1)
		ui.questToast.TextTransparency = fade
		local stroke = ui.questToast:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Transparency = fade
		end
	end
end

-- Cette méthode permet de rafraîchir l'interface à chaque image ; `view` : objective, painting, loading (secondes d'attente de la sauvegarde, ou nil),
-- quests (quêtes acceptées : quest, count, isReady), album, isOpening (une boulette s'ouvre : le bas de l'écran lui laisse la place), isReading (un panneau
-- est ouvert : il a ses propres consignes).
function Hud.step(dt: number, view)
	-- Un chargement court ne montre rien : le message clignoterait
	ui.loading.Visible = view.loading ~= nil and view.loading > 1
	if ui.loading.Visible then
		ui.loadingText.Text = "Loading your save" .. string.rep(".", math.floor(view.loading * 2) % 4)
	end
	stepQuests(view.quests)
	local gifts = view.album.gifts
	-- Un panneau ouvert prend leur place : les boutons de gauche lui laissent l'écran
	ui.notebook.button.Visible, ui.quests.button.Visible = not view.isReading, not view.isReading
	ui.gift.button.Visible = gifts > 0 and not view.isReading
	ui.giftCount.Visible = gifts > 1
	ui.giftCount.Text = tostring(gifts)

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
	InkGauge.set(
		ui.gauge,
		shown.ink / capacity,
		shown.color,
		full,
		`{Format.number(if full then capacity else shown.ink)} / {Format.number(capacity)}`
	)
	for name, value in shown.swell do
		shown.swell[name] = math.max(0, value - dt * 2.6)
	end
	-- Un ressort quand de l'encre arrive : elle gonfle, dépasse, puis revient. Refusée faute de place, elle tressaute un instant
	local gulp = shown.swell.ink
	ui.barScale.Scale = 1 + 0.08 * gulp * math.abs(math.sin(gulp * 12))
	local jolt = if shown.fullShake > 0 then math.sin(os.clock() * 60) * 3 else 0
	ui.bar.Position = UDim2.fromOffset(ui.bar.Position.X.Offset, jolt)
	ui.coins.Text = Format.number(shown.coins)
	ui.coinsScale.Scale = 1 + shown.bump * 0.08 + 0.2 * shown.swell.coins ^ 2

	ui.objective.Visible = view.objective ~= "" and not view.isOpening and not view.isReading
	ui.objectiveText.Text = view.objective
	ui.paint.Visible = ui.isTouch and not view.isReading
	ui.paint.BackgroundColor3 = if view.painting then GOLD else PAPER
	ui.paintText.Text = if view.painting then "PAINTING" else "PAINT"
	ui.paintDot.BackgroundColor3 = shown.color

	LifeGauge.set(ui.life, player:GetAttribute("Health") or Balance.health.most, Balance.health.most, dt)
	BuffView.step(dt, readAttribute, view.isReading or view.isOpening)
	local pocket = PocketView.step(readAttribute, view.isReading or view.isOpening)
	ui.pocket.button.Visible = pocket > 0 and not view.isReading
	ui.pocketCount.Visible, ui.pocketCount.Text = pocket > 0, tostring(pocket)
	MusicView.step(dt, view.isReading)
end

return Hud
