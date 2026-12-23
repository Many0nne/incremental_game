-- Mesures d'un monde à plusieurs pages, sur le monde d'essai de tests/lib/TrialWorld : `lune run tools/fields.luau <mesure>`.
--   blank [page]  temps sans rien à peindre à portée (Sim:measureBlank), 9 parties de 10 min, équipe de départ puis équipe forte
--   cost          durée d'un pas de simulation avec 6 joueurs : chacun sur sa première page, puis sur 6 pages différentes
--   send          taille estimée de l'envoi quand un joueur change de page
local process = require("@lune/process")

local Bot = require("../tests/lib/Bot")
local Loader = require("../tests/lib/Loader")
local TrialWorld = require("../tests/lib/TrialWorld")

local STRONG = { "blot", "zippy", "grumpf", "krok", "tako", "volt", "megalo" }
local GEARS = {
	{ name = "départ", gear = { pot = 1, brush = 1, notch = 0, page = 1, team = { "blot" } } },
	{ name = "forte", gear = { pot = 5, brush = 2, notch = 2, page = 1, team = STRONG } },
	{ name = "forte, 10e", gear = { pot = 5, brush = 2, notch = 2, page = 10, team = STRONG } },
}

-- Cette méthode permet de mesurer les temps morts d'un joueur simulé qui ne quitte pas une page.
local function blank(wanted: string?)
	for at, field in TrialWorld.fields(Loader.new()) do
		for _, player in if not wanted or wanted == field.id then GEARS else {} do
			local onPage, empty, turning, longest, pops, income = 0, 0, 0, 0, 0, 0
			for seed = 1, 9 do
				local loader = Loader.new()
				local own = TrialWorld.fields(loader)[at]
				local options =
					{ seed = seed * 97, drain = true, gear = player.gear, fields = { own }, hesitation = 0.5 }
				local stats = Bot.play(loader, 10, options).stats
				onPage += stats.onPage
				empty += stats.blank
				turning += stats.turning
				pops += stats.pops
				longest = math.max(longest, stats.blankLongest)
				income += stats.ink.brush + stats.ink.scribble + stats.ink.rain + stats.ink.move
			end
			print(
				string.format(
					"%-10s %-11s vide %5.2f %% (hors page qui tourne %5.2f %%), au plus %.1f s | %.0f dessins et %.0f encre par min",
					field.id,
					player.name,
					empty / onPage * 100,
					(empty - turning) / onPage * 100,
					longest,
					pops / onPage * 60,
					income / onPage * 60
				)
			)
		end
	end
end

-- Cette méthode permet de mesurer un pas de simulation : 6 joueurs, équipe forte, tournent en rond en peignant. `isSpread` : chacun sur
-- une page différente, après avoir visité les 6.
local function cost(isSpread: boolean)
	local loader = Loader.new()
	local Sim = loader:require("src/server/Sim")
	local fields = { { id = "first", x = 0, z = 0 } }
	if isSpread then
		local first = TrialWorld.fields(loader)[1]
		for index = 1, 6 do
			fields[index] = table.clone(first)
			fields[index].id, fields[index].x = "page" .. index, (index - 1) * 200
		end
	end
	local seed = 5
	local function random(): number
		seed = (seed * 1103515245 + 12345) % 2147483648
		return seed / 2147483648
	end
	local sim = if isSpread then Sim.new(random, fields) else Sim.new(random)
	for id = 1, 6 do
		local player = sim:addPlayer(id)
		player.welcome = nil
		player.wallet.BrushTier, player.wallet.Slots = 2, #STRONG
		for _, name in STRONG do
			player.collection.copies[name] = 1
		end
		player.collection.team = table.clone(STRONG)
		sim:syncTroop(player)
	end
	for _, field in fields do
		for _, player in sim.players do
			player.x, player.z = field.x, 20
		end
		sim:step(1 / 30)
	end
	local steps, times = 0, {}
	while steps < 30 * 240 do
		steps += 1
		for id, player in sim.players do
			local home = if isSpread then fields[id] else fields[1]
			local angle = steps / 120 + id
			player.x = home.x + math.cos(angle) * 50 * math.sin(angle * 0.37)
			player.z = home.z - 10 + math.sin(angle) * 38
			sim:stroke(id, player.x, player.z, 0, -1)
			player.wallet.Ink = 0
		end
		local start = os.clock()
		sim:step(1 / 30)
		table.insert(times, (os.clock() - start) * 1000)
		sim:drainEvents()
		for _, player in sim.players do
			player.page:drainChanges()
		end
	end
	table.sort(times)
	local sum = 0
	for _, value in times do
		sum += value
	end
	print(
		string.format(
			"%-26s moyenne %.3f ms, médiane %.3f, 99e centile %.3f, pire %.1f",
			if isSpread then "6 joueurs sur 6 pages" else "6 joueurs, chacun la 1re",
			sum / #times,
			times[#times // 2],
			times[#times * 99 // 100],
			times[#times]
		)
	)
end

-- Cette méthode permet d'estimer ce que pèse une valeur envoyée par un RemoteEvent : 9 octets par nombre, 2 de plus que sa longueur
-- pour un texte ou une table, 1 pour le reste.
local function weigh(value: any): number
	if type(value) == "number" then
		return 9
	elseif type(value) == "string" then
		return 2 + #value
	elseif type(value) ~= "table" then
		return 1
	end
	local sum = 2
	for _, child in value do
		sum += weigh(child)
	end
	return sum
end

-- Cette méthode permet de peser l'envoi complet d'une page, et de chronométrer sa première ouverture et un retour.
local function send()
	local loader = Loader.new()
	local Sim = loader:require("src/server/Sim")
	local fields = TrialWorld.fields(loader)
	local sim = Sim.new(function()
		return 0.37
	end, fields)
	local player = sim:addPlayer(1)
	player.welcome = nil
	for round = 1, 2 do
		for at, field in { fields[2], fields[4], fields[1] } do
			player.x, player.z = field.x, field.z
			player.page:drainChanges()
			local start = os.clock()
			sim:step(1 / 30)
			local elapsed = (os.clock() - start) * 1000
			local list = player.page:drainChanges()
			local isNew = round == 1 and at < 3
			print(
				string.format(
					"%-6s %-15s %2d dessins, environ %.1f ko, pas de %.1f ms",
					field.id,
					if isNew then "première visite" else "retour",
					#list,
					weigh(list) / 1000,
					elapsed
				)
			)
			for _ = 1, 30 * 20 do
				sim:step(1 / 30)
			end
		end
	end
end

local wanted = process.args[1]
if wanted == "blank" then
	blank(process.args[2])
elseif wanted == "cost" then
	cost(false)
	cost(true)
elseif wanted == "costfirst" then
	-- Seule mesure qui tourne aussi sur le code d'avant les pages multiples
	cost(false)
elseif wanted == "send" then
	send()
else
	print("Mesures : blank [page], cost, costfirst, send")
end
