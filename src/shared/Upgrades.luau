-- Catalogue des achats : ce que le joueur possède, ce qui vient ensuite et à quel prix. Lu par le serveur et l'interface.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))

local Upgrades = {
	KINDS = { "pot", "brush", "notch", "scribble" },
	-- Attribut du joueur (et champ de son portefeuille) qui porte le palier de chaque famille d'achat
	FIELDS = { pot = "PotTier", brush = "BrushTier", notch = "BrushNotch", scribble = "Slots" },
	START = { pot = 1, brush = 1, notch = 0, scribble = 1 },
	-- Boutique (Layout.SHOPS) où chaque famille se vend ; les boulettes, au kiosque
	SHOPS = { pot = "art", brush = "art", notch = "art", scribble = "kiosk", boulette = "kiosk" },
	-- `scribble` : les cases vendues au présentoir, chacune avec son gribouillis
	LISTS = { pot = Balance.pots, brush = Balance.brushes, scribble = {} },
	-- Un seul exemplaire de chacun dans la troupe : plus de cases que de gribouillis ne servirait à rien
	MAX_SLOTS = math.min(Balance.slots.max, #Characters.LIST),
}

-- Cette méthode permet d'arrondir un prix calculé à deux chiffres significatifs, lisibles sur une étiquette.
local function round(price: number): number
	local step = 10 ^ (math.floor(math.log10(price)) - 1)
	return math.round(price / step) * step
end

-- Cette méthode permet de connaître le prix de la n-ième case ; nil s'il n'y en a pas autant.
function Upgrades.slotPrice(slot: number): number?
	local settings = Balance.slots
	local listed = #settings.prices
	if slot > Upgrades.MAX_SLOTS then
		return nil
	end
	return settings.prices[slot] or round(settings.prices[listed] * settings.ratio ^ (slot - listed))
end

-- Cette méthode permet de connaître le prix de la prochaine boulette lorsque le joueur en a déjà acheté `bought`.
function Upgrades.boulettePrice(bought: number): number
	local settings = Balance.boulettes
	return round(settings.price * math.min(settings.ratio ^ bought, settings.cap))
end

-- Cette méthode permet de compter les étoiles d'un gribouillis selon ses exemplaires : le premier n'est pas un doublon.
function Upgrades.stars(copies: number): number
	local stars = 0
	for _, doubles in Balance.stars.at do
		stars += if copies - 1 >= doubles then 1 else 0
	end
	return stars
end

for slot = 1, Balance.slots.onStand do
	local id = Balance.slots.starters[slot]
	local character = Characters.BY_ID[id]
	Upgrades.LISTS.scribble[slot] =
		{ id = id, name = character.name, perk = character.perk, price = Upgrades.slotPrice(slot) }
end

-- Cette méthode permet de calculer le prochain cran du pinceau tenu lorsqu'il en reste ; prix arrondi à deux chiffres.
local function nextNotch(brush: number, notch: number)
	local settings = Balance.notches
	if notch >= settings.count then
		return nil
	end
	local held, following = Balance.brushes[brush], Balance.brushes[brush + 1]
	local low = math.max(settings.first, held.price)
	local high = if following then following.price else settings.after
	local price = low * (high / low) ^ ((notch + 1) / (settings.count + 1))
	return {
		name = `Brush Speed +{notch + 1}`,
		perk = `Paints {math.round(settings.gain * 100)}% faster`,
		price = round(price),
	}
end

-- Cette méthode permet d'obtenir le prochain article d'une famille (nil au maximum) ; `tierOf` renvoie le palier possédé
-- de n'importe quelle famille, car le prix d'un cran dépend du pinceau tenu.
function Upgrades.next(kind: string, tierOf: (kind: string) -> number)
	if kind == "notch" then
		return nextNotch(tierOf("brush"), tierOf("notch"))
	end
	return Upgrades.LISTS[kind][tierOf(kind) + 1]
end

-- Cette méthode permet de lire les paliers d'un joueur dans ses attributs lorsque l'interface en a besoin.
function Upgrades.reader(player: Player): (kind: string) -> number
	return function(kind)
		return player:GetAttribute(Upgrades.FIELDS[kind]) or Upgrades.START[kind]
	end
end

-- Cette méthode permet de connaître le temps entre deux coups de pinceau lorsque le joueur possède `notch` crans.
function Upgrades.strokeInterval(notch: number): number
	return Balance.stroke.interval / (1 + Balance.notches.gain * notch)
end

-- Cette méthode permet de trouver le prochain achat le moins cher, toutes familles confondues, lorsque l'interface
-- l'annonce ; `tierOf` renvoie le palier possédé d'une famille.
function Upgrades.cheapest(tierOf: (kind: string) -> number): (string?, any)
	local bestKind, best = nil, nil
	for _, kind in Upgrades.KINDS do
		local item = Upgrades.next(kind, tierOf)
		if item and (best == nil or item.price < best.price) then
			bestKind, best = kind, item
		end
	end
	return bestKind, best
end

return table.freeze(Upgrades)
