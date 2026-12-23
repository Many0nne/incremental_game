-- Simulation complète d'une partie, sans service Roblox : le serveur l'alimente (positions, coups de pinceau) et
-- transmet ses événements aux clients ; les tests Lune la font tourner avec un joueur simulé.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Boost = require(Shared:WaitForChild("Boost"))
local Drawings = require(Shared:WaitForChild("Drawings"))
local Layout = require(Shared:WaitForChild("Layout"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))

local Server = ServerScriptService:WaitForChild("Server")
local Brush = require(Server:WaitForChild("Brush"))
local Page = require(Server:WaitForChild("Page"))
local Quests = require(Server:WaitForChild("Quests"))
local Scenery = require(Server:WaitForChild("Scenery"))
local Troop = require(Server:WaitForChild("Troop"))
local Wallet = require(Server:WaitForChild("Wallet"))

local Sim = {}
Sim.__index = Sim

-- Cette méthode permet de démarrer une partie vide lorsque le serveur (ou un test) se lance.
function Sim.new(random: () -> number)
	return setmetatable({ now = 0, random = random, players = {}, events = {} }, Sim)
end

-- Cette méthode permet de noter un événement à transmettre aux clients lorsqu'il se passe quelque chose de visible ; la
-- quête de son joueur en tient compte.
function Sim:emit(event)
	table.insert(self.events, event)
	local player = self.players[event.playerId]
	if player then
		Quests.notify(player.quests, event)
	end
end

-- Cette méthode permet de récupérer puis d'oublier les événements lorsque le serveur les envoie.
function Sim:drainEvents()
	local events = self.events
	self.events = {}
	return events
end

-- Cette méthode permet d'accueillir un joueur avec son premier gribouillis lorsqu'il rejoint le serveur.
function Sim:addPlayer(id: number)
	local player = {
		id = id,
		x = Layout.SPAWN.x,
		z = Layout.SPAWN.z,
		wallet = Wallet.new(),
		page = Page.new(self.random),
		scenery = Scenery.new(),
		pagesTurned = 0,
		quests = Quests.new(),
		-- Grands dessins finis au moins une fois : leur affiche est sur le mur
		posters = {},
		-- Accueil d'un nouveau joueur, jusqu'à son premier coup de pinceau sur un dessin ; `since` : instant où il voit la
		-- page, `step` : aides déjà données
		welcome = { since = nil, step = 0 },
		-- Position au pas précédent, et fin du dernier saut de rampe
		lastX = Layout.SPAWN.x,
		lastZ = Layout.SPAWN.z,
		boostUntil = 0,
		boostSpeed = 0,
		scribbles = {},
		rains = {},
		beatStacks = 0,
		beatUntil = 0,
		nextStrokeAt = 0,
		lastStrokeAt = -math.huge,
		-- Mesures de rythme : premier coup, premier retour, premier achat, encre par origine, temps sans rien à peindre
		stats = {
			ink = { brush = 0, scribble = 0, rain = 0 },
			effects = { beat = 0, rain = 0 },
			lost = 0,
			doubles = 0,
			pops = 0,
			pageTurns = {},
			quests = {},
			onPage = 0,
			blank = 0,
			blankRun = 0,
			blankLongest = 0,
			turning = 0,
		},
	}
	self.players[id] = player
	self:syncTroop(player)
	return player
end

-- Cette méthode permet de commencer l'accueil lorsqu'un nouveau joueur voit enfin la page : le crayon la trace sous ses
-- yeux, en commençant par un crâne devant lui. Sans effet sur un joueur qui revient.
function Sim:arrive(id: number)
	local player = self.players[id]
	if player and player.welcome and not player.welcome.since then
		player.welcome.since = self.now
		player.page:layout(self.now, player.x, player.z, true)
	end
end

-- Cette méthode permet d'oublier un joueur, sa page et sa troupe lorsqu'il quitte le serveur.
function Sim:removePlayer(id: number)
	self.players[id] = nil
end

