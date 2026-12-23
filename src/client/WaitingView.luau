-- Le gribouillis qui attend une case : assis sans bouger à côté du présentoir des cases, à l'atelier. De tout près, une étiquette dit ce qu'il
-- veut, si le joueur peut le lui donner.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Characters = require(Shared:WaitForChild("Characters"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local StickerModel = require(Shared:WaitForChild("Models"):WaitForChild("StickerModel"))
local Paper = require(Shared:WaitForChild("Paper"))
local NearTag = require(script.Parent:WaitForChild("NearTag"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local WaitingView = {}

-- Devant le présentoir, du côté de la cuve : pas sur l'article exposé
local PLACE = Vector3.new(Layout.STANDS.scribble.x - 6.5, Layout.GROUND_Y + 0.14, Layout.STANDS.scribble.z - 3.5)
-- Son étiquette se lit en entier à cette distance (studs), et plus du tout à celle-ci
local TAG_NEAR, TAG_FAR = 10, 16

local sticker, shadow, anchor, near, text
local shownId: string? = nil

-- Cette méthode permet de construire sa bulle et son ombre, cachées, lorsque le client démarre.
function WaitingView.start()
	shadow = ModelKit.blob(2.7)
	shadow.CFrame = CFrame.new(PLACE) * ModelKit.UPRIGHT
	anchor = Paper.part("WaitingTag", Vector3.new(0.2, 0.2, 0.2))
	anchor.Position = PLACE + Vector3.new(0, 6.6, 0)
	anchor.Parent = workspace
	local gui = Ui.new("BillboardGui", {
		Name = "WaitingTag",
		Size = UDim2.fromScale(6.4, 1.5),
		LightInfluence = 0,
		Adornee = anchor,
		ResetOnSpawn = false,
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
	near = NearTag.new(gui, TAG_NEAR, TAG_FAR)
end

-- Cette méthode permet de montrer le premier de ceux qui attendent (aucun : personne), face à la caméra ; `isCalling` : une
-- case est à sa portée (Album.call) ; `from` : position du joueur.
function WaitingView.step(dt: number, album, isCalling: boolean, from: Vector3?)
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
	local isShown = id ~= nil and isCalling and (camera.Position - anchor.Position).Magnitude > 12
	NearTag.step(near, dt, from, PLACE, if isShown then nil else false)
	if not sticker then
		return
	end
	local look = Vector3.new(camera.Position.X - PLACE.X, 0, camera.Position.Z - PLACE.Z)
	if look.Magnitude > 0.1 then
		sticker.part.CFrame = CFrame.lookAt(PLACE, PLACE + look) * CFrame.new(0, sticker.size.Y / 2, 0)
	end
end

return WaitingView
