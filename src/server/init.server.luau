-- Point d'entrée serveur : relie la simulation (Sim) aux joueurs Roblox. Il tient seul l'encre, les pièces et les achats.
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
-- Le ciel à l'essai, dans Studio seulement : avant tout ce qui lit la liste des zones et des pages
local Sky = require(Shared:WaitForChild("Sky"))
if RunService:IsStudio() then
	Sky.install()
end
local Balance = require(Shared:WaitForChild("Balance"))
local City = require(Shared:WaitForChild("City"))
local Drawings = require(Shared:WaitForChild("Drawings"))
local PaintHold = require(Shared:WaitForChild("PaintHold"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Zones = require(Shared:WaitForChild("Zones"))
local ProfileStore = require(ServerScriptService:WaitForChild("Vendor"):WaitForChild("ProfileStore"))
local CameraHold = require(script:WaitForChild("CameraHold"))
local Checkout = require(script:WaitForChild("Checkout"))
local Clips = require(script:WaitForChild("Clips"))
local Collection = require(script:WaitForChild("Collection"))
local Doodles = require(script:WaitForChild("Doodles"))
local Glider = require(script:WaitForChild("Glider"))
local Guide = require(script:WaitForChild("Guide"))
local Page = require(script:WaitForChild("Page"))
local Perks = require(script:WaitForChild("Perks"))
local PlayerSaves = require(script:WaitForChild("PlayerSaves"))
local Pocket = require(script:WaitForChild("Pocket"))
local Purchases = require(script:WaitForChild("Purchases"))
local Quests = require(script:WaitForChild("Quests"))
local Scenery = require(script:WaitForChild("Scenery"))
local Sim = require(script:WaitForChild("Sim"))
local Sneeze = require(script:WaitForChild("Sneeze"))
local TrialStart = require(script:WaitForChild("TrialStart"))
local Wallet = require(script:WaitForChild("Wallet"))
local World = require(script:WaitForChild("World"))

local STEP = 1 / 30
-- L'encre de chaque gribouillis change à chaque dessin fini : le carnet se contente de la relire de temps en temps
local EARNED_EVERY = 1
-- Du milieu du corps aux pieds, en studs : la taille d'un avatar ordinaire
local FEET = 3
-- Événements visibles de tous (les gribouillis des autres joueurs, leurs sauts) ; le reste ne concerne que leur joueur
local PUBLIC = { scribble = true, boost = true, sling = true, lift = true, sneeze = true, road = true, caught = true }

-- Après une vraie mort (chute hors du monde, réinitialisation), il revient aussi vite qu'après un KO
Players.RespawnTime = Balance.health.fall

World.build()
Doodles.prepare()
local random = Random.new()
local sim = Sim.new(function()
	return random:NextNumber()
end)
-- Studio a ses propres sauvegardes : un essai ne touche jamais celles des vrais joueurs
local saves = PlayerSaves.new(ProfileStore, sim, if RunService:IsStudio() then "PlayerDataStudio" else "PlayerData")
-- La boutique en Robux ; dans Studio seulement, un article sans identifiant s'achète pour de faux
local checkout = Checkout.new({
	market = MarketplaceService,
	policy = PolicyService,
	players = Players,
	isStudio = RunService:IsStudio(),
	newId = function(): string
		return HttpService:GenerateGUID(false)
	end,
}, sim, saves)
checkout:open()
local ready: { [Player]: boolean } = {}
-- Le panneau « TEST » du bêta-testeur : dans Studio seulement
TrialStart.start(sim, saves, Remotes)

-- Cette méthode permet de publier l'état d'un joueur en attributs lorsqu'il a changé : l'interface et les autres joueurs
-- (bocaux, pinceau) les lisent directement.
local function publish(player: Player, state)
	local wallet = state.wallet
	local signLeft, signWait = Pocket.signTimes(state, sim.now)
	local stencilLeft, stencilKind = Pocket.stencilOf(state)
	local posters = {}
	for _, id in Drawings.BIGS do
		if state.posters[id] then
			table.insert(posters, id)
		end
	end
	local values = {
		Ink = wallet.Ink,
		Capacity = Wallet.capacity(wallet),
		Coins = wallet.Coins,
		PotTier = wallet.PotTier,
		BrushTier = wallet.BrushTier,
		BrushNotch = wallet.BrushNotch,
		Slots = wallet.Slots,
		ShoeTier = wallet.ShoeTier,
		GliderTier = wallet.GliderTier,
		TailTier = wallet.TailTier,
		-- Son planeur est ouvert : les autres joueurs le voient voler
		Gliding = Glider.isOpen(state),
		BeatStacks = state.beatStacks,
		BeatLeft = math.max(0, math.ceil(state.beatUntil - sim.now)),
		BeatSource = state.beatSource,
		-- Les autres effets que montre l'écran (shared/Buffs) : le cri de Zippy, et le mur d'enceintes à portée
		HasteLeft = math.max(0, math.ceil(state.hasteUntil - sim.now)),
		Loud = Perks.isLoud(state, state.x, state.z),
		-- Pinceau géant de Méduz, en secondes
		WideLeft = math.max(0, math.ceil(state.wideUntil - sim.now)),
		-- Peinture qui sèche lentement, grâce à Ouate, en secondes
		DampLeft = math.max(0, math.ceil(state.dampUntil - sim.now)),
		-- Sa baleine : dessins qui la chatouillent, combien il en faut cette fois, et la tête qu'elle fait (Sneeze.mood)
		Tickle = state.sneeze.count,
		TickleNeed = Sneeze.goal(state.sneeze),
		WhaleMood = Sneeze.mood(state.sneeze, sim.now),
		-- La poche (shared/Pocket) : combien de chaque, panneau posé, attente avant le suivant, pochoir en cours
		Pocket = Pocket.describe(state),
		PocketHad = Pocket.describeHad(state),
		SignLeft = signLeft,
		SignWait = signWait,
		StencilLeft = stencilLeft,
		StencilKind = stencilKind,
		-- Feuilles de Buvard sur ses pots : `Capacity` les compte déjà
		BuvardSheets = wallet.Sheets,
		PagesTurned = state.pagesTurned,
		-- Son atelier (Layout.WORKSHOPS ; 0 : la place commune) : tous le lisent, avec son équipe (Team)
		Workshop = state.workshop,
		-- Sa vie, sur Balance.health.most, et secondes avant que sa troupe ne se réveille (0 : elle est debout)
		Health = math.ceil(state.health),
		CrewRest = math.max(0, math.ceil(state.restUntil - sim.now)),
		-- Gribouillis différents trouvés, et zones ouvertes (Zones.read)
		Found = state.found,
		Zones = Zones.describe(state.zones),
		-- Sa cité du ciel (City.read), et la chance de néon que son beffroi ajoute (Rarity.chanceOf)
		City = City.describe(state.city),
		Neon = City.bonus(state.city, "neon"),
		-- Page où est posé son Big Grumble, "" sinon ; lu par tous : sa route ne craint alors plus l'orage (client/RoadView)
		Grumble = state.grumble.landed or "",
		-- Ce qu'il fait, pour la rangée des effets de qui est dans la cité (shared/Buffs) : "warn", la page où il est, ou ""
		GrumbleNews = if not Sky.covers(state.x, state.z)
			then ""
			else state.grumble.landed or (if state.grumble.landsAt then "warn" else ""),
		-- Il peint en ce moment : sinon, Big Grumble ne craint pas sa troupe (Monsters.hurt), et l'écran le dit
		Hand = Page.isPainting(state, sim.now),
		-- Zones dont il a vu la scène d'ouverture, séparées par des virgules ; le client le dit par la demande "seen", avec leur `id`
		Seen = Zones.describe(state.seen),
		-- Parts de pizza au comptoir du camion
		Slices = state.slices,
		ZonesDone = state.page.zonesDone,
		-- Carnet de quêtes (QuestBook.read) ; affiches du mur, séparées par des virgules
		Quests = Quests.describe(state.quests),
		Posters = table.concat(posters, ","),
		-- Musique coupée par le joueur (client/MusicView)
		MusicOff = state.isMusicOff == true,
		-- Faux tant qu'un nouveau joueur n'a rien peint
		Welcomed = state.welcome == nil,
		-- Ce que la flèche au sol a encore à montrer : "pour", "buy", ou "" pour toujours
		Lesson = Guide.lesson(state),
		-- Vu des autres : un coup de plus que le retard d'un message, et le pinceau s'arrête
		Painting = sim.now - state.lastStrokeAt < Upgrades.strokeInterval(wallet.BrushNotch) + 0.12,
	}
	if sim.now >= (state.earnedAt or 0) then
		state.earnedAt = sim.now + EARNED_EVERY
		values.Earned = Collection.describeEarned(state.collection)
	end
	-- Équipe et carnet : voir Collection.describe ; trombones, calque et commande de Smudge : Clips.describe ; achats en Robux : Purchases.describe
	for _, list in { values, Collection.describe(state.collection), Clips.describe(state), Purchases.describe(state) } do
		for name, value in list do
			if player:GetAttribute(name) ~= value then
				player:SetAttribute(name, value)
			end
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
	local total = math.max(ink.brush + ink.scribble + ink.rain + ink.move, 1)
	print(
		string.format(
			"[Pace] %s, %s at %.0f s after first stroke | ink %d, troop %.0f %% | %d drawings, %d doubled, %d pages | nothing to paint nearby %.1f %% of %.0f s on page, longest %.1f s",
			player.Name,
			label,
			sim.now - (stats.startedAt or sim.now),
			total,
			(total - ink.brush) / total * 100,
			stats.pops,
			stats.doubles,
			state.pagesTurned,
			stats.blank / math.max(stats.onPage, 1) * 100,
			stats.onPage,
			stats.blankLongest
		)
	)
end

-- Cette méthode permet de poser un personnage devant l'atelier numéro `index`, immobile, face au parc.
local function standAtHome(character: Model, index: number)
	local spawn = workspace.World:FindFirstChild("Spawn" .. index) :: SpawnLocation
	character:PivotTo(spawn.CFrame + Vector3.new(0, FEET + 0.5, 0))
	if character.PrimaryPart then
		character.PrimaryPart.AssemblyLinearVelocity = Vector3.zero
	end
end

-- Cette méthode permet de faire apparaître un joueur devant son atelier, à son arrivée comme après une chute.
local function settle(player: Player, index: number)
	player.RespawnLocation = workspace.World:FindFirstChild("Spawn" .. index) :: SpawnLocation
	-- Tout de suite : tous voient à qui est l'atelier, sans attendre sa sauvegarde (client/WorkshopView)
	player:SetAttribute("Workshop", index)
	-- Déjà apparu ailleurs, avant que son atelier soit connu
	local character = player.Character
	if character then
		standAtHome(character, index)
	end
end

-- Réglages de caméra d'un joueur, mis de côté tant qu'on la tient : { touch, computer, hold : pourquoi (CameraHold) }
local cameras: { [Player]: any } = {}
-- Temps que met sa caméra à se poser, après le réveil ou l'atterrissage
local SETTLE = 1

-- Cette méthode permet de tenir la caméra d'un joueur KO ("ko") ou soufflé par la baleine ("flight"). En « Follow », celui des téléphones, Roblox la tourne
-- vers lui depuis là où elle était ; ramené au sud, il se réveillait face aux ateliers. Le serveur seul peut changer ces réglages.
local function holdCamera(player: Player, reason: string)
	local own = cameras[player]
		or { touch = player.DevTouchCameraMode, computer = player.DevComputerCameraMode, hold = CameraHold.new() }
	cameras[player] = own
	CameraHold.take(own.hold, reason)
	player.DevTouchCameraMode = Enum.DevTouchCameraMovementMode.Classic
	player.DevComputerCameraMode = Enum.DevComputerCameraMovementMode.Classic
end

-- Cette méthode permet de rendre au joueur ses réglages de caméra, un peu après la fin de `reason`, si rien d'autre ne la tient.
local function freeCamera(player: Player, reason: string)
	local own = cameras[player]
	if not own then
		return
	end
	local mark = CameraHold.mark(own.hold, reason)
	task.wait(SETTLE)
	if cameras[player] == own and CameraHold.free(own.hold, reason, mark) then
		player.DevTouchCameraMode, player.DevComputerCameraMode = own.touch, own.computer
		cameras[player] = nil
	end
end

-- Joueurs qui ont déjà eu un personnage : le suivant est une réapparition
local hasLived: { [Player]: boolean } = {}

-- Cette méthode permet de suivre la vie d'un personnage qui vient d'apparaître : sa mort est un KO, sa réapparition un réveil (Sim.die, Sim.respawn).
local function onCharacter(player: Player, character: Model)
	if hasLived[player] then
		sim:respawn(player.UserId)
	end
	hasLived[player] = true
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if humanoid then
		humanoid.Died:Connect(function()
			sim:die(player.UserId)
		end)
	end
end

-- Cette méthode permet d'accueillir un joueur lorsqu'il se connecte : il ne joue qu'une fois sa sauvegarde chargée.
local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
	settle(player, sim:claim(player.UserId))
	local state = saves:join(player)
	if state then
		if ready[player] then
			sim:arrive(player.UserId)
		end
		checkout:join(player)
		publish(player, state)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(function(player)
	ready[player], hasLived[player], cameras[player] = nil, nil, nil
	checkout:leave(player)
	saves:leave(player)
	-- Le même compte vient de se reconnecter : l'atelier reste le sien
	for _, other in Players:GetPlayers() do
		if other ~= player and other.UserId == player.UserId then
			return
		end
	end
	-- Parti avant la fin de son chargement, il n'est jamais entré dans la partie
	sim:release(player.UserId)
end)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Remotes.Ready.OnServerEvent:Connect(function(player)
	if ready[player] then
		return
	end
	-- Une publicité peut encore couvrir l'écran après le chargement : l'accueil attend que le joueur soit vraiment là
	-- (`any` : plus récent que nos définitions de types)
	while player.Parent and (player :: any).Presence ~= (Enum :: any).PlayerPresence.Connected do
		player:GetPropertyChangedSignal("Presence"):Wait()
	end
	if not player.Parent or ready[player] then
		return
	end
	ready[player] = true
	-- Sauvegarde encore en chargement : `flush` enverra tout dès son arrivée, car tout y est marqué comme modifié
	sim:arrive(player.UserId)
	local state = sim.players[player.UserId]
	if state then
		Remotes.Drawings:FireClient(player, state.page:describeAll(), state.page.field.id)
		Remotes.Events:FireClient(player, { { type = "field", playerId = player.UserId, field = state.page.field.id } })
		Remotes.Scenery:FireClient(player, Scenery.drain(state.scenery, true))
	end
end)

Remotes.Stroke.OnServerEvent:Connect(function(player, x, z, dirX, dirZ)
	local isValid = type(x) == "number" and type(z) == "number" and type(dirX) == "number" and type(dirZ) == "number"
	-- Joueur à terre : le coup ne compte pas, quoi qu'en dise le client
	if isValid and PaintHold.isUp(player.Character) then
		sim:stroke(player.UserId, x, z, dirX, dirZ)
	end
end)

Remotes.Road.OnServerEvent:Connect(function(player, list)
	if PaintHold.isUp(player.Character) then
		sim:pave(player.UserId, list)
	end
end)

Remotes.Collection.OnServerEvent:Connect(function(player, action, a, b)
	sim:request(player.UserId, action, a, b)
end)

Remotes.Store.OnServerEvent:Connect(function(player, id)
	checkout:buy(player, id)
end)

Remotes.Talk.OnServerEvent:Connect(function(player, action, questId)
	sim:talk(player.UserId, action, questId)
end)

-- Cette méthode permet de relever la position des joueurs avant un pas de simulation.
local function readPositions()
	for _, player in Players:GetPlayers() do
		local state = sim.players[player.UserId]
		local root = player.Character and player.Character.PrimaryPart
		if state and root then
			sim:locate(state, root.Position.X, root.Position.Y - FEET, root.Position.Z)
			-- Ses chaussures : le serveur seul règle sa marche, après un achat comme après une chute
			local humanoid = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
			local speed = Upgrades.walkSpeed(state.wallet.ShoeTier)
			if humanoid and math.abs(humanoid.WalkSpeed - speed) > 0.01 then
				humanoid.WalkSpeed = speed
			end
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
				-- Les autres pages aussi : on les voit de loin
				for id, page in state.pages do
					if next(page.changed) ~= nil then
						Remotes.Drawings:FireClient(player, page:drainChanges(), id)
					end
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
			local isLaunched = (event.type == "sling" or event.type == "lift") and event.ok
				or event.type == "sneeze" and event.flies
				or event.type == "caught"
				or event.type == "glideUp"
			if isLaunched and event.playerId == player.UserId then
				-- Le lieu d'arrivée se charge pendant le vol
				task.spawn(player.RequestStreamAroundAsync, player, Vector3.new(event.toX, event.toY, event.toZ))
				if event.type == "sneeze" then
					-- Il ne l'a pas demandé : sa caméra regarde toujours du même côté, même au téléphone
					holdCamera(player, "flight")
					task.delay(event.seconds, freeCamera, player, "flight")
				end
			elseif event.type == "ko" and event.playerId == player.UserId and player.RespawnLocation then
				-- Son atelier se charge pendant qu'il est à terre
				task.spawn(player.RequestStreamAroundAsync, player, player.RespawnLocation.Position)
				holdCamera(player, "ko")
			elseif event.type == "home" and event.playerId == player.UserId and player.Character then
				standAtHome(player.Character, sim.players[player.UserId].workshop)
			elseif
				(event.type == "glideHome" or event.type == "cityBack" and event.isHard)
				and event.playerId == player.UserId
				and player.Character
			then
				player.Character:PivotTo(CFrame.new(event.x, event.y + FEET + 0.5, event.z))
			elseif event.type == "skyHome" and event.playerId == player.UserId and player.Character then
				player.Character:PivotTo(CFrame.new(Sky.START.x, Sky.Y + FEET + 0.5, Sky.START.z))
			elseif event.type == "wake" and event.playerId == player.UserId and player.Character then
				standAtHome(player.Character, sim.players[player.UserId].workshop)
				task.spawn(freeCamera, player, "ko")
			end
			if PUBLIC[event.type] or event.playerId == player.UserId then
				table.insert(list, event)
			end
			if event.playerId == player.UserId and sim.players[player.UserId] then
				if event.type == "poured" then
					logPace(player, sim.players[player.UserId], "jars poured")
				elseif event.type == "turn" then
					logPace(player, sim.players[player.UserId], "page turned")
				elseif event.type == "quest" then
					logPace(player, sim.players[player.UserId], `quest {event.id} done`)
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
		if Sky.isOn() and math.floor(sim.now) ~= workspace:GetAttribute("StormSecond") then
			-- L'horloge de l'orage, une fois par seconde : tous le voient au même endroit (client/RoadView)
			workspace:SetAttribute("StormSecond", math.floor(sim.now))
			workspace:SetAttribute("StormClock", sim.now)
		end
	end
	-- À chaque image : un coup de pinceau reçu se voit sans attendre le prochain pas
	flush()
end)