-- Cette méthode permet d'ajouter les gribouillis manquants lorsque le joueur vient d'en acheter un.
function Sim:syncTroop(player)
	for index = #player.scribbles + 1, player.wallet.Scribbles do
		table.insert(player.scribbles, Troop.new(index, player.x, player.z))
	end
end

-- Cette méthode permet de connaître la vitesse de la troupe (1 = normale) lorsque des boombox sont actives.
function Sim:troopPace(player): number
	return 1 + player.beatStacks * Balance.beat.speedPerStack
end

-- Cette méthode permet de déclencher l'effet d'un dessin lorsqu'il vient d'être fini : boombox ou pluie de peinture.
function Sim:trigger(player, item)
	local effect = Drawings.KINDS[item.kind].effect
	if effect then
		player.stats.effects[effect] += 1
	end
	if effect == "beat" then
		player.beatStacks = math.min(player.beatStacks + 1, Balance.beat.maxStacks)
		player.beatUntil = self.now + Balance.beat.seconds
		self:emit({ type = "beat", playerId = player.id, x = item.x, z = item.z, stacks = player.beatStacks })
	elseif effect == "rain" then
		local rain = Balance.rain
		table.insert(
			player.rains,
			{ x = item.x, z = item.z, untilAt = self.now + rain.seconds, nextAt = self.now + 0.6 }
		)
		self:emit({ type = "rain", playerId = player.id, x = item.x, z = item.z, seconds = rain.seconds })
	end
end

-- Cette méthode permet de tourner la page lorsque la dernière zone du grand dessin est finie : l'encre des dessins en
-- cours est rendue, et la page paie sa récompense en pièces, à la mesure de ses petits dessins.
function Sim:turnPage(player)
	for _, scribble in player.scribbles do
		Troop.release(scribble)
	end
	local big = player.page.big
	local isNew = not player.posters[big]
	player.posters[big] = true
	local refund = Wallet.addInk(player.wallet, player.page:startTurn(self.now, player.posters))
	player.stats.ink.brush += refund
	table.clear(player.rains)
	player.pagesTurned += 1
	-- `workOf` vaut encore pour la page finie : son numéro ne change qu'à l'arrivée de la suivante
	local ink = Balance.page.turnCoins * player.page:workOf("small") * Balance.page.inkPerWork
	local coins = ink * Balance.workshop.coinsPerInk * Balance.testCoinMultiplier
	player.wallet.Coins += coins
	table.insert(player.stats.pageTurns, self.now)
	self:emit({ type = "turn", playerId = player.id, pages = player.pagesTurned, coins = coins, big = big })
	if isNew then
		self:emit({ type = "poster", playerId = player.id, id = big })
	end
end

-- Cette méthode permet de peindre un dessin d'un joueur et de le payer lorsqu'il est fini ; `source` vaut "brush",
-- "scribble" ou "rain". Renvoie vrai si le dessin vient d'être fini.
function Sim:paint(player, index: number, work: number, source: string): boolean
	local item = player.page.items[index]
	local ink, double = player.page:paint(index, work, source, self.now)
	if source == "brush" then
		-- Il a compris le geste : l'accueil est fini
		player.welcome = nil
	end
	if not ink then
		return false
	end
	local stored = Wallet.addInk(player.wallet, ink)
	local stats = player.stats
	-- Répartition mesurée par couches peintes ; le bonus de peinture fraîche revient à qui finit le dessin
	local kept = stored / ink
	local bonus = if double then ink * (1 - 1 / Balance.page.freshMultiplier) else 0
	for author, painted in item.by do
		stats.ink[author] += painted * Balance.page.inkPerWork * kept
	end
	stats.ink[source] += bonus * kept
	stats.lost += ink - stored
	stats.pops += 1
	stats.firstPopAt = stats.firstPopAt or self.now
	if double then
		stats.doubles += 1
	end
	self:emit({
		type = "pop",
		playerId = player.id,
		index = index,
		kind = item.kind,
		ink = stored,
		double = double,
		source = source,
		full = stored < ink,
	})
	if item.zone then
		if player.page:isComplete() then
			self:turnPage(player)
		end
	else
		self:trigger(player, item)
	end
	return true
