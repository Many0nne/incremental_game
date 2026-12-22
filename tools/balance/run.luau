-- Rapport d'équilibrage, depuis la racine du dépôt : `lune run tools/balance/run.luau [base|variantes]` (tout par défaut).
-- Toutes les durées sont du temps de jeu cumulé, pas des jours. Hypothèses dans config.luau.
local process = require("@lune/process")

local beeswarm = require("./beeswarm")
local config = require("./config")
local sim = require("./sim")

local SEEDS = 15
local COUNTS = { 2, 5, 10, 15, 25, 35, 40 }

-- Cette méthode permet d'afficher une durée lorsqu'elle est en secondes (« - » si jamais atteinte).
local function duration(seconds: number?): string
	if not seconds then
		return "-"
	elseif seconds < 3600 then
		return string.format("%.0f min", seconds / 60)
	end
	return string.format("%.1f h", seconds / 3600)
end

-- Cette méthode permet de copier les réglages lorsqu'une variante n'en change qu'une partie.
local function clone(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, item in value do
		copy[key] = clone(item)
	end
	return copy
end

-- Cette méthode permet de prendre la valeur du milieu lorsque les tirages varient d'une partie à l'autre.
local function median(values)
	table.sort(values)
	return values[math.ceil(#values / 2)]
end

-- Cette méthode permet de jouer la même partie avec plusieurs tirages lorsqu'on veut un résultat stable.
local function playAll(settings, profile: string, hours: number, stopAt: number?)
	local runs = {}
	for seed = 1, SEEDS do
		table.insert(runs, sim.play(settings, profile, hours, seed, stopAt))
	end
	return runs
end

-- Cette méthode permet de lire le temps médian d'un jalon lorsqu'il est atteint par au moins la moitié des parties.
local function when(runs, read): number?
	local times = {}
	for _, run in runs do
		table.insert(times, read(run) or math.huge)
	end
	local value = median(times)
	return if value == math.huge then nil else value
end

-- Cette méthode permet de résumer les attentes entre achats lorsque la troupe a entre `from` et `to` - 1 gribouillis.
-- `keep` choisit les achats comptés ; renvoie nombre, attente médiane et attente la plus longue.
local function gaps(log, from: number, to: number, keep)
	local list, last = {}, 0
	for _, entry in log do
		if keep(entry) then
			if entry.count > from and entry.count <= to then
				table.insert(list, entry.time - last)
			end
			last = entry.time
		end
	end
	return #list, if #list > 0 then median(list) else nil, if #list > 0 then list[#list] else nil
end

-- Cette méthode permet de garder un achat lorsqu'il n'est pas une simple boulette.
local function isBig(entry): boolean
	return entry.kind ~= "boulette"
end

-- Cette méthode permet de garder n'importe quel achat lorsqu'on mesure le rythme complet.
local function isAny(): boolean
	return true
end

-- Cette méthode permet d'afficher la progression de référence et sa comparaison avec Bee Swarm.
local function reportBase()
	local active = playAll(config, "actif", 60)
	local passive = playAll(config, "passif", 200)
	local bees = beeswarm.play(2000)

	print("== Temps pour atteindre N gribouillis (ou N abeilles)")
	print("N\tactif\tpassif\tBee Swarm (estimé)")
	for _, n in COUNTS do
		-- Cette méthode permet de lire l'heure du palier n lorsqu'une partie l'a atteint.
		local function read(run)
			return run.reached[n]
		end
		print(n, duration(when(active, read)), duration(when(passive, read)), duration(bees.reached[n]))
	end

	print("\n== Pinceaux (actif) : heure d'achat et attente depuis le précédent")
	local previous = 0
	for index = 2, #config.brushes do
		local name = config.brushes[index].name
		local time = when(active, function(run)
			for _, entry in run.log do
				if entry.label == name then
					return entry.time
				end
			end
			return nil
		end)
		print(name, config.brushes[index].cost, duration(time), "+" .. duration(time and time - previous))
		previous = time or previous
	end

	print("\n== Outils de Bee Swarm (estimé) : heure d'achat et attente depuis le précédent")
	previous = 0
	for _, entry in bees.log do
		if entry.kind == "outil" then
			print(entry.label, duration(entry.time), "+" .. duration(entry.time - previous), entry.count .. " abeilles")
			previous = entry.time
		end
	end

	print("\n== Attente entre deux achats : nombre, médiane, plus longue (médianes de " .. SEEDS .. " parties)")
	print("troupe\tgros achats\t\t\ttous achats\t\t\tBee Swarm")
	for _, band in { { 0, 5 }, { 5, 10 }, { 10, 15 }, { 15, 25 }, { 25, 35 }, { 35, 40 } } do
		local cells = {}
		for _, keep in { isBig, isAny } do
			local counts, middles, longest = {}, {}, {}
			for _, run in active do
				local count, middle, long = gaps(run.log, band[1], band[2], keep)
				-- au-delà du 40e gribouillis la bande reste ouverte : on s'arrête au 40e
				if band[2] == 40 then
					local cut = {}
					for _, entry in run.log do
						if entry.time <= (run.reached[40] or math.huge) then
							table.insert(cut, entry)
						end
					end
					count, middle, long = gaps(cut, band[1], band[2], keep)
				end
				table.insert(counts, count)
				table.insert(middles, middle or 0)
				table.insert(longest, long or 0)
			end
			table.insert(
				cells,
				median(counts) .. " / " .. duration(median(middles)) .. " / " .. duration(median(longest))
			)
		end
		local count, middle, long = gaps(bees.log, band[1], band[2], isAny)
		table.insert(cells, count .. " / " .. duration(middle) .. " / " .. duration(long))
		print(band[1] .. "-" .. band[2], table.concat(cells, "\t"))
	end

	-- Cette méthode permet de faire la moyenne d'une partie lorsque la troupe compte exactement `count` gribouillis.
	local function average(run, count: number)
		local sum = { stay = 0, cycle = 0, trips = 0, income = 0, brush = 0, fresh = 0, wasted = 0, flowers = 0 }
		for _, sample in run.samples do
			if sample.count == count and (count < 40 or sample.time <= run.reached[40] + 3600) then
				sum.trips += 1
				sum.stay += sample.stay
				sum.cycle += sample.cycle
				sum.income += sample.income
				sum.brush += sample.rates.brushShare
				sum.fresh += sample.rates.freshShare
				sum.wasted += sample.rates.wasted
				sum.flowers += sample.rates.flowers
			end
		end
		return if sum.trips > 0 then sum else nil
	end

	print("\n== Au champ (1re partie, moyennes à chaque taille de troupe)")
	print(
		"troupe\tpièces/h\tau champ\thors champ\tpinceau\tdoublé\tséché\tpassif/actif\tchamp de 500 fleurs vidé en"
	)
	for _, n in { 1, 5, 10, 15, 25, 35, 40 } do
		local found, slow = average(active[1], n), average(passive[1], n)
		if found then
			local flowers = found.flowers / found.trips
			print(
				n,
				string.format("%.2g", found.income / found.trips),
				string.format("%.0f s", found.stay / found.trips),
				string.format("%.0f%%", 100 * (found.cycle - found.stay) / found.cycle),
				string.format("%.0f%%", 100 * found.brush / found.trips),
				string.format("%.0f%%", 100 * found.fresh / found.trips),
				string.format("%.0f%%", 100 * found.wasted / found.trips),
				if slow
					then string.format("%.0f%%", 100 * slow.income / slow.trips / (found.income / found.trips))
					else "-",
				string.format(
					"%.0f s seul, %.0f s à 6",
					config.fieldFlowers / flowers,
					config.fieldFlowers / flowers / 6
				)
			)
		end
	end

	print("\n== Peinture fraîche : part du revenu doublée par page et par pinceau, troupe moyenne de la page")
	for _, layers in { { "proposé", { 2, 3, 4, 5, 6, 8 } }, { "document (hypothèse 1 à 5)", { 1, 2, 3, 3, 4, 5 } } } do
		local settings = clone(config)
		for index, value in layers[2] do
			settings.pages[index].layers = value
		end
		local cells = {}
		for index, page in config.pages do
			local count = math.max(1, page.need)
			local state = { count = count, power = count * 1.2, brush = index, notch = 0, pot = 1 }
			table.insert(
				cells,
				string.format("%.0f%%", 100 * sim.rates(settings, state, settings.profiles.actif).freshShare)
			)
		end
		print(layers[1], table.concat(cells, " "))
	end

	print("\n== Collection (actif)")
	for _, hours in { 1, 5, 10, 25, 60 } do
		local opened, shiny = {}, {}
		for seed = 1, SEEDS do
			local run = sim.play(config, "actif", hours, seed)
			table.insert(opened, run.opened)
			table.insert(shiny, run.shiny)
		end
		print(hours .. " h", median(opened) .. " boulettes", median(shiny) .. " brillant(s)")
	end
	local last = active[1]
	print(
		"après 60 h",
		"niveau moyen " .. math.floor(last.fed / 40 + 1.5),
		"revenu x"
			.. string.format("%.2f", last.samples[#last.samples].income / (function()
				for _, sample in last.samples do
					if sample.count == 40 then
						return sample.income
					end
				end
				return math.huge
			end)())
			.. " depuis le 40e"
	)
	local final = 0
	for _, entry in last.log do
		if isBig(entry) then
			final = entry.time
		end
	end
	print("dernier gros achat", duration(final))
end

-- Variantes : chacune modifie une hypothèse ou une règle, tout le reste est inchangé.
local variants = {
	{ "réglage proposé", function() end },
	{
		"fleurs du document (1 à 5 couches)",
		function(s)
			for index, layers in { 1, 2, 3, 3, 4, 5 } do
				s.pages[index].layers = layers
			end
		end,
	},
	{
		"pots sans paliers au-delà du 4e",
		function(s)
			for index = #s.pots, 5, -1 do
				s.pots[index] = nil
			end
		end,
	},
	{
		"pas de boulettes en plus des cases",
		function(s)
			s.rerolls = false
		end,
	},
	{
		"document seul (cases et pinceaux)",
		function(s)
			s.rerolls = false
			s.notches.count = 0
			-- pots non achetables : supposés toujours suffisants
			s.pots = { { cap = 1e12, cost = 0 } }
			s.profiles.actif.stay = 120
		end,
	},
	{
		"sans niveaux (paillettes)",
		function(s)
			s.troop.perLevel = 0
		end,
	},
	{
		"joueur maladroit (30 % des coups utiles)",
		function(s)
			s.profiles.actif.aim = 0.3
		end,
	},
	{
		"joueur adroit (70 %)",
		function(s)
			s.profiles.actif.aim = 0.7
		end,
	},
	{
		"gribouillis 30 % plus lents",
		function(s)
			s.troop.base = 0.7
		end,
	},
	{
		"gribouillis 30 % plus rapides",
		function(s)
			s.troop.base = 1.3
		end,
	},
	{
		"sans bulles",
		function(s)
			s.profiles.actif.bubble = { 0, 0, 0 }
		end,
	},
	{
		"prix x2",
		function(s)
			s.slots.first *= 2
			for _, list in { s.brushes, s.pots } do
				for _, item in list do
					item.cost *= 2
				end
			end
			for _, page in s.pages do
				page.boulette *= 2
			end
			s.notches.first *= 2
			s.notches.after *= 2
		end,
	},
}
-- Cette méthode permet de comparer les variantes lorsqu'on veut savoir quelles hypothèses comptent.
local function reportVariants()
	print("\n== Variantes (actif) : 5, 10, 25, 40 gribouillis, puis achats et plus longue attente avant le 40e")
	for _, variant in variants do
		local settings = clone(config)
		variant[2](settings)
		local runs = playAll(settings, "actif", 100, 40)
		local cells = {}
		for _, n in { 5, 10, 25, 40 } do
			table.insert(
				cells,
				duration(when(runs, function(run)
					return run.reached[n]
				end))
			)
		end
		local counts, longest = {}, {}
		for _, run in runs do
			local count, long, before = 0, 0, 0
			for _, entry in run.log do
				if entry.time > (run.reached[40] or math.huge) then
					break
				end
				count += 1
				long = math.max(long, entry.time - before)
				before = entry.time
			end
			table.insert(counts, count)
			table.insert(longest, long)
		end
		print(variant[1], table.concat(cells, " | "), median(counts) .. " achats", duration(median(longest)))
	end

	local suite = clone(config)
	suite.troopMax = 50
	table.insert(
		suite.pages,
		{ name = "Page 7", need = 40, value = 80, layers = 8, walk = 45, glitter = 7000, boulette = 5000000 }
	)
	table.insert(
		suite.pages,
		{ name = "Page 8", need = 45, value = 160, layers = 9, walk = 45, glitter = 14000, boulette = 12000000 }
	)
	table.insert(suite.brushes, { name = "Pinceau 7", cost = 500000000, cells = 45, hit = 4, every = 0.8 })
	suite.notches.after = 2000000000
	table.insert(suite.slots.ratios, { upTo = 50, ratio = 1.27 })
	table.insert(suite.pots, { cap = 6000000, cost = 200000000 })
	table.insert(suite.pots, { cap = 12000000, cost = 600000000 })
	local longer = playAll(suite, "actif", 100, 50)
	for _, n in { 40, 45, 50 } do
		print(
			"suite (2 pages, 10 cases, 1 pinceau) : " .. n,
			duration(when(longer, function(run)
				return run.reached[n]
			end))
		)
	end
end

-- Cette méthode permet d'afficher les prix à recopier dans le jeu.
local function reportPrices()
	print("\n== Prix des cases")
	local prices = {}
	for n = 2, config.troopMax do
		table.insert(prices, n .. ":" .. string.format("%.2g", sim.slotCost(config, n)))
	end
	print(table.concat(prices, " "))
	print("\n== Prix des crans, par pinceau tenu")
	for index, brush in config.brushes do
		local cells = {}
		for notch = 1, config.notches.count do
			table.insert(cells, string.format("%.2g", sim.notchCost(config, index, notch)))
		end
		print(brush.name, table.concat(cells, " "))
	end
end

local section = process.args[1]
if section ~= "variantes" then
	reportBase()
	reportPrices()
end
if section ~= "base" then
	reportVariants()
end
