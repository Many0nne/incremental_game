-- Quand s'ouvrent les portes, joueur moyen simulé (tests/lib/Bot) : au milieu, au plus tôt et au plus tard. Depuis la racine :
--   lune run tools/portes.luau [parties] [minutes] [portes=3,6,10] [doublons=4] [offertes=30,45] [main=10] [balade=1] [fond=1]
-- `fond` : The Deep End s'ouvre à 14 ; `portes` : gribouillis demandés par les quais, la fête et la colline ; `doublons` : la boulette qui suit tant de doublons donne un nouveau
-- (0 : pas de garantie) ; `offertes` : minutes de boulettes offertes en plus de celles du jeu ; `main` : Balance.page.handSeconds ; `balade` : il
-- cherche les trombones, voit Smudge et fait toutes les quêtes, et on suit ses calques (sinon il les ignore). Sans
-- réglage : ceux du jeu. Au plus 6 processus (JOBS).
local process = require("@lune/process")

local Bot = require("../tests/lib/Bot")
local Deep = require("../tests/lib/Deep")
local Jobs = require("./lib/Jobs")
local Loader = require("../tests/lib/Loader")

local DOORS = { "docks", "fair", "hill", "deep" }
local MOST = 18

-- Cette méthode permet de lire une liste de nombres : « 3,6,10 ».
local function numbers(text: string): { number }
	local list = {}
	for word in string.gmatch(text, "%d+") do
		table.insert(list, tonumber(word) :: number)
	end
	return list
end