end

-- Cette méthode permet de colorier le décor lorsqu'un coup de pinceau tombe à côté de la page, sur une silhouette.
function Sim:strokeScenery(player, tipX: number, tipZ: number)
	local index = Layout.sceneryAt(tipX, tipZ, Balance.sceneryReach)
	if not index then
		return
	end
	local result = Scenery.paint(player.scenery, index, player.wallet, player.pagesTurned)
	if result ~= "done" then
		self:emit({ type = "scenery", playerId = player.id, index = index, result = result })
	end
end

-- Cette méthode permet d'appliquer un coup de pinceau demandé par un client lorsqu'il est plausible : cadence
-- respectée et position proche de celle que voit le serveur. Renvoie faux si le coup est refusé.
function Sim:stroke(id: number, x: number, z: number, dirX: number, dirZ: number): boolean
	local player = self.players[id]
	local length = math.sqrt(dirX * dirX + dirZ * dirZ)
	-- `not (a <= b)` écarte aussi les NaN envoyés par un client malveillant
	if not player or not (length > 0.01 and length < 10) then
		return false
	end
	local drift = Balance.stroke.maxDrift
	if self.now < player.boostUntil then
		drift += player.boostSpeed * Balance.boost.lagSeconds
	end
	if not ((x - player.x) ^ 2 + (z - player.z) ^ 2 <= drift ^ 2) then
		return false
	end
	if self.now < player.nextStrokeAt - Balance.stroke.earlyTolerance then
		return false
	end
	player.nextStrokeAt = math.max(self.now, player.nextStrokeAt) + Upgrades.strokeInterval(player.wallet.BrushNotch)
	player.lastStrokeAt = self.now
	player.stats.startedAt = player.stats.startedAt or self.now

	dirX, dirZ = dirX / length, dirZ / length
	local tier = player.wallet.BrushTier
	local targets = Brush.targets(player.page, tier, x, z, dirX, dirZ)
	for _, index in targets do
		self:paint(player, index, Balance.brushes[tier].work, "brush")
	end
	if #targets == 0 then
		self:strokeScenery(player, Brush.tip(x, z, dirX, dirZ))
	end
	return true
end

-- Cette méthode permet d'acheter le palier suivant lorsque le joueur valide un présentoir de l'atelier.
function Sim:buy(id: number, kind: string): (boolean, string?)
	local player = self.players[id]
	if not player then
		return false, "unknown"
	end
	if not Layout.inside(Layout.WORKSHOP, player.x, player.z) then
		return false, "far"
	end
	local ok, reason = Wallet.buy(player.wallet, kind)
	if ok then
		player.stats.firstBuyAt = player.stats.firstBuyAt or self.now
		self:syncTroop(player)
	end
	self:emit({ type = "buy", playerId = id, kind = kind, ok = ok, reason = reason })
	return ok, reason
end

