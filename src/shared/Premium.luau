-- La boutique en Robux : le seul fichier à modifier pour changer un prix, une durée, un effet, ou coller un identifiant (docs/design/boutique.md). Règles :
-- server/Purchases ; paiement et reçus : server/Checkout ; écran : client/StoreView. Les boutiques en pièces, elles, sont dans Balance.
--
-- `robloxId` : celui du produit ou du pass dans le Creator Hub. À 0, l'article s'affiche « Soon » et ne se vend pas ; dans Studio, il se simule.
-- `price` : en Robux, montré tant que Roblox n'a pas donné le vrai (GetProductInfoAsync).
-- `isRisky` : caché et refusé là où les objets aléatoires payants sont interdits. Il fait gagner plus de pièces, et les pièces achètent des boulettes. Les deux
-- passes restent en vente partout : + 20 % de gains au plus, les deux ensemble (docs/design/boutique.md).
export type Item = {
	-- Son nom dans la sauvegarde : ne jamais le changer, ni en réutiliser un
	id: string,
	-- "product" : se rachète ; "pass" : une fois, pour toujours
	kind: string,
	robloxId: number,
	price: number,
	name: string,
	-- Ce qu'il fait, en une ligne, pour un enfant de 9 ans
	words: string,
	-- Images de assets/art, sans leurs marges
	images: { string },
	-- Durée ajoutée par un achat, en secondes
	seconds: number?,
	-- Une seule fois par compte, bien que ce soit un produit
	isOnce: boolean?,
	isRisky: boolean?,
}

local Premium = {
	-- Double paie : tout ce que gagne le joueur en pièces est multiplié par `times`
	pay = { times = 2 },
	-- Troupe en fête : ajouté à la vitesse de la troupe, comme un cran de boombox (Balance.beat, 0,6) : les deux s'ajoutent, ils ne se multiplient pas
	party = { pace = 1 },
	-- Averse : `clouds` pluies à la fois, relancées toutes les `burst` secondes autour du joueur ; `spread` : écart entre elles, en studs
	shower = { clouds = 3, burst = 5, spread = 24 },
	-- Versement éclair : l'encre coule `times` fois plus vite
	pour = { times = 2 },
	-- Grands bocaux : contenance en plus
	jars = { share = 0.5 },
	-- Pack de départ : ce qu'il donne à garder ; et la couleur de sa traînée, qui n'est qu'à lui
	pack = {
		charges = { pay = 3, shower = 3 },
		streak = {
			Color3.fromRGB(255, 77, 94),
			Color3.fromRGB(255, 184, 0),
			Color3.fromRGB(61, 220, 85),
			Color3.fromRGB(48, 128, 255),
			Color3.fromRGB(190, 90, 255),
		},
	},
	-- Zone dont la porte ouverte met la pastille du pack sur le bouton
	PACK_ZONE = "docks",
	-- Le signe Robux dans les polices de Roblox
	ROBUX = utf8.char(0xE002),
}

-- Dans l'ordre de l'écran
Premium.LIST = {
	{
		id = "pack",
		kind = "product",
		robloxId = 3753754783,
		price = 79,
		name = "Starter Pack",
		words = "3 Double Pays + 3 Paint Showers + a rainbow trail!",
		images = { "interface/piece", "page/bombe_rempli" },
		isOnce = true,
		isRisky = true,
	},
	{
		id = "pay",
		kind = "product",
		robloxId = 3753754710,
		price = 39,
		name = "Double Pay",
		words = "2x coins for 15 minutes",
		images = { "interface/piece" },
		seconds = 15 * 60,
		isRisky = true,
	},
	{
		id = "party",
		kind = "product",
		robloxId = 3753754731,
		price = 25,
		name = "Crew Party",
		words = "Much faster crew, 10 minutes",
		-- Blot à l'ouvrage : une boombox se confondrait avec celle de la page
		images = { "gribouillis/blot_peinture" },
		seconds = 10 * 60,
		isRisky = true,
	},
	{
		id = "shower",
		kind = "product",
		robloxId = 3753754748,
		price = 15,
		name = "Paint Shower",
		words = "It rains paint on your page!",
		images = { "page/bombe_rempli" },
		seconds = 40,
	},
	{
		id = "vat",
		kind = "product",
		robloxId = 3753754768,
		price = 25,
		name = "Flying Vat",
		words = "Pour ink anywhere, 15 minutes",
		images = { "atelier/cuve" },
		seconds = 15 * 60,
		isRisky = true,
	},
	{
		id = "pour",
		kind = "pass",
		robloxId = 2134159067,
		price = 49,
		name = "Quick Pour",
		words = "Pour ink 2x faster, forever",
		images = { "butin/goutte_encre" },
	},
	{
		id = "jars",
		kind = "pass",
		robloxId = 2133635920,
		price = 149,
		name = "Big Jars",
		words = "Jars hold 50% more, forever",
		images = { "page/bouteille_rempli" },
	},
} :: { Item }

