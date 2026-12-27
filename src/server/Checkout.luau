-- La caisse de la boutique en Robux : ouvre la fenêtre d'achat de Roblox, sert les reçus, reconnaît les passes, demande ce que permet le pays du joueur. Ce que
-- donne un article est dans server/Purchases ; où coller les identifiants : shared/Premium.
--
-- Un reçu n'est accepté (`PurchaseGranted`) qu'une fois l'article et l'identifiant de l'achat écrits ensemble dans la sauvegarde. Écriture ratée : ni l'un ni
-- l'autre n'y est, Roblox représentera le reçu. Réponse perdue : le reçu revient, son identifiant est là, rien n'est donné deux fois.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Premium = require(Shared:WaitForChild("Premium"))
local Purchases = require(ServerScriptService:WaitForChild("Server"):WaitForChild("Purchases"))

local Checkout = {}
Checkout.__index = Checkout

-- Temps au moins entre deux demandes d'un même joueur
local ASK_SECONDS = 0.4
-- Une question restée sans réponse est reposée après tant de secondes, de plus en plus tard
local FIRST_RETRY, LAST_RETRY = 2, 60

-- Cette méthode permet de préparer la caisse ; `services` : market (MarketplaceService), policy (PolicyService), players (Players), isStudio (les achats sans
-- identifiant se simulent : jamais hors de Studio), et newId, qui fabrique l'identifiant d'un achat simulé.
function Checkout.new(services, sim, saves)
	return setmetatable({
		market = services.market,
		policy = services.policy,
		players = services.players,
		isStudio = services.isStudio == true,
		newId = services.newId,
		sim = sim,
		saves = saves,
		nextAskAt = {} :: { [number]: number },
	}, Checkout)
end

-- Cette méthode permet de savoir si ce joueur joue encore ici, avec sa sauvegarde ; renvoie son état.
function Checkout:stateOf(player: Player): any
	local session = self.saves.sessions[player.UserId]
	return if session and session.player == player then session.state else nil
end

-- Cette méthode permet de poser une question à Roblox jusqu'à ce qu'il réponde, tant que le joueur est là (cède) ; `onFail` : appelée au premier échec.
function Checkout:insist(player: Player, question: () -> any, onFail: (() -> ())?): any
	local pause = FIRST_RETRY
	while self:stateOf(player) do
		local ok, answer = pcall(question)
		if ok and answer ~= nil then
			return answer
		end
		if onFail then
			onFail()
			onFail = nil
		end
		task.wait(pause)
		pause = math.min(pause * 2, LAST_RETRY)
	end
	return nil
end

-- Cette méthode permet d'apprendre si les objets aléatoires payants sont interdits à ce joueur. Sans réponse, ils le sont.
function Checkout:learnPolicy(player: Player)
	-- Cette méthode permet de noter la réponse, si le joueur est encore là.
	local function note(isAllowed: boolean)
		local state = self:stateOf(player)
		if state then
			state.store.isAllowed = isAllowed
			Purchases.sync(state)
		end
	end
	local info = self:insist(player, function()
		return self.policy:GetPolicyInfoForPlayerAsync(player)
	end, function()
		note(false)
	end)
	if info then
		note(info.ArePaidRandomItemsRestricted == false)
	end
end

-- Cette méthode permet de vérifier auprès de Roblox un pass que ce joueur a peut-être acheté sur le site, ou qu'il n'a plus.
function Checkout:checkPass(player: Player, item: Premium.Item)
	local owns = self:insist(player, function()
		return self.market:UserOwnsGamePassAsync(player.UserId, item.robloxId)
	end)
	local state = self:stateOf(player)
	if not state or owns == nil then
		return
	elseif owns and not state.store.owned[item.id] then
		Purchases.grant(self.sim, state, item.id)
	elseif not owns then
		Purchases.revoke(state, item.id)
	end
end

-- Cette méthode permet d'accueillir un joueur dont la sauvegarde vient d'être lue : ce que permet son pays, et ses passes.
function Checkout:join(player: Player)
	task.spawn(function()
		self:learnPolicy(player)
	end)
	for _, item in Premium.LIST do
		if item.kind == "pass" and item.robloxId ~= 0 then
			task.spawn(function()
				self:checkPass(player, item)
			end)
		end
	end
end

