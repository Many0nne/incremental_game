-- Sauvegardes des joueurs présents : ouvre celle d'un joueur avant de le faire entrer dans la simulation, l'enregistre
-- pendant qu'il joue, à son départ et à la fermeture du serveur. ProfileStore (vendor/) tient le verrou de session, les
-- reprises et les limites de requêtes ; SaveFormat décide du contenu.
local ServerScriptService = game:GetService("ServerScriptService")

local SaveFormat = require(ServerScriptService:WaitForChild("Server"):WaitForChild("SaveFormat"))

local PlayerSaves = {}
PlayerSaves.__index = PlayerSaves

-- Un serveur qui plante perd environ ce temps de jeu ; 0,5 requête par minute et par joueur, pour 40 permises
PlayerSaves.AUTO_SAVE_SECONDS = 120
-- ProfileStore reprend le verrou d'un serveur muet au bout de 45 s environ : l'attente doit durer plus longtemps
PlayerSaves.LOAD_SECONDS = 75
-- Attente du dernier enregistrement d'un joueur qui revient tout de suite sur le même serveur
PlayerSaves.LAST_SAVE_SECONDS = 30
-- Un achat en Robux s'écrit tout de suite ; en cas d'échec, on réessaie à ce rythme. Joueur parti, on attend son dernier enregistrement tant de secondes
PlayerSaves.RECEIPT_RETRY = 10
PlayerSaves.RECEIPT_PATIENCE = 120

PlayerSaves.MESSAGES = {
	failed = "We couldn't load your save, so we stopped here to keep it safe. Please rejoin in a minute!",
	newer = "This server is running an older version of the game. Please rejoin to get your save back!",
	unreadable = "We couldn't read your save. Nothing was erased, please try again later!",
	elsewhere = "Your save was opened on another server, so this session ended. Please rejoin!",
}

-- Cette méthode permet de préparer les sauvegardes lorsque le serveur démarre ; `library` : ProfileStore, `name` : nom du
-- DataStore.
function PlayerSaves.new(library, sim, name: string)
	library.SetConstant("AUTO_SAVE_PERIOD", PlayerSaves.AUTO_SAVE_SECONDS)
	local self = setmetatable({
		library = library,
		store = library.New(name),
		sim = sim,
		-- [UserId] = partie ouverte
		sessions = {},
		-- [Player] = vrai pendant son chargement
		loading = {},
		-- [UserId] = partie quittée dont le dernier enregistrement n'est pas confirmé
		unsaved = {},
		-- [clé] = vrai si ProfileStore y a trouvé autre chose qu'une sauvegarde
		overwritten = {},
	}, PlayerSaves)
	library.OnOverwrite:Connect(function(_, key)
		self.overwritten[key] = true
	end)
	return self
end

-- Cette méthode permet d'obtenir la sauvegarde verrouillée d'un joueur (cède), avec plusieurs essais tant qu'il est là ;
-- nil s'il est parti ou si le délai est passé.
function PlayerSaves:open(player: Player, key: string)
	local id = player.UserId
	local start = os.clock()
	while self.unsaved[id] and self.loading[player] and os.clock() - start < PlayerSaves.LAST_SAVE_SECONDS do
		task.wait(0.2)
	end
	self.unsaved[id] = nil

	start = os.clock()
	local function isOver(): boolean
		return not self.loading[player] or os.clock() - start >= PlayerSaves.LOAD_SECONDS
	end
	while not isOver() and not self.library.IsClosing do
		local ok, result = pcall(function()
			return self.store:StartSessionAsync(key, { Cancel = isOver })
		end)
		if ok and result then
			return result
		elseif not ok then
			warn(`[Save] {key}: {result}`)
		end
		-- ProfileStore renonce aussi quand une demande précédente du même joueur vient d'être annulée : on redemande
		task.wait(1)
	end
	return nil
end

