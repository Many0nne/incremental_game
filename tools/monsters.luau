-- Mesures des monstres, joueur moyen de docs/design/equilibrage.md, sur les pages prévues du monde ouvert (tests/lib/TrialWorld) :
--   lune run tools/monsters.luau zones [parties] [page,…] [réglage=valeur …]   20 min par page et par équipe : durée des combats, coups reçus,
--                              encre perdue par minute, revenu sans et avec les monstres, part du butin
--   lune run tools/monsters.luau ko [parties] [page,…] [réglage=valeur …]      20 min par page et par équipe, joueur qui esquive un coup sur deux :
--                              KO pour 10 min, coups avant de tomber pour qui ne bouge pas, encre laissée puis reprise, revenu
--   lune run tools/monsters.luau heure [parties] [réglage=valeur …]   première heure entière, sans puis avec
--   lune run tools/monsters.luau cout                     durée d'un pas de serveur à 6 joueurs, sans puis avec
-- Un réglage s'essaie sans toucher au jeu : `crab.health=60` change une espèce, `share=0.4` une règle de Balance.monsters, `dodge=0` la part des coups esquivés (la moitié). Une partie par
-- processus, MONSTERS_JOBS à la fois (3 par défaut).
local process = require("@lune/process")
local serde = require("@lune/serde")
local task = require("@lune/task")

local Bot = require("../tests/lib/Bot")
local Loader = require("../tests/lib/Loader")
local TrialWorld = require("../tests/lib/TrialWorld")

-- Premières minutes d'une partie, relevées à part
local EARLY = 15
local AVERAGE = { hesitation = 3, lost = 0.7 }
local CREW = { "blot", "zippy", "grumpf", "plume", "krok", "skwiz", "radin", "mine", "tako", "piko" }
-- Équipe et équipement habituels d'une zone : quand on y arrive, puis quand on la quitte pour la suivante
local TOWN = {
	{ name = "2 gribouillis", brush = 1, notch = 0, pot = 2, page = 2, size = 2 },
	{ name = "4 gribouillis", brush = 1, notch = 3, pot = 3, page = 5, size = 4 },
}
local DOCKS = {
	{ name = "4 gribouillis", brush = 1, notch = 3, pot = 3, page = 3, size = 4 },
	{ name = "5 gribouillis", brush = 2, notch = 1, pot = 4, page = 5, size = 5 },
}
local FAIR = {
	{ name = "5 gribouillis", brush = 2, notch = 1, pot = 5, page = 3, size = 5 },
	{ name = "7 gribouillis", brush = 2, notch = 4, pot = 6, page = 6, size = 7 },
}
local HILL = {
	{ name = "7 gribouillis", brush = 2, notch = 4, pot = 7, page = 3, size = 7 },
	{ name = "9 gribouillis", brush = 3, notch = 2, pot = 8, page = 8, size = 9 },
}
local GEARS: { [string]: any } = {
	first = TOWN,
	skatepark = TOWN,
	quay = DOCKS,
	deck = DOCKS,
	bigtop = FAIR,
	ghosts = FAIR,
	nest = HILL,
	hill = HILL,
}

-- Cette méthode permet de changer des réglages le temps d'une mesure.
local function tune(sets: { string })
	return function(loader)
		for _, text in sets do
			if string.find(text, "^dodge=") then
				continue
			end
			local id, name, value = string.match(text, "^(%w*)%.?(%w+)=([%d%.]+)$")
			local Species = loader:require("src/shared/Species")
			local target = if id ~= "" and Species.BY_ID[id] then Species.BY_ID[id] else nil
			if not target then
				name, value = string.match(text, "^(%w+)=([%d%.]+)$")
				target = loader:require("src/shared/Balance").monsters
			end
			assert(target and target[name], "réglage illisible : " .. text)
			target[name] = tonumber(value)
		end
	end
end

