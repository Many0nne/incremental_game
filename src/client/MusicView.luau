-- Le bouton de la musique, petit, sous ceux de gauche : une note, barrée de rouge quand elle est coupée. Le choix est gardé dans la sauvegarde.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local MusicView = {}

local INK, PAPER, RED, FADED = ModelKit.INK, ModelKit.PAPER, ModelKit.PAINTS[1], Color3.fromRGB(160, 154, 180)
-- Secondes entre deux envois du choix : un doigt qui tapote ne fait pas travailler le réseau
local SEND_EVERY = 1

local player = Players.LocalPlayer
local ui: any = {}
-- Choix du joueur ; nil tant qu'il n'a touché à rien, c'est alors sa sauvegarde qui compte
local wanted: boolean? = nil
local clock, sendAt = 0, 0
local send: (boolean) -> ()

-- Cette méthode permet de poser un trait ou un rond de la note, en parts du bouton.
local function stroke(x: number, y: number, wide: number, tall: number, turn: number, isRound: boolean): Frame
	local piece = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(wide, tall),
		Rotation = turn,
		BackgroundColor3 = INK,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, ui.button)
	if isRound then
		Ui.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, piece)
	end
	return piece
end

-- Cette méthode permet de savoir si la musique est coupée.
local function isOff(): boolean
	if wanted ~= nil then
		return wanted
	end
	return player:GetAttribute("MusicOff") == true
end

-- Cette méthode permet de savoir si le joueur veut de la musique.
function MusicView.isOn(): boolean
	return not isOff()
end

-- Cette méthode permet de couper ou de remettre la musique lorsque le joueur le demande.
function MusicView.toggle()
	wanted = not isOff()
end

-- Cette méthode permet de construire le bouton ; `onSend` : envoie le choix au serveur (vrai : coupée).
function MusicView.start(root: Instance, onSend: (boolean) -> ())
	send = onSend
	ui.button = Ui.new("TextButton", {
		Name = "MusicButton",
		BackgroundColor3 = PAPER,
		AutoButtonColor = false,
		Selectable = false,
		Text = "",
	}, root)
	Ui.felt(ui.button, 14, 4)
	-- Deux croches : deux têtes, deux queues, une barre
	ui.note = {
		stroke(0.31, 0.7, 0.24, 0.18, -20, true),
		stroke(0.67, 0.62, 0.24, 0.18, -20, true),
		stroke(0.4, 0.48, 0.07, 0.44, 0, false),
		stroke(0.76, 0.4, 0.07, 0.44, 0, false),
		stroke(0.58, 0.25, 0.43, 0.13, -12, false),
	}
	ui.bar = stroke(0.5, 0.5, 1, 0.12, -45, true)
	ui.bar.BackgroundColor3, ui.bar.ZIndex = RED, 3
	Ui.new("UIStroke", { Thickness = 2, Color = INK }, ui.bar)
	ui.key = Ui.text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, 2),
		Size = UDim2.fromOffset(26, 22),
		BackgroundTransparency = 0,
		BackgroundColor3 = PAPER,
		TextSize = 16,
		ZIndex = 5,
	}, ui.button)
	Ui.felt(ui.key, 7, 2)
	ui.button.Activated:Connect(MusicView.toggle)
end

-- Cette méthode permet de placer le bouton lorsque l'écran change ; `key` : la touche qui fait pareil, nil au doigt.
function MusicView.layout(x: number, y: number, side: number, key: string?)
	ui.button.Position, ui.button.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(side, side)
	ui.key.Visible, ui.key.Text = key ~= nil, key or ""
end

-- Cette méthode permet de tenir le bouton à jour à chaque image, et d'envoyer le choix au serveur jusqu'à ce qu'il le confirme.
function MusicView.step(dt: number, isHidden: boolean)
	clock += dt
	local off = isOff()
	ui.button.Visible, ui.bar.Visible = not isHidden, off
	for _, piece in ui.note do
		piece.BackgroundColor3 = if off then FADED else INK
	end
	-- Avant l'arrivée de la sauvegarde (attribut absent), le serveur n'a nulle part où le noter
	local known = player:GetAttribute("MusicOff")
	if wanted ~= nil and known ~= nil and known ~= wanted and clock >= sendAt then
		sendAt = clock + SEND_EVERY
		send(wanted)
	end
end

return MusicView
