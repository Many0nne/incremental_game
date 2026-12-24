-- Faux Roblox pour tester les sauvegardes : une horloge simulée, un DataStore et une messagerie partagés par plusieurs
-- serveurs, dont chacun charge son propre exemplaire du vrai ProfileStore et du vrai code de src/.
local serde = require("@lune/serde")

local FRAME = 0.1
-- Durée d'une requête, et délai d'un message entre serveurs
local REQUEST_SECONDS, MESSAGE_SECONDS = 0.3, 0.5
local EPOCH = 1800000000

local Cloud = {}
Cloud.__index = Cloud

local Server = {}
Server.__index = Server

-- Cette méthode permet de créer un nuage vide ; un test y règle ensuite `fail` (message d'erreur renvoyé à une requête,
-- ou nil) et `muted` (messages entre serveurs perdus).
function Cloud.new()
	return setmetatable({
		-- Pas zéro : ProfileStore compare des dates à 0 pour dire « jamais »
		now = 1000,
		servers = {},
		-- [DataStore] = { [clé] = { json, version, userIds } }
		stores = {},
		subscribers = {},
		writes = 0,
		requests = 0,
		fail = nil :: ((op: string, server: any) -> string?)?,
		muted = false,
	}, Cloud)
end

-- Cette méthode permet de refuser ce que le vrai DataStore refuse : NaN, infinis, fonctions, tables mixtes ou à trous.
local function checkStorable(value, path: string)
	local kind = type(value)
	if kind == "number" then
		assert(value == value and math.abs(value) < math.huge, `{path} : nombre non enregistrable`)
	elseif kind == "table" then
		local count = 0
		for key, child in value do
			count += 1
			assert(type(key) == "string" or type(key) == "number", `{path} : clé {type(key)}`)
			checkStorable(child, `{path}.{key}`)
		end
		assert(#value == 0 or #value == count, `{path} : table mixte ou à trous`)
	else
		assert(kind == "string" or kind == "boolean", `{path} : {kind} non enregistrable`)
	end
end

-- Cette méthode permet de lire directement le contenu d'une clé lorsqu'un test vérifie ce qui est enregistré.
function Cloud:peek(store: string, key: string)
	local entry = (self.stores[store] or {})[key]
	return entry and serde.decode("json", entry.json)
end

-- Cette méthode permet de déposer un contenu dans une clé lorsqu'un test part d'une sauvegarde existante.
function Cloud:poke(store: string, key: string, value: any)
	checkStorable(value, key)
	self.stores[store] = self.stores[store] or {}
	self.stores[store][key] = { json = serde.encode("json", value), version = 1, userIds = {} }
end

-- Cette méthode permet de faire passer le temps pour tous les serveurs vivants, image par image.
function Cloud:advance(seconds: number)
	for _ = 1, math.ceil(seconds / FRAME) do
		self.now += FRAME
		for _, server in self.servers do
			server:frame()
		end
	end
end

-- Cette méthode permet d'attendre une condition au plus `seconds` secondes ; renvoie le temps passé, ou une erreur.
function Cloud:waitFor(seconds: number, what: string, condition: () -> any): number
	local start = self.now
	while not condition() do
		if self.now - start > seconds then
			error(`toujours pas après {seconds} s : {what}`, 2)
		end
		self:advance(FRAME)
	end
	return self.now - start
end

-- Cette méthode permet de fabriquer un DataStore vu par un serveur : chaque requête dure un moment et peut échouer.
local function fakeStore(cloud, server, name: string)
	cloud.stores[name] = cloud.stores[name] or {}
	local entries = cloud.stores[name]

	-- Cette méthode permet de faire patienter le serveur, puis d'échouer si le test l'a demandé.
	local function request(op: string)
		cloud.requests += 1
		server.task.wait(REQUEST_SECONDS)
		local message = cloud.fail and cloud.fail(op, server)
		if message then
			error(message, 0)
		end
	end

	local store = {}
	function store.UpdateAsync(_, key: string, transform)
		request("UpdateAsync")
		local entry = entries[key]
		local info = {
			GetUserIds = function()
				return if entry then entry.userIds else {}
			end,
		}
		local value, userIds = transform(entry and serde.decode("json", entry.json), entry and info)
		if value == nil then
			return nil
		end
		checkStorable(value, key)
		local json = serde.encode("json", value)
		entries[key] = { json = json, version = (if entry then entry.version else 0) + 1, userIds = userIds or {} }
		cloud.writes += 1
		return serde.decode("json", json), info
	end
	function store.SetAsync(_, key: string, value: any)
		request("SetAsync")
		entries[key] = { json = serde.encode("json", value), version = 1, userIds = {} }
	end
	return store
end

-- Cette méthode permet de démarrer un serveur : son horloge, ses services, ProfileStore, une partie et ses sauvegardes.
-- `options.studio` : serveur de test dans Studio ; `options.deep` : le chiffre à donner à la porte de The Deep End, celui du jeu sinon.
function Cloud:server(Loader, options: { studio: boolean?, deep: number? }?)
	local cloud = self
	local server = setmetatable({
		cloud = cloud,
		jobId = `job-{#cloud.servers + 1}`,
		isAlive = true,
		queue = {},
		heartbeat = {},
		onClose = {},
		log = {},
		errors = {},
	}, Server)

	-- Cette méthode permet de lancer ou de reprendre un fil en notant ses erreurs, que le test doit voir.
	local function resume(thread, ...)
		local ok, message = coroutine.resume(thread, ...)
		if not ok then
			table.insert(server.errors, `{message}\n{debug.traceback(thread)}`)
		end
	end
	server.task = {
		spawn = function(target, ...)
			local thread = if type(target) == "thread" then target else coroutine.create(target)
			resume(thread, ...)
			return thread
		end,
		wait = function(seconds: number?)
			local start = cloud.now
			table.insert(server.queue, { at = start + math.max(seconds or 0, FRAME / 2), thread = coroutine.running() })
			coroutine.yield()
			return cloud.now - start
		end,
	}
	server.resume = resume

	-- Cette méthode permet de garder les messages de la console lorsqu'un test les vérifie.
	local function record(...)
		local words = table.pack(...)
		for index = 1, words.n do
			words[index] = tostring(words[index])
		end
		table.insert(server.log, table.concat(words, " "))
	end

	local guid = 0
	local services = {
		DataStoreService = {
			GetDataStore = function(_, name: string)
				return fakeStore(cloud, server, name)
			end,
		},
		HttpService = {
			GenerateGUID = function()
				guid += 1
				return `{server.jobId}-{guid}`
			end,
		},
		MessagingService = {
			SubscribeAsync = function(_, topic: string, callback)
				local subscriber = { topic = topic, callback = callback, server = server }
				cloud.subscribers[subscriber] = true
				return {
					Disconnect = function()
						cloud.subscribers[subscriber] = nil
					end,
				}
			end,
			PublishAsync = function(_, topic: string, data)
				server.task.wait(MESSAGE_SECONDS)
				for subscriber in table.clone(cloud.subscribers) do
					if subscriber.topic == topic and subscriber.server.isAlive and not cloud.muted then
						subscriber.server.task.spawn(subscriber.callback, { Data = data })
					end
				end
			end,
		},
		RunService = {
			IsStudio = function()
				return (options and options.studio) == true
			end,
			Heartbeat = {
				Connect = function(_, callback)
					table.insert(server.heartbeat, callback)
				end,
			},
		},
	}
	local loader
	loader = Loader.new(services, {
		game = {
			PlaceId = 1,
			JobId = server.jobId,
			GetService = function(_, name: string)
				return loader.game:GetService(name)
			end,
			BindToClose = function(_, callback)
				table.insert(server.onClose, callback)
			end,
		},
		script = { Name = "ProfileStore" },
		task = server.task,
		os = {
			clock = function()
				return cloud.now
			end,
			time = function()
				return math.floor(EPOCH + cloud.now)
			end,
		},
		print = record,
		warn = record,
		Instance = {
			new = function()
				return { SetExperimentalFeatures = function() end }
			end,
		},
	})
	server.loader = loader
	if options and options.deep then
		loader:require("src/shared/Zones").BY_ID.deep.need = options.deep
	end
	server.library = loader:require("vendor/ProfileStore")
	server.sim = loader:require("src/server/Sim").new(function()
		return 0.5
	end)
	server.PlayerSaves = loader:require("src/server/PlayerSaves")
	server.saves = server.PlayerSaves.new(server.library, server.sim, "PlayerData")
	table.insert(cloud.servers, server)
	return server
end

-- Cette méthode permet de faire vivre un serveur pendant une image : fils arrivés à échéance, puis Heartbeat.
function Server:frame()
	if not self.isAlive then
		return
	end
	local due, later = {}, {}
	for _, item in self.queue do
		table.insert(if item.at <= self.cloud.now + 1e-6 then due else later, item)
	end
	self.queue = later
	for _, item in due do
		self.resume(item.thread)
	end
	for _, callback in self.heartbeat do
		callback(FRAME)
	end
end

-- Cette méthode permet de connecter un joueur (PlayerAdded) ; un renvoi le déconnecte, comme dans Roblox.
function Server:connect(userId: number)
	local player = { UserId = userId, Name = `Player{userId}`, isHere = true }
	player.Kick = function(_, message: string)
		player.kicked = message
		self.task.spawn(function()
			self.task.wait()
			self:disconnect(player)
		end)
	end
	self.task.spawn(function()
		player.state = self.saves:join(player)
		player.isAnswered = true
	end)
	return player
end

-- Cette méthode permet de déconnecter un joueur (PlayerRemoving).
function Server:disconnect(player)
	if player.isHere then
		player.isHere = false
		self.saves:leave(player)
	end
end

-- Cette méthode permet de couper un serveur net, sans rien enregistrer, comme lors d'un plantage.
function Server:crash()
	self.isAlive = false
end

-- Cette méthode permet de fermer un serveur (BindToClose) ; renvoie la durée, qui doit tenir dans les 30 s de Roblox.
function Server:shutdown(): number
	local left = #self.onClose
	for _, callback in self.onClose do
		self.task.spawn(function()
			callback()
			left -= 1
		end)
	end
	local seconds = self.cloud:waitFor(60, "fermeture du serveur", function()
		return left == 0
	end)
	self.isAlive = false
	return seconds
end

return Cloud
