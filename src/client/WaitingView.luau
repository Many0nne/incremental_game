-- Le gribouillis qui attend une case : assis à côté du présentoir des cases, à l'atelier. Il ne sautille et ne
-- réclame que si le joueur peut lui en donner une.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Characters = require(Shared:WaitForChild("Characters"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local StickerModel = require(Shared:WaitForChild("Models"):WaitForChild("StickerModel"))
local Paper = require(Shared:WaitForChild("Paper"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local WaitingView = {}

-- Devant le présentoir, du côté de la cuve : ni sur l'article exposé, ni sur le marque-page
local PLACE = Vector3.new(Layout.STANDS.scribble.x - 6.5, Layout.GROUND_Y + 0.14, Layout.STANDS.scribble.z - 3.5)

local sticker, shadow, anchor, gui, text
local shownId: string? = nil
local clock = 0

-- Cette méthode permet de construire sa bulle et son ombre, cachées, lorsque le client démarre.
function WaitingView.start()
	shadow = ModelKit.blob(2.7)
	shadow.CFrame = CFrame.new(PLACE) * ModelKit.UPRIGHT
	anchor = Paper.part("WaitingTag", Vector3.new(0.2, 0.2, 0.2))
	anchor.Position = PLACE + Vector3.new(0, 6.6, 0)
	anchor.Parent = workspace
	gui = Ui.new("BillboardGui", {
		Name = "WaitingTag",
		Size = UDim2.fromScale(6.4, 1.5),
		LightInfluence = 0,
		MaxDistance = 90,
		Adornee = anchor,
		ResetOnSpawn = false,
		Enabled = false,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	text = Ui.text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.95, 0.86),
		BackgroundTransparency = 0,
		BackgroundColor3 = ModelKit.PAPER,
		TextScaled = true,
	}, gui)
	Ui.new("UICorner", { CornerRadius = UDim.new(0.4, 0) }, text)
	Ui.new("UIStroke", {
		Thickness = 2,
		Color = ModelKit.INK,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, text)
	Ui.new("UIPadding", { PaddingLeft = UDim.new(0.05, 0), PaddingRight = UDim.new(0.05, 0) }, text)
end

-- Cette méthode permet de montrer le premier de ceux qui attendent (aucun : personne), face à la caméra ; `isCalling` : une
-- case est à sa portée (Album.call).
function WaitingView.step(dt: number, album, isCalling: boolean)
	clock += dt
	local id = album.waiting[1]
	if id ~= shownId then
		shownId = id
		if sticker then
			sticker.part:Destroy()
			sticker = nil
		end
		if id then
			sticker = StickerModel.build(id, false)
			sticker.part.Parent = workspace
			text.Text = `{Characters.BY_ID[id].name} wants a slot!`
		end
		shadow.Parent = if id then workspace else nil
	end
	local camera = workspace.CurrentCamera.CFrame
	gui.Enabled = id ~= nil and isCalling and (camera.Position - anchor.Position).Magnitude > 12
	if not sticker then
		return
	end
	local hop = math.max(math.sin(clock * 6), 0) * (if isCalling and clock % 3 < 1.6 then 0.9 else 0)
	local look = Vector3.new(camera.Position.X - PLACE.X, 0, camera.Position.Z - PLACE.Z)
	if look.Magnitude > 0.1 then
		sticker.part.CFrame = CFrame.lookAt(PLACE, PLACE + look)
			* CFrame.new(0, hop, 0)
			* CFrame.Angles(0, 0, 0.06 * math.sin(clock * 6))
			* CFrame.new(0, sticker.size.Y / 2, 0)
	end
end

return WaitingView
