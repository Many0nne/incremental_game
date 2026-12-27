-- Ce que rapporte vraiment chaque article de la boutique en Robux (shared/Premium), avec le bon joueur simulé. Depuis la racine :
--   lune run tools/boutique.luau revenu [graines]     pièces par minute à équipement égal, sans puis avec chaque article, à quatre moments du jeu
--   lune run tools/boutique.luau averse [graines] [secondes,…]   encre des deux minutes qui suivent l'achat, sans averse puis avec chaque durée (celle du jeu)
--   lune run tools/boutique.luau rythme [graines] [minutes]   parties entières : minute où s'ouvrent les portes, sans puis avec les passes
-- JOBS processus à la fois (6 par défaut). Les mêmes graines sans et avec : l'écart ne vient que de l'article.
local process = require("@lune/process")

local Bot = require("../tests/lib/Bot")
local Deep = require("../tests/lib/Deep")
local Gear = require("../tests/lib/Gear")
local Jobs = require("./lib/Jobs")

local GOOD = Gear.PROFILES.bon
local MINUTES = 12
-- Moments du jeu : palier de Gear, page, et son numéro
local MOMENTS = {
	{ stage = "large", field = "first", page = 4, name = "15 min" },
	{ stage = "rouleau", field = "bigtop", page = 2, name = "45 min" },
	{ stage = "colline", field = "hill", page = 2, name = "1 h 30" },
	{ stage = "fond", field = "reef", page = 2, name = "2 h" },
}
local ITEMS = { "pay", "party", "vat", "pour", "jars", "pour+jars" }
-- Il appuie sur POUR quand ses pots sont pleins à cette part
local POURS_AT = 0.85

-- Cette méthode permet de donner des articles (« pour+jars ») à tout joueur de la partie, sans fin : on mesure l'effet, pas sa durée.
local function equip(loader, items: string)
	local Purchases = loader:require("src/server/Purchases")
	local Sim = loader:require("src/server/Sim")
	local add = Sim.addPlayer
	Sim.addPlayer = function(sim, id)
		local player = add(sim, id)
		player.store.isHere, player.store.isAllowed = true, true
		for item in string.gmatch(items, "%a+") do
			if item == "pour" or item == "jars" then
				player.store.owned[item] = true
			elseif item ~= "none" then
				player.store.left[item] = 1e9
			end
		end
		Purchases.sync(player)
		return player
	end
	return Purchases
end

-- Cette méthode permet de préparer un joueur à l'équipement d'un moment, qui ne quitte sa page que pour verser.
local function options(moment, seed: number): any
	local stage = Gear.stage(moment.stage)
	return {
		seed = seed * 97,
		hesitation = GOOD.hesitation,
		lost = GOOD.lost,
		stand = moment.field,
		given = { "bus" },
		gear = {
			brush = stage.brush,
			notch = stage.notch,
			pot = stage.pot,
			page = moment.page,
			team = table.move(Gear.TEAM, 1, stage.size, 1, {}),
		},
	}
end

local PLAYS = {}

-- Cette méthode permet de mesurer les pièces par minute, moyenne sur le dernier tiers (Gear.meter) ; l'encre des pots compte pour ce qu'elle va rapporter.
function PLAYS.revenu(job)
	local loader = Deep.new()
	local Purchases = equip(loader, job.items)
	local Wallet = loader:require("src/server/Wallet")
	local own = options(MOMENTS[job.moment], job.seed)
	local sum, count = 0, 0
	own.onStep = function(sim, player)
		local wallet = player.wallet
		if job.items == "vat" and wallet.Ink >= Wallet.capacity(wallet) * POURS_AT and not player.store.isPouring then
			Purchases.pour(sim, 1)
		end
		if sim.now >= MINUTES * 40 then
			sum += (wallet.Coins + wallet.Ink * wallet.PayTimes) / sim.now * 60
			count += 1
		end
	end
	Bot.play(loader, MINUTES, own)
	return sum / count
end

-- Cette méthode permet de mesurer l'encre gagnée pendant les deux minutes qui suivent la quatrième, avec une averse de `seconds` à cet instant (0 : sans).
function PLAYS.averse(job)
	local loader = Deep.new()
	local Purchases = equip(loader, "none")
	local own = options(MOMENTS[job.moment], job.seed)
	local before, after, isDone = nil, 0, false
	if job.seconds > 0 then
		loader:require("src/shared/Premium").BY_ID.shower.seconds = job.seconds
	end
	own.onStep = function(sim, player)
		local ink = player.stats.ink
		local total = ink.brush + ink.scribble + ink.rain + ink.move + player.stats.lost
		-- Sur sa page : c'est là qu'un joueur s'en sert
		if not before and sim.now >= 240 and player.page:covers(player.x, player.z) and not player.page.turnAt then
			before = { total = total, at = sim.now }
			if job.seconds > 0 then
				Purchases.grant(sim, player, "shower")
			end
		elseif before and not isDone then
			after = total - before.total
			isDone = sim.now - before.at >= 120
		end
	end
	Bot.play(loader, 7, own)
	return after
