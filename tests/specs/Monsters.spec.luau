-- Les monstres des pages (#84, docs/design/monstres.md) : une règle, un test.
local Deep = require("../lib/Deep")

return function(T, Loader)
	-- The Deep End ouverte : ses gribouillis se battent comme les autres
	local loader = Deep.new()
	local testing = Loader.new()
	local Bot = testing:require("tests/lib/Bot")
	local TrialWorld = testing:require("tests/lib/TrialWorld")
	local Balance = loader:require("src/shared/Balance")
	local Characters = loader:require("src/shared/Characters")
	local Fields = loader:require("src/shared/Fields")
	local Layout = loader:require("src/shared/Layout")
	local Species = loader:require("src/shared/Species")
	local Monsters = loader:require("src/server/Monsters")
	local Moves = loader:require("src/server/Moves")
	local Page = loader:require("src/server/Page")
	local Sim = loader:require("src/server/Sim")

	local settings = Balance.monsters
	local STEP = 1 / 30

	-- Cette méthode permet d'obtenir un hasard reproductible.
	local function dice(seed: number)
		return function(): number
			seed = (seed * 1103515245 + 12345) % 2147483648
			return seed / 2147483648
		end
	end

	-- Cette méthode permet de préparer un joueur au milieu de sa page, sans gribouillis, avec un premier achat (des pots immenses) ;
	-- `fields` : d'autres pages que celles du jeu.
	local function setup(seed: number?, fields)
		local sim = Sim.new(dice(seed or 7), fields)
		local player = sim:addPlayer(1)
		player.welcome, player.scribbles = nil, {}
		player.wallet.PotTier = #Balance.pots
		-- Toutes les portes ouvertes : ici, ce sont les monstres qu'on juge
		player.zones.docks, player.zones.fair, player.zones.hill, player.zones.deep = true, true, true, true
		local field = player.page.field
		player.x, player.z = field.x, field.z
		return sim, player, Monsters.of(player.page)
	end

	-- Cette méthode permet de faire avancer la partie ; renvoie les événements du type voulu, ou de l'acte voulu.
	local function run(sim, seconds: number, wanted: string?)
		local list = {}
		for _ = 1, math.round(seconds / STEP) do
			sim:step(STEP)
			for _, event in sim:drainEvents() do
				if event.type == wanted or event.type == "monster" and event.act == wanted then
					table.insert(list, event)
				end
			end
		end
		return list
	end

	-- Cette méthode permet de réveiller le premier monstre de la page, le joueur à `distance` studs de lui ; l'autre reste absent.
	local function meet(distance: number?, seed: number?, fields)
		local sim, player, monsters = setup(seed, fields)
		local monster = monsters[1]
		for id = 2, #monsters do
			monsters[id].readyAt = math.huge
		end
		player.x, player.z = monster.homeX - 20, monster.homeZ
		run(sim, settings.appear + 0.1)
		T.expect(Monsters.isAwake(monster), "il devait être là")
		player.x, player.z = monster.x - (distance or 20), monster.z
		return sim, player, monster
	end

	-- Cette méthode permet de donner une équipe au joueur, autour de lui.
	local function crew(sim, player, team: { string })
		player.wallet.Slots, player.collection.team = #team, table.clone(team)
		for _, id in team do
			player.collection.copies[id] = 1
		end
		sim:syncTroop(player)
	end

	-- Cette méthode permet de lister ceux qui combattent, dans l'ordre alphabétique.
	local function fighters(player): string
		local list = {}
		for _, scribble in player.scribbles do
			if scribble.target and scribble.target.species then
				table.insert(list, scribble.id)
			end
		end
		table.sort(list)
		return table.concat(list, ",")
	end

	T.describe("Monstres : les données", function()
		T.it("cinq espèces, une par zone, un ou deux monstres par page, aucun dans la ruelle", function()
			T.expectEqual(#Species.LIST, 5)
			T.expectEqual(Species.PAGES.alley, nil)
			for id, lairs in Species.PAGES do
				T.expect(#lairs == 1 or #lairs == 2, id)
				for _, lair in lairs do
					local species = Species.BY_ID[lair.species]
					T.expect(species, `{id} : {lair.species}`)
					T.expectEqual(species.id, Species.BY_ID[lairs[1].species].id, id)
					T.expect(lair.level >= species.level, id)
					T.expect(math.abs(lair.x) < 1 and math.abs(lair.z) < 1, id)
				end
			end
		end)

		T.it(
			"chacune des règles du plan : KO en 4 à 7 coups, retour en 1 à 5 min, plus lents qu'un joueur",
			function()
				local before = 0
				for _, species in Species.LIST do
					local blows = math.ceil(Balance.health.most / species.hit)
					T.expect(blows >= 4 and blows <= 7, `{species.id} : KO en {blows} coups`)
					T.expect(species.back >= 60 and species.back <= 300, species.id)
					T.expect(species.speed < 16, species.id)
					T.expect(species.windup >= 0.6, `{species.id} : le temps de voir venir le coup`)
					T.expect(species.health > before, `{species.id} : plus fort que ceux d'avant`)
					before = species.health
				end
				T.expect(Species.health(Species.BY_ID.eraser, 2) > Species.health(Species.BY_ID.eraser, 1))
			end
		)
	end)

	T.describe("Monstres : ils viennent", function()
		T.it("jamais avant le premier achat, puis dès que le joueur approche", function()
			local sim, player, monsters = setup()
			player.wallet.PotTier = 1
			player.x, player.z = monsters[1].homeX - 20, monsters[1].homeZ
			T.expectEqual(#run(sim, 30, "appear"), 0)
			player.wallet.PotTier = 2
			player.x += 3
			local event = run(sim, 0.1, "appear")[1]
			T.expect(event, "il devait venir")
			T.expectEqual(event.species, "eraser")
			T.expectEqual(event.health, monsters[1].most)
			T.expectEqual(event.field, "first")
		end)

		T.it(
			"qui n'achète jamais rien les rencontre après deux pages tournées : la quête 5 ne le bloque pas",
			function()
				local _, player = setup()
				player.wallet.PotTier = 1
				for pages = 0, 3 do
					player.pagesTurned = pages
					T.expectEqual(Monsters.areOpen(player), pages >= settings.pages, `{pages} pages`)
				end
			end
		)

		T.it("un joueur loin de leurs repaires n'en voit aucun", function()
			local sim, player, monsters = setup()
			for _, monster in monsters do
				T.expect((monster.homeX ^ 2 + monster.homeZ ^ 2) ^ 0.5 > settings.sight, "repaire trop central")
			end
			player.x, player.z = 0, 0
			for _ = 1, 5 do
				player.x = -player.x + 3
				T.expectEqual(#run(sim, 5, "appear"), 0)
			end
		end)

		T.it("jamais à travers la vitre d'une zone fermée, ni pour un joueur au pied d'une page perchée", function()
			local deck = Fields.find("deck")
			for _, case in { { isOpen = true }, { isOpen = false }, { isOpen = true, y = 0.6 } } do
				local sim, player, monsters = setup(3, { deck })
				player.zones.docks, player.y = case.isOpen or nil, case.y
				player.x, player.z = monsters[1].homeX, monsters[1].homeZ + 20
				local count = #run(sim, 1, "appear")
				T.expectEqual(
					count,
					if case.isOpen and not case.y then 1 else 0,
					`ouverte {case.isOpen}, pieds {case.y}`
				)
			end
		end)

		T.it("jamais sous ses pieds, toujours sur la page, même s'il attend sur le repaire", function()
			for _, field in TrialWorld.planned(loader) do
				for seed = 1, 10 do
					local sim, player, monsters = setup(seed, { field })
					player.x, player.z = monsters[1].homeX, monsters[1].homeZ
					local event = run(sim, 0.1, "appear")[1]
					T.expect(event, field.id)
					local gap = math.sqrt((event.x - player.x) ^ 2 + (event.z - player.z) ^ 2)
					T.expect(gap >= settings.away - 0.1, `{field.id}, graine {seed} : {gap} studs`)
					T.expect(Fields.covers(field, event.x, event.z, -1), `{field.id} : hors de la page`)
				end
			end
		end)

		T.it("on le voit surgir 0,8 s : ni il bouge, ni il se blesse", function()
			local sim, player, monsters = setup()
			local monster = monsters[1]
			player.x, player.z = monster.homeX - 20, monster.homeZ
			run(sim, settings.appear - 0.1)
			T.expect(not Monsters.hurt(sim, player, monster, 1e6, "move"))
			T.expectEqual(monster.health, monster.most)
			T.expectEqual(monster.x, monster.homeX)
			run(sim, 1)
			T.expect(monster.x < monster.homeX, "il marche vers le joueur")
		end)

		T.it("battu, il revient après son délai, pas avant", function()
			local sim, player, monster = meet()
			T.expect(Monsters.hurt(sim, player, monster, 1e6, "brush"))
			local left = monster.species.back
			for _ = 1, math.floor(left) - 1 do
				player.x += if player.x > monster.homeX - 20 then -3 else 3
				T.expectEqual(#run(sim, 1, "appear"), 0)
			end
			player.x += 3
			T.expectEqual(#run(sim, 2, "appear"), 1)
			T.expectEqual(monster.health, monster.most)
		end)

		T.it("chaque joueur a les siens", function()
			local sim, player, monster = meet()
			local friend = sim:addPlayer(2)
			friend.x, friend.z = player.x, player.z
			run(sim, 1)
			local other = Monsters.of(friend.page)[1]
			T.expect(other ~= monster)
			T.expectEqual(other.state, "absent", "il n'a encore rien acheté")
			Monsters.hurt(sim, player, monster, 1e6, "brush")
			T.expectEqual(friend.stats.monsters.beaten, 0)
			T.expectEqual(#friend.drops, 0)
			sim:removePlayer(1)
			run(sim, 1)
		end)
	end)

	T.describe("Monstres : ils frappent", function()
		T.it("il annonce son coup, puis enlève de la vie, et rien d'autre", function()
			for _, field in TrialWorld.planned(loader) do
				local sim, player, monster = meet(6, 3, { field })
				local species = monster.species
				player.wallet.Ink = 1000
				local windup = run(sim, 3, "windup")[1]
				T.expect(windup, field.id)
				T.expectEqual(windup.seconds, species.windup)
				-- Le jeu continue : le joueur ne bouge pas
				for _ = 1, 60 do
					if player.stats.monsters.hits > 0 then
						break
					end
					run(sim, STEP)
				end
				T.expectEqual(player.stats.monsters.hits, 1, field.id)
				T.expectEqual(player.health, Balance.health.most - species.hit, field.id)
				T.expectEqual(player.wallet.Ink, 1000, "l'encre ne tombe qu'au KO")
				T.expectEqual(#player.drops, 0)
			end
		end)

		T.it("un pas de côté pendant l'annonce suffit à l'esquiver", function()
			local sim, player, monster = meet(6)
			player.wallet.Ink = 1000
			while monster.state ~= "windup" do
				run(sim, STEP)
			end
			local dodged = false
			for _ = 1, 60 do
				-- La marche d'un joueur, sans chaussures
				player.x -= 16 * STEP
				for _, event in run(sim, STEP, "strike") do
					dodged = not event.isHit
				end
			end
			T.expect(dodged, "il devait frapper dans le vide")
			T.expectEqual(player.wallet.Ink, 1000)
		end)

		T.it(
			"sorti de la zone à l'écran, il n'est pas touché, malgré le trajet des messages ; resté dedans, si",
			function()
				-- [secondes après la fin de l'annonce où le serveur voit le joueur sortir] = touché ; 0,12 s de trajet dans chaque sens font 0,24 s
				for late, isHit in { [-0.1] = false, [0.1] = false, [0.2] = false, [0.4] = true, [99] = true } do
					local sim, player, monster = meet(12)
					while monster.state ~= "windup" do
						run(sim, STEP)
					end
					local outAt, strikes = monster.hitAt + late, {}
					for _ = 1, 45 do
						if sim.now >= outAt then
							player.x = monster.x - 20
						end
						for _, event in run(sim, STEP, "strike") do
							table.insert(strikes, event.isHit)
						end
					end
					T.expectEqual(strikes[1], isHit, `sorti à {late} s`)
				end
				-- Arrivé après la fin de l'annonce : trop tard pour être touché
				local sim, player, monster = meet(12)
				while monster.state ~= "windup" do
					run(sim, STEP)
				end
				player.x = monster.x - 12
				local events = {}
				while #events == 0 do
					events = run(sim, STEP, "strike")
				end
				T.expectEqual(events[1].isHit, false)
				T.expect(sim.now <= monster.strikeAt - monster.species.every + STEP * 2)
			end
		)

		T.it("chaque annonce laisse le temps de réagir : un enfant met 0,4 s à bouger", function()
			local lines = {}
			for _, field in TrialWorld.planned(loader) do
				local species = Species.BY_ID[(Species.PAGES[field.id] or { { species = "none" } })[1].species]
				if species and not lines[species.id] then
					-- Le plus long retard qui laisse esquiver, droit de côté puis en reculant, depuis là où il l'a rattrapé
					local slack = {}
					for way = 0, 1 do
						slack[way] = 0
						for late = 0, 30 do
							local sim, player, monster = meet(12, 3, { field })
							while monster.state ~= "windup" do
								run(sim, STEP)
							end
							local dx, dz = player.x - monster.x, player.z - monster.z
							local length = math.sqrt(dx * dx + dz * dz)
							dx, dz = dx / length, dz / length
							local goX, goZ = if way == 0 then dz else dx, if way == 0 then -dx else dz
							local isHit = nil
							for frame = 1, 40 do
								if frame > late then
									player.x += goX * 16 * STEP
									player.z += goZ * 16 * STEP
								end
								for _, event in run(sim, STEP, "strike") do
									isHit = if isHit == nil then event.isHit else isHit
								end
							end
							if isHit == false then
								slack[way] = late * STEP
							else
								break
							end
						end
					end
					lines[species.id] = true
					print(
						string.format(
							"  %s : esquive en partant au plus tard %.2f s après l'annonce, de côté ; %.2f s en reculant",
							species.id,
							slack[0],
							slack[1]
						)
					)
					T.expect(slack[0] >= 0.4, `{species.id} : {slack[0]} s de côté`)
					T.expect(slack[1] >= 0.4, `{species.id} : {slack[1]} s en reculant`)
				end
			end
		end)

		T.it("jamais deux coups en 1,5 s, même face à deux monstres", function()
			local sim, player, monsters = setup()
			for _, monster in monsters do
				monster.homeX, monster.homeZ = 20, 0
			end
			local hits, last = 0, -math.huge
			player.wallet.Ink = 1e4
			for _ = 1, 60 / STEP do
				player.lastPaintAt, player.health = sim.now, Balance.health.most
				for _, event in run(sim, STEP, "strike") do
					if event.isHit then
						T.expect(sim.now - last >= settings.safe - 1e-6, `{sim.now - last} s`)
						hits, last = hits + 1, sim.now
					end
				end
			end
			T.expect(hits > 10, `{hits} coups`)
			local a, b = monsters[1], monsters[2]
			T.expect((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2 > 3 ^ 2, "l'un sur l'autre")
		end)

		T.it("en plein saut de rampe, il passe au-dessus des coups", function()
			local sim, player = meet(6)
			run(sim, 4)
			T.expect(player.stats.monsters.hits > 0)
			T.expectEqual(#player.drops, 0)
			player.wallet.Ink, player.boostUntil = 500, math.huge
			local hits = player.stats.monsters.hits
			run(sim, 6)
			T.expectEqual(player.stats.monsters.hits, hits)
		end)
	end)

	T.describe("Monstres : ils le perdent", function()
		T.it("joueur sorti de la page : il cesse, disparaît, puis revient guéri ; la troupe le lâche", function()
			local sim, player, monster = meet()
			crew(sim, player, { "blot" })
			run(sim, 3)
			T.expectEqual(fighters(player), "blot")
			T.expect(monster.health < monster.most)
			player.x, player.z = Layout.WORKSHOPS[4].x, Layout.WORKSHOPS[4].z
			run(sim, 0.1)
			T.expect(not Monsters.isAwake(monster))
			T.expectEqual(fighters(player), "")
			T.expectEqual(monster.claims, 0)
			T.expectEqual(#run(sim, settings.forget, "left"), 1)
			T.expectEqual(#player.drops, 0, "parti n'est pas battu")
			T.expectEqual(player.stats.monsters.beaten, 0)
			run(sim, settings.rest)
			player.x, player.z = monster.homeX - 20, monster.homeZ
			T.expectEqual(#run(sim, 0.1, "appear"), 1)
			T.expectEqual(monster.health, monster.most)
		end)

		T.it("sorti un instant seulement : le même combat reprend", function()
			local sim, player, monster = meet()
			Monsters.hurt(sim, player, monster, 5, "brush")
			local x, z = player.x, player.z
			player.x, player.z = Layout.WORKSHOPS[4].x, Layout.WORKSHOPS[4].z
			run(sim, settings.forget / 2)
			player.x, player.z = x, z
			run(sim, 0.1)
			T.expect(Monsters.isAwake(monster))
			T.expectEqual(monster.health, monster.most - 5)
		end)

		T.it("passé sur une autre page : plus aucun monstre derrière lui, et aucun coup ne le suit", function()
			local world = TrialWorld.planned(loader)
			local sim, player, monster = meet(6, 7, world)
			crew(sim, player, { "blot", "grumpf" })
			run(sim, 0.5)
			local quay = world[3]
			player.x, player.z = quay.x, quay.z
			local left = run(sim, STEP, "left")
			T.expectEqual(#left, 1)
			T.expectEqual(left[1].field, "first", "l'événement parle de la page quittée")
			T.expectEqual(monster.state, "absent")
			T.expectEqual(monster.claims, 0)
			run(sim, 5)
			T.expectEqual(player.page.field.id, "quay")
		end)

		T.it("joueur parti sans quitter le jeu : au bout de 20 s, il n'est plus dérangé", function()
			local sim, player, monster = meet(6)
			player.wallet.Ink = 1000
			run(sim, settings.idle + settings.forget + 1)
			T.expectEqual(monster.state, "absent")
			local ink = player.wallet.Ink
			run(sim, 60)
			T.expectEqual(player.wallet.Ink, ink)
			player.x += 3
			T.expectEqual(#run(sim, 0.1, "appear"), 1, "il bouge : ils reviennent")
		end)

		T.it("la page se tourne en plein combat : il reste, et la suite est propre", function()
			local sim, player, monster = meet()
			crew(sim, player, { "blot", "grumpf" })
			run(sim, 1)
			sim:turnPage(player)
			run(sim, Balance.page.riseSeconds + Balance.page.turnSeconds + 0.5)
			T.expect(monster.health < monster.most)
			T.expect(player.page.turnAt == nil and player.page.number == 2)
			player.page:describeAll()
		end)
	end)

	T.describe("Monstres : la troupe se bat seule", function()
		T.it("la moitié accourt, quatre au plus, les Bagarreurs d'abord ; les autres peignent", function()
			for _, case in
				{
					{ team = { "blot" }, count = 1, first = "blot" },
					{ team = { "blot", "zippy", "grumpf" }, count = 2, first = "grumpf" },
					{ team = { "blot", "zippy", "mine", "plume", "krok", "grumpf" }, count = 3, first = "grumpf,krok" },
					{
						team = {
							"blot",
							"zippy",
							"mine",
							"plume",
							"skwiz",
							"radin",
							"tako",
							"boucan",
							"buvard",
							"volt",
							"piko",
						},
						count = 4,
						first = "piko",
					},
				}
			do
				local sim, player, monster = meet()
				crew(sim, player, case.team)
				monster.health, monster.most = 1e6, 1e6
				run(sim, 0.1)
				local list = fighters(player)
				T.expectEqual(monster.claims, case.count, list)
				for _, id in string.split(case.first, ",") do
					T.expect(string.find(list, id, 1, true), `{id} devait y aller : {list}`)
				end
				local painted = player.stats.ink.scribble
				-- Tout près de dessins : ceux qui restent travaillent
				player.x, player.z = 20, 20
				run(sim, 20)
				if #case.team > case.count then
					T.expect(player.stats.ink.scribble > painted, "plus personne ne peint")
				end
			end
			for _, character in Characters.LIST do
				T.expectEqual(Characters.isFighter(character.id), character.family == "bagarreur")
			end
		end)

		T.it("elle le bat sans que le joueur s'en mêle", function()
			local sim, player, monster = meet()
			crew(sim, player, { "blot", "zippy" })
			run(sim, 20)
			T.expectEqual(player.stats.monsters.beaten, 1)
			T.expectEqual(player.stats.monsters.hurt.brush, 0)
			T.expectEqual(monster.state, "absent")
			T.expectEqual(fighters(player), "")
		end)

		T.it("le pinceau du joueur blesse, et peint toujours autant", function()
			for tier = 1, #Balance.brushes do
				local painted = {}
				for _, isThere in { false, true } do
					local sim, player, monster = meet()
					player.wallet.BrushTier = tier
					local item = player.page.items[Page.SLOTS]
					item.state = "alive"
					player.x, player.z = item.x, item.z + Balance.stroke.offset
					monster.state = if isThere then "chase" else "absent"
					monster.x, monster.z = item.x, item.z
					sim:stroke(1, player.x, player.z, 0, -1)
					local sum = 0
					for _, other in player.page.items do
						sum += other.painted
					end
					table.insert(painted, sum)
					local expected = if isThere then Balance.brushes[tier].work * settings.brush else 0
					T.expectNear(player.stats.monsters.hurt.brush, expected, 1e-6)
				end
				T.expect(painted[1] > 0)
				T.expectEqual(painted[1], painted[2])
			end
		end)

		T.it("les coups comptent : finir un dessin près de lui le blesse ; un Bagarreur le vise d'abord", function()
			for _, id in { "blot", "grumpf", "krok", "piko", "volt", "tako", "boucan" } do
				local sim, player, monster = meet()
				monster.health, monster.most = 1e6, 1e6
				local item = player.page.items[1]
				player.x, player.z = item.x, item.z
				monster.x, monster.z, monster.strikeAt = item.x + 3, item.z, math.huge
				local scribble =
					{ id = id, isFighter = Characters.isFighter(id), x = item.x, z = item.z, busyUntil = 0 }
				Moves.start(sim, player, scribble, item)
				local event = nil
				for _, own in sim:drainEvents() do
					event = if own.type == "move" then own else event
				end
				T.expectEqual(event.monsters and event.monsters[1], monster.id, id)
				run(sim, Balance.moves.lands + 0.1)
				T.expect(player.stats.monsters.hurt.move > 0, id)
			end
		end)

		T.it("Plouf l'étourdit : il ne bouge plus, oublie son coup, puis tient bon un moment", function()
			local sim, player, monster = meet(2)
			monster.health, monster.most, player.health = 1e6, 1e6, 1e6
			run(sim, 0.2)
			T.expectEqual(monster.state, "windup")
			local plouf = Balance.moves.plouf
			local scribble = { id = "plouf", isFighter = true, x = monster.x, z = monster.z, busyUntil = 0 }
			Moves.start(sim, player, scribble, monster, true)
			local told = run(sim, Balance.moves.lands + 0.1, "stun")
			T.expectEqual(#told, 1)
			T.expectEqual(told[1].seconds, plouf.stun)
			local x, z = monster.x, monster.z
			player.x += 12
			T.expectEqual(#run(sim, plouf.stun - 0.2, "strike"), 0, "son coup annoncé est oublié")
			T.expect(monster.x == x and monster.z == z, "il a bougé")
			-- Une grande troupe ne le garde pas étourdi pour toujours
			T.expect(not Monsters.stun(sim, player, monster, plouf.stun, plouf.rest))
			player.x = monster.x - monster.radius - 1
			T.expect(#run(sim, plouf.rest, "strike") >= 1, "il refrappe")
			run(sim, 0.5)
			T.expect(Monsters.stun(sim, player, monster, plouf.stun, plouf.rest))
		end)

		-- Trois gribouillis par part : chacun joue une minute entière, et il en arrive d'autres
		local parts = {}
		for index, character in Characters.LIST do
			local part = (index - 1) // 3 + 1
			parts[part] = parts[part] or {}
			table.insert(parts[part], character.id)
		end

		T.itSplit("face à lui, chacun fait son coup de temps en temps, sans rester bloqué", parts, function(ids)
			local rows = {}
			for _, id in ids do
				local sim, player, monster = meet()
				crew(sim, player, { id })
				-- Il joue, même s'il ne bouge pas
				player.lastPaintAt = math.huge
				monster.health, monster.most = 1e6, 1e6
				-- C'est la troupe qu'on regarde : lui ne tombe pas
				player.health = 1e6
				run(sim, 25)
				local times = player.stats.moves[id] or 0
				local before = player.stats.monsters.hurt.scribble
				run(sim, 12)
				local more = player.stats.monsters.hurt.scribble - before
				table.insert(rows, { id = id, times = times, more = more })
			end
			return rows
		end, function(results)
			local seen = 0
			for _, rows in results do
				for _, row in rows do
					seen += 1
					local hasMove = Moves.LIST[row.id].start ~= nil
					T.expectEqual(row.times > 0, hasMove, `{row.id} : {row.times} coups`)
					T.expect(row.more > 0, row.id)
				end
			end
			T.expectEqual(seen, #Characters.LIST, "tous jugés")
		end)

		T.itSplit(
			"joueur qui ne peint pas : ces coups blessent le monstre, et ne peignent, ne mouillent ni ne pressent rien",
			parts,
			function(ids)
				local rows = {}
				for _, isPainting in { false, true } do
					for _, id in ids do
						local sim, player, monster = meet()
						crew(sim, player, { id })
						player.lastPaintAt = if isPainting then math.huge else -math.huge
						-- Il bouge : le monstre reste
						player.movedAt = math.huge
						monster.health, monster.most = 1e6, 1e6
						player.health = 1e6
						run(sim, 25)
						local count = player.stats.ink.move
						for _, item in player.page.items do
							count += item.by.move + (if item.wetBy then 1 else 0)
						end
						table.insert(rows, {
							id = id,
							isPainting = isPainting,
							painted = count,
							hasPower = player.hasteUntil >= 0 or player.wideUntil >= 0 or player.dampUntil >= 0,
							drops = #player.drops,
							sheets = player.wallet.Sheets,
							hurt = player.stats.monsters.hurt.scribble,
						})
					end
				end
				return rows
			end,
			function(results)
				local painted, seen = { [true] = 0, [false] = 0 }, 0
				for _, rows in results do
					for _, row in rows do
						seen += 1
						painted[row.isPainting] += row.painted
						if not row.isPainting then
							T.expectEqual(row.painted, 0, `{row.id} a peint seul`)
							T.expect(not row.hasPower, row.id)
							T.expect(row.drops == 0, `{row.id} a laissé de l'encre`)
							T.expectEqual(row.sheets, 0, row.id)
							T.expect(row.hurt > 0, `{row.id} doit se battre`)
						end
					end
				end
				T.expectEqual(seen, 2 * #Characters.LIST, "tous jugés")
				T.expect(painted[true] > 0, "avec le joueur, ils peignent aussi")
			end
		)

		T.it("un coup parti trop tard ne touche ni un mort, ni celui qui revient", function()
			local sim, player, monster = meet()
			table.insert(player.strikes, {
				at = sim.now + 0.3,
				hits = { { item = monster, hurt = 5 } },
				scribble = { id = "blot" },
			})
			Monsters.hurt(sim, player, monster, 1e6, "brush")
			run(sim, 1)
			T.expectEqual(player.stats.monsters.beaten, 1)
		end)
	end)

	T.describe("Monstres : le butin", function()
		T.it("un cercle de jetons qui vaut le compte, sur la page, ramassés en passant dessus", function()
			for _, field in TrialWorld.planned(loader) do
				local sim, player, monster = meet(20, 5, { field })
				local coins, ink = Species.loot(monster.species, monster.level)
				Monsters.hurt(sim, player, monster, 1e6, "brush")
				local pop, drop
				for _, event in sim:drainEvents() do
					pop = if event.type == "pop" then event else pop
					drop = if event.type == "drop" then event else drop
				end
				T.expectEqual(pop.monster, monster.species.id)
				T.expectEqual(pop.color, nil)
				T.expectEqual(drop.seconds, settings.lootSeconds)
				T.expect(#drop.list >= settings.tokens.coins + settings.tokens.ink)
				for _, token in table.clone(player.drops) do
					T.expect(Fields.covers(field, token.x, token.z, 0.01), field.id)
					player.x, player.z = token.x, token.z
					run(sim, STEP)
				end
				T.expectEqual(#player.drops, 0)
				T.expectEqual(player.wallet.Coins, coins, field.id)
				T.expectEqual(player.wallet.Ink, ink, field.id)
			end
		end)

		T.it("laissés là, ils disparaissent au bout de 15 s", function()
			local sim, player, monster = meet(30)
			Monsters.hurt(sim, player, monster, 1e6, "brush")
			run(sim, settings.lootSeconds - 0.2)
			T.expect(#player.drops > 0)
			run(sim, 0.3)
			T.expectEqual(#player.drops, 0)
			T.expectEqual(player.wallet.Coins, 0)
		end)

		T.it("pots pleins : l'encre attend au sol, les pièces se prennent quand même", function()
			local sim, player, monster = meet(30)
			local capacity = Balance.pots[player.wallet.PotTier].capacity
			player.wallet.Ink = capacity - 3
			Monsters.hurt(sim, player, monster, 1e6, "brush")
			local left = 0
			for _, token in player.drops do
				token.x, token.z = player.x, player.z
				left += if token.kind == "ink" then token.amount else 0
			end
			run(sim, 0.2)
			T.expectEqual(player.wallet.Ink, capacity)
			T.expect(player.wallet.Coins > 0)
			for _, token in player.drops do
				T.expectEqual(token.kind, "ink")
				left -= token.amount
			end
			T.expectEqual(left, 3)
		end)

		T.it("une boulette, rarement : elle s'ouvre ensuite comme une offerte", function()
			local sim, player, monster = meet()
			monster.species.boulette, monster.level = 1, 1
			Monsters.hurt(sim, player, monster, 1e6, "brush")
			monster.species.boulette = 0.01
			for _, token in table.clone(player.drops) do
				player.x, player.z = token.x, token.z
				run(sim, STEP)
			end
			T.expectEqual(#player.collection.gifts, 1)
			T.expect(sim:request(1, "gift"))
			T.expectEqual(#player.collection.gifts, 0)
		end)
	end)

	T.describe("Monstres : le rythme et le réseau", function()
		local CREW = { "blot", "zippy", "grumpf", "plume", "krok", "skwiz", "radin", "mine" }
		-- Une page par zone, avec l'équipe qu'on y a d'habitude
		local ZONES = {
			{ field = "first", size = 3, brush = 1, pot = 2, page = 3 },
			-- D'une partie à l'autre, la médiane va de 8 à 15 s (11 s sur neuf parties)
			{ field = "quay", size = 4, brush = 1, pot = 3, page = 4, games = 3 },
			{ field = "bigtop", size = 6, brush = 2, pot = 5, page = 4 },
			-- Deux combats à peine par partie, de 6 à 20 s : d'un lot de huit à l'autre, la médiane va de 11 à 14 s (12,4 s sur 24)
			{ field = "hill", size = 8, brush = 2, pot = 7, page = 4, games = 24 },
		}
		-- Une partie par processus, réunies au jugement
		local GAMES = {}
		for _, zone in ZONES do
			for game = 1, zone.games or 1 do
				table.insert(GAMES, { zone = zone, game = game })
			end
		end
		T.itSplit(
			"dans chaque zone : combats de 5 à 13 s, butin sous 15 % du revenu, moins de 25 % d'encre perdue, une dizaine de messages au plus",
			GAMES,
			function(case)
				local zone, game = case.zone, case.game
				local fights, worst, count = {}, 0, 0
				local spilled, painted, looted = 0, 0, 0
				local own = Loader.new()
				local options: any =
					{ seed = 97 * game, hesitation = 3, lost = 0.7, walkSpeed = 16, monsters = "ignore" }
				for _, field in TrialWorld.planned(own) do
					options.fields = if field.id == zone.field then { field } else options.fields
				end
				options.gear = {
					brush = zone.brush,
					notch = 0,
					pot = zone.pot,
					page = zone.page,
					team = table.move(CREW, 1, zone.size, 1, {}),
				}
				local born, seconds = {}, {}
				local Game = own:require("src/server/Sim")
				local emit = Game.emit
				Game.emit = function(sim, event)
					if event.type == "monster" or event.type == "drop" or event.type == "take" then
						local now = math.floor(sim.now)
						seconds[now] = (seconds[now] or 0) + 1
						worst = math.max(worst, seconds[now])
						if event.act == "appear" then
							born[event.id] = sim.now
						elseif event.act == "dead" then
							table.insert(fights, sim.now - born[event.id])
						end
					end
					emit(sim, event)
				end
				-- Il ne ramasse que ce qu'il traverse : le pire cas pour l'encre lâchée
				local log = Bot.play(own, 20, options)
				local stats = log.stats.monsters
				local value = 0
				for _, monster in log.player.page.monsters do
					local coins, ink = own:require("src/shared/Species").loot(monster.species, monster.level)
					value += (coins + ink) / #log.player.page.monsters
				end
				spilled += stats.spilled - stats.recovered
				painted += log.total
				looted += value * stats.beaten
				count += stats.beaten
				return {
					field = zone.field,
					count = count,
					fights = fights,
					spilled = spilled,
					painted = painted,
					looted = looted,
					worst = worst,
				}
			end,
			function(games)
				local rows = {}
				for _, zone in ZONES do
					local fights, sum = {}, { count = 0, spilled = 0, painted = 0, looted = 0 }
					local worst = 0
					for _, game in games do
						if game.field == zone.field then
							table.move(game.fights, 1, #game.fights, #fights + 1, fights)
							for name in sum do
								sum[name] += game[name]
							end
							worst = math.max(worst, game.worst)
						end
					end
					table.sort(fights)
					table.insert(rows, {
						field = zone.field,
						count = sum.count,
						middle = fights[math.ceil(#fights / 2)],
						lost = sum.spilled / sum.painted,
						-- Comme s'il ramassait tout
						loot = sum.looted / (sum.painted + sum.looted),
						worst = worst,
					})
				end
				for _, row in rows do
					local label =
						`{row.field} : {row.count} combats de {row.middle} s, encre perdue {row.lost}, butin {row.loot}, {row.worst} messages`
					T.expect(row.count >= 2, label)
					T.expect(row.middle >= 5 and row.middle <= 13, label)
					T.expect(row.lost < 0.25, label)
					T.expect(row.loot < 0.15, label)
					T.expect(row.worst <= 12, label)
				end
			end
		)
	end)
end
