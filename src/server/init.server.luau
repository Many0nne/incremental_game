-- Point d'entrée serveur : relie la simulation (Sim) aux joueurs Roblox. Il tient seul l'encre, les pièces et les achats.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Layout = require(Shared:WaitForChild("Layout"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Scenery = require(script:WaitForChild("Scenery"))
local Sim = require(script:WaitForChild("Sim"))
local Wallet = require(script:WaitForChild("Wallet"))
local World = require(script:WaitForChild("World"))

local STEP = 1 / 30
-- Événements visibles de tous (les gribouillis des autres joueurs) ; le reste ne concerne que leur joueur
local PUBLIC = { scribble = true }

local stands = World.build()
local random = Random.new()
local sim = Sim.new(function()
	return random:NextNumber()
end)
local ready: { [Player]: boolean } = {}

-- Cette méthode permet de publier l'état d'un joueur en attributs lorsqu'il a changé : l'interface et les autres joueurs
-- (bocaux, pinceau) les lisent directement.
local function publish(player: Player, state)
	local wallet = state.wallet
	local values = {
		Ink = wallet.Ink,
		Capacity = Wallet.capacity(wallet),
		Coins = wallet.Coins,
		PotTier = wallet.PotTier,
		BrushTier = wallet.BrushTier,
		BrushNotch = wallet.BrushNotch,
		Scribbles = wallet.Scribbles,
		BeatStacks = state.beatStacks,
		BeatLeft = math.max(0, math.ceil(state.beatUntil - sim.now)),
		PagesTurned = state.pagesTurned,
		ZonesDone = state.page.zonesDone,
		Painting = sim.now - state.lastStrokeAt < Balance.stroke.interval + 0.25,
	}
	for name, value in values do
		if player:GetAttribute(name) ~= value then
			player:SetAttribute(name, value)
		end
	end
end

-- Cette méthode permet d'écrire les mesures de rythme dans la console lorsqu'on teste dans Studio.
local function logPace(player: Player, state, label: string)
	if not RunService:IsStudio() then
		return
	end
	local stats = state.stats
	local ink = stats.ink
	local total = math.max(ink.brush + ink.scribble + ink.rain, 1)
	print(
		string.format(
			"[Pace] %s, %s at %.0f s after first stroke | ink %d, troop %.0f %% | %d drawings, %d doubled, %d pages | nothing to paint nearby %.1f %% of %.0f s on page, longest %.1f s",
			player.Name,
			label,
			sim.now - (stats.startedAt or sim.now),
			total,
			(ink.scribble + ink.rain) / total * 100,
			stats.pops,
			stats.doubles,
			state.pagesTurned,
			stats.blank / math.max(stats.onPage, 1) * 100,
			stats.onPage,
			stats.blankLongest
		)
	)
end

-- Cette méthode permet d'accueillir un joueur lorsqu'il se connecte.
local function onPlayerAdded(player: Player)
	publish(player, sim:addPlayer(player.UserId))
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(function(player)
	ready[player] = nil
	sim:removePlayer(player.UserId)
end)
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end

Remotes.Ready.OnServerEvent:Connect(function(player)
	local state = sim.players[player.UserId]
	if state and not ready[player] then
		ready[player] = true
		Remotes.Drawings:FireClient(player, state.page:describeAll())
		Remotes.Scenery:FireClient(player, Scenery.drain(state.scenery, true))
	end
end)

Remotes.Stroke.OnServerEvent:Connect(function(player, x, z, dirX, dirZ)
	if type(x) == "number" and type(z) == "number" and type(dirX) == "number" and type(dirZ) == "number" then
		sim:stroke(player.UserId, x, z, dirX, dirZ)
	end
end)

Remotes.Bookmark.OnServerEvent:Connect(function(player)
	local state = sim.players[player.UserId]
	local character = player.Character
	if state and character and Layout.inside(Layout.WORKSHOP, state.x, state.z) then
		character:PivotTo(CFrame.new(Layout.SPAWN.x, Layout.PAGE_Y + 3.5, Layout.SPAWN.z))
	end
end)

for _, stand in stands:GetChildren() do
	local prompt = stand:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.Triggered:Connect(function(player)
			sim:buy(player.UserId, prompt:GetAttribute("Kind"))
		end)
	end
end

-- Cette méthode permet de relever la position des joueurs avant un pas de simulation.
local function readPositions()
	for _, player in Players:GetPlayers() do
		local state = sim.players[player.UserId]
		local root = player.Character and player.Character.PrimaryPart
		if state and root then
			state.x, state.z = root.Position.X, root.Position.Z
		end
	end
end

-- Cette méthode permet d'envoyer aux clients ce qui vient de changer : leurs dessins, leur décor, puis les événements.
local function flush()
	for _, player in Players:GetPlayers() do
		local state = sim.players[player.UserId]
		if state then
			publish(player, state)
			if ready[player] then
				local drawings = state.page:drainChanges()
				if #drawings > 0 then
					Remotes.Drawings:FireClient(player, drawings)
				end
				local scenery = Scenery.drain(state.scenery)
				if #scenery > 0 then
					Remotes.Scenery:FireClient(player, scenery)
				end
			end
		end
	end
	local events = sim:drainEvents()
	if #events == 0 then
		return
	end
	for _, player in Players:GetPlayers() do
		local list = {}
		for _, event in events do
			if PUBLIC[event.type] or event.playerId == player.UserId then
				table.insert(list, event)
			end
			if event.playerId == player.UserId then
				if event.type == "poured" then
					logPace(player, sim.players[player.UserId], "jars poured")
				elseif event.type == "turn" then
					logPace(player, sim.players[player.UserId], "page turned")
				elseif event.type == "buy" and event.ok then
					logPace(player, sim.players[player.UserId], `bought {event.kind}`)
				end
			end
		end
		if ready[player] and #list > 0 then
			Remotes.Events:FireClient(player, list)
		end
	end
end

local pending = 0
RunService.Heartbeat:Connect(function(dt)
	pending = math.min(pending + dt, 0.25)
	if pending >= STEP then
		readPositions()
		sim:step(pending)
		pending = 0
	end
	-- À chaque image : un coup de pinceau reçu se voit sans attendre le prochain pas
	flush()
end)