-- Cette méthode permet de donner un article payé et d'attendre que ce soit écrit dans la sauvegarde (cède) ; faux : à représenter plus tard.
function Checkout:deliver(player: Player, item: Premium.Item, receipt: string): boolean
	-- Acheté sur la page du jeu, ou resté en attente : le reçu peut arriver avant la sauvegarde
	while player.Parent and not self:stateOf(player) do
		task.wait(0.2)
	end
	local session = self.saves.sessions[player.UserId]
	if not session or not self:stateOf(player) then
		return false
	end
	while item.isRisky and session.state.store.isAllowed == nil and self:stateOf(player) do
		task.wait(0.2)
	end
	local isServed = Purchases.hasReceipt(session.state.store, receipt)
	if not isServed then
		if not self:stateOf(player) or not Purchases.allows(session.state, item.id) then
			return false
		end
		Purchases.grant(self.sim, session.state, item.id, receipt)
	end
	return self.saves:confirm(session, receipt)
end

-- Cette méthode permet de répondre à un reçu de Roblox (cède) : c'est le `ProcessReceipt` du jeu.
function Checkout:process(info): Enum.ProductPurchaseDecision
	local player = self.players:GetPlayerByUserId(info.PlayerId)
	local item = Premium.find("product", info.ProductId)
	if not item then
		warn(`[Store] no item for product {info.ProductId}`)
	end
	if player and item and self:deliver(player, item, tostring(info.PurchaseId)) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- Cette méthode permet de donner un pass que le joueur vient de payer dans le jeu.
function Checkout:onPass(player: Player, robloxId: number, isBought: boolean)
	local item = Premium.find("pass", robloxId)
	local state = self:stateOf(player)
	if item and state and isBought and not state.store.owned[item.id] then
		Purchases.grant(self.sim, state, item.id)
	end
end

-- Cette méthode permet de simuler un achat dans Studio, par le même chemin qu'un vrai. Refuse partout ailleurs, quoi que demande le client.
function Checkout:simulate(player: Player, item: Premium.Item): boolean
	if not self.isStudio or item.robloxId ~= 0 then
		return false
	elseif item.kind == "pass" then
		Purchases.grant(self.sim, self:stateOf(player), item.id)
		return true
	end
	task.spawn(function()
		local receipt = "studio-" .. self.newId()
		local isWritten = self:deliver(player, item, receipt)
		print(`[Store] simulated {item.id}, receipt {receipt} {if isWritten then "written" else "NOT written"}`)
	end)
	return true
end

-- Cette méthode permet de répondre à un joueur qui veut acheter l'article `id` ; rien de ce qu'il envoie n'est cru. Un refus part en événement "store" (act "buy") :
-- "owned", "policy" (interdit dans son pays), "soon" (pas encore en vente).
function Checkout:buy(player: Player, id: any): (boolean, string?)
	local state = self:stateOf(player)
	local item = if type(id) == "string" then Premium.BY_ID[id] else nil
	local now = os.clock()
	if not state or not item or now < (self.nextAskAt[player.UserId] or 0) then
		return false, "unknown"
	end
	self.nextAskAt[player.UserId] = now + ASK_SECONDS
	local reason = nil
	if state.store.owned[id] then
		reason = "owned"
	elseif not Purchases.allows(state, id) then
		reason = "policy"
	elseif item.robloxId == 0 then
		reason = if self:simulate(player, item) then nil else "soon"
	elseif item.kind == "pass" then
		self.market:PromptGamePassPurchase(player, item.robloxId)
	else
		self.market:PromptProductPurchase(player, item.robloxId)
	end
	if reason then
		self.sim:emit({
			type = "store",
			playerId = player.UserId,
			act = "buy",
			item = id,
			ok = false,
			reason = reason,
		})
	end
	return reason == nil, reason
end

-- Cette méthode permet d'oublier un joueur qui s'en va.
function Checkout:leave(player: Player)
	self.nextAskAt[player.UserId] = nil
end

-- Cette méthode permet d'ouvrir la caisse lorsque le serveur démarre : sans elle, Roblox accepterait les reçus sans rien donner.
function Checkout:open()
	self.market.ProcessReceipt = function(info)
		return self:process(info)
	end
	self.market.PromptGamePassPurchaseFinished:Connect(function(player, robloxId, isBought)
		self:onPass(player, robloxId, isBought)
	end)
end

return Checkout
