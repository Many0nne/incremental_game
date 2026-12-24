-- L'éternuement de la baleine (server/Sneeze), joueur simulé. Depuis la racine :
--   lune run tools/baleine.luau seule [parties]    troupe seule sur la langue pendant 10 min : doit rester à zéro
--   lune run tools/baleine.luau rythme [parties] [réglage=valeur …]   secondes de peinture sur la langue par éternuement, et sa part du revenu
--   lune run tools/baleine.luau partie [parties] [minutes]   parties entières, zone ouverte à 14 : portes, éternuements, Airbrush, quêtes de Bob
-- `rythme` : le joueur peint sur la langue, verse chez lui et revient, à trois moments ; un réglage s'essaie sans toucher au jeu : `coins=1500` change
-- Balance.sneeze.coins. Au plus 6 processus (JOBS).
local process = require("@lune/process")

local Bot = require("../tests/lib/Bot")
local Deep = require("../tests/lib/Deep")
local Jobs = require("./lib/Jobs")

-- Ce qu'il porte : en arrivant, à 2 h 30, puis avec l'Airbrush ; la troupe se remplit dans cet ordre
local STAGES: { [string]: any } = {
	arrivee = { brush = 3, notch = 1, pot = 6, size = 8 },
	["2h30"] = { brush = 3, notch = 4, pot = 8, size = 11 },
	airbrush = { brush = 4, notch = 2, pot = 8, size = 12 },
}
local ORDER = { "arrivee", "2h30", "airbrush" }
local CREW =
	{ "blot", "zippy", "grumpf", "plume", "krok", "kado", "tako", "radin", "plouf", "boucan", "meduz", "skwiz" }
local BOB = { "bobSneeze", "bobPunch", "bobPearls", "bobReef", "bobFly" }

-- Cette méthode permet de préparer une partie sur la langue seule ; le récif est là pour y retomber.
local function onTongue(job, options)
	local loader = Deep.new()
	local Balance, Fields = loader:require("src/shared/Balance"), loader:require("src/shared/Fields")
	for name, value in job.sets or {} do
		assert(Balance.sneeze[name], "réglage inconnu : " .. name)
		Balance.sneeze[name] = value
	end
	options.gear = table.clone(STAGES[job.stage])
	options.gear.team, options.gear.page = table.move(CREW, 1, options.gear.size, 1, {}), 1
	options.fields, options.seed = { Fields.find("tongue"), Fields.find("reef") }, job.seed * 97
	return loader, options
end

local PLAY: { [string]: (any) -> any } = {}

-- Cette méthode permet de laisser la troupe seule dix minutes sur la langue, le joueur les bras ballants : combien de dessins la chatouillent.
function PLAY.seule(job)
	-- Pots vidés sur place, et aucun monstre pour le mettre KO : la troupe ne s'arrête jamais
	local loader, options = onTongue(job, { idle = true, drain = true, monsters = "none" })
	local tickled = 0
	options.onStep = function(_, player)
		tickled = math.max(tickled, player.sneeze.count)
	end
	local log = Bot.play(loader, 10, options)
	return { count = log.stats.sneeze.count, tickled = tickled, pops = log.stats.pops }
end

-- Cette méthode permet de jouer 30 min sur la langue, trajets compris.
function PLAY.rythme(job)
	local loader, options = onTongue(job, { hesitation = 3, lost = 0.7, walkSpeed = 25 })
	-- Peinture sur la langue : là, le pinceau en main, ni en vol ni en route
	local painting, first = 0, nil
	options.onStep = function(_, player, mode, dt)
		first = first or if player.sneeze.hasSneezed then painting else nil
		local isThere = player.page.field.id == "tongue" and player.page:covers(player.x, player.z, 4)
		painting += if mode == "paint" and isThere then dt else 0
	end
	local log = Bot.play(loader, 30, options)
	local sneeze = log.stats.sneeze
	return {
		-- Le premier demande moins de dessins : à part
		first = first,
		every = (painting - (first or 0)) / math.max(sneeze.count - 1, 1),
		perMinute = sneeze.count / 30,
		loot = (sneeze.coins + sneeze.ink) / 30,
		income = log.income / 30,
		flown = sneeze.flown / math.max(sneeze.count, 1),
		kos = log.stats.monsters.kos / 3,
	}
end

