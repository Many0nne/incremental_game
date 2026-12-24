-- Les trombones cachés, Smudge, son papier calque et ses commandes sans fin (#77) : places atteintes à pied, plafonds, regarnissage, sauvegarde.
return function(T, Loader)
	local Built = require("../lib/Built")
	local Sight = require("../lib/Sight")
	local Walk = require("../lib/Walk")
	local loader = Loader.new()
	local Art = loader:require("src/shared/Art")
	local ArtIds = loader:require("src/shared/ArtIds")
	local Balance = loader:require("src/shared/Balance")
	local Characters = loader:require("src/shared/Characters")
	local Clips = loader:require("src/shared/Clips")
	local Dialogue = loader:require("src/shared/Dialogue")
	local Fields = loader:require("src/shared/Fields")
	local Layout = loader:require("src/shared/Layout")
	local Orders = loader:require("src/shared/Orders")
	local QuestBook = loader:require("src/shared/QuestBook")
	local QuestLog = loader:require("src/shared/QuestLog")
	local Story = loader:require("src/shared/Story")
	local Zones = loader:require("src/shared/Zones")
	local Rules = loader:require("src/server/Clips")
	local Quests = loader:require("src/server/Quests")
	local SaveFormat = loader:require("src/server/SaveFormat")
	local Sim = loader:require("src/server/Sim")

	local SMUDGE = Layout.CHARACTERS.smudge
	local ALL = { downtown = true, docks = true, fair = true, hill = true }
	local STEP = 1 / 30

	-- Cette méthode permet d'obtenir un hasard reproductible.
	local function dice(seed: number)
		return function(): number
			seed = (seed * 1103515245 + 12345) % 2147483648
			return seed / 2147483648
		end
	end

	-- Cette méthode permet de préparer une partie : un joueur loin de tout, sans troupe ; `isOpen` : toutes les zones ouvertes.
	local function setup(seed: number?, isOpen: boolean?)
		local sim = Sim.new(dice(seed or 7))
		sim.luck = dice((seed or 7) * 31)
		local player = sim:addPlayer(1)
		player.welcome, player.scribbles = nil, {}
		if isOpen then
			player.zones = table.clone(ALL)
		end
		player.x, player.z = 0, 90
		return sim, player
	end

	-- Cette méthode permet de répondre à un personnage, le temps de lire passé : jamais deux réponses dans le même instant (Sim:talk).
	local function say(sim, action: any, id: any): boolean
		sim.players[1].nextTalkAt = 0
		return sim:talk(1, action, id)
	end

	-- Cette méthode permet de laisser vivre les seuls trombones, par pas d'une seconde : des heures de jeu en un instant.
	local function live(sim, player, seconds: number)
		for _ = 1, seconds do
			sim.now += 1
			Rules.step(sim, player, 1)
		end
	end

	-- Cette méthode permet de compter les trombones qui attendent.
	local function waiting(player): number
		local count = 0
		for _, left in player.clips.spots do
			count += if left <= 0 then 1 else 0
		end
		return count
	end

	-- Cette méthode permet d'aller sur une cachette et d'y ramasser ce qui s'y trouve.
	local function visit(sim, player, id: string)
		local x, z = player.x, player.z
		player.x, player.z = Clips.BY_ID[id].x, Clips.BY_ID[id].z
		sim:step(STEP)
		player.x, player.z = x, z
	end

	-- Cette méthode permet de lister les événements d'une sorte, et d'oublier tous les autres.
	local function told(sim, kind: string)
		local list = {}
		for _, event in sim:drainEvents() do
			if event.type == kind then
				table.insert(list, event)
			end
		end
		return list
	end

	-- Cette méthode permet de lire les attributs publiés comme le ferait le client.
	local function published(player)
		local values = Rules.describe(player)
		return Clips.read(function(name: string)
			return values[name]
		end), values
	end

	-- Cette méthode permet de placer le joueur devant Smudge, sa première quête rendue : il a une commande à proposer.
	local function meet(seed: number?, isOpen: boolean?)
		local sim, player = setup(seed, isOpen)
		player.quests.done.smudgeClips = true
		player.x, player.z = SMUDGE.x, SMUDGE.z
		sim:step(STEP)
		sim:drainEvents()
		return sim, player
	end

	T.describe("Les trente-cinq cachettes", function()
		-- Cette méthode permet de juger les cachettes dans le monde bâti ; `deep` : avec The Deep End ouverte avant l'heure, et elle seule est regardée.
		local function judge(deep: number?)
			local sight, folder, built = Sight.survey(deep)
			-- Cette méthode permet de savoir si une cachette attend encore sa zone.
			local function isLater(spot): boolean
				return deep == nil and Zones.isComing(spot.zone)
			end
			local Plan = built:require("src/shared/Layout")
			built:require("src/shared/Fields")
			local map =
				Walk.survey(Built.solids(folder), Plan.EDGE, built:require("src/shared/Zones").walls(), Plan.groundAt)
			local home = Walk.cellAt(map, 15, 92)
			local there, back = Walk.flood(map, { home }, false, {}), Walk.flood(map, { home }, true, {})
			T.expectEqual(#Clips.SPOTS, 35)
			local count = {}
			for _, spot in Clips.SPOTS do
				local cell = Walk.cellAt(map, spot.x, spot.z)
				-- Pas de sol sous une zone en chantier : rien à y parcourir encore
				T.expect(isLater(spot) or map.cells[cell] and there[cell] and back[cell], `{spot.id} : on n'y va pas`)
				count[spot.zone] = (count[spot.zone] or 0) + 1
				for _, field in Fields.LIST do
					T.expect(Fields.distance(field, spot.x, spot.z) >= 3, `{spot.id} sur {field.id}`)
				end
			end
			local cell = Walk.cellAt(map, SMUDGE.x, SMUDGE.z)
			T.expect(there[cell] and back[cell], "Smudge : on n'y va pas")
			T.expectEqual(`{count.downtown} {count.docks} {count.fair} {count.hill} {count.deep}`, "10 6 7 7 5")
			-- De deux côtés au moins, il la voit en entier, à dix pas ou à six : entre lui et elle, ni mur, ni feuillage, ni décor du client
			local V = require("@lune/roblox").Vector3.new
			for _, spot in Clips.SPOTS do
				if isLater(spot) or deep and spot.zone ~= "deep" then
					continue
				end
				local seen, hidden = 0, {}
				for turn = 0, 7 do
					local dx, dz = math.sin(turn * math.pi / 4), -math.cos(turn * math.pi / 4)
					local names = nil
					for _, far in { 10, 6 } do
						local x, z = spot.x + dx * far, spot.z + dz * far
						local from = Walk.cellAt(map, x, z)
						if (names == nil or #names > 0) and there[from] and math.abs(map.cells[from] - spot.y) < 3 then
							local back = far + Sight.BACK
							local eye = V(spot.x + dx * back, spot.y + Sight.UP, spot.z + dz * back)
							names = {}
							for _, side in { 0, -1, 1 } do
								local goal = V(spot.x - dz * side, spot.y + 1.75, spot.z + dx * side)
								for _, name in Sight.between(sight, eye, V(x, spot.y + 4.5, z), goal) do
									table.insert(names, name)
								end
							end
						end
					end
					seen += if names and #names == 0 then 1 else 0
					if names and names[1] then
						table.insert(hidden, names[1])
					end
				end
				T.expect(seen >= 2, `{spot.id} : vu de {seen} côté(s), derrière {table.concat(hidden, ", ")}`)
			end
		end

		T.it(
			"chacune se gagne et se quitte à pied, dans sa zone, hors des pages, sans rien au-dessus d'elle",
			function()
				judge(nil)
			end
		)

		T.it("The Deep End ouverte, ses cinq cachettes aussi", function()
			judge(14)
		end)

		T.it("jamais deux au même endroit ; chaque devinette est unique, courte, et ne dit pas la zone", function()
			local seen = {}
			for index, spot in Clips.SPOTS do
				T.expect(not seen[spot.id] and not seen[spot.riddle], spot.id)
				seen[spot.id], seen[spot.riddle] = true, true
				T.expect(#spot.riddle <= 60, `{spot.id} : {#spot.riddle} lettres`)
				local words = string.lower(spot.riddle)
				for _, zone in Zones.LIST do
					T.expect(not string.find(words, string.lower(zone.name), 1, true), spot.riddle)
				end
				for _, name in { "docks", "fair", "hill", "downtown" } do
					T.expect(not string.find(words, `%f[%w]{name}%f[%W]`), spot.riddle)
				end
				for other = index + 1, #Clips.SPOTS do
					local far = Clips.SPOTS[other]
					-- Le balcon de la fête est juste au-dessus du pied de l'échelle
					local gap = math.sqrt((spot.x - far.x) ^ 2 + (spot.y - far.y) ^ 2 + (spot.z - far.z) ^ 2)
					T.expect(gap > 20, `{spot.id} et {far.id} : {gap}`)
				end
			end
		end)
	end)

	T.describe("Les trombones", function()
		T.it(
			"cinq attendent un nouveau joueur en ville ; on en prend un en passant, et sa place reste vide 15 min",
			function()
				local sim, player = setup()
				local seen = published(player)
				T.expect(seen.spots.busStop and seen.spots.couch and seen.spots.alleyBin)
				T.expectEqual(waiting(player), 5)
				local coins = player.wallet.Coins
				visit(sim, player, "busStop")
				local events = told(sim, "clip")
				T.expectEqual(events[1].coins, Clips.coins.downtown, "et des pièces, affichées")
				T.expectEqual(player.wallet.Coins, coins + Clips.coins.downtown * Balance.testCoinMultiplier)
				T.expectEqual(#events, 1)
				T.expectEqual(events[1].spot, "busStop")
				seen = published(player)
				T.expectEqual(seen.count, 1)
				T.expectEqual(seen.found, 1)
				T.expect(not seen.spots.busStop)
				visit(sim, player, "busStop")
				T.expectEqual(player.clips.count, 1, "il n'y en a plus")
				for _ = 1, 40 do
					live(sim, player, 22)
					T.expect((player.clips.spots.busStop or 1) > 0, "encore vide")
				end
			end
		)

		T.it(
			"un de plus toutes les 2 min, 10 au plus, jamais sous les yeux du joueur, zones ouvertes seulement",
			function()
				local sim, player = setup(3)
				live(sim, player, Clips.every - 1)
				T.expectEqual(waiting(player), 5)
				live(sim, player, 2)
				T.expectEqual(waiting(player), 6)
				live(sim, player, 3 * 3600)
				T.expectEqual(waiting(player), Clips.most)
				for id, left in player.clips.spots do
					local spot = Clips.BY_ID[id]
					T.expectEqual(spot.zone, "downtown", id)
					local gap = math.sqrt((spot.x - player.x) ^ 2 + (spot.z - player.z) ^ 2)
					local isFirst = table.find(Clips.first, id) ~= nil
					T.expect(isFirst or gap >= Clips.away or left > 0, `{id} à {gap}`)
				end
			end
		)

		T.it(
			"au plafond, le plus ancien change de coin, hors de vue : aucun ne se perd, et toutes les places servent",
			function()
				local sim, player = setup(4, true)
				live(sim, player, 3600)
				T.expectEqual(waiting(player), Clips.most)
				-- Le joueur ne connaît que ce coin : il finit par y revenir un trombone
				local seen, places = {}, 0
				local beside = Clips.BY_ID.alleyBin
				player.x, player.z = beside.x + 20, beside.z
				player.clips.spots.alleyBin = -1e6
				local total = waiting(player)
				for _ = 1, 4 * 3600 do
					live(sim, player, 1)
					T.expectEqual(waiting(player), total)
					T.expect(player.clips.spots.alleyBin <= 0, "celui qu'il a sous les yeux ne bouge pas")
					for id in player.clips.spots do
						places += if seen[id] then 0 else 1
						seen[id] = true
					end
				end
				T.expect(places >= 28, `{places} places seulement ont servi`)
			end
		)

		T.it("le trombone d'une devinette ne change pas de coin", function()
			local sim, player = meet(4, true)
			player.clips.spots.volcano = nil
			player.clips.offer = Orders.make("riddle", 1, "volcano", 0)
			T.expect(say(sim, "accept", "order"))
			live(sim, player, 6 * 3600)
			T.expect(player.clips.spots.volcano <= 0)
			T.expect(not player.clips.orders.active.order.isReady)
		end)

		T.it("une heure à tout ramasser : 30 au plus, en plus de ceux du départ", function()
			for seed = 1, 5 do
				local sim, player = setup(seed, true)
				for _ = 1, 3600 do
					sim.now += 1
					Rules.step(sim, player, 1)
					for id, left in player.clips.spots do
						if left <= 0 then
							player.clips.spots[id] = Clips.empty
							player.clips.count += 1
						end
					end
				end
				T.expect(player.clips.count <= 35 and player.clips.count >= 33, `{player.clips.count}`)
			end
		end)

		T.it("une zone qui s'ouvre en a deux ; d'en bas d'une falaise, on ne prend pas celui d'en haut", function()
			local sim, player = setup(5)
			for index = 1, Zones.BY_ID.docks.need do
				player.collection.copies[Characters.LIST[index].id] = 1
			end
			sim:step(STEP)
			T.expect(player.zones.docks)
			local docks = 0
			for id in player.clips.spots do
				docks += if Clips.BY_ID[id].zone == "docks" then 1 else 0
			end
			T.expectEqual(docks, Clips.welcome)
			player.zones = table.clone(ALL)
			player.clips.spots.overlook = 0
			player.y = 0
			visit(sim, player, "overlook")
			T.expectEqual(player.clips.count, 0, "seize studs plus haut")
			player.y = Clips.BY_ID.overlook.y
			visit(sim, player, "overlook")
			T.expectEqual(player.clips.count, 1)
		end)

		T.it("un monstre battu en laisse un quelquefois ; il se ramasse, ou s'en va avec son temps", function()
			local sim, player = setup(6)
			sim.luck = function()
				return Clips.loot + 0.001
			end
			sim:emit({ type = "pop", playerId = 1, monster = "eraser", x = 20, z = 20 })
			T.expectEqual(#player.clips.loose, 0)
			sim.luck = function()
				return Clips.loot - 0.001
			end
			sim:emit({ type = "pop", playerId = 1, monster = "eraser", x = 20, z = 20 })
			sim:emit({ type = "pop", playerId = 1, kind = "eye", x = 20, z = 20 })
			T.expectEqual(#told(sim, "clipDrop"), 1, "un monstre, pas un dessin")
			player.x, player.z = 21, 20
			sim:step(STEP)
			T.expectEqual(player.clips.count, 1)
			T.expectEqual(told(sim, "clip")[1].spot, nil)
			player.x, player.z = 0, 90
			sim:emit({ type = "pop", playerId = 1, monster = "eraser", x = 20, z = 20 })
			sim.now += Balance.monsters.lootSeconds + 1
			sim:step(STEP)
			T.expectEqual(#player.clips.loose, 0)
			T.expectEqual(player.clips.count, 1)
		end)

		T.it("ils ne changent rien au hasard de la partie : mêmes dessins avec et sans", function()
			-- Cette méthode permet de jouer 20 s et de lister les dessins de la page.
			local function play(luck: () -> number): string
				local sim = Sim.new(dice(11))
				sim.luck = luck
				local player = sim:addPlayer(1)
				player.welcome = nil
				for _ = 1, 600 do
					sim:step(STEP)
				end
				local kinds = {}
				for index, item in player.page.items do
					kinds[index] = item.kind or "zone"
				end
				return table.concat(kinds, ",")
			end
			T.expectEqual(play(dice(1)), play(dice(99)))
		end)

		T.it("chacun a les siens", function()
			local sim, player = setup()
			local other = sim:addPlayer(2)
			visit(sim, player, "couch")
			T.expectEqual(other.clips.count, 0)
			T.expect(other.clips.spots.couch <= 0)
		end)
	end)

	T.describe("Le papier calque", function()
		-- Cette méthode permet de préparer un joueur chez lui, avec un calque et Blot dans son équipe.
		local function atHome()
			local sim, player = setup(8)
			local shop = Layout.workshop(player.workshop)
			player.x, player.z = shop.x, shop.z
			player.clips.sheets = 1
			return sim, player
		end

		T.it("s'achète à Smudge, au prix dit, et pas de loin", function()
			local sim, player = setup(8)
			player.clips.count = Clips.sheet.price + 3
			local ok, reason = Rules.request(sim, 1, "buy", "sheet")
			T.expect(not ok and reason == "far")
			player.x, player.z = SMUDGE.x + 5, SMUDGE.z
			T.expect(sim:request(1, "clips", "buy", "sheet"))
			T.expectEqual(player.clips.count, 3)
			T.expectEqual(player.clips.sheets, 1)
			local event = told(sim, "clips")[1]
			T.expect(event.ok and event.act == "buy")
			sim.now += 1
			ok, reason = sim:request(1, "clips", "buy", "sheet")
			T.expect(not ok and reason == "clips", "plus assez de trombones")
			T.expectEqual(player.clips.count, 3)
			sim.now += 1
			T.expect(not sim:request(1, "clips", "buy", "gold"))
			sim.now += 1
			T.expect(not sim:request(1, "clips", nil, nil))
		end)

		T.it(
			"se colle chez soi, un à la fois, sur un gribouillis qu'on a et qui n'a pas toutes ses étoiles",
			function()
				local sim, player = atHome()
				-- Cette méthode permet de demander à coller un calque, et de lire la raison d'un refus.
				local function stick(id: any): string?
					local _, reason = Rules.request(sim, 1, "stick", id)
					return reason
				end
				T.expectEqual(stick("volt"), "locked")
				T.expectEqual(stick(3), "locked")
				player.collection.copies.blot = 1 + Balance.stars.at[#Balance.stars.at]
				T.expectEqual(stick("blot"), "stars")
				player.collection.copies.blot = 1
				player.x, player.z = 0, 0
				T.expectEqual(stick("blot"), "home")
				local shop = Layout.workshop(player.workshop)
				player.x, player.z = shop.x, shop.z
				T.expectEqual(stick("blot"), nil)
				T.expectEqual(player.clips.sheets, 0)
				T.expectEqual(stick("blot"), "sheet")
				player.clips.sheets = 1
				T.expectEqual(stick("blot"), "tracing")
				T.expectEqual(player.clips.sheets, 1, "un refus ne coûte rien")
			end
		)

		T.it(
			"se remplit des dessins que le joueur a commencés et qu'il finit lui-même ; au bout, un exemplaire de plus",
			function()
				local sim, player = atHome()
				sim:syncTroop(player)
				local blot = player.scribbles[1]
				T.expectEqual(blot.id, "blot")
				T.expect(Rules.request(sim, 1, "stick", "blot"))
				-- Cette méthode permet de faire finir par Blot un dessin de la page, touché ou non par le joueur ; `isNear` : il peignait, mais ailleurs.
				local function finish(isTouched: boolean, isNear: boolean?)
					for index, item in player.page.items do
						if item.state == "alive" and not item.zone then
							if isTouched then
								sim:paint(player, index, 1, "brush")
							elseif isNear then
								player.lastPaintAt = sim.now
							end
							sim:paint(player, index, 1e6, "scribble", blot)
							return
						end
					end
					error("page vide")
				end
				for _ = 1, 90 do
					sim:step(STEP)
				end
				finish(false)
				T.expectEqual(player.clips.trace.count, 0, "sans la main du joueur, rien ne se trace")
				finish(false, true)
				T.expectEqual(player.clips.trace.count, 0, "il peignait, mais pas ce dessin")
				finish(true)
				T.expectEqual(player.clips.trace.count, 1)
				sim:emit({ type = "pop", playerId = 1, kind = "eye", helper = "zippy" })
				T.expectEqual(player.clips.trace.count, 1, "un autre gribouillis ne compte pas")
				-- Zippy, qui vient de crier : le dessin compte même sans coup
				player.clips.trace.id, blot.id, player.hasteUntil = "zippy", "zippy", sim.now + 5
				finish(true)
				T.expectEqual(player.clips.trace.count, 2, "Zippy souffle, son calque avance")
				player.clips.trace.id, blot.id, player.clips.trace.count = "blot", "blot", 1
				player.clips.isChanged = true
				T.expectEqual(published(player).trace.count, 1)
				player.quests.active.smudgeCopy = { quest = Story.find("smudgeCopy"), count = 0, isReady = false }
				T.expectEqual(player.clips.trace.target, Clips.sheet.work.crayon)
				player.clips.trace.count = Clips.sheet.work.crayon - 1
				sim:drainEvents()
				finish(true)
				sim:step(STEP)
				T.expectEqual(player.collection.copies.blot, 2)
				T.expectEqual(player.clips.trace, nil)
				local event = told(sim, "traced")[1]
				T.expect(event.id == "blot" and event.copies == 2 and event.hasStar)
				T.expect(player.quests.active.smudgeCopy.isReady)
				T.expect(player.scribbles[1].power > 1, "la troupe en profite aussitôt")
				player.clips.sheets = 1
				T.expect(Rules.request(sim, 1, "stick", "blot"))
				T.expectEqual(player.clips.trace.target, Clips.sheet.work.crayon)
				T.expectEqual(published(player).trace.target, 40)
			end
		)
	end)

	T.describe("Les commandes de Smudge", function()
		T.it("aucune avant sa première quête ; ensuite, toujours une à prendre", function()
			local sim, player = setup(9, true)
			sim:step(STEP)
			T.expectEqual(player.clips.offer, nil)
			player.quests.done.smudgeClips = true
			sim:step(STEP)
			T.expect(player.clips.offer)
			for _ = 1, 40 do
				player.x, player.z = 0, 90
				T.expect(not say(sim, "accept", "order"), "pas de loin")
				player.x, player.z = SMUDGE.x, SMUDGE.z
				T.expect(not say(sim, "finish", "order"), "rien à rendre")
				T.expect(say(sim, "accept", "order"))
				T.expect(not say(sim, "accept", "order"), "une à la fois")
				local order = player.clips.orders.active.order
				T.expect(not order.isReady)
				T.expect(not say(sim, "finish", "order"))
				order.count, order.isReady = order.quest.goal.count, true
				T.expect(not say(sim, "drop", "order"), "finie, on ne la jette pas")
				local before, coins = player.clips.count, player.wallet.Coins
				T.expect(say(sim, "finish", "order"))
				T.expectEqual(player.clips.count, before + Orders.pay)
				-- Une devinette paie selon la zone de sa cachette ; les autres, rien : leurs dessins paient déjà
				local spot = Clips.BY_ID[order.quest.spot or ""]
				local due = if spot then Clips.coins[spot.zone] * Balance.testCoinMultiplier else 0
				T.expectEqual(player.wallet.Coins, coins + due)
				T.expect(player.clips.offer)
			end
			T.expectEqual(player.wallet.Ink, 0, "jamais d'encre")
		end)

		T.it(
			"toujours faisable : zone ouverte, couleur dans l'équipe, jamais deux fois de suite la même page",
			function()
				local random = dice(5)
				for _, zones in { { downtown = true }, { downtown = true, docks = true }, ALL } do
					local last = nil
					local riddles, seen = 0, {}
					for turn = 1, 600 do
						local facts = {
							zones = zones,
							slots = if turn % 2 == 0 then 4 else 9,
							inks = { [2] = true },
							spots = if turn % 5 == 0 then {} else { "couch", "hoop" },
							turn = turn,
						}
						local quest, page = Orders.draw(facts, last, random)
						T.expect(page ~= last or page == "riddle", page)
						last = page
						seen[quest.kind] = true
						if quest.kind == "riddle" then
							riddles += 1
							T.expect(turn % 5 ~= 0, "aucune place vide")
						else
							local where = quest.goal.where
							local field = where.field and Fields.find(where.field)
							T.expect(not field or zones[field.zone], quest.kind)
							T.expect(where.color == nil or where.color == 2, "une couleur qu'il a")
							T.expect(where.monster ~= "crab" or zones.docks)
							T.expect(where.monster ~= "clown" or zones.fair)
						end
					end
					T.expect(riddles > 600 * 0.8 * 0.28 and riddles < 600 * 0.8 * 0.39, `{riddles} devinettes`)
					T.expectEqual(seen.nest ~= nil, zones.hill == true)
				end
			end
		)

		T.it("avance avec ce que fait le joueur, et repart de zéro avec la page quand il le faut", function()
			local sim, player = meet(2, true)
			player.clips.offer = Orders.make("crabs", 2, nil, 0)
			T.expect(say(sim, "accept", "order"))
			sim:emit({ type = "pop", playerId = 1, monster = "eraser", x = 0, z = 0 })
			sim:emit({ type = "pop", playerId = 1, monster = "crab", x = 0, z = 0 })
			local _, values = published(player)
			T.expectEqual(values.Order, "going:crabs:2:1:0:")
			sim:emit({ type = "pop", playerId = 1, monster = "crab", x = 0, z = 0 })
			_, values = published(player)
			T.expectEqual(values.Order, "ready:crabs:2:2:0:")
			T.expect(say(sim, "finish", "order"))
			player.clips.offer = Orders.make("doubles", 15, nil, 0)
			say(sim, "accept", "order")
			for _ = 1, 5 do
				sim:emit({ type = "pop", playerId = 1, kind = "eye", double = true })
			end
			T.expectEqual(player.clips.orders.active.order.count, 5)
			sim:emit({ type = "turn", playerId = 1 })
			T.expectEqual(player.clips.orders.active.order.count, 0)
		end)

		T.it(
			"la devinette : un trombone posé pour l'occasion, au-delà du plafond, gardé en plus de la paie",
			function()
				local sim, player = meet(3, true)
				live(sim, player, 2 * 3600)
				T.expectEqual(waiting(player), Clips.most)
				local free = nil
				for _, spot in Clips.SPOTS do
					free = free or (player.clips.spots[spot.id] == nil and spot.id or nil)
				end
				local before = player.clips.count
				player.clips.offer = Orders.make("riddle", 1, free, 0)
				say(sim, "accept", "order")
				T.expectEqual(waiting(player), Clips.most + 1)
				for id, left in table.clone(player.clips.spots) do
					if left <= 0 and id ~= free then
						visit(sim, player, id)
						break
					end
				end
				T.expect(not player.clips.orders.active.order.isReady, "un autre trombone n'est pas la réponse")
				visit(sim, player, free)
				T.expect(player.clips.orders.active.order.isReady)
				T.expect(say(sim, "finish", "order"))
				T.expectEqual(player.clips.count, before + 2 + Orders.pay)
			end
		)

		T.it("y renoncer ne coûte rien et ne sème rien : le trombone de la devinette repart", function()
			local sim, player = meet(4, true)
			player.clips.offer = Orders.make("riddle", 1, "volcano", 0)
			player.clips.spots.volcano = nil
			local before = waiting(player)
			for _ = 1, 20 do
				T.expect(say(sim, "accept", "order"))
				T.expect(say(sim, "drop", "order"))
				T.expectEqual(waiting(player), before)
				T.expectEqual(player.clips.count, 0)
				-- La suivante, sans attendre qu'il ait fini de bouder
				player.clips.sulk = 0
				Rules.step(sim, player, 0)
			end
		end)

		T.it(
			"un premier renoncement est immédiat ; un autre avant d'en avoir rendu une fait bouder Smudge 60 s",
			function()
				local sim, player = meet(4, true)
				player.quests.done.smudgeCopy, player.quests.done.smudgeCoat = true, true
				player.quests.isChanged = true
				-- Cette méthode permet de lire ce que dit Smudge, comme le client.
				local function hear()
					local book = QuestBook.read(Quests.describe(player.quests))
					local accepted = {}
					Orders.join(Rules.describe(player).Order, book, accepted)
					return Dialogue.open("smudge", book, 1), book, accepted
				end
				-- Cette méthode permet de prendre la commande proposée et d'y renoncer.
				local function refuse()
					T.expect(say(sim, "accept", "order"))
					T.expect(say(sim, "drop", "order"))
				end
				refuse()
				T.expectEqual(hear().subject, "offer", "une erreur ne coûte rien")
				refuse()
				local talk, book, accepted = hear()
				T.expectEqual(talk.subject, "wait")
				T.expect(#talk.lines == 1 and #talk.lines[1] <= 112 and not string.find(talk.lines[1], "[{}]"))
				T.expectEqual(#accepted, 0, "rien dans l'onglet")
				T.expectEqual(Dialogue.sign("smudge", book), nil)
				T.expect(not Dialogue.extras(talk, book).drop and Dialogue.extras(talk, book).shop, "il vend toujours")
				T.expect(not say(sim, "accept", "order"))
				live(sim, player, Orders.sulk - 1)
				T.expectEqual(player.clips.offer, nil)
				live(sim, player, 1)
				T.expectEqual(hear().subject, "offer")
				refuse()
				T.expectEqual(hear().subject, "wait", "toujours pas une de rendue")
				live(sim, player, Orders.sulk)
				T.expect(say(sim, "accept", "order"))
				player.clips.orders.active.order.isReady = true
				T.expect(say(sim, "finish", "order"))
				refuse()
				T.expectEqual(hear().subject, "offer", "une rendue : il oublie")
			end
		)

		T.it("refuser ne fait jamais venir une devinette, tant qu'on n'a rien rendu", function()
			local sim, player = meet(4, true)
			local riddles = 0
			-- Cette méthode permet de tirer cent commandes de suite, et de compter les devinettes.
			local function draw(hasDropped: boolean): number
				riddles = 0
				for _ = 1, 100 do
					player.clips.offer, player.clips.hasDropped = nil, hasDropped
					Rules.step(sim, player, 0)
					riddles += if player.clips.offer.spot then 1 else 0
				end
				return riddles
			end
			T.expectEqual(draw(true), 0)
			T.expect(draw(false) > 15, `{riddles} sur 100`)
		end)

		T.it("des réponses en rafale : une seule passe, puis la suivante après le délai", function()
			local sim, player = meet(4, true)
			T.expect(sim:talk(1, "accept", "order"))
			for _ = 1, 50 do
				T.expect(not sim:talk(1, "drop", "order"))
			end
			sim.now += 0.2
			T.expect(sim:talk(1, "drop", "order"))
			T.expect(player.clips.offer)
		end)

		T.it("renoncer à une devinette ne touche pas au trombone qui attendait déjà là", function()
			local sim, player = meet(4, true)
			player.clips.offer = Orders.make("riddle", 1, "volcano", 0)
			player.clips.spots = {}
			-- Rien ne se cache là où il fait deviner, tant qu'il le propose
			player.zones = { hill = true }
			for _ = 1, 40 do
				player.clips.wait = 0
				Rules.step(sim, player, 0)
			end
			T.expect(waiting(player) >= 5 and player.clips.spots.volcano == nil)
			player.clips.spots.volcano = -30
			T.expect(say(sim, "accept", "order"))
			T.expect(say(sim, "drop", "order"))
			T.expectEqual(player.clips.spots.volcano, -30, "il n'était pas à la commande")
		end)

		T.it("ses mots sont courts, ses images existent, et la devinette tient dans l'onglet", function()
			local orders = { Orders.make("riddle", 1, "nestBack", 1) }
			for _, entry in Orders.LIST do
				for size = 1, 2 do
					table.insert(orders, Orders.make(entry.id, entry.counts[size], nil, size))
				end
				T.expect(entry.counts[2] > entry.counts[1], entry.id)
			end
			for turn = 1, 12 do
				table.insert(orders, Orders.make("quay", 60, nil, turn))
				table.insert(orders, Orders.make("riddle", 1, Clips.SPOTS[turn].id, turn))
			end
			for _, quest in orders do
				local lines = table.clone(quest.offer)
				table.insert(lines, quest.remind)
				table.insert(lines, quest.thanks[1])
				for _, line in lines do
					T.expect(#line <= 112 and not string.find(line, "[{}]"), line)
				end
				T.expect(#quest.offer >= 2 and #quest.offer <= 4)
				T.expect(#quest.task <= (if quest.spot then 60 else 41), quest.task)
				for _, isReady in { true, false } do
					local name = QuestLog.icon(quest, isReady)
					T.expect(ArtIds[name] and Art.id(name) ~= "", `{quest.kind} : image {name}`)
				end
			end
			T.expectEqual(Orders.make("bigPark", 1, nil, 0).task, "Finish 1 giant drawing in the park")
			T.expectEqual(Orders.make("bigPark", 2, nil, 0).task, "Finish 2 giant drawings in the park")
		end)
	end)

	T.describe("Smudge parle", function()
		-- Cette méthode permet de lire le carnet comme le client : quêtes, puis commande.
		local function bookOf(player)
			local book = QuestBook.read(Quests.describe(player.quests))
			local accepted = QuestBook.accepted(book)
			Orders.join(Rules.describe(player).Order, book, accepted)
			return book, accepted
		end

		T.it(
			"ses quêtes d'abord, puis sa commande ; et elle n'appelle pas : « ? » pour la rendre, jamais « ! »",
			function()
				local sim, player = setup(2, true)
				local book = bookOf(player)
				T.expectEqual(Story.current("smudge", book).id, "smudgeClips")
				T.expectEqual(Dialogue.sign("smudge", book), "offer")
				player.quests.done.smudgeClips = true
				player.quests.isChanged = true
				sim:step(STEP)
				book = bookOf(player)
				T.expectEqual(Story.current("smudge", book).id, "smudgeCopy", "la quête passe devant")
				player.x, player.z = SMUDGE.x, SMUDGE.z
				T.expect(say(sim, "accept", "smudgeCopy"))
				book = bookOf(player)
				local quest, state = Story.current("smudge", book)
				T.expect(quest.isOrder and state == "offer", "elle se fait en passant : la commande prend la suite")
				T.expectEqual(Dialogue.sign("smudge", book), nil)
				T.expectEqual(Story.current("sket", book).id, "sketRamp", "les autres n'en savent rien")
				say(sim, "accept", "order")
				local accepted
				book, accepted = bookOf(player)
				T.expectEqual(#accepted, 2)
				local rows = QuestLog.entries(accepted)
				T.expectEqual(rows[#rows].npc, "Smudge")
				T.expectEqual(rows[#rows].reward, "2 clips")
				local order = player.clips.orders.active.order
				order.count, order.isReady = order.quest.goal.count, true
				player.clips.isChanged = true
				book = bookOf(player)
				T.expectEqual(Dialogue.sign("smudge", book), "ready")
			end
		)

		T.it(
			"proposer, accepter, rendre : le dialogue enchaîne sur la commande suivante ; on y renonce par son bouton",
			function()
				local sim, player = meet(6, true)
				player.quests.done.smudgeCopy, player.quests.done.smudgeCoat = true, true
				player.quests.isChanged = true
				-- Cette méthode permet de lire jusqu'à ce que le dialogue donne un ordre ou se ferme.
				local function readOn(talk): string?
					for _ = 1, 400 do
						Dialogue.press(talk, bookOf(player))
						local order, id = Dialogue.step(talk, 0.1, bookOf(player))
						if order then
							T.expectEqual(id, "order")
							T.expect(say(sim, order, id), order)
							return order
						elseif talk.isOver then
							return nil
						end
					end
					error("il parle encore")
				end
				local talk = Dialogue.open("smudge", bookOf(player), 1)
				T.expect(Dialogue.extras(talk, bookOf(player)).shop)
				T.expect(not Dialogue.extras(talk, bookOf(player)).drop)
				T.expectEqual(readOn(talk), "accept")
				T.expectEqual(readOn(talk), nil, "acceptée : on se quitte")
				talk = Dialogue.open("smudge", bookOf(player), 2)
				T.expectEqual(talk.subject, "remind")
				T.expect(Dialogue.extras(talk, bookOf(player)).drop)
				local order = player.clips.orders.active.order
				order.count, order.isReady = order.quest.goal.count, true
				player.clips.isChanged = true
				talk = Dialogue.open("smudge", bookOf(player), 3)
				T.expectEqual(talk.subject, "thanks")
				T.expectEqual(readOn(talk), "finish")
				T.expectEqual(readOn(talk), "accept", "la suivante, dans la foulée")
				T.expect(not Dialogue.extras(Dialogue.open("sket", bookOf(player), 1), bookOf(player)).shop)
			end
		)
	end)

	T.describe("Les récompenses des quêtes", function()
		T.it("trombones et calque arrivent avec les pièces ou la boulette, et l'écran le sait", function()
			local sim, player = setup(2, true)
			player.x, player.z = SMUDGE.x, SMUDGE.z
			T.expect(say(sim, "accept", "smudgeClips"))
			player.clipsFound = 3
			sim:step(STEP)
			sim:drainEvents()
			T.expect(say(sim, "finish", "smudgeClips"))
			T.expectEqual(player.clips.sheets, 1)
			T.expectEqual(told(sim, "quest")[1].sheets, 1)
			for _, id in { "sketRamp", "sketSkates", "sketPages", "sketBoombox" } do
				player.quests.done[id] = true
			end
			player.quests.active.sketTrains = { quest = Story.find("sketTrains"), count = 12, isReady = true }
			local spot = Story.place("sket", QuestBook.read("sketSkates=done"))
			player.x, player.z = spot.x, spot.z
			T.expect(say(sim, "finish", "sketTrains"))
			T.expectEqual(player.wallet.Coins, 10000 * Balance.testCoinMultiplier)
			T.expectEqual(player.clips.count, 3)
			T.expectEqual(told(sim, "quest")[1].clips, 3)
			T.expectEqual(
				QuestLog.reward(Story.find("sketTrains")),
				`{10000 * Balance.testCoinMultiplier} coins + 3 clips`
			)
			T.expectEqual(QuestLog.reward(Story.find("mamieSkatepark")), "1 paper ball + 3 clips")
			T.expectEqual(QuestLog.reward(Story.find("smudgeClips")), "1 tracing paper")
		end)

		T.it("la rampe des quais, et elle seule, fait avancer « Fly off the dock pipe »", function()
			local sim, player = setup(2, true)
			player.quests.active.sketPipe = { quest = Story.find("sketPipe"), count = 0, isReady = false }
			sim:emit({ type = "boost", playerId = 1, index = Layout.SCENERY_INDEX.ramp1 })
			sim:emit({ type = "boost", playerId = 1, index = Layout.SCENERY_INDEX.ramp4 })
			T.expectEqual(player.quests.active.sketPipe.count, 1)
		end)
	end)

	T.describe("Trombones et sauvegarde", function()
		-- Cette méthode permet d'enregistrer un joueur, puis de le faire revenir dans une autre partie.
		local function rejoin(before)
			local _, data = SaveFormat.read({})
			local saved = SaveFormat.write(data, before)
			for key in saved.clipSpots do
				T.expectEqual(type(key), "string")
			end
			local progress = SaveFormat.read(saved)
			local sim = Sim.new(dice(21))
			sim.luck = dice(22)
			local after = sim:addPlayer(1)
			SaveFormat.restore(sim, after, progress)
			return after, saved, sim
		end

		T.it("tout revient : trombones, places, attente, calque collé, commande en cours", function()
			local sim, player = meet(2, true)
			player.clips.count, player.clipsFound, player.clips.sheets = 14, 31, 2
			player.clips.trace = { id = "blot", count = 17, target = 40 }
			player.clips.spots = { couch = 0, hoop = 412.4 }
			player.clips.wait = 77.5
			player.clips.offer = Orders.make("riddle", 1, "volcano", 4)
			player.clips.turn = 4
			say(sim, "accept", "order")
			local after = rejoin(player)
			T.expectEqual(after.clips.count, 14)
			T.expectEqual(after.clipsFound, 31)
			T.expectEqual(after.clips.sheets, 2)
			local trace = after.clips.trace
			T.expectEqual(`{trace.id} {trace.count} {trace.target}`, "blot 17 40")
			T.expectEqual(after.clips.spots.couch, 0)
			T.expectEqual(after.clips.spots.hoop, 413)
			T.expectEqual(after.clips.spots.volcano, 0)
			T.expectEqual(after.clips.spots.busStop, nil, "revenir ne regarnit rien")
			T.expectEqual(after.clips.wait, 78)
			T.expectEqual(after.clips.orders.active.order.quest.spot, "volcano")
			T.expect(not after.clips.orders.active.order.isReady)
		end)

		T.it("quitter ne déride pas Smudge", function()
			local sim, player = meet(2, true)
			for _ = 1, 2 do
				T.expect(say(sim, "accept", "order"))
				T.expect(say(sim, "drop", "order"))
			end
			live(sim, player, 10)
			local after, saved, game = rejoin(player)
			T.expectEqual(after.clips.sulk, Orders.sulk - 10)
			T.expect(after.clips.hasDropped)
			after.quests.done.smudgeClips = true
			live(game, after, 40)
			T.expectEqual(after.clips.offer, nil)
			saved.orderSulk, saved.orderDropped = "toujours", 3
			local fresh = Sim.new(dice(3))
			local other = fresh:addPlayer(1)
			SaveFormat.restore(fresh, other, SaveFormat.read(saved))
			T.expectEqual(other.clips.sulk, 0)
			T.expect(not other.clips.hasDropped)
		end)

		T.it(
			"clés et valeurs du mauvais type : la sauvegarde réécrite n'a que des noms et des nombres bornés",
			function()
				local bad =
					{ "un", [2.5] = 4, couch = {}, moon = 1e300, sun = 0 / 0, tower = 12, rocket = true, sheet = 5 }
				local progress, data =
					SaveFormat.read({ version = 3, clipSpots = table.clone(bad), items = table.clone(bad) })
				local sim = Sim.new(dice(3))
				local player = sim:addPlayer(1)
				SaveFormat.restore(sim, player, progress)
				local saved = SaveFormat.write(data, player)
				for _, field in { "clipSpots", "items" } do
					for name, amount in saved[field] do
						T.expect(type(name) == "string" and type(amount) == "number", `{field} : {name} = {amount}`)
						T.expect(amount == amount and math.abs(amount) <= 2 ^ 53, `{field} : {name} = {amount}`)
					end
				end
				T.expectEqual(saved.clipSpots.tower, 12)
				T.expectEqual(saved.items.sheet, 5)
				T.expectEqual(saved.items.moon, 2 ^ 53, "inconnu ici, gardé pour la version qui le connaît")
			end
		)

		T.it("une commande rendable le reste ; celle d'une seule page repart de zéro", function()
			local _, player = meet(2, true)
			player.clips.offer = nil
			player.clips.orders.active.order = { quest = Orders.make("quay", 60, nil, 0), count = 60, isReady = true }
			T.expect(rejoin(player).clips.orders.active.order.isReady)
			player.clips.orders.active.order =
				{ quest = Orders.make("doubles", 25, nil, 0), count = 12, isReady = false }
			T.expectEqual(rejoin(player).clips.orders.active.order.count, 0)
			player.clips.orders.active.order = { quest = Orders.make("quay", 60, nil, 0), count = 12, isReady = false }
			T.expectEqual(rejoin(player).clips.orders.active.order.count, 12)
		end)

		T.it(
			"une sauvegarde d'avant les trombones : les cinq de la ville, et quatre par zone déjà ouverte",
			function()
				local progress = SaveFormat.read({ version = 3, coins = 900, zones = { docks = true, fair = true } })
				local sim = Sim.new(dice(3))
				sim.luck = dice(4)
				local player = sim:addPlayer(1)
				SaveFormat.restore(sim, player, progress)
				local count = {}
				for id in player.clips.spots do
					local zone = Clips.BY_ID[id].zone
					count[zone] = (count[zone] or 0) + 1
				end
				T.expectEqual(`{count.downtown} {count.docks} {count.fair} {count.hill}`, "5 4 4 nil")
				T.expectEqual(player.clips.count, 0)
			end
		)

		T.it("abîmée ou inconnue : rien ne plante, et ce que ce serveur ne connaît pas est gardé", function()
			local raw = {
				version = 3,
				clips = "beaucoup",
				clipsFound = 0 / 0,
				clipWait = -5,
				clipSpots = { couch = "oui", hoop = 1e9, moon = 0, tower = 0 / 0 },
				items = { sheet = -2, rocket = 3 },
				trace = { id = "nobody", count = 5 },
				order = { kind = "riddle", spot = "moon" },
				orderTurn = {},
			}
			local progress, data = SaveFormat.read(raw)
			local sim = Sim.new(dice(3))
			local player = sim:addPlayer(1)
			SaveFormat.restore(sim, player, progress)
			T.expectEqual(player.clips.count, 0)
			T.expectEqual(player.clipsFound, 0)
			T.expectEqual(player.clips.sheets, 0)
			T.expectEqual(player.clips.trace, nil)
			T.expectEqual(next(player.clips.orders.active), nil)
			T.expectEqual(player.clips.spots.couch, nil)
			T.expectEqual(player.clips.spots.hoop, Clips.empty)
			T.expectEqual(player.clips.spots.moon, nil)
			local saved = SaveFormat.write(data, player)
			T.expectEqual(saved.clipSpots.moon, 0)
			T.expectEqual(saved.items.rocket, 3)
			for _, odd in { 7, "x", true } do
				local other = SaveFormat.read({ version = 3, clipSpots = odd, items = odd, trace = odd, order = odd })
				local fresh = Sim.new(dice(3))
				SaveFormat.restore(fresh, fresh:addPlayer(1), other)
			end
		end)
	end)
end
