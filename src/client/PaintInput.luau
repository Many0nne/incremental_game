-- Bouton du pinceau (Input Action System) : on peint tant qu'il est maintenu (règles : PaintHold).
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local PaintHold = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PaintHold"))

local PaintInput = {}
local hold = PaintHold.new()
local action: InputAction

-- Cette méthode permet d'oublier l'appui en cours lorsque son relâchement pourrait ne jamais arriver.
local function cancel()
	PaintHold.cancel(hold)
end

-- Cette méthode permet de déclarer l'action et ses commandes (souris, clavier, manette, bouton tactile) lorsque
-- l'interface est prête ; `canPaint` : joueur debout et aucun écran ouvert.
function PaintInput.start(touchButton: GuiButton, canPaint: () -> boolean)
	local folder = Instance.new("Folder")
	folder.Name = "Inputs"
	local context = Instance.new("InputContext")
	context.Name = "PlayContext"
	context.Parent = folder
	action = Instance.new("InputAction")
	action.Name = "Paint"
	action.Type = Enum.InputActionType.Bool
	action.Parent = context
	for name, key in
		{ Mouse = Enum.KeyCode.MouseLeftButton, Keyboard = Enum.KeyCode.F, Gamepad = Enum.KeyCode.ButtonR2 }
	do
		local binding = Instance.new("InputBinding")
		binding.Name = name
		binding.KeyCode = key
		binding.Parent = action
	end
	local touch = Instance.new("InputBinding")
	touch.Name = "Touch"
	touch.UIButton = touchButton
	touch.Parent = action
	folder.Parent = ReplicatedStorage

	action.Pressed:Connect(function()
		PaintHold.press(hold, os.clock(), canPaint())
	end)
	action.Released:Connect(function()
		PaintHold.release(hold)
	end)
	-- Le doigt qui a glissé hors du bouton se relève ailleurs : c'est lui qu'on suit, pas l'autre, posé sur le stick
	local finger: InputObject?
	touchButton.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			finger = input
		end
	end)
	UserInputService.TouchEnded:Connect(function(input)
		if input == finger then
			finger = nil
			PaintHold.release(hold)
		end
	end)
	UserInputService.WindowFocusReleased:Connect(cancel)
	GuiService.MenuOpened:Connect(cancel)
	UserInputService.GamepadDisconnected:Connect(cancel)
	-- Le bouton tactile disparaît quand on passe au clavier ou à la manette, parfois sous le doigt
	local device = UserInputService.PreferredInput
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		if device == Enum.PreferredInput.Touch then
			cancel()
		end
		device = UserInputService.PreferredInput
	end)
end

-- Cette méthode permet de savoir, à chaque image, si un coup de pinceau part ; `canPaint` : joueur debout et aucun écran ouvert ;
-- `isReady` : la cadence le permet.
function PaintInput.step(canPaint: boolean, isReady: boolean): boolean
	return PaintHold.step(hold, os.clock(), canPaint, isReady)
end

-- Cette méthode permet de savoir si le joueur est en train de peindre, bouton maintenu.
function PaintInput.isActive(): boolean
	return hold.isDown
end

return PaintInput
