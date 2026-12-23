-- La première heure et la suite, avec et sans trombones (#77), joueur moyen simulé (tests/lib/Bot), depuis la racine :
--   lune run tools/clips.luau <minutes> <with|without> <graine> [graine…] [sheet=<prix du calque>] [work=<fois plus de dessins par calque>]
-- `without` : il ignore Smudge, les trombones et les quêtes d'ExploreQuests. `with` : il connaît une cachette sur deux, se détourne de 90 studs au plus pour
-- la vérifier, prend les commandes, colle ses calques. Par partie : portes, achats et quêtes à 60 min et à la fin, trombones par source, commandes, calques.
-- Trois processus de trois graines à la fois : 60 min de jeu prennent environ 10 s.
local process = require("@lune/process")

local Bot = require("../tests/lib/Bot")
local Loader = require("../tests/lib/Loader")

local minutes, isWith = tonumber(process.args[1]) or 60, process.args[2] ~= "without"

local price: number?, harder = nil, 1
for _, word in process.args do
	price = tonumber(string.match(word, "^sheet=(%d+)$")) or price
	harder = tonumber(string.match(word, "^work=([%d%.]+)$")) or harder
end

for at = 3, #process.args do
	local seed = tonumber(process.args[at]) :: number
	if not seed then
		continue
	end
	local loader = Loader.new()
	local sources = { spot = 0, monster = 0, order = 0, quest = 0 }
	local orders, traced, marks, paid = 0, 0, {}, 0
	-- Trombones trouvés à chaque heure, monstres et devinettes compris, et l'heure en cours ; minutes entre deux calques
	local hourly, hour, sheets = {}, 1, {}
	local waits, nextLook, Data = {}, 0, loader:require("src/shared/Clips")
	local log = Bot.play(loader, minutes, {
		seed = seed * 97,
		hesitation = 3,
		lost = 0.7,
		collect = true,
		explores = isWith,
		tune = function(own)
			local sheet = own:require("src/shared/Clips").sheet
			sheet.price = price or sheet.price
			for rarity, count in sheet.work do
				sheet.work[rarity] = math.round(count * harder)
			end
			local Sim = own:require("src/server/Sim")
			local emit = Sim.emit
			Sim.emit = function(sim, event)
				emit(sim, event)
				if event.type == "clip" then
					local source = if event.spot then "spot" else "monster"
					sources[source] += 1
					hourly[hour] = (hourly[hour] or 0) + 1
				elseif event.type == "order" then
					orders += 1
					sources.order += event.clips
				elseif event.type == "quest" then
					sources.quest += event.clips or 0
					paid += event.coins
				elseif event.type == "traced" then
					traced += 1
					table.insert(sheets, string.format("%.0f", sim.now / 60))
				end
			end
		end,
		onStep = function(sim, player)
			hour = math.floor(sim.now / 3600) + 1
			-- Une fois par minute : combien attendent, et combien dans une place qu'il connaît (Bot : une sur deux)
			if isWith and sim.now >= nextLook then
				nextLook = sim.now + 60
				local tally = waits[hour] or { looks = 0, all = 0, known = 0 }
				waits[hour] = tally
				tally.looks += 1
				for index, spot in Data.SPOTS do
					if (player.clips.spots[spot.id] or 1) <= 0 then
						tally.all += 1
						tally.known += if index % 2 == 1 then 1 else 0
					end
				end
			end
			local minute = if sim.now >= 3599 then 60 else 0
			if minute == 60 and not marks[60] then
				local ink, wallet = player.stats.ink, player.wallet
				marks[60] = string.format(
					"%d trouvés, %d cases, pinceau %d+%d, pots %d, %d quêtes, encre %.0f k + quêtes %.0f k",
					player.found,
					wallet.Slots,
					wallet.BrushTier,
					wallet.BrushNotch,
					wallet.PotTier,
					#player.stats.quests,
					(ink.brush + ink.scribble + ink.rain + ink.move) / 1000,
					paid / 1000
				)
			end
		end,
	})
	local doors = {}
	for _, id in { "docks", "fair", "hill" } do
		table.insert(doors, if log.zones[id] then string.format("%.1f", log.zones[id] / 60) else "-")
	end
	print(
		string.format(
			"%s graine %d | portes %s | à 60 min : %s | fin : %d trouvés, %d cases, %d quêtes, encre %.0f k",
			if isWith then "avec" else "sans",
			seed,
			table.concat(doors, " "),
			marks[60] or "-",
			log.found,
			log.player.wallet.Slots,
			#log.stats.quests,
			log.total / 1000
		)
	)
	if isWith then
		local quests = {}
		for _, quest in log.stats.quests do
			table.insert(quests, string.format("%s %.0f", quest.id, quest.at / 60))
		end
		print(
			string.format(
				"  trombones : %d cachés, %d de monstres, %d de %d commandes, %d de quêtes ; %d calques finis ; il en reste %d",
				sources.spot,
				sources.monster,
				sources.order,
				orders,
				sources.quest,
				traced,
				log.player.clips.count
			)
		)
		print(`  par heure : {table.concat(hourly, ", ")} ; calques finis à {table.concat(sheets, ", ")} min`)
		local looks = {}
		for _, tally in waits do
			table.insert(
				looks,
				string.format("%.1f dont %.1f connus", tally.all / tally.looks, tally.known / tally.looks)
			)
		end
		print(`  en attente par heure : {table.concat(looks, " ; ")}`)
		print("  quêtes : " .. table.concat(quests, " | "))
	end
end
