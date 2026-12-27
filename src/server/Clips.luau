-- Les trombones d'un joueur : où il en reste à trouver, ce qu'il en fait chez Smudge (papier calque, commandes) et ce qui s'en enregistre. Règles pures,
-- sans service Roblox ; places, délais et prix dans shared/Clips, commandes dans shared/Orders.
--
-- Rien ici ne donne d'encre ni de pièces. Le hasard est à part de celui de la partie (`sim.luck`, posé par les tests) : cacher un trombone ne change
-- pas le dessin suivant.
--
-- Événements : "clip", un trombone ramassé (`spot` : sa place, absent s'il vient d'un monstre ; `x`, `z`) ; "clipDrop", un monstre en laisse un (`id`,
-- `x`, `z`, `seconds`) ; "clips", la réponse à une demande (`act`, `ok`, `reason`) ; "traced", un gribouillis s'est recopié (`id`, `copies`, `stars`,
-- `hasStar`) ; "order", une commande rendue (`clips`).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))
local Data = require(Shared:WaitForChild("Clips"))
local Layout = require(Shared:WaitForChild("Layout"))
local Orders = require(Shared:WaitForChild("Orders"))
local PocketData = require(Shared:WaitForChild("Pocket"))
local Species = require(Shared:WaitForChild("Species"))
local Story = require(Shared:WaitForChild("Story"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Server = ServerScriptService:WaitForChild("Server")
local Health = require(Server:WaitForChild("Health"))
local Pocket = require(Server:WaitForChild("Pocket"))
local Quests = require(Server:WaitForChild("Quests"))
local Wallet = require(Server:WaitForChild("Wallet"))

local Clips = {}

-- Les commandes commencent une fois cette quête rendue : une chose à la fois
local OPENS = "smudgeClips"
-- Aucune place libre assez loin du joueur : on cherche de nouveau après tant de secondes
local RETRY = 5
-- Au-delà, un nombre à virgule flottante ne compte plus les unités
local MAX_COUNT = 2 ^ 53

-- Cette méthode permet de tirer un nombre au hasard, de 0 à 1 exclu.
local function luck(sim): number
	return (sim.luck or math.random)()
end

-- Cette méthode permet de préparer les trombones d'un joueur qui arrive : ceux de la ville l'attendent déjà.
function Clips.join(player)
	-- Trouvés depuis toujours : une quête le lit sur le joueur (Quests, `stat`)
	player.clipsFound = 0
	player.clips = {
		count = 0,
		-- [place] = 0 ou moins : un trombone y attend, depuis tant de secondes ; plus : secondes à rester vide ; absente : vide, elle peut être tirée
		spots = {},
		-- Secondes de jeu avant qu'un autre se cache
		wait = Data.every,
		-- Ceux que des monstres ont laissés : { id, x, z, untilAt }, et combien il y en a eu
		loose = {},
		looseCount = 0,
		-- Papiers calques pas encore collés, et celui qui l'est : { id, count, target }
		sheets = 0,
		trace = nil,
		-- La commande : proposée (`offer`), ou menée comme une quête (Quests) ; combien en ont été rendues, et où envoyait la dernière
		orders = Quests.new({}),
		offer = nil,
		turn = 0,
		-- Vrai s'il en a déjà refusé une depuis la dernière rendue ; et secondes avant que Smudge en propose une autre (Orders.sulk)
		hasDropped = false,
		sulk = 0,
		last = nil,
		-- Vrai quand `describe` doit refaire son résumé
		isChanged = true,
	}
	for _, id in Data.first do
		player.clips.spots[id] = 0
	end
	Pocket.join(player)
end

-- Cette méthode permet de connaître la commande en cours d'un joueur : { quest, count, isReady }, ou nil.
local function activeOrder(clips): any
	return clips.orders.active[Orders.ID]
end

-- Cette méthode permet de lister les places vides des zones ouvertes, sauf celle que Smudge fait deviner ; `away` : à plus de tant de studs du joueur ; `zone` : dans cette zone seulement.
local function vacant(player, away: number, zone: string?): { string }
	local list, offer = {}, player.clips.offer
	for _, spot in Data.SPOTS do
		local isFar = (spot.x - player.x) ^ 2 + (spot.z - player.z) ^ 2 >= away * away
		local isRight = player.zones[spot.zone] == true
			and (zone == nil or spot.zone == zone)
			and (spot.storey or 0) <= player.city.castle.floors
		local isPromised = offer ~= nil and offer.spot == spot.id
		if isFar and isRight and not isPromised and player.clips.spots[spot.id] == nil then
			table.insert(list, spot.id)
		end
	end
	return list
end

-- Cette méthode permet de cacher un trombone dans une place vide ; renvoie faux s'il n'y en a pas.
local function hide(sim, player, away: number, zone: string?): boolean
	local list = vacant(player, away, zone)
	if #list == 0 then
		return false
	end
	player.clips.spots[list[math.floor(luck(sim) * #list) + 1]] = 0
	player.clips.isChanged = true
	return true
end

-- Cette méthode permet de changer de coin le trombone qui attend depuis le plus longtemps, hors de vue du joueur, sauf celui d'une devinette ; renvoie faux
-- si aucun ne peut bouger.
local function move(sim, player): boolean
	local order, oldest, least = activeOrder(player.clips), nil, 1
	for id, left in player.clips.spots do
		local spot = Data.BY_ID[id]
		local isFar = (spot.x - player.x) ^ 2 + (spot.z - player.z) ^ 2 >= Data.away ^ 2
		if left <= 0 and left < least and isFar and not (order and order.quest.spot == id) then
			oldest, least = id, left
		end
	end
	if not oldest or not hide(sim, player, Data.away) then
		return false
	end
	player.clips.spots[oldest] = nil
	return true
end

-- Cette méthode permet d'accueillir le joueur dans une zone qui s'ouvre : quelques trombones l'y attendent déjà, même au-delà du plafond.
local function welcome(sim, player, zone: string)
	for _ = 1, Data.welcome do
		hide(sim, player, 0, zone)
	end
end

-- Cette méthode permet de compter les trombones qui attendent ; celui d'une devinette, posé pour l'occasion, n'en est pas.
local function waiting(clips): number
	local order, count = activeOrder(clips), 0
	for id, left in clips.spots do
		count += if left <= 0 and not (order and order.quest.spot == id) then 1 else 0
	end
	return count
end

-- Cette méthode permet de donner au joueur ses pièces de promeneur ; renvoie le nombre à afficher, comme un jeton de monstre (Drops).
local function reward(player, coins: number): number
	return Wallet.earn(player.wallet, coins * Balance.testCoinMultiplier)
end

-- Cette méthode permet de ramasser un trombone en (x, z) ; `spot` : sa cachette, s'il en vient, qui donne aussi des pièces.
local function take(sim, player, x: number, z: number, spot: string?)
	player.clips.count += 1
	player.clipsFound += 1
	player.clips.isChanged = true
	local coins = if spot then reward(player, Data.coins[Data.BY_ID[spot].zone]) else nil
	sim:emit({ type = "clip", playerId = player.id, spot = spot, x = x, z = z, coins = coins })
end

-- Cette méthode permet de ramasser ce que le joueur touche, dans une cachette ou au sol, et d'oublier ce qu'un monstre a laissé trop longtemps.
local function gather(sim, player)
	local clips = player.clips
	-- Cette méthode permet de savoir si le joueur marche sur un point.
	local function isOn(x: number, z: number): boolean
		return (x - player.x) ^ 2 + (z - player.z) ^ 2 <= Data.take ^ 2
	end
	for id, left in clips.spots do
		local spot = Data.BY_ID[id]
		-- Au pied d'une falaise, celui d'en haut n'est pas à portée
		if left <= 0 and isOn(spot.x, spot.z) and math.abs((player.y or spot.y) - spot.y) < Data.step then
			clips.spots[id] = Data.empty
			take(sim, player, spot.x, spot.z, id)
		end
	end
	for at = #clips.loose, 1, -1 do
		local drop = clips.loose[at]
		if sim.now >= drop.untilAt then
			table.remove(clips.loose, at)
		elseif isOn(drop.x, drop.z) then
			table.remove(clips.loose, at)
			take(sim, player, drop.x, drop.z)
		end
	end
end

-- Cette méthode permet de donner un exemplaire de plus au gribouillis dont le calque est fini.
local function finishTrace(sim, player)
	local clips = player.clips
	local trace = clips.trace
	if not trace or trace.count < trace.target then
		return
	end
	clips.trace, clips.isChanged = nil, true
	local collection = player.collection
	local before = collection.copies[trace.id] or 1
	collection.copies[trace.id] = before + 1
	collection.isChanged = true
	sim:syncTroop(player)
	local stars = Upgrades.stars(before + 1)
	sim:emit({
		type = "traced",
		playerId = player.id,
		id = trace.id,
		copies = before + 1,
		stars = stars,
		hasStar = stars > Upgrades.stars(before),
	})
end

-- Cette méthode permet de tirer la commande que Smudge proposera, d'après ce que le joueur peut faire en ce moment.
local function prepareOrder(sim, player)
	local clips = player.clips
	local inks = {}
	for _, id in player.collection.team do
		local character = Characters.BY_ID[id]
		if character and character.ink then
			inks[character.ink] = true
		end
	end
	clips.offer, clips.last = Orders.draw(
		{
			zones = player.zones,
			slots = player.wallet.Slots,
			inks = inks,
			-- Jamais de devinette à la place d'une commande refusée : sinon, on refuserait tout le reste pour n'avoir qu'elles
			spots = if clips.hasDropped then {} else vacant(player, Data.away),
			turn = clips.turn,
		},
		clips.last,
		function()
			return luck(sim)
		end
	)
	clips.isChanged = true
end

-- Cette méthode permet de faire vivre les trombones d'un joueur pendant `dt` secondes : places qui se libèrent, un de plus de temps en temps.
function Clips.step(sim, player, dt: number)
	local clips = player.clips
	for id, left in clips.spots do
		clips.spots[id] = if left <= 0 or left > dt then left - dt else nil
	end
	clips.wait -= dt
	if clips.wait <= 0 then
		local isDone = if waiting(clips) < Data.most then hide(sim, player, Data.away) else move(sim, player)
		clips.wait = if isDone then Data.every else RETRY
	end
	-- Ni en vol, ni à terre, ni pendant que sa troupe dort après un KO
	if sim.now >= player.flyingUntil and Health.isCrewUp(player, sim.now) then
		gather(sim, player)
	end
	Pocket.step(player, dt)
	finishTrace(sim, player)
	clips.sulk = math.max(clips.sulk - dt, 0)
	if not clips.offer and not activeOrder(clips) and clips.sulk <= 0 and player.quests.done[OPENS] then
		prepareOrder(sim, player)
	end
end

-- Cette méthode permet de laisser au sol, là où un monstre est mort, un trombone à ramasser avant `seconds` secondes.
local function dropLoose(sim, player, x: number, z: number, seconds: number)
	local clips = player.clips
	clips.looseCount += 1
	local drop = { id = clips.looseCount, x = x, z = z, untilAt = sim.now + seconds }
	table.insert(clips.loose, drop)
	sim:emit({ type = "clipDrop", playerId = player.id, id = drop.id, x = x, z = z, seconds = seconds })
end

-- Cette méthode permet de tenir compte de ce qu'annonce la partie (Sim:emit) : commande qui avance, calque qui se remplit, monstre battu, zone ouverte,
-- et quête rendue, dont elle ajoute les trombones à l'événement.
function Clips.notify(sim, player, event)
	local clips = player.clips
	Quests.notify(clips.orders, event)
	if event.type == "zone" then
		welcome(sim, player, event.id)
	elseif event.type == "pop" and event.monster then
		local species = Species.BY_ID[event.monster]
		local sure = if species then species.clips else nil
		if event.x and sure then
			-- Ceux d'un mini-boss, à coup sûr, en rond autour de lui
			local field = player.page.field
			for order = 1, sure do
				local angle = order / sure * math.pi * 2
				local x = event.x + math.cos(angle) * Balance.monsters.ring
				local z = event.z + math.sin(angle) * Balance.monsters.ring
				x = math.clamp(x, field.x - field.halfX, field.x + field.halfX)
				z = math.clamp(z, field.z - field.halfZ, field.z + field.halfZ)
				dropLoose(sim, player, x, z, Balance.grumble.lootSeconds)
			end
		elseif event.x and luck(sim) < Data.loot then
			dropLoose(sim, player, event.x, event.z, Balance.monsters.lootSeconds)
		end
	elseif event.type == "pop" and clips.trace and event.helper == clips.trace.id then
		clips.trace.count += 1
		clips.isChanged = true
	elseif event.type == "quest" then
		local quest = Story.find(event.id)
		event.clips, event.sheets = quest and quest.clips, quest and quest.sheets
		clips.count += event.clips or 0
		clips.sheets += event.sheets or 0
		clips.isChanged = true
	end
end

-- Cette méthode permet de savoir si le joueur est devant Smudge.
local function isAtSmudge(player, margin: number): boolean
	return Story.canTalk(Orders.NPC, {}, player.x, player.z, margin)
end

-- Cette méthode permet de répondre au joueur qui parle à Smudge de sa commande : "accept" la commence, "finish" la rend et la paie, "drop" y renonce sans rien
-- perdre, mais à la deuxième d'affilée il boude (Orders.sulk). Renvoie faux, sans rien changer, s'il est trop loin ou si ce n'est pas le moment.
function Clips.talk(sim, player, action: any): boolean
	local clips = player and player.clips
	if not clips or not isAtSmudge(player, Story.LAG) then
		return false
	end
	local order, quest = activeOrder(clips), clips.offer
	if action == "accept" and quest and not order then
		-- `isLaid` : son trombone est posé pour l'occasion, au-delà du plafond ; sinon il y en avait déjà un, qui n'est pas à elle
		local isLaid = quest.spot ~= nil and (clips.spots[quest.spot] or 1) > 0
		clips.orders.active[Orders.ID] = { quest = quest, count = 0, isReady = false, isLaid = isLaid }
		clips.offer = nil
		if isLaid then
			clips.spots[quest.spot] = 0
		end
	elseif action == "finish" and order and order.isReady then
		clips.orders.active[Orders.ID] = nil
		clips.count += order.quest.clips
		clips.turn += 1
		clips.hasDropped = false
		local coins = if order.quest.coins then reward(player, order.quest.coins) else nil
		sim:emit({ type = "order", playerId = player.id, clips = order.quest.clips, coins = coins })
		prepareOrder(sim, player)
	elseif action == "drop" and order and not order.isReady then
		clips.orders.active[Orders.ID] = nil
		if order.isLaid then
			-- Son trombone repart avec elle : y renoncer n'en sème pas
			clips.spots[order.quest.spot] = nil
		end
		clips.turn += 1
		if clips.hasDropped then
			clips.sulk = Orders.sulk
		else
			clips.hasDropped = true
			prepareOrder(sim, player)
		end
	else
		return false
	end
	clips.isChanged = true
	return true
end

-- Ce que le joueur peut demander ; chaque méthode renvoie nil si c'est fait, sinon la raison du refus (Album.why)
local ACTS = {
	-- Acheter un papier calque ("sheet") ou un objet de poche (shared/Pocket), devant Smudge
	buy = function(_, player, ware: any): string?
		local clips, items = player.clips, player.pocket.items
		local item = if type(ware) == "string" then PocketData.BY_ID[ware] else nil
		local price = if ware == "sheet" then Data.sheet.price elseif item then item.price else nil
		if not price then
			return "unknown"
		elseif not isAtSmudge(player, Story.LEAVE) then
			return "far"
		elseif item and items[ware] >= PocketData.most then
			return "full"
		elseif clips.count < price then
			return "clips"
		end
		clips.count -= price
		if item then
			items[ware] += 1
		else
			clips.sheets += 1
		end
		return nil
	end,
	-- Coller un papier calque sur un gribouillis, chez soi
	stick = function(_, player, id: any): string?
		local clips = player.clips
		local copies = if type(id) == "string" then player.collection.copies[id] else nil
		if not copies or not Characters.BY_ID[id] then
			return "locked"
		elseif not Layout.atHome(player.x, player.z, player.workshop) then
			return "home"
		elseif clips.sheets < 1 then
			return "sheet"
		elseif clips.trace then
			return "tracing"
		elseif Upgrades.stars(copies) >= #Balance.stars.at then
			return "stars"
		end
		clips.sheets -= 1
		clips.trace = { id = id, count = 0, target = Data.workOf(id) }
		return nil
	end,
}

-- Cette méthode permet de traiter une demande du client (Sim:request) : `act` de ACTS, et ce qu'elle vise. Événement "clips".
function Clips.request(sim, id: number, act: any, value: any): (boolean, string?)
	local player = sim.players[id]
	local run = if type(act) == "string" then ACTS[act] else nil
	if not player or not run then
		return false, "unknown"
	end
	local reason = run(sim, player, value)
	player.clips.isChanged = true
	-- "far" : c'est Sim:request qui répond
	if reason ~= "far" then
		sim:emit({
			type = "clips",
			playerId = id,
			ok = reason == nil,
			act = act,
			id = if reason == nil then value else nil,
			reason = reason,
		})
	end
	return reason == nil, reason
end

-- Cette méthode permet de résumer les trombones en attributs du joueur (Clips.read, Orders.read) ; refait seulement après un changement, car le serveur le
-- demande à chaque image.
function Clips.describe(player): { [string]: any }
	local clips = player.clips
	if clips.isChanged or clips.orders.isChanged then
		clips.isChanged, clips.orders.isChanged = false, false
		local spots = {}
		for _, spot in Data.SPOTS do
			if (clips.spots[spot.id] or 1) <= 0 then
				table.insert(spots, spot.id)
			end
		end
		local order, text = activeOrder(clips), ""
		if order then
			text = Orders.write(if order.isReady then "ready" else "going", order.quest, order.count)
		elseif clips.offer then
			text = Orders.write("offer", clips.offer, 0)
		elseif clips.sulk > 0 then
			text = Orders.WAIT
		end
		clips.summary = {
			Clips = clips.count,
			ClipsFound = player.clipsFound,
			ClipSpots = table.concat(spots, ","),
			Sheets = clips.sheets,
			Trace = if clips.trace then `{clips.trace.id}:{clips.trace.count}:{clips.trace.target}` else "",
			Order = text,
		}
	end
	return clips.summary
end

-- SAUVEGARDE : des champs en plus, absents d'une sauvegarde plus ancienne (docs/design/sauvegarde.md)

-- Cette méthode permet de lire un nombre enregistré : rien, texte, NaN ou infini donnent `low`.
local function number(value: any, low: number, high: number): number
	local isFine = type(value) == "number" and value == value
	return if isFine then math.clamp(value, low, high) else low
end

-- Cette méthode permet de lire une table enregistrée ; tout le reste donne une table vide.
local function list(value: any): { [any]: any }
	return if type(value) == "table" then value else {}
end

-- Cette méthode permet de reprendre une table enregistrée pour la réécrire : seulement des noms, et des nombres entre `low` et `high`. Une clé ou une
-- valeur d'un autre type ferait refuser tout l'enregistrement par le DataStore ; un nom inconnu, lui, vient d'une version plus récente et reste.
local function counts(value: any, low: number, high: number): { [string]: number }
	local result = {}
	for name, amount in list(value) do
		if type(name) == "string" and type(amount) == "number" and amount == amount then
			result[name] = math.clamp(amount, low, high)
		end
	end
	return result
end

-- Cette méthode permet de rendre ses trombones au joueur que la partie vient d'accueillir, ses zones déjà ouvertes ; `data` : sa sauvegarde.
function Clips.restore(sim, player, data)
	local clips = player.clips
	clips.count = math.floor(number(data.clips, 0, MAX_COUNT))
	player.clipsFound = math.floor(number(data.clipsFound, 0, MAX_COUNT))
	clips.sheets = math.floor(number(list(data.items).sheet, 0, MAX_COUNT))
	clips.turn = math.floor(number(data.orderTurn, 0, MAX_COUNT))
	clips.sulk, clips.hasDropped = number(data.orderSulk, 0, Orders.sulk), data.orderDropped == true
	Pocket.restore(player, data.items, data.signWait, data.pocketHad)
	if type(data.clipSpots) == "table" then
		clips.wait = if data.clipWait == nil then Data.every else number(data.clipWait, 0, Data.every)
		clips.spots = {}
		for id, left in data.clipSpots do
			if Data.BY_ID[id] and type(left) == "number" then
				clips.spots[id] = number(left, -MAX_COUNT, Data.empty)
			end
		end
	else
		-- Il jouait avant les trombones : chacune de ses zones l'accueille
		for id in player.zones do
			if id ~= "downtown" then
				welcome(sim, player, id)
			end
		end
	end
	local trace = list(data.trace)
	if type(trace.id) == "string" and Characters.BY_ID[trace.id] and player.collection.copies[trace.id] then
		local most = Data.workOf(trace.id)
		local target = if trace.target == nil then most else math.floor(number(trace.target, 1, most))
		clips.trace = { id = trace.id, count = math.floor(number(trace.count, 0, target)), target = target }
	end
	local order = list(data.order)
	if Orders.exists(order.kind, order.spot) then
		local target = math.floor(number(order.target, 1, 1000))
		local quest = Orders.make(order.kind, target, order.spot, clips.turn)
		-- Sa page repart à neuf : ce qui devait se faire sur une seule aussi, comme les quêtes
		local count = math.floor(number(order.count, 0, quest.goal.count))
		local isReady = count >= quest.goal.count
		if quest.goal.samePage and not isReady then
			count = 0
		end
		clips.orders.active[Orders.ID] = {
			quest = quest,
			count = count,
			isReady = isReady,
			isLaid = quest.spot ~= nil,
		}
	end
	clips.isChanged = true
end

-- Cette méthode permet d'écrire les trombones et la poche du joueur dans sa sauvegarde `result` ; places et objets inconnus de cette version du jeu y restent.
function Clips.write(result, player)
	local clips = player.clips
	result.clips, result.clipsFound, result.clipWait = clips.count, player.clipsFound, math.ceil(clips.wait)
	result.clipSpots = counts(result.clipSpots, -MAX_COUNT, Data.empty)
	for _, spot in Data.SPOTS do
		local left = clips.spots[spot.id]
		result.clipSpots[spot.id] = left and math.ceil(left)
	end
	result.items = counts(result.items, 0, MAX_COUNT)
	result.items.sheet = clips.sheets
	for _, item in PocketData.LIST do
		result.items[item.id] = player.pocket.items[item.id]
	end
	result.signWait = math.ceil(player.pocket.signWait)
	local had = Pocket.had(player)
	if next(had) then
		result.pocketHad = table.clone(had)
	end
	result.trace = clips.trace and table.clone(clips.trace)
	local order = activeOrder(clips)
	result.order = order
			and {
				kind = order.quest.kind,
				target = order.quest.target,
				spot = order.quest.spot,
				count = order.count,
			}
		or nil
	result.orderTurn = clips.turn
	-- Quitter ne le déride pas
	result.orderSulk, result.orderDropped = math.ceil(clips.sulk), clips.hasDropped
end

return table.freeze(Clips)
