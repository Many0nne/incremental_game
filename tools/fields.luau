-- Mesures d'un monde à plusieurs pages, sur le monde d'essai de tests/lib/TrialWorld : `lune run tools/fields.luau <mesure>`.
--   blank [page]  temps sans rien à peindre à portée (Sim:measureBlank), 9 parties de 10 min, équipe de départ puis équipe forte
--   game [page…]  la même chose sur les pages du jeu (shared/Fields), 5 parties de 6 min ; une ou deux pages par processus, en parallèle.
--                 Et ce qu'on y voit : part des dessins à effet, des dessins propres au lieu, de chaque couleur, et part du temps où un gribouillis
--                 de chaque couleur a du travail à lui à portée
--   cost          durée d'un pas de simulation avec 6 joueurs : chacun sur sa première page, puis sur 6 pages différentes
--   send          ouverture d'avance des pages (envoi, durée des pas), puis taille de l'envoi et durée du pas quand un joueur change de page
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

-- Un relevé de la page tous les tant de pas
local SAMPLE = 15

-- Cette méthode permet de préparer le relevé de ce que montre une page ; `look` se branche sur `onStep` du joueur simulé.
local function newMix()
	local mix = { drawn = 0, effects = 0, own = 0, inks = { 0, 0, 0 }, work = { 0, 0, 0 }, samples = 0, steps = 0 }
	function mix.watch(loader)
		local Drawings = loader:require("src/shared/Drawings")
		local town = loader:require("src/shared/Fields").LIST[1].kinds
		local leash = loader:require("src/shared/Balance").scribble.leash
		local Page = loader:require("src/server/Page")
		return function(_, player)
			mix.steps += 1
			if mix.steps % SAMPLE ~= 0 or player.page.turnAt then
				return
			end
			mix.samples += 1
			local near = {}
			for index, item in player.page.items do
				if Page.isAlive(item) then
					local ink = Page.inkOf(item) :: number
					near[ink] = near[ink] or Page.distance(item, player.x, player.z) <= leash
					if index <= player.page.slots then
						mix.drawn += 1
						mix.inks[ink] += 1
						mix.effects += if Drawings.KINDS[item.kind].effect then 1 else 0
						mix.own += if town and not table.find(town, item.kind) then 1 else 0
					end
				end
			end
			for ink = 1, 3 do
				mix.work[ink] += if near[ink] then 1 else 0
			end
		end
	end
	return mix
end

-- Cette méthode permet de mesurer les temps morts d'un joueur simulé qui ne quitte pas une page ; `list` donne les pages d'un chargeur, `wanted`
-- les noms de celles à mesurer (aucun : toutes).
local function blank(list: (any) -> { any }, wanted: { string }, seeds: number, minutes: number)
	for at, field in list(Loader.new()) do
		for _, player in if #wanted == 0 or table.find(wanted, field.id) then GEARS else {} do
			local onPage, empty, turning, longest, pops, income = 0, 0, 0, 0, 0, 0
			local mix = newMix()
			for seed = 1, seeds do
				local loader = Loader.new()
				local own = list(loader)[at]
				local options: any =
					{ seed = seed * 97, drain = true, gear = player.gear, fields = { own }, hesitation = 0.5 }
				options.onStep = mix.watch(loader)
				local stats = Bot.play(loader, minutes, options).stats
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
			local all = mix.drawn / 100
			print(
				string.format(
					"%-10s %-11s effets %4.1f %%, dessins du lieu %4.1f %% | rouge %2.0f, bleu %2.0f, jaune %2.0f %% | du travail : rouges %3.0f, bleus %3.0f, jaunes %3.0f %% du temps",
					"",
					"",
					mix.effects / all,
					mix.own / all,
					mix.inks[1] / all,
					mix.inks[2] / all,
					mix.inks[3] / all,
					mix.work[1] / mix.samples * 100,
					mix.work[2] / mix.samples * 100,
					mix.work[3] / mix.samples * 100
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

-- Cette méthode permet de peser ce que le serveur enverrait maintenant à un joueur : ses pages, puis les événements.
local function flush(sim, player): (number, number)
	local drawings, bytes = 0, weigh(sim:drainEvents())
	for _, page in player.pages do
		local list = page:drainChanges()
		drawings += #list
		bytes += if #list > 0 then weigh(list) else 0
	end
	return drawings, bytes / 1000
end

-- Cette méthode permet de peser et chronométrer l'ouverture d'avance du monde d'essai à l'arrivée d'un joueur, puis chaque changement de page.
local function send()
	local loader = Loader.new()
	local Sim = loader:require("src/server/Sim")
	local fields = TrialWorld.fields(loader)
	local sim = Sim.new(function()
		return 0.37
	end, fields)
	local player = sim:addPlayer(1)
	player.welcome = nil
	flush(sim, player)
	local steps, worst, drawings, size, most = 0, 0, 0, 0, 0
	repeat
		local start = os.clock()
		sim:step(1 / 30)
		steps += 1
		worst = math.max(worst, os.clock() - start)
		local count, bytes = flush(sim, player)
		drawings, size, most = drawings + count, size + bytes, math.max(most, bytes)
	until player.isWorldOpen
	print(
		string.format(
			"ouverture de %d pages : %d pas, le pire %.1f ms ; %d dessins, environ %.1f ko, %.1f ko au plus d'un coup",
			#fields - 1,
			steps,
			worst * 1000,
			drawings,
			size,
			most
		)
	)
	for _, field in { fields[2], fields[4], fields[1], fields[2], fields[4], fields[1] } do
		player.x, player.z = field.x, field.z
		local start = os.clock()
		sim:step(1 / 30)
		local elapsed = (os.clock() - start) * 1000
		local count, bytes = flush(sim, player)
		print(string.format("%-6s %2d dessins, environ %.2f ko, pas de %.2f ms", field.id, count, bytes, elapsed))
		for _ = 1, 30 * 20 do
			sim:step(1 / 30)
		end
		flush(sim, player)
	end
end

local wanted = process.args[1]
if wanted == "blank" then
	blank(TrialWorld.fields, { process.args[2] }, 9, 10)
elseif wanted == "game" then
	blank(function(loader)
		return loader:require("src/shared/Fields").LIST
	end, table.move(process.args, 2, #process.args, 1, {}), 5, 6)
elseif wanted == "cost" then
	cost(false)
	cost(true)
elseif wanted == "costfirst" then
	-- Seule mesure qui tourne aussi sur le code d'avant les pages multiples
	cost(false)
elseif wanted == "send" then
	send()
else
	print("Mesures : blank [page], game [page…], cost, costfirst, send")
end
