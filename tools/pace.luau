-- Mesure du rythme avec un joueur simulé, depuis la racine : `lune run tools/pace.luau <scénario> [minutes]`.
-- Un scénario par processus, pour pouvoir les lancer en parallèle. Affiche le premier retour, chaque achat, chaque page
-- tournée, chaque quête rendue, la part de l'encre qui vient de la troupe, et le temps passé sur la page sans rien à peindre à portée.
local process = require("@lune/process")

local Bot = require("../tests/lib/Bot")
local Loader = require("../tests/lib/Loader")

-- Joueur moyen de docs/design/equilibrage.md : il perd 70 % de son temps de peinture et marche à 16 studs/s
local AVERAGE = { hesitation = 3, lost = 0.7, walkSpeed = 16 }
local SCENARIOS = {
	average = { label = "joueur moyen du document", options = { seed = 1, hesitation = 3, lost = 0.7, walkSpeed = 16 } },
	noquests = {
		label = "actif, 4 s d'hésitation, sans les quêtes",
		options = { seed = 2, hesitation = 4, noQuests = true },
	},
	active = { label = "actif, sans temps mort", options = { seed = 1 } },
	hesitant = { label = "actif, 4 s d'hésitation à chaque étape", options = { seed = 2, hesitation = 4 } },
	finisher = { label = "actif, finit tout lui-même", options = { seed = 3, finisher = true } },
	maxed = { label = "tout l'équipement, actif, sans trajets", options = { seed = 4, maxed = true } },
	idlestart = {
		label = "équipement de départ, immobile sans peindre",
		options = { seed = 6, idle = true, drain = true },
	},
	idle = { label = "tout l'équipement, immobile sans peindre", options = { seed = 5, maxed = true, idle = true } },
}

-- Minutes visées par docs/design/premiere-heure.md pour chaque quête, joueur moyen
local QUEST_TARGETS = {
	sketRamp = 5,
	sketSkates = 6,
	sketPages = 8,
	pigeonBridge = 13,
	pigeonGum = 15,
	mamieBus = 19,
	mamieReds = 25,
	mamieDoubles = 29,
	sketBoombox = 36,
}

