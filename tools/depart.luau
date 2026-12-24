-- Relevé de parties entières, zone ouverte à 14, joueur moyen : chaque boulette, chaque achat, ce qu'il a à deux heures, et sa sauvegarde à deux heures ou
-- juste avant son 14e gribouillis. Depuis la racine : `lune run tools/depart.luau <première graine> <dernière> <minutes> <fichier.jsonl>`, une partie par ligne.
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local Bot = require("../tests/lib/Bot")
local Deep = require("../tests/lib/Deep")

local first, last, minutes = tonumber(process.args[1]), tonumber(process.args[2]), tonumber(process.args[3])
local path = process.args[4]
local lines = {}

for seed = first :: number, last :: number do
	local loader = Deep.new()
	local SaveFormat
	local balls, before, atTwo, found = {}, nil, nil, {}
	local coins = { quest = 0, turn = 0 }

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
			total = log.total,
		})
	)
	fs.writeFile(path, table.concat(lines, "\n"))
end