-- Cette méthode permet de jouer une partie entière, du premier dessin à la fin de la soirée.
function PLAY.partie(job)
	local loader = Deep.new()
	local paid, before, atDeep = 0, nil, 0
	-- Cette méthode permet de compter tout ce qu'il a gagné : son encre, ses quêtes, ses monstres et la baleine.
	local function gained(player): number
		local stats = player.stats
		local ink = stats.ink
		return paid
			+ (ink.brush + ink.scribble + ink.rain + ink.move)
			+ (stats.monsters.coins + stats.monsters.ink)
			+ (stats.sneeze.coins + stats.sneeze.ink)
	end
	local tongue = 0
	local log = Bot.play(loader, job.minutes, {
		seed = job.seed * 97,
		hesitation = 3,
		lost = 0.7,
		collect = true,
		tune = function(own)
			local Sim = own:require("src/server/Sim")
			local emit = Sim.emit
			Sim.emit = function(sim, event)
				emit(sim, event)
				paid += if event.type == "quest" or event.type == "turn" then event.coins else 0
			end
		end,
		onStep = function(sim, player, mode, dt)
			if player.zones.deep and not before then
				before, atDeep = gained(player), sim.now
			end
			local isThere = player.page.field.id == "tongue" and player.page:covers(player.x, player.z, 4)
			tongue += if mode == "paint" and isThere then dt else 0
		end,
	})
	local minutes, sneeze = (job.minutes * 60 - atDeep) / 60, log.stats.sneeze
	local row: any = { found = log.found, sneezes = sneeze.count, flown = sneeze.flown, kos = log.stats.monsters.kos }
	for _, id in { "docks", "fair", "hill", "deep" } do
		row[id] = (log.zones[id] or 1e9) / 60
	end
	for _, item in log.purchases do
		row.airbrush = if item.name == "Airbrush" then item.at / 60 else row.airbrush
	end
	for _, quest in log.stats.quests do
		row[quest.id] = quest.at / 60
	end
	if before then
		local all = gained(log.player) - before
		row.tongue = tongue
		row.every = tongue / math.max(sneeze.count, 1)
		row.share = (sneeze.coins + sneeze.ink) / all * 100
		row.income = all / minutes
	end
	return row
end

Jobs.reply(function(job)
	return PLAY[job.kind](job)
end)

local kind, words, sets = process.args[1] or "", {}, {}
for index = 2, #process.args do
	local name, value = string.match(process.args[index], "^(%a+)=([%d%.]+)$")
	if name then
		sets[name] = tonumber(value)
	else
		table.insert(words, tonumber(process.args[index]) :: number)
	end
end
if not PLAY[kind] then
	print("Mesures : seule [parties], rythme [parties] [réglage=valeur …], partie [parties] [minutes]")
	process.exit(1)
end
local games, minutes = words[1] or 6, words[2] or 150
local jobs = {}
for _, stage in if kind == "partie" then { "" } else ORDER do
	for seed = 1, games do
		table.insert(jobs, { kind = kind, stage = stage, seed = seed, minutes = minutes, sets = sets })
	end
end
local rows, failures = Jobs.playAll("tools/baleine.luau", jobs), 0

-- Cette méthode permet de lire un champ de plusieurs relevés ; ceux qui ne l'ont pas sont laissés de côté.
local function pick(list, name: string): { number }
	local values = {}
	for _, row in list do
		table.insert(values, row[name])
	end
	return values
end

if kind == "partie" then
	print(
		`{games} parties de {minutes} min, The Deep End ouverte à {Deep.NEED} : au milieu (au plus tôt, au plus tard)`
	)
	local names = { "docks", "fair", "hill", "deep", "airbrush", table.unpack(BOB) }
	for _, name in { "found", "sneezes", "flown", "kos", "every", "share", "income" } do
		table.insert(names, name)
	end
	for _, name in names do
		local list = pick(rows, name)
		table.sort(list)
		if #list > 0 then
			local line = "  %-10s %7.1f (%.1f à %.1f), dans %d parties"
			print(string.format(line, name, Jobs.median(list), list[1], list[#list], #list))
		end
	end
	-- Toutes parties réunies : une partie où la zone s'ouvre tard compte moins
	local seconds, times = 0, 0
	for _, row in rows do
		seconds, times = seconds + (row.tongue or 0), times + row.sneezes
	end
	print(
		string.format(
			"  en tout, un éternuement toutes les %.0f s de peinture sur la langue (%d)",
			seconds / times,
			times
		)
	)
	process.exit(0)
end
for index, stage in ORDER do
	local list = table.move(rows, (index - 1) * games + 1, index * games, 1, {})
	if kind == "seule" then
		local count, tickled = 0, 0
		for _, row in list do
			count, tickled = count + row.count, math.max(tickled, row.tickled)
		end
		failures += count + tickled
		local pops = Jobs.mean(pick(list, "pops"))
		print(
			string.format(
				"%-9s %d éternuement(s), %d dessin(s) comptés, pour %.0f finis",
				stage,
				count,
				tickled,
				pops
			)
		)
	else
		local every, error = Jobs.mean(pick(list, "every"))
		local firsts = pick(list, "first")
		table.sort(firsts)
		local loot, income = Jobs.mean(pick(list, "loot")), Jobs.mean(pick(list, "income"))
		print(
			string.format(
				"%-9s le premier après %3.0f s (%.0f à %.0f), puis un toutes les %3.0f ± %.0f s de peinture (%.2f/min en tout) ; butin %4.0f sur %5.0f par min, soit %4.1f %% ; vols %3.0f %% ; KO %.2f/10 min",
				stage,
				Jobs.median(firsts),
				firsts[1],
				firsts[#firsts],
				every,
				error,
				(Jobs.mean(pick(list, "perMinute"))),
				loot,
				income,
				loot / income * 100,
				(Jobs.mean(pick(list, "flown"))) * 100,
				(Jobs.mean(pick(list, "kos")))
			)
		)
	end
end
process.exit(if failures > 0 then 1 else 0)
