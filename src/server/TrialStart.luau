-- Départ d'essai, dans Studio seulement : au bord de son atelier, un panneau « TEST » met le joueur à deux heures de jeu, avec treize gribouillis et une
-- boulette offerte qui donne le quatorzième, et le dépose sur le quai, face à la vanne de The Deep End. Studio n'enregistre rien : sans lui, le testeur
-- repartirait de zéro à chaque partie. Rien ne change tant qu'il ne s'en sert pas.
--
-- À côté, un second panneau « TEST » montre la cité du ciel (shared/Sky, issue #141) : le même équipement, des pots pleins, jusqu'à dix-sept gribouillis, et
-- de l'encre déjà versée un peu partout, pour tout voir en un quart d'heure aux vrais prix. On part au pied du haricot. Il ressert autant qu'on veut.
--
-- Un troisième, « THE TOP », montre le haut du château sans les heures qu'il demande : trois étages sont peints, la Cloud Shop est ouverte avec de quoi y
-- acheter un article, et deux voyages suffisent à chacun des étages 4 à 6. On part de la cour.
--
-- À retirer avant une sortie : ce fichier, TrialSave, leur test, et la ligne `TrialStart.start` d'init.server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))
local Layout = require(Shared:WaitForChild("Layout"))
local Sky = require(Shared:WaitForChild("Sky"))
local Zones = require(Shared:WaitForChild("Zones"))
local Server = ServerScriptService:WaitForChild("Server")
local City = require(Server:WaitForChild("City"))
local Collection = require(Server:WaitForChild("Collection"))
local Monsters = require(Server:WaitForChild("Monsters"))
local Purchases = require(Server:WaitForChild("Purchases"))
local SaveFormat = require(Server:WaitForChild("SaveFormat"))
local TrialSave = require(Server:WaitForChild("TrialSave"))
local Wallet = require(Server:WaitForChild("Wallet"))

local TrialStart = {
	-- Là où il le dépose : au milieu du quai, hors de la page, la vanne entière devant lui, et la scène de l'ouverture à portée (Sluice.OPENING)
	SPOT = { x = 8, z = -163 },
	-- Le panneau, par rapport au milieu de l'atelier : devant à droite, dans la vue de qui arrive, hors du chemin de la page
	BESIDE = { x = 10, z = -17 },
	-- Celui du ciel, juste à sa droite
	SKY_BESIDE = { x = 21.5, z = -17 },
	-- Celui du haut du château : devant le premier, plus près de l'arrivée. À droite des deux autres, il tombait devant l'atelier du voisin
	TOP_BESIDE = { x = 11, z = -6 },
	-- Moins que la moitié de l'écart entre deux panneaux : où que l'on se tienne, la touche E n'en propose jamais qu'un, le plus proche
	REACH = 5.5,
	-- Le haut du château : dans la cour, devant la porte
	TOP_SPOT = { x = 0, z = -724 },
	-- De quoi s'offrir le premier article de la Cloud Shop, puis le rouleau
	TOP_COINS = 2200000,
	-- Pour la cité, il est posé devant le haricot, la tige et le nuage au-dessus de lui
	SKY_SPOT = { x = 82, z = 50 },
	-- Encre qu'il reste à verser dans chaque étage ; tout le reste est donné. Un pot plein : 18 000
	LEFT = {
		bean = { 0, 0, 6000 },
		mill = { 9000 },
		castle = { 12000, 36000, 36000 },
	},
	TOP_LEFT = {
		bean = { 0, 0, 0 },
		mill = { 0, 0 },
		light = { 0, 9000 },
		bell = { 9000 },
		castle = { 0, 0, 0, 36000, 36000, 36000 },
	},
}

local INK, YELLOW, STEEL = Color3.fromRGB(26, 20, 32), Color3.fromRGB(255, 214, 10), Color3.fromRGB(142, 151, 173)

-- Cette méthode permet de savoir si le départ d'essai existe : dans Studio, une fois The Deep End ouverte. Jamais sur un vrai serveur.
function TrialStart.isOn(): boolean
	return RunService:IsStudio() and not Zones.isComing("deep")
end

-- Cette méthode permet de donner l'avance de l'essai : l'étage en cours de chaque bâtiment, et ceux qui suivent quand viendra leur tour (cityAhead).
local function pourAhead(state, left)
	state.cityAhead = {}
	for id, list in left do
		local ahead, floors = {}, 0
		for floor, missing in list do
			ahead[floor] = Balance.city.buildings[id].floors[floor].ink - missing
			floors += if missing == 0 and floors == floor - 1 then 1 else 0
		end
		state.city[id] = { floors = floors, spent = ahead[floors + 1] or 0 }
		state.cityAhead[id] = ahead
	end
	City.sync(state)
end

-- Cette méthode permet de compléter sa collection jusqu'au chiffre de la cité, sans aucun néon : autant qu'il en existe aujourd'hui.
local function fillCrew(state)
	local copies = state.collection.copies
	local missing = Sky.NEED - Collection.found(state.collection)
	for _, character in Characters.LIST do
		if missing > 0 and not copies[character.id] and character.rarity ~= "neon" then
			copies[character.id] = 1
			missing -= 1
		end
	end
	-- Ce que ces gribouillis ouvrent l'est déjà : ni annonce, ni scène d'ouverture
	Zones.open(state.zones, Collection.found(state.collection))
	state.seen.deep = true
end

-- Cette méthode permet de remplacer la partie d'un joueur par celle de TrialSave, comme s'il venait de se reconnecter avec cette sauvegarde ; il garde
-- son atelier et sa musique. `isSky` : il part au pied du haricot, pots pleins ; `isTop` : dans la cour, trois étages peints. Renvoie son nouvel état, ou nil si le départ d'essai n'existe pas ici.
function TrialStart.use(sim, saves, id: number, isSky: boolean?, isTop: boolean?): any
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
	-- Ce qu'il a acheté en Robux, reçus compris, ne dépend pas de la partie
	state.store = old.store
	Purchases.sync(state)
	local spot = if isTop then TrialStart.TOP_SPOT elseif isSky then TrialStart.SKY_SPOT else TrialStart.SPOT
	if isSky then
		state.zones[Sky.ID] = true
		pourAhead(state, if isTop then TrialStart.TOP_LEFT else TrialStart.LEFT)
		fillCrew(state)
		if isTop then
			-- La Cloud Shop vend la suite de la baignoire et de l'Airbrush
			state.wallet.PotTier, state.wallet.BrushTier, state.wallet.BrushNotch = 9, 4, Balance.notches.count
			state.wallet.Coins = TrialStart.TOP_COINS
		end
		-- Son équipe a été réglée avant qu'il n'ait le moulin (SaveFormat.restore) : elle prend sa vitesse maintenant
		sim:syncTroop(state)
		Wallet.addInk(state.wallet, math.huge)
	else
		Collection.give(state.collection)
		-- Comme s'il venait de verser : pots pleins, peindre en bas ne lui rapporterait rien
		Wallet.pour(state.wallet, Wallet.pourSeconds(state.wallet) + 1)
		Wallet.stopPour(state.wallet)
	end
	state.x, state.z = spot.x, spot.z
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
local function buildSign(index: number, beside, words: string, does: string): (Model, ProximityPrompt)
	local Build = require(Server:WaitForChild("World"):WaitForChild("Build")) :: any
	local ModelKit = require(Shared:WaitForChild("ModelKit"))
	local shop = Layout.workshop(index)
	local at = Build.place(shop.x + beside.x, shop.z + beside.z)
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
	Build.write(note, Enum.NormalId.Back, words, YELLOW)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "TEST"
	prompt.ActionText = does
	prompt.MaxActivationDistance = TrialStart.REACH
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.Parent = note
	kit.model.Parent = workspace
	return kit.model, prompt
end

-- Cette méthode permet de déposer le personnage d'un joueur sur le quai, face à la vanne : son client l'y pose et tourne sa caméra comme après un réveil.
local function drop(player: Player, remotes, spot)
	local ground = Vector3.new(spot.x, Layout.groundAt(spot.x, spot.z), spot.z)
	local character = player.Character
	if character then
		character:PivotTo(CFrame.new(ground + Vector3.new(0, 3.5, 0)))
	end
	remotes.Events:FireClient(player, {
		-- Avant le reste : son écran sait que tout ce qui arrive était déjà fait
		{ type = "trial", playerId = player.UserId },
		{ type = "wake", playerId = player.UserId, x = ground.X, y = ground.Y, z = ground.Z, seconds = 0 },
	})
end

-- Cette méthode permet de donner son panneau à chaque joueur dès qu'il a un atelier ; il disparaît une fois utilisé, ou quand son joueur s'en va.
function TrialStart.start(sim, saves, remotes)
	if not TrialStart.isOn() then
		return
	end
	local Players = game:GetService("Players")
	local signs: { [Player]: { Model } } = {}

	-- Cette méthode permet d'enlever le panneau d'un joueur.
	local function clear(player: Player)
		for _, model in (signs[player] or {}) :: { Model } do
			model:Destroy()
		end
		signs[player] = nil
	end

	-- Cette méthode permet de planter le panneau d'un joueur, à son seul usage.
	local function offer(player: Player)
		local index = player:GetAttribute("Workshop")
		if not index or signs[player] then
			return
		end
		local model, prompt = buildSign(index, TrialStart.BESIDE, "SKIP TO 2 HOURS", "Skip to 2 hours")
		signs[player] = { model }
		if Sky.isOn() then
			local skyModel, skyPrompt = buildSign(index, TrialStart.SKY_BESIDE, "THE SKY", "Try the sky city")
			table.insert(signs[player], skyModel)
			local topModel, topPrompt = buildSign(index, TrialStart.TOP_BESIDE, "THE TOP", "Try the castle top")
			table.insert(signs[player], topModel)
			for isTop, sky in { [false] = skyPrompt, [true] = topPrompt } do
				sky.Triggered:Connect(function(by: Player)
					if by ~= player or not saves.sessions[player.UserId] then
						return
					end
					local spot = if isTop then TrialStart.TOP_SPOT else TrialStart.SKY_SPOT
					player:RequestStreamAroundAsync(Vector3.new(spot.x, 0, spot.z), 5)
					if player.Parent and TrialStart.use(sim, saves, player.UserId, true, isTop) then
						drop(player, remotes, spot)
					end
				end)
			end
		end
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
				drop(player, remotes, spot)
				model:Destroy()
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
