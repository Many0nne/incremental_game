-- Départ d'essai, dans Studio seulement : au bord de son atelier, un panneau « TEST » met le joueur à deux heures de jeu, avec treize gribouillis et une
-- boulette offerte qui donne le quatorzième, et le dépose sur le quai, face à la vanne de The Deep End. Studio n'enregistre rien : sans lui, le testeur
-- repartirait de zéro à chaque partie. Rien ne change tant qu'il ne s'en sert pas.
--
-- À retirer avant une sortie : ce fichier, TrialSave, leur test, et la ligne `TrialStart.start` d'init.server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Layout = require(Shared:WaitForChild("Layout"))
local Zones = require(Shared:WaitForChild("Zones"))
local Server = ServerScriptService:WaitForChild("Server")
local Collection = require(Server:WaitForChild("Collection"))
local Monsters = require(Server:WaitForChild("Monsters"))
local SaveFormat = require(Server:WaitForChild("SaveFormat"))
local TrialSave = require(Server:WaitForChild("TrialSave"))
local Wallet = require(Server:WaitForChild("Wallet"))

local TrialStart = {
	-- Là où il le dépose : au milieu du quai, hors de la page, la vanne entière devant lui, et la scène de l'ouverture à portée (Sluice.OPENING)
	SPOT = { x = 8, z = -163 },
	-- Le panneau, par rapport au milieu de l'atelier : devant à droite, dans la vue de qui arrive, hors du chemin de la page
	BESIDE = { x = 12, z = -17 },
}

local INK, YELLOW, STEEL = Color3.fromRGB(26, 20, 32), Color3.fromRGB(255, 214, 10), Color3.fromRGB(142, 151, 173)

-- Cette méthode permet de savoir si le départ d'essai existe : dans Studio, une fois The Deep End ouverte. Jamais sur un vrai serveur.
function TrialStart.isOn(): boolean
	return RunService:IsStudio() and not Zones.isComing("deep")
end

-- Cette méthode permet de remplacer la partie d'un joueur par celle de TrialSave, comme s'il venait de se reconnecter avec cette sauvegarde ; il garde
-- son atelier et sa musique. Renvoie son nouvel état, ou nil si le départ d'essai n'existe pas ici.
function TrialStart.use(sim, saves, id: number): any
	local old, session = sim.players[id], saves.sessions[id]
	if not TrialStart.isOn() or not old or not session then
		return nil
	end
	-- Les monstres de sa page s'en vont aussi à l'écran
	Monsters.quit(sim, old)
	local progress, data = SaveFormat.read(TrialSave)
	local state = sim:addPlayer(id)
	SaveFormat.restore(sim, state, progress)
	state.isMusicOff = old.isMusicOff
	Collection.give(state.collection)
	-- Comme s'il venait de verser : pots pleins, peindre en bas ne lui rapporterait rien
	Wallet.pour(state.wallet, Balance.workshop.pourSeconds + 1)
	Wallet.stopPour(state.wallet)
	state.x, state.z = TrialStart.SPOT.x, TrialStart.SPOT.z
	state.lastX, state.lastZ, state.solidX, state.solidZ = state.x, state.z, state.x, state.z
	for _, scribble in state.scribbles do
		scribble.x, scribble.z = Layout.followSpot(scribble.index, state.x, state.z)
	end
	-- Ce que l'écran montrait du décor et de la page de l'ancienne partie : tout repart, même ce qui est vide
	for _, item in state.scenery do
		item.changed = true
	end
	for index in state.page.items do
		state.page.changed[index] = true
	end
	session.state, session.data = state, data
	sim:emit({ type = "field", playerId = id })
	return state
end

