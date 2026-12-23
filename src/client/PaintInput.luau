-- Bouton du pinceau (Input Action System) : maintenir pour peindre, ou un appui bref pour l'allumer et l'éteindre.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- En dessous de cette durée, un appui bascule le pinceau ; au-dessus, c'est un maintien
local TAP_SECONDS = 0.35

-- Allumé dès l'arrivée : marcher sur un dessin suffit à le peindre
local PaintInput = { active = true }

-- Cette méthode permet de déclarer l'action et ses commandes (souris, clavier, manette, bouton tactile) lorsque
-- l'interface est prête.
function PaintInput.start(touchButton: GuiButton)
	local folder = Instance.new("Folder")
	folder.Name = "Inputs"
	local context = Instance.new("InputContext")
	context.Name = "PlayContext"
	context.Parent = folder
	local action = Instance.new("InputAction")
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

	local pressedAt, wasActive = 0, false
	action.Pressed:Connect(function()
		pressedAt, wasActive = os.clock(), PaintInput.active
		PaintInput.active = true
	end)
	action.Released:Connect(function()
		local held = os.clock() - pressedAt > TAP_SECONDS
		PaintInput.active = not held and not wasActive
	end)
end

return PaintInput
