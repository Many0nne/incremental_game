-- La gomme (docs/design/premiere-heure.md, section 5) : une règle, un test.
return function(T, Loader)
	local loader = Loader.new()
	local Balance = loader:require("src/shared/Balance")
	local Characters = loader:require("src/shared/Characters")
	local Drawings = loader:require("src/shared/Drawings")
	local Layout = loader:require("src/shared/Layout")
	local Page = loader:require("src/server/Page")
	local Quests = loader:require("src/server/Quests")
	local Sim = loader:require("src/server/Sim")

	local settings = Balance.gum
	local GUM = Page.GUM

	-- Cette méthode permet d'obtenir un hasard reproductible.
	local function dice(seed: number)
		return function(): number
			seed = (seed * 1103515245 + 12345) % 2147483648
			return seed / 2147483648
		end
	end

	-- Cette méthode permet de préparer un joueur au milieu de la page `number`, tracée, sans gribouillis, pots immenses.
	local function setup(number: number?, seed: number?)
		local sim = Sim.new(dice(seed or 7))
		local player = sim:addPlayer(1)
		player.welcome = nil
		player.scribbles = {}
		player.page.number = number or settings.fromPage
		player.page:layout(0, player.x, player.z)
		player.x, player.z = 0, 20
		for _ = 1, 90 do
			sim:step(1 / 30)
		end
		player.wallet.PotTier = #Balance.pots
		player.gumAt = math.huge
		-- Il joue : la gomme ne vient pas pour qui ne peint rien
		player.lastPaintAt = math.huge
		sim:drainEvents()
		return sim, player
	end

	-- Cette méthode permet de faire avancer la partie ; renvoie les événements de la gomme, `act` au choix.
	local function run(sim, seconds: number, act: string?)
		local list = {}
		for _ = 1, math.round(seconds * 30) do
			sim:step(1 / 30)
			for _, event in sim:drainEvents() do
				if event.type == "gum" and (not act or event.act == act) then
					table.insert(list, event)
				end
			end
		end
		return list
	end

	-- Cette méthode permet de commencer les `count` petits dessins les plus proches du joueur, à `share` de leur travail.
	local function begin(sim, player, count: number, share: number)
		local found = {}
		for index = 1, Page.SLOTS do
			local item = player.page.items[index]
			if item.class == "small" and Page.isAlive(item) then
				table.insert(found, item)
			end
		end
		table.sort(found, function(a, b)
			return Page.distance(a, player.x, player.z) < Page.distance(b, player.x, player.z)
		end)
		local list = table.move(found, 1, count, 1, {})
		for _, item in list do
			sim:paint(player, item.index, math.round(item.work * share), "rain")
		end
		return list
	end

	-- Cette méthode permet de faire venir la gomme tout de suite, près de `count` dessins commencés ; elle vient de se poser.
	local function invite(count: number?, seed: number?)
		local sim, player = setup(nil, seed)
		local preys = begin(sim, player, count or 8, 0.8)
		player.gumAt = sim.now
		run(sim, settings.fall + 0.1)
		return sim, player, player.page.items[GUM], preys
	end

	-- Cette méthode permet au joueur d'attaquer la gomme : il la frôle, puis insiste une fois qu'elle s'est écartée.
	local function attack(sim, player)
		sim:paint(player, GUM, 1, "brush")
		run(sim, settings.poke + 0.05)
		sim:paint(player, GUM, 1, "brush")
	end

	-- Cette méthode permet d'achever la gomme aussi vite qu'elle l'accepte ; renvoie les secondes qu'il a fallu.
	local function finish(sim, player, source: string, scribble: any?): number
		local from = sim.now
		for _ = 1, 600 do
			if sim:paint(player, GUM, 1e6, source, scribble) then
				return sim.now - from
			end
			sim:step(1 / 30)
		end
		error("elle résiste encore après 20 secondes")
	end

	-- Cette méthode permet de laisser la gomme s'engraisser jusqu'à plus faim.
	local function fatten(sim, gum)
		for _ = 1, 38 do
			if gum.belly >= 1 then
				return
			end
			run(sim, 1)
		end
	end

	T.describe("Gomme : son arrivée", function()
		T.it("elle ne vient pas avant sa page, puis elle vient", function()
			for number, comes in { [settings.fromPage - 1] = false, [settings.fromPage] = true } do
				local sim, player = setup(number)
				begin(sim, player, 6, 0.5)
				player.gumAt = nil
				run(sim, settings.first + settings.fall + 1)
				T.expectEqual(player.page.items[GUM] ~= nil, comes, `page {number}`)
			end
		end)

		T.it("il lui faut un dessin commencé, et le joueur sur la page", function()
			local sim, player = setup()
			player.gumAt = sim.now
			run(sim, 3)
			T.expectEqual(player.page.items[GUM], nil, "rien de commencé")
			begin(sim, player, 3, 0.5)
			player.x, player.z = Layout.WORKSHOPS[4].x, Layout.WORKSHOPS[4].z
			run(sim, 3)
			T.expectEqual(player.page.items[GUM], nil, "joueur à l'atelier")
			player.x, player.z = 0, 20
			run(sim, 0.2)
			T.expect(player.page.items[GUM] ~= nil)
		end)

		T.it("joueur qui ne peint plus depuis 20 s : elle ne vient pas ; il repeint, elle arrive", function()
			local sim, player = setup()
			begin(sim, player, 4, 0.5)
			sim:paint(player, 1, 1, "brush")
			player.lastPaintAt = sim.now - settings.idle
			player.gumAt = sim.now
			run(sim, 5)
			T.expectEqual(player.page.items[GUM], nil, "personne pour choisir")
			sim:paint(player, 2, 1, "brush")
			T.expectEqual(player.lastPaintAt, sim.now)
			run(sim, 0.2)
			T.expect(player.page.items[GUM] ~= nil)
		end)

		T.it("un pinceau allumé dans le vide ne compte pas : le joueur est quand même absent", function()
			local sim, player = setup()
			player.lastPaintAt = 0
			player.x, player.z = Layout.PAGE.halfX, Layout.PAGE.halfZ
			for _ = 1, 10 do
				sim:stroke(1, player.x, player.z, 0, 1)
				run(sim, Balance.stroke.interval)
			end
			T.expect(sim.now - player.lastStrokeAt < 1, "il donnait bien des coups")
			T.expectEqual(player.lastPaintAt, 0)
		end)

		T.it("en tombant, elle ne se touche pas encore", function()
			local sim, player = setup()
			begin(sim, player, 3, 0.5)
			player.gumAt = sim.now
			run(sim, 0.1)
			local gum = player.page.items[GUM]
			T.expectEqual(gum.state, "fall")
			sim:paint(player, GUM, 5, "brush")
			T.expectEqual(gum.painted, 0)
		end)

		T.it("une seule à la fois, toutes les 3 minutes environ", function()
			local sim, player, _, preys = invite(1)
			local waits, last = {}, nil
			for _ = 1, 900 * 30 do
				-- Il y a toujours un dessin commencé près du joueur
				if preys[1].painted == 0 then
					sim:paint(player, preys[1].index, 1, "rain")
				end
				sim:step(1 / 30)
				for _, event in sim:drainEvents() do
					if event.type == "gum" and event.act == "land" then
						if last then
							table.insert(waits, sim.now - last)
						end
						last = sim.now
					end
				end
			end
			T.expect(#waits >= 3, `{#waits} intervalles`)
			for _, wait in waits do
				T.expect(wait >= settings.every * (1 - settings.jitter) - 0.1, `{wait} s`)
				T.expect(wait <= settings.every * (1 + settings.jitter) + 5, `{wait} s`)
			end
		end)

		T.it("elle ne vient pas quand le grand dessin est presque fini", function()
			local sim, player = setup()
			for zone = 1, Drawings.BIG_ZONES - settings.zonesLeft do
				sim:paint(player, Page.SLOTS + zone, 1e6, "brush")
			end
			begin(sim, player, 4, 0.5)
			player.gumAt = sim.now
			run(sim, 2)
			T.expectEqual(player.page.items[GUM], nil)
		end)

		T.it("elle tombe toujours sur la page, à l'écart du joueur", function()
			for seed = 1, 30 do
				local _, player, gum = invite(4, seed)
				T.expect(Layout.onPage(gum.x, gum.z, -4), `graine {seed} : {gum.x}, {gum.z}`)
				local distance = math.sqrt((gum.x - player.x) ^ 2 + (gum.z - player.z) ^ 2)
				T.expect(distance > 6, `graine {seed} : {distance} studs`)
			end
		end)
	end)

	T.describe("Gomme : son repas", function()
		T.it("elle avale la peinture des dessins commencés et grossit : taille, travail et récompense", function()
			local sim, _, gum, preys = invite()
			local radius, work, before = gum.radius, gum.work, 0
			for _, prey in preys do
				before += prey.painted
			end
			run(sim, 12)
			local after = 0
			for _, prey in preys do
				after += prey.painted
			end
			T.expect(gum.eaten > 0)
			T.expectEqual(before - after, gum.eaten, "ce qu'elle a mangé manque aux dessins")
			T.expect(gum.radius > radius and gum.work > work)
			T.expectEqual(gum.bonus, gum.eaten * settings.payback * Balance.page.freshMultiplier)
		end)

		T.it("elle mange au plus trois petits dessins, puis digère", function()
			local sim, player, gum = invite(14)
			for _, item in player.page.items do
				if item.zone then
					sim:paint(player, item.index, math.floor(item.work / 2), "rain")
				end
			end
			fatten(sim, gum)
			T.expectEqual(gum.belly, 1)
			T.expectEqual(gum.eaten, math.round(settings.appetite * player.page:workOf("small")))
			local eaten = gum.eaten
			run(sim, 2)
			T.expectEqual(gum.eaten, eaten)
		end)

		T.it("ni dessins neufs, ni zones ou dessins finis : elle ne touche qu'à ce qui est commencé", function()
			local sim, player, gum, preys = invite(2)
			sim:paint(player, Page.SLOTS + 1, 1e6, "brush")
			local before = {}
			for index, item in player.page.items do
				before[index] = { state = item.state, painted = item.painted }
			end
			run(sim, 15)
			T.expect(gum.eaten > 0)
			for index, old in before do
				local item = player.page.items[index]
				if index ~= GUM and not table.find(preys, item) and old.state == "alive" then
					T.expectEqual(item.painted, old.painted, `dessin {index}`)
				end
			end
			T.expectEqual(player.page.items[Page.SLOTS + 1].state, "done")
			T.expectEqual(player.page.zonesDone, 1)
			for _, item in player.scenery do
				T.expectEqual(item.fill, 0)
			end
		end)

		T.it("joueur parti faire autre chose, manette posée : au bout de 20 s, elle ne mange plus", function()
			local sim, player, gum = invite(14)
			player.lastPaintAt = sim.now - settings.idle + 3
			run(sim, 3)
			local eaten = gum.eaten
			T.expect(eaten > 0)
			run(sim, 10)
			T.expectEqual(gum.eaten, eaten)
			player.lastPaintAt = sim.now
			run(sim, 5)
			T.expect(gum.eaten > eaten, "il revient, elle aussi")
		end)

		T.it("un dessin entièrement effacé redevient neuf : plus frais, plus touché par personne", function()
			local sim, player = setup()
			local item = begin(sim, player, 1, 0.3)[1]
			sim:paint(player, item.index, 2, "brush")
			T.expectEqual(player.page:erase(item.index, 1e6), item.work * 0 + math.round(item.work * 0.3) + 2)
			T.expectEqual(item.painted, 0)
			T.expectEqual(item.by.brush, 0)
			T.expect(not Page.isFresh(item, sim.now))
			T.expect(Page.isAlive(item), "il se repeint")
		end)

		T.it("celui qui défend son dessin ne la touche pas sans le vouloir, même au pinceau large", function()
			local Brush = loader:require("src/server/Brush")
			local isTouched = 0
			for seed = 1, 20 do
				local sim, player, gum = invite(1, seed)
				local prey = nil
				for _, event in run(sim, 4, "bite") do
					prey = player.page.items[event.index]
				end
				if prey and Page.isAlive(prey) then
					-- Pointe au milieu du dessin mangé
					local list = Brush.targets(player.page, 2, prey.x, prey.z + Balance.stroke.offset, 0, -1)
					isTouched += if table.find(list, GUM) and gum.painted == 0 then 1 else 0
				end
			end
			T.expectEqual(isTouched, 0)
		end)
	end)

	T.describe("Gomme : le combat", function()
		T.it("elle se colorie comme un dessin : pinceau, troupe, pluie et coups", function()
			for _, source in { "brush", "scribble", "rain", "move" } do
				local sim, player, gum = invite()
				sim:paint(player, GUM, 2, source, { id = "blot" })
				T.expectEqual(gum.painted, 2, source)
			end
			local sim, player, gum = invite()
			player.x, player.z = gum.x, gum.z + Balance.stroke.offset
			sim:stroke(1, player.x, player.z, 0, -1)
			T.expect(gum.painted > 0, "un vrai coup de pinceau")
		end)

		T.it("pleine, même la plus forte des troupes met plus de trois secondes ; maigre, moins de deux", function()
			for _, isFull in { true, false } do
				local sim, player, gum = invite(14)
				if isFull then
					fatten(sim, gum)
				end
				attack(sim, player)
				local seconds = finish(sim, player, "scribble", { id = "volt" })
				if isFull then
					T.expect(seconds > 3 and seconds < 5, `pleine : {seconds} s`)
				else
					T.expect(seconds < 1.8, `maigre : {seconds} s`)
				end
			end
		end)

		T.it("elle n'a pas de couleur : ni dessin rouge à cocher, ni rouge qui accourt pour elle", function()
			local sim, player, gum = invite()
			T.expectEqual(Page.inkOf(gum), nil)
			finish(sim, player, "brush")
			for _, event in sim:drainEvents() do
				if event.type == "pop" then
					T.expectEqual(event.kind, "gum")
					T.expectEqual((event :: any).color, nil)
				end
			end
		end)

		T.it(
			"coloriée, elle éclate et rend le triple, au prix de la peinture fraîche, en plus de son travail",
			function()
				local sim, player, gum = invite()
				run(sim, 12)
				local eaten, work = gum.eaten, gum.work
				player.wallet.Ink = 0
				finish(sim, player, "brush")
				T.expectEqual(gum.state, "rest")
				T.expectEqual(player.wallet.Ink, work + eaten * settings.payback * Balance.page.freshMultiplier)
				T.expectEqual(player.stats.gums.beaten, 1)
				local sum = 0
				for _, ink in player.stats.ink do
					sum += ink
				end
				T.expectNear(sum, player.wallet.Ink, 1e-6, "toute l'encre a son auteur")
			end
		)

		T.it("finie par la troupe, seul son travail paie double", function()
			local sim, player, gum = invite()
			run(sim, 12)
			player.wallet.Ink = 0
			attack(sim, player)
			finish(sim, player, "scribble", { id = "blot" })
			local triple = gum.eaten * settings.payback * Balance.page.freshMultiplier
			T.expectEqual(player.wallet.Ink, gum.work * Balance.page.freshMultiplier + triple)
			T.expectNear(
				player.collection.earned.blot,
				(gum.work + triple) * (gum.work - 2) / gum.work + gum.work,
				1e-6
			)
		end)

		T.it("pots pleins : ce qu'elle rend file à l'atelier, rien n'est perdu", function()
			local sim, player, gum = invite()
			run(sim, 12)
			player.wallet.PotTier = 1
			player.wallet.Ink = Balance.pots[1].capacity
			local due = gum.work + gum.bonus
			finish(sim, player, "brush")
			T.expectEqual(player.wallet.Coins, due * Balance.workshop.coinsPerInk)
			T.expectEqual(player.stats.lost, 0)
		end)

		T.it(
			"frôlée, elle sursaute puis s'écarte, sans que la troupe s'en mêle ; insister engage le combat",
			function()
				local sim, player, gum = invite()
				run(sim, 5)
				player.x, player.z = gum.x, gum.z + 5
				sim:paint(player, GUM, 1, "brush")
				local x, z, eaten = gum.x, gum.z, gum.eaten
				run(sim, settings.startle - 0.1)
				T.expect(gum.x == x and gum.z == z, "elle devait d'abord rester figée")
				T.expectEqual(#run(sim, settings.poke - settings.startle + 0.2, "dash"), 1)
				T.expect((gum.x - player.x) ^ 2 + (gum.z - player.z) ^ 2 > (x - player.x) ^ 2 + (z - player.z) ^ 2)
				T.expect(Layout.onPage(gum.x, gum.z, -4))
				T.expect(not Page.isFresh(gum, sim.now), "frôlée n'est pas attaquée")
				sim:paint(player, GUM, 1, "brush")
				T.expect(Page.isFresh(gum, sim.now), "il insiste : c'est un combat")
				run(sim, 2)
				T.expectEqual(gum.eaten, eaten, "elle oublie de manger")
			end
		)

		T.it(
			"frôlée une seule fois, elle se remet à manger ; frôlée bien plus tard, elle sursaute encore",
			function()
				local sim, player, gum = invite()
				sim:paint(player, GUM, 1, "brush")
				T.expectEqual(#run(sim, 0.1, "poke"), 1)
				run(sim, settings.pokeMemory)
				T.expect(gum.eaten > 0)
				sim:paint(player, GUM, 1, "brush")
				T.expect(not Page.isFresh(gum, sim.now))
				T.expectEqual(#run(sim, 0.1, "poke"), 1)
			end
		)

		T.it("les Bagarreurs la visent d'abord dès que le joueur l'attaque, pas avant", function()
			for _, isAttacked in { false, true } do
				local sim, player, gum = invite()
				player.collection.copies.grumpf = 1
				player.collection.team = { "grumpf" }
				player.wallet.Slots = 1
				sim:syncTroop(player)
				player.x, player.z = gum.x, gum.z + 8
				-- Un autre dessin frais, tout contre lui
				local other = begin(sim, player, 1, 0)[1]
				sim:paint(player, other.index, 1, "brush")
				local scribble = player.scribbles[1]
				scribble.x, scribble.z = other.x, other.z
				if isAttacked then
					attack(sim, player)
				end
				run(sim, 0.1)
				T.expectEqual(scribble.target == gum, isAttacked)
			end
			for _, character in Characters.LIST do
				T.expectEqual(Characters.isFighter(character.id), character.family == "bagarreur")
			end
		end)

		T.it("les coups de Grumpf et de Krok frappent la gomme attaquée, et Krok ne l'avale pas d'un coup", function()
			local Moves = loader:require("src/server/Moves")
			for _, id in { "grumpf", "krok" } do
				for _, isAttacked in { false, true } do
					local sim, player, gum = invite()
					fatten(sim, gum)
					local scribble = { id = id, isFighter = true, x = gum.x, z = gum.z, busyUntil = 0 }
					if isAttacked then
						attack(sim, player)
					end
					sim:drainEvents()
					Moves.start(sim, player, scribble, player.page.items[1], 0)
					local targets = {}
					for _, event in sim:drainEvents() do
						targets = event.targets or targets
					end
					T.expectEqual(targets[1] == GUM, isAttacked, id)
					-- Même une gomme énorme survit à une bouchée
					gum.work = 1000
					run(sim, Balance.moves.lands + 0.1)
					T.expect(gum.painted <= 2 + Balance.moves.grumpf.work * player.page:workOf("small"), id)
				end
			end
		end)

		T.it(
			"tant que le joueur ne l'a pas attaquée, aucun coup ne la touche ; ensuite, tous ceux d'à côté",
			function()
				local Moves = loader:require("src/server/Moves")
				for _, isAttacked in { false, true } do
					for _, id in { "blot", "volt", "tako", "piko" } do
						local sim, player, gum = invite()
						gum.work = 1000
						if isAttacked then
							attack(sim, player)
						end
						local scribble = { id = id, x = gum.x, z = gum.z, busyUntil = 0 }
						-- Le dessin fini est juste à ses pieds
						Moves.start(sim, player, scribble, { index = 1, x = gum.x, z = gum.z, by = { brush = 1 } }, 0)
						run(sim, Balance.moves.lands + 0.1)
						-- Tako ne mouille que des dessins secs : une gomme attaquée ne l'est plus
						T.expectEqual(gum.by.move > 0, isAttacked and id ~= "tako", id)
					end
				end
			end
		)

		T.it("quatre gribouillis suffisent, Bagarreurs en plus : les autres continuent la page", function()
			for name, team in
				{
					["quatre"] = { "blot", "zippy", "plume", "mine", "skwiz", "radin", "tako" },
					["avec un Bagarreur"] = { "blot", "zippy", "plume", "mine", "skwiz", "radin", "grumpf" },
				}
			do
				local sim, player, gum = invite(14)
				player.wallet.Slots, player.collection.team = #team, team
				for _, id in team do
					player.collection.copies[id] = 1
				end
				sim:syncTroop(player)
				player.x, player.z = gum.x, gum.z + 8
				gum.work = 1000
				attack(sim, player)
				run(sim, 2)
				local limit = settings.crowd + (if table.find(team, "grumpf") then 1 else 0)
				T.expect(gum.claims >= settings.crowd and gum.claims <= limit, `{name} : {gum.claims}`)
			end
		end)

		T.it("la troupe lui court après quand elle détale", function()
			local sim, player, gum = invite()
			sim:syncTroop(player)
			player.x, player.z = gum.x, gum.z + 8
			player.scribbles[1].x, player.scribbles[1].z = gum.x, gum.z
			gum.work = 1000
			attack(sim, player)
			run(sim, 6)
			local scribble = player.scribbles[1]
			T.expect(scribble.target == gum)
			T.expect((scribble.x - gum.x) ^ 2 + (scribble.z - gum.z) ^ 2 < 6 ^ 2, "il est resté sur place")
			T.expect(gum.by.scribble > 5, `{gum.by.scribble} couches`)
		end)

		T.it("un joueur qui ne peint pas : sa troupe l'épargne, puis s'y met seule quand elle clignote", function()
			local beaten = 0
			for seed = 1, 6 do
				local sim, player, gum = invite(3, seed)
				player.wallet.Slots = 4
				sim:syncTroop(player)
				player.x, player.z = gum.x, gum.z + 6
				run(sim, settings.stay - settings.warn - 1)
				T.expectEqual(gum.painted, 0, "trop tôt")
				run(sim, settings.warn + 1)
				beaten += player.stats.gums.beaten
			end
			T.expect(beaten > 0, "jamais battue")
		end)
	end)

	T.describe("Gomme : la quête de Pigeon", function()
		-- Cette méthode permet d'amener un joueur à la quête de la gomme, sur la page `number`.
		local function hunt(number: number)
			local sim, player = setup(number)
			player.gumAt = nil
			for _, id in { "sketRamp", "sketSkates", "sketPages", "pigeonThree" } do
				player.quests.done[id] = true
			end
			Quests.restore(player.quests, { pigeonGum = { count = 0 } })
			T.expectEqual(player.quests.quest.id, "pigeonGum")
			return sim, player
		end

		T.it("la première arrive dans les 20 s, quelle que soit la page, même presque finie", function()
			for _, number in { 1, settings.fromPage + 3 } do
				local sim, player = hunt(number)
				for zone = 1, Drawings.BIG_ZONES - 1 do
					sim:paint(player, Page.SLOTS + zone, 1e6, "brush")
				end
				begin(sim, player, 6, 0.5)
				T.expectEqual(#run(sim, 20, "land"), 1, `page {number}`)
			end
		end)

		T.it("emportée par la page qui tourne, une autre revient sur la suivante", function()
			local sim, player = hunt(5)
			begin(sim, player, 6, 0.5)
			T.expectEqual(#run(sim, settings.hunt + 1, "land"), 1)
			sim:turnPage(player)
			run(sim, Balance.page.riseSeconds + Balance.page.turnSeconds + 3)
			begin(sim, player, 6, 0.5)
			T.expectEqual(#run(sim, settings.hunt + 1, "land"), 1)
		end)

		T.it("elle attend que le joueur soit revenu sur la page, et qu'il peigne", function()
			local sim, player = hunt(5)
			begin(sim, player, 6, 0.5)
			player.x, player.z = Layout.CHARACTERS.pigeon.x, Layout.CHARACTERS.pigeon.z
			T.expectEqual(#run(sim, 40, "land"), 0)
			player.x, player.z = 0, 20
			T.expectEqual(#run(sim, 1, "land"), 1)
		end)

		T.it("ratée, une autre revient vite ; battue, la quête est à rendre et le rythme normal reprend", function()
			local sim, player = hunt(5)
			begin(sim, player, 14, 0.8)
			run(sim, settings.hunt + settings.fall + settings.stay + 1)
			T.expectEqual(player.stats.gums.left, 1)
			begin(sim, player, 6, 0.8)
			T.expectEqual(#run(sim, settings.hunt + 1, "land"), 1, "la suivante")
			run(sim, settings.fall)
			finish(sim, player, "brush")
			T.expect(player.quests.isReady)
			for _ = 1, 10 do
				begin(sim, player, 6, 0.8)
				T.expectEqual(#run(sim, settings.every * (1 - settings.jitter) / 10 - 0.5, "land"), 0)
			end
		end)
	end)

	T.describe("Gomme : son départ", function()
		T.it("au bout de 40 s elle s'en va avec tout, et prévient dix secondes avant", function()
			local sim, player, gum = invite()
			run(sim, settings.stay - settings.warn - 1)
			T.expect(gum.seconds > settings.warn, "pas encore")
			run(sim, 2)
			T.expect(gum.seconds <= settings.warn, "elle clignote")
			local ink = player.wallet.Ink
			T.expectEqual(#run(sim, settings.warn, "left"), 1)
			T.expectEqual(gum.state, "left")
			T.expectEqual(player.wallet.Ink, ink)
			T.expectEqual(player.stats.gums.left, 1)
		end)

		T.it("le joueur quitte la page : elle l'attend, sans rien manger ni voir le temps passer", function()
			local sim, player, gum = invite()
			run(sim, 3)
			local left, eaten = gum.leavesAt - sim.now, gum.eaten
			player.x, player.z = Layout.WORKSHOPS[4].x, Layout.WORKSHOPS[4].z
			run(sim, 60)
			T.expectEqual(gum.state, "alive")
			T.expectEqual(gum.eaten, eaten)
			T.expectNear(gum.leavesAt - sim.now, left, 0.1)
		end)

		T.it("la page se tourne avec elle dessus : son ventre est rendu, et la page suivante est propre", function()
			local sim, player, gum = invite()
			run(sim, 10)
			sim:paint(player, GUM, 2, "brush")
			local owed = 0
			for _, item in player.page.items do
				owed += if Page.isAlive(item) then item.painted else 0
			end
			local ink = player.wallet.Ink
			sim:turnPage(player)
			T.expectEqual(gum.state, "gone")
			T.expectNear(player.wallet.Ink - ink, owed + gum.eaten)
			run(sim, Balance.page.riseSeconds + Balance.page.turnSeconds + 0.5)
			T.expectEqual(player.page.items[GUM], nil)
			-- Rien ne plante quand le client demande les changements
			player.page:drainChanges()
			player.page:describeAll()
		end)

		T.it("le joueur quitte le serveur en plein repas : la partie continue pour les autres", function()
			local sim = invite()
			sim:addPlayer(2)
			sim:removePlayer(1)
			run(sim, 2)
			T.expect(sim.players[2] ~= nil)
		end)

		T.it("deux joueurs, chacun la sienne : l'une mange et éclate sans que l'autre le sache", function()
			local sim, player, gum = invite()
			local friend = sim:addPlayer(2)
			friend.welcome, friend.scribbles, friend.lastPaintAt = nil, {}, math.huge
			friend.page.number = settings.fromPage
			friend.page:layout(sim.now, friend.x, friend.z)
			friend.x, friend.z = 0, 20
			run(sim, 3)
			T.expectEqual(friend.page.items[GUM], nil)
			begin(sim, friend, 4, 0.8)
			friend.gumAt = sim.now
			run(sim, settings.fall + 0.1)
			local other = friend.page.items[GUM]
			T.expect(other ~= nil and other ~= gum)
			finish(sim, player, "brush")
			T.expectEqual(gum.state, "rest")
			T.expectEqual(other.state, "alive")
			T.expectEqual(other.painted, 0)
			T.expectEqual(friend.stats.gums.beaten, 0)
		end)
	end)
end
