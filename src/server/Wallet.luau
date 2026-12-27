-- Encre, pièces et paliers d'un joueur : règles pures, sans service Roblox. Seul le serveur modifie un portefeuille. L'encre ne devient
-- des pièces qu'ici, à la cuve (`pour`) : aucun gribouillis ne la change ailleurs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))

local SHEETS = Balance.moves.buvard

local Wallet = {}

-- Cette méthode permet de créer le portefeuille de départ lorsqu'un joueur arrive.
function Wallet.new()
	return {
		Ink = 0,
		Coins = 0,
		PotTier = 1,
		BrushTier = 1,
		BrushNotch = 0,
		-- Chaussures : 0, pieds nus
		ShoeTier = 0,
		-- Articles du Fossil Shop : 0, il ne l'a pas
		GliderTier = 0,
		TailTier = 0,
		-- Feuilles de Buvard : elles boivent ce qui déborde, jusqu'au prochain versement
		Sheets = 0,
		-- Cases : combien de gribouillis sur le terrain (lesquels : voir Collection)
		Slots = 1,
		pourRate = nil,
		pourPart = 0,
		-- Fraction de pièce déjà gagnée, pas encore payée
		coinPart = 0,
		-- Part de pièces en plus que donne le château de la cité (server/City)
		CitySell = 0,
		-- Achats en Robux (server/Purchases) : pièces multipliées, encre versée plus vite, contenance en plus
		PayTimes = 1,
		PourTimes = 1,
		JarShare = 0,
	}
end

-- Cette méthode permet de connaître ce que l'encre versée rapporte en plus : la somme des parts de chaque source (0,12 : 12 % de plus). Elles
-- s'ajoutent, elles ne se multiplient pas ; une source de plus est une ligne ici.
function Wallet.sellBonus(wallet): number
	local bonus = 0
	local tail = Balance.tails[wallet.TailTier]
	bonus += if tail then tail.sells else 0
	bonus += wallet.CitySell
	return bonus
end

-- Cette méthode permet de connaître la contenance des pots sans les feuilles de Buvard : celle du palier, et les grands bocaux de la boutique en Robux.
local function potSize(wallet): number
	return Balance.pots[wallet.PotTier].capacity * (1 + wallet.JarShare)
end

-- Cette méthode permet de connaître la contenance des pots, feuilles de Buvard comprises, lorsqu'on remplit ou qu'on affiche la jauge.
function Wallet.capacity(wallet): number
	return math.round(potSize(wallet) * (1 + wallet.Sheets * SHEETS.share))
end

-- Cette méthode permet de donner des pièces lorsque le joueur en gagne, d'où qu'elles viennent : la double paie les multiplie ici, et nulle part ailleurs.
-- Renvoie ce qu'il a vraiment reçu.
function Wallet.earn(wallet, coins: number): number
	local paid = coins * wallet.PayTimes
	wallet.Coins += paid
	return paid
end

-- Cette méthode permet d'ajouter une feuille lorsque Buvard fait son coup, jusqu'à son maximum.
function Wallet.addSheet(wallet)
	wallet.Sheets = math.min(wallet.Sheets + 1, SHEETS.most)
end

-- Cette méthode permet de retirer les feuilles que l'encre restante ne mouille plus lorsqu'on verse : elles se vident les premières.
local function wring(wallet)
	local pot = potSize(wallet)
	local over = math.max(wallet.Ink - pot, 0)
	wallet.Sheets = math.min(wallet.Sheets, if over > 0 then math.ceil(over / (pot * SHEETS.share) - 1e-6) else 0)
end

-- Cette méthode permet de faire sortir de l'encre des pots lorsqu'on la verse, à la cuve ou dans un bâtiment de la cité.
function Wallet.drain(wallet, amount: number)
	wallet.Ink -= amount
	wring(wallet)
end

-- Cette méthode permet d'ajouter de l'encre lorsqu'un dessin est fini ; renvoie ce qui est vraiment entré dans les pots.
function Wallet.addInk(wallet, amount: number): number
	local stored = math.clamp(Wallet.capacity(wallet) - wallet.Ink, 0, amount)
	wallet.Ink += stored
	return stored
end

-- Cette méthode permet de connaître le temps qu'il faut pour verser des pots pleins : plus long pour de grands pots, plus court avec une grande
-- troupe (`crew`, un seul gribouillis par défaut).
function Wallet.pourSeconds(wallet, crew: number?): number
	local helpers = math.max((crew or 1) - 1, 0)
	return Balance.pots[wallet.PotTier].pour / (1 + Balance.workshop.pourHelp * helpers) / wallet.PourTimes
end

-- Cette méthode permet de connaître l'encre versée par seconde, celle qui vide des pots pleins en `pourSeconds`.
function Wallet.flow(wallet, crew: number?): number
	return Wallet.capacity(wallet) / Wallet.pourSeconds(wallet, crew)
end

-- Cette méthode permet de changer l'encre en pièces petit à petit lorsque le joueur se tient devant la cuve ;
-- le débit est fixé au début du versement, pour vider des pots pleins en `pourSeconds`. `crew` : gribouillis qui versent avec lui. Renvoie les
-- pièces gagnées.
function Wallet.pour(wallet, dt: number, crew: number?): number
	if wallet.Ink <= 0 then
		wallet.pourRate = nil
		return 0
	end
	if not wallet.pourRate then
		wallet.pourRate = Wallet.flow(wallet, crew)
		wallet.pourPart = 0
	end
	wallet.pourPart += wallet.pourRate * dt
	local poured = math.min(math.floor(wallet.pourPart), wallet.Ink)
	wallet.pourPart -= poured
	Wallet.drain(wallet, poured)
	-- Les pièces restent entières : ce qui dépasse attend le pas suivant, et le versement d'après
	wallet.coinPart += poured * Balance.workshop.coinsPerInk * (1 + Wallet.sellBonus(wallet)) * Balance.testCoinMultiplier
	local coins = math.floor(wallet.coinPart + 1e-6)
	wallet.coinPart = math.max(wallet.coinPart - coins, 0)
	return Wallet.earn(wallet, coins)
end

-- Cette méthode permet d'arrêter un versement lorsque le joueur quitte la cuve.
function Wallet.stopPour(wallet)
	wallet.pourRate = nil
end

-- Cette méthode permet de payer un prix lorsque le joueur a assez de pièces ; renvoie faux, sans rien débiter, sinon.
function Wallet.spend(wallet, price: number): boolean
	if wallet.Coins < price then
		return false
	end
	wallet.Coins -= price
	return true
end

-- Cette méthode permet d'acheter le palier suivant d'une famille lorsque le joueur a assez de pièces ;
-- renvoie la réussite et, sinon, la raison ("unknown", "max" ou "poor").
function Wallet.buy(wallet, kind: string): (boolean, string?)
	local field = Upgrades.FIELDS[kind]
	if not field then
		return false, "unknown"
	end
	local item = Upgrades.next(kind, function(name)
		return wallet[Upgrades.FIELDS[name]]
	end)
	if not item then
		return false, "max"
	end
	if not Wallet.spend(wallet, item.price) then
		return false, "poor"
	end
	wallet[field] += 1
	if kind == "brush" then
		wallet.BrushNotch = 0
	end
	return true, nil
end

return table.freeze(Wallet)