-- Cette méthode permet de faire tomber la pluie d'une bombe de peinture : elle arrose au hasard les dessins autour, et
-- compte comme un travail de la troupe (double sur la peinture fraîche).
function Sim:stepRains(player)
	local settings = Balance.rain
	for at = #player.rains, 1, -1 do
		local rain = player.rains[at]
		while rain and self.now >= rain.nextAt and rain.nextAt < rain.untilAt do
			rain.nextAt += settings.interval
			local near = player.page:near(rain.x, rain.z, settings.radius)
			if #near > 0 then
				local pick = near[math.floor(self.random() * #near) + 1]
				-- En couches entières : l'encre et les pièces ne comptent pas de fractions
				local work = math.max(1, math.round(settings.work * player.page:workOf("small")))
				self:paint(player, pick.index, work, "rain")
			end
			-- Une goutte peut finir le grand dessin : la page tourne et emporte ses pluies
			rain = player.rains[at]
		end
		if rain and self.now >= rain.untilAt then
			table.remove(player.rains, at)
		end
	end
end

-- Cette méthode permet de verser l'encre lorsque le joueur se tient devant la cuve de l'atelier.
function Sim:stepPour(player, dt: number)
	if not Layout.inside(Layout.POUR, player.x, player.z) then
		Wallet.stopPour(player.wallet)
		return
	end
	local had = player.wallet.Ink
	Wallet.pour(player.wallet, dt)
	if had > 0 then
		player.stats.firstReturnAt = player.stats.firstReturnAt or self.now
		if player.wallet.Ink == 0 then
			self:emit({ type = "poured", playerId = player.id })
		end
	end
end

-- Cette méthode permet d'aider un nouveau joueur qui ne peint toujours pas : une aide de plus à chaque palier.
function Sim:stepWelcome(player)
	local welcome = player.welcome
	local after = welcome and Balance.welcome.helpAt[welcome.step + 1]
	if after and welcome.since and self.now - welcome.since >= after then
		welcome.step += 1
		self:emit({ type = "help", playerId = player.id, step = welcome.step, index = Page.WELCOME_SLOT })
	end
end

-- Cette méthode permet de lancer le joueur lorsqu'il franchit une rampe qu'il a coloriée.
function Sim:stepBoost(player)
	local fromX, fromZ = player.lastX, player.lastZ
	player.lastX, player.lastZ = player.x, player.z
	if self.now < player.boostUntil then
		return
	end
	for index, spot in Layout.SCENERY do
		local side = if spot.kind == "ramp" and player.scenery[index].fill >= 1
			then Boost.crosses(spot, fromX, fromZ, player.x, player.z)
			else nil
		if side then
			local launch = Boost.launch(spot, side)
			player.boostUntil = self.now + launch.seconds + Balance.boost.graceSeconds
			player.boostSpeed = launch.speed
			self:emit({ type = "boost", playerId = player.id, index = index, side = side })
			return
		end
	end
end

-- Cette méthode permet de payer la quête en cours lorsque le joueur la rend à son personnage.
function Sim:stepQuest(player)
	local quest = Quests.step(player.quests, player, self.now)
	if quest then
		local coins = (Balance.quests.coins[quest.id] or 0) * Balance.testCoinMultiplier
		player.wallet.Coins += coins
		table.insert(player.stats.quests, { id = quest.id, at = self.now })
		self:emit({ type = "quest", playerId = player.id, id = quest.id, coins = coins })
	end
end

-- Cette méthode permet de mesurer le temps passé sur la page sans rien à peindre à portée : la crainte du testeur.
function Sim:measureBlank(player, dt: number)
	local stats = player.stats
	-- L'attente du départ (chargement, lecture de la consigne) ne compte pas
	if not stats.startedAt or not Layout.onPage(player.x, player.z) then
		stats.blankRun = 0
		return
	end
	stats.onPage += dt
	if #player.page:near(player.x, player.z, Balance.page.handyDistance) > 0 then
		stats.blankRun = 0
		return
	end
	stats.blank += dt
	stats.blankRun += dt
	stats.blankLongest = math.max(stats.blankLongest, stats.blankRun)
	if player.page.turnAt then
		stats.turning += dt
	end
end

-- Cette méthode permet d'avancer toute la partie de `dt` secondes : page, boombox, gribouillis, pluies, versement.
function Sim:step(dt: number)
	self.now += dt
	for _, player in self.players do
		local kinds, count = Quests.wanted(player.quests)
		player.page:want(kinds, count, self.now, player.x, player.z)
		if player.page:step(self.now, #player.scribbles, player.x, player.z) then
			self:emit({ type = "page", playerId = player.id, number = player.page.number })
		end
		if player.beatStacks > 0 and self.now >= player.beatUntil then
			player.beatStacks = 0
		end
		for _, scribble in player.scribbles do
			Troop.step(self, player, scribble, dt)
		end
		self:stepRains(player)
		self:stepPour(player, dt)
		self:stepWelcome(player)
		self:stepBoost(player)
		self:stepQuest(player)
		self:measureBlank(player, dt)
	end
end

return Sim
