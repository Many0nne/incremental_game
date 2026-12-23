-- Quand s'ouvrent les portes, joueur moyen simulé (tests/lib/Bot) : au milieu, au plus tôt et au plus tard. Depuis la racine :
--   lune run tools/portes.luau [parties] [minutes] [portes=3,6,10] [doublons=4] [offertes=30,45] [main=10]
-- `portes` : gribouillis demandés par les quais, la fête et la colline ; `doublons` : la boulette qui suit tant de doublons donne un nouveau
-- (0 : pas de garantie) ; `offertes` : minutes de boulettes offertes en plus de celles du jeu ; `main` : Balance.page.handSeconds. Sans
-- réglage : ceux du jeu. Au plus 6 processus (JOBS).
local process = require("@lune/process")

local Bot = require("../tests/lib/Bot")
local Jobs = require("./lib/Jobs")
local Loader = require("../tests/lib/Loader")

local DOORS = { "docks", "fair", "hill" }
local MOST = 14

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
	local log = Bot.play(Loader.new(), job.minutes, {
		seed = job.seed * 97,
		hesitation = 3,
		lost = 0.7,
		collect = true,
		gifts = job.gifts,
		tune = function(loader)
			local Zones = loader:require("src/shared/Zones")
			for index, id in if job.doors then DOORS else {} do
				Zones.BY_ID[id].need = job.doors[index]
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
	return {
		doors = doors,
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