end

-- Cette méthode permet de jouer une partie entière et de noter l'ouverture de chaque porte.
function PLAYS.rythme(job)
	local loader = Deep.new()
	local log = Bot.play(loader, job.minutes, {
		seed = job.seed * 97,
		hesitation = GOOD.hesitation,
		lost = GOOD.lost,
		collect = true,
		tune = function(own)
			equip(own, job.items)
		end,
	})
	return { docks = log.zones.docks or -1, fair = log.zones.fair or -1, hill = log.zones.hill or -1 }
end

Jobs.reply(function(job)
	return PLAYS[job.kind](job)
end)

local kind, seeds = process.args[1], tonumber(process.args[2])

if kind == "revenu" then
	local count = seeds or 6
	local jobs = {}
	for moment in MOMENTS do
		for _, items in { "none", table.unpack(ITEMS) } do
			for seed = 1, count do
				table.insert(jobs, { kind = kind, moment = moment, items = items, seed = seed })
			end
		end
	end
	local rows, at = Jobs.playAll("tools/boutique.luau", jobs), 0
	print(
		`pièces par minute, bon joueur, {count} parties de {MINUTES} min ; écart moyen à graine égale, et son erreur type`
	)
	for _, moment in MOMENTS do
		local base = table.move(rows, at + 1, at + count, 1, {})
		at += count
		print(string.format("%-7s sans rien     %6d", moment.name, (Jobs.mean(base))))
		for _, items in ITEMS do
			local own, gaps = table.move(rows, at + 1, at + count, 1, {}), {}
			at += count
			for seed, value in own do
				gaps[seed] = (value / base[seed] - 1) * 100
			end
			local gap, error = Jobs.mean(gaps)
			print(string.format("%-7s %-12s  %6d  %+5.0f %% ± %.0f", moment.name, items, (Jobs.mean(own)), gap, error))
		end
	end
elseif kind == "averse" then
	local count, plans = seeds or 12, { 0 }
	local usual = Deep.new():require("src/shared/Premium").BY_ID.shower.seconds
	for text in string.gmatch(process.args[3] or tostring(usual), "%d+") do
		table.insert(plans, tonumber(text) :: number)
	end
	local jobs = {}
	for moment in MOMENTS do
		for _, seconds in plans do
			for seed = 1, count do
				table.insert(jobs, { kind = kind, moment = moment, seconds = seconds, seed = seed })
			end
		end
	end
	local rows, at = Jobs.playAll("tools/boutique.luau", jobs), 0
	print(
		`encre gagnée en deux minutes (débordement compris), {count} parties ; écart à graine égale, et son erreur type`
	)
	for _, moment in MOMENTS do
		local base = table.move(rows, at + 1, at + count, 1, {})
		local plain = Jobs.mean(base)
		at += count
		print(string.format("%-7s sans      %6d", moment.name, plain))
		for index = 2, #plans do
			local gaps = {}
			for seed = 1, count do
				gaps[seed] = rows[at + seed] - base[seed]
			end
			at += count
			local gap, error = Jobs.mean(gaps)
			print(
				string.format(
					"%-7s %2d s      %+6d ± %d, soit %.1f min de jeu",
					moment.name,
					plans[index],
					gap,
					error,
					gap / plain * 2
				)
			)
		end
	end
elseif kind == "rythme" then
	local count, minutes = seeds or 6, tonumber(process.args[3]) or 75
	local plans, jobs = { "none", "pour", "jars", "pour+jars" }, {}
	for _, items in plans do
		for seed = 1, count do
			table.insert(jobs, { kind = kind, items = items, seed = seed, minutes = minutes })
		end
	end
	local rows = Jobs.playAll("tools/boutique.luau", jobs)
	print(`minute d'ouverture des portes à 4, 8 et 11, médiane de {count} parties de {minutes} min`)
	for rank, items in plans do
		local texts = {}
		for _, zone in { "docks", "fair", "hill" } do
			local list, missing = {}, 0
			for seed = 1, count do
				local value = rows[(rank - 1) * count + seed][zone]
				missing += if value < 0 then 1 else 0
				table.insert(list, if value < 0 then math.huge else value / 60)
			end
			table.insert(texts, string.format("%s %5.1f (%d jamais)", zone, Jobs.median(list), missing))
		end
		print(string.format("%-10s %s", items, table.concat(texts, " ; ")))
	end
else
	error("revenu, averse ou rythme : voir l'en-tête")
end
