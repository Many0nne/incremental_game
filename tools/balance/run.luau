-- Rapport d'équilibrage, depuis la racine du dépôt : `lune run tools/balance/run.luau <partie> [argument]`.
--   calage         le simulateur face au robot du prototype, puis face aux mesures en jeu de config.luau
--   heure [profil] la première heure, minute par minute (moyen par défaut)
--   longue [profil] de 0 à 25 h : jalons, trous, revenu
--   coups [graines] [étape] [de] [à]   force des 14 coups ; étape 1 (40 min) ou 2 (3 h), personnages `de` à `à` : à lancer
--                  en plusieurs processus, par exemple `coups 40 1 1 5`, `coups 40 1 6 10`, `coups 40 1 11 14`
--   replis         les valeurs de repli de config.replis, à 40 min
--   couleurs       ce que rapporte le choix de la page (couleur ou effet), à 40 min
--   immobile       part du joueur immobile selon la cadence de la troupe laissée seule
--   abeilles       les mêmes jalons chez Bee Swarm (estimation)
--   profils        débutant, moyen, adroit, immobile à équipement égal
--   prix           cases et crans, à recopier dans Balance.luau
-- Durées en temps de jeu cumulé. `calage`, `coups` et `longue` prennent une à deux minutes.
local process = require("@lune/process")

local beeswarm = require("./beeswarm")
local career = require("./career")
local config = require("./config")
local field = require("./field")

-- Cette méthode permet d'afficher une durée lorsqu'elle est en secondes (« - » si jamais atteinte).
local function duration(seconds: number?): string
	if not seconds or seconds == math.huge then
		return "-"
	elseif seconds < 5400 then
		return string.format("%.1f min", seconds / 60)
	end
	return string.format("%.1f h", seconds / 3600)
end

-- Cette méthode permet d'afficher un grand nombre lorsqu'il doit tenir dans un tableau.
local function short(value: number): string
	if value >= 1e6 then
		return string.format("%.3g M", value / 1e6)
	elseif value >= 1e4 then
		return string.format("%.3g k", value / 1e3)
	end
	return string.format("%.0f", value)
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

