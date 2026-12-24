local Talk = require("../lib/Talk")

return function(T, Loader)
	local loader = Loader.new()
	local Album = loader:require("src/shared/Album")
	local Balance = loader:require("src/shared/Balance")
	local Characters = loader:require("src/shared/Characters")
	local Boost = loader:require("src/shared/Boost")
	local Drawings = loader:require("src/shared/Drawings")
	local Fields = loader:require("src/shared/Fields")
	local Layout = loader:require("src/shared/Layout")
	local QuestBook = loader:require("src/shared/QuestBook")
	local QuestList = loader:require("src/shared/QuestList")
	local Story = loader:require("src/shared/Story")
	local Page = loader:require("src/server/Page")
	local Quests = loader:require("src/server/Quests")
	local SaveFormat = loader:require("src/server/SaveFormat")
	local Sim = loader:require("src/server/Sim")

	local MAMIE, POUR, BUS = Layout.CHARACTERS.mamie, Layout.BUS_POUR, Layout.SCENERY[Layout.SCENERY_INDEX.bus]
	local STEP = 1 / 30
	local GRUMPF, BLOT, PLUME = { id = "grumpf", ink = 1 }, { id = "blot", ink = 2 }, { id = "plume" }

	-- Cette méthode permet de faire avancer la partie par petits pas.
	local function run(sim, seconds: number)
		for _ = 1, math.round(seconds / STEP) do
			sim:step(STEP)
		end
	end

	-- Cette méthode permet de retrouver un élément du décor d'un joueur.
	local function decor(player, id: string)
		return player.scenery[Layout.SCENERY_INDEX[id]]
	end

	-- Cette méthode permet de lire où en est la quête du personnage que visite le test.
	local function of(player)
		return Talk.of(player)
	end

	-- Cette méthode permet de préparer un joueur sans troupe, page dessinée, qui a accepté la quête `id`, toutes les précédentes de la liste étant
	-- rendues ; `pages` : celles qu'il a tournées.
	local function setup(id: string, seed: number?, pages: number?)
		local value = seed or 7
		local sim = Sim.new(function()
			value = (value * 1103515245 + 12345) % 2147483648
			return value / 2147483648
		end)
		local player = sim:addPlayer(1)
		player.welcome, player.scribbles = nil, {}
		player.wallet.PotTier = 4
		-- Elle vit derrière la porte « 3 »
		player.zones.docks = true
		for _, quest in QuestList do
			if quest.id == id then
				break
			end
			player.quests.done[quest.id] = true
		end
		player.pagesTurned, player.asker = pages or 0, Story.find(id).npc
		Talk.say(sim, player, Story, "accept")
		run(sim, 3)
		sim:drainEvents()
		return sim, player
	end

	-- Cette méthode permet de trouver un dessin à peindre du genre voulu ; absent de la page, il y prend la place d'un autre.
	local function find(player, kind: string): number
		local spare = nil
		for index = 1, Page.SLOTS do
			local item = player.page.items[index]
			if item.state == "alive" and item.kind == kind then
				return index
			elseif item.state == "alive" and item.class == Drawings.KINDS[kind].class then
				spare = index
			end
		end
		player.page.items[spare].kind = kind
		return spare
	end

	-- Cette méthode permet de finir le grand dessin et d'attendre la page suivante.
	local function turnPage(sim, player)
		for index = Page.SLOTS + 1, Page.SLOTS + Drawings.BIG_ZONES do
			sim:paint(player, index, 1e6, "brush")
		end
		run(sim, 5)
	end

	-- Cette méthode permet de parler à celui qui a demandé : lui rendre sa quête, et accepter la suivante.
	local function visit(sim, player)
		run(sim, 0.1)
		Talk.visit(sim, player, Story)
		run(sim, 0.1)
	end

	T.describe("Quêtes en parallèle", function()
		T.it("chacun propose la sienne dès qu'on arrive jusqu'à lui, sans attendre celles des autres", function()
			local sim, player = setup("sketRamp")
			for npc, first in
				{
					sket = "sketRamp",
					pigeon = "pigeonThree",
					mamie = "mamieBus",
					zaza = "zazaClowns",
					rocky = "rockyNest",
				}
			do
				T.expectEqual(Talk.of(player, npc).id, first)
				T.expectEqual(Talk.say(sim, player, Story, "accept", npc), npc == "pigeon" or npc == "mamie", npc)
			end
			-- Sket l'est déjà, Zaza et Rocky sont derrière une porte fermée
			player.zones.fair, player.zones.hill = true, true
			T.expect(Talk.say(sim, player, Story, "accept", "zaza"))
			T.expect(Talk.say(sim, player, Story, "accept", "rocky"))
			T.expectEqual(#QuestBook.accepted(Quests.book(player.quests)), 5, "les cinq à la fois")
		end)

		T.it("un même dessin en fait avancer plusieurs ; en rendre une ne touche pas aux autres", function()
			local sim, player = setup("mamieReds")
			player.quests.done.sketSkates, player.quests.done.sketPages, player.quests.done.sketBoombox = nil, nil, nil
			T.expect(Talk.say(sim, player, Story, "accept", "sket"))
			for count = 1, 3 do
				sim:paint(player, find(player, "skate"), 1e6, "scribble", GRUMPF)
				T.expectEqual(Talk.of(player, "mamie").count, count)
				T.expectEqual(Talk.of(player, "sket").count, count)
				if count == 2 then
					sim:paint(player, find(player, "skull"), 1e6, "scribble", GRUMPF)
					break
				end
			end
			T.expect(Talk.of(player, "mamie").isReady and not Talk.of(player, "sket").isReady)
			T.expect(Talk.say(sim, player, Story, "finish", "mamie"))
			T.expectEqual(Talk.of(player, "sket").count, 2, "celle de Sket n'a pas bougé")
			T.expectEqual(Talk.of(player, "mamie").id, "mamieDoubles")
			T.expect(not Talk.of(player, "mamie").isAccepted)
			sim:paint(player, find(player, "skate"), 1e6, "brush")
			T.expect(Talk.of(player, "sket").isReady)
		end)

		T.it("la page sert deux demandes à la fois, quelle que soit la graine", function()
			for seed = 1, 12 do
				local sim, player = setup("mamieReds", seed)
				player.quests.done.sketBoombox = nil
				T.expect(Talk.say(sim, player, Story, "accept", "sket"))
				run(sim, 3)
				local reds, boxes = 0, 0
				for kind, present in player.page:countKinds() do
					reds += if Drawings.KINDS[kind].ink == 1 then present else 0
					boxes += if kind == "boombox" then present else 0
				end
				T.expect(reds >= 3 and boxes >= 3, `graine {seed} : {reds} rouges, {boxes} boombox`)
			end
		end)

		T.it(
			"sans jamais dire oui : rien ne se compte, rien ne change sur la page, et le jeu avance quand même",
			function()
				local sim, player = setup("sketRamp")
				player.quests = Quests.new()
				for _, kind in { "skull", "skate", "rat" } do
					sim:paint(player, find(player, kind), 1e6, "scribble", GRUMPF)
				end
				turnPage(sim, player)
				for index = 1, 8 do
					player.collection.copies[Characters.LIST[index].id] = 1
				end
				run(sim, 0.1)
				T.expectEqual(#Quests.wanted(player.quests), 0)
				T.expectEqual(next(player.quests.active), nil)
				T.expectEqual(player.pagesTurned, 1)
				T.expect(player.zones.fair, "les portes ne demandent aucune quête")
				for _, npc in { "sket", "pigeon", "mamie" } do
					T.expect(not Talk.say(sim, player, Story, "finish", npc), "rien à rendre")
				end
			end
		)

		T.it("un bus colorié trop tôt n'est ni payé ni perdu : il la valide dès l'accord", function()
			local sim, player = setup("mamieBus")
			player.quests = Quests.new()
			decor(player, "bus").fill = 1
			run(sim, 1)
			T.expectEqual(#player.collection.gifts, 0)
			T.expect(Talk.say(sim, player, Story, "accept", "mamie"))
			T.expect(of(player).isReady)
			visit(sim, player)
			T.expectEqual(#player.collection.gifts, 1)
		end)

		T.it("plusieurs quêtes commencées reviennent d'une sauvegarde, chacune avec ses cases", function()
			local state = Quests.new()
			Quests.restore(state, {
				sketRamp = { done = true, count = 0 },
				sketSkates = { count = 1, accepted = true },
				mamieBus = { done = true, count = 0 },
				mamieReds = { count = 2, accepted = true },
				pigeonThree = { count = 0, accepted = false },
			})
			local player = { quests = state }
			T.expectEqual(Talk.of(player, "sket").count, 1)
			T.expectEqual(Talk.of(player, "mamie").count, 2)
			T.expect(not Talk.of(player, "pigeon").isAccepted)
		end)

		T.it("publiées en un texte que le client relit : les quêtes acceptées, celles à rendre en haut", function()
			local sim, player = setup("mamieReds")
			player.quests.done.sketBoombox, player.quests.done.sketPages = nil, nil
			T.expect(Talk.say(sim, player, Story, "accept", "sket"))
			sim:paint(player, find(player, "rat"), 1e6, "scribble", GRUMPF)
			local text = Quests.describe(player.quests)
			local list = QuestBook.accepted(QuestBook.read(text))
			T.expectEqual(#list, 2)
			T.expectEqual(list[1].quest.id, "sketPages")
			T.expectEqual(list[2].quest.id, "mamieReds")
			T.expectEqual(`{list[2].count}/{list[2].target}`, "1/3")
			player.pagesTurned = 2
			for _, kind in { "skull", "skate" } do
				sim:paint(player, find(player, kind), 1e6, "scribble", GRUMPF)
			end
			run(sim, 0.1)
			T.expect(Quests.describe(player.quests) ~= text, "résumé refait")
			player.quests.active.sketPages.isReady, player.quests.isChanged = false, true
			list = QuestBook.accepted(QuestBook.read(Quests.describe(player.quests)))
			T.expect(list[1].quest.id == "mamieReds" and list[1].isReady, "à rendre : en haut")
			T.expectEqual(list[1].count, 3)
			T.expectEqual(next(QuestBook.read(nil)), nil)
			T.expectEqual(next(QuestBook.read("n'importe quoi;=;a=b:c")), nil)
		end)
	end)

	T.describe("Quête 6 : le bus de Mamie Bombe", function()
		T.it("600 encre, une boulette ; on lui parle sans bouger de devant le bus", function()
			local sim, player = setup("mamieBus")
			player.wallet.Ink = 700
			player.x, player.z = BUS.x, BUS.z + BUS.radius + Balance.stroke.offset
			for _ = 1, Balance.sceneryStrokes do
				T.expect(not of(player).isReady)
				sim:stroke(1, player.x, player.z, 0, -1)
				run(sim, Balance.stroke.interval + 0.05)
			end
			T.expectEqual(decor(player, "bus").fill, 1)
			T.expectEqual(decor(player, "bus").spent, 600)
			run(sim, 0.1)
			T.expect(Story.canTalk("mamie", Quests.book(player.quests), player.x, player.z), "sans la marge du serveur")
			T.expect(sim:talk(1, "finish", "mamieBus"))
			T.expectEqual(table.concat(player.collection.gifts, ","), "any")
			T.expectEqual(of(player).id, "mamieReds")
		end)

		T.it("un bus déjà colorié la valide, en lui parlant", function()
			local sim, player = setup("mamieBus")
			decor(player, "bus").fill = 1
			run(sim, 0.1)
			T.expect(of(player).isReady)
			T.expectEqual(#player.collection.gifts, 0, "pas à distance")
			visit(sim, player)
			T.expectEqual(#player.collection.gifts, 1)
		end)
	end)

	T.describe("Le bus-cuve", function()
		-- Cette méthode permet de verser 1 000 encre en un point ; renvoie les pièces, la durée, et la cuve annoncée.
		local function pour(spot, isColored: boolean)
			local sim, player = setup("sketRamp")
			decor(player, "bus").fill = if isColored then 1 else 0.99
			player.wallet.Ink = 1000
			player.x, player.z = spot.x, spot.z
			local start, vat = sim.now, nil
			while player.wallet.Ink > 0 and sim.now - start < 6 do
				sim:step(STEP)
			end
			for _, event in sim:drainEvents() do
				vat = if event.type == "poured" then event.vat else vat
			end
			return player.wallet.Coins, sim.now - start, vat, sim
		end

		T.it("refuse l'encre tant qu'il n'est pas fini de colorier", function()
			local coins, _, vat = pour(POUR, false)
			T.expectEqual(coins, 0)
			T.expectEqual(vat, nil)
		end)

		T.it(
			"colorié, il vaut la cuve de l'atelier : même gain, même durée, même sans avoir fait la quête",
			function()
				local coins, seconds, vat = pour(POUR, true)
				local shopCoins, shopSeconds, shopVat = pour(Layout.WORKSHOPS[3], true)
				T.expectEqual(coins, 1000 * Balance.testCoinMultiplier)
				T.expectEqual(coins, shopCoins)
				T.expectEqual(seconds, shopSeconds)
				T.expectEqual(vat, "bus")
				T.expectEqual(shopVat, "home")
			end
		)

		T.it("on n'y achète rien", function()
			local coins, _, _, sim = pour(POUR, true)
			local ok, reason = sim:request(1, "buy", "pot")
			T.expect(not ok)
			T.expectEqual(reason, "far")
			T.expectEqual(sim.players[1].wallet.Coins, coins)
		end)

		T.it("on n'y verse depuis aucune page, et des quais c'est bien plus court que l'atelier", function()
			for _, field in Fields.LIST do
				T.expect(Fields.distance(field, POUR.x, POUR.z) > POUR.radius, `depuis {field.id} : il faut sortir`)
			end
			local quay, shop = Fields.find("quay"), Layout.WORKSHOPS[4]
			local toShop = math.sqrt((quay.x - shop.x) ^ 2 + (quay.z - shop.z) ^ 2)
			T.expect(math.sqrt((quay.x - POUR.x) ^ 2 + (quay.z - POUR.z) ^ 2) < toShop / 2, "deux fois plus court")
			T.expectEqual(Layout.nearestVat(quay.x, quay.z, true, 4), "bus")
			T.expectEqual(Layout.nearestVat(quay.x, quay.z, false, 4), "home", "pas encore colorié")
			T.expectEqual(Layout.nearestVat(40, 40, true, 4), "home")
		end)

		T.it("zone fermée : le bus, même colorié, ne prend rien", function()
			local sim, player = setup("sketRamp")
			decor(player, "bus").fill, player.wallet.Ink, player.zones.docks = 1, 100, nil
			player.x, player.z = POUR.x, POUR.z
			run(sim, 3)
			T.expectEqual(player.wallet.Ink, 100)
			T.expectEqual(player.wallet.Coins, 0)
		end)
	end)

	T.describe("Quête 7 : des rouges finis par des rouges", function()
		T.it("ni le joueur, ni un bleu, ni un violet, ni la pluie, ni un dessin bleu, ni une zone", function()
			local sim, player = setup("mamieReds")
			sim:paint(player, find(player, "skull"), 1e6, "brush")
			sim:paint(player, find(player, "skate"), 1e6, "scribble", BLOT)
			sim:paint(player, find(player, "rat"), 1e6, "scribble", PLUME)
			run(sim, 6)
			sim:paint(player, find(player, "skull"), 1e6, "rain")
			sim:paint(player, find(player, "eye"), 1e6, "scribble", GRUMPF)
			for index = Page.SLOTS + 1, Page.SLOTS + Drawings.BIG_ZONES do
				if Page.inkOf(player.page.items[index]) == 1 then
					sim:paint(player, index, 1e6, "scribble", GRUMPF)
					break
				end
			end
			T.expectEqual(of(player).count, 0)
			-- Un coup d'un rouge, lui, compte
			sim:paint(player, find(player, "rat"), 1e6, "move", GRUMPF)
			T.expectEqual(of(player).count, 1)
		end)

		T.it("trois : 3 000 pièces, et elle retrouve son bras pour toujours", function()
			local sim, player = setup("mamieReds")
			for count, kind in { "skull", "skate", "rat" } do
				sim:paint(player, find(player, kind), 1e6, "scribble", GRUMPF)
				T.expectEqual(of(player).count, count)
			end
			player.wallet.Coins = 0
			visit(sim, player)
			T.expectEqual(player.wallet.Coins, 3000 * Balance.testCoinMultiplier)
			T.expectEqual(select(2, Story.progress("mamie", { mamieBus = { state = "done", count = 0 } })), nil)
			T.expectEqual(select(2, Story.progress("mamie", Quests.book(player.quests))), "armed")
		end)

		T.it("la page contient toujours assez de rouges, quelle que soit la graine", function()
			for seed = 1, 20 do
				local sim, player = setup("mamieReds", seed)
				for index = 1, Page.SLOTS do
					local item = player.page.items[index]
					if Drawings.KINDS[item.kind].ink == 1 then
						item.kind = if item.class == "small" then "eye" else "shark"
					end
				end
				run(sim, 3)
				local count = 0
				for kind, present in player.page:countKinds() do
					count += if Drawings.KINDS[kind].ink == 1 then present else 0
				end
				T.expect(count >= 3, `graine {seed} : {count}`)
			end
		end)
	end)

	T.describe("Les rouges, où qu'on aille", function()
		T.it("aux docks, à deux pas de Mamie, il y a toujours trois rouges à finir", function()
			for _, id in { "quay", "deck" } do
				for seed = 1, 12 do
					local value = seed
					local page = Page.new(function()
						value = (value * 1103515245 + 12345) % 2147483648
						return value / 2147483648
					end, Fields.find(id))
					page:finishDrawing(0)
					page:want({ { kinds = Story.find("mamieReds").needs, count = 3 } }, 0, page.field.x, page.field.z)
					local count = page:countKinds()
					local reds = (count.anchor or 0) + (count.octopus or 0)
					T.expect(reds >= 3, `{id}, graine {seed} : {reds}`)
				end
			end
		end)
	end)

	T.describe("Quêtes 8 et 9", function()
		T.it("8 : payés double, sur une même page ; une page tournée remet à zéro, puis 4 000 pièces", function()
			local sim, player = setup("mamieDoubles")
			local target = Quests.target(of(player).quest)
			for _ = 1, target - 1 do
				sim:emit({ type = "pop", playerId = 1, double = true })
			end
			sim:emit({ type = "pop", playerId = 1, double = false })
			T.expectEqual(of(player).count, target - 1)
			turnPage(sim, player)
			T.expectEqual(of(player).count, 0)
			for _ = 1, target do
				sim:emit({ type = "pop", playerId = 1, double = true })
			end
			player.wallet.Coins = 0
			visit(sim, player)
			T.expectEqual(player.wallet.Coins, 4000 * Balance.testCoinMultiplier)
			T.expectEqual(#player.collection.gifts, 0)
		end)

		T.it("9 : les cases suivent les boombox, parts de pizza comprises, et se décochent avec elles", function()
			local sim, player = setup("sketBoombox")
			sim:addBeat(player, 0, 0, 2, "truck")
			run(sim, 0.1)
			T.expectEqual(of(player).count, 2)
			run(sim, Balance.beat.seconds + 0.1)
			T.expectEqual(of(player).count, 0, "le silence les décoche")
			T.expect(not sim:addBeat(player, 0, 0, 2, "truck"), "le calme : on souffle")
			run(sim, Balance.beat.rest[1])
			sim:addBeat(player, 0, 0, 2, "truck")
			sim:paint(player, find(player, "boombox"), 1e6, "brush")
			run(sim, 0.1)
			T.expect(of(player).isReady)
			run(sim, Balance.beat.seconds + 1)
			T.expect(of(player).isReady, "gagnée, elle le reste")
		end)

		T.it("la méga rampe ne se peint pas : elle se colorie quand la quête 9 est rendue", function()
			local sim, player = setup("sketBoombox")
			local ramp = Layout.SCENERY[Layout.SCENERY_INDEX.ramp3]
			player.wallet.Ink = 500
			player.x, player.z = ramp.x, ramp.z + ramp.radius + Balance.stroke.offset
			sim:stroke(1, player.x, player.z, 0, -1)
			T.expectEqual(player.wallet.Ink, 500, "elle ne boit rien")
			T.expectEqual(decor(player, "ramp3").fill, 0)
			sim:addBeat(player, 0, 0, 3)
			player.x, player.z = 0, 20
			run(sim, 0.1)
			T.expectEqual(decor(player, "ramp3").fill, 0, "pas avant de l'avoir rendue")
			player.wallet.Coins = 0
			visit(sim, player)
			T.expectEqual(player.wallet.Coins, 5000 * Balance.testCoinMultiplier)
			T.expectEqual(decor(player, "ramp3").fill, 1)
			T.expectEqual(of(player).id, "sketTrains", "la suite l'envoie à la fête (ExploreQuests)")
			turnPage(sim, player)
			T.expectEqual(#player.stats.quests, 1, "et rien ne plante")
		end)
	end)

	T.describe("La méga rampe et la boucle du quai", function()
		local mega, dock = Layout.SCENERY[Layout.SCENERY_INDEX.ramp3], Layout.SCENERY[Layout.SCENERY_INDEX.ramp4]
		-- Demi-passage entre ses tours, et de combien le joueur dévie en se dirigeant pendant tout le vol
		local half = Balance.boost.halfWidth * mega.scale

		T.it(
			"d'où qu'on la prenne et où qu'on se dirige, on retombe sur les planches, loin de tout décor",
			function()
				for _, x in { mega.x - half, mega.x, mega.x + half } do
					local launch = Boost.launch(mega, -1, { docks = true }, x, mega.z)
					-- Un peu plus longtemps que prévu : les planches sont plus basses que son élan, et le client suit à l'image près
					local seconds = launch.seconds + 0.1
					local drift = Balance.boost.steer * seconds
					for _, steer in { { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
						local landX = x + launch.x * seconds + steer[1] * drift
						local landZ = mega.z + launch.z * seconds + steer[2] * drift
						local name = `de {x}, dirigé {steer[1]}, {steer[2]} : {landX}, {landZ}`
						T.expect(Layout.onQuay(landX - 1.5, landZ) and Layout.onQuay(landX + 1.5, landZ), name)
						T.expect(Layout.onQuay(landX, landZ - 1.5) and Layout.onQuay(landX, landZ + 1.5), name)
						for _, spot in Layout.SCENERY do
							local gap = math.sqrt((landX - spot.x) ^ 2 + (landZ - spot.z) ^ 2)
							-- Le bord d'une rampe : 11,8 studs de tours
							T.expect(gap > math.max(spot.radius, 12) + 1.5, `sur {spot.id}, {name}`)
						end
					end
				end
			end
		)

		T.it("le vol est plus haut et plus long que tous les autres, et passe loin au-dessus de l'eau", function()
			local launch = Boost.launch(mega, -1)
			T.expect(launch.seconds > Boost.launch(dock, 1).seconds)
			for z = Layout.RIVER.z - Layout.RIVER.halfWidth, Layout.RIVER.z + Layout.RIVER.halfWidth do
				local t = (z - mega.z) / launch.z
				T.expect(launch.y * t - Balance.boost.gravity * t * t / 2 > 30, `à z = {z}`)
			end
		end)

		T.it("vers la page, elle garde l'élan ordinaire", function()
			local launch = Boost.launch(mega, 1)
			T.expect(Layout.onPage(launch.landX, launch.landZ, 8), `{launch.landX}, {launch.landZ}`)
			T.expectNear(launch.seconds, Boost.launch(Layout.SCENERY[1], 1).seconds, 0.001)
		end)

		T.it("quais fermés : elle ne fait passer personne par-dessus la vitre", function()
			local open = { downtown = true }
			local launch = Boost.launch(mega, -1, open)
			T.expect(launch.landZ > Layout.RIVER.z + Layout.RIVER.halfWidth, `{launch.landZ}`)
			T.expect(Boost.leap(mega, -1, { downtown = true, docks = true }) ~= nil)
			T.expectEqual(Boost.leap(mega, -1, open), nil)
			T.expect(Boost.leap(dock, 1, open) ~= nil, "du quai, on rentre toujours")
		end)

		T.it(
			"l'aller et le retour s'enchaînent : moins de 70 studs à pied entre les deux, de chaque côté",
			function()
				local go, back = Boost.launch(mega, -1), Boost.launch(dock, 1)
				-- On prend la rampe du quai par son dos, au nord, et la méga rampe par sa façade, au sud
				local toDock = math.sqrt((go.landX - dock.x) ^ 2 + (go.landZ - (dock.z - 6)) ^ 2)
				local toMega = math.sqrt((back.landX - mega.x) ^ 2 + (back.landZ - (mega.z + 8)) ^ 2)
				T.expect(toDock < 70, `{toDock}`)
				T.expect(toMega < 70, `{toMega}`)
			end
		)

		T.it("peindre le bord de la page ne la réveille pas : le pinceau ne l'atteint que de tout près", function()
			for x = 0, Layout.PAGE.halfX do
				local index = Layout.sceneryAt(x, -Layout.PAGE.halfZ - Balance.stroke.offset, Balance.sceneryReach)
				T.expect(index ~= Layout.SCENERY_INDEX.ramp3, `depuis {x}`)
			end
		end)

		T.it("le serveur voit le même vol que le client, et le dit aux autres joueurs", function()
			local sim, player = setup("sketBoombox")
			decor(player, "ramp3").fill = 1
			player.x, player.z = mega.x + 4, mega.z + 0.4
			run(sim, STEP)
			sim:drainEvents()
			player.z = mega.z - 0.4
			run(sim, STEP)
			local boost = nil
			for _, event in sim:drainEvents() do
				boost = if event.type == "boost" then event else boost
			end
			T.expect(boost ~= nil and boost.side == -1)
			T.expectNear(boost.seconds, Boost.launch(mega, -1).seconds, 0.001)
		end)
	end)

	T.describe("Sauvegardes d'avant Mamie", function()
		-- Cette méthode permet de faire revenir un joueur qui a rendu sa tête à Pigeon, avec le décor `scenery`.
		local function load(scenery)
			local raw = { version = 1, coins = 900, pagesTurned = 9, welcomed = true, scenery = scenery, quests = {} }
			for _, id in { "sketRamp", "sketSkates", "sketPages", "pigeonBridge", "pigeonGum" } do
				raw.quests[id] = { done = true }
			end
			local progress, data, repairs = SaveFormat.read(raw)
			T.expectEqual(#repairs, 0, "rien à réparer")
			local sim = Sim.new(function()
				return 0.5
			end)
			local player = sim:addPlayer(1)
			SaveFormat.restore(sim, player, progress)
			run(sim, 0.1)
			return player, SaveFormat.write(data, player)
		end

		T.it("ni bus ni méga rampe : Mamie demande son bus, tout de suite", function()
			local player = load({})
			player.asker = "mamie"
			T.expectEqual(of(player).id, "mamieBus")
			T.expect(not of(player).isReady)
			T.expectEqual(decor(player, "ramp3").fill, 0)
		end)

		T.it("bus et méga rampe déjà payés : ils restent, et le bus sert de cuve tout de suite", function()
			local player, saved = load({ bus = { spent = 600, fill = 1 }, ramp3 = { spent = 300, fill = 1 } })
			player.asker, player.zones.docks = "mamie", true
			T.expect(not of(player).isAccepted, "elle la propose, prête dès l'accord")
			T.expect(Quests.accept(player.quests, "mamie", player) and of(player).isReady)
			T.expectEqual(decor(player, "ramp3").fill, 1)
			T.expectEqual(saved.scenery.ramp3.fill, 1)
			T.expectEqual(saved.scenery.ramp3.spent, 300)
		end)

		T.it("méga rampe commencée : elle garde ses couleurs et son encre, et attend la quête", function()
			local player, saved = load({ ramp3 = { spent = 120, fill = 0.4 } })
			T.expectEqual(decor(player, "ramp3").fill, 0.4)
			T.expectEqual(saved.scenery.ramp3.spent, 120)
		end)
	end)

	T.describe("Sa place et celle du silo", function()
		T.it("on lui parle d'où l'on peint le bus et d'où l'on y verse, jamais depuis la page", function()
			for _, zone in { MAMIE, MAMIE.desk } do
				for _, field in Fields.LIST do
					T.expect(Fields.distance(field, zone.x, zone.z) > zone.radius, `depuis {field.id}`)
				end
			end
			T.expect(Layout.inside(MAMIE.desk, MAMIE.x, MAMIE.z))
			for angle = 0, 350, 10 do
				local x = POUR.x + math.cos(math.rad(angle)) * POUR.radius
				local z = POUR.z + math.sin(math.rad(angle)) * POUR.radius
				T.expect(Layout.inside(MAMIE.desk, x, z), `au bord du rond, à {angle}°`)
			end
			T.expect(Layout.inside(MAMIE.desk, BUS.x, BUS.z + BUS.radius + Balance.stroke.offset - 1))
		end)

		T.it("le silo tient sur les planches, à l'écart du bus et de la page du quai", function()
			local silo = Layout.SILO
			local half = silo.width * 0.42
			local reach = half * math.sin(math.rad(silo.turn)) + 5.5
			T.expect(silo.z - reach > Layout.QUAY.north and silo.z + reach < Layout.QUAY.south, "sur les planches")
			T.expect(silo.x - half > Layout.QUAY.minX, `{silo.x - half}`)
			T.expect(math.sqrt((silo.x - BUS.x) ^ 2 + (silo.z - BUS.z) ^ 2) > half + BUS.radius, "à côté du bus")
			for _, field in Fields.LIST do
				T.expect(Fields.distance(field, silo.x, silo.z) > half, field.id)
			end
		end)
	end)
end
