local Talk = require("../lib/Talk")

return function(T, Loader)
	local loader = Loader.new()
	local Album = loader:require("src/shared/Album")
	local Balance = loader:require("src/shared/Balance")
	local Boost = loader:require("src/shared/Boost")
	local Drawings = loader:require("src/shared/Drawings")
	local Fields = loader:require("src/shared/Fields")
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

	-- Cette méthode permet de préparer un joueur sans troupe, page dessinée, dont la quête en cours est `id`, acceptée si elle est ouverte ; `pages` : celles qu'il a
	-- tournées, juste assez pour l'ouvrir sinon.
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
		player.pagesTurned = pages or Story.find(id).opensAt or 0
		Quests.restore(player.quests, {}, player.pagesTurned)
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

	T.describe("Quêtes ouvertes par pages tournées", function()
		T.it("6, 7, 8 et 9 à 6, 7, 8 et 10 pages ; les premières tout de suite", function()
			local pages = {}
			for _, quest in QuestList do
				table.insert(pages, quest.opensAt or 0)
			end
			T.expectEqual(table.concat(pages, " "), "0 0 0 0 0 6 7 8 10")
		end)

		T.it("avant sa page, rien ne se compte, rien ne se demande à la page, rien ne se rend", function()
			local sim, player = setup("mamieReds", 7, 6)
			T.expect(not player.quests.isOpen)
			T.expectEqual(Quests.wanted(player.quests), nil)
			for _, kind in { "skull", "skate", "rat" } do
				sim:paint(player, find(player, kind), 1e6, "scribble", GRUMPF)
			end
			visit(sim, player)
			T.expectEqual(player.quests.count, 0)
			T.expectEqual(#player.stats.quests, 0)
			turnPage(sim, player)
			T.expectEqual(player.pagesTurned, 7)
			T.expect(player.quests.isOpen, "la page qui tourne l'ouvre")
			T.expect(not player.quests.isAccepted)
			visit(sim, player)
			sim:paint(player, find(player, "skull"), 1e6, "scribble", GRUMPF)
			T.expectEqual(player.quests.count, 1)
		end)

		T.it("un bus colorié trop tôt n'est ni payé ni perdu : il la valide quand elle s'ouvre", function()
			local sim, player = setup("mamieBus", 7, 5)
			decor(player, "bus").fill = 1
			visit(sim, player)
			T.expect(not player.quests.isReady)
			T.expectEqual(#player.collection.gifts, 0)
			turnPage(sim, player)
			visit(sim, player)
			T.expect(player.quests.isReady, "dès l'accord")
			visit(sim, player)
			T.expectEqual(#player.collection.gifts, 1)
		end)

		T.it("rendre une quête ouvre aussitôt la suivante si ses pages sont déjà tournées", function()
			local sim, player = setup("mamieBus", 7, 9)
			decor(player, "bus").fill = 1
			visit(sim, player)
			T.expectEqual(player.quests.quest.id, "mamieReds")
			T.expect(player.quests.isOpen)
		end)

		T.it("une quête déjà commencée dans une sauvegarde reste ouverte, même s'il manque des pages", function()
			local state = Quests.new()
			for _, id in { "sketRamp", "sketSkates", "sketPages", "pigeonThree", "pigeonGum", "mamieBus" } do
				state.done[id] = true
			end
			Quests.restore(state, { mamieReds = { done = false, count = 2 } }, 6)
			T.expect(state.isOpen)
			T.expectEqual(state.count, 2)
			Quests.restore(state, {}, 6)
			state.count = 0
			local fresh = Quests.new()
			fresh.done = state.done
			Quests.restore(fresh, {}, 6)
			T.expect(not fresh.isOpen, "jamais commencée, elle attend")
		end)
	end)

	T.describe("Quête 6 : le bus de Mamie Bombe", function()
		T.it("600 encre, une boulette ; on lui parle sans bouger de devant le bus", function()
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
			run(sim, 0.1)
			T.expect(Story.canTalk("mamie", "mamieBus", player.x, player.z), "sans la marge du serveur")
			T.expect(sim:talk(1, "finish", "mamieBus"))
			T.expectEqual(table.concat(player.collection.gifts, ","), "any")
			T.expectEqual(player.quests.quest.id, "mamieReds")
		end)

		T.it("un bus déjà colorié la valide, en lui parlant", function()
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
				local shopCoins, shopSeconds, shopVat = pour(Layout.WORKSHOPS[4], true)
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

		T.it("ni bus ni méga rampe : Mamie demande son bus", function()
			local player = load({})
			T.expectEqual(player.quests.quest.id, "mamieBus")
			T.expect(not player.quests.isReady)
			T.expectEqual(decor(player, "ramp3").fill, 0)
		end)

		T.it("pages déjà tournées : personne ne le fait attendre", function()
			T.expect(load({}).quests.isOpen)
		end)

		T.it("bus et méga rampe déjà payés : ils restent, et le bus sert de cuve tout de suite", function()
			local player, saved = load({ bus = { spent = 600, fill = 1 }, ramp3 = { spent = 300, fill = 1 } })
			T.expect(player.quests.isOpen and not player.quests.isAccepted, "elle la propose, prête dès l'accord")
			T.expect(Quests.accept(player.quests, player) and player.quests.isReady)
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
