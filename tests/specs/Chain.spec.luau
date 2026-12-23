local Talk = require("../lib/Talk")

-- Les neuf quêtes dans l'ordre, sur une seule partie et par de vrais gestes (pinceau, troupe, marche), puis la reprise d'une sauvegarde.
return function(T, Loader)
	local loader = Loader.new()
	local Balance = loader:require("src/shared/Balance")
	local Boost = loader:require("src/shared/Boost")
	local Drawings = loader:require("src/shared/Drawings")
	local Layout = loader:require("src/shared/Layout")
	local QuestList = loader:require("src/shared/QuestList")
	local Story = loader:require("src/shared/Story")
	local Page = loader:require("src/server/Page")
	local SaveFormat = loader:require("src/server/SaveFormat")
	local Sim = loader:require("src/server/Sim")

	local STEP = 1 / 30
	local GRUMPF, BLOT = { id = "grumpf", ink = 1 }, { id = "blot", ink = 2 }

	-- Cette méthode permet de faire avancer la partie par petits pas.
	local function run(sim, seconds: number)
		for _ = 1, math.round(seconds / STEP) do
			sim:step(STEP)
		end
	end

	-- Cette méthode permet de lancer une partie au hasard reproductible, avec un joueur sans troupe sur sa page.
	local function start(seed: number)
		local value = seed
		local sim = Sim.new(function()
			value = (value * 1103515245 + 12345) % 2147483648
			return value / 2147483648
		end)
		local player = sim:addPlayer(1)
		player.welcome, player.scribbles = nil, {}
		player.wallet.PotTier = #Balance.pots
		player.x, player.z = 0, 20
		run(sim, 3)
		return sim, player
	end

	-- Cette méthode permet de tourner la page autant qu'il faut pour en avoir `pages` derrière soi.
	local function turnTo(sim, player, pages: number)
		while player.pagesTurned < pages do
			for index = Page.SLOTS + 1, Page.SLOTS + Drawings.BIG_ZONES do
				sim:paint(player, index, 1e6, "brush")
			end
			run(sim, 5)
		end
	end

	-- Cette méthode permet de colorier un décor au pinceau, depuis sa façade, avec `ink` dans les pots.
	local function color(sim, player, id: string, ink: number)
		local spot = Layout.SCENERY[Layout.SCENERY_INDEX[id]]
		player.wallet.Ink = ink
		player.x, player.z = spot.x, spot.z + spot.radius + Balance.stroke.offset
		for _ = 1, Balance.sceneryStrokes do
			sim:stroke(1, player.x, player.z, 0, -1)
			run(sim, Balance.stroke.interval + 0.05)
		end
	end

	-- Cette méthode permet de rendre la quête en cours, d'accepter la suivante si elle est ouverte, puis de revenir sur la page.
	local function visit(sim, player, id: string)
		run(sim, 0.1)
		T.expect(player.quests.isReady, `{id} n'est pas prête`)
		Talk.visit(sim, player, Story)
		T.expect(player.quests.done[id], `{id} n'est pas rendue`)
		player.x, player.z = 0, 20
		run(sim, 0.1)
	end

	-- Cette méthode permet de finir `count` dessins des genres voulus, dès que la page en montre ; `wet` : commencés au pinceau, donc
	-- payés double. S'arrête dès que la quête est remplie : une boombox d'avant peut encore jouer.
	local function finish(sim, player, kinds: { [string]: boolean }?, count: number, by, wet: boolean?)
		local left = count
		for _ = 1, 4000 do
			for index = 1, Page.SLOTS do
				local item = player.page.items[index]
				if left > 0 and Page.isAlive(item) and (not kinds or kinds[item.kind]) then
					if wet then
						sim:paint(player, index, 1, "brush")
					end
					sim:paint(player, index, 1e6, if by then "scribble" else "brush", by)
					left -= 1
				end
			end
			if left == 0 or player.quests.isReady then
				return
			end
			sim:step(STEP)
		end
		error(`il en manque {left}`)
	end

	-- Cette méthode permet de battre une vraie gomme : elle vient pour un dessin commencé, puis encaisse les coups.
	local function beatGum(sim, player)
		local before = player.stats.gums.beaten
		player.x, player.z = 0, 20
		for tick = 1, 90 / STEP do
			local gum = player.page.items[Page.GUM]
			if gum and Page.isAlive(gum) then
				sim:paint(player, Page.GUM, 5, "brush")
			elseif tick % 30 == 0 then
				local near = player.page:near(player.x, player.z, 40)
				if near[1] and player.page.items[near[1].index].painted == 0 then
					sim:paint(player, near[1].index, 1, "brush")
				end
			end
			if player.stats.gums.beaten > before then
				return
			end
			sim:step(STEP)
		end
		error("aucune gomme battue")
	end

	T.describe("Les neuf quêtes sur une même partie", function()
		T.it("s'ouvrent, se remplissent et se rendent dans l'ordre, sans en sauter ni en bloquer une", function()
			for seed = 1, 4 do
				local sim, player = start(seed)
				local quests = player.quests
				-- Cette méthode permet de vérifier laquelle est en cours, et si elle est ouverte.
				local function expectQuest(id: string, isOpen: boolean)
					T.expectEqual(quests.quest.id, id, `graine {seed}`)
					T.expectEqual(quests.isOpen, isOpen, `graine {seed}, {id} ouverte`)
				end
				-- Cette méthode permet d'accepter une quête qui vient de s'ouvrir, sans rien avoir à rendre.
				local function accept(id: string)
					expectQuest(id, true)
					T.expect(not quests.isAccepted, `graine {seed}, {id} acceptée d'office`)
					T.expect(Talk.say(sim, player, Story, "accept"), id)
				end
				accept("sketRamp")
				color(sim, player, "ramp1", 50)
				visit(sim, player, "sketRamp")
				expectQuest("sketSkates", true)
				finish(sim, player, { skate = true }, 3)
				visit(sim, player, "sketSkates")
				turnTo(sim, player, 2)
				visit(sim, player, "sketPages")
				expectQuest("pigeonThree", true)
				T.expect(not player.zones.docks, "les quais sont encore fermés")
				player.collection.copies.krok, player.collection.copies.volt = 1, 1
				visit(sim, player, "pigeonThree")
				T.expect(player.zones.docks, "Mamie est derrière cette porte")
				turnTo(sim, player, 4)
				expectQuest("pigeonGum", true)
				beatGum(sim, player)
				visit(sim, player, "pigeonGum")
				local _, pose = Story.progress("pigeon", quests.quest.id)
				T.expectEqual(pose, "head", "Pigeon a sa tête")
				expectQuest("mamieBus", false)
				turnTo(sim, player, 6)
				accept("mamieBus")
				color(sim, player, "bus", 600)
				visit(sim, player, "mamieBus")
				expectQuest("mamieReds", false)
				turnTo(sim, player, 7)
				accept("mamieReds")
				finish(sim, player, { skull = true, skate = true, rat = true }, 3, GRUMPF)
				visit(sim, player, "mamieReds")
				expectQuest("mamieDoubles", false)
				turnTo(sim, player, 8)
				accept("mamieDoubles")
				finish(sim, player, nil, 15, BLOT, true)
				visit(sim, player, "mamieDoubles")
				expectQuest("sketBoombox", false)
				turnTo(sim, player, 10)
				accept("sketBoombox")
				finish(sim, player, { boombox = true }, 3)
				run(sim, 0.1)
				visit(sim, player, "sketBoombox")
				T.expectEqual(quests.quest, nil, "plus rien à demander")

				local order = {}
				for index, quest in player.stats.quests do
					order[index] = quest.id
					T.expectEqual(quest.id, QuestList[index].id)
				end
				T.expectEqual(#order, 9, table.concat(order, " "))
				T.expectEqual(table.concat(player.collection.gifts, ","), "feutre,any,any")
				-- Tout ce qu'elles laissent sert : le bus est une cuve, la méga rampe mène au quai
				T.expectEqual(Layout.vatAt(Layout.BUS_POUR.x, Layout.BUS_POUR.z, true), "bus")
				T.expectEqual(player.scenery[Layout.SCENERY_INDEX.ramp3].fill, 1)
				local mega = Layout.SCENERY[Layout.SCENERY_INDEX.ramp3]
				local jump = Boost.launch(mega, -1, player.zones)
				T.expect(Layout.onQuay(jump.landX, jump.landZ))
			end
		end)
	end)

	T.describe("La gomme et les quêtes de Mamie", function()
		-- Cette méthode permet de placer un joueur à la quête `id`, ouverte, avec une gomme en face de lui.
		local function face(id: string)
			local sim, player = start(3)
			for _, quest in QuestList do
				if quest.id == id then
					break
				end
				player.quests.done[quest.id] = true
			end
			player.pagesTurned, player.page.number = 9, 10
			loader:require("src/server/Quests").restore(player.quests, { [id] = { count = 0 } }, 9)
			player.gumAt = sim.now
			return sim, player
		end

		T.it(
			"quête 7 : sans couleur, elle ne coche rien, même finie par un rouge, et ne lève pas d'erreur",
			function()
				local sim, player = face("mamieReds")
				beatGum(sim, player)
				sim:drainEvents()
				T.expectEqual(player.quests.count, 0, "au pinceau")
				player.gumAt = sim.now
				for _ = 1, 60 / STEP do
					local gum = player.page.items[Page.GUM]
					if gum and Page.isAlive(gum) then
						sim:paint(player, Page.GUM, 5, "scribble", GRUMPF)
					else
						local near = player.page:near(player.x, player.z, 40)
						if near[1] and player.page.items[near[1].index].painted == 0 then
							sim:paint(player, near[1].index, 1, "brush")
						end
					end
					if player.stats.gums.beaten == 2 then
						break
					end
					sim:step(STEP)
				end
				T.expectEqual(player.stats.gums.beaten, 2)
				for _, event in sim:drainEvents() do
					if event.type == "pop" and event.kind == "gum" then
						T.expectEqual(event.color, nil)
						T.expectEqual(event.by, 1)
					end
				end
				T.expectEqual(player.quests.count, 0, "par un rouge")
			end
		)

		T.it("quête 8 : payée double, elle compte pour un dessin, pas pour ce qu'elle a mangé", function()
			local sim, player = face("mamieDoubles")
			local gum
			for _ = 1, 60 / STEP do
				gum = player.page.items[Page.GUM]
				if gum and Page.isAlive(gum) and gum.belly > 0.5 then
					break
				end
				for _, found in player.page:near(player.x, player.z, 40) do
					local item = player.page.items[found.index]
					if found.index ~= Page.GUM and item.painted == 0 then
						sim:paint(player, found.index, math.floor(item.work / 2), "brush")
					end
				end
				sim:step(STEP)
			end
			T.expect(gum and gum.belly > 0.5, "elle a bien mangé")
			local before = player.quests.count
			gum.freshUntil = math.huge
			for _ = 1, 20 / STEP do
				sim:paint(player, Page.GUM, 5, "scribble", BLOT)
				if player.stats.gums.beaten == 1 then
					break
				end
				sim:step(STEP)
			end
			T.expectEqual(player.stats.gums.beaten, 1)
			T.expectEqual(player.quests.count, before + 1)
		end)
	end)

	T.describe("Sauvegarde d'aujourd'hui, avant Mamie", function()
		-- Cette méthode permet de faire revenir un joueur qui a rendu les `count` premières quêtes et tourné `pages` pages.
		local function load(count: number, pages: number)
			local raw = {
				version = 1,
				coins = 2400,
				ink = 100,
				pagesTurned = pages,
				welcomed = true,
				posters = { dragon = true },
				scenery = { ramp1 = { spent = 50, fill = 1 }, bridge = { fill = 1 } },
				quests = {},
			}
			for index = 1, count do
				raw.quests[QuestList[index].id] = { done = true }
			end
			local progress, data, repairs = SaveFormat.read(raw)
			T.expectEqual(#repairs, 0, "rien à réparer")
			local sim = Sim.new(function()
				return 0.5
			end)
			local player = sim:addPlayer(1)
			SaveFormat.restore(sim, player, progress)
			player.scribbles = {}
			run(sim, 3)
			return sim, player, data
		end

		T.it("les cinq quêtes rendues, neuf pages : Mamie demande tout de suite, et tout est gardé", function()
			local _, player, data = load(5, 9)
			T.expectEqual(player.quests.quest.id, "mamieBus")
			T.expect(player.quests.isOpen)
			T.expectEqual(player.wallet.Coins, 2400)
			local saved = SaveFormat.write(data, player)
			for index = 1, 5 do
				T.expect(saved.quests[QuestList[index].id].done, QuestList[index].id)
			end
			T.expectEqual(saved.pagesTurned, 9)
		end)

		T.it("cinq pages seulement : elle attend la page suivante, puis s'ouvre", function()
			local sim, player = load(5, 5)
			T.expect(not player.quests.isOpen)
			turnTo(sim, player, 6)
			T.expect(player.quests.isOpen)
		end)

		T.it("arrêté à la quête 5 avec onze pages : la gomme d'abord, puis Mamie sans attendre", function()
			local sim, player = load(4, 11)
			T.expectEqual(player.quests.quest.id, "pigeonGum")
			T.expect(Talk.say(sim, player, Story, "accept"))
			beatGum(sim, player)
			visit(sim, player, "pigeonGum")
			T.expectEqual(player.quests.quest.id, "mamieBus")
			T.expect(player.quests.isOpen)
		end)
	end)
end
