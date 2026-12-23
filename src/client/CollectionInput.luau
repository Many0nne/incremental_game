-- Commandes de la collection (Input Action System) : ouvrir le carnet et une boulette offerte pendant le jeu ; fermer, frapper.
-- Tant qu'un écran est ouvert, son contexte passe devant et garde pour lui les boutons du pinceau et du saut.
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Key = Enum.KeyCode

local CollectionInput = {}
local contexts = {}
local shown = ""

-- Cette méthode permet de créer un contexte et ses actions : `actions[nom]` = { touches, fonction appelée à l'appui }.
local function build(parent: Instance, name: string, priority: number, isScreen: boolean, actions)
	local context = Instance.new("InputContext")
	context.Name = name
	context.Priority = priority
	context.Sink = isScreen
	context.Enabled = not isScreen
	for actionName, spec in actions do
		local action = Instance.new("InputAction")
		action.Name = actionName
		action.Type = Enum.InputActionType.Bool
		for _, key in spec.keys do
			local binding = Instance.new("InputBinding")
			binding.Name = key.Name
			binding.KeyCode = key
			binding.Parent = action
		end
		if spec.run then
			action.Pressed:Connect(spec.run)
		end
		action.Parent = context
	end
	context.Parent = parent
	contexts[name] = context
end

-- Cette méthode permet de déclarer les commandes ; `run` : toggle (carnet), gift (boulette offerte), close (carnet), strike
-- (frapper la boulette).
function CollectionInput.start(run: { [string]: () -> () })
	local folder = Instance.new("Folder")
	folder.Name = "CollectionInputs"
	build(folder, "Play", 1100, false, {
		Notebook = { keys = { Key.N, Key.ButtonY }, run = run.toggle },
		Gift = { keys = { Key.G, Key.DPadUp }, run = run.gift },
	})
	build(folder, "Notebook", 3000, true, {
		Close = { keys = { Key.N, Key.ButtonB, Key.ButtonY }, run = run.close },
		Hold = { keys = { Key.MouseLeftButton, Key.F, Key.ButtonR2, Key.Space } },
	})
	build(folder, "Opening", 4000, true, {
		-- Les touches du pinceau frappent aussi : c'est le même geste
		Strike = {
			keys = { Key.E, Key.F, Key.Space, Key.ButtonA, Key.ButtonB, Key.ButtonX, Key.ButtonR2 },
			run = run.strike,
		},
		-- L'appui de la souris passe par l'écran lui-même (OpeningView)
		Hold = { keys = { Key.MouseLeftButton } },
	})
	folder.Parent = ReplicatedStorage
end

-- Cette méthode permet de suivre l'écran affiché : "Notebook", "Opening", "Dialogue", ou nil quand on joue. Toute invite se tait tant
-- qu'il y en a un.
function CollectionInput.show(screen: string?)
	if shown == (screen or "Play") then
		return
	end
	shown = screen or "Play"
	for name, context in contexts do
		context.Enabled = if screen then name == screen else name == "Play"
	end
	-- Les invites des présentoirs ne passent pas par ces contextes
	ProximityPromptService.Enabled = screen == nil
end

return CollectionInput
