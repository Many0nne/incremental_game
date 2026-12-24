local Talk = require("../lib/Talk")

-- Toutes les quêtes, menées ensemble sur une seule partie et par de vrais gestes (pinceau, troupe, marche), puis la reprise d'une sauvegarde.
return function(T, Loader)
	local loader = Loader.new()
	local Balance = loader:require("src/shared/Balance")
	local Boost = loader:require("src/shared/Boost")
	local Characters = loader:require("src/shared/Characters")
	local Drawings = loader:require("src/shared/Drawings")
	local Fields = loader:require("src/shared/Fields")
	local Layout = loader:require("src/shared/Layout")
	local QuestList = loader:require("src/shared/QuestList")
	local Story = loader:require("src/shared/Story")
	local Monsters = loader:require("src/server/Monsters")
	local Page = loader:require("src/server/Page")
	local Quests = loader:require("src/server/Quests")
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

	-- Cette méthode permet de rendre la quête `id`, d'accepter la suivante du même personnage, puis de revenir sur la page.
	local function visit(sim, player, id: string)
		run(sim, 0.1)
		player.asker = Story.find(id).npc
		T.expectEqual(Talk.of(player).id, id)
		T.expect(Talk.of(player).isReady, `{id} n'est pas prête`)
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
			if left == 0 or Talk.of(player).isReady then
				return
			end
			sim:step(STEP)
		end
		error(`il en manque {left}`)
	end

	-- Cette méthode permet de battre une vraie gomme : elle surgit quand le joueur approche de son repaire, et `by` (absent : le pinceau)
	-- la frappe.
	local function beatGum(sim, player, by: any?)
		local before, home = player.stats.monsters.beaten, Monsters.of(player.page)[1]
		home.readyAt = 0
		player.x, player.z = home.homeX - 20, home.homeZ
		for _ = 1, 30 / STEP do
			sim:step(STEP)
			Monsters.hurt(sim, player, home, 0.5, if by then "scribble" else "brush")
			if player.stats.monsters.beaten > before then
				return
			end
		end
		error("aucune gomme battue")
	end

	T.describe("Les quêtes de la ville et des quais, menées ensemble", function()
		T.it(
			"acceptées dès qu'on croise quelqu'un, remplies dans le désordre, rendues sans en bloquer une",
			function()
				for seed = 1, 4 do
					local sim, player = start(seed)
					-- Cette méthode permet d'accepter la quête du moment d'un personnage.
					local function accept(npc: string, id: string)
						T.expectEqual(Talk.of(player, npc).id, id, `graine {seed}`)
						T.expect(not Talk.of(player, npc).isAccepted, `graine {seed}, {id} acceptée d'office`)
						T.expect(Talk.say(sim, player, Story, "accept", npc), id)
					end
					accept("sket", "sketRamp")
					accept("pigeon", "pigeonThree")
					T.expect(not Talk.say(sim, player, Story, "accept", "mamie"), "derrière la porte")
					T.expect(not player.zones.docks, "les quais sont encore fermés")
					for _, id in { "krok", "volt", "tako" } do
						player.collection.copies[id] = 1
					end
					visit(sim, player, "pigeonThree")
					T.expect(player.zones.docks, "Mamie est derrière cette porte")
					accept("mamie", "mamieBus")
					beatGum(sim, player)
					visit(sim, player, "pigeonGum")
					local _, pose = Story.progress("pigeon", Quests.book(player.quests))
					T.expectEqual(pose, "head", "Pigeon a sa tête")
					color(sim, player, "bus", 600)
					visit(sim, player, "mamieBus")
					-- Les trois rouges de Mamie, pendant que Sket attend encore sa rampe
					player.asker = "mamie"
					finish(sim, player, { skull = true, skate = true, rat = true }, 3, GRUMPF)
					visit(sim, player, "mamieReds")
					color(sim, player, "ramp1", 50)
					visit(sim, player, "sketRamp")
					finish(sim, player, { skate = true }, 3)
					visit(sim, player, "sketSkates")
					player.asker = "mamie"
					finish(sim, player, nil, 15, BLOT, true)
					visit(sim, player, "mamieDoubles")
					turnTo(sim, player, 2)
					visit(sim, player, "sketPages")
					finish(sim, player, { boombox = true }, 3)
					run(sim, 0.1)
					visit(sim, player, "sketBoombox")
					-- La suite de chacun envoie ailleurs que chez lui (ExploreQuests)
					for npc, id in { sket = "sketTrains", pigeon = "pigeonCrabs", mamie = "mamieSkatepark" } do
						T.expectEqual(Talk.of(player, npc).id, id, npc)
					end
					T.expectEqual(#player.stats.quests, 9)
					T.expectEqual(table.concat(player.collection.gifts, ","), "any,feutre")
					-- Tout ce qu'elles laissent sert : le bus est une cuve, la méga rampe mène au quai
					T.expectEqual(Layout.vatAt(Layout.BUS_POUR.x, Layout.BUS_POUR.z, true), "bus")
					T.expectEqual(player.scenery[Layout.SCENERY_INDEX.ramp3].fill, 1)
					local mega = Layout.SCENERY[Layout.SCENERY_INDEX.ramp3]
					local jump = Boost.launch(mega, -1, player.zones)
					T.expect(Layout.onQuay(jump.landX, jump.landZ))
				end
			end
		)

		T.it("Zaza et Rocky : leurs monstres, leur page, et le chiffre de la dernière porte", function()
			local sim, player = start(5)
			for index = 1, 8 do
				player.collection.copies[Characters.LIST[index].id] = 1
			end
			run(sim, 0.1)
			T.expect(Talk.say(sim, player, Story, "accept", "zaza"))
			-- Cette méthode permet d'annoncer `count` fois la même chose.
			local function tell(count: number, event)
				for _ = 1, count do
					local copy = table.clone(event)
					copy.playerId = 1
					sim:emit(copy)
				end
			end
			tell(9, { type = "pop", monster = "crab" })
			T.expectEqual(Talk.of(player, "zaza").count, 0, "un crabe n'est pas un clown")
			tell(Quests.target(Story.find("zazaClowns")), { type = "pop", monster = "clown" })
			visit(sim, player, "zazaClowns")
			player.x, player.z = Fields.find("ghosts").x, Fields.find("ghosts").z
			run(sim, 0.1)
			tell(Quests.target(Story.find("zazaGhosts")), { type = "pop", kind = "eye" })
			visit(sim, player, "zazaGhosts")
			T.expect(not Talk.of(player, "zaza").isReady)
			T.expect(not Talk.say(sim, player, Story, "accept", "rocky"), "la colline est fermée")
			for index = 9, 11 do
				player.collection.copies[Characters.LIST[index].id] = 1
			end
			visit(sim, player, "zazaFriends")
			T.expect(player.zones.hill)
			T.expect(Talk.say(sim, player, Story, "accept", "rocky"))
			player.x, player.z = Fields.find("nest").x, Fields.find("nest").z
			run(sim, 0.1)
			tell(Quests.target(Story.find("rockyNest")), { type = "pop", kind = "eye" })
			visit(sim, player, "rockyNest")
			tell(Quests.target(Story.find("rockySharp")), { type = "pop", monster = "sharpener" })
			visit(sim, player, "rockySharp")
			turnTo(sim, player, player.pagesTurned + 1)
			T.expect(not Talk.of(player, "rocky").isReady, "le parc n'est pas la colline")
			player.x, player.z = Fields.find("hill").x, Fields.find("hill").z
			run(sim, 0.1)
			for _ = 1, Quests.target(Story.find("rockyPage")) do
				T.expect(not Talk.of(player, "rocky").isReady, "pas avant la dernière")
				for zone = 1, Drawings.BIG_ZONES do
					sim:paint(player, player.page.slots + zone, 1e6, "brush")
				end
				run(sim, 5)
			end
			visit(sim, player, "rockyPage")
			T.expectEqual(table.concat(player.collection.gifts, ","), "", "Zaza et Rocky paient en pièces")
		end)
	end)

	T.describe("La gomme et les quêtes de Mamie", function()
		T.it("un monstre battu ne coche ni un dessin rouge, ni un dessin payé double", function()
			for _, id in { "mamieReds", "mamieDoubles" } do
				local sim, player = start(3)
				for _, quest in QuestList do
					if quest.id == id then
						break
					end
					player.quests.done[quest.id] = true
				end
				player.pagesTurned, player.page.number = 9, 10
				Quests.restore(player.quests, { [id] = { count = 0 } })
				beatGum(sim, player, GRUMPF)
				T.expectEqual(Talk.of(player, "mamie").count, 0, id)
			end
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

		T.it("les cinq quêtes rendues : Mamie demande tout de suite, et tout est gardé", function()
			local _, player, data = load(5, 9)
			T.expectEqual(Talk.of(player, "mamie").id, "mamieBus")
			T.expectEqual(Talk.of(player, "sket").id, "sketBoombox")
			T.expectEqual(player.wallet.Coins, 2400)
			local saved = SaveFormat.write(data, player)
			for index = 1, 5 do
				T.expect(saved.quests[QuestList[index].id].done, QuestList[index].id)
			end
			T.expectEqual(saved.pagesTurned, 9)
			T.expectEqual(saved.version, SaveFormat.VERSION)
		end)

		T.it(
			"arrêté à la quête 5 : la gomme et le bus se mènent de front, car il passait déjà le pont",
			function()
				local sim, player = load(4, 11)
				T.expectEqual(player.found, 1)
				T.expect(player.zones.docks, "pont colorié : il garde les quais, même avec un seul gribouillis")
				T.expect(Talk.say(sim, player, Story, "accept", "pigeon"))
				T.expect(Talk.say(sim, player, Story, "accept", "mamie"))
				beatGum(sim, player)
				visit(sim, player, "pigeonGum")
				T.expect(Talk.of(player, "mamie").isAccepted)
			end
		)
	end)
end
