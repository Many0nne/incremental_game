-- Le rythme vu par un bon joueur : temps pour remplir ses pots, et parties entières. Depuis la racine, une commande par processus :
--   lune run tools/rythme.luau pots <profil> <étape,étape… ou tout> <graines> [réglage=valeur …]
--   lune run tools/rythme.luau pages <profil> <étape> <page,page…> <graines> [réglage=valeur …]   le même équipement, page par page
--   lune run tools/rythme.luau revenu <profil> <étape:numéro de page> <page,page…> <graines> [réglage=valeur …]   pièces par minute à équipement égal,
--      tout compris : trajets par les vrais passages, versement, monstres, grands dessins, éternuement
--   lune run tools/rythme.luau partie <profil> <première graine> <dernière> <minutes> <fichier.jsonl> [sans] [explore] [réglage=valeur …]
--   lune run tools/rythme.luau bilan <fichier.jsonl> [fichier.jsonl …]
-- `sans` : il ignore les quêtes ; `explore` : il fait aussi celles d'ExploreQuests et cherche les trombones. Un réglage s'essaie sans toucher au
-- jeu : `moves.blot.count=2`, `pots.7.price=60000`, `fields.hill.gain=2` (Balance, ou Fields par nom de page) ; `@fichier` : un par ligne.
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local Bot = require("../tests/lib/Bot")
local Deep = require("../tests/lib/Deep")

local PROFILES = {
	moyen = { hesitation = 3, lost = 0.7 },
	bon = { hesitation = 1, lost = 0.3 },
	robot = { hesitation = 0, lost = 0 },
}
local TEAM =
	{ "blot", "zippy", "grumpf", "plume", "krok", "mine", "skwiz", "radin", "boucan", "tako", "piko", "kado", "plouf" }
-- Équipement habituel d'un palier : pinceau, crans, pots, numéro de la page, taille de l'équipe, page
local STAGES = {
	{ "debut", 1, 0, 2, 1, 2, "first" },
	{ "large", 2, 0, 4, 4, 4, "first" },
	{ "rouleau", 3, 0, 5, 8, 7, "bigtop" },
	{ "mega", 3, 2, 6, 3, 8, "bigtop" },
	{ "colline", 3, 4, 7, 5, 9, "hill" },
	{ "fond", 4, 0, 7, 1, 10, "tongue" },
	{ "fond13", 4, 2, 7, 1, 13, "tongue" },
	{ "monstre", 4, 2, 8, 2, 10, "reef" },
	{ "baignoire", 4, 4, 9, 6, 10, "reef" },
}

