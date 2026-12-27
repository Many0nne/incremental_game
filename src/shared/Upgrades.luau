-- Catalogue des achats : ce que le joueur possède, ce qui vient ensuite et à quel prix. Lu par le serveur et l'interface.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))
local Zones = require(Shared:WaitForChild("Zones"))

local Upgrades = {
	KINDS = { "pot", "brush", "notch", "scribble", "shoes", "glider", "tail" },
	-- Attribut du joueur (et champ de son portefeuille) qui porte le palier de chaque famille d'achat
	FIELDS = {
		pot = "PotTier",
		brush = "BrushTier",
		notch = "BrushNotch",
		scribble = "Slots",
		shoes = "ShoeTier",
		glider = "GliderTier",
		tail = "TailTier",
	},
	START = { pot = 1, brush = 1, notch = 0, scribble = 1, shoes = 0, glider = 0, tail = 0 },
	-- Boutique (Layout.SHOPS) des cases et des boulettes ; tout autre article porte la sienne (`shop`)
	KIOSK = "kiosk",
	-- `scribble` : les cases vendues au présentoir, chacune avec son gribouillis
	LISTS = {
		pot = Balance.pots,
		brush = Balance.brushes,
		scribble = {},
		shoes = Balance.shoes,
		glider = Balance.gliders,
		tail = Balance.tails,
	},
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

-- Cette méthode permet de compter les gribouillis différents trouvés, selon les exemplaires (`copies`).
function Upgrades.found(copies: { [string]: number }): number
	local found = 0
	for _, character in Characters.LIST do
		found += if copies[character.id] then 1 else 0
	end
	return found
end

-- Cette méthode permet de connaître la contenance des pots d'un palier ; `share` : ce qu'y ajoutent les grands bocaux de la boutique en Robux (0 sans eux). Le
-- serveur (Wallet) et les fiches des boutiques la lisent ici.
function Upgrades.potSize(tier: number, share: number): number
	return Balance.pots[tier].capacity * (1 + share)
end

-- Cette méthode permet de connaître le prix de la prochaine boulette : il suit le nombre de gribouillis différents trouvés (Balance.boulettes.prices).
function Upgrades.boulettePrice(copies: { [string]: number }): number
	local prices = Balance.boulettes.prices
	return prices[math.clamp(Upgrades.found(copies), 1, #prices)]
end

-- Cette méthode permet de compter les étoiles d'un gribouillis selon ses exemplaires : le premier n'est pas un doublon.
function Upgrades.stars(copies: number): number
	local stars = 0
	for _, doubles in Balance.stars.at do
		stars += if copies - 1 >= doubles then 1 else 0
	end
	return stars
end

-- Raretés qu'une boulette d'après un doublon peut promettre : jusqu'à `sure`
local PROMISED = {}
for _, rarity in Balance.boulettes.rarities do
	PROMISED[rarity.id] = true
	if rarity.id == Balance.boulettes.sure then
		break
	end
end

-- Cette méthode permet de savoir si une boulette peut encore promettre un nouveau, selon les exemplaires (`copies`) et les zones ouvertes du joueur.
function Upgrades.promisesNew(copies: { [string]: number }, zones: { [string]: boolean }?): boolean
	for _, character in Characters.LIST do
		if PROMISED[character.rarity] and not copies[character.id] and Characters.isOut(character, zones) then
			return true
		end
	end
	return false
end

-- Cette méthode permet de dire ce qu'apporte une case à qui a déjà `copies` exemplaires de son gribouillis : "empty" (elle est vide), "new",
-- "star" (un exemplaire de plus, donc une étoile) ou "more" (un exemplaire de plus, sans étoile cette fois).
function Upgrades.slotGift(slot: number, copies: number): string
	if not Balance.slots.starters[slot] then
		return "empty"
	elseif copies == 0 then
		return "new"
	end
	return if Upgrades.stars(copies + 1) > Upgrades.stars(copies) then "star" else "more"
end

for slot = 1, Balance.slots.onStand do
	local id = Balance.slots.starters[slot]
	local character = Characters.BY_ID[id]
	Upgrades.LISTS.scribble[slot] = {
		id = id,
		name = character.name,
		perk = character.perk,
		price = Upgrades.slotPrice(slot),
		shop = Upgrades.KIOSK,
	}
end

-- Cette méthode permet de calculer le prochain cran du pinceau tenu lorsqu'il en reste ; prix arrondi à deux chiffres.
local function nextNotch(brush: number, notch: number)
	local settings = Balance.notches
	-- Un pinceau sans boutique à crans n'en a pas (le Cloud Roller)
	if notch >= settings.count or not settings.shops[brush] then
		return nil
	end
	local held, following = Balance.brushes[brush], Balance.brushes[brush + 1]
	local low = math.max(settings.first, held.price)
	local high = if following and settings.shops[brush + 1] then following.price else settings.after
	local price = low * (high / low) ^ ((notch + 1) / (settings.count + 1))
	return {
		name = `Brush Speed +{notch + 1}`,
		perk = `Paints {math.round(settings.gain * 100)}% faster`,
		price = round(price),
		shop = settings.shops[brush],
	}
end

-- Cette méthode permet d'obtenir le prochain article d'une famille (nil au maximum) : { name, perk, price, shop }, `shop` étant la boutique
-- qui le vend ; `tierOf` renvoie le palier possédé de n'importe quelle famille, car le prix d'un cran dépend du pinceau tenu. Celui d'une boutique
-- en chantier n'existe pas encore.
function Upgrades.next(kind: string, tierOf: (kind: string) -> number)
	local item: any = if kind == "notch"
		then nextNotch(tierOf("brush"), tierOf("notch"))
		else Upgrades.LISTS[kind][tierOf(kind) + 1]
	return if item and Zones.isShopComing(item.shop) then nil else item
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

-- Cette méthode permet de connaître la vitesse de marche d'un joueur (studs/s) selon ses chaussures ; `tier` 0 : pieds nus.
function Upgrades.walkSpeed(tier: number): number
	local shoes = Balance.shoes[tier]
	return Balance.walk * (1 + (if shoes then shoes.gain else 0))
end

-- Cette méthode permet de décrire les crans vendus dans une boutique : un seul chronomètre, pour le pinceau tenu si elle l'accélère ; sinon pour le
-- plus proche de ceux qu'elle accélère.
local function notchArticle(shop: string, tierOf: (kind: string) -> number)
	local brush: number? = nil
	for index, own in Balance.notches.shops do
		if own == shop and (not brush or index <= tierOf("brush")) then
			brush = index
		end
	end
	if not brush then
		return nil
	end
	local held, owned = tierOf("brush"), tierOf("notch")
	local isFull = held == brush and owned >= Balance.notches.count
	local tier = if held == brush then math.min(owned + 1, Balance.notches.count) else 1
	local item = nextNotch(brush, tier - 1) :: any
	return {
		kind = "notch",
		tier = tier,
		name = item.name,
		price = item.price,
		state = if isFull then "used" elseif held == brush then "next" elseif held < brush then "later" else "past",
		before = if held < brush then Balance.brushes[brush].name else nil,
	}
end

-- Cette méthode permet de décrire la case d'équipe vide, celle qui se vend après les cases à gribouillis ; toutes vendues : la dernière.
local function slotArticle(owned: number)
	local first = #Upgrades.LISTS.scribble + 1
	local slot = math.clamp(owned + 1, first, Upgrades.MAX_SLOTS)
	return {
		kind = "scribble",
		tier = slot,
		name = `Empty slot {slot}`,
		gift = "empty",
		price = Upgrades.slotPrice(slot),
		state = if owned >= slot then "owned" elseif owned + 1 == slot then "next" else "later",
		before = if owned + 1 < slot then `Slot {slot - 1}` else nil,
	}
end

-- Cette méthode permet de garnir les étagères d'une boutique : tous ses articles, toujours les mêmes, avec leur état pour ce joueur. "used" : il
-- s'en sert ; "owned" : à lui, mais il a mieux ; "next" : à vendre ; "later" : il faut d'abord `before` ; "past" : crans d'un pinceau qu'il n'a plus.
-- Chacun : { kind, tier, name, price, state, before, id, gift }, `id` étant le gribouillis d'une case, et `gift` ce qu'elle apporte
-- (Upgrades.slotGift). `copies` : exemplaires de chaque gribouillis.
function Upgrades.shelf(shop: string, tierOf: (kind: string) -> number, copies: { [string]: number }?)
	local shelf: { any } = {}
	if shop == Upgrades.KIOSK then
		table.insert(shelf, {
			kind = "ball",
			tier = 0,
			name = "Paper Ball",
			price = Upgrades.boulettePrice(copies or {}),
			state = "next",
		})
	end
	for _, kind in Upgrades.KINDS do
		local owned = tierOf(kind)
		local list = Upgrades.LISTS[kind] or {}
		for tier, item in list do
			if item.shop == shop and tier > Upgrades.START[kind] then
				local isMine = tier <= owned
				table.insert(shelf, {
					kind = kind,
					tier = tier,
					id = item.id,
					gift = if kind == "scribble" then Upgrades.slotGift(tier, copies and copies[item.id] or 0) else nil,
					name = if kind == "scribble" then `Slot {tier}: {item.name}` else item.name,
					price = item.price,
					state = if isMine
							and tier == owned
							and kind ~= "scribble"
						then "used"
						elseif isMine then "owned"
						elseif tier == owned + 1 then "next"
						else "later",
					before = if tier <= owned + 1
						then nil
						elseif kind == "scribble" then `Slot {tier - 1}`
						else list[tier - 1].name,
				})
			end
		end
		if kind == "notch" then
			local notch = notchArticle(shop, tierOf)
			if notch then
				table.insert(shelf, notch)
			end
		elseif kind == "scribble" and shop == Upgrades.KIOSK then
			table.insert(shelf, slotArticle(owned))
		end
	end
	return shelf
end

-- Cette méthode permet de trouver le prochain achat le moins cher, toutes familles confondues, lorsque l'interface
-- l'annonce ; `tierOf` renvoie le palier possédé d'une famille ; `canShop` dit si une boutique est accessible (absent : toutes).
function Upgrades.cheapest(tierOf: (kind: string) -> number, canShop: ((shop: string) -> boolean)?): (string?, any)
	local bestKind, best = nil, nil
	for _, kind in Upgrades.KINDS do
		local item = Upgrades.next(kind, tierOf)
		local isOffered = item ~= nil and (canShop == nil or canShop(item.shop))
		if isOffered and (best == nil or item.price < best.price) then
			bestKind, best = kind, item
		end
	end
	return bestKind, best
end

return table.freeze(Upgrades)