Premium.BY_ID = {} :: { [string]: Item }
for _, item in Premium.LIST do
	Premium.BY_ID[item.id] = item
end

-- Cette méthode permet de retrouver l'article d'un reçu ou d'un pass par son identifiant Roblox ; jamais par 0, celui des articles pas encore créés.
function Premium.find(kind: string, robloxId: any): Item?
	for _, item in Premium.LIST do
		if item.kind == kind and item.robloxId ~= 0 and item.robloxId == robloxId then
			return item
		end
	end
	return nil
end

-- Cette méthode permet d'écrire un temps restant : « 14:32 », « 0:09 », « 1:02:05 ».
function Premium.clock(seconds: number): string
	local left = math.max(math.ceil(seconds), 0)
	local hours, minutes = left // 3600, left // 60 % 60
	if hours > 0 then
		return string.format("%d:%02d:%02d", hours, minutes, left % 60)
	end
	return string.format("%d:%02d", minutes, left % 60)
end

-- Cette méthode permet de résumer des nombres par article en attribut du joueur : « pay=3,shower=2 » ; les zéros n'y sont pas.
function Premium.describe(counts: { [string]: number }): string
	local list = {}
	for _, item in Premium.LIST do
		local count = math.ceil(counts[item.id] or 0)
		if count > 0 then
			table.insert(list, `{item.id}={count}`)
		end
	end
	return table.concat(list, ",")
end

-- Cette méthode permet de relire ce résumé.
local function counts(text: string?): { [string]: number }
	local result = {}
	for id, count in string.gmatch(text or "", "(%w+)=(%d+)") do
		result[id] = tonumber(count)
	end
	return result
end

-- Cette méthode permet de lire les achats du joueur lorsque l'écran se dessine ; `get` renvoie un de ses attributs (Purchases.describe). `left` : secondes
-- restantes ; `charges` : ceux à déclencher ; `owned` : passes, et le pack ; `isOpen` : les articles `isRisky` sont permis, faux tant que Roblox n'a pas répondu ;
-- `isPackNew` : la pastille du bouton.
function Premium.read(get: (name: string) -> any)
	local owned = {}
	for id in counts(get("StoreOwned")) do
		owned[id] = true
	end
	return {
		left = counts(get("StoreLeft")),
		charges = counts(get("StoreCharges")),
		owned = owned,
		isOpen = get("StoreOpen") == true,
		isPackNew = get("StorePackNew") == true,
	}
end

-- Cette méthode permet de lister les articles à montrer à ce joueur : ni ceux que son pays interdit, ni le pack déjà acheté.
function Premium.shelf(view): { Item }
	local list = {}
	for _, item in Premium.LIST do
		local isHidden = item.isRisky and not view.isOpen or item.isOnce and view.owned[item.id]
		if not isHidden then
			table.insert(list, item)
		end
	end
	return list
end

-- Cette méthode permet de connaître le bouton d'un article : ses mots, et son genre. "use" : il en a en réserve, un appui en déclenche un ; "mine" : à lui
-- pour toujours ; "soon" : pas encore en vente ; "buy" : son prix. `price` : celui de Roblox, nil tant qu'on ne l'a pas ; `isStudio` : les achats se simulent.
function Premium.button(item: Item, view, price: number?, isStudio: boolean): (string, string)
	local charges = view.charges[item.id] or 0
	if charges > 0 then
		return `Use ({charges} left)`, "use"
	elseif view.owned[item.id] then
		return "Yours!", "mine"
	elseif item.robloxId == 0 and not isStudio then
		return "Soon", "soon"
	end
	-- Un identifiant sans prix reçu : celui d'ici pourrait être faux, la fenêtre de Roblox dira le vrai
	local shown = price or (if item.robloxId == 0 then item.price else nil)
	return if shown then `{Premium.ROBUX} {shown}` else "Buy", "buy"
end

return table.freeze(Premium)
