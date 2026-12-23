-- D'où viennent les moments sans rien à peindre, joueur simulé : `lune run tools/blank.luau <average|hesitant|maxed> <première
-- graine> <parties>`. Une ligne par cause : secondes, puis plus long passage ; une ligne `partie` : encre par minute, secondes par page (six premières) ;
-- une ligne `long` par passage de plus de 3 s. Lancer plusieurs plages de graines en parallèle.
local process = require("@lune/process")

local Bot = require("../tests/lib/Bot")
local Loader = require("../tests/lib/Loader")

local PLAYERS = {
	average = { hesitation = 3, lost = 0.7, walkSpeed = 16 },
	hesitant = { hesitation = 4 },
	maxed = { maxed = true },
}
local MINUTES = 15
-- Le crayon trace encore les petits dessins d'une page neuve
local ARRIVAL = 1.5

local name = process.args[1] or "average"
local first, games = tonumber(process.args[2]) or 1, tonumber(process.args[3]) or 6

local seconds, longest = {}, {}
local onPage, zonesDone, overBig = 0, 0, 0

for seed = first, first + games - 1 do
	local loader = Loader.new()
	local Balance = loader:require("src/shared/Balance")
	local Drawings = loader:require("src/shared/Drawings")
	local Layout = loader:require("src/shared/Layout")
	local number, arrivedAt, runs = 1, 0, {}
	local run, context = 0, ""

	-- Cette méthode permet de clore un passage sans rien à peindre, page qui tourne exclue, et de citer les plus longs.
	local function close()
		if run > 3 then
			print(string.format("long|%.1f s|%s", run, context))
		end
		run = 0
	end

	-- Cette méthode permet de nommer la cause d'un instant sans rien à peindre, d'après ce que fait le joueur et où il est.
	local function causeOf(sim, player, mode: string): string
		if player.page.turnAt then
			return "page qui tourne"
		elseif sim.now - arrivedAt < ARRIVAL then
			return "page qui arrive"
		elseif mode ~= "paint" then
			return "trajet (atelier, décor, quête)"
		elseif
			math.abs(player.x - Layout.BIG.x) < Drawings.BIG_SIZE.x / 2
			and math.abs(player.z - Layout.BIG.z) < Drawings.BIG_SIZE.z / 2
		then
			return "sur le grand dessin"
		elseif not Layout.onPage(player.x, player.z, -Balance.page.handyDistance) then
			return "bord de page"
		end
		return "coin vidé"
	end

	local options = table.clone(PLAYERS[name])
	options.seed = seed * 97
	-- Cette méthode permet de classer chaque pas de la partie, avec la même définition que Sim:measureBlank.
	options.onStep = function(sim, player, mode: string, dt: number)
		if player.page.number ~= number then
			number, arrivedAt = player.page.number, sim.now
		end
		if not player.stats.startedAt or not Layout.onPage(player.x, player.z) then
			table.clear(runs)
			close()
			return
		end
		onPage += dt
		if #player.page:near(player.x, player.z, Balance.page.handyDistance) > 0 then
			table.clear(runs)
			close()
			return
		end
		local cause = causeOf(sim, player, mode)
		seconds[cause] = (seconds[cause] or 0) + dt
		runs[cause] = (runs[cause] or 0) + dt
		longest[cause] = math.max(longest[cause] or 0, runs[cause])
		if cause ~= "page qui tourne" then
			if run == 0 then
				context = string.format(
					"%s, graine %d, %.0f s, en (%.0f, %.0f), page %d (%s), %d zones finies",
					cause,
					seed,
					sim.now,
					player.x,
					player.z,
					number,
					player.page.big,
					player.page.zonesDone
				)
			end
			run += dt
		end
		if cause == "sur le grand dessin" then
			overBig += dt
			zonesDone += player.page.zonesDone * dt
		end
	end
	local log = Bot.play(loader, MINUTES, options)
	local turns = log.stats.pageTurns
	local count = math.min(#turns, 6)
	print(string.format("partie|%.1f|%.1f", log.total / MINUTES, if count > 0 then turns[count] / count else 0))
end

print(string.format("total|%.1f|0", onPage))
print(string.format("zones|%.1f|%.1f", zonesDone, overBig))
for cause, value in seconds do
	print(string.format("%s|%.1f|%.1f", cause, value, longest[cause]))
end