-- Cette méthode permet de jouer une partie et d'en relever ce qui concerne les monstres : `job` = { kind, seed, plan, sets }, et pour une
-- page { field, gear }.
local function play(job)
	local loader = Loader.new()
	local options = table.clone(AVERAGE) :: any
	options.seed, options.monsters, options.tune = job.seed * 97, job.plan, tune(job.sets)
	for _, text in job.sets do
		options.dodge = tonumber(string.match(text, "^dodge=([%d%.]+)$")) or options.dodge
	end
	local minutes = 60
	if job.kind == "zone" then
		minutes = 20
		for _, field in TrialWorld.planned(loader) do
			if field.id == job.field then
				options.fields = { field }
			end
		end
		local gear = table.clone(GEARS[job.field][job.gear])
		gear.team = table.move(CREW, 1, gear.size, 1, {})
		-- Pots vidés sur place une fois pleins : ces pages n'ont pas encore de cuve
		options.gear = gear
	else
		options.collect, options.gifts = true, { 18, 28, 36 }
	end
	local fights, events, spells, spell, poured = {}, 0, {}, 0, 0
	local born = {}
	local Balance = loader:require("src/shared/Balance")
	local Sim = loader:require("src/server/Sim")
	local emit = Sim.emit
	-- Événements d'une même seconde : le pire moment pour le réseau
	local function count(sim, isPublic: boolean)
		local second = math.floor(sim.now)
		spells[second] = spells[second] or { 0, 0 }
		spells[second][if isPublic then 2 else 1] += 1
	end
	Sim.emit = function(sim, event)
		if event.type == "monster" or event.type == "drop" or event.type == "take" then
			count(sim, false)
			events += 1
			if event.act == "appear" then
				born[event.id] = sim.now
			elseif event.act == "dead" then
				table.insert(fights, sim.now - born[event.id])
			end
		elseif event.type == "scribble" and event.mode == "fight" then
			count(sim, true)
		end
		emit(sim, event)
	end
	local early, firstAt = nil, nil
	options.onStep = function(sim, player, _, dt)
		for _, entry in if job.plan == "none" then player.quests.active else {} do
			-- Sans monstres, les quêtes qui en demandent bloqueraient leur suite, et la comparaison
			local wanted = (entry.quest.goal.where or {}).monster
			if wanted and not entry.isReady then
				sim:emit({ type = "pop", playerId = 1, monster = wanted })
			end
		end
		firstAt = firstAt or if player.stats.monsters.came > 0 then sim.now / 60 else nil
		if not early and sim.now >= EARLY * 60 then
			local ink, own = player.stats.ink, player.stats.monsters
			early = {
				paint = (ink.brush + ink.scribble + ink.rain + ink.move) / EARLY,
				loot = (own.ink + own.coins) / EARLY,
				fights = table.clone(fights),
			}
		end
		for _, monster in player.page.monsters or {} do
			if monster.state ~= "absent" then
				spell += dt
				break
			end
		end
		if job.kind == "zone" and player.wallet.Ink >= Balance.pots[player.wallet.PotTier].capacity then
			poured += player.wallet.Ink
			player.wallet.Ink = 0
		end
	end
	local log = Bot.play(loader, minutes, options)
	local own, worst, worstPublic = log.stats.monsters, 0, 0
	for _, second in spells do
		worst, worstPublic = math.max(worst, second[1]), math.max(worstPublic, second[2])
	end
	local quests = {}
	for _, quest in log.stats.quests do
		quests[quest.id] = quest.at / 60
	end
	return {
		-- Peinture, et butin en encre et en pièces ; une boulette compte au prix de la prochaine
		paint = log.total / minutes,
		loot = (own.ink + own.coins) / minutes,
		boulettes = own.boulettes,
		came = own.came,
		beaten = own.beaten,
		hits = own.hits,
		kos = own.kos / minutes * 10,
		spilled = own.spilled / minutes,
		lost = (own.spilled - own.recovered) / minutes,
		fights = fights,
		early = early,
		firstAt = firstAt or -1,
		busy = spell / minutes / 60,
		brush = own.hurt.brush,
		scribble = own.hurt.scribble,
		move = own.hurt.move,
		events = events / minutes / 60,
		worst = worst,
		worstPublic = worstPublic,
		cases = log.player.wallet.Slots,
		pages = #log.stats.pageTurns,
		gumQuest = quests.pigeonGum or -1,
		nextQuest = quests.mamieBus or -1,
	}
end

if process.args[1] == "@play" then
	print("@@" .. serde.encode("json", play(serde.decode("json", process.args[2]))))
	process.exit(0)
