-- Plusieurs pages à farmer (#74) : les données de shared/Fields, puis le passage d'une page à l'autre dans le monde d'essai
-- (tests/lib/TrialWorld) : une petite de 40 x 30 sans grand dessin, sa voisine, une grande de 180 x 140.
return function(T, Loader)
	local loader = Loader.new()
	local testing = Loader.new()
	local Bot = testing:require("tests/lib/Bot")
	local TrialWorld = testing:require("tests/lib/TrialWorld")
	local Balance = loader:require("src/shared/Balance")
	local Drawings = loader:require("src/shared/Drawings")
	local Fields = loader:require("src/shared/Fields")
	local Layout = loader:require("src/shared/Layout")
	local Moves = loader:require("src/server/Moves")
	local Page = loader:require("src/server/Page")
	local SaveFormat = loader:require("src/server/SaveFormat")
	local Sim = loader:require("src/server/Sim")
	local Stride = loader:require("src/server/Stride")

	local WORLD = TrialWorld.fields(loader)
	local FIRST, SMALL, NEIGHBOUR, LARGE = table.unpack(WORLD)
	local TEAM = { "blot", "zippy", "grumpf", "krok", "tako", "volt", "megalo" }

	-- Cette méthode permet d'obtenir un hasard reproductible.
	local function dice(seed: number)
		return function(): number
			seed = (seed * 1103515245 + 12345) % 2147483648
			return seed / 2147483648
		end
	end

	-- Cette méthode permet de faire avancer la partie.
	local function run(sim, seconds: number)
		for _ = 1, math.round(seconds * 30) do
			sim:step(1 / 30)
		end
	end

	-- Cette méthode permet de poser le joueur au milieu d'une page.
	local function visit(sim, player, field)
		player.x, player.z = field.x, field.z
		sim:step(1 / 30)
	end

	-- Cette méthode permet d'accueillir un joueur dans le monde d'essai, équipe complète et pots immenses.
	local function setup(seed: number?, team: { string }?)
		local sim = Sim.new(dice(seed or 7), WORLD)
		local player = sim:addPlayer(1)
		player.welcome = nil
		player.wallet.PotTier, player.wallet.Slots = #Balance.pots, #(team or TEAM)
		for _, id in team or TEAM do
			player.collection.copies[id] = 1
		end
		player.collection.team = table.clone(team or TEAM)
		sim:syncTroop(player)
		return sim, player
	end

	-- Cette méthode permet de renvoyer la troupe, qui lâche ses dessins, lorsqu'un test ne juge que la page.
	local function dismiss(player)
		for _, scribble in player.scribbles do
			Stride.release(scribble)
		end
		player.scribbles = {}
	end

	-- Cette méthode permet de relever l'état d'une page : de quoi voir le moindre changement.
	local function photo(page): string
		local list = {}
		for index = 0, #page.items do
			local item = page.items[index]
			if item then
				table.insert(
					list,
					`{index} {item.state} {item.kind} {item.x} {item.z} {item.painted}/{item.work} {item.claims}`
				)
			end
		end
		return table.concat(list, "\n")
	end

	T.describe("Données des pages", function()
		T.it("la première page est celle d'aujourd'hui, avec ses valeurs exactes", function()
			local first = Fields.LIST[1]
			T.expectEqual(first.id, "first", "nom des sauvegardes : ne jamais le changer")
			T.expectEqual(`{first.x},{first.z},{first.halfX},{first.halfZ},{first.y}`, "0,0,70,54,0.4")
			T.expectEqual(`{first.small},{first.medium},{first.work},{first.gain}`, "14,8,1,1")
			T.expectEqual(`{first.big.x},{first.big.z}`, "0,-20")
			T.expectEqual(#first.kinds, 10, "les dix de la ville")
			for index = 0, #Layout.WORKSHOPS do
				local welcome = Layout.welcomeAt(index)
				T.expect(Fields.covers(first, welcome.x, welcome.z, -Drawings.CLASS_SIZE.small / 2), `atelier {index}`)
			end
		end)

		T.it(
			"jeu et monde d'essai : noms uniques, pages séparées, genres connus, et tout y tient sans se chevaucher",
			function()
				for _, list in { Fields.LIST, WORLD } do
					local seen = {}
					for at, field in list do
						T.expect(not seen[field.id], field.id)
						seen[field.id] = true
						for other = at + 1, #list do
							local b = list[other]
							local isApart = math.abs(field.x - b.x) >= field.halfX + b.halfX
								or math.abs(field.z - b.z) >= field.halfZ + b.halfZ
							T.expect(isApart, `{field.id} et {b.id} se chevauchent`)
						end
						for _, kind in field.kinds or {} do
							T.expect(Drawings.KINDS[kind], `{field.id} : {kind}`)
						end
						for seed = 1, 12 do
							local page = Page.new(dice(seed * 13), field)
							T.expect(field.small == 0 or #page.kinds.small > 0, field.id)
							T.expect(field.medium == 0 or #page.kinds.medium > 0, field.id)
							for i = 1, page.slots do
								local a = page.items[i]
								local half = Drawings.CLASS_SIZE[a.class] / 2
								T.expect(page:covers(a.x, a.z, -half), `{field.id} : {a.x}, {a.z} dépasse`)
								if field.big then
									local gapX = math.abs(a.x - page.bigX) - Drawings.BIG_SIZE.x / 2
									local gapZ = math.abs(a.z - page.bigZ) - Drawings.BIG_SIZE.z / 2
									T.expect(
										math.max(gapX, gapZ) >= half * 0.8,
										`{field.id}, graine {seed} : sur le grand dessin`
									)
								end
								for j = i + 1, page.slots do
									local b = page.items[j]
									local gap = math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
									T.expect(
										gap >= a.radius + b.radius,
										`{field.id}, graine {seed} : {i} et {j} à {gap}`
									)
								end
							end
						end
					end
				end
			end
		)

		T.it("au ras de deux pages voisines, la page courante ne change pas à chaque pas", function()
			local z = SMALL.z
			local function at(current, x: number): string
				return Fields.current(WORLD, current, x, z).id
			end
			T.expectEqual(at(SMALL, 223), "small", "déjà sur la voisine, mais à 3 studs de la sienne")
			T.expectEqual(at(SMALL, 225), "neighbour")
			T.expectEqual(at(NEIGHBOUR, 219), "neighbour")
			T.expectEqual(at(NEIGHBOUR, 217), "small")
			T.expectEqual(at(SMALL, 100), "small", "entre deux pages : la dernière quittée")
		end)

		T.it("à portée de pinceau du bord, la page est déjà la sienne : on y peint sans y poser le pied", function()
			local edge = SMALL.x - SMALL.halfX
			T.expectEqual(Fields.current(WORLD, FIRST, edge - 6, SMALL.z).id, "small")
			T.expectEqual(Fields.current(WORLD, FIRST, edge - 9, SMALL.z).id, "first")
			local sim, player = setup()
			for _ = 1, 30 * 20 do
				sim:step(1 / 30)
			end
			local page = player.pages.small
			local item = page.items[1]
			for index = 2, page.slots do
				item = if page.items[index].x < item.x then page.items[index] else item
			end
			-- Juste dehors, tourné vers le dessin le plus proche du bord
			player.x, player.z = math.min(item.x - Balance.stroke.offset, edge - 1), item.z
			sim:step(1 / 30)
			T.expectEqual(player.page, player.home, "au pied du mur qui la porte, elle est hors d'atteinte")
			sim:stroke(1, player.x, player.z, 1, 0)
			T.expectEqual(item.painted, 0)
			run(sim, 1)
			-- Sur le trottoir, à sa hauteur
			player.y = SMALL.y
			sim:step(1 / 30)
			T.expectEqual(player.page, page)
			if item.x - edge < 8 then
				sim:stroke(1, player.x, player.z, 1, 0)
				T.expect(item.painted > 0, "peint depuis le trottoir")
			end
		end)

		T.it("hauteur du sol : les pages, les terrasses en pente, et le terrain partout ailleurs", function()
			local own = Loader.new()
			local layout = own:require("src/shared/Layout")
			own:require("src/shared/Fields")
			T.expectEqual(layout.groundAt(0, 0), layout.PAGE_Y, "déclarée par Fields")
			T.expectEqual(layout.groundAt(200, 10), layout.GROUND_Y + 0.1)
			layout.setSheets(WORLD)
			T.expectEqual(layout.groundAt(SMALL.x, SMALL.z), SMALL.y)
			T.expectEqual(layout.groundAt(LARGE.x, LARGE.z), LARGE.y)
			table.insert(layout.TERRACES, { x = 120, z = 100, halfX = 20, halfZ = 4, y = 10, climbX = 0.5 })
			T.expectNear(layout.groundAt(100, 100), 0, 1e-6)
			T.expectNear(layout.groundAt(130, 102), 15, 1e-6)
			for index = 1, 28 do
				local x, z = layout.followSpot(index, 130, 100)
				T.expect(math.abs(layout.groundAt(x, z) - 15) <= 3 or math.abs(z - 100) <= 6, `{index} : {x}, {z}`)
				local dx, dz = layout.followOffset(index)
				local plainX, plainZ = layout.followSpot(index, 0, 0)
				T.expectEqual(plainX, dx)
				T.expectEqual(plainZ, dz)
			end
		end)
	end)

	T.describe("Chaque zone a ses dessins", function()
		-- Les dessins de la ville : ceux du Parc
		local TOWN = Fields.LIST[1].kinds
		-- Ceux de chaque autre zone
		local OWN = {
			docks = { "anchor", "bottle", "gull", "octopus" },
			fair = { "ghost", "popcorn", "ticket", "train" },
			hill = { "egg", "bone", "flint", "ptero", "mammoth" },
			deep = { "oyster", "jelly", "puffer", "diver", "sub" },
		}

		T.it("tous les siens y sont, et aucun d'une autre zone", function()
			for _, field in Fields.LIST do
				local own = OWN[field.zone] or {}
				for _, kind in own do
					T.expect(table.find(field.kinds, kind), `{field.id} : {kind} manque`)
				end
				local guests = 0
				for _, kind in field.kinds do
					local isTown = table.find(TOWN, kind) ~= nil
					T.expect(isTown or table.find(own, kind), `{field.id} : {kind} n'est pas d'ici`)
					guests += if isTown then 1 else 0
				end
				T.expect(field.zone == "downtown" or guests >= 2 and guests <= 3, `{field.id} : {guests} de la ville`)
			end
		end)

		T.it(
			"les siens dominent, autant d'effets qu'au Parc, trois couleurs, et les griffonnages suivent la page",
			function()
				for _, field in Fields.LIST do
					local own, inks, total, effects = 0, { 0, 0, 0 }, 0, 0
					for seed = 1, 60 do
						local page = Page.new(dice(seed * 31), field)
						for kind, count in page:countKinds() do
							own += if table.find(TOWN, kind) then 0 else count
							inks[Drawings.KINDS[kind].ink] += count
							effects += if Drawings.KINDS[kind].effect then count else 0
							total += count
						end
						local doodle = page:pickDoodle(nil)
						T.expect(table.find(field.kinds, doodle), `{field.id} : {doodle} griffonné`)
					end
					if field.zone ~= "downtown" then
						T.expect(own / total > 0.45, `{field.id} : {own / total} du lieu`)
					end
					-- Environ autant d'effets partout qu'au Parc (26 %), où ils ont été réglés ; un peu plus dans le nid, où deux moyens tiennent à
					-- peine. La ruelle n'en a pas ; la langue n'a que des bombes : sa fête à elle, c'est l'éternuement
					if field.id == "tongue" then
						T.expect(
							not table.find(field.kinds, "boombox"),
							"une troupe forte y serait en fête 42 % du temps"
						)
						T.expect(effects / total > 0.1 and effects / total < 0.36, `{effects / total} d'effets`)
					elseif field.id ~= "alley" then
						T.expect(
							effects / total > 0.2 and effects / total < 0.36,
							`{field.id} : {effects / total} d'effets`
						)
					end
					for ink, count in inks do
						T.expect(count / total > 0.2, `{field.id} : couleur {ink}, {count / total}`)
					end
				end
			end
		)
	end)

	T.describe("Changer de page", function()
		T.it("avec la troupe, un coup, une pluie et un grand dessin à moitié fait : tout attend le retour", function()
			local sim, player = setup()
			visit(sim, player, LARGE)
			local large = player.page
			T.expectEqual(large.field.id, "large")
			run(sim, 3)
			for zone = 1, 5 do
				sim:paint(player, large.slots + zone, 1e6, "brush")
			end
			-- Un dessin commencé ; un fini, à redessiner
			local begun, finished
			for index = 1, large.slots do
				local item = large.items[index]
				if Page.isAlive(item) and item.painted == 0 and not Drawings.KINDS[item.kind].effect then
					if not begun then
						begun = item
					else
						finished = finished or item
					end
				end
			end
			dismiss(player)
			player.x, player.z = begun.x + 8, begun.z + 8
			sim:paint(player, begun.index, 6, "brush")
			sim:syncTroop(player)
			run(sim, 0.5)

			-- Un coup vient de partir, une pluie tombe
			local victim = large.items[large.slots + 7]
			sim:paint(player, finished.index, 1e6, "brush")
			table.clear(player.strikes)
			table.clear(player.rains)
			local author = player.scribbles[1]
			table.insert(
				player.strikes,
				{ at = sim.now + 0.3, hits = { { item = victim, work = 11 } }, scribble = author }
			)
			sim:addRain(player, victim.x, victim.z, 0.5)
			local rain = player.rains[1]
			local paintedBefore = victim.painted
			local wet = large.items[large.slots + 8]
			sim:paint(player, wet.index, 2, "brush")
			local freshLeft = wet.freshUntil - sim.now
			T.expect(freshLeft > 5)

			player.x, player.z = SMALL.x, SMALL.z
			sim:step(1 / 30)
			local small = player.page
			T.expectEqual(small.field.id, "small")
			T.expectEqual(#player.strikes, 0, "le coup reste sur sa page")
			T.expectEqual(#player.rains, 0)
			-- Le crayon, lui, finit : son dessin ne fait pas partie de ce qui se fige
			local photographed = table.clone(finished)
			local before = photo(large)
			for _, item in large.items do
				T.expectEqual(item.claims, 0, "la troupe a lâché ses dessins")
			end
			run(sim, 60)
			T.expectEqual(finished.state, "alive", "le crayon a fini sans lui")
			T.expect(finished.kind ~= nil and large.isStill, "plus rien à calculer")
			large.items[finished.index] = photographed
			T.expectEqual(photo(large), before, "figée")
			large.items[finished.index] = finished
			T.expectEqual(large.zonesDone, 5)
			T.expect(player.stats.pops > 10, "la troupe peint ici")
			for _, scribble in player.scribbles do
				T.expect(not scribble.target or table.find(small.items, scribble.target), "elle ne vise que cette page")
				T.expect(small:covers(scribble.x, scribble.z, 12), "elle a suivi")
			end

			-- Retour, sans troupe pour ne juger que la page
			dismiss(player)
			player.x, player.z = LARGE.x, LARGE.z + 60
			sim:step(1 / 30)
			T.expectEqual(player.page, large)
			T.expectNear(wet.freshUntil - sim.now, freshLeft, 0.1, "la peinture n'a pas séché")
			T.expectEqual(finished.state, "alive", "ce qui devait être redessiné l'est")
			T.expectEqual(finished.painted, 0)
			T.expectEqual(victim.painted, paintedBefore)
			T.expectEqual(#player.strikes, 1)
			T.expectEqual(player.rains[1], rain)
			run(sim, 0.4)
			T.expectEqual(#player.strikes, 0, "le coup arrive")
			T.expect(victim.painted >= paintedBefore + 11)
			run(sim, Balance.rain.seconds + 1)
			T.expect(not table.find(player.rains, rain), "la pluie finit")
			for zone = 6, Drawings.BIG_ZONES do
				sim:paint(player, large.slots + zone, 1e6, "brush")
			end
			T.expect(large.turnAt ~= nil, "le grand dessin se finit comme prévu")
		end)

		T.it(
			"parti pendant que la page se tourne : la suivante arrive sans lui, et il la découvre au retour",
			function()
				local sim, player = setup(3)
				visit(sim, player, LARGE)
				local large = player.page
				for zone = 1, Drawings.BIG_ZONES do
					sim:paint(player, large.slots + zone, 1e6, "brush")
				end
				visit(sim, player, SMALL)
				T.expectEqual(large.number, 1)
				run(sim, Balance.page.riseSeconds + Balance.page.turnSeconds + 0.1)
				T.expectEqual(large.number, 2)
				T.expectEqual(large.zonesDone, 0)
				for index = 1, large.slots do
					T.expectEqual(large.items[index].state, "alive", "vue de loin, elle est couverte de dessins")
				end
				sim:drainEvents()
				visit(sim, player, LARGE)
				local arrivals = 0
				for _, event in sim:drainEvents() do
					arrivals += if event.type == "page" then 1 else 0
				end
				T.expectEqual(arrivals, 1, "annoncée une fois, à son retour")
				run(sim, 4)
				for _, event in sim:drainEvents() do
					T.expect(event.type ~= "page")
				end
				T.expect(#large:near(LARGE.x, LARGE.z, 40) > 0)
			end
		)

		T.it("absence courte : le crayon n'a retracé que ce qu'il aurait eu le temps de tracer", function()
			local sim, player = setup(5, { "blot" })
			visit(sim, player, LARGE)
			local large = player.page
			run(sim, 3)
			dismiss(player)
			for index = 1, 12 do
				large.items[index].state, large.items[index].readyAt = "rest", sim.now
			end
			visit(sim, player, SMALL)
			run(sim, 2)
			visit(sim, player, LARGE)
			local resting = 0
			for index = 1, 12 do
				resting += if large.items[index].state == "rest" then 1 else 0
			end
			T.expect(resting > 0 and resting < 12, `{resting} encore à retracer`)
		end)

		T.it("le client connaît toutes les pages à tout instant, rien qu'avec ce qui change", function()
			local sim, player = setup()
			local known = {}
			-- Cette méthode permet de recevoir comme le client, puis de comparer à ce que tient le serveur.
			local function check(label: string)
				for id, page in player.pages do
					known[id] = known[id] or {}
					for _, data in page:drainChanges() do
						known[id][data[1]] =
							table.concat({ data[2], tostring(data[3]), data[4], data[5], data[8] }, " ")
					end
					for _, data in page:describeAll() do
						local now = table.concat({ data[2], tostring(data[3]), data[4], data[5], data[8] }, " ")
						T.expectEqual(known[id][data[1]], now, `{label}, {id}, dessin {data[1]}`)
					end
				end
			end
			for round, field in { SMALL, FIRST, LARGE, SMALL, LARGE } do
				player.x, player.z = field.x, field.z
				for _ = 1, 30 * 6 do
					sim:stroke(1, player.x, player.z, 0, -1)
					sim:step(1 / 30)
					check(`tour {round}`)
				end
			end
		end)

		T.it("un événement annonce le changement de page, et chacun dit de quelle page il parle", function()
			local sim, player = setup()
			run(sim, 2)
			local current = "first"
			sim:drainEvents()
			for _, field in { SMALL, FIRST, LARGE, SMALL } do
				player.x, player.z = field.x, field.z
				run(sim, 3)
				local changes = 0
				for _, event in sim:drainEvents() do
					if event.type == "field" then
						current, changes = event.field, changes + 1
					end
					T.expectEqual(event.field, current, event.type)
				end
				T.expectEqual(changes, 1)
				T.expectEqual(current, field.id)
			end
		end)

		T.it("une pluie quittée reprend au retour, et le client en est prévenu", function()
			local sim, player = setup()
			sim:addRain(player, 10, 10, 0)
			run(sim, 1)
			visit(sim, player, SMALL)
			run(sim, 20)
			sim:drainEvents()
			visit(sim, player, FIRST)
			local back
			for _, event in sim:drainEvents() do
				back = if event.type == "rain" then event else back
			end
			T.expect(back and back.isBack and back.x == 10, "annoncée")
			T.expect(back.seconds > 1 and back.seconds < Balance.rain.seconds, `{back.seconds} s`)
		end)

		T.it(
			"les pages jamais visitées s'ouvrent d'avance, un peu à chaque pas ; y entrer n'y change rien",
			function()
				local sim, player = setup(12)
				player.savedPages = { large = { turned = 2, big = "gorille" } }
				T.expectEqual(player.pages.large, nil)
				run(sim, 3)
				T.expect(player.isWorldOpen)
				T.expectEqual(player.page, player.home, "il n'a pas bougé")
				for _, field in { SMALL, NEIGHBOUR, LARGE } do
					local page = player.pages[field.id]
					T.expect(page, field.id)
					for index = 1, page.slots do
						T.expectEqual(page.items[index].state, "alive", `{field.id}, {index}`)
					end
					dismiss(player)
					local before = photo(page)
					visit(sim, player, field)
					T.expectEqual(player.page, page)
					T.expectEqual(photo(page), before, field.id)
				end
				T.expectEqual(player.pages.large.number, 3, "au niveau de la sauvegarde")
				T.expectEqual(player.pages.large.big, "gorille")
			end
		)

		T.it("entrer sur une page à moitié préparée la finit sur-le-champ, bien rangée", function()
			local sim, player = setup(13)
			-- Quelques pas : la petite, puis la voisine, puis le début de la grande
			while not (player.opening and player.opening.field == LARGE) do
				sim:step(1 / 30)
			end
			local page = player.opening
			visit(sim, player, LARGE)
			T.expectEqual(player.page, page)
			T.expectEqual(player.opening, nil)
			for i = 1, page.slots do
				local a = page.items[i]
				for j = i + 1, page.slots do
					local b = page.items[j]
					T.expect((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2 >= (a.radius + b.radius) ^ 2, `{i} et {j}`)
				end
			end
			run(sim, 1)
			T.expect(player.isWorldOpen)
		end)

		T.it(
			"quête « sur une même page » : changer de page remet le compte à zéro, sauf si elle est gagnée",
			function()
				local sim, player = setup(14)
				local quest = { id = "test", npc = "sket", goal = { on = "pop", count = 15, samePage = true } }
				local entry = { quest = quest, count = 7, isReady = false }
				player.quests.active = { test = entry }
				visit(sim, player, SMALL)
				T.expectEqual(entry.count, 0)
				entry.count, entry.isReady = 15, true
				visit(sim, player, FIRST)
				T.expectEqual(entry.count, 15)
			end
		)

		T.it("un nouveau joueur parti se promener avant d'avoir peint : rien ne casse, l'accueil l'attend", function()
			local sim = Sim.new(dice(9), WORLD)
			local player = sim:addPlayer(1)
			sim:arrive(1)
			visit(sim, player, SMALL)
			run(sim, 20)
			T.expect(player.welcome ~= nil and player.welcome.step == 0)
			player.x, player.z = 0, 46
			run(sim, 1)
			T.expectEqual(player.welcome.step, 3)
			T.expectEqual(player.home.items[Page.WELCOME_SLOT].kind, "skull")
		end)

		T.it("un nouveau joueur apparu hors de toute page : son premier dessin l'attend sur la première", function()
			local sim = Sim.new(dice(10), WORLD)
			local player = sim:addPlayer(1)
			-- La future place, au sud
			player.x, player.z = 0, 160
			sim:arrive(1)
			run(sim, 12)
			T.expectEqual(player.page, player.home)
			local skull = player.home.items[Page.WELCOME_SLOT]
			T.expectEqual(skull.kind, "skull")
			T.expectEqual(skull.state, "alive")
			T.expectEqual(player.scribbles[1].mode, "point", "Blot le montre")
			player.x, player.z = skull.x, skull.z + Balance.stroke.offset
			sim:step(1 / 30)
			sim:stroke(1, player.x, player.z, 0, -1)
			T.expect(skull.painted > 0)
			T.expectEqual(player.welcome, nil)
		end)
	end)

	T.describe("Chaque page a ses règles", function()
		T.it("sans grand dessin : elle ne se tourne jamais, ses dessins reviennent, et rien que ses genres", function()
			local sim, player = setup(2)
			visit(sim, player, NEIGHBOUR)
			local kinds = {}
			for _ = 1, 30 * 180 do
				player.wallet.Ink = 0
				sim:stroke(1, player.x, player.z, 0, -1)
				sim:step(1 / 30)
				for index = 1, player.page.slots do
					kinds[player.page.items[index].kind] = true
				end
				T.expect(not player.page.turnAt)
			end
			T.expect(player.stats.pops > 60, `{player.stats.pops} dessins finis`)
			T.expectEqual(#player.page.items, 4, "ni zone, ni griffonnage")
			T.expect(kinds.banana and kinds.eye)
			kinds.banana, kinds.eye = nil, nil
			T.expectEqual(next(kinds), nil)
			T.expectEqual(player.pagesTurned, 0)
		end)

		T.it("travail et gain sont ceux de la page ; l'encre reste entière", function()
			local sim, player = setup(4)
			visit(sim, player, NEIGHBOUR)
			dismiss(player)
			run(sim, 3)
			local item = player.page.items[1]
			T.expectEqual(item.work, 15)
			sim:paint(player, 1, 1e6, "brush")
			T.expectEqual(player.wallet.Ink, math.round(15 * 1.25))
			local ink = player.stats.ink
			T.expectNear(ink.brush + ink.scribble + ink.rain + ink.move, player.wallet.Ink, 1e-6, "les mesures aussi")
		end)

		T.it("une page tournée compte au total du joueur, et ne durcit que la sienne", function()
			local sim, player = setup(6)
			visit(sim, player, LARGE)
			local large = player.page
			T.expect(large.big ~= player.home.big, "pas deux fois le même grand dessin sous les yeux")
			local work = large:workOf("small")
			for zone = 1, Drawings.BIG_ZONES do
				sim:paint(player, large.slots + zone, 1e6, "brush")
			end
			T.expectEqual(player.pagesTurned, 1)
			T.expectEqual(large:turned(), 1, "déjà comptée pendant qu'elle se tourne")
			run(sim, 4)
			T.expectEqual(large:turned(), 1)
			T.expect(large:workOf("small") > work)
			T.expectEqual(player.home:turned(), 0)
			T.expectEqual(player.home:workOf("small"), Balance.page.work.small)
		end)

		T.it("un coup peint sur la page courante, où qu'elle soit", function()
			local sim, player = setup(8)
			visit(sim, player, LARGE)
			run(sim, 3)
			local item = player.page.items[1]
			Moves.start(sim, player, player.scribbles[1], item)
			T.expect(#player.strikes > 0)
			for _, hit in player.strikes[1].hits do
				T.expect(table.find(player.page.items, hit.item), "un dessin d'ici")
			end
		end)
	end)

	T.describe("Sauvegarde page par page", function()
		-- Cette méthode permet d'accueillir un joueur avec une sauvegarde.
		local function join(raw)
			local sim = Sim.new(dice(21), WORLD)
			local player = sim:addPlayer(1)
			local progress, data, repairs = SaveFormat.read(raw)
			SaveFormat.restore(sim, player, progress)
			return sim, player, data, repairs
		end

		T.it("une sauvegarde d'aujourd'hui se relit sans perte sur la première page", function()
			local raw = {
				version = 1,
				coins = 812,
				ink = 30,
				pagesTurned = 9,
				big = "gorille",
				posters = { dragon = true, roirat = true },
				futur = { a = 1 },
			}
			local _, player, data, repairs = join(raw)
			T.expectEqual(#repairs, 0, repairs[1])
			T.expectEqual(player.pagesTurned, 9)
			T.expectEqual(player.page.field.id, "first")
			T.expectEqual(player.page.number, 10)
			T.expectEqual(player.page.big, "gorille")
			local saved = SaveFormat.write(data, player)
			T.expectEqual(saved.version, SaveFormat.VERSION)
			T.expectEqual(saved.big, nil, "déplacé")
			T.expectEqual(saved.pagesTurned, 9)
			T.expectEqual(saved.pages.first.turned, 9)
			T.expectEqual(saved.pages.first.big, "gorille")
			T.expectEqual(saved.coins, 812)
			T.expectEqual(saved.futur.a, 1)
			T.expectEqual(raw.version, 1, "l'original n'est pas touché")
		end)

		T.it(
			"aller-retour à plusieurs pages : chacune revient à son niveau quand on y entre ; une inconnue est gardée",
			function()
				local sim, player, data = join({
					version = 2,
					pagesTurned = 5,
					pages = {
						first = { turned = 3, big = "roirat" },
						large = { turned = 2, big = "gorille" },
						moon = { turned = 4, big = "kraken", craters = 7 },
					},
				})
				T.expectEqual(player.page.number, 4)
				T.expectEqual(player.pages.large, nil, "créée à la première visite")
				local unvisited = SaveFormat.write(data, player)
				T.expectEqual(unvisited.pages.large.turned, 2, "pas encore visitée : rien n'est perdu")
				visit(sim, player, LARGE)
				T.expectEqual(player.page.number, 3)
				T.expectEqual(player.page.big, "gorille")
				for zone = 1, Drawings.BIG_ZONES do
					sim:paint(player, player.page.slots + zone, 1e6, "brush")
				end
				visit(sim, player, SMALL)
				local saved = SaveFormat.write(data, player)
				T.expectEqual(saved.pagesTurned, 6)
				T.expectEqual(saved.pages.first.turned, 3)
				T.expectEqual(saved.pages.large.turned, 3)
				T.expectEqual(saved.pages.large.big, player.pages.large.nextBig)
				T.expectEqual(saved.pages.small.turned, 0)
				T.expectEqual(saved.pages.small.big, nil)
				T.expectEqual(saved.pages.moon.big, "kraken")
				T.expectEqual(saved.pages.moon.craters, 7)
			end
		)

		T.it("pages abîmées : réparées et signalées, le total du joueur reste", function()
			local _, player, _, repairs =
				join({ version = 2, pagesTurned = 5, pages = { first = 3, large = { turned = -1, big = 4 } } })
			T.expectEqual(player.pagesTurned, 5)
			T.expectEqual(player.page.number, 1)
			for _, name in { "pages.first.turned", "pages.large.turned", "pages.large.big" } do
				T.expect(table.find(repairs, name), name)
			end
			local _, other, data, wrong = join({ version = 2, pages = "?" })
			T.expect(table.find(wrong, "pages"))
			T.expectEqual(SaveFormat.write(data, other).pages.first.turned, 0)
		end)
	end)

	-- Limites larges : 9 parties de 10 min donnent 1,5 à 9,7 % sur les petites pages, 0,2 à 5,7 % sur la grande (tools/fields.luau).
	-- Avant d'adapter crayon et pluie à la taille : 64 % sur la petite
	T.itSplit("Assez à peindre sur chaque page d'essai, équipe de départ ou forte", {
		{ field = 2, most = 0.16, longest = 2 },
		{ field = 3, most = 0.12, longest = 2 },
		{ field = 4, most = 0.12, longest = 5 },
	}, function(case)
		local result = {}
		for _, gear in
			{
				{ pot = 1, brush = 1, notch = 0, page = 1, team = { "blot" } },
				{ pot = 5, brush = 2, notch = 2, page = 1, team = TEAM },
			}
		do
			local own = Loader.new()
			local field = TrialWorld.fields(own)[case.field]
			local stats =
				Bot.play(own, 6, { seed = 97, drain = true, gear = gear, fields = { field }, hesitation = 0.5 }).stats
			table.insert(result, {
				id = field.id,
				share = (stats.blank - stats.turning) / stats.onPage,
				longest = stats.blankLongest,
				pops = stats.pops,
				most = case.most,
				limit = case.longest,
			})
		end
		return result
	end, function(results)
		for _, result in results do
			for _, game in result do
				T.expect(game.share <= game.most, `{game.id} : {game.share * 100} % sans rien à peindre`)
				T.expect(game.longest <= game.limit, `{game.id} : {game.longest} s d'affilée`)
				-- La preuve qu'il a joué ; 35 au moins depuis que les boombox ne s'enchaînent plus (#101)
				T.expect(game.pops > 30, `{game.id} : {game.pops} dessins`)
			end
		end
	end)
end
