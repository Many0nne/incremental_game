-- Relevé de parties entières, zone ouverte à 14, joueur moyen : chaque boulette, chaque achat, ce qu'il a à deux heures, et sa sauvegarde à deux heures ou
-- juste avant son 14e gribouillis. Depuis la racine : `lune run tools/depart.luau <première graine> <dernière> <minutes> <fichier.jsonl> [réglage=valeur …]`, une partie par ligne.
-- Un réglage de Balance.boulettes s'essaie sans toucher au jeu : `cap=30` ; `late=2` : la garantie de fin de collection en moins. Plusieurs processus : un intervalle de graines et un fichier chacun.
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local Bot = require("../tests/lib/Bot")
local Deep = require("../tests/lib/Deep")

local first, last, minutes = tonumber(process.args[1]), tonumber(process.args[2]), tonumber(process.args[3])
local path = process.args[4]
local sets = {}
for index = 5, #process.args do
	local name, value = string.match(process.args[index], "^(%a+)=([%d%.]+)$")
	sets[assert(name, process.args[index])] = tonumber(value)
end
local lines = {}

for seed = first :: number, last :: number do
	local loader = Deep.new()
	local SaveFormat
	local balls, before, atTwo, found = {}, nil, nil, {}
	local coins = { quest = 0, turn = 0 }
	-- Tout ce qu'il a gagné en une heure : encre posée, quêtes, pages, monstres
	local hour

	-- Cette méthode permet de résumer ce qu'il a, et de garder sa sauvegarde telle que le jeu l'écrirait.
	local function snap(sim, player)
		local _, data = SaveFormat.read({})
		return { at = sim.now / 60, save = SaveFormat.write(data, player) }
	end

	local log = Bot.play(loader, minutes :: number, {
		seed = seed * 97,
		hesitation = 3,
		lost = 0.7,
		collect = true,
		tune = function(own)
			local boulettes = own:require("src/shared/Balance").boulettes
			for name, value in sets do
				assert(boulettes[name], "réglage inconnu : " .. name)
				if name == "late" then
					boulettes.late.newAfter = value
				else
					boulettes[name] = value
				end
			end
			SaveFormat = own:require("src/server/SaveFormat")
			local Sim = own:require("src/server/Sim")
			local emit = Sim.emit
			Sim.emit = function(sim, event)
				emit(sim, event)
				if coins[event.type] then
					coins[event.type] += event.coins
				elseif event.type == "boulette" and event.ok then
					local collection = sim.players[1].collection
					table.insert(balls, {
						at = sim.now / 60,
						id = event.id,
						isNew = event.isNew,
						isGift = event.isGift,
						isSure = event.isSure,
						bought = collection.bought,
						coins = sim.players[1].wallet.Coins,
					})
				end
			end
		end,
		onStep = function(sim, player)
			if sim.now >= 3600 and not hour then
				local ink, monsters = player.stats.ink, player.stats.monsters
				hour = ink.brush
					+ ink.scribble
					+ ink.rain
					+ ink.move
					+ coins.quest
					+ coins.turn
					+ monsters.coins
					+ monsters.ink
			end
			for count = #found + 1, player.found do
				found[count] = sim.now / 60
			end
			-- Toutes les dix secondes : la dernière d'avant le 14e reste
			if player.found == 13 and math.floor(sim.now / 10) ~= math.floor((sim.now - 1 / 30) / 10) then
				before = snap(sim, player)
			end
			if sim.now >= 7200 and not atTwo then
				atTwo = snap(sim, player)
			end
		end,
	})
	table.insert(
		lines,
		serde.encode("json", {
			seed = seed,
			found = found,
			balls = balls,
			before = before,
			atTwo = atTwo,
			purchases = log.purchases,
			zones = log.zones,
			coins = coins,
			hour = hour,
			total = log.total,
		})
	)
	fs.writeFile(path, table.concat(lines, "\n"))
end
