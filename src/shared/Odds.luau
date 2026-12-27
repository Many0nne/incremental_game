-- Ce qui peut sortir de la prochaine boulette d'un joueur, et la chance exacte de chacun, garanties comprises (Balance.boulettes, `sureAfter` et `newAfter`).
-- Le tirage (server/Collection) et l'écran des chances (client/OddsView) passent par les mêmes règles : ce qui est écrit est ce qui est tiré. Calcul pur.
--
-- `own` : ce qu'on sait du joueur, sa collection au serveur ou son carnet à l'écran (Album) ; champs lus : `copies`, `pity`, `doubles`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))
local Rarity = require(Shared:WaitForChild("Rarity"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))

local settings = Balance.boulettes
local RARITIES = settings.rarities

local Odds = {
	-- Écrit sous les chances dès qu'une d'elles est arrondie : la règle de Roblox le demande
	ROUNDED = "Probabilities are rounded and may not sum to exactly 100%.",
}

-- [id de rareté] = son rang, de la plus courante à la plus rare
Odds.RANKS = {} :: { [string]: number }
for rank, rarity in RARITIES do
	Odds.RANKS[rarity.id] = rank
end
local SURE = Odds.RANKS[settings.sure]

-- Zones ouvertes d'un joueur (Zones) ; nil : aucune de celles qui gardent un gribouillis
type Open = { [string]: boolean }?

-- Cette méthode permet de lister les gribouillis d'une rareté qui peuvent sortir, zones ouvertes `zones` ; seulement ceux qui manquent au joueur si
-- `onlyNew`.
local function pool(copies: { [string]: number }, rank: number, onlyNew: boolean, zones: Open): { string }
	local list = {}
	for _, character in Characters.LIST do
		local isOut = character.rarity == RARITIES[rank].id and Characters.isOut(character, zones)
		if isOut and not (onlyNew and copies[character.id]) then
			table.insert(list, character.id)
		end
	end
	return list
end

-- Cette méthode permet de trouver un nouveau gribouillis lorsqu'une boulette qui en promet un est tombée sur une rareté complète : on
-- monte vers les plus rares, jusqu'au rang `top`, puis on redescend. Liste vide s'il n'en reste aucun.
local function anyNew(copies: { [string]: number }, from: number, top: number, zones: Open): ({ string }, number)
	for step = 1, 2 * #RARITIES do
		local rank = if step <= #RARITIES then from + step else from - (step - #RARITIES)
		if RARITIES[rank] and rank <= top then
			local list = pool(copies, rank, true, zones)
			if #list > 0 then
				return list, rank
			end
		end
	end
	return {}, from
end

-- Cette méthode permet de savoir entre qui se joue une boulette dont la rareté tirée est de rang `rank` ; `gift` : offerte, avec sa rareté promise ou "any".
-- Renvoie les candidats, à chances égales, leur rang, et si la garantie `sureAfter` a joué.
function Odds.outcome(own, rank: number, gift: string?, zones: Open): ({ string }, number, boolean)
	rank = gift and Odds.RANKS[gift] or rank
	local isSure = rank < SURE and own.pity + 1 >= settings.sureAfter
	if isSure then
		rank = SURE
	end
	local isDue = gift == nil and own.doubles >= settings.newAfter and Upgrades.promisesNew(own.copies, zones)
	local list = pool(own.copies, rank, gift ~= nil or isDue, zones)
	-- Les deux garanties à la fois, aquarelles toutes trouvées : l'aquarelle d'abord, le nouveau reste dû à la suivante
	if #list == 0 and not (isDue and isSure) then
		list, rank = anyNew(own.copies, rank, if isDue then SURE else #RARITIES, zones)
	end
	if #list == 0 then
		list = pool(own.copies, rank, false, zones)
	end
	return list, rank, isSure
end

-- Cette méthode permet d'écrire une chance (0 à 1) sans tricher : autant de décimales qu'il en faut, au moins quatre après son premier chiffre si elle ne
-- tombe pas juste. Renvoie aussi vrai si elle est arrondie.
function Odds.percent(odds: number): (string, boolean)
	local value = odds * 100
	if value <= 0 then
		return "0%", false
	end
	local places = math.max(4, 4 - math.floor(math.log10(value) + 1e-9))
	local text = string.format(`%.{places}f`, value)
	local isRounded = math.abs((tonumber(text) :: number) - value) > 1e-9
	text = string.gsub(string.gsub(text, "0+$", ""), "%.$", "")
	return text .. "%", isRounded
end

-- Cette méthode permet de lire les chances de la prochaine boulette achetée ; `own` : le carnet (Album.read), avec `zones` et `neon`. Renvoie `tiers`, une entrée par
-- rareté, de la plus courante à la plus rare : { rarity, odds, text, rows } ; `rows` : { id, odds, text, isNew } de chaque gribouillis possible ; et `isRounded`.
function Odds.read(own)
	local chances: { [string]: number } = {}
	for rank in RARITIES do
		local odds = Rarity.oddsOf(rank, own.neon)
		local list = if odds > 0 then Odds.outcome(own, rank, nil, own.zones) else {}
		for _, id in list do
			chances[id] = (chances[id] or 0) + odds / #list
		end
	end
	local tiers, isRounded = {}, false
	for _, rarity in Rarity.LIST do
		local tier = { rarity = rarity, odds = 0, text = "", rows = {} :: { any } }
		for _, character in Characters.LIST do
			local odds = chances[character.id]
			if odds and character.rarity == rarity.id then
				local text, isCut = Odds.percent(odds)
				isRounded = isRounded or isCut
				tier.odds += odds
				table.insert(tier.rows, {
					id = character.id,
					odds = odds,
					text = text,
					isNew = own.copies[character.id] == nil,
				})
			end
		end
		tier.text = Odds.percent(tier.odds)
		table.insert(tiers, tier)
	end
	return { tiers = tiers, isRounded = isRounded }
end

-- Dernier carnet lu, et ses chances
local lastOwn: any, lastOdds: any = nil, nil

-- Cette méthode permet de relire ces chances à chaque image sans les recalculer : l'écran garde le même carnet tant que rien n'y change.
function Odds.of(own)
	if own ~= lastOwn then
		lastOwn, lastOdds = own, Odds.read(own)
	end
	return lastOdds
end

return table.freeze(Odds)