end

-- Cette méthode permet de jouer des parties en parallèle, dans l'ordre demandé.
local function playAll(jobs)
	local rows, at, running = {}, 0, 0
	local most = tonumber(process.env.MONSTERS_JOBS) or 3
	local function work()
		while at < #jobs do
			at += 1
			local own = at
			local child =
				process.exec("lune", { "run", "tools/monsters.luau", "@play", serde.encode("json", jobs[own]) })
			local text = string.match(child.stdout, "@@(%b{})")
			if not text then
				-- Une erreur ici ne doit pas laisser les autres attendre sans fin
				print(child.stdout .. child.stderr)
				process.exit(1)
			end
			rows[own] = serde.decode("json", text)
		end
		running -= 1
	end
	for _ = 1, most do
		running += 1
		task.spawn(work)
	end
	while running > 0 do
		task.wait(0.05)
	end
	return rows
end

-- Cette méthode permet de lire les réglages à l'essai parmi les arguments, et le reste à part.
local function split(): ({ string }, { string })
	local words, sets = {}, {}
	for at = 2, #process.args do
		table.insert(if string.find(process.args[at], "=") then sets else words, process.args[at])
	end
	return words, sets
end

-- Cette méthode permet de faire la moyenne d'une mesure sur plusieurs parties.
local function mean(rows, name: string): number
	local sum = 0
	for _, row in rows do
		sum += row[name]
	end
	return sum / #rows
end

