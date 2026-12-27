-- Commandes de la collection (Input Action System) : ouvrir le carnet, les quêtes et une boulette offerte pendant le jeu ; fermer, frapper.
-- Tant qu'un écran est ouvert, son contexte passe devant et garde pour lui les boutons du pinceau et du saut.
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Keys = require(script.Parent:WaitForChild("Keys"))

-- Une place sur un clavier QWERTY, pas une lettre : A, Q, W, Z et M changent de place en AZERTY et passent par `Keys.of`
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

-- Cette méthode permet de déclarer les commandes ; `run` : toggle (carnet), quests (panneau des quêtes), store (boutique en Robux), pour (cuve volante), gift (boulette offerte), pocket (choisir dans la barre
-- à la manette), item1 à item3 (se servir d'un objet), music (la couper), close
-- (le panneau ouvert, quel qu'il soit), strike (frapper la boulette) ; en boutique, comme devant le manteau de Smudge : previous, next, buy, leaveShop, odds
-- (les chances de la boulette) ;
-- dans la longue-vue, leaveSpyglass.
function CollectionInput.start(run: { [string]: () -> () })
	local folder = Instance.new("Folder")
	folder.Name = "CollectionInputs"
	build(folder, "Play", 1100, false, {
		Notebook = { keys = { Key.N, Key.ButtonY }, run = run.toggle },
		Quests = { keys = { Key.J, Key.DPadLeft }, run = run.quests },
		Store = { keys = { Key.B, Key.ButtonR1 }, run = run.store },
		Pour = { keys = { Key.V, Key.ButtonL2 }, run = run.pour },
		Gift = { keys = { Key.G, Key.DPadUp }, run = run.gift },
		Pocket = { keys = { Key.ButtonL1 }, run = run.pocket },
		-- Les objets de poche, dans l'ordre de shared/Pocket
		Item1 = { keys = { Key.One, Key.KeypadOne }, run = run.item1 },
		Item2 = { keys = { Key.Two, Key.KeypadTwo }, run = run.item2 },
		Item3 = { keys = { Key.Three, Key.KeypadThree }, run = run.item3 },
		Music = { keys = { (Keys.of("M")), Key.DPadDown }, run = run.music },
	})
	-- Un panneau ouvert garde pour lui sa touche, celle qui ferme, et celles du pinceau et du saut
	local held = { keys = { Key.MouseLeftButton, Key.F, Key.ButtonR2, Key.Space } }
	build(folder, "Notebook", 3000, true, {
		Close = { keys = { Key.N, Key.ButtonB, Key.ButtonY }, run = run.close },
		Hold = held,
	})
	build(folder, "Quests", 3000, true, {
		Close = { keys = { Key.J, Key.ButtonB, Key.DPadLeft }, run = run.close },
		Hold = held,
	})
	build(folder, "Store", 3000, true, {
		Close = { keys = { Key.B, Key.ButtonB, Key.ButtonR1 }, run = run.close },
		Hold = held,
	})
	build(folder, "Crew", 3000, true, {
		Close = { keys = { Key.C, Key.ButtonB, Key.DPadRight }, run = run.close },
		Hold = held,
	})
	-- Devant une étagère : la touche qui l'a ouverte la ferme. On y marche encore, mais ni saut ni pinceau : A achète, Espace ne fait rien
	build(folder, "Shop", 3000, true, {
		Leave = { keys = { Key.E, Key.ButtonX, Key.ButtonB }, run = run.leaveShop },
		Previous = { keys = { Key.Left, Key.DPadLeft, Key.ButtonL1 }, run = run.previous },
		Next = { keys = { Key.Right, Key.DPadRight, Key.ButtonR1 }, run = run.next },
		Buy = { keys = { Key.Return, Key.ButtonA }, run = run.buy },
		Odds = { keys = { Key.O, Key.ButtonY }, run = run.odds },
		Hold = held,
	})
	-- Dans la longue-vue du château, comme devant une étagère : la touche qui l'a ouverte la ferme. Son invite, derrière la caméra, ne répond plus
	build(folder, "Spyglass", 3000, true, {
		Leave = { keys = { Key.E, Key.ButtonX, Key.ButtonB }, run = run.leaveSpyglass },
		Hold = held,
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

-- Cette méthode permet de suivre l'écran affiché : "Notebook", "Quests", "Store", "Crew", "Shop" (le manteau de Smudge aussi), "Spyglass", "Opening", "Dialogue", ou nil quand on joue. Toute invite se tait tant
-- qu'il y en a un.
function CollectionInput.show(screen: string?)
	if shown == (screen or "Play") then
		return
	end
	shown = screen or "Play"
	for name, context in contexts do
		context.Enabled = if screen then name == screen else name == "Play"
	end
	-- Les invites du monde ne passent pas par ces contextes
	ProximityPromptService.Enabled = screen == nil
end

return CollectionInput
