-- Ce qui invite à parler à un personnage : le seul signe au-dessus de lui (« ! » une quête à donner, « ? » une quête à rendre, Dialogue.sign)
-- et, à sa portée, l'invite « Talk » avec la touche de l'appareil. Une quête acceptée et en cours ne montre rien. Le signe ne se voit que de près, en
-- fondu : l'onglet des quêtes dit déjà où aller. Seule exception, la toute première rencontre (Story.isFirstMeeting), qui se voit de la première page.
-- Dessinés à l'écran et non dans le monde : ni le décor, ni les jauges ne les coupent, et ils ne restent jamais au bord sans lui.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local NearTag = require(script.Parent:WaitForChild("NearTag"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local TalkView = {}

local MARKS = { offer = "!", ready = "?" }
-- Hauteur du signe : en studs, et bornes en part de la hauteur de l'écran
local STUDS, LEAST, MOST = 3, 0.05, 0.1
-- Distance au joueur (studs) jusqu'où il se voit en entier, puis où il ne se voit plus ; pour la première rencontre : toute la première page
local NEAR, FAR = 38, 48
local FIRST_NEAR, FIRST_FAR = 200, 215
-- Hauteur de l'invite, en part de celle de l'écran, et bornes en pixels : un pouce d'enfant la touche
local PILL, PILL_LEAST, PILL_MOST = 0.07, 46, 64

local gui: ScreenGui
local clock = 0

-- Cette méthode permet de préparer l'écran où se dessinent signes et invites, sous le reste de l'interface.
function TalkView.start()
	gui = Ui.new("ScreenGui", {
		Name = "Talk",
		ResetOnSpawn = false,
		DisplayOrder = -1,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		-- Mêmes pixels que WorldToViewportPoint : bandeau de Roblox compris, encoche du téléphone exclue
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
end

-- Cette méthode permet de dessiner une lettre d'autocollant : or, cernée au feutre, sur un bord de papier.
local function newMark()
	local frame =
		Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Visible = false }, gui)
	local labels = {}
	for layer, color in { ModelKit.PAPER, ModelKit.INK } do
		local label = Ui.new("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Font = Enum.Font.LuckiestGuy,
			TextColor3 = ModelKit.GOLD,
			Text = "",
			ZIndex = layer,
		}, frame)
		labels[layer] = { label = label, stroke = Ui.new("UIStroke", { Color = color }, label) }
	end
	return { frame = frame, labels = labels, isBeside = false, shown = nil, since = 0, faded = 0 }
end

-- Cette méthode permet de dessiner l'invite : un bout de papier, la touche dans un carré, et le mot.
local function newPill(prompt: ProximityPrompt)
	local pill = Ui.new("TextButton", {
		Name = "Talk",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = ModelKit.PAPER,
		AutoButtonColor = false,
		Selectable = false,
		Text = "",
		Visible = false,
	}, gui)
	Ui.felt(pill, 14, 4)
	local key = Ui.text({ BackgroundTransparency = 0, BackgroundColor3 = ModelKit.GOLD, ZIndex = 2 }, pill)
	Ui.felt(key, 9, 3)
	local word = Ui.text({ Text = "Talk", ZIndex = 2 }, pill)
	pill.Activated:Connect(function()
		prompt:InputHoldBegin()
		prompt:InputHoldEnd()
	end)
	return { button = pill, key = key, word = word }
end

-- Cette méthode permet d'équiper un personnage de son signe et de son invite ; `onTalk` est appelée quand le joueur s'en sert.
function TalkView.new(onTalk: () -> ())
	local handle = Paper.part("TalkPrompt", Vector3.new(1, 1, 1))
	local prompt = Ui.new("ProximityPrompt", {
		Style = Enum.ProximityPromptStyle.Custom,
		ActionText = "Talk",
		-- La portée se décide ailleurs (Story.canTalk), la même que sur le serveur
		MaxActivationDistance = 60,
		RequiresLineOfSight = false,
		KeyboardKeyCode = Enum.KeyCode.E,
		GamepadKeyCode = Enum.KeyCode.ButtonX,
		Enabled = false,
	}, handle)
	handle.Parent = workspace
	local view =
		{ handle = handle, prompt = prompt, mark = newMark(), pill = newPill(prompt), isShown = false, side = -1 }
	prompt.PromptShown:Connect(function(input: Enum.ProximityPromptInputType)
		view.isShown = true
		view.pill.key.Text = if input == Enum.ProximityPromptInputType.Touch
			then "..."
			elseif input == Enum.ProximityPromptInputType.Gamepad then "X"
			else "E"
	end)
	prompt.PromptHidden:Connect(function()
		view.isShown = false
	end)
	prompt.Triggered:Connect(onTalk)
	return view
end

-- Cette méthode permet de savoir combien un signe se voit, de 0 à 1, pour un joueur en `from` ; `isFirst` : c'est la première rencontre.
function TalkView.opacity(from: Vector3?, at: Vector3, isFirst: boolean): number
	if not from then
		return 0
	end
	local gap = math.sqrt((from.X - at.X) ^ 2 + (from.Z - at.Z) ^ 2)
	return NearTag.opacity(gap, if isFirst then FIRST_NEAR else NEAR, if isFirst then FIRST_FAR else FAR)
end

