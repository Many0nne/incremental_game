-- Ce que donnent les achats en Robux (shared/Premium), une fois payés : temps restant, réserve du pack, passes, reçus déjà servis. Règles pures, sans service
-- Roblox ; le paiement est dans server/Checkout, l'enregistrement dans SaveFormat (`store`).
--
-- Un temps ne s'écoule que pendant que le joueur joue : il est sauvegardé, et reprend où il en était. Racheter l'allonge, sans renforcer l'effet.
--
-- Événement "store", pour son joueur seul : `item`, `act` ("grant" : acheté ; "use" : pris dans la réserve ; "pour" : la cuve volante se met à verser), `ok`, `reason`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Premium = require(Shared:WaitForChild("Premium"))

local Purchases = {
	-- Reçus gardés dans la sauvegarde. Roblox peut représenter un reçu déjà servi, si sa réponse s'est perdue ; bien avant deux cents achats de plus
	MOST_RECEIPTS = 200,
}

-- Le joueur est sur sa page, ou juste au bord
local MARGIN = 6

-- Cette méthode permet de préparer les achats, vides, d'un joueur qui arrive.
function Purchases.new()
	return {
		-- [article] = secondes qui restent ; [article] = nombre en réserve ; [pass, ou le pack] = vrai
		left = {} :: { [string]: number },
		charges = {} :: { [string]: number },
		owned = {} :: { [string]: boolean },
		-- Identifiants des achats déjà servis, du plus ancien au plus récent
		receipts = {} :: { string },
		-- Il a ouvert la boutique depuis que le pack y est signalé
		isPackSeen = false,
		-- Rien de ce qui suit n'est enregistré. `isAllowed` : les articles `isRisky` sont permis ici ; nil tant que Roblox n'a pas répondu
		isAllowed = nil :: boolean?,
		-- Il voit le jeu : le temps s'écoule
		isHere = false,
		-- La cuve volante verse, jusqu'à la dernière goutte
		isPouring = false,
		-- Fin de la pluie en cours, et sa page
		burstUntil = 0,
		burstPage = nil :: any,
	}
end

-- Cette méthode permet de savoir si un article peut servir à ce joueur, là où il vit ; sans réponse de Roblox, non.
function Purchases.allows(player, id: string): boolean
	return not Premium.BY_ID[id].isRisky or player.store.isAllowed == true
end

-- Cette méthode permet de savoir si un effet à durée agit en ce moment.
function Purchases.isOn(player, id: string): boolean
	return (player.store.left[id] or 0) > 0 and Purchases.allows(player, id)
end

-- Cette méthode permet de donner au portefeuille ce que changent les achats ; à refaire dès que l'un d'eux commence ou finit.
function Purchases.sync(player)
	local wallet, owned = player.wallet, player.store.owned
	wallet.PayTimes = if Purchases.isOn(player, "pay") then Premium.pay.times else 1
	wallet.PourTimes = if owned.pour then Premium.pour.times else 1
	wallet.JarShare = if owned.jars then Premium.jars.share else 0
end

-- Cette méthode permet de connaître ce que la troupe en fête ajoute à sa vitesse (Sim:troopPace).
function Purchases.pace(player): number
	return if Purchases.isOn(player, "party") then Premium.party.pace else 0
end

-- Cette méthode permet de savoir si ce reçu a déjà été servi.
function Purchases.hasReceipt(store, receipt: string): boolean
	return table.find(store.receipts, receipt) ~= nil
end

-- Cette méthode permet d'ajouter une durée entière à un effet.
local function extend(store, id: string)
	store.left[id] = (store.left[id] or 0) + (Premium.BY_ID[id].seconds :: number)
end

-- Cette méthode permet de donner un article payé, tout de suite ; `receipt` : l'identifiant de l'achat, noté du même coup pour ne jamais le servir deux fois.
-- Un second pack (deux fenêtres ouvertes à la fois) redonne sa réserve : il a été payé.
function Purchases.grant(sim, player, id: string, receipt: string?)
	local store, item = player.store, Premium.BY_ID[id]
	if receipt then
		if Purchases.hasReceipt(store, receipt) then
			return
		end
		table.insert(store.receipts, receipt)
		while #store.receipts > Purchases.MOST_RECEIPTS do
			table.remove(store.receipts, 1)
		end
	end
	if item.seconds then
		extend(store, id)
	else
		store.owned[id] = true
	end
	if id == "pack" then
		for name, count in Premium.pack.charges do
			store.charges[name] = (store.charges[name] or 0) + count
		end
	end
	Purchases.sync(player)
	sim:emit({ type = "store", playerId = player.id, act = "grant", item = id, ok = true })
end

-- Cette méthode permet de retirer un pass que Roblox ne lui connaît plus ; l'encre au-dessus de ses pots lui reste.
function Purchases.revoke(player, id: string)
	player.store.owned[id] = nil
	Purchases.sync(player)
end