Jobs.reply(function(job)
	local found, spent = {}, 0
	-- Ce qu'il a en arrivant dans chaque zone : cases, pinceau, crans, pots
	local gears = {}
	-- À une heure : gains en tout (encre, quêtes, balade, monstres), les trois premiers à part, cases, trouvés, quêtes ; et l'heure de chaque calque fini
	local hour, traced = nil, {}
	-- Par heure de jeu : trombones trouvés, et commandes rendues
	local clips, orders = {}, {}
	-- Pièces reçues : quêtes, puis cachettes et devinettes
	local paid, strolled = 0, 0
	-- Sans trou : une liste trouée ne se relit pas entre processus
	for index = 1, math.ceil(job.minutes / 60) do
		clips[index], orders[index] = 0, 0
	end
	local log = Bot.play((if job.hasDeep then Deep else Loader).new(), job.minutes, {
		seed = job.seed * 97,
		hesitation = 3,
		lost = 0.7,
		collect = true,
		gifts = job.gifts,
		explores = job.explores,
		tune = function(loader)
			local Sim = loader:require("src/server/Sim")
			local emit = Sim.emit
			Sim.emit = function(sim, event)
				emit(sim, event)
				local now = math.min(sim.now // 3600 + 1, #clips)
				if event.type == "quest" then
					paid += event.coins
				elseif event.type == "clip" or event.type == "order" then
					strolled += event.coins or 0
				end
				if event.type == "traced" then
					table.insert(traced, sim.now / 60)
				elseif event.type == "clip" then
					clips[now] += 1
				elseif event.type == "order" then
					orders[now] += 1
				end
			end
			local Zones = loader:require("src/shared/Zones")
			for index, id in if job.doors then DOORS else {} do
				Zones.BY_ID[id].need = job.doors[index] or Zones.BY_ID[id].need
			end
			for _, quest in if job.doors then loader:require("src/shared/QuestList") else {} do
				if quest.goal.stat == "found" then
					quest.goal.count = job.doors[if quest.npc == "pigeon" then 1 else 3]
				end
			end
			if job.hand then
				loader:require("src/shared/Balance").page.handSeconds = job.hand
			end
			if job.doubles then
				loader:require("src/shared/Balance").boulettes.newAfter = if job.doubles == 0 then 1e9 else job.doubles
			end
		end,
		onStep = function(sim, player)
			if sim.now >= 3600 and not hour then
				local ink = player.stats.ink
				local laid = ink.brush + ink.scribble + ink.rain + ink.move
				hour = {
					(laid + paid + strolled + player.stats.monsters.coins) / 1000,
					laid / 1000,
					paid / 1000,
					strolled / 1000,
					player.wallet.Slots,
					player.found,
					#player.stats.quests,
				}
			end
			for index, id in DOORS do
				if player.zones[id] and not gears[index] then
					local wallet = player.wallet
					gears[index] = { wallet.Slots, wallet.BrushTier, wallet.BrushNotch, wallet.PotTier }
				end
			end
			for count = #found + 1, player.found do
				found[count] = sim.now / 60
			end
		end,
	})
	local doors = {}
	for index, id in DOORS do
		doors[index] = (log.zones[id] or 1e9) / 60
	end
	for _, ball in log.boulettes do
		spent += if ball.isGift then 0 else 1
	end
	local roller = 1e9
	for _, item in log.purchases do
		roller = if item.name == "Paint Roller" then item.at / 60 else roller
	end
	local quests = {}
	for _, quest in log.stats.quests do
		quests[quest.id] = quest.at / 60
	end
	return {
		doors = doors,
		hour = hour,
		traced = traced,
		clips = clips,
		orders = orders,
		quests = quests,
		found = found,
		gears = gears,
		roller = roller,
		bought = spent,
		given = #log.boulettes - spent,
		ink = log.total / job.minutes,
	}
end)

local words, sets = {}, {}
for _, word in process.args do
	local name, value = string.match(word, "^(%a+)=(.*)$")
	if name then
		sets[name] = numbers(value)
	else
		table.insert(words, tonumber(word) :: number)
	end
end
local games, minutes = words[1] or 12, words[2] or 90
local jobs = {}
for seed = 1, games do
	table.insert(jobs, {
		seed = seed,
		minutes = minutes,
		doors = sets.portes,
		doubles = if sets.doublons then sets.doublons[1] else nil,
		gifts = sets.offertes,
		hand = if sets.main then sets.main[1] else nil,
		explores = sets.balade ~= nil,
		hasDeep = sets.fond ~= nil,
	})
end
local rows = Jobs.playAll("tools/portes.luau", jobs)

-- Cette méthode permet d'écrire le milieu et l'étendue d'une valeur sur toutes les parties ; un tiret : jamais, dans le temps joué.
local function spread(read: (any) -> number): string
	local list = {}
	for _, row in rows do
		table.insert(list, read(row))
	end
	table.sort(list)
	local cells = {}
	for _, at in { math.ceil(#list / 2), 1, math.ceil(#list * 0.9), #list } do
		table.insert(cells, if list[at] > minutes then "   -" else string.format("%4.0f", list[at]))
	end
	return `{cells[1]} (de {cells[2]} à {cells[4]} ; 9 fois sur 10 avant {cells[3]})`
end

print(`{games} parties de {minutes} min : minute au milieu (au plus tôt, au plus tard)`)
for index, id in DOORS do
	local gear = {}
	for at = 1, 4 do
		local list = {}
		for _, row in rows do
			table.insert(list, if row.gears[index] then row.gears[index][at] else 0)
		end
		gear[at] = Jobs.median(list)
	end
	local line = "  porte %-6s %s ; en arrivant : %d cases, pinceau %d + %d crans, pots %d"
	print(string.format(
		line,
		id,
		spread(function(row)
			return row.doors[index]
		end),
		gear[1],
		gear[2],
		gear[3],
		gear[4]
	))
end
print("  Rouleau      " .. spread(function(row)
	return row.roller
end))
for count = 2, MOST do
	print(string.format(
		"  %2d trouvés   %s",
		count,
		spread(function(row)
			return row.found[count] or 1e9
		end)
	))
end
print("  boulettes achetées " .. spread(function(row)
	return row.bought
end) .. ", offertes " .. spread(function(row)
	return row.given
end))
local inks = {}
for _, row in rows do
	table.insert(inks, row.ink)
end
print(string.format("  encre par minute %.0f ± %.0f", Jobs.mean(inks)))

-- Cette méthode permet d'écrire le milieu d'une valeur, et où tombent huit parties sur dix ; une partie où elle n'arrive pas compte comme la plus tardive.
local function middle(read: (any) -> number?): string
	local list = {}
	for _, row in rows do
		table.insert(list, read(row) or 1e9)
	end
	table.sort(list)
	local cells = {}
	for _, at in { 0.5, 0.1, 0.9 } do
		local value = list[math.max(math.ceil(#list * at), 1)]
		table.insert(cells, if value >= 1e9 then "-" else string.format("%.0f", value))
	end
	return `{cells[1]} ({cells[2]} à {cells[3]})`
end

if minutes >= 60 then
	for index, name in { "gains (k)", "encre (k)", "de quêtes (k)", "de balade (k)", "cases", "trouvés", "quêtes" } do
		print(string.format(
			"  à 60 min, %-14s %s",
			name,
			middle(function(row)
				return row.hour[index]
			end)
		))
	end
end
local onTime = 0
for _, row in rows do
	onTime += if row.doors[3] >= 30 and row.doors[3] <= 65 then 1 else 0
end
print(`  colline entre 30 et 65 min : {onTime} parties sur {games}`)
if sets.balade then
	for index = 1, minutes // 60 do
		print(string.format(
			"  heure %d : trombones %s, commandes %s",
			index,
			middle(function(row)
				return row.clips[index] or 0
			end),
			middle(function(row)
				return row.orders[index] or 0
			end)
		))
	end
	for count = 1, 6 do
		print(`  calque n° {count} : {middle(function(row)
			return row.traced[count]
		end)}`)
	end
end
do
	local list = {}
	for _, quest in Loader.new():require("src/shared/QuestList") do
		local times, id = {}, quest.id
		for _, row in rows do
			table.insert(times, row.quests[id] or 1e9)
		end
		table.insert(list, { id = id, at = Jobs.median(times) })
	end
	table.sort(list, function(a, b)
		return a.at < b.at
	end)
	for _, entry in list do
		-- Jamais rendue à la moitié des parties : elle n'est pas de ce joueur
		if entry.at >= 1e9 then
			continue
		end
		local done = 0
		for _, row in rows do
			done += if row.quests[entry.id] then 1 else 0
		end
		print(string.format(
			"  %-16s %s ; rendue dans %d parties",
			entry.id,
			middle(function(row)
				return row.quests[entry.id]
			end),
			done
		))
	end
	-- Toutes sauf celles que ce joueur ne fait jamais (sketPipe)
	print("  dernière quête rendue : " .. middle(function(row)
		local last = 0
		for _, at in row.quests do
			last = math.max(last, at)
		end
		return last
	end))
end
