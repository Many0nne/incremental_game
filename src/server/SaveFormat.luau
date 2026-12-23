-- Format de la sauvegarde d'un joueur : lecture, validation, migrations et écriture. Règles pures, sans service Roblox ;
-- PlayerSaves s'occupe des DataStores. Voir docs/design/sauvegarde.md avant de changer le format.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Drawings = require(Shared:WaitForChild("Drawings"))
local Layout = require(Shared:WaitForChild("Layout"))
local QuestList = require(Shared:WaitForChild("QuestList"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Server = ServerScriptService:WaitForChild("Server")
local Page = require(Server:WaitForChild("Page"))
local Quests = require(Server:WaitForChild("Quests"))

local SaveFormat = {}

SaveFormat.VERSION = 1
-- [n] fait passer une sauvegarde de la version n à la version n + 1, en la modifiant sur place
SaveFormat.MIGRATIONS = {}

-- Au-delà, un nombre à virgule flottante ne compte plus les unités
local MAX_COUNT = 2 ^ 53
-- Champ enregistré -> famille d'achat et dernier palier existant
local TIERS = {
	potTier = { kind = "pot", last = #Balance.pots },
	brushTier = { kind = "brush", last = #Balance.brushes },
	brushNotch = { kind = "notch", last = Balance.notches.count },
	scribbles = { kind = "scribble", last = #Balance.scribbles },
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
		return fill, 0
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

-- Cette méthode permet de lire l'avancement de chaque quête connue : { done, count }.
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
			result[quest.id] = { done = entry.done == true, count = count }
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

-- Cette méthode permet de lire le grand dessin de la page en cours, pour retrouver le même au retour ; nil s'il manque (avant
-- les trois grands dessins) ou si cette version du jeu ne le connaît pas.
local function readBig(data, repairs: { string }): string?
	local big = data.big
	if big ~= nil and type(big) ~= "string" then
		table.insert(repairs, "big")
		return nil
	end
	return if big and Drawings.BIG_ART[big] then big else nil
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
	progress.ink = readCount(data, "ink", 0, 0, Balance.pots[progress.potTier].capacity, repairs)
	progress.coins = readCount(data, "coins", 0, 0, MAX_COUNT, repairs)
	progress.pagesTurned = readCount(data, "pagesTurned", 0, 0, MAX_COUNT, repairs)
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
	progress.quests = readQuests(data, repairs)
	progress.posters = readPosters(data, progress.pagesTurned, repairs)
	progress.big = readBig(data, repairs)
	progress.welcomed = readWelcomed(data, progress)
	return progress, data, repairs
end

-- Cette méthode permet de rendre sa progression à un joueur que la simulation vient d'accueillir. La page repart à neuf,
-- mais au niveau où il en était : ses dessins et sa récompense vont ensemble.
function SaveFormat.restore(sim, state, progress)
	local wallet = state.wallet
	wallet.Ink, wallet.Coins = progress.ink, progress.coins
	for name, tier in TIERS do
		wallet[Upgrades.FIELDS[tier.kind]] = progress[name]
	end
	for _, item in state.scenery do
		local saved = progress.scenery[item.id]
		if saved then
			item.fill, item.spent, item.changed = saved.fill, saved.spent, true
		end
	end
	for id in progress.posters do
		state.posters[id] = true
	end
	if progress.welcomed then
		state.welcome = nil
	end
	Quests.restore(state.quests, progress.quests)
	state.page.wantedKinds, state.page.wantedCount = Quests.wanted(state.quests)
	if progress.pagesTurned > 0 then
		state.pagesTurned = progress.pagesTurned
		state.page.number = progress.pagesTurned + 1
		-- Sans grand dessin enregistré, le dernier vu était le dragon, longtemps le seul
		state.page.big = progress.big or Page.pickBig(state.posters, Drawings.FIRST_BIG, sim.random)
		state.page:layout(sim.now, state.x, state.z)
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
	result.welcomed = state.welcome == nil
	-- Pendant que la page se tourne, c'est déjà la suivante qui compte
	result.big = state.page.nextBig or state.page.big
	result.posters = result.posters or {}
	for id in state.posters do
		result.posters[id] = true
	end
	result.quests = result.quests or {}
	local quests = state.quests
	for id in quests.done do
		local entry = result.quests[id] or {}
		entry.done, entry.count = true, nil
		result.quests[id] = entry
	end
	local current = quests.quest
	if current and (quests.count > 0 or result.quests[current.id]) then
		local entry = result.quests[current.id] or {}
		entry.count = quests.count
		result.quests[current.id] = entry
	end
	return result
end

return SaveFormat
