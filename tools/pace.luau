-- Mesure du rythme avec un joueur simulé, depuis la racine : `lune run tools/pace.luau <scénario> [minutes]`.
-- Un scénario par processus, pour pouvoir les lancer en parallèle. Affiche le premier retour, chaque achat et la part
-- de l'encre qui vient de la troupe.
local process = require("@lune/process")

local Bot = require("../tests/lib/Bot")
local Loader = require("../tests/lib/Loader")

local SCENARIOS = {
	active = { label = "actif, sans temps mort", options = { seed = 1 } },
	hesitant = { label = "actif, 4 s d'hésitation à chaque étape", options = { seed = 2, hesitation = 4 } },
	nobubbles = { label = "actif, ignore les bulles", options = { seed = 3, chaseBubbles = false } },
	maxed = { label = "tout l'équipement, actif, sans trajets", options = { seed = 4, maxed = true } },
	idlestart = {
		label = "équipement de départ, immobile sans peindre",
		options = { seed = 6, idle = true, drain = true },
	},
	idle = { label = "tout l'équipement, immobile sans peindre", options = { seed = 5, maxed = true, idle = true } },
}

local scenario = SCENARIOS[process.args[1]]
if not scenario then
	print("Scénarios : active, hesitant, nobubbles, maxed, idle, idlestart")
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
		"encre %d (%.0f/min) : pinceau %d, gribouillis %d, splash %d, soit %.0f %% par la troupe ; %d fleurs, %d payées double",
		log.total,
		log.total / minutes,
		stats.ink.brush,
		stats.ink.scribble,
		stats.ink.splash,
		log.troopShare * 100,
		stats.pops,
		stats.doubles
	)
)
for _, purchase in log.purchases do
	table.insert(lines, string.format("  %4d s  %s", purchase.at, purchase.name))
end
print(table.concat(lines, "\n"))
