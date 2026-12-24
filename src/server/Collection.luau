-- Les gribouillis d'un joueur : ceux qu'il possède, son équipe, et le tirage des boulettes. Règles pures, sans service
-- Roblox : les pièces sont dans Wallet, les demandes du client sont vérifiées par Sim.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))
local Rarity = require(Shared:WaitForChild("Rarity"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))

local settings = Balance.boulettes
local RARITIES = settings.rarities

local Collection = {}

-- Zones ouvertes d'un joueur (Zones) ; nil : aucune de celles qui gardent un gribouillis
type Open = { [string]: boolean }?

-- [id de rareté] = son rang, de la plus courante à la plus rare
Collection.RANKS = {}
for rank, rarity in RARITIES do
	Collection.RANKS[rarity.id] = rank
end
local SURE = Collection.RANKS[settings.sure]

-- Cette méthode permet de créer la collection d'un nouveau joueur ; `Collection.fill` y met ensuite Blot.
function Collection.new()
	return {
		-- [id] = nombre d'exemplaires trouvés ; absent : jamais trouvé
		copies = {},
		-- [id] = encre qu'il a rapportée depuis toujours : ce qu'il a peint, et ce que son coup a fait gagner
		earned = {},
		-- Une entrée par case : l'`id` de son gribouillis, ou "" si elle est vide
		team = {},
		-- Compteur garanti : boulettes de suite sans aquarelle ni néon
		pity = 0,
		-- Doublons de suite : au bout de Balance.boulettes.newAfter, la suivante donne un nouveau
		doubles = 0,
		-- Boulettes achetées (leur prix en dépend), et boulettes offertes pas encore ouvertes : la rareté promise, ou "any"
		bought = 0,
		gifts = {},
		-- [case] = { id, stand } : gribouillis que cette version du jeu ne connaît pas, et qui le remplace (voir SaveFormat)
		hidden = {},
		-- Vrai quand `describe` doit refaire son résumé
		isChanged = true,
	}
end

-- Cette méthode permet de compter l'encre que rapporte un gribouillis lorsqu'un dessin est payé.
function Collection.earn(collection, id: string, ink: number)
	collection.earned[id] = (collection.earned[id] or 0) + ink
end

-- Cette méthode permet de résumer cette encre en attribut du joueur : « blot=120,zippy=45 ». À part de `describe`, car elle change à
-- chaque dessin fini.
function Collection.describeEarned(collection): string
	local list = {}
	for _, character in Characters.LIST do
		local ink = math.floor(collection.earned[character.id] or 0)
		if ink > 0 then
			table.insert(list, `{character.id}={string.format("%.0f", ink)}`)
		end
	end
	return table.concat(list, ",")
end

-- Cette méthode permet de connaître la vitesse de peinture d'un gribouillis (1 = sans étoile) lorsqu'il travaille.
function Collection.power(collection, id: string): number
	return 1 + Balance.stars.gain * Upgrades.stars(collection.copies[id] or 1)
end

-- Cette méthode permet de compter les gribouillis différents trouvés : c'est ce que regardent les portes des zones (Zones).
function Collection.found(collection): number
	local count = 0
	for _, character in Characters.LIST do
		count += if collection.copies[character.id] then 1 else 0
	end
	return count
end

-- Cette méthode permet de trouver un gribouillis possédé qui n'a pas de case, dans l'ordre du catalogue ; nil s'il n'y en a pas.
local function benched(collection): string?
	for _, character in Characters.LIST do
		if collection.copies[character.id] and not table.find(collection.team, character.id) then
			return character.id
		end
	end
	return nil
end

-- Cette méthode permet de compter ce qu'apporte la case `slot` que le joueur vient de payer, avant de l'ouvrir : son gribouillis, ou un
-- exemplaire de plus s'il l'avait déjà. Renvoie `gift` (Upgrades.slotGift) et de qui il s'agit.
function Collection.addSlot(collection, slot: number): (string, string?)
	local starter = Balance.slots.starters[slot]
	local copies = if starter then collection.copies[starter] or 0 else 0
	if starter then
		collection.copies[starter] = copies + 1
		collection.isChanged = true
	end
	return Upgrades.slotGift(slot, copies), starter
end

-- Cette méthode permet de mettre l'équipe à la taille de `slots` cases lorsqu'une case s'ouvre : les premières amènent
-- toujours leur gribouillis, même si une boulette l'avait déjà donné ; les suivantes restent vides.
function Collection.fill(collection, slots: number)
	local team = collection.team
	for slot = 1, slots do
		local starter = Balance.slots.starters[slot]
		if starter then
			collection.copies[starter] = collection.copies[starter] or 1
		end
		if starter and (team[slot] or "") == "" then
			-- Déjà placé ailleurs par un échange : sa case revient à un gribouillis qui attend
			team[slot] = if table.find(team, starter) then benched(collection) or "" else starter
		end
		team[slot] = team[slot] or ""
	end
	collection.isChanged = true
end

