return function(T, Loader)
	local loader = Loader.new()
	local Album = loader:require("src/shared/Album")
	local Balance = loader:require("src/shared/Balance")
	local Drawings = loader:require("src/shared/Drawings")
	local Layout = loader:require("src/shared/Layout")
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

	-- Cette méthode permet de préparer un joueur sans troupe, page dessinée, dont la quête en cours est `id`.
	local function setup(id: string, seed: number?)
		local value = seed or 7
		local sim = Sim.new(function()
			value = (value * 1103515245 + 12345) % 2147483648
			return value / 2147483648
		end)
		local player = sim:addPlayer(1)
		player.welcome, player.scribbles = nil, {}
		player.wallet.PotTier = 4
		for _, quest in QuestList do
			if quest.id == id then
				break
			end
			player.quests.done[quest.id] = true
		end
		Quests.restore(player.quests, {})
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

	-- Cette méthode permet de passer voir celui qui a demandé, puis de repartir.
	local function visit(sim, player)
		local quest = player.quests.quest
		local spot = Story.place(quest.npc, quest.id)
		player.x, player.z = spot.x, spot.z
		run(sim, 0.1)
		player.x, player.z = 0, 20
		run(sim, Balance.quests.pauseSeconds + 0.1)
	end

	T.describe("Quête 6 : le bus de Mamie Bombe", function()
		T.it("600 encre, une boulette, rendue sans bouger de devant le bus", function()
			local sim, player = setup("mamieBus")
			player.wallet.Ink = 700
			player.x, player.z = BUS.x, BUS.z + BUS.radius + Balance.stroke.offset
			for _ = 1, Balance.sceneryStrokes do
				T.expect(not player.quests.isReady)
				sim:stroke(1, player.x, player.z, 0, -1)
				run(sim, Balance.stroke.interval + 0.05)
			end
			T.expectEqual(decor(player, "bus").fill, 1)
			T.expectEqual(decor(player, "bus").spent, 600)
			T.expectEqual(table.concat(player.collection.gifts, ","), "any")
			T.expectEqual(player.quests.quest.id, "mamieReds")
		end)

		T.it("un bus déjà colorié la valide, en passant devant elle", function()
			local sim, player = setup("mamieBus")
			decor(player, "bus").fill = 1
			run(sim, 0.1)
			T.expect(player.quests.isReady)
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
				local shopCoins, shopSeconds, shopVat = pour(Layout.POUR, true)
				T.expectEqual(coins, 1000 * Balance.testCoinMultiplier)
				T.expectEqual(coins, shopCoins)
				T.expectEqual(seconds, shopSeconds)
				T.expectEqual(vat, "bus")
				T.expectEqual(shopVat, "pour")
			end
		)

		T.it("on n'y achète rien", function()
			local coins, _, _, sim = pour(POUR, true)
			local ok, reason = sim:request(1, "buy", "pot")
			T.expect(not ok)
			T.expectEqual(reason, "far")
			T.expectEqual(sim.players[1].wallet.Coins, coins)
		end)

		T.it("on n'y verse jamais depuis la page, et c'est bien plus court que l'atelier", function()
			T.expect(POUR.z + POUR.radius < -Layout.PAGE.halfZ, "il faut sortir")
			T.expect(POUR.z + POUR.radius > -Layout.PAGE.halfZ - 5, "de quelques pas")
			T.expectEqual(Layout.nearestVat(0, -20, true), "bus")
			T.expectEqual(Layout.nearestVat(0, -20, false), "pour", "pas encore colorié")
			T.expectEqual(Layout.nearestVat(40, 40, true), "pour")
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
			T.expectEqual(player.quests.count, 0)
			-- Un coup d'un rouge, lui, compte
			sim:paint(player, find(player, "rat"), 1e6, "move", GRUMPF)
			T.expectEqual(player.quests.count, 1)
		end)

		T.it("trois : 1 000 pièces, et elle retrouve son bras pour toujours", function()
			local sim, player = setup("mamieReds")
			for count, kind in { "skull", "skate", "rat" } do
				sim:paint(player, find(player, kind), 1e6, "scribble", GRUMPF)
				T.expectEqual(player.quests.count, count)
			end
			player.wallet.Coins = 0
			visit(sim, player)
			T.expectEqual(player.wallet.Coins, 1000 * Balance.testCoinMultiplier)
			local _, before = Story.progress("mamie", "mamieReds")
			T.expectEqual(before, nil)
			for _, id in { "mamieDoubles", "sketBoombox", "" } do
				local _, pose = Story.progress("mamie", id)
				T.expectEqual(pose, "armed", id)
			end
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

		T.it("dit qui manque à l'équipe : celui du carnet d'abord, sinon celui de l'atelier", function()
			-- Cette méthode permet de lire un carnet écrit à la main.
			local function read(team: string, carnet: string)
				return Album.read(function(name)
					return ({ Slots = 2, Team = team, Carnet = carnet } :: any)[name]
				end)
			end
			T.expectEqual(Album.missing(read("blot,grumpf", "blot=1,grumpf=1"), 1), nil)
			local id, isOwned = Album.missing(read("blot,zippy", "blot=1,zippy=1,krok=2"), 1)
			T.expectEqual(id, "krok")
			T.expect(isOwned)
			id, isOwned = Album.missing(read("blot,zippy", "blot=1,zippy=1"), 1)
			T.expectEqual(id, "grumpf")
			T.expect(not isOwned)
		end)
	end)

	T.describe("Quêtes 8 et 9", function()
		T.it("8 : payés double, sur une même page ; une page tournée remet à zéro, puis une boulette", function()
			local sim, player = setup("mamieDoubles")
			local target = Quests.target(player.quests.quest)
			for _ = 1, target - 1 do
				sim:emit({ type = "pop", playerId = 1, double = true })
			end
			sim:emit({ type = "pop", playerId = 1, double = false })
			T.expectEqual(player.quests.count, target - 1)
			turnPage(sim, player)
			T.expectEqual(player.quests.count, 0)
			for _ = 1, target do
				sim:emit({ type = "pop", playerId = 1, double = true })
			end
			visit(sim, player)
			T.expectEqual(table.concat(player.collection.gifts, ","), "any")
		end)

		T.it("9 : les cases suivent les boombox, parts de pizza comprises, et se décochent avec elles", function()
			local sim, player = setup("sketBoombox")
			sim:addBeat(player, 0, 0, 2, "truck")
			run(sim, 0.1)
			T.expectEqual(player.quests.count, 2)
			run(sim, Balance.beat.seconds + 0.1)
			T.expectEqual(player.quests.count, 0, "le silence les décoche")
			sim:addBeat(player, 0, 0, 2, "truck")
			sim:paint(player, find(player, "boombox"), 1e6, "brush")
			run(sim, 0.1)
			T.expect(player.quests.isReady)
			run(sim, Balance.beat.seconds + 1)
			T.expect(player.quests.isReady, "gagnée, elle le reste")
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
			T.expectEqual(player.wallet.Coins, 1500 * Balance.testCoinMultiplier)
			T.expectEqual(decor(player, "ramp3").fill, 1)
			T.expectEqual(player.quests.quest, nil, "plus rien à demander")
			turnPage(sim, player)
			T.expectEqual(#player.stats.quests, 1, "et rien ne plante")
		end)
	end)

	T.describe("Sauvegardes d'avant Mamie", function()
		-- Cette méthode permet de faire revenir un joueur qui a fini la quête du pont, avec le décor `scenery`.
		local function load(scenery)
			local raw = { version = 1, coins = 900, pagesTurned = 9, welcomed = true, scenery = scenery, quests = {} }
			for _, id in { "sketRamp", "sketSkates", "sketPages", "pigeonBridge" } do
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

		T.it("ni bus ni méga rampe : Mamie demande son bus", function()
			local player = load({})
			T.expectEqual(player.quests.quest.id, "mamieBus")
			T.expect(not player.quests.isReady)
			T.expectEqual(decor(player, "ramp3").fill, 0)
		end)

		T.it("bus et méga rampe déjà payés : ils restent, et le bus sert de cuve tout de suite", function()
			local player, saved = load({ bus = { spent = 600, fill = 1 }, ramp3 = { spent = 300, fill = 1 } })
			T.expect(player.quests.isReady)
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
		-- Cette méthode permet de situer à l'horizon, vu de (x, z), une façade de `half` studs de part et d'autre de son milieu.
		local function span(eye, spot, half: number): (number, number)
			local turn = math.rad(spot.turn)
			local low, high = math.huge, -math.huge
			for _, side in { -1, 1 } do
				local x, z = spot.x + side * half * math.cos(turn), spot.z - side * half * math.sin(turn)
				local angle = math.deg(math.atan2(x - eye.x, eye.z - z))
				low, high = math.min(low, angle), math.max(high, angle)
			end
			return low, high
		end

		T.it("on lui rend ses quêtes d'où l'on peint le bus et d'où l'on y verse, jamais depuis la page", function()
			for _, zone in { MAMIE, MAMIE.desk } do
				T.expect(zone.z + zone.radius < -Layout.PAGE.halfZ, `{zone.z + zone.radius}`)
			end
			T.expect(Layout.inside(MAMIE.desk, MAMIE.x, MAMIE.z))
			T.expect(Layout.inside(MAMIE.desk, POUR.x, POUR.z))
			T.expect(Layout.inside(MAMIE.desk, BUS.x, BUS.z + BUS.radius + Balance.stroke.offset - 1))
		end)

		T.it("de la page, le silo ne cache ni le bus, ni le panier, et tient sur la rive", function()
			local silo, hoop = Layout.SILO, Layout.SCENERY[Layout.SCENERY_INDEX.hoop]
			for _, eye in { { x = 0, z = 70.5 }, { x = 0, z = 24.5 }, { x = -40, z = 24.5 }, { x = 40, z = 24.5 } } do
				local left, right = span(eye, silo, silo.width * 0.42)
				local busLeft = span(eye, BUS, 12.5)
				local _, hoopRight = span(eye, hoop, 10)
				T.expect(right < busLeft + 1, `de {eye.x}, {eye.z} : silo jusqu'à {right}, bus dès {busLeft}`)
				T.expect(left > hoopRight - 1, `de {eye.x}, {eye.z} : silo dès {left}, panier jusqu'à {hoopRight}`)
			end
			local back = silo.z - silo.width * 0.42 * math.sin(math.rad(silo.turn)) - 5.5
			T.expect(back > Layout.RIVER.z + Layout.RIVER.halfWidth, `{back}`)
		end)
	end)
end
