-- Le rythme vu par un bon joueur : temps pour remplir ses pots, et parties entières. Depuis la racine, une commande par processus :
--   lune run tools/rythme.luau pots <profil> <étape,étape… ou tout> <graines> [réglage=valeur …]
--   lune run tools/rythme.luau revenu <profil> <étape:numéro de page> <page,page…> <graines> [réglage=valeur …]   pièces par minute à équipement égal,
--      tout compris : trajets par les vrais passages, versement, monstres, grands dessins, éternuement
--   lune run tools/rythme.luau partie <profil> <première graine> <dernière> <minutes> <fichier.jsonl> [sans] [explore] [cite] [sansneon] [vend=part] [réglage=valeur …]
--   lune run tools/rythme.luau bilan <fichier.jsonl> [fichier.jsonl …]
--   lune run tools/rythme.luau recit <fichier.jsonl> [fichier.jsonl …]   la partie en un tableau : heure au milieu, et ce qui arrive
-- `sans` : il ignore les quêtes ; `explore` : il fait aussi celles d'ExploreQuests et cherche les trombones ; `cite` : la cité du ciel s'ouvre à son vrai
-- chiffre, il y monte et peint tout, jusqu'au réveil du château ; `sansneon` : aucun néon ne sort jamais ; `vend=0.3` : part de ses voyages où il vend, là-haut
-- (la moitié sinon). Un réglage s'essaie sans toucher au
-- jeu : `moves.blot.count=2`, `pots.7.price=60000`, `fields.hill.gain=2` (Balance, ou Fields par nom de page) ; `@fichier` : un par ligne.
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local Bot = require("../tests/lib/Bot")
local Deep = require("../tests/lib/Deep")
local Gear = require("../tests/lib/Gear")
local Tour = require("../tests/lib/Tour")

local sets: { { path: string, value: number } } = {}
-- Parties entières : cité ouverte, sans néon, part vendue là-haut
local hasCity, hasNeons, sells = false, true, 0.5

-- Cette méthode permet de lire un réglage à essayer, écrit `chemin=valeur`, ou tous ceux d'un fichier (`@fichier`).
local function addSet(text: string)
	if string.sub(text, 1, 1) == "@" then
		for line in string.gmatch(fs.readFile(string.sub(text, 2)), "[^\r\n]+") do
			if not string.match(line, "^%s*%-%-") and string.match(line, "%S") then
				addSet((string.gsub(line, "%s", "")))
			end
		end
		return
	end
	local path, value = string.match(text, "^([%w%.]+)=([%d%.]+)$")
	table.insert(sets, { path = assert(path, "réglage illisible : " .. text), value = tonumber(value) :: number })
end