-- Cette méthode permet d'accueillir un joueur : il n'entre dans la simulation, et ne peut donc agir, qu'une fois sa
-- sauvegarde lue. Cède ; renvoie son état, ou nil s'il est parti ou renvoyé (jamais de partie neuve à la place de la vraie).
function PlayerSaves:join(player: Player)
	local id = player.UserId
	local current = self.sessions[id]
	if self.loading[player] or (current and current.player == player) then
		return nil
	end
	if current then
		self:leave(current.player)
	end

	local key = "User_" .. id
	self.loading[player] = true
	local profile = self:open(player, key)
	local isPresent = self.loading[player]
	self.loading[player] = nil
	if not isPresent then
		if profile then
			profile:EndSession()
		end
		return nil
	elseif not profile then
		player:Kick(PlayerSaves.MESSAGES.failed)
		return nil
	end

	if self.overwritten[key] then
		-- ProfileStore vient de remplacer un contenu inconnu par du vide : on bloque la clé pour qu'aucune partie neuve ne
		-- s'y installe. L'ancien contenu reste dans les versions du DataStore
		self.overwritten[key] = nil
		profile.Data.unreadable = true
	end
	local ok, progress, data, repairs = pcall(SaveFormat.read, profile.Data)
	if not ok or not progress then
		local reason = if ok then data else "unreadable"
		warn(`[Save] {key} left untouched ({reason}){if ok then "" else `: {progress}`}`)
		-- Rien n'a été modifié : ceci ne fait que rendre le verrou
		profile:EndSession()
		player:Kick(PlayerSaves.MESSAGES[reason])
		return nil
	end
	if #repairs > 0 then
		warn(`[Save] {key} had invalid values, now fixed: {table.concat(repairs, ", ")}`)
	end

	local state = self.sim:addPlayer(id)
	SaveFormat.restore(self.sim, state, progress)
	local session = { player = player, profile = profile, data = data, state = state }
	self.sessions[id] = session
	profile:AddUserId(id)
	profile.OnSave:Connect(function()
		if self.sessions[id] == session then
			self:capture(session)
		end
	end)
	profile.OnSessionEnd:Connect(function()
		self:onLost(session)
	end)
	return state
end

-- Cette méthode permet de recopier l'état du joueur dans sa sauvegarde juste avant chaque enregistrement.
function PlayerSaves:capture(session)
	session.data = SaveFormat.write(session.data, session.state)
	session.data.revision = (tonumber(session.data.revision) or 0) + 1
	session.profile.Data = session.data
end

-- Cette méthode permet d'enregistrer tout de suite un achat déjà donné au joueur, et d'attendre que le DataStore le confirme (cède) ; faux si la partie s'est arrêtée
-- sans que l'écriture passe. Seul ce que le DataStore a renvoyé fait foi, jamais ce qu'on a voulu y écrire.
function PlayerSaves:confirm(session, receipt: string): boolean
	local profile, saveAt, leftAt = session.profile, 0, nil
	while not SaveFormat.hasReceipt(profile.LastSavedData, receipt) do
		local now = os.clock()
		if self.sessions[session.player.UserId] == session then
			if now >= saveAt then
				saveAt = now + PlayerSaves.RECEIPT_RETRY
				profile:Save()
			end
		else
			leftAt = leftAt or now
			if now - leftAt >= PlayerSaves.RECEIPT_PATIENCE then
				return false
			end
		end
		task.wait(0.2)
	end
	return true
end

-- Cette méthode permet de sortir un joueur de la simulation lorsque sa partie s'arrête ici.
function PlayerSaves:close(session)
	local id = session.player.UserId
	self.sessions[id] = nil
	self.sim:removePlayer(id)
end

-- Cette méthode permet de réagir lorsque la sauvegarde nous échappe pendant que le joueur est là : fermeture du serveur,
-- ou partie reprise par un autre serveur. Il ne doit plus rien gagner ici.
function PlayerSaves:onLost(session)
	if self.sessions[session.player.UserId] ~= session then
		return
	end
	self:close(session)
	if not self.library.IsClosing then
		session.player:Kick(PlayerSaves.MESSAGES.elsewhere)
	end
end

-- Cette méthode permet d'enregistrer et de libérer la sauvegarde d'un joueur lorsqu'il part, même en plein chargement.
function PlayerSaves:leave(player: Player)
	self.loading[player] = nil
	local id = player.UserId
	local session = self.sessions[id]
	if not session or session.player ~= player then
		return
	end
	self:capture(session)
	self:close(session)
	local revision = session.data.revision
	self.unsaved[id] = session
	session.profile.OnAfterSave:Connect(function(saved)
		-- Un enregistrement périodique encore en route peut finir avant le dernier : seule la révision fait foi
		if self.unsaved[id] == session and saved.revision == revision then
			self.unsaved[id] = nil
		end
	end)
	session.profile:EndSession()
end

return PlayerSaves
