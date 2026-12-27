-- La fiche d'un article en boutique : ce qu'il change par rapport à ce qu'on a, et ce que dit son bouton. Calcul pur, testé hors Roblox ;
-- l'article vient de Upgrades.shelf.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))

local ShopCard = {}

-- Cette méthode permet d'écrire un nombre avec ses virgules de milliers.
local function number(value: number): string
	local text, count = tostring(math.floor(value)), 1
	while count > 0 do
		text, count = string.gsub(text, "^(-?%d+)(%d%d%d)", "%1,%2")
	end
	return text
end

-- Cette méthode permet de dire ce que peint un pinceau d'un seul coup.
local function brushWords(tier: number): string
	local brush = Balance.brushes[tier]
	if brush.shape ~= "nearest" then
		-- Plus longue que large, la bande part loin devant soi
		return if brush.depth > brush.width then "a long band" else "a whole band"
	end
	return if brush.count == 1 then "1 drawing" else `{brush.count} drawings`
end

-- Cette méthode permet d'écrire un gain de vitesse en pour cent.
local function percent(gain: number): string
	return `+{math.round(gain * 100)}%`
end

-- Mesure d'une famille à un palier : ce qu'elle vaut, et de quoi l'on parle
local MEASURES = {
	pot = function(tier: number, jars: number): (string, string)
		return number(Upgrades.potSize(tier, jars)), "ink"
	end,
	brush = function(tier: number): (string, string)
		return brushWords(tier), ""
	end,
	notch = function(tier: number): (string, string)
		return percent(Balance.notches.gain * tier), "paint speed"
	end,
	shoes = function(tier: number): (string, string)
		return percent(if tier > 0 then Balance.shoes[tier].gain else 0), "walk speed"
	end,
}

-- Cette méthode permet d'écrire la ligne d'effet : « 1,000 → 2,500 ink » pour ce qui changerait quelque chose, « 400 ink » pour ce qu'on a déjà.
-- `jars` : ce qu'ajoutent les grands bocaux du joueur (Premium.jars), pour écrire ce que ses pots contiendront vraiment.
function ShopCard.effect(article, tierOf: (kind: string) -> number, jars: number?): string
	if article.kind == "ball" then
		return "1 surprise gribouilli"
	elseif article.kind == "scribble" then
		if article.state == "owned" then
			return "1 more in your crew"
		elseif not article.id then
			return `{tierOf("scribble")} → {article.tier} in your crew`
		end
		local who = Characters.BY_ID[article.id].name
		return if article.gift == "star"
			then `Slot + star for {who}`
			elseif article.gift == "more" then `Slot + 1 more {who}`
			else `Slot + {who}`
	elseif article.kind == "glider" or article.kind == "tail" then
		-- Un seul exemplaire : rien à comparer, on dit ce qu'il fait ; le planeur à soi, comment s'en servir
		return if article.kind == "glider" and article.state == "used"
			then "Up high, jump twice to fly!"
			else Upgrades.LISTS[article.kind][article.tier].perk
	end
	local measure = MEASURES[article.kind]
	local more = jars or 0
	local goal, unit = measure(article.tier, more)
	local tail = if unit ~= "" then ` {unit}` else ""
	if article.state == "used" or article.state == "owned" or article.state == "past" then
		return goal .. tail
	end
	-- Les crans repartent de zéro avec chaque pinceau
	local owned = if article.kind == "notch" and article.state == "later" then 0 else tierOf(article.kind)
	local now = measure(owned, more)
	return `{now} → {goal}{tail}`
end

-- Cette méthode permet de connaître le bouton d'un article : ses mots, et son genre. "buy" : vert, il achète ; "poor" : rouge ; "mine" : à lui ;
-- "wait" : pas encore son tour.
function ShopCard.button(article, coins: number): (string, string)
	if article.state == "used" then
		return "In use", "mine"
	elseif article.state == "owned" then
		return "Yours", "mine"
	elseif article.state == "past" then
		return "Old brush only", "wait"
	elseif article.state == "later" then
		return `{article.before} first`, "wait"
	elseif coins < article.price then
		return "Too expensive", "poor"
	end
	return if article.kind == "ball" then "Open one" else "Buy", "buy"
end

-- Cette méthode permet d'annoncer ce qu'une case achetée vient d'apporter ; `gift`, `id` : voir Collection.addSlot.
function ShopCard.slotNews(gift: string, id: string?): string
	local who = if id then Characters.BY_ID[id].name else ""
	return if gift == "star"
		then `+1 star for {who}!`
		elseif gift == "more" then `+1 {who}!`
		elseif gift == "new" then `{who} joins you!`
		else "Empty slot: fill it!"
end

-- Cette méthode permet de savoir quoi demander au serveur pour acheter un article : l'action, puis ses précisions (Sim.request).
function ShopCard.order(article): (string, string?, number?)
	if article.kind == "ball" then
		return "boulette", article.price, nil
	elseif article.kind == "scribble" then
		return "slot", nil, nil
	end
	return "buy", article.kind, article.tier
end

return table.freeze(ShopCard)