-- Cette méthode permet de préparer un jeu où les réglages à essayer remplacent ceux de Balance et de Fields, avant tout autre chargement.
local function newGame()
	local loader = if hasCity then Deep.city() else Deep.new()
	local Balance = loader:require("src/shared/Balance")
	if not hasNeons then
		-- Leur chance retourne aux crayons ; et aucune boulette offerte n'en donne : ils vivent dans une zone qui n'existe pas
		local rarities = Balance.boulettes.rarities
		rarities[1].odds += rarities[#rarities].odds
		rarities[#rarities].odds = 0
		for _, floor in Balance.city.buildings.bell.floors do
			floor.neon = 0
		end
		for _, character in loader:require("src/shared/Characters").LIST do
			character.zone = if character.rarity == "neon" then "aucune" else character.zone
		end
	end
	for _, set in sets do
		local parts = string.split(set.path, ".")
		local at: any = Balance
		if parts[1] == "fields" then
			at = loader:require("src/shared/Fields").find(parts[2])
			table.remove(parts, 1)
			table.remove(parts, 1)
		end
		for index = 1, #parts - 1 do
			at = at[tonumber(parts[index]) or parts[index]]
		end
		local last: any = tonumber(parts[#parts]) or parts[#parts]
		assert(at[last] ~= nil, "réglage inconnu : " .. set.path)
		at[last] = set.value
	end
	return loader, Balance
end

-- Cette méthode permet de trouver la valeur du milieu d'une liste ; nil si elle est vide.
local function middle(list: { number }): number?
	table.sort(list)
	return list[math.ceil(#list / 2)]
end

-- Cette méthode permet de mesurer le remplissage et le versement à un palier, équipement fixe, sans monstres, trajets non comptés.
local function measurePots(profile, stage, seeds: number)
	local fills, pours, ink, painted = {}, {}, 0, 0
	local sources = { brush = 0, scribble = 0, rain = 0, move = 0 }
	for seed = 1, seeds do
		local result = Gear.pots(newGame(), profile, stage, seed, 20)
		table.move(result.fills, 1, #result.fills, #fills + 1, fills)
		table.move(result.pours, 1, #result.pours, #pours + 1, pours)
		ink += result.ink
		painted += result.painted
		for source in sources do
			sources[source] += result.sources[source]
		end
	end
	local parts = {}
	for source, value in sources do
		table.insert(parts, `{source} {math.round(value / ink * 100)} %`)
	end
	local half, pour = middle(fills), middle(pours)
	print(
		string.format(
			"%-10s %7d encre/min ; pots pleins en %s s (%s à %s, %d fois) ; versés en %s s ; %s",
			stage.id,
			ink / painted * 60,
			if half then string.format("%d", half) else "plus de 1200",
			if half then string.format("%d", fills[1]) else "-",
			if half then string.format("%d", fills[#fills]) else "-",
			#fills,
			if pour then string.format("%.1f", pour) else "-",
			table.concat(parts, ", ")
		)
	)
end

-- Cette méthode permet de mesurer tout ce que rapporte une page à la minute, équipement fixe, à un joueur qui ne la quitte que pour verser.
local function measureIncome(profile, stage, number: number, field: string, seeds: number)
	local pay, ink, here = 0, 0, 0
	for seed = 1, seeds do
		local all, painted, share = Gear.income(newGame(), profile, stage, field, number, seed, 15)
		pay += all / seeds
		ink += painted / seeds
		here += share / seeds
	end
	print(
		string.format(
			"%-9s %-10s page %2d : %6d pièces/min tout compris, dont encre %6d ; sur la page %d %% du temps",
			stage.id,
			field,
			number,
			pay,
			ink,
			here * 100
		)
	)
end

-- Cette méthode permet de jouer une partie entière et d'en garder ce que `bilan` résume : achats, portes, gains, attentes.
local function play(profile, seed: number, minutes: number, noQuests: boolean, explores: boolean)
	local loader, Balance = newGame()
	local coins = { quest = 0, turn = 0, all = 0 }
	local found, news, had = {}, {}, 0
	local moneyAt, questAt = {}, {}
	-- Visites de Big Grumble : { act, at } ; néons trouvés, et si leur boulette était offerte (quête, monstre)
	local visits, neons = {}, {}
	local log = Bot.play(loader, minutes, {
		hunts = true,
		climbs = if hasCity then { make = Tour.new, order = Tour.ORDER, sells = sells, ["until"] = true } else nil,
		seed = seed * 97,
		hesitation = profile.hesitation,
		lost = profile.lost,
		collect = true,
		noQuests = noQuests,
		explores = explores,
		tune = function(own)
			local Sim = own:require("src/server/Sim")
			local emit = Sim.emit
			Sim.emit = function(sim, event)
				emit(sim, event)
				if coins[event.type] then
					coins[event.type] += event.coins
				end
				local isNews = event.type == "quest"
					or event.type == "poster"
					or event.type == "zone"
					or event.type == "boulette" and event.ok
					or (event.type == "buy" or event.type == "slot") and event.ok
					or event.type == "city" and event.result == "finish"
				if event.type == "boulette" and event.isNew and event.rarity == "neon" then
					table.insert(neons, { id = event.id, at = sim.now / 60, isGift = event.isGift })
				end
				if event.type == "grumble" and (event.act == "beaten" or event.act == "gone") then
					table.insert(visits, { act = event.act, at = sim.now / 60 })
				end
				if isNews then
					table.insert(news, sim.now)
				end
			end
		end,
		onStep = function(sim, player)
			coins.all += math.max(player.wallet.Coins - had, 0)
			had = player.wallet.Coins
			for count = #found + 1, player.found do
				found[count] = sim.now / 60
			end
			local half = math.floor(sim.now / 1800)
			if half >= 1 and not moneyAt[half] then
				moneyAt[half], questAt[half] = coins.all, coins.quest
			end
		end,
	})
	-- Le château réveillé, la partie finit avant l'heure
	minutes = math.min(minutes, log.minutes)
	-- La plus longue attente de chaque heure, comptée dans l'heure où elle finit ; `longest` : toutes, de la plus longue à la plus courte, et quand elles finissent
	local waits, longest, last = {}, {}, 0
	table.insert(news, minutes * 60)
	for _, at in news do
		local hour = math.min(math.ceil(at / 3600), math.ceil(minutes / 60))
		waits[hour] = math.max(waits[hour] or 0, (at - last) / 60)
		table.insert(longest, { lasts = (at - last) / 60, at = at / 60 })
		last = at
	end
	table.sort(longest, function(a, b)
		return a.lasts > b.lasts
	end)
	for hour = 1, math.ceil(minutes / 60) do
		waits[hour] = waits[hour] or 0
	end
	local gear = {}
	for _, item in log.purchases do
		table.insert(gear, { name = item.name, kind = item.kind, at = item.at / 60 })
	end
	local zones = {}
	for id, at in log.zones do
		zones[id] = at / 60
	end
	local floors = {}
	for _, floor in log.city do
		table.insert(floors, { id = floor.id, floor = floor.floor, at = floor.at / 60 })
	end
	local quests = {}
	for _, quest in log.stats.quests do
		table.insert(quests, { id = quest.id, at = quest.at / 60 })
	end
	local tour = log.tour
	return {
		seed = seed,
		minutes = minutes,
		city = floors,
		questList = quests,
		visits = visits,
		neons = #neons,
		neonList = neons,
		longest = longest,
		trips = tour and tour.trips or 0,
		sales = tour and tour.sales or 0,
		falls = log.player.paving.falls,
		purseLeft = log.player.wallet.Coins,
		gear = gear,
		zones = zones,
		found = found,
		coins = coins,
		moneyAt = moneyAt,
		questAt = questAt,
		waits = waits,
		ink = log.total,
		balls = #log.boulettes,
		opened = log.boulettes,
		slots = log.player.wallet.Slots,
		quests = #log.stats.quests,
		returns = log.returns,
		glides = log.stats.glides.count,
		caught = log.stats.glides.caught,
		multiplier = Balance.testCoinMultiplier,
	}
end

-- Cette méthode permet d'écrire des minutes, ou un tiret si moins de la moitié des parties y arrivent.
local function show(list: { number }, count: number): string
	table.sort(list)
	local rank = math.ceil(count / 2)
	local value = if list[rank] then string.format("%5.1f", list[rank]) else "    -"
	return `{value} ({if list[1] then string.format("%.0f", list[1]) else "-"} à {if #list == count
		then string.format("%.0f", list[#list])
		else "jamais"})`
end

-- Cette méthode permet de résumer des parties enregistrées : médianes, et les deux extrêmes.
local function report(paths: { string })
	local games = {}
	for _, path in paths do
		for line in string.gmatch(fs.readFile(path), "[^\n]+") do
			table.insert(games, serde.decode("json", line))
		end
	end
	local count = #games
	-- Cette méthode permet de réunir une valeur de chaque partie.
	local function gather(read): { number }
		local list = {}
		for _, game in games do
			local value = read(game)
			if value then
				table.insert(list, value)
			end
		end
		return list
	end
	local longest = 0
	for _, game in games do
		longest = math.max(longest, game.minutes)
	end
	print(`{count} parties, la plus longue de {math.round(longest)} min`)
	for _, zone in { "docks", "fair", "hill", "deep", "sky" } do
		-- Cette méthode permet de compter les boulettes ouvertes avant cette porte, achetées ou offertes.
		local function opened(isGift: boolean): number
			return middle(gather(function(game)
				local total = 0
				for _, ball in if game.zones[zone] then game.opened else {} do
					total += if ball.isGift == isGift and ball.at / 60 <= game.zones[zone] then 1 else 0
				end
				return if game.zones[zone] then total else nil
			end)) or 0
		end
		local when = show(
			gather(function(game)
				return game.zones[zone]
			end),
			count
		)
		print(
			string.format(
				"  porte %-6s %s ; boulettes : %d achetées, %d offertes",
				zone,
				when,
				opened(false),
				opened(true)
			)
		)
	end
	for _, kind in { "brush", "pot", "shoes", "glider", "tail" } do
		local names, before = {}, 0
		for _, game in games do
			for _, item in game.gear do
				if item.kind == kind and not table.find(names, item.name) then
					table.insert(names, item.name)
				end
			end
		end
		local parts = {}
		for _, name in names do
			local list = gather(function(game)
				for _, item in game.gear do
					if item.name == name then
						return item.at
					end
				end
				return nil
			end)
			table.sort(list)
			local value = list[math.ceil(count / 2)]
			if value then
				table.insert(parts, string.format("%s %.1f (+%.1f)", name, value, value - before))
				before = value
			end
		end
		print(`  {kind} : {table.concat(parts, " | ")}`)
	end
	for half = 1, longest // 30 do
		local list = gather(function(game)
			return game.moneyAt[half]
		end)
		local money = middle(list)
		local quests = middle(gather(function(game)
			return game.moneyAt[half] and game.questAt[half] / game.moneyAt[half] * 100
		end))
		if money then
			-- Les autres parties sont finies
			local still = if #list < count then `, {#list} partie(s) sur {count}` else ""
			print(
				string.format("  à %3d min : %8d pièces gagnées, dont quêtes %d %%", half * 30, money, quests)
					.. still
			)
		end
	end
	local hours = 0
	for _, game in games do
		hours = math.max(hours, #game.waits)
	end
	for hour = 1, hours do
		print(`  plus longue attente, heure {hour} : {show(
			gather(function(game)
				return game.waits[hour]
			end),
			count
		)}`)
	end
	-- Les attentes avant la porte de la cité, et le temps qu'il faut ensuite au haricot
	local before = gather(function(game)
		local most = nil
		for _, wait in if game.longest and game.zones.sky then game.longest else {} do
			most = if wait.at <= game.zones.sky + 0.01 then math.max(most or 0, wait.lasts) else most
		end
		return most
	end)
	if #before > 0 then
		print(`  plus longue attente avant la porte à 17 : {show(before, count)}`)
		print(`  haricot fini après la porte : {show(
			gather(function(game)
				for _, floor in game.city do
					if floor.id == "bean" and floor.floor == 3 then
						return floor.at - game.zones.sky
					end
				end
				return nil
			end),
			count
		)}`)
		for name, label in
			{
				neons = "néons trouvés",
				trips = "voyages là-haut pour peindre",
				sales = "voyages là-haut pour vendre",
				purseLeft = "pièces en poche à la fin",
			}
		do
			print(`  {label} : {show(
				gather(function(game)
					return game[name]
				end),
				count
			)}`)
		end
	end
	-- Cette méthode permet de lire la médiane d'un compte simple.
	local function half(name: string): number
		return middle(gather(function(game)
			return game[name]
		end)) or 0
	end
	local ends = middle(gather(function(game)
		return #game.found
	end))
	print(
		`  à la fin : {ends} trouvés, {half("slots")} cases, {half("balls")} boulettes, {half("quests")} quêtes, {half(
			"returns"
		)} retours dont {half("glides")} en planeur, ` .. `{math.round(half("ink"))} d'encre`
	)
end

-- Cette méthode permet de raconter des parties enregistrées : chaque chose qui arrive dans la moitié d'entre elles au moins, à son heure au milieu.
local function tell(paths: { string })
	local games = {}
	for _, path in paths do
		for line in string.gmatch(fs.readFile(path), "[^\n]+") do
			table.insert(games, serde.decode("json", line))
		end
	end
	local times: { [string]: { number } } = {}
	-- Cette méthode permet de noter l'heure d'une chose dans une partie, la première fois seulement.
	local function note(seen, what: string, at: number)
		if not seen[what] then
			seen[what] = true
			times[what] = times[what] or {}
			table.insert(times[what], at)
		end
	end
	for _, game in games do
		local seen = {}
		for id, at in game.zones do
			note(seen, `porte {id}`, at)
		end
		for _, item in game.gear do
			note(seen, `achat {item.name}`, item.at)
		end
		for _, floor in game.city or {} do
			note(seen, `étage {floor.id} {floor.floor}`, floor.at)
		end
		for _, quest in game.questList or {} do
			note(seen, `quête {quest.id}`, quest.at)
		end
		for index, visit in game.visits or {} do
			note(seen, `Big Grumble, visite {index}`, visit.at)
		end
		for count, at in game.found do
			note(seen, `{count} gribouillis`, at)
		end
		for index, neon in game.neonList or {} do
			note(seen, `néon {index}`, neon.at)
		end
	end
	local rows = {}
	for what, list in times do
		table.sort(list)
		local at = list[math.ceil(#games / 2)]
		if at then
			table.insert(rows, { what = what, at = at, first = list[1], last = list[#list], count = #list })
		end
	end
	table.sort(rows, function(a, b)
		return a.at < b.at
	end)
	print(`{#games} parties ; minute au milieu, au plus tôt, au plus tard, parties où cela arrive`)
	for _, row in rows do
		print(string.format("%6.1f\t%6.1f\t%6.1f\t%d\t%s", row.at, row.first, row.last, row.count, row.what))
	end
end

local args = process.args
if args[1] == "bilan" then
	report(table.move(args, 2, #args, 1, {}) :: any)
elseif args[1] == "recit" then
	tell(table.move(args, 2, #args, 1, {}) :: any)
elseif args[1] == "pots" then
	for index = 5, #args do
		addSet(args[index])
	end
	for _, stage in Gear.STAGES do
		if args[3] == "tout" or table.find(string.split(args[3], ","), stage.id) then
			measurePots(Gear.PROFILES[args[2]], stage, tonumber(args[4]) :: number)
		end
	end
elseif args[1] == "revenu" then
	for index = 6, #args do
		addSet(args[index])
	end
	local id, number = string.match(args[3], "^(%w+):(%d+)$")
	for _, field in string.split(args[4], ",") do
		local stage = Gear.stage(id :: string)
		measureIncome(Gear.PROFILES[args[2]], stage, tonumber(number) :: number, field, tonumber(args[5]) :: number)
	end
elseif args[1] == "partie" then
	local noQuests, explores, lines = false, false, {}
	for index = 7, #args do
		if args[index] == "sans" then
			noQuests = true
		elseif args[index] == "explore" then
			explores = true
		elseif args[index] == "cite" then
			hasCity = true
		elseif args[index] == "sansneon" then
			hasNeons = false
		elseif string.match(args[index], "^vend=[%d%.]+$") then
			sells = tonumber(string.match(args[index], "[%d%.]+")) :: number
		else
			addSet(args[index])
		end
	end
	for seed = tonumber(args[3]) :: number, tonumber(args[4]) :: number do
		local game = play(Gear.PROFILES[args[2]], seed, tonumber(args[5]) :: number, noQuests, explores)
		table.insert(lines, serde.encode("json", game))
		fs.writeFile(args[6], table.concat(lines, "\n"))
	end
else
	error("pots, revenu, partie, bilan ou recit : voir l'en-tête")
end