-- Cette méthode permet de planter le panneau d'un joueur : jaune et noir, « TEST » en grand, pour qu'on ne le prenne pas pour le jeu ; renvoie son modèle
-- et son invite.
local function buildSign(index: number): (Model, ProximityPrompt)
	local Build = require(Server:WaitForChild("World"):WaitForChild("Build")) :: any
	local ModelKit = require(Shared:WaitForChild("ModelKit"))
	local shop = Layout.workshop(index)
	local at = Build.place(shop.x + TrialStart.BESIDE.x, shop.z + TrialStart.BESIDE.z)
	local kit = ModelKit.new("TrialSign")
	for _, side in { -1, 1 } do
		kit:add({
			shape = "box",
			size = Vector3.new(0.5, 4, 0.5),
			at = at * CFrame.new(side * 2.6, 2, -0.2),
			color = STEEL,
			outline = 0.12,
			name = "Post",
		})
	end
	local board = kit:add({
		shape = "box",
		size = Vector3.new(8, 3.2, 0.4),
		at = at * CFrame.new(0, 5.6, 0),
		color = YELLOW,
		outline = 0.2,
		name = "Board",
	})
	Build.write(board, Enum.NormalId.Back, "TEST", INK)
	local note = kit:add({
		shape = "box",
		size = Vector3.new(8, 1.3, 0.4),
		at = at * CFrame.new(0, 3.2, 0),
		color = INK,
		outline = 0.2,
		name = "Note",
	})
	Build.write(note, Enum.NormalId.Back, "SKIP TO 2 HOURS", YELLOW)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "TEST"
	prompt.ActionText = "Skip to 2 hours"
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.Parent = note
	kit.model.Parent = workspace
	return kit.model, prompt
end

-- Cette méthode permet de déposer le personnage d'un joueur sur le quai, face à la vanne : son client l'y pose et tourne sa caméra comme après un réveil.
local function drop(player: Player, remotes)
	local spot = TrialStart.SPOT
	local ground = Vector3.new(spot.x, Layout.groundAt(spot.x, spot.z), spot.z)
	local character = player.Character
	if character then
		character:PivotTo(CFrame.new(ground + Vector3.new(0, 3.5, 0)))
	end
	remotes.Events:FireClient(player, {
		{ type = "wake", playerId = player.UserId, x = ground.X, y = ground.Y, z = ground.Z, seconds = 0 },
	})
end

-- Cette méthode permet de donner son panneau à chaque joueur dès qu'il a un atelier ; il disparaît une fois utilisé, ou quand son joueur s'en va.
function TrialStart.start(sim, saves, remotes)
	if not TrialStart.isOn() then
		return
	end
	local Players = game:GetService("Players")
	local signs: { [Player]: Model } = {}

	-- Cette méthode permet d'enlever le panneau d'un joueur.
	local function clear(player: Player)
		if signs[player] then
			signs[player]:Destroy()
			signs[player] = nil
		end
	end

	-- Cette méthode permet de planter le panneau d'un joueur, à son seul usage.
	local function offer(player: Player)
		local index = player:GetAttribute("Workshop")
		if not index or signs[player] then
			return
		end
		local model, prompt = buildSign(index)
		signs[player] = model
		local isUsed = false
		prompt.Triggered:Connect(function(by: Player)
			if by ~= player or isUsed or not saves.sessions[player.UserId] then
				return
			end
			isUsed = true
			-- Le quai se charge avant qu'il n'y soit
			local spot = TrialStart.SPOT
			player:RequestStreamAroundAsync(Vector3.new(spot.x, 0, spot.z), 5)
			if player.Parent and TrialStart.use(sim, saves, player.UserId) then
				drop(player, remotes)
				clear(player)
			end
		end)
	end

	-- Cette méthode permet de suivre un joueur : son atelier est connu un peu après son arrivée.
	local function follow(player: Player)
		player:GetAttributeChangedSignal("Workshop"):Connect(function()
			offer(player)
		end)
		offer(player)
	end
	Players.PlayerAdded:Connect(follow)
	Players.PlayerRemoving:Connect(clear)
	for _, player in Players:GetPlayers() do
		follow(player)
	end
end

return TrialStart
