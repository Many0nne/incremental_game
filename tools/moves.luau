-- Mesure des coups des gribouillis dans le jeu simulé, joueur moyen de docs/design/equilibrage.md. Depuis la racine :
--   lune run tools/moves.luau force <heure|3h> [parties] [gribouillis,…] [réglage=valeur …]   encre par minute due au coup de chacun
--   lune run tools/moves.luau partie [parties] [gomme] [réglage=valeur …]     première heure entière, sans puis avec les coups ; ou
--                                                                     sans gomme, gomme ignorée, gomme battue
--   lune run tools/moves.luau immobile [parties]                      part du joueur immobile
--   lune run tools/moves.luau gomme <quart|heure|3h> [parties] [plans] [rares] [réglage=valeur …]   sans gomme, puis selon ce que le joueur
--                                                                     en fait ; plans : ignore,now,wait,late,idle (tous par défaut) ;
--                                                                     rares : l'équipe commence par les plus forts, le cas le plus dur pour elle
-- Un réglage s'essaie sans toucher au jeu : `plume.gain=2` change Balance.moves.plume.gain, `gum.work=3` la gomme. Les parties sont réparties entre
-- plusieurs processus (MOVES_JOBS, 10 par défaut).
local process = require("@lune/process")
local serde = require("@lune/serde")
local task = require("@lune/task")

local Bot = require("../tests/lib/Bot")
local Loader = require("../tests/lib/Loader")

local AVERAGE = { hesitation = 3, lost = 0.7, walkSpeed = 16 }
local COMPANIONS =
	{ "blot", "zippy", "grumpf", "plume", "krok", "skwiz", "radin", "mine", "boucan", "tako", "piko", "buvard" }
