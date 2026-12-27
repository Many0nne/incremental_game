-- Format de la sauvegarde d'un joueur : lecture, validation, migrations et écriture. Règles pures, sans service Roblox ;
-- PlayerSaves s'occupe des DataStores. Voir docs/design/sauvegarde.md avant de changer le format.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))
local CityData = require(Shared:WaitForChild("City"))
local Drawings = require(Shared:WaitForChild("Drawings"))
local Fields = require(Shared:WaitForChild("Fields"))
local Layout = require(Shared:WaitForChild("Layout"))
local Premium = require(Shared:WaitForChild("Premium"))
local QuestList = require(Shared:WaitForChild("QuestList"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Zones = require(Shared:WaitForChild("Zones"))
local Server = ServerScriptService:WaitForChild("Server")
local City = require(Server:WaitForChild("City"))
local Clips = require(Server:WaitForChild("Clips"))
local Collection = require(Server:WaitForChild("Collection"))
local Grumble = require(Server:WaitForChild("Grumble"))
local Guide = require(Server:WaitForChild("Guide"))
local Page = require(Server:WaitForChild("Page"))
local Purchases = require(Server:WaitForChild("Purchases"))
local Quests = require(Server:WaitForChild("Quests"))
local Wallet = require(Server:WaitForChild("Wallet"))

local SaveFormat = {}

SaveFormat.VERSION = 4
-- [n] fait passer une sauvegarde de la version n à la version n + 1, en la modifiant sur place
SaveFormat.MIGRATIONS = {
	-- Il n'y avait qu'une page : ses pages tournées (`pagesTurned` reste le total du joueur) et son grand dessin vont à la première
	function(data)
		data.pages = { [Fields.LIST[1].id] = { turned = data.pagesTurned, big = data.big } }
		data.big = nil
	end,
	-- Monde ouvert : le pont est là d'office. Qui l'avait colorié passait déjà sur l'autre rive, il garde les quais ; et « colorier le pont »
	-- est devenue « trouver 3 gribouillis », que personne ne refait
	function(data)
		local scenery = if type(data.scenery) == "table" then data.scenery else {}
		local quests = if type(data.quests) == "table" then data.quests else {}
		local bridge, old = scenery.bridge, quests.pigeonBridge
		if type(bridge) == "table" and type(bridge.fill) == "number" and bridge.fill >= 1 then
			data.zones = if type(data.zones) == "table" then data.zones else {}
			data.zones.docks = true
		end
		if type(old) == "table" and quests.pigeonThree == nil then
			quests.pigeonThree = { done = old.done, accepted = old.accepted }
		end
	end,
	-- Trois quêtes de Rocky demandent plus qu'avant : l'avancement suit en proportion, une quête prête à rendre le reste. Et un seul doublon suffit
	-- désormais pour que la boulette suivante soit nouvelle
	function(data)
		local quests = if type(data.quests) == "table" then data.quests else {}
		for id, times in { rockyNest = 40 / 15, rockySharp = 2, rockyPage = 3 } do
			local entry = quests[id]
			if type(entry) == "table" and type(entry.count) == "number" then
				entry.count = math.floor(entry.count * times + 1e-6)
			end
		end
		local collection = data.collection
		if type(collection) == "table" and type(collection.doubles) == "number" then
			collection.doubles = math.min(collection.doubles, 1)
		end
	end,
}

-- Au-delà, un nombre à virgule flottante ne compte plus les unités
local MAX_COUNT = 2 ^ 53
-- Boulettes offertes en attente : bien plus que le jeu n'en donne
local MAX_GIFTS = 100
-- Champ enregistré -> famille d'achat et dernier palier existant
local TIERS = {
	potTier = { kind = "pot", last = #Balance.pots },
	brushTier = { kind = "brush", last = #Balance.brushes },
	brushNotch = { kind = "notch", last = Balance.notches.count },
	shoeTier = { kind = "shoes", last = #Balance.shoes },
	-- Absents d'une sauvegarde d'avant le Fossil Shop garni : il ne les a pas encore
	gliderTier = { kind = "glider", last = #Balance.gliders },
	tailTier = { kind = "tail", last = #Balance.tails },
	-- Le nombre de cases : une par gribouillis, du temps où ils s'achetaient dans l'ordre
	scribbles = { kind = "scribble", last = Upgrades.MAX_SLOTS },
}

-- Cette méthode permet de copier une sauvegarde lorsqu'on la modifie : celle en cours d'envoi ne doit pas bouger.
local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, child in value do
		result[key] = copy(child)
	end
	return result
end

-- Cette méthode permet d'écarter textes, NaN et infinis lorsqu'un nombre lu doit servir.
local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Cette méthode permet de lire un nombre entier entre `low` et `high` lorsqu'un champ peut manquer ou être abîmé ; note
-- dans `repairs` le nom d'un champ corrigé.
local function readCount(data, name: string, default: number, low: number, high: number, repairs: { string }): number
	local value = data[name]
	if value == nil then
		return default
	end
	local result = if isFinite(value) then math.clamp(math.floor(value), low, high) else default
	if result ~= value then
		table.insert(repairs, name)
	end
	return result
end

-- Cette méthode permet de lire un élément du décor : l'encre versée fait foi, et un élément fini le reste même si son prix
-- a changé depuis.
local function readScenery(entry, cost): (number, number)
	local fill = if isFinite(entry.fill) then math.clamp(entry.fill, 0, 1) else 0
	if not cost.ink then
		-- Il ne se paie pas, ou plus : ce qui y a été versé reste noté
		return fill, if isFinite(entry.spent) then math.max(math.floor(entry.spent), 0) else 0
	end
	if fill >= 1 then
		return 1, cost.ink
	end
	local spent = if isFinite(entry.spent) then entry.spent else fill * cost.ink
	spent = math.clamp(math.floor(spent), 0, cost.ink)
	return spent / cost.ink, spent
end

-- Cette méthode permet de lire une table de la sauvegarde lorsqu'elle peut manquer ou être abîmée ; elle est alors remplacée
-- par du vide dans `data`.
local function readTable(data, name: string, repairs: { string })
	if type(data[name]) ~= "table" then
		if data[name] ~= nil then
			table.insert(repairs, name)
		end
		data[name] = {}
	end
	return data[name]
end

-- Cette méthode permet de lire la cité du ciel, bâtiment par bâtiment ; absente (sauvegarde d'avant elle), elle est toute blanche. L'encre versée fait foi :
-- si un étage coûte un jour moins que ce qu'on y a mis, il est fini ; un étage fini le reste. Un bâtiment inconnu reste dans `data`.
local function readCity(data, repairs: { string })
	local city, saved = CityData.new(), readTable(data, "city", repairs)
	for _, id in CityData.LIST do
		local entry = saved[id]
		if type(entry) == "table" then
			local wrong, building = {}, city[id]
			building.floors = readCount(entry, "floors", 0, 0, MAX_COUNT, wrong)
			building.spent = readCount(entry, "spent", 0, 0, MAX_COUNT, wrong)
			-- Des étages de plus, écrits par une version plus récente : `write` les garde
			building.floors = math.min(building.floors, #Balance.city.buildings[id].floors)
			local _, ink = CityData.next(city, id)
			if ink and building.spent >= ink then
				building.floors, building.spent = building.floors + 1, 0
			elseif not ink then
				building.spent = 0
			end
			for _, name in wrong do
				table.insert(repairs, `city.{id}.{name}`)
			end
		elseif entry ~= nil then
			table.insert(repairs, "city." .. id)
			saved[id] = nil
		end
	end
	return city
end

-- Cette méthode permet de compléter la cité enregistrée avec celle du joueur : rien pour un bâtiment qu'il n'a pas touché, et jamais moins d'étages que
-- n'en a écrits une version plus récente.
local function writeCity(saved, city)
	for id, building in city do
		local entry = saved[id] or {}
		local isBeyond = CityData.isDone(city, id) and isFinite(entry.floors) and entry.floors > building.floors
		if not isBeyond and building.floors + building.spent > 0 then
			entry.floors, entry.spent = building.floors, building.spent
			saved[id] = entry
		end
	end
	return saved
end

-- Cette méthode permet de retirer d'une table les entrées dont la clé n'est pas du type attendu : textes et numéros mêlés, le
-- DataStore refuserait d'enregistrer le joueur.
local function keepKeys(saved, kind: string, label: string, repairs: { string })
	local isWrong = false
	for key in saved do
		if type(key) ~= kind then
			saved[key] = nil
			isWrong = true
		end
	end
	if isWrong then
		table.insert(repairs, label)
	end
	return saved
end

-- Cette méthode permet de lire l'avancement de chaque quête connue : { done, count, accepted }. Avant les dialogues, `accepted` n'existait
-- pas : seule une quête commencée était notée, elle compte donc comme acceptée.
local function readQuests(data, repairs: { string })
	local result, saved = {}, readTable(data, "quests", repairs)
	for _, quest in QuestList do
		local entry = saved[quest.id]
		if type(entry) == "table" then
			local wrong = {}
			local count = readCount(entry, "count", 0, 0, Quests.target(quest), wrong)
			if #wrong > 0 then
				table.insert(repairs, `quests.{quest.id}.count`)
			end
			if entry.accepted ~= nil and type(entry.accepted) ~= "boolean" then
				table.insert(repairs, `quests.{quest.id}.accepted`)
			end
			result[quest.id] = { done = entry.done == true, count = count, accepted = entry.accepted ~= false }
		elseif entry ~= nil then
			table.insert(repairs, "quests." .. quest.id)
			saved[quest.id] = nil
		end
	end
	return result
end

-- Cette méthode permet de lire les affiches du mur. Une sauvegarde d'avant le mur a au moins fini le dragon, seul grand
-- dessin de l'époque, si une page y est tournée.
local function readPosters(data, pagesTurned: number, repairs: { string })
	if data.posters == nil and pagesTurned > 0 then
		return { dragon = true }
	end
	local result, saved = {}, readTable(data, "posters", repairs)
	for _, id in Drawings.BIGS do
		result[id] = saved[id] == true or nil
	end
	return result
end

-- Cette méthode permet de compléter `result` avec les zones notées dans le champ `name` : les zones déjà ouvertes (si le chiffre d'une porte monte un
-- jour, personne n'est mis dehors), ou celles dont il a vu la scène d'ouverture. Une zone inconnue reste dans `data`.
local function readZones(data, name: string, result: { [string]: boolean }, repairs: { string })
	for id, isMarked in keepKeys(readTable(data, name, repairs), "string", name, repairs) do
		if Zones.BY_ID[id] and isMarked == true then
			result[id] = true
		end
	end
	return result
end

-- Cette méthode permet de lire où en est chaque page : { turned, big }, les pages qu'on y a tournées et son grand dessin en cours, pour
-- retrouver le même au retour ; `big` vaut nil s'il manque ou si cette version du jeu ne le connaît pas. Une page inconnue reste dans `data`.
local function readPages(data, repairs: { string })
	local result = {}
	local saved = keepKeys(readTable(data, "pages", repairs), "string", "pages", repairs)
	for id, entry in saved do
		local wrong = {}
		if type(entry) ~= "table" then
			entry = {}
			saved[id] = entry
			table.insert(wrong, "turned")
		end
		local big = entry.big
		if big ~= nil and type(big) ~= "string" then
			big = nil
			table.insert(wrong, "big")
		end
		result[id] = {
			turned = readCount(entry, "turned", 0, 0, MAX_COUNT, wrong),
			big = if big and Drawings.BIG_ART[big] then big else nil,
		}
		for _, name in wrong do
			table.insert(repairs, `pages.{id}.{name}`)
		end
	end
	return result
end

-- Cette méthode permet de lire les exemplaires de chaque gribouillis connu, et l'encre qu'il a rapportée (absente : pas encore
-- comptée). Une entrée abîmée reste la preuve qu'il a été trouvé : il en garde un.
local function readOwned(saved, repairs: { string })
	local owned = keepKeys(readTable(saved, "owned", repairs), "string", "collection.owned", repairs)
	local copies, earned = {}, {}
	for _, character in Characters.LIST do
		local id = character.id
		local entry = owned[id]
		if entry ~= nil then
			local wrong = {}
			if type(entry) ~= "table" then
				entry = {}
				owned[id] = entry
				table.insert(wrong, "copies")
			end
			copies[id] = readCount(entry, "copies", 1, 1, MAX_COUNT, wrong)
			earned[id] = readCount(entry, "ink", 0, 0, MAX_COUNT, wrong)
			if #wrong > 0 then
				table.insert(repairs, "collection.owned." .. id)
			end
		end
	end
	return copies, earned
end

-- Cette méthode permet de lire l'équipe, case par case : une case abîmée est vidée, un gribouillis que cette version du jeu ne
-- connaît pas est mis de côté (`hidden`) pour être rendu à l'écriture.
local function readTeam(saved, slots: number, copies, repairs: { string }): ({ string }, any)
	local team, hidden = {}, {}
	for slot = 1, slots do
		local id = saved.team[slot]
		if id == nil or id == "" then
			continue
		elseif copies[id] and not table.find(team, id) then
			team[slot] = id
		elseif type(id) == "string" and not Characters.BY_ID[id] then
			hidden[slot] = { id = id }
		else
			table.insert(repairs, "collection.team." .. slot)
		end
	end
	return team, hidden
end

-- Cette méthode permet de lire la collection. Absente (sauvegarde d'avant elle), `Collection.fill` rend au joueur les
-- gribouillis de ses cases : ce sont les mêmes, dans le même ordre.
local function readCollection(data, slots: number, repairs: { string })
	local saved = keepKeys(readTable(data, "collection", repairs), "string", "collection", repairs)
	keepKeys(readTable(saved, "team", repairs), "number", "collection.team", repairs)
	local collection = Collection.new()
	local wrong = {}
	collection.copies, collection.earned = readOwned(saved, repairs)
	collection.team, collection.hidden = readTeam(saved, slots, collection.copies, repairs)
	collection.pity = readCount(saved, "pity", 0, 0, Balance.boulettes.sureAfter - 1, wrong)
	collection.doubles = readCount(saved, "doubles", 0, 0, Balance.boulettes.newAfter, wrong)
	collection.bought = readCount(saved, "bought", 0, 0, MAX_COUNT, wrong)
	for _, name in wrong do
		table.insert(repairs, "collection." .. name)
	end
	local gifts = readTable(saved, "gifts", repairs)
	for index = 1, MAX_GIFTS do
		if type(gifts[index]) == "string" then
			table.insert(collection.gifts, gifts[index])
		elseif gifts[index] ~= nil then
			-- Promesse illisible : la boulette reste due
			table.insert(collection.gifts, "any")
			table.insert(repairs, "collection.gifts")
		end
	end
	Collection.fill(collection, slots)
	for slot, entry in collection.hidden do
		entry.stand = collection.team[slot]
	end
	return collection
end

-- Cette méthode permet de compléter la collection enregistrée avec celle du joueur. Un gribouillis inconnu garde sa case tant
-- que le joueur n'y a mis personne d'autre.
local function writeCollection(saved, collection)
	saved.owned, saved.team = saved.owned or {}, saved.team or {}
	for id, count in collection.copies do
		local entry = saved.owned[id] or {}
		entry.copies = count
		entry.ink = math.floor(collection.earned[id] or 0)
		saved.owned[id] = entry
	end
	for slot, id in collection.team do
		local hidden = collection.hidden[slot]
		saved.team[slot] = if hidden and hidden.stand == id then hidden.id else id
	end
	saved.pity, saved.doubles, saved.bought = collection.pity, collection.doubles, collection.bought
	saved.gifts = table.clone(collection.gifts)
	return saved
end

-- Cette méthode permet de lire les achats en Robux (Purchases.new). Un article que cette version ne connaît pas reste dans `data`.
local function readStore(data, repairs: { string })
	local store, saved = Purchases.new(), keepKeys(readTable(data, "store", repairs), "string", "store", repairs)
	local wrong = {}
	for _, name in { "left", "charges", "owned" } do
		keepKeys(readTable(saved, name, wrong), "string", name, wrong)
	end
	for _, item in Premium.LIST do
		local id = item.id
		local seconds = saved.left[id]
		if seconds ~= nil and (not isFinite(seconds) or seconds < 0) then
			table.insert(wrong, "left." .. id)
			seconds = 0
		end
		store.left[id] = if seconds then math.min(seconds, MAX_COUNT) else nil
		if saved.charges[id] ~= nil then
			store.charges[id] = readCount(saved.charges, id, 0, 0, MAX_COUNT, wrong)
		end
		store.owned[id] = if saved.owned[id] == true then true else nil
	end
	for _, receipt in keepKeys(readTable(saved, "receipts", wrong), "number", "receipts", wrong) do
		if type(receipt) == "string" then
			table.insert(store.receipts, receipt)
		end
	end
	store.isPackSeen = saved.packSeen == true
	for _, name in wrong do
		table.insert(repairs, "store." .. name)
	end
	return store
end

-- Cette méthode permet de compléter les achats enregistrés avec ceux du joueur. Le temps restant et les reçus s'écrivent ensemble : c'est ce qui permet d'accepter
-- un achat une fois, et une seule (Checkout).
local function writeStore(saved, store)
	saved.left, saved.charges, saved.owned = saved.left or {}, saved.charges or {}, saved.owned or {}
	for _, item in Premium.LIST do
		local id = item.id
		local seconds, count = store.left[id] or 0, store.charges[id] or 0
		-- Au dixième : une reconnexion ne fait ni gagner ni perdre une seconde
		saved.left[id] = if seconds > 0 then math.round(seconds * 10) / 10 else nil
		saved.charges[id] = if count > 0 then count else nil
		saved.owned[id] = store.owned[id]
	end
	saved.receipts = table.clone(store.receipts)
	saved.packSeen = if store.isPackSeen then true else nil
	return saved
end

-- Cette méthode permet de savoir si un achat est écrit dans une sauvegarde, celle que le DataStore vient de confirmer.
function SaveFormat.hasReceipt(data, receipt: string): boolean
	local store = type(data) == "table" and data.store
	local receipts = type(store) == "table" and store.receipts
	return type(receipts) == "table" and table.find(receipts, receipt) ~= nil
end

-- Cette méthode permet de savoir si un joueur a déjà peint : écrit dans la sauvegarde, ou déduit de ce qu'il possède si elle
-- date d'avant l'accueil.
local function readWelcomed(data, progress): boolean
	if type(data.welcomed) == "boolean" then
		return data.welcomed
	end
	if progress.ink + progress.coins + progress.pagesTurned > 0 or next(progress.scenery) then
		return true
	end
	for name, tier in TIERS do
		if progress[name] > Upgrades.START[tier.kind] then
			return true
		end
	end
	return false
end

-- Cette méthode permet de savoir si un joueur a déjà versé son encre : écrit dans la sauvegarde, ou déduit de ses pièces et de ses pages si
-- elle date d'avant (un achat, lui, se lit dans ce qu'il possède : Guide).
local function readPoured(data, progress): boolean
	if type(data.poured) == "boolean" then
		return data.poured
	end
	return progress.coins + progress.pagesTurned > 0
end

-- Cette méthode permet d'amener une sauvegarde à la version `target` lorsque le format a changé depuis son écriture.
function SaveFormat.migrate(data, migrations, target: number)
	for version = data.version, target - 1 do
		migrations[version](data)
		data.version = version + 1
	end
end

-- Cette méthode permet de lire une sauvegarde lorsqu'un joueur arrive. Renvoie sa progression bornée, les données à
-- compléter plus tard par `write` et les champs corrigés ; ou nil et la raison ("newer", "unreadable") si le jeu ne doit
-- pas y toucher.
function SaveFormat.read(raw): (any, any, { string }?)
	if type(raw) ~= "table" or raw.unreadable then
		return nil, "unreadable"
	end
	local repairs = {}
	local data = copy(raw)
	if next(data) == nil then
		data.version = SaveFormat.VERSION
	else
		data.version = readCount(data, "version", 1, 1, MAX_COUNT, repairs)
	end
	-- Écrite par un serveur plus récent : la relire avec d'anciennes règles l'abîmerait
	if data.version > SaveFormat.VERSION then
		return nil, "newer"
	end
	SaveFormat.migrate(data, SaveFormat.MIGRATIONS, SaveFormat.VERSION)

	local progress = { scenery = {} }
	for name, tier in TIERS do
		local first = Upgrades.START[tier.kind]
		progress[name] = readCount(data, name, first, first, tier.last, repairs)
	end
	-- Une équipe plus grande que le nombre de cases : c'est lui qui est abîmé, car on n'en perd jamais
	local team = type(data.collection) == "table" and data.collection.team
	local slots = math.min(if type(team) == "table" then #team else 0, TIERS.scribbles.last)
	if slots > progress.scribbles then
		progress.scribbles = slots
		table.insert(repairs, "scribbles")
	end
	progress.collection = readCollection(data, progress.scribbles, repairs)
	progress.sheets = readCount(data, "sheets", 0, 0, Balance.moves.buvard.most, repairs)
	progress.store = readStore(data, repairs)
	-- Avec ses grands bocaux : sans eux, l'encre au-dessus du palier serait perdue à chaque retour
	local jars = if progress.store.owned.jars then Premium.jars.share else 0
	local capacity = Wallet.capacity({ PotTier = progress.potTier, Sheets = progress.sheets, JarShare = jars })
	progress.ink = readCount(data, "ink", 0, 0, capacity, repairs)
	progress.coins = readCount(data, "coins", 0, 0, MAX_COUNT, repairs)
	progress.pagesTurned = readCount(data, "pagesTurned", 0, 0, MAX_COUNT, repairs)
	progress.slices = readCount(data, "slices", 0, 0, Balance.perks.truck.most, repairs)
	readTable(data, "scenery", repairs)
	for _, spot in Layout.SCENERY do
		local entry = data.scenery[spot.id]
		if type(entry) == "table" then
			local fill, spent = readScenery(entry, Balance.scenery[spot.id])
			progress.scenery[spot.id] = { fill = fill, spent = spent }
		elseif entry ~= nil then
			table.insert(repairs, "scenery." .. spot.id)
			data.scenery[spot.id] = nil
		end
	end
	progress.city = readCity(data, repairs)
	-- Secondes à jouer dans la cité avant Big Grumble ; absent : l'attente entière
	local every = Balance.grumble.every
	progress.grumble = readCount(data, "grumble", every, 0, every, repairs)
	-- Il a déjà mis le pied au château du ciel ; absent : non, ou pas noté (Haul le déduit d'un étage fini)
	progress.courtSeen = data.courtSeen == true
	progress.quests = readQuests(data, repairs)
	progress.posters = readPosters(data, progress.pagesTurned, repairs)
	progress.pages = readPages(data, repairs)
	progress.zones = readZones(data, "zones", Zones.new(), repairs)
	progress.seen = readZones(data, "seen", {}, repairs)
	progress.welcomed = readWelcomed(data, progress)
	progress.poured = readPoured(data, progress)
	-- Écrit seulement une fois le kiosque ouvert : absent, il ne l'a pas vu
	progress.seenKiosk = data.kiosk == true
	-- Trombones, calque et commande : lus et bornés par server/Clips
	progress.clips = data
	-- Coupée seulement si c'est écrit : une sauvegarde d'avant la musique l'entend
	progress.isMusicOff = data.musicOff == true
	return progress, data, repairs
end

-- Cette méthode permet de rendre sa progression à un joueur que la simulation vient d'accueillir. Ses pages repartent à neuf,
-- mais au niveau où il en était : leurs dessins et leur récompense vont ensemble. Les autres que la première : voir Sim:openPage.
function SaveFormat.restore(sim, state, progress)
	local wallet = state.wallet
	wallet.Ink, wallet.Coins, wallet.Sheets = progress.ink, progress.coins, progress.sheets
	for name, tier in TIERS do
		wallet[Upgrades.FIELDS[tier.kind]] = progress[name]
	end
	state.store = progress.store
	Purchases.sync(state)
	state.collection = progress.collection
	-- Ouvertes en silence : ce qu'il a déjà trouvé ne se fête pas à chaque retour
	state.zones, state.found = progress.zones, Collection.found(state.collection)
	Zones.open(state.zones, state.found)
	state.seen = progress.seen
	state.slices = progress.slices
	for _, item in state.scenery do
		local saved = progress.scenery[item.id]
		if saved then
			item.fill, item.spent, item.changed = saved.fill, saved.spent, true
		end
	end
	state.city = progress.city
	City.sync(state)
	state.grumble.wait = progress.grumble
	state.courtSeen = if progress.courtSeen then 1 else 0
	for id in progress.posters do
		state.posters[id] = true
	end
	if progress.welcomed then
		state.welcome = nil
	end
	state.hasPoured = progress.poured
	state.seenKiosk = progress.seenKiosk
	state.isMusicOff = progress.isMusicOff
	Quests.restore(state.quests, progress.quests)
	Clips.restore(sim, state, progress.clips)
	state.pagesTurned = progress.pagesTurned
	state.savedPages = progress.pages
	local home = state.home
	home.demands = Quests.wanted(state.quests)
	local saved = progress.pages[home.field.id]
	if saved and saved.turned > 0 then
		home.number = saved.turned + 1
		-- Sans grand dessin enregistré, le dernier vu était le dragon, longtemps le seul
		home.big = if Page.offers(home.field, saved.big)
			then saved.big
			else Page.pickBig(state.posters, Drawings.FIRST_BIG, sim.random, home.field)
		home:layout(sim.now, state.x, state.z)
	end
	sim:syncTroop(state)
end

-- Cette méthode permet de préparer la sauvegarde d'un joueur : une copie de `data` (ce qui a été lu) mise à jour avec son
-- état. Ce que cette version du jeu ne connaît pas (champ, décor, palier plus haut) est conservé.
function SaveFormat.write(data, state)
	local result = copy(data)
	local wallet = state.wallet
	result.version = SaveFormat.VERSION
	result.ink, result.coins, result.pagesTurned = wallet.Ink, wallet.Coins, state.pagesTurned
	result.slices, result.sheets = state.slices, wallet.Sheets
	Clips.write(result, state)
	for name, tier in TIERS do
		local owned = wallet[Upgrades.FIELDS[tier.kind]]
		local isBeyond = isFinite(result[name]) and result[name] > tier.last
		if not (isBeyond and owned == tier.last) then
			result[name] = owned
		end
	end
	for _, item in state.scenery do
		if item.fill > 0 then
			local entry = result.scenery[item.id] or {}
			entry.fill, entry.spent = item.fill, item.spent
			result.scenery[item.id] = entry
		end
	end
	result.city = writeCity(result.city or {}, state.city)
	local left = Grumble.left(state)
	result.grumble = if left < Balance.grumble.every then left else nil
	result.courtSeen = if state.courtSeen > 0 then true else nil
	result.collection = writeCollection(result.collection or {}, state.collection)
	result.store = writeStore(result.store or {}, state.store)
	result.welcomed = state.welcome == nil
	result.poured = Guide.hasPoured(state)
	if state.seenKiosk then
		result.kiosk = true
	end
	result.musicOff = state.isMusicOff == true
	result.pages = result.pages or {}
	for id, page in state.pages do
		local entry = result.pages[id] or {}
		entry.turned = page:turned()
		-- Pendant que la page se tourne, c'est déjà la suivante qui compte
		entry.big = if page.field.big then page.nextBig or page.big else nil
		result.pages[id] = entry
	end
	result.zones = result.zones or {}
	for id in state.zones do
		result.zones[id] = true
	end
	result.seen = result.seen or {}
	for id in state.seen do
		result.seen[id] = true
	end
	result.posters = result.posters or {}
	for id in state.posters do
		result.posters[id] = true
	end
	result.quests = result.quests or {}
	for id in state.quests.done do
		local entry = result.quests[id] or {}
		entry.done, entry.count, entry.accepted = true, nil, nil
		result.quests[id] = entry
	end
	for id, active in state.quests.active do
		local entry = result.quests[id] or {}
		entry.count, entry.accepted = active.count, true
		result.quests[id] = entry
	end
	return result
end

return SaveFormat