-- Cette méthode permet de comparer aux cibles du document le moment où chaque quête est rendue : médiane et étendue de 9
-- parties d'un joueur moyen, et d'un robot sans temps mort.
local function compareQuests()
	for _, player in { { name = "joueur moyen", options = AVERAGE }, { name = "robot", options = {} } } do
		local times, firstPops = {}, {}
		for seed = 1, 9 do
			local options = table.clone(player.options)
			options.seed = seed
			local stats = Bot.play(Loader.new(), 18, options).stats
			table.insert(firstPops, stats.firstPopAt)
			for index, quest in stats.quests do
				times[index] = times[index] or { id = quest.id }
				table.insert(times[index], quest.at / 60)
			end
		end
		table.sort(firstPops)
		print(
			string.format(
				"%s : premier dessin fini à %.1f s (au plus %.1f s)",
				player.name,
				firstPops[5],
				firstPops[9]
			)
		)
		for _, list in times do
			table.sort(list)
			print(
				string.format(
					"  %-11s %4.1f min (de %.1f à %.1f, %d parties sur 9), cible %d min",
					list.id,
					list[math.ceil(#list / 2)],
					list[1],
					list[#list],
					#list,
					QUEST_TARGETS[list.id]
				)
			)
		end
	end
end

-- Cette méthode permet de comparer les grands dessins : le même partout, sur `games` parties. À lancer un nom et un scénario par
-- processus, en parallèle. Affiche par page le temps, l'encre et les pièces, puis le temps sans rien à peindre.
local function measureBig(id: string, name: string, games: number)
	local scenario = SCENARIOS[name]
	local pages, blank, onPage, longest = 0, 0, 0, 0
	local inks, paces = {}, {}
	for seed = 1, games do
		local options = table.clone(scenario.options)
		options.seed, options.big = seed * 97, id
		local log = Bot.play(Loader.new(), 15, options)
		local stats = log.stats
		-- Les six premières pages de chaque partie : même niveau partout, donc même travail
		local count = math.min(#stats.pageTurns, 6)
		pages += count
		table.insert(inks, log.total / 15)
		if count > 0 then
			table.insert(paces, stats.pageTurns[count] / count)
		end
		blank += stats.blank - stats.turning
		onPage += stats.onPage
		longest = math.max(longest, stats.blankLongest)
	end
	-- Cette méthode permet d'écrire une moyenne et son erreur type : un écart plus petit que deux fois celle-ci n'en est pas un.
	local function mean(list): string
		local sum, squares = 0, 0
		for _, value in list do
			sum += value
		end
		for _, value in list do
			squares += (value - sum / #list) ^ 2
		end
		return string.format("%6.1f ± %4.1f", sum / #list, math.sqrt(squares / (#list - 1) / #list))
	end
	print(
		string.format(
			"%-8s %-9s %s s par page (%d pages) | %s d'encre par min | sans rien à peindre, hors page qui tourne : %.1f %%, au plus %.1f s",
			id,
			name,
			mean(paces),
			pages,
			mean(inks),
			blank / onPage * 100,
			longest
		)
	)
end

-- Cette méthode permet de mesurer ce que change la couleur des dessins, à quatre gribouillis : les mêmes parties de 15 min d'un
-- joueur moyen, sans puis avec la règle. « Finis par leur couleur » : parmi les dessins finis par un gribouillis de couleur.
local function compareColors(games: number)
	for _, noColors in { true, false } do
		local ink, pace, finished, own = 0, 0, 0, 0
		for seed = 1, games do
			local options = table.clone(AVERAGE) :: any
			options.seed, options.troop, options.noColors = seed * 97, 4, noColors
			local loader = Loader.new()
			local Page = loader:require("src/server/Page")
			local delay = loader:require("src/shared/Balance").scribble.idleDelay
			local before = {}
			options.onStep = function(_, player)
				for _, scribble in player.scribbles do
					local last = before[scribble.id]
					-- Il se repose : il vient de finir le dessin du pas précédent
					if last and last.ink and scribble.ink and scribble.wait == delay and last.wait ~= delay then
						finished += 1
						own += if last.ink == scribble.ink then 1 else 0
					end
					before[scribble.id] =
						{ wait = scribble.wait, ink = scribble.target and Page.inkOf(scribble.target) }
				end
			end
			local log = Bot.play(loader, 15, options)
			local turns = log.stats.pageTurns
			local count = math.min(#turns, 6)
			ink += log.total / 15 / games
			pace += turns[count] / count / games
		end
		print(
			string.format(
				"%s : %.1f d'encre par min, %.1f s par page, %.0f %% finis par leur couleur (%d parties)",
				if noColors then "sans couleur" else "avec couleur",
				ink,
				pace,
				own / finished * 100,
				games
			)
		)
	end
end

-- Cette méthode permet de comparer au document la première heure d'un joueur moyen qui achète cases et boulettes ; `gifts` :
-- minutes des boulettes offertes par des quêtes qui n'existent pas encore, en plus de celle de la quête 3. Médianes et étendue.
local function measureCollection(games: number, gifts: { number }?)
	local columns = { cases = {}, boulettes = {}, gribouillis = {}, ["pages tournées"] = {}, ["5e case (min)"] = {} }
	for seed = 1, games do
		local options = table.clone(AVERAGE) :: any
		options.seed, options.collect, options.gifts = seed * 97, true, gifts
		local log = Bot.play(Loader.new(), 60, options)
		table.insert(columns.cases, log.player.wallet.Slots)
		table.insert(columns.boulettes, #log.boulettes)
		table.insert(columns.gribouillis, log.found)
		table.insert(columns["pages tournées"], log.player.pagesTurned)
		for _, purchase in log.purchases do
			if purchase.name == "case 5" then
				table.insert(columns["5e case (min)"], purchase.at / 60)
			end
		end
	end
	print(`à 60 min, {if gifts then "avec" else "sans"} les boulettes offertes à venir ({games} parties)`)
	for name, list in columns do
		table.sort(list)
		if #list > 0 then
			print(
				string.format("  %-16s %5.1f (de %.1f à %.1f)", name, list[math.ceil(#list / 2)], list[1], list[#list])
			)
		end
	end
end

-- Cette méthode permet de mesurer une partie du joueur moyen, une ligne par graine (un processus chacune, en parallèle) : encre
-- par minute, minute de chaque quête, puis du premier achat et de la page qui suivent la troisième.
local function measureSeed(seed: number, minutes: number)
	local options = table.clone(AVERAGE) :: any
	options.seed = seed * 97
	local log = Bot.play(Loader.new(), minutes, options)
	local quests, last = {}, 0
	for _, quest in log.stats.quests do
		last = quest.at
		table.insert(quests, string.format("%.2f", quest.at / 60))
	end
	local nextBuy
	for _, purchase in log.purchases do
		nextBuy = nextBuy or if purchase.at > last then purchase else nil
	end
	print(
		string.format(
			"graine %d ; %.1f d'encre par min ; quêtes %s ; achat suivant %.2f (%s) ; %d pages",
			seed,
			log.total / minutes,
			table.concat(quests, " "),
			nextBuy.at / 60,
			nextBuy.name,
			#log.stats.pageTurns
		)
	)
end

-- Cette méthode permet de mesurer la première heure d'un joueur moyen qui achète cases et boulettes, une graine par processus : minute de
-- chaque quête et du Rouleau, encre par minute, pages, cases, et secondes hors de la page par versement, selon la cuve.
-- `noBus` : il ne verse jamais au bus ; `doubles` : essaie un autre nombre pour la quête des dessins payés double ; `opens` : d'autres pages
-- d'ouverture (`opensAt`), dans l'ordre des quêtes qui en ont une.
local function measureHour(seed: number, minutes: number, noBus: boolean, doubles: number?, opens: { string })
	local options = table.clone(AVERAGE) :: any
	options.seed, options.collect, options.noBus = seed * 97, true, noBus
	local loader = Loader.new()
	local Layout = loader:require("src/shared/Layout")
	for _, quest in loader:require("src/shared/QuestList") do
		if quest.goal.samePage and doubles then
			quest.goal.count = doubles
		end
		if quest.opensAt and #opens > 0 then
			quest.opensAt = tonumber(table.remove(opens, 1))
		end
	end
	-- Dessins payés double de chaque page tournée
	local perPage, doublesBefore = {}, 0
	local away, where, trips = 0, nil, { atelier = {}, bus = {} }
	local pagesOfDoubles, lastPage = 0, -1
	options.onStep = function(_, player, mode, dt)
		if Layout.onPage(player.x, player.z) then
			if where then
				table.insert(trips[where], away)
			end
			away, where = 0, nil
		else
			away += dt
			if mode == "pour" then
				where = if Layout.inside(Layout.WORKSHOP, player.x, player.z) then "atelier" else "bus"
			end
		end
		-- Combien de pages il passe sur une quête qui repart de zéro à chaque page
		local quest = player.quests.quest
		if quest and quest.goal.samePage and not player.quests.isReady and lastPage ~= player.pagesTurned then
			lastPage = player.pagesTurned
			pagesOfDoubles += 1
		end
		if #player.stats.pageTurns > #perPage then
			table.insert(perPage, player.stats.doubles - doublesBefore)
			doublesBefore = player.stats.doubles
		end
	end
	local log = Bot.play(loader, minutes, options)
	local quests, roller, turns = {}, "-", {}
	for _, at in log.stats.pageTurns do
		table.insert(turns, string.format("%.1f", at / 60))
	end
	for _, quest in log.stats.quests do
		table.insert(quests, string.format("%s=%.1f", quest.id, quest.at / 60))
	end
	for _, purchase in log.purchases do
		if purchase.name == "Paint Roller" then
			roller = string.format("%.1f", purchase.at / 60)
		end
	end
	-- Cette méthode permet d'écrire le nombre et la moyenne d'une liste de durées.
	local function mean(list): string
		local sum = 0
		for _, value in list do
			sum += value
		end
		return if #list > 0 then string.format("%dx%.1f", #list, sum / #list) else "0x0"
	end
	print(
		string.format(
			"graine=%d;encre=%.1f;pages=%d;cases=%d;gribouillis=%d;rouleau=%s;atelier=%s;bus=%s;monstres=%d/%d;pages_doubles=%d;doubles=%s;tournees=%s;%s",
			seed,
			log.total / minutes,
			#log.stats.pageTurns,
			log.player.wallet.Slots,
			log.found,
			roller,
			mean(trips.atelier),
			mean(trips.bus),
			log.stats.monsters.beaten,
			log.stats.monsters.came,
			pagesOfDoubles,
			table.concat(perPage, ","),
			table.concat(turns, ","),
			table.concat(quests, ";")
		)
	)
end

if process.args[1] == "hour" then
	local plan = process.args[4] or ""
	measureHour(
		tonumber(process.args[2]) or 1,
		tonumber(process.args[3]) or 60,
		plan == "nobus",
		tonumber(string.match(plan, "^doubles=(%d+)$")),
		if string.find(plan, "^opens=") then string.split(string.sub(plan, 7), ",") else {}
	)
	process.exit(0)
end

-- Cette méthode permet de mesurer ce que fait un joueur immobile d'une quête : il reste sur la page, pots vidés sur place, avec les quatre
-- premiers gribouillis à la page `page`. Affiche les secondes jusqu'à chaque case cochée.
local function measureStill(id: string, seed: number, minutes: number, page: number)
	local loader = Loader.new()
	local Quests = loader:require("src/server/Quests")
	local ticks, count = {}, 0
	local options: any = { seed = seed * 97, idle = true, drain = true }
	options.gear = { brush = 1, notch = 0, pot = 3, page = page, team = { "blot", "zippy", "grumpf", "plume" } }
	options.onStep = function(sim, player)
		if not player.quests.quest or player.quests.quest.id ~= id then
			for _, quest in player.quests.list do
				if quest.id == id then
					break
				end
				player.quests.done[quest.id] = true
			end
			Quests.restore(player.quests, { [id] = { count = 0 } })
		end
		if player.quests.count > count then
			count = player.quests.count
			table.insert(ticks, string.format("%.0f", sim.now))
		end
	end
	Bot.play(loader, minutes, options)
	print(`immobile;quete={id};graine={seed};cases={count};secondes={table.concat(ticks, ",")}`)
end

if process.args[1] == "still" then
	measureStill(process.args[2], tonumber(process.args[3]) or 1, tonumber(process.args[4]) or 20, 6)
	process.exit(0)
end

if process.args[1] == "seed" then
	measureSeed(tonumber(process.args[2]) or 1, tonumber(process.args[3]) or 60)
	process.exit(0)
end

-- Décors que le joueur moyen colorie, du moins cher au plus cher : ceux d'avant les grands décors (#46), puis tous
local OLD_DECOR = { "ramp2", "bus" }
local ALL_DECOR = { "ramp2", "bus", "truck", "hoop", "speakers", "tower" }
local DECOR_PLANS = {
	none = {},
	old = { decor = OLD_DECOR },
	all = { decor = ALL_DECOR },
	truck = { given = { "truck" } },
	hoop = { given = { "hoop" } },
	speakers = { given = { "speakers" } },
	tower = { given = { "tower" } },
	-- Le joueur qui choisit de peindre du côté du son, sans puis avec le mur d'enceintes
	east = { loud = true },
	loud = { loud = true, given = { "speakers" } },
}

-- Cette méthode permet de mesurer ce que changent les décors à la première heure d'un joueur moyen, sur `games` parties : `none` (il
-- n'en colorie aucun), `old`, `all`, ou un seul, offert dès le départ. À lancer un plan par processus, en parallèle. `first` : première
-- graine, pour répartir un même plan entre deux processus.
local function measureDecor(plan: string, games: number, first: number)
	local inks, moments = {}, {}
	-- Cette méthode permet de noter la minute d'un moment de la partie.
	local function note(name: string, at: number)
		moments[name] = moments[name] or {}
		table.insert(moments[name], at / 60)
	end
	for seed = first, first + games - 1 do
		local options = table.clone(AVERAGE) :: any
		options.seed = seed * 97
		for name, value in DECOR_PLANS[plan] do
			options[name] = value
		end
		local log = Bot.play(Loader.new(), 60, options)
		table.insert(inks, log.total / 60)
		for _, quest in log.stats.quests do
			note("1 quête " .. quest.id, quest.at)
		end
		for _, item in log.colored do
			note("2 décor " .. item.id, item.at)
		end
		local seen = {}
		for _, purchase in log.purchases do
			if
				purchase.name ~= "Brush Speed +1"
				and not seen[purchase.name]
				and not string.find(purchase.name, "Speed")
			then
				seen[purchase.name] = true
				note("3 achat " .. purchase.name, purchase.at)
			end
		end
	end
	local sum, squares = 0, 0
	for _, ink in inks do
		sum += ink
	end
	for _, ink in inks do
		squares += (ink - sum / #inks) ^ 2
	end
	local lines = {
		string.format(
			"%s : %.0f ± %.0f d'encre par minute (%d parties)",
			plan,
			sum / #inks,
			math.sqrt(squares / math.max(#inks - 1, 1) / #inks),
			#inks
		),
	}
	local names = {}
	for name in moments do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in names do
		local list = moments[name]
		table.sort(list)
		local middle = list[math.ceil(#list / 2)]
		table.insert(
			lines,
			string.format("  %-26s %5.1f min (de %.1f à %.1f, %d)", name, middle, list[1], list[#list], #list)
		)
	end
	print(table.concat(lines, "\n"))
end

if process.args[1] == "decor" then
	measureDecor(process.args[2], tonumber(process.args[3]) or 9, tonumber(process.args[4]) or 1)
	process.exit(0)
end

if process.args[1] == "colors" then
	compareColors(tonumber(process.args[2]) or 24)
	process.exit(0)
end

if process.args[1] == "collection" then
	-- Quêtes 6 et 8, puis première Grosse Gomme : minutes de premiere-heure.md (la quête 3 donne déjà la sienne)
	measureCollection(tonumber(process.args[3]) or 9, if process.args[2] == "gifts" then { 18, 28, 36 } else nil)
	process.exit(0)
end

if process.args[1] == "bigs" then
	measureBig(process.args[2], process.args[3] or "hesitant", tonumber(process.args[4]) or 24)
	process.exit(0)
end

if process.args[1] == "quests" then
	compareQuests()
	process.exit(0)
end

local scenario = SCENARIOS[process.args[1]]
if not scenario then
	print(
		"Scénarios : average, noquests, active, hesitant, finisher, maxed, idle, idlestart ; ou quests (trois quêtes, 9 parties), ou bigs <grand dessin> <scénario> [parties], ou colors [parties], ou collection <gifts|bought> [parties], ou decor <none|old|all|truck|hoop|speakers|tower|east|loud> [parties] [première graine], ou seed <graine> [minutes], ou hour <graine> [minutes] [nobus|doubles=<nombre>|opens=<pages,...>], ou still <quête> <graine> [minutes]"
	)
	process.exit(1)
end
local minutes = tonumber(process.args[2]) or 12

local log = Bot.play(Loader.new(), minutes, scenario.options)
local stats = log.stats
local lines = { `== {scenario.label} ({minutes} min)` }
if stats.firstReturnAt then
	table.insert(
		lines,
		string.format("premier retour %.0f s, premier achat %.0f s", stats.firstReturnAt, stats.firstBuyAt or -1)
	)
end
table.insert(
	lines,
	string.format(
		"encre %d (%.0f/min) : pinceau %d, gribouillis %d, pluie %d, soit %.0f %% par la troupe ; %d dessins, %d payés double",
		log.total,
		log.total / minutes,
		stats.ink.brush,
		stats.ink.scribble,
		stats.ink.rain,
		log.troopShare * 100,
		stats.pops,
		stats.doubles
	)
)
table.insert(
	lines,
	string.format(
		"rien à peindre à portée : %.1f %% du temps sur la page (%.1f s sur %.0f s, dont %.1f s de page qui tourne), au plus %.1f s d'affilée",
		stats.blank / math.max(stats.onPage, 1) * 100,
		stats.blank,
		stats.onPage,
		stats.turning,
		stats.blankLongest
	)
)
table.insert(lines, `effets : {stats.effects.beat} boombox, {stats.effects.rain} bombes`)
local turns = {}
for _, at in stats.pageTurns do
	table.insert(turns, string.format("%d", at))
end
table.insert(lines, `pages tournées : {#turns} (à {table.concat(turns, ", ")} s)`)
for _, quest in stats.quests do
	table.insert(lines, string.format("  %4d s  quête %s", quest.at, quest.id))
end
for _, purchase in log.purchases do
	table.insert(lines, string.format("  %4d s  %s", purchase.at, purchase.name))
end
print(table.concat(lines, "\n"))