local RARES = { "volt", "megalo", "tako", "piko", "krok", "boucan" }
-- Équipements fixes : à 40 min, et à 3 h avec ce que le jeu sait déjà donner (le Rouleau, pas encore l'Aérographe)
local STAGES = {
	-- Vers 15 min, quand la première gomme arrive
	quart = { brush = 2, notch = 1, pot = 3, page = 5, size = 4 },
	heure = { brush = 2, notch = 4, pot = 5, page = 10, size = 7 },
	["3h"] = { brush = 3, notch = 4, pot = 8, page = 25, size = 11 },
}
-- Minutes des boulettes offertes par les quêtes à venir, comme `tools/pace.luau collection gifts`
local GIFTS = { 18, 28, 36 }

-- Cette méthode permet de préparer un jeu neuf : réglages à l'essai, et coups gardés (`only` : une liste ; nil : tous).
local function newLoader(sets: { string }, only: { string }?)
	local loader = Loader.new()
	local Balance = loader:require("src/shared/Balance")
	for _, text in sets do
		local id, name, value = string.match(text, "^(%w+)%.(%w+)=([%d%.]+)$")
		local target = if id == "gum" then Balance.gum else Balance.moves[id]
		assert(target, "réglage illisible : " .. text)
		target[name] = tonumber(value)
	end
	local list = loader:require("src/server/Moves").LIST
	for id in table.clone(list) do
		if only and not table.find(only, id) then
			list[id] = nil
		end
	end
	return loader
end

-- Cette méthode permet de composer l'équipe d'une mesure : le gribouillis mesuré, puis toujours les mêmes compagnons.
local function teamOf(id: string?, size: number, first: { string }?): { string }
	local team = { id }
	for _, list in { first or {}, COMPANIONS } do
		for _, other in list do
			if not table.find(team, other) and #team < size then
				table.insert(team, other)
			end
		end
	end
	return team
end

-- Cette méthode permet de jouer 20 min à équipement fixe ; renvoie pièces par minute, encre par minute et temps à vide.
local function playFixed(job)
	local options = table.clone(AVERAGE) :: any
	local gear = table.clone(STAGES[job.stage])
	gear.team = teamOf(job.id, gear.size, if job.isRare then RARES else nil)
	options.seed, options.gear, options.idle, options.drain = job.seed * 97, gear, job.idle, job.idle
	-- Les mesures des coups se font sans gomme : elles restent comparables à celles d'avant
	options.gum = job.gum or "none"
	-- Combat : de l'instant où le joueur l'attaque vraiment (elle est fraîche) à l'éclatement ; vide compté sans la gomme parmi les choses à peindre
	local fights, fought, since = 0, 0, nil
	local ripeness, bare, short = 0, 0, 0
	options.onStep = function(sim, player, _, dt)
		local gum = player.page.items[0]
		if gum and gum.state == "alive" then
			since = since or if sim.now < gum.freshUntil or gum.painted > 0 and job.idle then sim.now else nil
			local near = player.page:near(player.x, player.z, 10)
			bare += if #near == 1 and near[1].index == 0 then dt else 0
		elseif gum and gum.state == "rest" and since then
			short += if sim.now - since < 3 then 1 else 0
			fights, fought, since = fights + 1, fought + sim.now - since, nil
			ripeness += gum.belly
		else
			since = nil
		end
	end
	local log = Bot.play(newLoader(job.sets, job.only), 20, options)
	local stats, count = log.stats, 0
	for _, times in stats.moves do
		count += times
	end
	return {
		income = log.income / 20,
		ink = log.total / 20,
		blank = stats.blank / math.max(stats.onPage, 1) * 100,
		moves = count / 20,
		pages = #stats.pageTurns,
		-- Secondes par page, jusqu'à la dernière tournée
		pace = if #stats.pageTurns > 0 then stats.pageTurns[#stats.pageTurns] / #stats.pageTurns else 0,
		bare = (stats.blank + bare) / math.max(stats.onPage, 1) * 100,
		came = stats.gums.came,
		beaten = stats.gums.beaten,
		left = stats.gums.left,
		eaten = stats.gums.eaten,
		paid = stats.gums.paid,
		fights = fights,
		fought = fought,
		ripeness = ripeness,
		short = short,
	}
end

-- Cette méthode permet de jouer une première heure entière et d'en relever tous les jalons.
local function playHour(job)
	local options = table.clone(AVERAGE) :: any
	options.seed, options.collect, options.gifts, options.gum = job.seed * 97, true, GIFTS, job.gum or "none"
	local early = nil
	options.onStep = function(sim, player)
		if not early and sim.now >= 300 then
			local stats = player.stats
			early = { stats.blank / stats.onPage * 100, stats.blankLongest }
		end
	end
	local log = Bot.play(newLoader(job.sets, job.only), 60, options)
	local stats, count = log.stats, 0
	for _, times in stats.moves do
		count += times
	end
	local row: any = {
		["1 cases"] = log.player.wallet.Slots,
		["1 boulettes"] = #log.boulettes,
		["1 gribouillis"] = log.found,
		["1 pages tournées"] = #stats.pageTurns,
		["1 encre par minute"] = log.total / 60,
		["1 part de la troupe (%)"] = log.troopShare * 100,
		["1 coups par minute"] = count / 60,
		["2 vide, heure (%)"] = stats.blank / stats.onPage * 100,
		["2 vide, heure, hors page qui tourne (%)"] = (stats.blank - stats.turning) / stats.onPage * 100,
		["2 vide, d'affilée au plus (s)"] = stats.blankLongest,
		["2 vide, 5 premières min (%)"] = early[1],
		["2 vide, 5 premières min, d'affilée (s)"] = early[2],
	}
	for index, at in stats.pageTurns do
		if index <= 12 then
			row[string.format("3 page %02d (min)", index)] = at / 60
		end
	end
	for _, quest in stats.quests do
		row["4 quête " .. quest.id .. " (min)"] = quest.at / 60
	end
	for _, purchase in log.purchases do
		local name = "5 " .. purchase.name .. " (min)"
		if
			string.find(purchase.name, "case")
			or string.find(purchase.name, "Brush$")
			or purchase.name == "Paint Roller"
		then
			row[name] = row[name] or purchase.at / 60
		end
	end
	return row
end

local WORK = { fixed = playFixed, hour = playHour }
if process.args[1] == "@work" then
	local rows = {}
	for _, job in serde.decode("json", process.args[2]) do
		table.insert(rows, WORK[job.kind](job))
	end
	print("@@" .. serde.encode("json", rows))
	process.exit(0)
end

-- Cette méthode permet de jouer une liste de parties, `MOVES_JOBS` processus à la fois ; renvoie les relevés dans le même ordre.
local function playAll(jobs: { any }): { any }
	local limit = tonumber(process.env.MOVES_JOBS) or 10
	-- Paquets assez gros pour amortir le démarrage d'un processus, assez petits pour finir ensemble
	local size = math.clamp(math.ceil(#jobs / limit / 4), 1, 8)
	local rows, cursor, running = {}, 1, 0
	while cursor <= #jobs or running > 0 do
		while cursor <= #jobs and running < limit do
			local first, pack = cursor, table.move(jobs, cursor, math.min(cursor + size - 1, #jobs), 1, {})
			cursor += size
			running += 1
			task.spawn(function()
				local result = process.exec("lune", { "run", "tools/moves.luau", "@work", serde.encode("json", pack) })
				local line = string.match(result.stdout, "@@([^\r\n]+)")
				if not line then
					print("partie échouée : " .. result.stdout .. result.stderr)
					process.exit(1)
				end
				for index, row in serde.decode("json", line) do
					rows[first + index - 1] = row
				end
				running -= 1
			end)
		end
		task.wait(0.02)
	end
	return rows
end

-- Cette méthode permet de calculer une moyenne et son erreur type.
local function mean(list: { number }): (number, number)
	local sum, squares = 0, 0
	for _, value in list do
		sum += value
	end
	for _, value in list do
		squares += (value - sum / #list) ^ 2
	end
	return sum / #list, math.sqrt(squares / math.max(#list - 1, 1) / #list)
end

local words, sets = {}, {}
for index = 2, #process.args do
	table.insert(if string.find(process.args[index], "=") then sets else words, process.args[index])
end

-- Cette méthode permet de mesurer la force des coups : la même partie avec et sans le coup d'un seul, les autres n'en ayant pas.
local function reportForce()
	local stage, games = words[1] or "heure", tonumber(words[2]) or 40
	local Characters = Loader.new():require("src/shared/Characters")
	local ids = {}
	for _, character in Characters.LIST do
		if not words[3] or table.find(string.split(words[3], ","), character.id) then
			table.insert(ids, character.id)
		end
	end
	local jobs = {}
	for _, id in ids do
		for seed = 1, games do
			for _, only in { {}, { id } } do
				table.insert(jobs, { kind = "fixed", stage = stage, id = id, only = only, seed = seed, sets = sets })
			end
		end
	end
	local rows, at = playAll(jobs), 0
	print(`{stage}, {games} parties de 20 min : pièces par minute dues au coup (± erreur type)`)
	for _, id in ids do
		local gains, bases, blanks, before, counts = {}, {}, {}, {}, {}
		for _ = 1, games do
			local without, with = rows[at + 1], rows[at + 2]
			at += 2
			table.insert(gains, with.income - without.income)
			table.insert(bases, without.income)
			table.insert(before, without.blank)
			table.insert(blanks, with.blank)
			table.insert(counts, with.moves)
		end
		local gain, error = mean(gains)
		local base = mean(bases)
		print(
			string.format(
				"%-8s %-10s %+6.0f ± %3.0f  (%+5.1f %% de %.0f)  %.1f coups/min  vide %.1f → %.1f %%",
				id,
				Characters.BY_ID[id].rarity,
				gain,
				error,
				gain / base * 100,
				base,
				(mean(counts)),
				(mean(before)),
				(mean(blanks))
			)
		)
	end
end

-- Cette méthode permet de comparer la première heure sans et avec les coups : médiane et étendue de chaque jalon.
local function reportHour()
	local games = tonumber(words[1]) or 40
	local jobs = {}
	local variants: { any } = { { only = {} }, {} }
	if words[2] == "gomme" then
		variants = { { gum = "none" }, { gum = "ignore" }, { gum = "wait" } }
	end
	for seed = 1, games do
		for _, variant in variants do
			table.insert(jobs, { kind = "hour", seed = seed, sets = sets, only = variant.only, gum = variant.gum })
		end
	end
	local columns, names = {}, {}
	for index, row in playAll(jobs) do
		for name, value in row do
			if not columns[name] then
				columns[name] = {}
				for index = 1, #variants do
					columns[name][index] = {}
				end
				table.insert(names, name)
			end
			table.insert(columns[name][(index - 1) % #variants + 1], value)
		end
	end
	table.sort(names)
	local order = if words[2] == "gomme" then "sans gomme, ignorée, puis battue" else "sans les coups, puis avec"
	print(`première heure, {games} parties : médiane (étendue) {order}`)
	for _, name in names do
		local cells = {}
		for _, list in columns[name] do
			table.sort(list)
			table.insert(
				cells,
				if #list == 0
					then "-"
					else string.format(
						"%7.1f (%.1f à %.1f%s)",
						list[math.ceil(#list / 2)],
						list[1],
						list[#list],
						if #list < games then `, {#list} parties` else ""
					)
			)
		end
		print(string.format("  %-42s %-28s %-28s %s", string.sub(name, 3), cells[1], cells[2], cells[3] or ""))
	end
end

-- Cette méthode permet de mesurer la part du joueur immobile, pots vidés sur place, face au joueur moyen, trajets compris.
local function reportIdle()
	local games = tonumber(words[1]) or 20
	local jobs, stages = {}, { "heure", "3h" }
	for _, stage in stages do
		for seed = 1, games do
			table.insert(jobs, { kind = "fixed", stage = stage, seed = seed, sets = sets })
			table.insert(jobs, { kind = "fixed", stage = stage, seed = seed, sets = sets, idle = true })
		end
	end
	local rows = playAll(jobs)
	for number, stage in stages do
		local active, idle, moves = {}, {}, 0
		for seed = 1, games do
			local at = (number - 1) * games * 2 + seed * 2
			table.insert(active, rows[at - 1].ink)
			table.insert(idle, rows[at].ink)
			moves += rows[at].moves
		end
		local a, b = mean(active), mean(idle)
		print(
			string.format(
				"%s : immobile %.0f, actif %.0f d'encre par min, soit %.0f %% ; %d coup",
				stage,
				b,
				a,
				b / a * 100,
				moves
			)
		)
	end
end

-- Cette méthode permet de comparer les mêmes parties sans gomme, puis avec, selon ce que le joueur en fait ; et ce que vaut une gomme.
local function reportGum()
	local stage, games, isRare = words[1] or "quart", tonumber(words[2]) or 40, words[4] == "rares"
	local plans = {
		{ name = "sans gomme", gum = "none" },
		{ name = "ignorée", gum = "ignore" },
		{ name = "tout de suite", gum = "now" },
		{ name = "attendre", gum = "wait" },
		{ name = "trop tard", gum = "late" },
		{ name = "immobile, sans", gum = "none", idle = true },
		{ name = "immobile, avec", gum = "ignore", idle = true },
	}
	if words[3] then
		local wanted = string.split(words[3], ",")
		for at = #plans, 1, -1 do
			local plan = plans[at]
			local isKept = table.find(wanted, if plan.idle then "idle" else plan.gum)
			if not isKept and (plan.idle or plan.gum ~= "none") then
				table.remove(plans, at)
			end
		end
	end
	local jobs = {}
	for _, plan in plans do
		for seed = 1, games do
			table.insert(
				jobs,
				{
					kind = "fixed",
					stage = stage,
					seed = seed,
					sets = sets,
					gum = plan.gum,
					idle = plan.idle,
					isRare = isRare,
				}
			)
		end
	end
	local rows, base = playAll(jobs), {}
	print(`{stage}, {games} parties de 20 min, équipement fixe`)
	for number, plan in plans do
		local inks, gaps, turns, sum = {}, {}, {}, {}
		for seed = 1, games do
			local row = rows[(number - 1) * games + seed]
			if plan.gum == "none" then
				base[seed] = row.ink
			end
			table.insert(inks, row.ink)
			table.insert(gaps, row.ink - base[seed])
			table.insert(turns, row.pace)
			for name, value in row do
				sum[name] = (sum[name] or 0) + value
			end
		end
		local ink = mean(inks)
		local gap, error = mean(gaps)
		local pace, paceError = mean(turns)
		local fights, came = math.max(sum.fights, 1), math.max(sum.came, 1)
		print(
			string.format(
				"%-15s %6.0f d'encre/min (%+5.1f ± %.1f %%)  %.1f ± %.1f s/page  vide %.2f %% (gomme non comptée : %.2f)",
				plan.name,
				ink,
				gap / (ink - gap) * 100,
				error / (ink - gap) * 100,
				pace,
				paceError,
				sum.blank / games,
				sum.bare / games
			)
		)
		if sum.came > 0 then
			print(
				string.format(
					"                venues %.1f, battues %.0f %%, reparties %.0f %% ; mangé %.0f, rendu %.0f par gomme battue ; combat %.1f s (%.0f %% sous 3 s), ventre à %.0f %%",
					sum.came / games,
					sum.beaten / came * 100,
					sum.left / came * 100,
					sum.eaten / came,
					sum.paid / math.max(sum.beaten, 1),
					sum.fought / fights,
					sum.short / fights * 100,
					sum.ripeness / fights * 100
				)
			)
		end
	end
end

local REPORTS = { force = reportForce, partie = reportHour, immobile = reportIdle, gomme = reportGum }
local report = REPORTS[process.args[1] or ""]
if not report then
	print(
		"Mesures : force <heure|3h> [parties] [gribouillis,…], partie [parties], immobile [parties], gomme <quart|heure|3h> [parties] ; puis réglage=valeur"
	)
	process.exit(1)
end
report()
