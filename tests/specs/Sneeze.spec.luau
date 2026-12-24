-- La baleine enrhumée (server/Sneeze, docs/design/abysses.md) : seul le joueur la chatouille, et l'éternuement ne lui arrache ni ses jetons, ni un écran.
local Bot = require("../lib/Bot")
local Deep = require("../lib/Deep")

return function(T, Loader)
	local loader = Deep.new()
	-- Sans monstres : ils ont leurs propres tests, et mettraient le joueur KO
	table.clear(loader:require("src/shared/Species").PAGES)
	local Balance = loader:require("src/shared/Balance")
	local Fields = loader:require("src/shared/Fields")
	local Layout = loader:require("src/shared/Layout")
	local Page = loader:require("src/server/Page")
	local Health = loader:require("src/server/Health")
	local Quests = loader:require("src/server/Quests")
	local Sim = loader:require("src/server/Sim")
	local Sneeze = loader:require("src/server/Sneeze")
	local Story = loader:require("src/shared/Story")

	local settings = Balance.sneeze
	local STEP = 1 / 30
	local TONGUE = Fields.find(settings.field)

	-- Cette méthode permet d'obtenir un hasard reproductible.
	local function dice(seed: number)
		return function(): number
			seed = (seed * 1103515245 + 12345) % 2147483648
			return seed / 2147483648
		end
	end

	-- Cette méthode permet de faire avancer la partie ; renvoie tout ce qu'elle annonce.
	local function run(sim, seconds: number)
		local list = {}
		for _ = 1, math.round(seconds / STEP) do
			sim:step(STEP)
			for _, event in sim:drainEvents() do
				table.insert(list, event)
			end
		end
		return list
	end

	-- Cette méthode permet de garder les événements d'un type.
	local function only(list, kind: string)
		local found = {}
		for _, event in list do
			if event.type == kind then
				table.insert(found, event)
			end
		end
		return found
	end

	-- Cette méthode permet d'amener un joueur sans troupe au milieu de la langue, zone ouverte, pots immenses ; `fields` : d'autres pages que celles du jeu ;
	-- `isFirst` : la baleine n'a pas encore éternué dans cette partie.
	local function setup(fields, isFirst: boolean?)
		local sim = Sim.new(dice(4), fields)
		local player = sim:addPlayer(1)
		player.welcome, player.scribbles = nil, {}
		player.wallet.PotTier = #Balance.pots
		player.sneeze.hasSneezed = not isFirst
		for id in Layout.ZONES do
			player.zones[id] = true
		end
		player.x, player.z = TONGUE.x, TONGUE.z
		run(sim, 3)
		T.expectEqual(player.page.field.id, settings.field)
		return sim, player
	end

	-- Cette méthode permet de finir un dessin sans effet ; `source` : qui le finit, `isTouched` : le joueur l'a commencé.
	local function finish(sim, player, source: string, isTouched: boolean)
		for index, item in player.page.items do
			if Page.isAlive(item) and item.kind ~= "spray" and item.kind ~= "boombox" and item.by.brush == 0 then
				if isTouched then
					sim:paint(player, index, 1, "brush")
				end
				sim:paint(player, index, 1e6, source, if source == "brush" then nil else { id = "blot" })
				return
			end
		end
		error("plus un dessin à finir")
	end

	-- Cette méthode permet de mener la baleine au bord de l'éternuement : l'annonce vient de partir.
	local function tease(sim, player)
		player.sneeze.count = Sneeze.goal(player.sneeze) - 1
		finish(sim, player, "brush", false)
		return only(sim:drainEvents(), "sneezeWarn")[1]
	end

	T.describe("Baleine : ce qui la chatouille", function()
		T.it(
			"un dessin que le joueur a touché, fini par lui, sa troupe, une pluie ou un coup ; jamais un autre",
			function()
				local sim, player = setup()
				for _, source in { "brush", "scribble", "rain", "move" } do
					local before = player.sneeze.count
					finish(sim, player, source, true)
					T.expectEqual(player.sneeze.count, before + 1, source)
					if source ~= "brush" then
						finish(sim, player, source, false)
						T.expectEqual(player.sneeze.count, before + 1, `{source}, sans lui`)
					end
				end
			end
		)

		T.it("s'il ne peint plus, ce qu'il avait commencé ne compte plus", function()
			local sim, player = setup()
			local item = player.page.items[1]
			sim:paint(player, 1, 1, "brush")
			run(sim, Balance.page.handSeconds + 0.2)
			sim:paint(player, 1, 1e6, "scribble", { id = "blot" })
			T.expect(not Page.isAlive(item))
			T.expectEqual(player.sneeze.count, 0)
		end)

		T.it("ailleurs, rien ; le compte attend son joueur, et recommence avec une nouvelle partie", function()
			local sim, player = setup()
			for _ = 1, 3 do
				finish(sim, player, "brush", false)
			end
			local reef = Fields.find("reef")
			player.x, player.z = reef.x, reef.z
			run(sim, 1)
			T.expectEqual(player.page.field.id, "reef")
			finish(sim, player, "brush", false)
			-- Une longue pause, au bout du monde
			player.x, player.z = 0, 46
			run(sim, 60)
			T.expectEqual(player.sneeze.count, 3)
			player.x, player.z = TONGUE.x, TONGUE.z
			run(sim, 1)
			finish(sim, player, "brush", false)
			T.expectEqual(player.sneeze.count, 4)
			sim:removePlayer(1)
			T.expectEqual(sim:addPlayer(1).sneeze.count, 0)
		end)

		T.it("son visage change aux nombres de Balance, dans l'ordre", function()
			T.expectEqual(settings.faces[3], settings.drawings, "elle inspire au dernier")
			local state = Sneeze.new()
			state.hasSneezed = true
			local moods = {}
			for count = 0, settings.drawings - 1 do
				state.count = count
				local mood = Sneeze.mood(state, 100)
				if moods[#moods] ~= mood then
					table.insert(moods, mood)
				end
				T.expectEqual(mood == "rest", count < settings.faces[1], `{count}`)
				T.expectEqual(mood == "puff", count >= settings.faces[2], `{count}`)
			end
			T.expectEqual(table.concat(moods, " "), "rest squint puff")
			state.warnUntil = 103
			T.expectEqual(Sneeze.mood(state, 100), "warn")
			T.expectEqual(Sneeze.mood({ count = 0, calmUntil = 101, hasSneezed = true }, 100), "calm")
		end)

		T.itSplit("troupe seule sur la langue pendant 10 min, même à un dessin de la fin : zéro éternuement", {
			{ size = 8, count = 0 },
			{ size = 11, count = settings.first - 1 },
		}, function(case)
			local own = Deep.new()
			local crew =
				{ "blot", "zippy", "grumpf", "plume", "krok", "kado", "tako", "plouf", "splaf", "volt", "meduz" }
			local most = 0
			local log = Bot.play(own, 10, {
				idle = true,
				drain = true,
				monsters = "none",
				gear = { brush = 3, notch = 4, pot = 8, page = 1, team = table.move(crew, 1, case.size, 1, {}) },
				fields = {
					own:require("src/shared/Fields").find("tongue"),
					own:require("src/shared/Fields").find("reef"),
				},
				onStep = function(_, player)
					player.sneeze.count = math.max(player.sneeze.count, case.count)
					most = math.max(most, player.sneeze.count)
				end,
			})
			return { sneezes = log.stats.sneeze.count, most = most, start = case.count, pops = log.stats.pops }
		end, function(rows)
			for _, row in rows do
				T.expectEqual(row.sneezes, 0)
				T.expectEqual(row.most, row.start)
				T.expect(row.pops > 50, `{row.pops} dessins finis : le test ne prouve rien`)
			end
		end)
	end)

	T.describe("Baleine : l'éternuement", function()
		T.it("annonce, vol jusqu'au bout du récif, jetons autour de lui, calme, puis on recommence", function()
			local sim, player = setup()
			local warn = tease(sim, player)
			T.expectEqual(warn.seconds, settings.warn)
			T.expectEqual(Sneeze.mood(player.sneeze, sim.now), "warn")
			finish(sim, player, "brush", false)
			T.expectEqual(#only(run(sim, settings.warn - 0.1), "sneeze"), 0, "pas avant la fin de l'annonce")
			T.expectEqual(player.sneeze.count, settings.drawings, "l'annonce ne se rallonge pas")

			player.x, player.z = TONGUE.x + 10, TONGUE.z - 5
			local events = run(sim, 0.1 + Balance.monsters.grace + 0.1)
			local sneeze, drop = only(events, "sneeze")[1], only(events, "drop")[1]
			T.expect(sneeze and sneeze.flies)
			T.expectEqual(sneeze.seconds, settings.flight)
			T.expectNear(sneeze.x, TONGUE.x + 10)
			T.expectNear(sneeze.y, TONGUE.y)
			T.expectEqual(sneeze.toX, Layout.SNEEZE.x)
			T.expectEqual(sneeze.toZ, Layout.SNEEZE.z)
			T.expectNear(sneeze.toY, Fields.find("reef").y)
			T.expectEqual(player.page.field.id, "reef", "sa page est déjà celle où il retombe")
			-- En l'air, il ne change pas de page
			run(sim, settings.flight / 2)
			T.expectEqual(player.page.field.id, "reef")

			T.expectEqual(drop.by, "sneeze")
			T.expectNear(
				drop.seconds,
				Balance.monsters.lootSeconds + settings.flight,
				1e-6,
				"le vol ne leur prend rien"
			)
			T.expectEqual(#drop.list, settings.tokens.coins + settings.tokens.ink)
			local sums = { coins = 0, ink = 0 }
			for _, token in drop.list do
				sums[token.kind] += token.amount
				T.expect(Fields.covers(Fields.find("reef"), token.x, token.z), "sur la page")
				local gap = math.sqrt((token.x - sneeze.toX) ^ 2 + (token.z - sneeze.toZ) ^ 2)
				T.expect(gap <= Balance.monsters.ring + 0.01, `à {gap} studs`)
			end
			T.expectEqual(sums.coins, settings.coins)
			T.expectEqual(sums.ink, settings.ink)

			player.x, player.z = sneeze.toX, sneeze.toZ
			run(sim, settings.flight)
			local coins, ink = player.wallet.Coins, player.wallet.Ink
			for _, token in drop.list do
				player.x, player.z = token.x, token.z
				run(sim, 0.1)
			end
			T.expectEqual(player.wallet.Coins - coins, settings.coins * Balance.testCoinMultiplier)
			T.expectEqual(player.wallet.Ink - ink, settings.ink)
			T.expectEqual(player.stats.sneeze.coins, settings.coins * Balance.testCoinMultiplier)
			T.expectEqual(player.stats.monsters.coins, 0, "ce n'est pas le butin d'un monstre")

			-- Elle se mouche : rien ne la chatouille
			player.x, player.z = TONGUE.x, TONGUE.z
			run(sim, 0.5)
			T.expectEqual(Sneeze.mood(player.sneeze, sim.now), "calm")
			finish(sim, player, "brush", false)
			T.expectEqual(player.sneeze.count, 0)
			run(sim, settings.calm)
			finish(sim, player, "brush", false)
			T.expectEqual(player.sneeze.count, 1)
		end)

		T.it(
			"le premier d'une partie vient bien plus vite : visages et butin à proportion, puis le compte ordinaire",
			function()
				local sim, player = setup(nil, true)
				local ratio = settings.first / settings.drawings
				local moods = {}
				for count = 0, settings.first - 1 do
					player.sneeze.count = count
					local mood = Sneeze.mood(player.sneeze, sim.now)
					moods[mood] = (moods[mood] or 0) + 1
				end
				for _, mood in { "rest", "squint", "puff" } do
					T.expectNear(moods[mood], settings.first / 3, 1, mood)
				end
				player.sneeze.count = settings.first - 2
				finish(sim, player, "brush", false)
				T.expectEqual(player.sneeze.warnUntil, nil, "pas un dessin trop tôt")
				finish(sim, player, "brush", false)
				local events = run(sim, settings.warn + 1)
				local sneeze, drop = only(events, "sneeze")[1], only(events, "drop")[1]
				T.expect(sneeze and sneeze.flies)
				local sums = { coins = 0, ink = 0 }
				for _, token in drop.list do
					T.expectEqual(token.amount, math.floor(token.amount), "des pièces entières")
					sums[token.kind] += token.amount
				end
				T.expectNear(sums.coins, settings.coins * ratio, 1)
				T.expectNear(sums.ink, settings.ink * ratio, 1)
				T.expectEqual(sneeze.coins, sums.coins)
				T.expectEqual(sneeze.ink, sums.ink)

				T.expectEqual(Sneeze.goal(player.sneeze), settings.drawings)
				player.x, player.z = TONGUE.x, TONGUE.z
				run(sim, settings.calm + settings.flight)
				player.sneeze.count = settings.first
				finish(sim, player, "brush", false)
				T.expectEqual(player.sneeze.warnUntil, nil, "le deuxième attend ses 84 dessins")
			end
		)

		T.it("KO pendant le tout premier : un seul dessin de plus le relance", function()
			local sim, player = setup(nil, true)
			tease(sim, player)
			run(sim, 1)
			Health.knockOut(sim, player)
			run(sim, 5)
			T.expectEqual(player.sneeze.count, settings.first - 1)
			T.expectEqual(player.sneeze.hasSneezed, false)
		end)

		T.it("sorti à temps, même tout juste vu du serveur : pas de vol, et tous les jetons autour de lui", function()
			-- `late` : quand sa sortie arrive au serveur, après la fin de l'annonce
			for _, late in { -1, Balance.monsters.grace - 0.1 } do
				local sim, player = setup()
				tease(sim, player)
				run(sim, settings.warn + late)
				player.x, player.z = TONGUE.x - TONGUE.halfX - 8, TONGUE.z
				local events = run(sim, 1 - late)
				local sneeze, drop = only(events, "sneeze")[1], only(events, "drop")[1]
				T.expect(sneeze and not sneeze.flies and sneeze.toX == nil, `sorti à {late}`)
				T.expectEqual(player.flyingUntil, 0)
				local sum = 0
				for _, token in drop.list do
					sum += token.amount
					local gap = math.sqrt((token.x - player.x) ^ 2 + (token.z - player.z) ^ 2)
					T.expect(gap <= Balance.monsters.ring + 0.01, `à {gap} studs de lui`)
				end
				T.expectEqual(sum, settings.coins + settings.ink)
				T.expectEqual(player.stats.sneeze.flown, 0)
			end
		end)

		T.it("contre un mur invisible, aucun jeton ne tombe derrière", function()
			-- Entre la langue et la baleine, au pied de la vanne, contre le bord est
			for _, spot in { { 60, -299.5 }, { 20, -200 }, { 148, -240 } } do
				local sim, player = setup()
				tease(sim, player)
				run(sim, settings.warn - 0.5)
				player.x, player.z = spot[1], spot[2]
				local drop = only(run(sim, 1), "drop")[1]
				for _, token in drop.list do
					for _, wall in Layout.WALLS do
						local isIn = token.x >= wall.minX
							and token.x <= wall.maxX
							and token.z >= wall.minZ
							and token.z <= wall.maxZ
						T.expect(not isIn, `jeton dans le mur en {token.x}, {token.z}`)
					end
					T.expect(token.z > -301 or token.x < 37, "derrière la baleine")
					T.expect(token.x < 150 and (token.z < -198 or token.x < 16), "hors de la fosse")
				end
			end
		end)

		T.it("KO pendant l'annonce : elle se retient, rien n'est perdu, un dessin de plus la relance", function()
			local sim, player = setup()
			tease(sim, player)
			run(sim, 1)
			Health.knockOut(sim, player)
			local events = run(sim, settings.warn + 5)
			T.expectEqual(#only(events, "sneeze"), 0)
			T.expectEqual(player.sneeze.count, settings.drawings - 1)
			T.expectEqual(Sneeze.mood(player.sneeze, sim.now), "puff")
			player.x, player.z, player.arriving = TONGUE.x, TONGUE.z, nil
			run(sim, 1)
			finish(sim, player, "brush", false)
			T.expect(player.sneeze.warnUntil)
		end)

		T.it("ni dialogue ni boutique n'est à portée de la langue : le vol n'en interrompt jamais", function()
			for id, npc in Layout.CHARACTERS do
				local gap = Fields.distance(TONGUE, npc.x, npc.z)
				T.expect(gap > npc.radius + 3 + Story.LEAVE, `{id} à {gap} studs`)
			end
			for id, shop in Layout.SHOPS do
				T.expect(Fields.distance(TONGUE, shop.counter.x, shop.counter.z) > shop.counter.radius + 8, id)
			end
		end)

		T.it("pots pleins : l'encre reste au sol, puis se perd ; les pièces, elles, se prennent", function()
			local sim, player = setup()
			tease(sim, player)
			local drop = only(run(sim, settings.warn + 1), "drop")[1]
			player.wallet.PotTier, player.wallet.Ink = 1, Balance.pots[1].capacity
			for _, token in drop.list do
				player.x, player.z = token.x, token.z
				run(sim, 0.1)
			end
			T.expectEqual(player.wallet.Ink, Balance.pots[1].capacity)
			T.expectEqual(#player.drops, settings.tokens.ink)
			T.expectEqual(player.stats.sneeze.coins, settings.coins * Balance.testCoinMultiplier)
			run(sim, drop.seconds)
			T.expectEqual(#player.drops, 0)
		end)

		T.it("sans le récif dans la partie (un banc d'essai), on reste sur la langue", function()
			local sim, player = setup({ TONGUE })
			tease(sim, player)
			local sneeze = only(run(sim, settings.warn + 1), "sneeze")[1]
			T.expect(sneeze and not sneeze.flies)
			T.expectEqual(player.page.field.id, settings.field)
			Layout.setSheets(Fields.LIST)
		end)

		T.it("Bob compte les éternuements, puis les vols seulement", function()
			for _, stays in { true, false } do
				local sim, player = setup()
				for _, id in { "bobSneeze", "bobFly" } do
					player.quests.active[id] = { quest = Quests.find(player.quests, id), count = 0, isReady = false }
				end
				tease(sim, player)
				run(sim, 1)
				player.x = if stays then player.x else TONGUE.x - TONGUE.halfX - 10
				run(sim, settings.warn)
				T.expectEqual(player.quests.active.bobSneeze.count, 1)
				T.expectEqual(player.quests.active.bobFly.count, if stays then 1 else 0)
			end
		end)
	end)
end
