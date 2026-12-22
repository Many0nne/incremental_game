-- Simulation complète d'une partie, sans service Roblox : le serveur l'alimente (positions, coups de pinceau) et
-- transmet ses événements aux clients ; les tests Lune la font tourner avec un joueur simulé.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Layout = require(Shared:WaitForChild("Layout"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))

local Server = ServerScriptService:WaitForChild("Server")
local Brush = require(Server:WaitForChild("Brush"))
local Field = require(Server:WaitForChild("Field"))
local Troop = require(Server:WaitForChild("Troop"))
local Wallet = require(Server:WaitForChild("Wallet"))

local Sim = {}
Sim.__index = Sim

-- Cette méthode permet de démarrer une partie vide lorsque le serveur (ou un test) se lance.
function Sim.new(random: () -> number)
	return setmetatable({
		now = 0,
		random = random,
		players = {},
		events = {},
		nextBubbleId = 1,
	}, Sim)
end

-- Cette méthode permet de noter un événement à transmettre aux clients lorsqu'il se passe quelque chose de visible.
function Sim:emit(event)
	table.insert(self.events, event)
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
		field = Field.new(self.random, Balance.brushes[1].coats),
		scribbles = {},
		bubbles = {},
		cheerStacks = 0,
		cheerUntil = 0,
		nextStrokeAt = 0,
		lastStrokeAt = -math.huge,
		-- Mesures de rythme : premier coup, premier retour, premier achat, encre par origine
		stats = { ink = { brush = 0, scribble = 0, splash = 0 }, lost = 0, doubles = 0, pops = 0 },
	}
	self.players[id] = player
	self:syncTroop(player)
	return player
end

-- Cette méthode permet d'oublier un joueur, son champ et sa troupe lorsqu'il quitte le serveur.
function Sim:removePlayer(id: number)
	self.players[id] = nil
end

-- Cette méthode permet d'ajouter les gribouillis manquants lorsque le joueur vient d'en acheter un.
function Sim:syncTroop(player)
	for index = #player.scribbles + 1, player.wallet.Scribbles do
		table.insert(player.scribbles, Troop.new(index, player.x, player.z))
	end
end

-- Cette méthode permet de connaître la vitesse de la troupe (1 = normale) lorsque des hourras sont actifs.
function Sim:troopPace(player): number
	return 1 + player.cheerStacks * Balance.bubble.cheerSpeedPerStack
end

-- Cette méthode permet de peindre une fleur d'un joueur et de le payer lorsqu'elle est finie ; `source` vaut "brush",
-- "scribble" ou "splash". Renvoie vrai si la fleur vient d'éclater.
function Sim:paint(player, index: number, coats: number, source: string): boolean
	local ink, double, byBrush = player.field:paint(index, coats, source ~= "brush", self.now)
	if not ink then
		return false
	end
	local stored = Wallet.addInk(player.wallet, ink)
	local stats = player.stats
	-- Répartition mesurée par couches peintes ; le bonus de peinture fraîche revient à la troupe
	local brushShare = byBrush / ink
	stats.ink.brush += stored * brushShare
	stats.ink[if source == "brush" then "scribble" else source] += stored * (1 - brushShare)
	stats.lost += ink - stored
	stats.pops += 1
	if double then
		stats.doubles += 1
	end
	self:emit({
		type = "pop",
		playerId = player.id,
		cell = index,
		ink = stored,
		double = double,
		source = source,
		full = stored < ink,
	})
	return true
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
	if not ((x - player.x) ^ 2 + (z - player.z) ^ 2 <= Balance.stroke.maxDrift ^ 2) then
		return false
	end
	if self.now < player.nextStrokeAt - Balance.stroke.earlyTolerance then
		return false
	end
	player.nextStrokeAt = math.max(self.now, player.nextStrokeAt) + Upgrades.strokeInterval(player.wallet.BrushNotch)
	player.lastStrokeAt = self.now
	player.stats.startedAt = player.stats.startedAt or self.now

	local tier = player.wallet.BrushTier
	for _, index in Brush.targets(player.field, tier, x, z, dirX / length, dirZ / length) do
		self:paint(player, index, Balance.brushes[tier].coats, "brush")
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
		if kind == "brush" then
			player.field:setCoats(Balance.brushes[player.wallet.BrushTier].coats)
		end
	end
	self:emit({ type = "buy", playerId = id, kind = kind, ok = ok, reason = reason })
	return ok, reason
end

-- Cette méthode permet de lâcher une bulle lorsqu'un gribouillis a fini assez de fleurs et que la place le permet.
function Sim:maybeDropBubble(player, scribble, x: number, z: number)
	local settings = Balance.bubble
	if scribble.finishes < settings.finishesPerDrop or self.now < scribble.nextBubbleAt then
		return
	end
	local count = 0
	for _ in player.bubbles do
		count += 1
	end
	if count >= settings.maxPerPlayer then
		return
	end
	local kinds = Balance.scribbles[scribble.index].bubbles
	local kind = kinds[scribble.drops % #kinds + 1]
	scribble.drops += 1
	scribble.finishes = 0
	scribble.nextBubbleAt = self.now + settings.cooldown
	local id = self.nextBubbleId
	self.nextBubbleId += 1
	player.bubbles[id] = { kind = kind, x = x, z = z, expiresAt = self.now + settings.lifetime }
	self:emit({ type = "bubble", playerId = player.id, id = id, kind = kind, x = x, z = z, seconds = settings.lifetime })
end

-- Cette méthode permet de déclencher le pouvoir d'une bulle lorsque son joueur l'attrape. L'éclaboussure compte comme
-- un travail de la troupe : elle paie double sur la peinture fraîche.
function Sim:takeBubble(player, bubble)
	local settings = Balance.bubble
	if bubble.kind == "splash" then
		for _, near in player.field:near(bubble.x, bubble.z, settings.splashRadius) do
			self:paint(player, near.index, player.field.cells[near.index].layers, "splash")
		end
	else
		player.cheerStacks = math.min(player.cheerStacks + 1, settings.cheerMaxStacks)
		player.cheerUntil = self.now + settings.cheerSeconds
	end
end

-- Cette méthode permet de faire expirer ou ramasser les bulles d'un joueur lorsque le temps avance.
function Sim:stepBubbles(player)
	local pickup = Balance.bubble.pickupRadius ^ 2
	local taken = {}
	for id, bubble in player.bubbles do
		local touched = (bubble.x - player.x) ^ 2 + (bubble.z - player.z) ^ 2 <= pickup
		if touched or self.now >= bubble.expiresAt then
			player.bubbles[id] = nil
			self:emit({ type = "bubbleGone", playerId = player.id, id = id, taken = touched })
			if touched then
				table.insert(taken, bubble)
			end
		end
	end
	for _, bubble in taken do
		self:takeBubble(player, bubble)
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

-- Cette méthode permet d'avancer toute la partie de `dt` secondes : fleurs, hourras, gribouillis, bulles, versement.
function Sim:step(dt: number)
	self.now += dt
	for _, player in self.players do
		player.field:step(self.now)
		if player.cheerStacks > 0 and self.now >= player.cheerUntil then
			player.cheerStacks = 0
		end
		for _, scribble in player.scribbles do
			Troop.step(self, player, scribble, dt)
		end
		self:stepBubbles(player)
		self:stepPour(player, dt)
	end
end

return Sim