-- Cette méthode permet de mettre un gribouillis dans une case lorsque le joueur le demande ; renvoie la réussite et, sinon, la
-- raison : "slot" (case inexistante), "locked" (non possédé ou inconnu), "twice" (déjà dans l'équipe).
function Collection.equip(collection, slot: any, id: any): (boolean, string?)
	-- `team[slot]` n'existe que pour une case achetée : textes, fractions et NaN sont écartés du même coup
	if type(slot) ~= "number" or not collection.team[slot] then
		return false, "slot"
	elseif type(id) ~= "string" or not collection.copies[id] then
		return false, "locked"
	elseif table.find(collection.team, id) then
		return false, "twice"
	end
	collection.team[slot] = id
	collection.isChanged = true
	return true, nil
end

-- Cette méthode permet de tirer une rareté selon les chances annoncées ; `neon` : ce que le beffroi y ajoute (Rarity.oddsOf). Renvoie son rang.
local function roll(random: () -> number, neon: number?): number
	local pick = random()
	for rank in RARITIES do
		pick -= Rarity.oddsOf(rank, neon)
		if pick < 0 then
			return rank
		end
	end
	return #RARITIES
end

-- Cette méthode permet de lister les gribouillis d'une rareté qui peuvent sortir, zones ouvertes `zones` ; seulement ceux qui manquent au joueur si
-- `onlyNew`.
local function pool(collection, rank: number, onlyNew: boolean, zones: Open): { string }
	local list = {}
	for _, character in Characters.LIST do
		local isOut = character.rarity == RARITIES[rank].id and Characters.isOut(character, zones)
		if isOut and not (onlyNew and collection.copies[character.id]) then
			table.insert(list, character.id)
		end
	end
	return list
end

-- Cette méthode permet de trouver un nouveau gribouillis lorsqu'une boulette qui en promet un est tombée sur une rareté complète : on
-- monte vers les plus rares, jusqu'au rang `top`, puis on redescend. Liste vide s'il n'en reste aucun.
local function anyNew(collection, from: number, top: number, zones: Open): ({ string }, number)
	for step = 1, 2 * #RARITIES do
		local rank = if step <= #RARITIES then from + step else from - (step - #RARITIES)
		if RARITIES[rank] and rank <= top then
			local list = pool(collection, rank, true, zones)
			if #list > 0 then
				return list, rank
			end
		end
	end
	return {}, from
end

-- Cette méthode permet d'ouvrir une boulette ; `gift` : elle est offerte, donc donne un nouveau tant qu'il en reste (sa rareté
-- promise, ou "any") ; celle qui suit trop de doublons aussi. `zones` : celles du joueur ; qui vit dans une zone fermée ne sort jamais, pas même d'une
-- offerte. `neon` : chance de néon en plus. Renvoie ce qui en sort : { id, rarity, isNew, copies, stars, hasStar, isSure }.
function Collection.open(collection, random: () -> number, gift: string?, zones: Open, neon: number?)
	local rank = roll(random, neon)
	rank = gift and Collection.RANKS[gift] or rank
	local isSure = rank < SURE and collection.pity + 1 >= settings.sureAfter
	if isSure then
		rank = SURE
	end
	local isDue = gift == nil
		and collection.doubles >= settings.newAfter
		and Upgrades.promisesNew(collection.copies, zones)
	local list = pool(collection, rank, gift ~= nil or isDue, zones)
	-- Les deux garanties à la fois, aquarelles toutes trouvées : l'aquarelle d'abord, le nouveau reste dû à la suivante
	if #list == 0 and not (isDue and isSure) then
		list, rank = anyNew(collection, rank, if isDue then SURE else #RARITIES, zones)
	end
	if #list == 0 then
		list = pool(collection, rank, false, zones)
	end
	-- Une offerte peut redescendre sous l'aquarelle si toutes sont trouvées : la garantie reste alors due à la suivante
	collection.pity = if rank >= SURE then 0 else math.min(collection.pity + 1, settings.sureAfter - 1)

	local id = list[math.floor(random() * #list) + 1]
	local before = collection.copies[id] or 0
	collection.copies[id] = before + 1
	collection.doubles = if before == 0 then 0 else math.min(collection.doubles + 1, settings.newAfter)
	collection.isChanged = true
	if before == 0 then
		-- Un nouveau prend la première case vide ; sans case libre, il attend dans le carnet
		local empty = table.find(collection.team, "")
		if empty then
			collection.team[empty] = id
		end
	end
	local stars = Upgrades.stars(before + 1)
	return {
		id = id,
		rarity = RARITIES[rank].id,
		isNew = before == 0,
		copies = before + 1,
		stars = stars,
		hasStar = before > 0 and stars > Upgrades.stars(before),
		isSure = isSure,
	}
end

-- Cette méthode permet d'offrir une boulette, à ouvrir plus tard ; `rarity` : sa rareté promise, sinon au hasard.
function Collection.give(collection, rarity: string?)
	table.insert(collection.gifts, rarity or "any")
	collection.isChanged = true
end

-- Cette méthode permet de résumer la collection en attributs du joueur ; refait seulement après un changement, car le serveur
-- le demande à chaque image. `Carnet` : « blot=2,zippy=1 », les exemplaires de chacun.
function Collection.describe(collection): { [string]: any }
	if collection.isChanged then
		local carnet = {}
		for _, character in Characters.LIST do
			local copies = collection.copies[character.id]
			if copies then
				table.insert(carnet, `{character.id}={copies}`)
			end
		end
		collection.isChanged = false
		collection.summary = {
			Team = table.concat(collection.team, ","),
			Carnet = table.concat(carnet, ","),
			Pity = collection.pity,
			Doubles = collection.doubles,
			BoulettesGifted = #collection.gifts,
		}
	end
	return collection.summary
end

return table.freeze(Collection)
