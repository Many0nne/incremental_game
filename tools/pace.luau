-- Mesure du rythme avec un joueur simulé, depuis la racine : `lune run tools/pace.luau <scénario> [minutes]`.
-- Un scénario par processus, pour pouvoir les lancer en parallèle. Affiche le premier retour, chaque achat, chaque page
-- tournée, la part de l'encre qui vient de la troupe, et le temps passé sur la page sans rien à peindre à portée.
local process = require("@lune/process")

local Bot = require("../tests/lib/Bot")
local Loader = require("../tests/lib/Loader")

local SCENARIOS = {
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

local scenario = SCENARIOS[process.args[1]]
if not scenario then
	print("Scénarios : active, hesitant, finisher, maxed, idle, idlestart")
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
for _, purchase in log.purchases do
	table.insert(lines, string.format("  %4d s  %s", purchase.at, purchase.name))
end
print(table.concat(lines, "\n"))