-- Cette méthode permet de pâlir un signe, par vingtièmes : un pas de plus ne repeint pas tout.
local function fade(mark, opacity: number)
	local shown = math.round(opacity * 20) / 20
	if mark.faded ~= shown then
		mark.faded = shown
		for _, item in mark.labels do
			item.label.TextTransparency, item.stroke.Transparency = 1 - shown, 1 - shown
		end
	end
end

-- Cette méthode permet de poser le signe au-dessus de la tête (`top`), ou à côté quand les jauges (`roof`) prennent la place.
local function placeMark(view, sign: string?, top: Vector3, width: number, roof: number, opacity: number)
	local mark = view.mark
	local camera = workspace.CurrentCamera
	if mark.shown ~= sign then
		mark.shown, mark.since = sign, clock
	end
	local seen = camera:WorldToViewportPoint(top)
	fade(mark, opacity)
	local isVisible = sign ~= nil and seen.Z > 0 and mark.faded > 0
	mark.frame.Visible = isVisible
	if not isVisible then
		return
	end
	local screen = camera.ViewportSize.Y
	local stud = screen / (2 * math.tan(math.rad(camera.FieldOfView) / 2) * seen.Z)
	local tall = math.clamp(stud * STUDS, screen * LEAST, screen * MOST)
	local x, y = seen.X, seen.Y - tall * 0.62
	-- Il ne quitte le côté qu'une fois la place bien libre au-dessus : Sket roule, et sa tête monte et descend
	local spare = y - tall * 0.6 - roof
	mark.isBeside = spare < (if mark.isBeside then tall * 0.35 else 0)
	if mark.isBeside then
		x += stud * width * 0.4 + tall * 0.3
		y = math.max(seen.Y + tall * 0.2, roof + tall * 0.6)
	end
	-- Il grandit en apparaissant, puis ne bouge plus : il indique, il n'appelle pas
	local size = tall * math.min((clock - mark.since) / 0.18, 1)
	mark.frame.Position = UDim2.fromOffset(x, y)
	mark.frame.Size = UDim2.fromOffset(size, size)
	for layer, item in mark.labels do
		item.label.Text = MARKS[sign :: string]
		item.label.TextSize = math.round(size)
		item.stroke.Thickness = math.max(tall * (if layer == 1 then 0.17 else 0.085), 2)
	end
end

-- Cette méthode permet de poser l'invite à côté de lui, à l'opposé du joueur (`from`) pour ne pas le couvrir, toujours dans l'écran.
local function placePill(view, top: Vector3, foot: Vector3, width: number, from: Vector3?)
	local pill = view.pill
	local camera = workspace.CurrentCamera
	local seen = camera:WorldToViewportPoint(foot:Lerp(top, 0.4))
	local isVisible = view.isShown and seen.Z > 0
	pill.button.Visible = isVisible
	if not isVisible then
		return
	end
	local screen = camera.ViewportSize
	local tall = math.clamp(math.round(screen.Y * PILL), PILL_LEAST, PILL_MOST)
	local wide, chip = tall * 2.5, tall * 0.64
	local half = screen.Y / (4 * math.tan(math.rad(camera.FieldOfView) / 2) * seen.Z) * width
	-- Elle ne change de côté que si le joueur passe nettement de l'autre
	local gap = if from then camera:WorldToViewportPoint(from).X - seen.X else 0
	if math.abs(gap) > half * 0.5 then
		view.side = if gap > 0 then -1 else 1
	end
	local x = seen.X + view.side * (half + wide / 2 + 4)
	pill.button.Size = UDim2.fromOffset(wide, tall)
	pill.button.Position = UDim2.fromOffset(
		math.clamp(x, wide / 2 + 8, math.max(screen.X - wide / 2 - 8, wide / 2 + 8)),
		math.clamp(seen.Y, tall, screen.Y - tall)
	)
	pill.key.Position, pill.key.Size = UDim2.fromOffset(tall * 0.18, tall * 0.18), UDim2.fromOffset(chip, chip)
	pill.key.TextSize = math.round(tall * 0.46)
	pill.word.Position = UDim2.fromOffset(tall * 0.9, 0)
	pill.word.Size = UDim2.fromOffset(wide - tall * 1.05, tall)
	pill.word.TextSize = math.round(tall * 0.5)
end

-- Cette méthode permet de faire taire tous les signes : dessinés à plat, ils passeraient par-dessus l'étagère que le joueur regarde.
function TalkView.hush(isHushed: boolean)
	gui.Enabled = not isHushed
end

-- Cette méthode permet d'avancer l'horloge commune, une fois par image.
function TalkView.tick(dt: number)
	clock += dt
end

-- Cette méthode permet de suivre un personnage à chaque image : `sign` (Dialogue.sign), `canTalk` : à portée et libre de parler, `top` et
-- `foot` : haut de sa tête et ses pieds, `width` : sa largeur en studs, `from` : position du joueur, `roof` : bas des jauges, depuis le
-- haut de l'écran, `isFirst` : première rencontre, son signe se voit de loin.
function TalkView.step(
	view,
	sign: string?,
	canTalk: boolean,
	top: Vector3,
	foot: Vector3,
	width: number,
	from: Vector3?,
	roof: number,
	isFirst: boolean
)
	view.handle.Position = foot + Vector3.new(0, 3, 0)
	if view.prompt.Enabled ~= canTalk then
		view.prompt.Enabled = canTalk
	end
	placeMark(view, sign, top, width, roof, TalkView.opacity(from, foot, isFirst))
	placePill(view, top, foot, width, from)
end

return TalkView