-- Cette méthode permet de déclencher un article de la réserve, d'où que soit le joueur (demande "charge").
function Purchases.use(sim, id: number, itemId: any): (boolean, string?)
	local player = sim.players[id]
	local item = if type(itemId) == "string" then Premium.BY_ID[itemId] else nil
	local reason = nil
	if not player or not item or not item.seconds then
		return false, "unknown"
	elseif (player.store.charges[itemId] or 0) <= 0 then
		reason = "empty"
	elseif not Purchases.allows(player, itemId) then
		reason = "policy"
	else
		player.store.charges[itemId] -= 1
		extend(player.store, itemId)
		Purchases.sync(player)
	end
	sim:emit({ type = "store", playerId = id, act = "use", item = itemId, ok = reason == nil, reason = reason })
	return reason == nil, reason
end

-- Cette méthode permet de faire verser la cuve volante, ou de l'arrêter (demande "flyPour").
function Purchases.pour(sim, id: number): (boolean, string?)
	local player = sim.players[id]
	if not player then
		return false, "unknown"
	end
	local store = player.store
	local reason = nil
	if store.isPouring then
		store.isPouring = false
	elseif not Purchases.isOn(player, "vat") then
		reason = "vat"
	elseif player.wallet.Ink <= 0 then
		reason = "dry"
	else
		store.isPouring = true
	end
	sim:emit({ type = "store", playerId = id, act = "pour", item = "vat", ok = reason == nil, reason = reason })
	return reason == nil, reason
end

-- Cette méthode permet de noter qu'il a vu le pack dans la boutique : la pastille s'en va. Avant la première porte, elle n'y est pas encore : une visite n'y
-- change rien, sinon elle ne viendrait jamais.
function Purchases.see(player)
	if player.zones[Premium.PACK_ZONE] then
		player.store.isPackSeen = true
	end
end

-- Cette méthode permet de faire tomber l'averse achetée : des pluies de bombe, plusieurs à la fois, qui suivent le joueur sur sa page. Hors d'une page, ou
-- pendant qu'elle se tourne, elle attend : rien de ce qui est payé ne tombe dans le vide.
local function stepShower(sim, player, dt: number)
	local store, page, set = player.store, player.page, Premium.shower
	if page.turnAt then
		-- La page qui part emporte ses pluies : la suivante aura les siennes
		store.burstUntil = 0
		return
	elseif sim.now < player.flyingUntil or not page:covers(player.x, player.z, MARGIN) then
		return
	end
	if sim.now >= store.burstUntil or store.burstPage ~= page then
		local seconds = math.min(set.burst, store.left.shower)
		local isFirst = store.burstUntil == 0
		store.burstUntil, store.burstPage = sim.now + seconds, page
		local field = page.field
		for cloud = 1, set.clouds do
			-- La première sur le joueur, les autres de part et d'autre
			local aside = (cloud // 2) * (if cloud % 2 == 0 then 1 else -1) * set.spread
			local x = math.clamp(player.x + aside, field.x - field.halfX, field.x + field.halfX)
			local z = math.clamp(player.z, field.z - field.halfZ, field.z + field.halfZ)
			sim:addRain(player, x, z, 0, "shop", seconds + Balance.rain.lead, not (isFirst and cloud == 1))
		end
	end
	store.left.shower = math.max(store.left.shower - dt, 0)
	if store.left.shower <= 0 then
		store.burstUntil = 0
	end
end

-- Cette méthode permet de faire vivre les achats d'un joueur à chaque pas : le temps passe, sauf pour un effet qui n'a pas le droit d'agir ici.
function Purchases.step(sim, player, dt: number)
	local store = player.store
	if not store.isHere then
		return
	end
	for _, id in { "pay", "party", "vat" } do
		if Purchases.isOn(player, id) then
			store.left[id] = math.max(store.left[id] - dt, 0)
		end
	end
	if Purchases.isOn(player, "shower") then
		stepShower(sim, player, dt)
	end
	if player.wallet.Ink <= 0 then
		store.isPouring = false
	end
	Purchases.sync(player)
end

-- Cette méthode permet de publier les achats en attributs du joueur : l'écran les relit par Premium.read, la rangée des effets par shared/Buffs.
-- `Streak` se voit des autres.
function Purchases.describe(player): { [string]: any }
	local store = player.store
	local owned = {}
	for id in store.owned do
		owned[id] = 1
	end
	-- Un temps qui n'agit pas ici ne s'affiche pas : il attend
	local left = {}
	for id, seconds in store.left do
		left[id] = if Purchases.allows(player, id) then math.ceil(seconds) else 0
	end
	return {
		StoreLeft = Premium.describe(left),
		StoreCharges = Premium.describe(store.charges),
		StoreOwned = Premium.describe(owned),
		StoreOpen = store.isAllowed == true,
		StorePackNew = store.isAllowed == true
			and not store.owned.pack
			and not store.isPackSeen
			and player.zones[Premium.PACK_ZONE] == true,
		PayLeft = left.pay or 0,
		PartyLeft = left.party or 0,
		ShowerLeft = left.shower or 0,
		VatLeft = left.vat or 0,
		FlyPour = store.isPouring,
		Streak = store.owned.pack == true,
	}
end

return table.freeze(Purchases)
