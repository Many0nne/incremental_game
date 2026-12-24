-- La poche à l'écran : un bouton à côté du carnet, qui n'existe qu'avec un objet dedans (Hud), et la liste qu'il ouvre dessous : l'image de chacun, ce qu'il
-- fait en une phrase, combien il en reste. Toucher un objet s'en sert ; au clavier, 1, 2 et 3 s'en servent sans rien ouvrir. Le monde reste visible et
-- jouable : ce n'est pas un panneau. Ne décide de rien : le serveur répond par l'événement "pocket" (server/Pocket).
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Pocket = require(Shared:WaitForChild("Pocket"))
local Audio = require(script.Parent:WaitForChild("Audio"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local PocketView = { isOpen = false }

local PAPER, SOFT = ModelKit.PAPER, Color3.fromRGB(110, 100, 145)
-- Une ligne, en unités de l'interface : assez haute pour un pouce sur un petit téléphone
local WIDE, TALL, GAP, PAD = 400, 82, 8, 12
local SPENT = 0.55

local tray: Frame
local rows: { any } = {}
local onUse: any = nil
local shownKey = ""
local total = 0

-- Cette méthode permet de se servir d'un objet, d'un appui ou d'une touche ; la liste se referme.
function PocketView.use(id: string)
	if total > 0 then
		PocketView.close()
		onUse(id)
	end
end

-- Cette méthode permet de fabriquer la ligne d'un objet : image, nom, phrase, compte et touche.
local function newRow(index: number, item)
	local button = Ui.new("TextButton", {
		Name = item.id,
		Position = UDim2.fromOffset(PAD, PAD + (index - 1) * (TALL + GAP)),
		Size = UDim2.fromOffset(WIDE - PAD * 2, TALL),
		BackgroundColor3 = PAPER,
		AutoButtonColor = false,
		Text = "",
		SelectionOrder = index,
		ZIndex = 12,
	}, tray)
	Ui.felt(button, 14, 3)
	local icon = Paper.image(button, item.image, 13)
	icon.Position, icon.Size = UDim2.fromOffset(8, 7), UDim2.fromOffset(TALL - 14, TALL - 14)
	icon.ScaleType = Enum.ScaleType.Fit
	Ui.text({
		Position = UDim2.fromOffset(TALL + 4, 6),
		Size = UDim2.new(1, -TALL - 70, 0, 26),
		Text = item.name,
		TextSize = 24,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 13,
	}, button)
	local words = Ui.text({
		Position = UDim2.fromOffset(TALL + 4, 32),
		Size = UDim2.new(1, -TALL - 14, 0, 44),
		Text = item.words,
		TextColor3 = SOFT,
		TextSize = 19,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 13,
	}, button)
	local count = Ui.text({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 4),
		Size = UDim2.fromOffset(52, 30),
		TextSize = 26,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 13,
	}, button)
	local key = Ui.text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(26, 26),
		BackgroundTransparency = 0,
		BackgroundColor3 = PAPER,
		Text = tostring(index),
		TextSize = 18,
		ZIndex = 14,
	}, button)
	Ui.felt(key, 7, 2)
	button.Activated:Connect(function()
		PocketView.use(item.id)
	end)
	return { id = item.id, button = button, icon = icon, words = words, sentence = item.words, count = count, key = key }
end

-- Cette méthode permet de construire la liste, fermée, dans l'interface (`root`, déjà à l'échelle) ; `use` envoie la demande au serveur.
function PocketView.start(root: Instance, use: (id: string) -> ())
	onUse = use
	tray = Ui.new("Frame", {
		Name = "Pocket",
		Size = UDim2.fromOffset(WIDE, PAD * 2 + #Pocket.LIST * (TALL + GAP) - GAP),
		BackgroundColor3 = ModelKit.PAGE,
		Visible = false,
		ZIndex = 11,
	}, root)
	Ui.felt(tray, 18, 4)
	for index, item in Pocket.LIST do
		rows[index] = newRow(index, item)
	end
end

-- Cette méthode permet de poser la liste près de son bouton lorsque l'écran change ; `x`, `y` : son coin, en unités.
function PocketView.layout(x: number, y: number)
	tray.Position = UDim2.fromOffset(x, y)
	shownKey = ""
end

-- Cette méthode permet de refermer la liste.
function PocketView.close()
	if not PocketView.isOpen then
		return
	end
	PocketView.isOpen, tray.Visible = false, false
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(tray) then
		GuiService.SelectedObject = nil
	end
end

-- Cette méthode permet d'ouvrir ou de refermer la liste d'un appui sur le bouton ; vide, il n'y a rien à ouvrir.
function PocketView.toggle()
	if PocketView.isOpen then
		PocketView.close()
	elseif total > 0 then
		PocketView.isOpen, tray.Visible = true, true
		Audio.play("page", 1.5)
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = rows[1].button
		end
	end
end

-- Cette méthode permet de tenir la liste à jour ; `get` lit un attribut du joueur, `isHidden` : un écran est ouvert. Renvoie combien d'objets il a en tout.
function PocketView.step(get: (name: string) -> any, isHidden: boolean): number
	local counts
	counts, total = Pocket.read(get("Pocket"))
	if PocketView.isOpen and (isHidden or total == 0) then
		PocketView.close()
	end
	local wait = get("SignWait") or 0
	local key = `{get("Pocket")} {wait} {UserInputService.PreferredInput}`
	if PocketView.isOpen and key ~= shownKey then
		shownKey = key
		for _, row in rows do
			local count = counts[row.id]
			local isWaiting = row.id == "sign" and wait > 0
			local fade = if count > 0 and not isWaiting then 0 else SPENT
			row.count.Text = `x{count}`
			row.icon.ImageTransparency = fade
			row.words.Text = if isWaiting and count > 0 then `Ready in {wait} s` else row.sentence
			row.key.Visible = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		end
	end
	return total
end

return PocketView