-- Cette méthode permet de faire la moyenne, et l'erreur type, lorsqu'on compare des revenus bruités.
local function mean(values): (number, number)
	local sum, squares = 0, 0
	for _, value in values do
		sum += value
	end
	local average = sum / #values
	for _, value in values do
		squares += (value - average) ^ 2
	end
	return average, math.sqrt(squares / math.max(#values - 1, 1) / #values)
end

-- Cette méthode permet de retrouver le prototype du commit 791b55b lorsqu'on cale le simulateur sur `tools/pace.luau`.
local function prototype()
	local settings = clone(config)
	settings.mesures.walkSpeed = 20
	settings.page.work.zone = 40
	settings.page.growth.zone = 0.3
	settings.scribble.idlePace = 0.3
	settings.quests = {}
	settings.eraser = nil
	settings.bigEraser = nil
	settings.coups = {}
	settings.scribble.colorPenalty = 0
	settings.cases.max = 4
	settings.brushes = { settings.brushes[1], settings.brushes[2], settings.brushes[3] }
	settings.brushes[3].cost = 40000
	settings.notches = { count = 4, gain = 0.12, first = 200, after = 800000 }
	settings.pots = {
		{ cap = 150, cost = 0 },
		{ cap = 400, cost = 150 },
		{ cap = 1000, cost = 600 },
		{ cap = 2500, cost = 2500 },
		{ cap = 5000, cost = 8000 },
	}
	settings.zones = { settings.zones[1] }
	local kinds = {}
	for _, kind in settings.kinds.terrain do
		if kind.name ~= "chat" and kind.name ~= "banane" then
			table.insert(kinds, kind)
		end
	end
	settings.kinds.terrain = kinds
	return settings
end

-- Cette méthode permet de comparer le simulateur au robot du prototype, puis aux mesures en jeu lorsqu'il y en a.
local function reportCalage()
	print("== Calage : robot, prix du prototype, multiplicateur 1, 60 min")
	local ink, pages, troop, blank, first, roller = {}, {}, {}, {}, {}, {}
	for seed = 1, 6 do
		local run = career.play(field, prototype(), "robot", 1, seed)
		local stats = run.g.stats
		table.insert(ink, stats.ink / 60)
		table.insert(pages, stats.pages)
		table.insert(troop, 100 * (1 - stats.brush / (stats.brush + stats.troop + stats.coup)))
		table.insert(blank, 100 * stats.blank / stats.onPage)
		table.insert(first, stats.turns[1])
		local at = math.huge
		for _, entry in run.log do
			if entry.label == "Rouleau" then
				at = entry.time
			end
		end
		table.insert(roller, at)
	end
	print("", "encre/min", "pages", "1re page", "Rouleau", "sans dessin", "couches par la troupe")
	print("pace.luau", 1862, 27, "1.7 min", "51 min", "3.0 %", "-")
	print(
		"simulateur",
		string.format("%.0f", mean(ink)),
		median(pages),
		duration(median(first)),
		duration(median(roller)),
		string.format("%.1f %%", mean(blank)),
		string.format("%.0f %%", mean(troop))
	)

	print(
		"\n== Équipement fixe, 4 min, trajets compris pour la dernière ligne : encre par minute et durée d'une page"
	)
	local four = { "blot", "zippy", "grumpf", "plume" }
	local settings = prototype()
	local huge = #settings.pots
	settings.pots[huge].cap = math.huge
	settings.profiles.moyen.hesitation = 0
	for _, row in
		{
			{ "robot, seul", "robot", 1, {}, "Bot.luau 240" },
			{ "robot, Blot", "robot", 1, { "blot" }, "Bot.luau 612" },
			{ "robot, tout équipé, seul", "robot", 3, {}, "Bot.luau 1627" },
			{ "robot, tout équipé, 4", "robot", 3, four, "Bot.luau 3010" },
			{ "immobile, tout équipé, 4", "immobile", 3, four, "Bot.luau 145" },
			{ "robot, petit pinceau, 4", "robot", 1, four, "-" },
			{
				"joueur moyen, petit pinceau, 4",
				"moyen",
				1,
				four,
				`EN JEU {config.mesures.encreParMinute}, page {config.mesures.dureePage} s`,
			},
		}
	do
		local inks, lengths = {}, {}
		-- L'immobile a été mesuré sur 12 min
		local minutes = if row[2] == "immobile" then 12 else 4
		for seed = 1, 12 do
			-- La mesure en jeu comprend les trajets d'un pilote qui n'hésite pas, avec des pots de 1 000
			local measured = row[2] == "moyen"
			local gear = { brush = row[3], pot = if measured then 3 else huge, page = 1, team = row[4] }
			local _, g = career.rate(field, settings, row[2], gear, minutes, seed)
			table.insert(inks, (g.stats.ink + g.stats.sent) / (g.now / 60))
			table.insert(lengths, 60 * minutes / math.max(g.stats.pages, 1))
		end
		print(row[1], string.format("%.0f", mean(inks)), string.format("%.0f s", mean(lengths)), row[5])
	end
end

-- Cette méthode permet de lister les attentes entre nouveautés (achat, quête, gribouillis, zone) d'une partie lorsqu'on
-- cherche les creux ; `from` et `to` en secondes. Une boulette qui donne un doublon ne compte que si `all`.
local function gaps(run, from: number, to: number, all: boolean?)
	local last, list = from, {}
	for _, entry in run.log do
		if entry.time >= from and entry.time < to and (all or entry.kind ~= "doublon") then
			table.insert(list, { length = entry.time - last, at = last })
			last = entry.time
		end
	end
	table.insert(list, { length = to - last, at = last })
	table.sort(list, function(a, b)
		return a.length > b.length
	end)
	return list
end

-- Cette méthode permet de retrouver l'heure médiane d'un jalon lorsqu'on a joué plusieurs parties.
local function when(runs, read): number
	local times = {}
	for _, run in runs do
		local found = math.huge
		for _, entry in run.log do
			if read(entry) then
				found = entry.time
				break
			end
		end
		table.insert(times, found)
	end
	return median(times)
end

-- Cette méthode permet d'afficher la première heure d'un joueur : jalons, pages, collection, plus longues attentes.
local function reportHour(name: string)
	local runs = {}
	for seed = 1, 9 do
		runs[seed] = career.play(field, config, name, 1.25, seed)
	end
	print(`== Première heure, joueur {name} (médianes de {#runs} parties)`)
	local turns = {}
	for page = 1, 14 do
		local times = {}
		for _, run in runs do
			table.insert(times, run.g.stats.turns[page] or math.huge)
		end
		table.insert(turns, string.format("%.0f", median(times) / 60))
	end
	print("pages tournées (min)", table.concat(turns, " "))
	local quests = {}
	for _, quest in config.quests do
		table.insert(
			quests,
			string.format(
				"%s %s",
				quest.name,
				duration(when(runs, function(entry)
					return entry.label == quest.name
				end))
			)
		)
	end
	print("quêtes", table.concat(quests, " | "))
	local cases = {}
	for n = 2, 9 do
		table.insert(cases, `{n}: ` .. duration(when(runs, function(entry)
			return entry.label == `case {n}`
		end)))
	end
	print("cases", table.concat(cases, " | "))
	for index = 2, 4 do
		local brush = config.brushes[index]
		print(
			brush.name,
			duration(when(runs, function(entry)
				return entry.label == brush.name
			end))
		)
	end
	print(
		"Les Abysses",
		duration(when(runs, function(entry)
			return entry.label == "Les Abysses"
		end))
	)
	local opened, count, held, waits, strict, blank, away, income = {}, {}, {}, {}, {}, {}, {}, {}
	local stays = {}
	for _, mark in { 10, 20, 30, 40, 50, 60 } do
		local values = {}
		for _, run in runs do
			local before, after = nil, nil
			for _, sample in run.samples do
				if sample.time <= (mark - 10) * 60 + 1 then
					before = sample
				end
				if sample.time <= mark * 60 + 1 then
					after = sample
				end
			end
			table.insert(values, (after.onPage - before.onPage) / math.max(after.trips - before.trips, 1))
		end
		table.insert(stays, string.format("%d: %.0f s", mark, median(values)))
	end
	print("durée d'une sortie sur la page", table.concat(stays, " | "))
	for _, run in runs do
		local last = run.samples[1]
		for _, sample in run.samples do
			if sample.time <= 3601 then
				last = sample
			end
		end
		table.insert(opened, last.opened)
		table.insert(count, last.count)
		table.insert(held, last.cases)
		table.insert(blank, 100 * last.blank / last.onPage)
		table.insert(away, 100 * last.away / last.time)
		table.insert(income, last.earned)
		table.insert(waits, gaps(run, 0, 3600, true)[1].length)
		table.insert(strict, gaps(run, 0, 3600)[1].length)
	end
	print(
		`à 60 min : {median(held)} cases, {median(opened)} boulettes, {median(count)} gribouillis, {short(
			median(income)
		)} pièces gagnées`
	)
	print(
		string.format(
			"attente la plus longue entre deux achats ou nouveautés %s (doublons non comptés : %s) ; sans dessin à portée %.0f %% ; hors de la page %.0f %%",
			duration(median(waits)),
			duration(median(strict)),
			median(blank),
			median(away)
		)
	)
	print("-- plus longues attentes de la première partie")
	for index, gap in gaps(runs[1], 0, 3600) do
		if index > 4 then
			break
		end
		print("", duration(gap.length), "à partir de " .. duration(gap.at))
	end
	print("\n-- journal de la première partie")
	for _, entry in runs[1].log do
		if entry.time <= 4000 then
			print(
				string.format("%5.1f", entry.time / 60),
				entry.kind,
				entry.label,
				if entry.cost then short(entry.cost) else "",
				`p{entry.pages}`
			)
		end
	end
end

-- Cette méthode permet d'afficher la progression jusqu'à 25 h : zones, cases, revenu par heure, creux.
local function reportLong(name: string)
	local hours, runs = 25, {}
	for seed = 1, 3 do
		runs[seed] = career.play(field, config, name, hours, seed)
	end
	print(`== De 0 à {hours} h, joueur {name} (médianes de {#runs} parties)`)
	for _, zone in config.zones do
		print(
			"zone",
			zone.name,
			duration(when(runs, function(entry)
				return entry.label == zone.name
			end))
		)
	end
	for index = 2, #config.brushes do
		local brush = config.brushes[index]
		print(
			"pinceau",
			brush.name,
			short(brush.cost),
			duration(when(runs, function(entry)
				return entry.label == brush.name
			end))
		)
	end
	local cases = {}
	for _, n in { 5, 7, 10, 12, 15, 18, 20, 22, 24, 26, 28 } do
		table.insert(cases, `{n}: ` .. duration(when(runs, function(entry)
			return entry.label == `case {n}`
		end)))
	end
	print("cases", table.concat(cases, " | "))
	print(
		"dernier palier de pots",
		duration(when(runs, function(entry)
			return entry.label == `pots {#config.pots}`
		end))
	)
	print(
		"\nheures\tpièces/h\tpages\tcases\tgribouillis\tboulettes\tsans dessin\thors page\tdébordé\tattente médiane / max\tsortie"
	)
	local previous = 0
	for _, mark in { 1, 2, 3, 4, 6, 8, 10, 12, 15, 18, 21, 25 } do
		local cells = { {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {} }
		for _, run in runs do
			local before, after = run.samples[1], run.samples[1]
			for _, sample in run.samples do
				if sample.time <= previous * 3600 + 1 then
					before = sample
				end
				if sample.time <= mark * 3600 + 1 then
					after = sample
				end
			end
			local span = after.time - before.time
			local waits = gaps(run, previous * 3600, mark * 3600)
			local values = {
				(after.earned - before.earned) / span * 3600,
				after.pages,
				after.cases,
				after.count,
				after.opened,
				100 * (after.blank - before.blank) / (after.onPage - before.onPage),
				100 * (after.away - before.away) / span,
				100 * (after.lost - before.lost) / math.max(after.ink - before.ink + after.lost - before.lost, 1),
				waits[math.ceil(#waits / 2)].length,
				waits[1].length,
				(after.onPage - before.onPage) / math.max(after.trips - before.trips, 1),
			}
			for index, value in values do
				table.insert(cells[index], value)
			end
		end
		print(
			mark,
			short(median(cells[1])),
			median(cells[2]),
			median(cells[3]),
			median(cells[4]),
			median(cells[5]),
			string.format("%.0f %%", median(cells[6])),
			string.format("%.0f %%", median(cells[7])),
			string.format("%.0f %%", median(cells[8])),
			duration(median(cells[9])) .. " / " .. duration(median(cells[10])),
			string.format("%.0f s", median(cells[11]))
		)
		previous = mark
	end
	local last = runs[1]
	print("doublons sans effet (4 étoiles) :", last.book.surplus, "réserve de boulettes :", short(last.purse))
	print("\n-- dix plus longues attentes de la première partie")
	for index, gap in gaps(last, 0, hours * 3600) do
		if index > 10 then
			break
		end
		print(duration(gap.length), "à partir de " .. duration(gap.at))
	end
end

-- Équipements de référence, pour mesurer un revenu sans achats
local GEARS = {
	{
		name = "10 min",
		gear = { brush = 1, notch = 4, pot = 3, page = 4, team = { "blot", "zippy", "grumpf", "plume" } },
	},
	{
		name = "40 min",
		gear = {
			brush = 2,
			notch = 4,
			pot = 5,
			page = 10,
			team = { "blot", "zippy", "grumpf", "plume", "krok", "skwiz", "radin" },
		},
	},
	{
		name = "3 h",
		gear = {
			brush = 4,
			notch = 2,
			pot = 7,
			page = 25,
			zone = 2,
			stars = 1,
			team = {
				"blot",
				"zippy",
				"grumpf",
				"plume",
				"mine",
				"krok",
				"skwiz",
				"radin",
				"boucan",
				"tako",
				"piko",
				"buvard",
			},
		},
	},
}

-- Cette méthode permet de mesurer un revenu moyen lorsqu'on répète la même situation avec plusieurs graines.
local function rates(settings, profile: string, gear, minutes: number, seeds: number)
	local values, sample = {}, nil
	for seed = 1, seeds do
		local value, g = career.rate(field, settings, profile, gear, minutes, seed)
		table.insert(values, value)
		sample = g
	end
	local average, error = mean(values)
	return average, error, sample
end

-- Cette méthode permet de mesurer la force de chaque coup : revenu avec, moins revenu sans, dans une troupe dont les
-- autres n'ont pas de coup : sept gribouillis à 40 min, onze à 3 h.
local function reportCoups()
	local seeds = tonumber(process.args[2]) or 40
	local companions =
		{ "blot", "zippy", "grumpf", "plume", "krok", "skwiz", "radin", "mine", "boucan", "tako", "piko", "buvard" }
	print("== Force des coups : encre par minute gagnée grâce au seul coup (joueur moyen, trajets compris)")
	local only, from, to = tonumber(process.args[3]), tonumber(process.args[4]) or 1, tonumber(process.args[5]) or 14
	for number, stage in
		{
			{ name = "40 min", brush = 2, notch = 4, pot = 5, page = 10, zone = 1, size = 7 },
			{ name = "3 h", brush = 4, notch = 2, pot = 7, page = 25, zone = 2, size = 11 },
		}
	do
		if only and only ~= number then
			continue
		end
		print(`\n{stage.name}\trareté\tencre/min\terreur\tpart du revenu`)
		local base = {}
		for index = from, to do
			local character = config.characters[index]
			local team = { character.id }
			for _, id in companions do
				if id ~= character.id and #team < stage.size then
					table.insert(team, id)
				end
			end
			local gear = {
				brush = stage.brush,
				notch = stage.notch,
				pot = stage.pot,
				page = stage.page,
				zone = stage.zone,
				hold = true,
				team = team,
				neutral = true,
			}
			local value = config.zones[stage.zone].value
			local with, without = {}, {}
			for seed = 1, seeds do
				gear.only = character.id
				table.insert(with, (career.rate(field, config, "moyen", gear, 20, seed)) / value)
				gear.only = nil
				table.insert(without, (career.rate(field, config, "moyen", gear, 20, seed)) / value)
			end
			local a, ea = mean(with)
			local b, eb = mean(without)
			table.insert(base, b)
			print(
				character.id,
				config.rarities[character.rarity],
				string.format("%+.0f", a - b),
				string.format("±%.0f", math.sqrt(ea ^ 2 + eb ^ 2)),
				string.format("%+.1f %%", 100 * (a - b) / b)
			)
		end
		print("revenu sans aucun coup", string.format("%.0f", mean(base)))
	end
end

-- Cette méthode permet de poser l'équipement de 40 min lorsqu'on compare des équipes de sept.
local function gearAt40(team)
	return { brush = 2, notch = 4, pot = 5, page = 10, hold = true, team = team }
end

-- Cette méthode permet de chiffrer les valeurs de repli lorsqu'un coup doit être retouché après les mesures en jeu.
local function reportReplis()
	print("== Replis à 40 min : encre par minute due au coup")
	for _, repli in config.replis do
		local settings = clone(config)
		settings.coups[repli[1]] = repli[3]
		local gear = gearAt40({ repli[1] })
		for _, id in { "blot", "zippy", "grumpf", "plume", "krok", "skwiz", "radin" } do
			if id ~= repli[1] and #gear.team < 7 then
				table.insert(gear.team, id)
			end
		end
		gear.neutral = true
		local without = rates(settings, "moyen", gear, 20, 40)
		gear.only = repli[1]
		local with, error = rates(settings, "moyen", gear, 20, 40)
		print(repli[1], repli[2], string.format("%+.0f (±%.0f)", with - without, error * 1.4))
	end
end

-- Cette méthode permet de vérifier que choisir la couleur de la page sert à quelque chose sans devenir obligatoire : la
-- couleur de l'équipe, une autre, ou une page riche en dessins à effet.
local function reportColors()
	print("== Choix de la page à 40 min : encre par minute selon le coin corné")
	local teams = {
		{ "4 rouges", { "megalo", "piko", "krok", "grumpf", "blot", "zippy", "plume" } },
		{ "mélange", { "blot", "skwiz", "zippy", "radin", "grumpf", "krok", "plume" } },
	}
	for _, page in
		{
			{ "neutre" },
			{ "rouge", dominant = 1 },
			{ "bleue", dominant = 2 },
			{ "3 boombox", keep = "boombox" },
			{ "3 bombes", keep = "bombe" },
		}
	do
		local settings = clone(config)
		for _, kind in settings.kinds.terrain do
			if kind.name == page.keep then
				kind.keep = 3
			end
		end
		local cells = {}
		for _, team in teams do
			local gear = gearAt40(team[2])
			gear.dominant = page.dominant
			local value, error = rates(settings, "moyen", gear, 20, 50)
			table.insert(cells, string.format("%s %.0f (±%.0f)", team[1], value, error))
		end
		print(page[1], table.concat(cells, " | "))
	end
end

-- Cette méthode permet de choisir la cadence de la troupe laissée seule lorsqu'on vise un quart du jeu actif.
local function reportIdle()
	print(
		"== Joueur immobile : part du revenu du joueur moyen, selon la cadence de la troupe laissée seule (idlePace)"
	)
	print("idlePace", "10 min", "40 min", "3 h", "revenu du joueur moyen à 40 min")
	for _, pace in { 0.3, 0.45, 0.55, 0.7, 0.9 } do
		local settings = clone(config)
		settings.scribble.idlePace = pace
		local cells, active = {}, 0
		for index, stage in GEARS do
			local still = rates(settings, "immobile", stage.gear, 20, 8)
			local middle = rates(settings, "moyen", stage.gear, 20, 8)
			table.insert(cells, string.format("%.0f %%", 100 * still / middle))
			if index == 2 then
				active = middle
			end
		end
		print(pace, table.concat(cells, "\t"), string.format("%.0f", active))
	end
end

-- Cette méthode permet de situer le jeu face à Bee Swarm lorsqu'on compare nos cases à ses abeilles.
local function reportBees()
	local bees = beeswarm.play(2000)
	print("== Bee Swarm, estimation : heure de la n-ième abeille")
	for _, n in { 5, 7, 10, 15, 20, 25, 30 } do
		print(n, duration(bees.reached[n]))
	end
end

-- Cette méthode permet de comparer les profils à équipement égal, et de vérifier la part du joueur immobile.
local function reportProfiles()
	print("== Revenu par minute à équipement égal, trajets compris (et part du robot)")
	print("", "robot", "débutant", "moyen", "adroit", "immobile", "immobile / moyen")
	for _, stage in GEARS do
		local cells, robot, middle, still = {}, 0, 0, 0
		for _, name in { "robot", "debutant", "moyen", "adroit", "immobile" } do
			local value = rates(config, name, stage.gear, 20, 10)
			if name == "robot" then
				robot = value
			elseif name == "moyen" then
				middle = value
			elseif name == "immobile" then
				still = value
			end
			table.insert(cells, string.format("%s (%.0f %%)", short(value), 100 * value / robot))
		end
		print(stage.name, table.concat(cells, "\t"), string.format("%.0f %%", 100 * still / middle))
	end
end

-- Cette méthode permet d'afficher les prix à recopier dans le jeu.
local function reportPrices()
	local cells = {}
	for n = 2, config.cases.max do
		table.insert(cells, `{n}: {short(career.caseCost(config, n))}`)
	end
	print("cases", table.concat(cells, " | "))
	for index, brush in config.brushes do
		cells = {}
		for notch = 1, config.notches.count do
			table.insert(cells, short(career.notchCost(config, index, notch)))
		end
		print(brush.name, short(brush.cost), "crans : " .. table.concat(cells, " | "))
	end
end

local REPORTS = {
	calage = reportCalage,
	heure = reportHour,
	longue = reportLong,
	coups = reportCoups,
	replis = reportReplis,
	couleurs = reportColors,
	immobile = reportIdle,
	abeilles = reportBees,
	profils = reportProfiles,
	prix = reportPrices,
}
local report = REPORTS[process.args[1] or ""]
if not report then
	print("Parties : calage, heure, longue, coups, replis, couleurs, profils, immobile, abeilles, prix")
	process.exit(1)
end
report(process.args[2] or "moyen")