local sets: { { path: string, value: number } } = {}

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
	local loader = Deep.new()
	local Balance = loader:require("src/shared/Balance")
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
	local name, brush, notch, pot, page, size, fieldId = table.unpack(stage)
	local fills, pours, inks, painted = {}, {}, 0, 0
	local sources = { brush = 0, scribble = 0, rain = 0, move = 0 }
	local worst = math.huge
	for seed = 1, seeds do
		local loader = newGame()
		local Wallet = loader:require("src/server/Wallet")
		local Fields = loader:require("src/shared/Fields")
		local spent, wasFull, pouring = 0, true, nil
		local log = Bot.play(loader, 20, {
			seed = seed * 97,
			hesitation = profile.hesitation,
			lost = profile.lost,
			monsters = "none",
			fields = { Fields.find(fieldId) },
			gear = { brush = brush, notch = notch, pot = pot, page = page, team = table.move(TEAM, 1, size, 1, {}) },
			onStep = function(_, player, mode, dt)
				local wallet = player.wallet
				if mode == "paint" then
					if wasFull and wallet.Ink < 1 then
						wasFull, spent = false, 0
					end
					spent += dt
					painted += dt
				elseif mode == "return" and not wasFull then
					if wallet.Ink >= Wallet.capacity(wallet) * 0.98 then
						table.insert(fills, spent)
						worst = math.min(worst, spent)
					end
					wasFull = true
				end
				if wallet.pourRate and wallet.Ink > 0 then
					pouring = (pouring or 0) + dt
				elseif pouring then
					table.insert(pours, pouring)
					pouring = nil
				end
			end,
		})
		inks += log.total
		for source in sources do
			sources[source] += log.stats.ink[source]
		end
	end
	local parts = {}
	for source, value in sources do
		table.insert(parts, `{source} {math.round(value / inks * 100)} %`)
	end
	local half, pour = middle(fills), middle(pours)
	print(
		string.format(
			"%-10s %7d encre/min ; pots pleins en %s s (%s à %s, %d fois) ; versés en %s s ; %s",
			name,
			inks / painted * 60,
			if half then string.format("%d", half) else "plus de 1200",
			if half then string.format("%d", worst) else "-",
			if half then string.format("%d", fills[#fills]) else "-",
			#fills,
			if pour then string.format("%.1f", pour) else "-",
			table.concat(parts, ", ")
		)
	)
end

-- Cette méthode permet de mesurer tout ce que rapporte une page à la minute, équipement fixe, à un joueur qui ne quitte cette page que pour verser.
local function measureIncome(profile, name: string, number: number, fieldId: string, seeds: number)
	local total, ink, minutes, onPage = 0, 0, 15, 0
	for _, stage in STAGES do
		for seed = 1, if stage[1] == name then seeds else 0 do
			local _, brush, notch, pot, _, size = table.unpack(stage)
			local log = Bot.play(newGame(), minutes, {
				seed = seed * 97,
				hesitation = profile.hesitation,
				lost = profile.lost,
				stand = fieldId,
				given = { "bus" },
				gear = {
					brush = brush,
					notch = notch,
					pot = pot,
					page = number,
					team = table.move(TEAM, 1, size, 1, {}),
				},
			})
			total += log.income
			ink += log.total
			onPage += log.fields[fieldId] or 0
		end
	end
	local all = seeds * minutes
	print(
		string.format(
			"%-9s %-10s page %2d : %6d pièces/min tout compris, dont encre %6d ; sur la page %d %% du temps",
			name,
			fieldId,
			number,
			total / all,
			ink / all,
			onPage / all / 60 * 100
		)
	)
end

-- Cette méthode permet de jouer une partie entière et d'en garder ce que `bilan` résume : achats, portes, gains, attentes.
local function play(profile, seed: number, minutes: number, noQuests: boolean, explores: boolean)
	local loader, Balance = newGame()
	local coins = { quest = 0, turn = 0, all = 0 }
	local found, news, had = {}, {}, 0
	local moneyAt, questAt = {}, {}
	local log = Bot.play(loader, minutes, {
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
	-- La plus longue attente de chaque heure, comptée dans l'heure où elle finit
	local waits, last = {}, 0
	table.insert(news, minutes * 60)
	for _, at in news do
		local hour = math.min(math.ceil(at / 3600), math.ceil(minutes / 60))
		waits[hour] = math.max(waits[hour] or 0, (at - last) / 60)
		last = at
	end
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
	return {
		seed = seed,
		minutes = minutes,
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
	print(`{count} parties de {games[1].minutes} min`)
	for _, zone in { "docks", "fair", "hill", "deep" } do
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
	for _, kind in { "brush", "pot", "shoes" } do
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
	for half = 1, games[1].minutes // 30 do
		local money = middle(gather(function(game)
			return game.moneyAt[half]
		end))
		local quests = middle(gather(function(game)
			return game.moneyAt[half] and game.questAt[half] / game.moneyAt[half] * 100
		end))
		if money then
			print(string.format("  à %3d min : %8d pièces gagnées, dont quêtes %d %%", half * 30, money, quests))
		end
	end
	for hour = 1, #games[1].waits do
		print(`  plus longue attente, heure {hour} : {show(
			gather(function(game)
				return game.waits[hour]
			end),
			count
		)}`)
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
		)} retours, ` .. `{math.round(half("ink"))} d'encre`
	)
end

local args = process.args
if args[1] == "bilan" then
	report(table.move(args, 2, #args, 1, {}) :: any)
elseif args[1] == "pots" then
	for index = 5, #args do
		addSet(args[index])
	end
	for _, stage in STAGES do
		if args[3] == "tout" or table.find(string.split(args[3], ","), stage[1] :: string) then
			measurePots(PROFILES[args[2]], stage, tonumber(args[4]) :: number)
		end
	end
elseif args[1] == "pages" then
	for index = 6, #args do
		addSet(args[index])
	end
	for _, stage in STAGES do
		for _, id in if stage[1] == args[3] then string.split(args[4], ",") else {} do
			local own = table.clone(stage) :: any
			own[1], own[7] = id, id
			measurePots(PROFILES[args[2]], own, tonumber(args[5]) :: number)
		end
	end
elseif args[1] == "revenu" then
	for index = 6, #args do
		addSet(args[index])
	end
	local stage, number = string.match(args[3], "^(%w+):(%d+)$")
	for _, id in string.split(args[4], ",") do
		measureIncome(PROFILES[args[2]], stage :: string, tonumber(number) :: number, id, tonumber(args[5]) :: number)
	end
elseif args[1] == "partie" then
	local noQuests, explores, lines = false, false, {}
	for index = 7, #args do
		if args[index] == "sans" then
			noQuests = true
		elseif args[index] == "explore" then
			explores = true
		else
			addSet(args[index])
		end
	end
	for seed = tonumber(args[3]) :: number, tonumber(args[4]) :: number do
		local game = play(PROFILES[args[2]], seed, tonumber(args[5]) :: number, noQuests, explores)
		table.insert(lines, serde.encode("json", game))
		fs.writeFile(args[6], table.concat(lines, "\n"))
	end
else
	error("pots, partie ou bilan : voir l'en-tête")
end