-- Cette méthode permet de réunir et trier les durées de combat de plusieurs parties ; renvoie médiane, 1er et 9e déciles.
local function durations(rows): (number, number, number, number)
	local list = {}
	for _, row in rows do
		table.move(row.fights, 1, #row.fights, #list + 1, list)
	end
	table.sort(list)
	if #list == 0 then
		return 0, 0, 0, 0
	end
	local function part(share: number): number
		return list[math.clamp(math.ceil(#list * share), 1, #list)]
	end
	return part(0.5), part(0.1), part(0.9), #list
end

-- Cette méthode permet de mesurer chaque page, avec les deux équipes qu'on y croise.
local function reportZones()
	local words, sets = split()
	local games = tonumber(words[1]) or 3
	local wanted = words[2] and string.split(words[2], ",")
	local jobs, cells = {}, {}
	for _, field in TrialWorld.planned(Loader.new()) do
		for gear, own in if not wanted or table.find(wanted, field.id) then GEARS[field.id] else {} do
			local cell = { field = field.id, name = own.name, rows = { {}, {}, {} } }
			table.insert(cells, cell)
			for at, plan in { "none", "fight", "ignore" } do
				for seed = 1, games do
					table.insert(
						jobs,
						{ kind = "zone", field = field.id, gear = gear, seed = seed, plan = plan, sets = sets }
					)
					table.insert(cell.rows[at], #jobs)
				end
			end
		end
	end
	local rows = playAll(jobs)
	print(
		"page       équipe         combat (1er-9e décile)  par h | coups | vie enlevée pinceau/troupe/coups | encre lâchée, perdue (ignorant) | revenu : peinture, butin | événements/s, pire s (troupe)"
	)
	for _, cell in cells do
		local sets3 = {}
		for at, list in cell.rows do
			sets3[at] = {}
			for _, index in list do
				table.insert(sets3[at], rows[index])
			end
		end
		local without, with, careless = sets3[1], sets3[2], sets3[3]
		local middle, low, high = durations(with)
		local base, paint, loot = mean(without, "paint"), mean(with, "paint"), mean(with, "loot")
		local hurt = mean(with, "brush") + mean(with, "scribble") + mean(with, "move")
		local worst, public = 0, 0
		for _, row in with do
			worst, public = math.max(worst, row.worst), math.max(public, row.worstPublic)
		end
		print(
			string.format(
				"%-10s %-13s %5.1f s (%4.1f-%4.1f) %5.1f | %.1f/combat | %2.0f/%2.0f/%2.0f %% | %4.1f %%, %4.1f %% (%4.1f %%) | %5.0f -> %5.0f (%+3.0f %%) + %4.0f = %+3.0f %%, butin %2.0f %% ; ignoré %+3.0f %% | %.1f, %d (%d)",
				cell.field,
				cell.name,
				middle,
				low,
				high,
				mean(with, "beaten") * 3,
				mean(with, "hits") / math.max(mean(with, "beaten"), 1),
				mean(with, "brush") / hurt * 100,
				mean(with, "scribble") / hurt * 100,
				mean(with, "move") / hurt * 100,
				mean(with, "spilled") / paint * 100,
				mean(with, "lost") / paint * 100,
				mean(careless, "lost") / mean(careless, "paint") * 100,
				base,
				paint,
				(paint / base - 1) * 100,
				loot,
				((paint + loot - mean(with, "lost")) / base - 1) * 100,
				loot / (paint + loot) * 100,
				((mean(careless, "paint") + mean(careless, "loot") - mean(careless, "lost")) / base - 1) * 100,
				mean(with, "events"),
				worst,
				public
			)
		)
	end
end

-- Cette méthode permet de compter les coups qu'encaisse un joueur immobile avant de tomber, face au premier monstre d'une page.
local function hitsToFall(id: string, sets: { string }): number
	local loader = Loader.new()
	tune(sets)(loader)
	local Sim = loader:require("src/server/Sim")
	local field
	for _, other in TrialWorld.planned(loader) do
		field = if other.id == id then other else field
	end
	local sim = Sim.new(function()
		return 0.5
	end, { field })
	local player = sim:addPlayer(1)
	player.welcome, player.wallet.PotTier, player.scribbles = nil, 2, {}
	for _, zone in { "docks", "fair", "hill" } do
		player.zones[zone] = true
	end
	local lair = loader:require("src/server/Monsters").of(player.page)[1]
	player.x, player.z = lair.homeX - 18, lair.homeZ
	for _ = 1, 30 * 60 do
		player.lastPaintAt = sim.now
		sim:step(1 / 30)
		if player.stats.monsters.kos > 0 then
			return player.stats.monsters.hits
		end
	end
	return math.huge
end

-- Cette méthode permet de mesurer les KO de chaque page, avec les deux équipes qu'on y croise.
local function reportFalls()
	local words, sets = split()
	local games = tonumber(words[1]) or 3
	local wanted = words[2] and string.split(words[2], ",")
	local jobs, cells = {}, {}
	for _, field in TrialWorld.planned(Loader.new()) do
		for gear, own in if not wanted or table.find(wanted, field.id) then GEARS[field.id] else {} do
			table.insert(cells, { field = field.id, name = own.name, from = #jobs + 1 })
			for seed = 1, games do
				table.insert(
					jobs,
					{ kind = "zone", field = field.id, gear = gear, seed = seed, plan = "fight", sets = sets }
				)
			end
		end
	end
	local rows = playAll(jobs)
	for _, cell in cells do
		local own = table.move(rows, cell.from, cell.from + games - 1, 1, {})
		local least, most = math.huge, 0
		for _, row in own do
			least, most = math.min(least, row.kos), math.max(most, row.kos)
		end
		print(
			string.format(
				"%-10s %-13s %.2f KO pour 10 min (%.1f à %.1f) | %.1f coups pour 10 min | immobile, KO en %d coups | encre laissée %.1f %%, perdue %.1f %% | peinture %.0f, butin %.0f, revenu %.0f par min",
				cell.field,
				cell.name,
				mean(own, "kos"),
				least,
				most,
				mean(own, "hits") / 2,
				hitsToFall(cell.field, sets),
				mean(own, "spilled") / mean(own, "paint") * 100,
				mean(own, "lost") / mean(own, "paint") * 100,
				mean(own, "paint"),
				mean(own, "loot"),
				mean(own, "paint") + mean(own, "loot") - mean(own, "lost")
			)
		)
	end
end

-- Cette méthode permet de comparer la première heure sans puis avec les monstres.
local function reportHour()
	local words, sets = split()
	local games = tonumber(words[1]) or 6
	local jobs = {}
	for _, plan in { "none", "fight" } do
		for seed = 1, games do
			table.insert(jobs, { kind = "hour", seed = seed, plan = plan, sets = sets })
		end
	end
	local rows = playAll(jobs)
	for at, name in { "sans", "avec" } do
		local own = table.move(rows, (at - 1) * games + 1, at * games, 1, {})
		local middle, low, high, count = durations(own)
		print(
			string.format(
				"%s : peinture %.0f/min, butin %.0f/min (%.1f %%), encre perdue %.0f/min ; %.1f pages, %.1f cases, %.2f boulettes ; %d combats de %.1f s (%.1f-%.1f), un monstre en vue %.0f %% du temps ; quête 5 à %.1f min, 6 à %.1f",
				name,
				mean(own, "paint"),
				mean(own, "loot"),
				mean(own, "loot") / (mean(own, "paint") + mean(own, "loot")) * 100,
				mean(own, "lost"),
				mean(own, "pages"),
				mean(own, "cases"),
				mean(own, "boulettes"),
				count / games,
				middle,
				low,
				high,
				mean(own, "busy") * 100,
				mean(own, "gumQuest"),
				mean(own, "nextQuest")
			)
		)
		local starts = {}
		for index, row in own do
			starts[index] = row.early
		end
		local first, short, long, fought = durations(starts)
		print(
			string.format(
				"       les %d premières minutes : peinture %.0f/min, butin %.0f/min (%.1f %%) ; %.1f combats de %.1f s (%.1f-%.1f), le premier monstre à %.1f min",
				EARLY,
				mean(starts, "paint"),
				mean(starts, "loot"),
				mean(starts, "loot") / (mean(starts, "paint") + mean(starts, "loot")) * 100,
				fought / games,
				first,
				short,
				long,
				mean(own, "firstAt")
			)
		)
	end
end

-- Cette méthode permet de mesurer un pas de serveur : 6 joueurs, sept gribouillis chacun, tournent en peignant sur la première page.
-- `isConstant` : leurs monstres reviennent aussitôt et ne meurent pas, le pire des cas.
local function measureCost(name: string, plan: string)
	local loader = Loader.new()
	local Species = loader:require("src/shared/Species")
	if plan == "none" then
		table.clear(Species.PAGES)
	elseif plan == "constant" then
		Species.BY_ID.eraser.health = 1e9
	end
	local Sim = loader:require("src/server/Sim")
	local seed = 5
	local sim = Sim.new(function(): number
		seed = (seed * 1103515245 + 12345) % 2147483648
		return seed / 2147483648
	end)
	for id = 1, 6 do
		local player = sim:addPlayer(id)
		player.welcome = nil
		player.wallet.BrushTier, player.wallet.Slots = 2, 7
		for at = 1, 7 do
			player.collection.copies[CREW[at]] = 1
			player.collection.team[at] = CREW[at]
		end
		sim:syncTroop(player)
	end
	local times, awake = {}, 0
	for step = 1, 30 * 240 do
		for id, player in sim.players do
			local angle = step / 120 + id
			player.x = math.cos(angle) * 50 * math.sin(angle * 0.37)
			player.z = -10 + math.sin(angle) * 38
			sim:stroke(id, player.x, player.z, 0, -1)
			player.wallet.Ink = 0
		end
		local start = os.clock()
		sim:step(1 / 30)
		table.insert(times, (os.clock() - start) * 1000)
		sim:drainEvents()
		for _, player in sim.players do
			player.page:drainChanges()
			for _, monster in player.page.monsters or {} do
				awake += if monster.state ~= "absent" then 1 else 0
			end
		end
	end
	table.sort(times)
	local sum = 0
	for _, value in times do
		sum += value
	end
	print(
		string.format(
			"%-22s moyenne %.3f ms, médiane %.3f, 99e centile %.3f ; %.1f monstres à la fois",
			name,
			sum / #times,
			times[#times // 2],
			times[#times * 99 // 100],
			awake / #times
		)
	)
end

local wanted = process.args[1]
if wanted == "zones" then
	reportZones()
elseif wanted == "ko" then
	reportFalls()
elseif wanted == "heure" then
	reportHour()
elseif wanted == "cout" then
	measureCost("sans monstres", "none")
	measureCost("avec", "normal")
	measureCost("toujours en combat", "constant")
else
	print("Mesures : zones [parties] [page,…], ko [parties] [page,…], heure [parties], cout ; puis réglage=valeur")
	process.exit(1)
end
