-- Le bouton rouge « Leave », en haut à gauche, et sa touche : le même devant une étagère (ShopPanel) et dans la longue-vue du château (CastleToys). La touche et
-- le bouton de la manette, eux, sont dans CollectionInput.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HudLayout = require(Shared:WaitForChild("HudLayout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local LeaveButton = {}

-- Cette méthode permet de connaître l'échelle d'un écran de `size` pixels : celle de la fiche des boutiques.
function LeaveButton.scaleOf(size: Vector2): number
	return math.clamp(math.min(size.Y / 720, size.X / 1060), 0.62, 1.25)
end

-- Cette méthode permet de poser le bouton dans `frame` ; renvoie de quoi l'adapter à l'échelle de l'écran et à l'appareil, à rappeler quand ils changent.
function LeaveButton.new(frame: GuiObject, onLeave: () -> ()): (scale: number) -> ()
	local button = Ui.new("TextButton", {
		Name = "Leave",
		Position = UDim2.fromOffset(26, 26),
		BackgroundColor3 = ModelKit.PAINTS[1],
		AutoButtonColor = false,
		Selectable = false,
		Text = "",
		ZIndex = 4,
	}, frame)
	Ui.felt(button, 16, 4)
	local key = Ui.text({
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(34, 32),
		BackgroundTransparency = 0,
		BackgroundColor3 = ModelKit.PAPER,
		TextSize = 22,
		ZIndex = 6,
	}, button)
	Ui.felt(key, 8, 2)
	local words = Ui.text({ Size = UDim2.fromScale(1, 1), Text = "Leave", TextSize = 29, ZIndex = 5 }, button, true)
	button.Activated:Connect(onLeave)
	return function(scale: number)
		local device = UserInputService.PreferredInput
		local isTouch = device == Enum.PreferredInput.Touch
		-- Au doigt, aucune touche à écrire
		key.Visible = not isTouch
		key.Text = if device == Enum.PreferredInput.Gamepad then "X" else "E"
		button.Size = UDim2.fromOffset(if isTouch then 150 else 186, HudLayout.thumb(52, scale))
		words.Position = UDim2.fromOffset(if isTouch then 0 else 18, 0)
	end
end

-- Cette méthode permet de fabriquer un écran, caché, qui ne porte que ce bouton.
function LeaveButton.screen(name: string, onLeave: () -> ()): ScreenGui
	local gui = Ui.new("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		DisplayOrder = 6,
		Enabled = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	})
	local frame = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
	local scale = Ui.new("UIScale", {}, frame)
	local fit = LeaveButton.new(frame, onLeave)
	-- Cette fonction adapte le bouton à l'écran et à l'appareil.
	local function relayout()
		scale.Scale = LeaveButton.scaleOf(gui.AbsoluteSize)
		fit(scale.Scale)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(relayout)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	relayout()
	return gui
end

return LeaveButton
