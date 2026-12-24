-- Rythme du monde ouvert, joueur moyen simulé (tests/lib/Bot), depuis la racine :
--   lune run tools/monde.luau <minutes> <graine> [graine…] [réglage=valeur …]
-- Par partie : minute où s'ouvre chaque porte, part du temps à marcher d'un lieu à l'autre (par tranche de 10 min, et sur la première demi-heure),
-- temps passé sur chaque page, encre par minute, achats et quêtes. Un réglage s'essaie sans toucher au jeu : `quay.gain=1.5` change une page,
-- `shoes=0` retire les chaussures. Trois graines par processus, en parallèle : une heure de jeu prend environ 10 s.
local process = require("@lune/process")

local Bot = require("../tests/lib/Bot")
local Loader = require("../tests/lib/Loader")

local minutes = tonumber(process.args[1]) or 30
local seeds, tunes = {}, {}
for index = 2, #process.args do
	local id, name, value = string.match(process.args[index], "^(%w+)%.?(%w*)=([%d%.]+)$")
	if id then
		table.insert(tunes, { id = id, name = name, value = tonumber(value) })
	else
		table.insert(seeds, tonumber(process.args[index]))
	end
end

-- Cette méthode permet d'essayer des réglages avant une partie.
local function tune(loader)
	local Fields = loader:require("src/shared/Fields")
	local Balance = loader:require("src/shared/Balance")
	for _, change in tunes do
		local field = Fields.find(change.id)
		if field then
			(field :: any)[change.name] = change.value
		elseif change.id == "shoes" then
			for _, shoe in Balance.shoes do
				shoe.price = math.huge
			end
		end
	end
end

-- Cette méthode permet de moyenner des parts du temps d'une minute à une autre.
local function share(walked, from: number, to: number): number
	local sum = 0
	for minute = from, to do
		sum += walked[minute] or 0
	end
	return sum / (to - from + 1) * 100
end

for _, seed in seeds do
	local income, last = {}, 0
	local log = Bot.play(Loader.new(), minutes, {
		seed = seed * 97,
		hesitation = 3,
		lost = 0.7,
		collect = true,
		tune = tune,
		onStep = function(sim, player)
			local tenth = math.floor(sim.now / 600) + 1
			local ink = player.stats.ink
			local total = ink.brush + ink.scribble + ink.rain + ink.move
			income[tenth] = (income[tenth] or 0) + total - last
			last = total
		end,
	})
	local doors = {}
	for _, id in { "docks", "fair", "hill" } do
		table.insert(doors, if log.zones[id] then string.format("%s %.1f", id, log.zones[id] / 60) else id .. " -")
	end
	local walks, inks, fields = {}, {}, {}
	for tenth = 1, math.ceil(minutes / 10) do
		table.insert(walks, string.format("%.0f", share(log.walked, tenth * 10 - 9, math.min(tenth * 10, minutes))))
		table.insert(inks, string.format("%.0f", (income[tenth] or 0) / 10))
	end
	for id, seconds in log.fields do
		table.insert(fields, string.format("%s %.1f", id, seconds / 60))
	end
	table.sort(fields)
	print(`graine {seed} | portes (min) : {table.concat(doors, ", ")} | trouvés {log.found}`)
	print(
		string.format(
			"  marche : %.0f %% sur 30 min ; par 10 min %s | encre/min par 10 min : %s",
			share(log.walked, 1, math.min(30, minutes)),
			table.concat(walks, ", "),
			table.concat(inks, ", ")
		)
	)
	print("  pages (min) : " .. table.concat(fields, ", "))
	local bought, quests = {}, {}
	for _, item in log.purchases do
		table.insert(bought, string.format("%s %.0f", item.name, item.at / 60))
	end
	for _, quest in log.stats.quests do
		table.insert(quests, string.format("%s %.0f", quest.id, quest.at / 60))
	end
	print("  achats : " .. table.concat(bought, " | "))
	print("  quêtes : " .. table.concat(quests, " | "))
end
