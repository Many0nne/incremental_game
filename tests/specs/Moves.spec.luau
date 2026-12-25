local Deep = require("../lib/Deep")

return function(T, Loader)
	-- The Deep End et la cité du ciel ouvertes : leurs gribouillis suivent les mêmes règles
	local loader = Deep.city()
	-- Sans monstres : ils ont leurs propres tests (Monsters.spec)
	table.clear(loader:require("src/shared/Species").PAGES)
	local Balance = loader:require("src/shared/Balance")
	local Characters = loader:require("src/shared/Characters")
	local Layout = loader:require("src/shared/Layout")
	local Moves = loader:require("src/server/Moves")
	local Page = loader:require("src/server/Page")
	local Sim = loader:require("src/server/Sim")
	local Wallet = loader:require("src/server/Wallet")

	local settings = Balance.moves
	local DOUBLE = Balance.page.freshMultiplier

	-- Cette méthode permet d'obtenir un hasard reproductible.
	local function dice(seed: number)
		return function(): number
			seed = (seed * 1103515245 + 12345) % 2147483648
			return seed / 2147483648
		end
	end

	-- Cette méthode permet de préparer un joueur au milieu d'une page entière, pots immenses, avec `id` pour seul gribouillis. Il
	-- ne peint pas de lui-même (`isAsleep`) : seul le coup agit. Renvoie la partie, le joueur, le gribouillis et un petit dessin.
	local function setup(id: string, isAwake: boolean?)
		local sim = Sim.new(dice(7))
		local player = sim:addPlayer(1)
		player.welcome = nil
		player.scribbles = {}
		for _ = 1, 90 do
			sim:step(1 / 30)
		end
		player.wallet.PotTier = #Balance.pots
		player.collection.copies[id] = 1
		player.collection.team = { id }
		sim:syncTroop(player)
		local scribble = player.scribbles[1]
		local item = nil
		for _, other in player.page.items do
			if other.class == "small" and other.kind ~= "spray" then
				item = item or other
			end
		end
		player.x, player.z = item.x, item.z
		scribble.x, scribble.z = item.x, item.z
		if not isAwake then
			scribble.busyUntil = math.huge
		end
		sim:drainEvents()
		return sim, player, scribble, item
	end

	-- Cette méthode permet de faire avancer la partie ; renvoie les événements d'un type.
	local function run(sim, seconds: number, kind: string?)
		local list = {}
		for _ = 1, math.round(seconds * 30) do
			sim:step(1 / 30)
			for _, event in sim:drainEvents() do
				if event.type == kind then
					table.insert(list, event)
				end
			end
		end
		return list
	end

	-- Cette méthode permet au gribouillis de finir un dessin ; `isTouched` : le joueur l'a commencé. Renvoie l'événement du coup.
	local function finish(sim, player, scribble, item, isTouched: boolean)
		if isTouched then
			sim:paint(player, item.index, 1, "brush")
		end
		sim:paint(player, item.index, 1e6, "scribble", scribble)
		local found = nil
		for _, event in sim:drainEvents() do
			found = if event.type == "move" then event else found
		end
		return found
	end

	-- Cette méthode permet de lister les dessins où un coup a laissé de la peinture, ou qu'il a finis, sauf `item`.
	local function touched(player, item)
		local list = {}
		for _, other in player.page.items do
			if other ~= item and other.by.move > 0 then
				table.insert(list, other)
			end
		end
		return list
	end

	-- Cette méthode permet de lancer le coup de `id` et d'attendre qu'il touche ses dessins.
	local function strike(id: string)
		local sim, player, scribble, item = setup(id)
		local event = finish(sim, player, scribble, item, true)
		run(sim, settings.lands + 0.05)
		return touched(player, item), player, event, item
	end

	T.describe("Coups en route", function()
		T.it("un coup finit le grand dessin : la page emporte les autres, sans erreur", function()
			local sim, player, scribble = setup("blot")
			local zones = {}
			for _, item in player.page.items do
				if item.zone then
					table.insert(zones, item)
				end
			end
			for index = 2, #zones do
				sim:paint(player, zones[index].index, 1e6, "brush")
			end
			-- Le dernier parti arrive le premier : c'est lui qui tourne la page
			local small = player.page.items[1]
			for _, item in { small, zones[1] } do
				table.insert(
					player.strikes,
					{ at = sim.now, hits = { { item = item, work = 1e6 } }, scribble = scribble }
				)
			end
			run(sim, 0.1)
			T.expectEqual(player.pagesTurned, 1)
			T.expectEqual(#player.strikes, 0)
			T.expectEqual(small.state, "gone", "emporté, pas peint")
		end)
	end)

	T.describe("Règle des coups", function()
		T.it("chacun des gribouillis a son coup et ses réglages", function()
			for _, character in Characters.LIST do
				T.expect(Moves.LIST[character.id], "coup absent : " .. character.id)
				T.expect(settings[character.id], "réglages absents : " .. character.id)
			end
		end)

		T.it("pas de coup sans touche du joueur, pour aucun d'eux", function()
			for _, character in Characters.LIST do
				local sim, player, scribble, item = setup(character.id)
				T.expectEqual(finish(sim, player, scribble, item, false), nil, character.id)
				run(sim, 1)
				T.expectEqual(#touched(player, item), 0, character.id)
				T.expectEqual(player.wallet.Ink, item.work, character.id .. " paie simple")
				T.expectEqual(player.wallet.Coins, 0, character.id)
			end
		end)

		T.it(
			"le joueur ne peint plus depuis trop longtemps : ni coup, ni effet, même sur un dessin qu'il a touché",
			function()
				for _, isLate in { true, false } do
					local sim, player, scribble, item = setup("krok")
					local boombox = nil
					for index = 1, Page.SLOTS do
						local other = player.page.items[index]
						boombox = if other.kind == "boombox" then other else boombox
					end
					sim:paint(player, item.index, 1, "brush")
					sim:paint(player, boombox.index, 1, "brush")
					run(sim, Balance.page.handSeconds + (if isLate then 0.2 else -0.5))
					T.expectEqual(finish(sim, player, scribble, item, false) == nil, isLate)
					sim:paint(player, boombox.index, 1e6, "scribble", scribble)
					T.expectEqual(player.beatStacks, if isLate then 0 else 1)
				end
			end
		)

		T.it(
			"il peint encore, ailleurs : le dessin qu'il a commencé il y a longtemps donne toujours son coup",
			function()
				local sim, player, scribble, item = setup("krok")
				sim:paint(player, item.index, 1, "brush")
				run(sim, Balance.page.handSeconds)
				local other = player.page.items[1]
				sim:paint(player, other.index, 1, "brush")
				run(sim, Balance.page.handSeconds - 1)
				T.expect(finish(sim, player, scribble, item, false) ~= nil)
			end
		)

		T.it("fini par le joueur ou par la pluie : pas de coup non plus", function()
			for _, source in { "brush", "rain" } do
				local sim, player, scribble, item = setup("krok")
				sim:paint(player, item.index, 1, "brush")
				sim:paint(player, item.index, 1e6, source, scribble)
				T.expectEqual(next(player.stats.moves), nil, source)
			end
		end)

		T.it(
			"jamais en chaîne : un coup qui finit des dessins touchés par le joueur n'en lance aucun autre",
			function()
				for _, character in Characters.LIST do
					local sim, player, scribble, item = setup(character.id)
					-- Tous presque finis, tous touchés : le pire cas
					for index = 1, Page.SLOTS do
						local other = player.page.items[index]
						if other ~= item and Page.isAlive(other) then
							sim:paint(player, index, other.work - 1, "brush")
						end
					end
					finish(sim, player, scribble, item, true)
					scribble.busyUntil = 0
					-- Le temps des coups qui durent, sans laisser le gribouillis finir un dessin de lui-même
					local paint = sim.paint
					sim.paint = function(self, owner, index, work, source, by)
						return source ~= "scribble" and paint(self, owner, index, work, source, by)
					end
					run(sim, 6)
					T.expectEqual(player.stats.moves[character.id], 1, character.id)
				end
			end
		)

		T.it("un joueur immobile n'en voit aucun en 3 min, avec sept gribouillis", function()
			local sim, player = setup("blot", true)
			player.collection.team = { "blot", "zippy", "mine", "krok", "tako", "volt", "megalo" }
			for _, id in player.collection.team do
				player.collection.copies[id] = 1
			end
			sim:syncTroop(player)
			T.expectEqual(#run(sim, 180, "move"), 0)
			T.expect(player.stats.pops > 10, "la troupe n'a rien peint : le test ne prouve rien")
		end)

		T.it("toute l'encre passe par les pots : aucun coup ne donne de pièces, pour aucun d'eux", function()
			for _, character in Characters.LIST do
				local sim, player, scribble, item = setup(character.id)
				player.wallet.Ink = 1000
				-- De quoi viser pour chacun : tous commencés
				for index = 1, Page.SLOTS do
					sim:paint(player, index, 1, "brush")
				end
				finish(sim, player, scribble, item, true)
				run(sim, 8)
				T.expectEqual(player.wallet.Coins, 0, character.id)
				T.expect(player.wallet.Ink >= 1000 + item.work * DOUBLE, `{character.id} vide les pots`)
			end
		end)

		T.it("le dessin fini annonce qui fait son coup ; sans coup, rien", function()
			for _, isTouched in { true, false } do
				local sim, player, scribble, item = setup("plume")
				if isTouched then
					sim:paint(player, item.index, 1, "brush")
				end
				sim:paint(player, item.index, 1e6, "scribble", scribble)
				local pop = nil
				for _, event in sim:drainEvents() do
					pop = if event.type == "pop" then event else pop
				end
				T.expectEqual(pop.move, if isTouched then "plume" else nil)
			end
		end)

		T.it("la page qui se tourne emporte les coups en route", function()
			local sim, player, scribble, item = setup("krok")
			finish(sim, player, scribble, item, true)
			sim:turnPage(player)
			run(sim, 1)
			T.expectEqual(#touched(player, item), 0)
		end)

		T.it("il s'arrête le temps de son geste, puis repart travailler", function()
			local sim, player, scribble, item = setup("blot", true)
			finish(sim, player, scribble, item, true)
			local x, z = scribble.x, scribble.z
			run(sim, settings.seconds - 0.1)
			T.expect(scribble.x == x and scribble.z == z, "il a bougé")
			player.x += 30
			run(sim, 1)
			T.expect(scribble.x ~= x or scribble.z ~= z, "il ne repart pas")
		end)
	end)

	T.describe("Encre de chaque gribouillis", function()
		local Collection = loader:require("src/server/Collection")

		-- Cette méthode permet de lire l'encre au nom d'un gribouillis.
		local function earned(player, id: string): number
			return player.collection.earned[id] or 0
		end

		T.it("il compte ce qu'il peint et le double qu'il décroche, pas ce que peint le joueur", function()
			local sim, player, scribble, item = setup("zippy")
			sim:paint(player, item.index, 4, "brush")
			sim:paint(player, item.index, 1e6, "scribble", scribble)
			T.expectNear(earned(player, "zippy"), item.work - 4 + item.work * (DOUBLE - 1))
		end)

		T.it("sans gribouillis, personne n'est crédité", function()
			local sim, player, _, item = setup("blot")
			sim:paint(player, item.index, 1e6, "brush")
			T.expectEqual(next(player.collection.earned), nil)
		end)

		T.it("son coup est à son nom : ce que Krok croque lui revient", function()
			local sim, player, scribble, item = setup("krok")
			finish(sim, player, scribble, item, true)
			local before = earned(player, "krok")
			local ink = player.wallet.Ink
			run(sim, settings.lands + 0.05)
			T.expect(player.wallet.Ink > ink)
			T.expectNear(earned(player, "krok") - before, player.wallet.Ink - ink)
		end)

		T.it("Radin compte son supplément, Plume ce que finissent ses avions, Buvard ce qu'il peint", function()
			local sim, player, scribble, item = setup("radin")
			finish(sim, player, scribble, item, true)
			T.expectNear(earned(player, "radin"), item.work * (DOUBLE + settings.radin.extra) - 1)
			sim, player, scribble, item = setup("plume")
			local far = player.page.items[1]
			sim:paint(player, far.index, 2, "brush")
			finish(sim, player, scribble, item, true)
			run(sim, settings.plume.lands + 0.05)
			T.expectNear(earned(player, "plume"), item.work * DOUBLE - 1 + far.work * DOUBLE - 2)
			sim, player, scribble, item = setup("buvard")
			finish(sim, player, scribble, item, true)
			T.expectNear(earned(player, "buvard"), item.work * DOUBLE - 1)
		end)

		T.it("le double d'un dessin mouillé par Tako revient à Tako, même fini par un autre", function()
			local sim, player, scribble, item = setup("tako")
			local event = finish(sim, player, scribble, item, true)
			run(sim, settings.lands + 0.05)
			local wet = player.page.items[event.targets[1]]
			local before = earned(player, "tako")
			local left = wet.work - wet.painted
			sim:paint(player, wet.index, 1e6, "scribble", { id = "blot" })
			T.expectNear(earned(player, "blot"), left)
			T.expectNear(earned(player, "tako") - before, wet.work - left + wet.work * (DOUBLE - 1))
		end)

		T.it("pendant le cri de Zippy, ce que la troupe peint de plus est à son nom", function()
			local sim, player, scribble, item = setup("zippy")
			finish(sim, player, scribble, item, true)
			local other = nil
			for index = 1, Page.SLOTS do
				local found = player.page.items[index]
				if found ~= item and Page.isAlive(found) then
					other = other or found
				end
			end
			local before = earned(player, "zippy")
			sim:paint(player, other.index, 1e6, "scribble", { id = "blot" })
			local share = settings.zippy.pace / (1 + settings.zippy.pace)
			T.expectNear(earned(player, "zippy") - before, other.work * share)
			T.expectNear(earned(player, "blot"), other.work * (1 - share))
		end)

		T.it("pots pleins : l'encre perdue ne compte pas ; page tournée : l'encre rendue compte", function()
			local sim, player, scribble, item = setup("blot")
			player.wallet.PotTier = 1
			player.wallet.Ink = Balance.pots[1].capacity
			sim:paint(player, item.index, 1e6, "scribble", scribble)
			T.expectEqual(earned(player, "blot"), 0)
			sim, player, scribble, item = setup("blot")
			sim:paint(player, item.index, 3, "scribble", scribble)
			sim:turnPage(player)
			T.expectNear(earned(player, "blot"), 3)
			T.expectEqual(Collection.describeEarned(player.collection), "blot=3")
		end)
	end)

	T.describe("Les 14 coups", function()
		T.it("Blot éclabousse les dessins les plus proches", function()
			local list, player, event = strike("blot")
			T.expectEqual(#event.targets, settings.blot.count)
			T.expectEqual(#list, settings.blot.count)
			local farthest = 0
			for _, other in list do
				farthest = math.max(farthest, Page.distance(other, event.x, event.z))
			end
			for _, other in player.page.items do
				local isHit = table.find(list, other)
				T.expect(isHit or not Page.isAlive(other) or Page.distance(other, event.x, event.z) >= farthest)
			end
		end)

		T.it("Zippy accélère toute la troupe, un moment", function()
			local sim, player, scribble, item = setup("zippy")
			finish(sim, player, scribble, item, true)
			T.expectNear(sim:troopPace(player), 1 + settings.zippy.pace)
			run(sim, settings.zippy.seconds + 0.1)
			T.expectEqual(sim:troopPace(player), 1)
		end)

		T.it("un cri de Zippy ne se prolonge pas : le suivant attend sa fin, puis un temps de souffle", function()
			local sim, player, scribble = setup("zippy")
			local fresh = {}
			for index = 1, Page.SLOTS do
				local other = player.page.items[index]
				if Page.isAlive(other) and not (other.kind == "spray" or other.kind == "boombox") then
					table.insert(fresh, other)
				end
			end
			T.expect(finish(sim, player, scribble, fresh[1], true) ~= nil)
			local untilAt = player.hasteUntil
			run(sim, settings.zippy.seconds / 2)
			T.expectEqual(finish(sim, player, scribble, fresh[2], true), nil, "pendant le cri")
			T.expectEqual(player.hasteUntil, untilAt)
			run(sim, settings.zippy.seconds / 2 + settings.zippy.rest - 1)
			T.expectEqual(sim:troopPace(player), 1, "il souffle")
			T.expectEqual(finish(sim, player, scribble, fresh[3], true), nil, "pendant le souffle")
			run(sim, 1.1)
			T.expect(finish(sim, player, scribble, fresh[4], true) ~= nil)
		end)

		T.it("Grumpf cogne une seule zone du grand dessin", function()
			local list = strike("grumpf")
			T.expectEqual(#list, 1)
			T.expect(list[1].zone ~= nil)
		end)

		T.it("Plume finit les dessins commencés les plus loin de la troupe, payés double même secs", function()
			local sim, player, scribble, item = setup("plume")
			local started = {}
			for index = 1, Page.SLOTS do
				local other = player.page.items[index]
				if other ~= item and other.kind ~= "spray" and #started < 5 then
					sim:paint(player, index, 1, "brush")
					table.insert(started, other)
				end
			end
			run(sim, Balance.page.freshSeconds + 0.2)
			table.sort(started, function(a, b)
				return Page.distance(a, scribble.x, scribble.z) > Page.distance(b, scribble.x, scribble.z)
			end)
			local event = finish(sim, player, scribble, item, true)
			T.expectEqual(#event.targets, settings.plume.count)
			local ink = player.wallet.Ink
			run(sim, settings.lands + 0.05)
			T.expectEqual(player.wallet.Ink, ink, "les avions sont encore en vol")
			run(sim, settings.plume.lands - settings.lands)
			local worth = 0
			for at, other in started do
				T.expectEqual(other.state, if at <= settings.plume.count then "rest" else "alive", `le {at}e plus loin`)
				worth += if at <= settings.plume.count then other.work * DOUBLE else 0
			end
			T.expectEqual(player.wallet.Ink - ink, worth)
		end)

		T.it(
			"Plume sans rien de commencé : une zone commencée avance, d'un dessin moyen au plus ; sinon rien",
			function()
				local sim, player, scribble, item = setup("plume")
				T.expectEqual(#finish(sim, player, scribble, item, true).targets, 0)
				sim, player, scribble, item = setup("plume")
				local zone = player.page.items[Page.SLOTS + 3]
				sim:paint(player, zone.index, 1, "brush")
				finish(sim, player, scribble, item, true)
				run(sim, settings.plume.lands + 0.05)
				T.expectEqual(zone.painted, 1 + player.page:workOf("medium"))
			end
		)

		T.it(
			"Mine avance les dessins identiques sans les finir, et les laisse mouillés : finis par la troupe, ils paient double",
			function()
				local sim, player, scribble, item = setup("mine")
				local twins = {}
				for index = 1, Page.SLOTS do
					local other = player.page.items[index]
					if other ~= item and Page.isAlive(other) and (other.kind == item.kind or #twins == 0) then
						other.kind = item.kind
						table.insert(twins, other)
					end
				end
				finish(sim, player, scribble, item, true)
				run(sim, settings.lands + 0.05)
				T.expectEqual(player.stats.pops, 1, "lui seul est fini")
				for _, twin in twins do
					local most = math.round(settings.mine.work * player.page:workOf("small"))
					T.expectEqual(twin.painted, math.min(most, twin.work - 1))
					T.expect(Page.isAlive(twin) and Page.isFresh(twin, sim.now), "il reste à finir, mouillé")
					local ink = player.wallet.Ink
					sim:paint(player, twin.index, 1e6, "scribble")
					T.expectEqual(player.wallet.Ink - ink, twin.work * DOUBLE)
				end
			end
		)

		T.it(
			"Mine ne finit que les jumeaux que le joueur a entamés, même après la troupe ou un premier coup",
			function()
				local sim, player, scribble, item = setup("mine")
				local twins = {}
				for index = 1, Page.SLOTS do
					local other = player.page.items[index]
					if other ~= item and Page.isAlive(other) and #twins < 2 then
						other.kind = item.kind
						table.insert(twins, other)
					end
				end
				local touched, crew = twins[1], twins[2]
				sim:paint(player, touched.index, 1, "brush")
				-- La troupe a avancé l'autre jusqu'à sa dernière couche : sans trait du joueur, il reste à finir
				sim:paint(player, crew.index, crew.work - 1, "scribble")
				finish(sim, player, scribble, item, true)
				run(sim, settings.lands + 0.05)
				T.expectEqual(crew.painted, crew.work - 1)
				T.expect(Page.isAlive(crew) and Page.isFresh(crew, sim.now), "il reste à finir, mouillé")
				T.expect(
					not Page.isAlive(touched) or touched.painted > 1,
					"le dessin entamé par le joueur avance ou se finit"
				)
			end
		)

		T.it("Krok croque les petits dessins les plus proches, et eux seuls", function()
			local list, player = strike("krok")
			T.expectEqual(#list, settings.krok.count)
			for _, other in list do
				T.expectEqual(other.class, "small")
			end
			T.expectEqual(player.stats.pops, 1 + settings.krok.count)
		end)

		T.it("Skwiz peint tout ce que traverse sa prochaine course, puis s'arrête", function()
			local sim, player, scribble, item = setup("skwiz", true)
			finish(sim, player, scribble, item, true)
			local act = scribble.act
			T.expect(act ~= nil)
			-- Un dessin frais à l'autre bout : elle y court
			local goal = nil
			for index = 1, Page.SLOTS do
				local other = player.page.items[index]
				local distance = Page.distance(other, player.x, player.z)
				if Page.isAlive(other) and distance > 25 and distance < 45 then
					goal = goal or other
				end
			end
			sim:paint(player, goal.index, 1, "brush")
			run(sim, 4)
			T.expect(act.done[goal], "elle n'a pas peint sur son passage")
			-- Elle peut avoir fini ce dessin touché, et gagné une nouvelle course : la première, elle, est terminée
			T.expect(scribble.act ~= act, "la course ne s'arrête pas")
		end)

		T.it(
			"Skwiz qui n'a nulle part où courir perd sa course : elle ne peint pas longtemps après le joueur",
			function()
				local sim, player, scribble, item = setup("skwiz", true)
				for _, other in player.page.items do
					if other ~= item then
						other.state = "gone"
					end
				end
				finish(sim, player, scribble, item, true)
				T.expect(scribble.act ~= nil)
				run(sim, settings.seconds + settings.skwiz.waits + 0.2)
				T.expectEqual(scribble.act, nil)
			end
		)

		T.it("Mégalo cesse de peindre quand le joueur s'arrête, même en plein coup", function()
			local sim, player, scribble, item = setup("megalo", true)
			finish(sim, player, scribble, item, true)
			player.lastPaintAt = sim.now - Balance.page.handSeconds + settings.seconds + 1
			run(sim, settings.seconds + 1.1)
			local before = player.stats.ink.move
			for _, other in player.page.items do
				before += other.by.move
			end
			T.expect(scribble.act ~= nil, "il est encore géant")
			run(sim, 3)
			local after = player.stats.ink.move
			for _, other in player.page.items do
				after += other.by.move
			end
			T.expect(after <= before, `{before} puis {after}`)
		end)

		T.it("Radin : une zone du grand dessin ne gagne que la mesure d'un dessin moyen", function()
			local sim, player, scribble = setup("radin")
			local zone = player.page.items[Page.SLOTS + 1]
			sim:paint(player, zone.index, 1, "brush")
			sim:paint(player, zone.index, 1e6, "scribble", scribble)
			local medium = player.page:workOf("medium")
			T.expectEqual(player.wallet.Ink, zone.work * DOUBLE + medium * settings.radin.extra)
		end)

		T.it("Radin fait payer un dessin bien plus que le double", function()
			local sim, player, scribble, item = setup("radin")
			finish(sim, player, scribble, item, true)
			T.expectEqual(player.wallet.Ink, item.work * (DOUBLE + settings.radin.extra))
		end)

		T.it("Boucan rallume les dessins commencés, même secs, et pas les autres", function()
			local sim, player, scribble, item = setup("boucan")
			local started = {}
			for index = 1, Page.SLOTS do
				local other = player.page.items[index]
				if other ~= item and Page.isAlive(other) and #started < 3 then
					sim:paint(player, index, 1, "brush")
					table.insert(started, other)
				end
			end
			run(sim, Balance.page.freshSeconds + 0.2)
			for _, other in started do
				T.expect(not Page.isFresh(other, sim.now), "il devait être sec")
			end
			finish(sim, player, scribble, item, true)
			run(sim, settings.lands + 0.05)
			for _, other in started do
				T.expect(Page.isFresh(other, sim.now) or not Page.isAlive(other))
			end
			T.expectEqual(#touched(player, item), #started)
		end)

		T.it("Tako mouille des dessins : ils paient double, sans donner droit à un coup", function()
			local sim, player, scribble, item = setup("tako")
			local event = finish(sim, player, scribble, item, true)
			T.expectEqual(#event.targets, settings.tako.count)
			run(sim, settings.lands + 0.05)
			local wet = player.page.items[event.targets[1]]
			T.expect(Page.isFresh(wet, sim.now))
			local before = player.wallet.Ink
			T.expectEqual(finish(sim, player, scribble, wet, false), nil)
			T.expectEqual(player.wallet.Ink - before, wet.work * DOUBLE)
		end)

		T.it("Buvard ajoute une feuille aux pots, jusqu'à son maximum : ils tiennent plus d'encre", function()
			local sim, player, scribble = setup("buvard")
			local pot = Balance.pots[player.wallet.PotTier].capacity
			for count = 1, settings.buvard.most + 2 do
				Moves.start(sim, player, scribble, player.page.items[1])
				local sheets = math.min(count, settings.buvard.most)
				T.expectEqual(player.wallet.Sheets, sheets)
				T.expectEqual(Wallet.capacity(player.wallet), math.round(pot * (1 + sheets * settings.buvard.share)))
			end
		end)

		T.it("Piko touche tous les dessins autour, et aucun plus loin", function()
			local list, player, event, item = strike("piko")
			T.expect(#list >= 2, `{#list} dessins`)
			for _, other in player.page.items do
				if other ~= item and (Page.isAlive(other) or table.find(list, other)) then
					local isNear = Page.distance(other, item.x, item.z) <= settings.piko.radius
					T.expectEqual(table.find(event.targets, other.index) ~= nil, isNear)
				end
			end
		end)

		T.it("Volt finit les dessins les plus proches, petits ou moyens, jamais une zone", function()
			local list, player = strike("volt")
			T.expectEqual(#list, settings.volt.count)
			for _, other in list do
				T.expectEqual(other.zone, nil)
				T.expectEqual(other.state, "rest")
			end
			T.expectEqual(player.stats.pops, 1 + settings.volt.count)
		end)

		T.it(
			"Kado laisse deux taches d'encre au sol : au joueur d'aller les prendre, et elles sont à son nom",
			function()
				local sim, player, scribble, item = setup("kado")
				sim:paint(player, item.index, 1, "brush")
				sim:paint(player, item.index, 1e6, "scribble", scribble)
				local drop = nil
				for _, event in sim:drainEvents() do
					drop = if event.type == "drop" then event else drop
				end
				T.expectEqual(#drop.list, settings.kado.drops)
				T.expectEqual(drop.by, "kado")
				T.expectEqual(drop.seconds, settings.kado.lasts)
				local worth, ink = 0, player.wallet.Ink
				for _, token in drop.list do
					T.expectEqual(token.kind, "ink")
					worth += token.amount
				end
				T.expectNear(worth, settings.kado.work * player.page:workOf("small") * player.page.inkPerWork, 1)
				run(sim, 1)
				T.expectEqual(player.wallet.Ink, ink, "rien sans aller les chercher")
				local before = player.collection.earned.kado
				for _, token in drop.list do
					player.x, player.z = token.x, token.z
					run(sim, 0.1)
				end
				T.expectEqual(player.wallet.Ink - ink, worth)
				T.expectNear(player.collection.earned.kado - before, worth)
				T.expectEqual(player.stats.monsters.ink, 0, "ce n'est pas un butin")
				-- Pas ramassées, elles s'effacent
				local other = player.page.items[2]
				finish(sim, player, scribble, other, true)
				player.x, player.z = -60, 40
				run(sim, settings.kado.lasts + 0.1)
				T.expectEqual(#player.drops, 0)
			end
		)

		T.it("Plouf éclabousse tous les dessins autour, et aucun plus loin", function()
			local hits, player, event, item = strike("plouf")
			T.expect(#event.targets > 0)
			for _, other in player.page.items do
				if other ~= item and other.state ~= "draw" then
					local isNear = Page.distance(other, item.x, item.z) <= settings.plouf.radius
					T.expectEqual(table.find(hits, other) ~= nil, isNear)
				end
			end
		end)

		T.it("Méduz rend géant le pinceau du joueur, un moment ; puis un temps de souffle", function()
			local Brush = loader:require("src/server/Brush")
			for tier = 1, #Balance.brushes do
				local own, giant = Brush.held(tier, false), Brush.held(tier, true)
				T.expectEqual(giant.work, own.work * settings.meduz.layers)
				local size = if own.shape == "nearest" then "reach" else "width"
				T.expectNear(giant[size], own[size] * settings.meduz.wide)
				T.expect(own.shape ~= "nearest" or giant.count > own.count, `pinceau {tier}`)
			end
			local sim, player, scribble, item = setup("meduz")
			local event = finish(sim, player, scribble, item, true)
			T.expectEqual(event.seconds, settings.meduz.seconds)
			local goal = player.page.items[2]
			player.x, player.z = goal.x, goal.z + Balance.stroke.offset
			run(sim, 0.1)
			local earned = player.collection.earned.meduz or 0
			T.expect(sim:stroke(1, player.x, player.z, 0, -1))
			T.expectEqual(goal.painted, math.min(Balance.brushes[1].work * settings.meduz.layers, goal.work))
			-- Ce qu'elle a fait poser de plus est à elle, une fois le dessin payé
			sim:paint(player, goal.index, 1e6, "rain")
			T.expectNear(
				(player.collection.earned.meduz or 0) - earned,
				goal.by.brush * (1 - 1 / settings.meduz.layers),
				0.01
			)
			-- Ni prolongé, ni relancé pendant le souffle
			local untilAt = player.wideUntil
			T.expectEqual(finish(sim, player, scribble, player.page.items[3], true), nil)
			T.expectEqual(player.wideUntil, untilAt)
			run(sim, settings.meduz.seconds)
			local plain = player.page.items[4]
			player.x, player.z = plain.x, plain.z + Balance.stroke.offset
			sim:stroke(1, player.x, player.z, 0, -1)
			T.expectEqual(plain.painted, Balance.brushes[1].work, "redevenu normal")
			T.expectEqual(finish(sim, player, scribble, player.page.items[5], true), nil, "elle souffle")
			run(sim, settings.meduz.rest)
			T.expect(finish(sim, player, scribble, player.page.items[6], true) ~= nil, "elle repart")
		end)

		T.it("Splaf traverse toute la page à la hauteur du dessin fini, sans en sortir", function()
			local hits, _, event, item = strike("splaf")
			T.expect(#event.targets > 0 and #event.targets <= settings.splaf.count)
			for _, other in hits do
				T.expect(math.abs(other.z - item.z) <= settings.splaf.width / 2, `à {other.z - item.z} studs`)
			end
			local far = 0
			for _, index in event.targets do
				far = math.max(far, math.abs(hits[1].x - item.x))
			end
			T.expect(far > 0)
		end)

		T.it("Vrill perce un couloir droit, du dessin fini au dernier touché, et n'en sort pas", function()
			local hits, _, event, item = strike("vrill")
			T.expect(#event.targets > 1 and #event.targets <= settings.vrill.most, `{#event.targets} dessins`)
			T.expectEqual(event.from.x, item.x, "le couloir part du dessin fini")
			local wayX, wayZ = event.to.x - item.x, event.to.z - item.z
			local long = math.sqrt(wayX ^ 2 + wayZ ^ 2)
			T.expect(long <= settings.vrill.long + 4 + 1e-6, `{long} studs`)
			T.expect(math.abs(wayX) > math.abs(wayZ), "de côté, jamais vers le fond de la page")
			for _, other in hits do
				local dx, dz = other.x - item.x, other.z - item.z
				local across = math.abs(dx * wayZ - dz * wayX) / long
				T.expect(across - other.radius <= settings.vrill.width / 2 + 1e-6, `à {across} studs du trait`)
				T.expect(dx * wayX + dz * wayZ >= 0, "derrière lui")
			end
		end)

		T.it("Flash touche ses dessins de proche en proche dans un large couloir", function()
			local _, player, event, item = strike("flash")
			T.expect(#event.targets > 3 and #event.targets <= settings.flash.most, `{#event.targets} dessins`)
			for _, index in event.targets do
				local other = player.page.items[index]
				local away = math.sqrt((other.x - item.x) ^ 2 + (other.z - item.z) ^ 2)
				T.expect(away <= math.sqrt(settings.flash.long ^ 2 + (settings.flash.width / 2) ^ 2), `à {away}`)
			end
		end)

		T.it("Bizou pique les cinq dessins les plus proches", function()
			local _, player, event, item = strike("bizou")
			T.expectEqual(#event.targets, settings.bizou.count)
			local far = 0
			for _, index in event.targets do
				far = math.max(far, Page.distance(player.page.items[index], item.x, item.z))
			end
			for index, other in player.page.items do
				if other ~= item and other.state ~= "draw" and not table.find(event.targets, index) then
					T.expect(Page.distance(other, item.x, item.z) >= far - 1e-6, `dessin {index} oublié`)
				end
			end
		end)

		T.it(
			"Ouate peint à peine ; ses dessins restent mouillés longtemps, et la peinture du joueur aussi",
			function()
				local fresh, set = Balance.page.freshSeconds, settings.ouate
				local sim, player, scribble, item = setup("ouate")
				local event = finish(sim, player, scribble, item, true)
				T.expectEqual(event.seconds, set.seconds)
				-- Son geste fini, elle se remettrait à peindre
				scribble.busyUntil = math.huge
				run(sim, settings.lands + 0.05)
				for _, other in touched(player, item) do
					T.expect(
						Page.isAlive(other) and other.painted < other.work / 2,
						"un soupçon de couleur, rien de fini"
					)
				end
				T.expect(#event.targets >= set.near, `{#event.targets} dessins`)
				local wet = player.page.items[event.targets[1]]
				-- Ce que le joueur peint pendant la brume sèche plus tard que d'habitude ; ce double-là est à elle
				local own = nil
				for _, other in player.page.items do
					if
						Page.isAlive(other)
						and other.class == "medium"
						and not table.find(event.targets, other.index)
					then
						own = own or other
					end
				end
				sim:paint(player, own.index, 1, "brush")
				run(sim, fresh + 1)
				T.expect(Page.isFresh(wet, sim.now) and Page.isFresh(own, sim.now), "encore mouillés")
				local before = player.collection.earned.ouate or 0
				sim:paint(player, own.index, 1e6, "scribble", nil)
				T.expect(
					(player.collection.earned.ouate or 0) > before,
					"le double de ce qui aurait séché est à elle"
				)
				-- Ni prolongé, ni relancé avant son souffle ; après la brume, tout sèche comme d'habitude
				T.expectEqual(finish(sim, player, scribble, player.page.items[3], true), nil)
				run(sim, set.seconds - fresh)
				local plain = nil
				for _, other in player.page.items do
					if Page.isAlive(other) and other.class == "medium" and not other.wasFresh then
						plain = plain or other
					end
				end
				sim:paint(player, plain.index, 1, "brush")
				run(sim, fresh + 0.2)
				T.expect(not Page.isFresh(plain, sim.now), "sec comme d'habitude")
			end
		)

		T.it(
			"Ouate, coup parti juste après le dernier geste : rien ne reste mouillé plus longtemps que ce geste",
			function()
				local sim, player, scribble, item = setup("ouate")
				sim:paint(player, item.index, 1, "brush")
				local last = sim.now
				-- La main du joueur compte encore un moment (page.handSeconds) : la brume part tout à la fin
				run(sim, Balance.page.handSeconds - 0.5)
				sim:paint(player, item.index, 1e6, "scribble", scribble)
				scribble.busyUntil = math.huge
				run(sim, settings.lands + 0.05)
				local wet = 0
				for _, other in player.page.items do
					wet += if Page.isFresh(other, sim.now) then 1 else 0
					T.expect(
						other.freshUntil <= last + settings.ouate.dries + settings.lands + 0.1,
						"mouillé trop longtemps"
					)
				end
				T.expect(wet >= settings.ouate.near / 2, `{wet} dessins mouillés`)
			end
		)

		T.it("Ouate n'est créditée que des doubles qu'elle a permis", function()
			local fresh = Balance.page.freshSeconds
			local sim, player, scribble, item = setup("ouate")
			finish(sim, player, scribble, item, true)
			scribble.busyUntil = math.huge
			-- Sa brume finie, et tout ce qu'elle avait mouillé sec : elle n'est plus pour rien dans la suite
			run(sim, settings.ouate.seconds + settings.ouate.dries + 1)
			local plain = nil
			for _, other in player.page.items do
				if Page.isAlive(other) and other.class == "medium" and other.crew.ouate == nil then
					plain = plain or other
				end
			end
			-- Un autre le garde frais en le peignant, bien après l'heure où il aurait séché
			sim:paint(player, plain.index, 1, "brush")
			for _ = 1, (fresh + 3) * 10 do
				Page.keepFresh(plain, 0.5, sim.now)
				run(sim, 0.1)
			end
			T.expect(Page.isFresh(plain, sim.now), "encore frais, sans elle")
			local before = player.collection.earned.ouate or 0
			sim:paint(player, plain.index, 1e6, "scribble", { id = "blot" })
			T.expectEqual(player.collection.earned.ouate or 0, before, "ce double n'est pas à elle")
			T.expect((player.collection.earned.blot or 0) > 0, "il est à qui finit")
		end)

		T.it("Ouate ne finit jamais un dessin, même touché par le joueur et presque fini", function()
			local sim, player, scribble, item = setup("ouate")
			-- Les voisins : à une couche, puis à deux couches de la fin
			local almost = {}
			for _, other in player.page.items do
				if other ~= item and Page.isAlive(other) and not other.zone and #almost < 6 then
					sim:paint(player, other.index, other.work - 1 - #almost % 2, "brush")
					table.insert(almost, other)
				end
			end
			finish(sim, player, scribble, item, true)
			scribble.busyUntil = math.huge
			local pops = player.stats.pops
			run(sim, settings.lands + 0.05)
			T.expectEqual(#almost, 6)
			for _, other in almost do
				T.expect(Page.isAlive(other) and other.painted < other.work, `dessin {other.index} fini par la brume`)
				T.expect(Page.isFresh(other, sim.now), "mais mouillé")
			end
			T.expectEqual(player.stats.pops, pops)
		end)

		T.it("Mégalo, géant, piétine plusieurs dessins sans quitter la page, puis redevient petit", function()
			local sim, player, scribble, item = setup("megalo", true)
			local event = finish(sim, player, scribble, item, true)
			T.expectEqual(event.seconds, settings.megalo.seconds)
			-- Le crayon retrace les premiers piétinés avant la fin : on garde le plus grand nombre vu
			local most = 0
			for _ = 1, (settings.seconds + settings.megalo.seconds + 0.2) * 30 do
				sim:step(1 / 30)
				most = math.max(most, #touched(player, item))
				T.expect(Layout.onPage(scribble.x, scribble.z, 8), `{scribble.x}, {scribble.z}`)
			end
			T.expect(most >= 4, `{most} dessins`)
			T.expectEqual(scribble.act, nil)
		end)
	end)
end
