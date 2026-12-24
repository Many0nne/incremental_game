-- Le ciel à l'essai (issue #141) : il n'existe pas tant qu'on ne l'installe pas ; l'encre de la route, ce qui est solide, la chute et le retour ; et une
-- course entière, client et serveur séparés par de la latence.
return function(T, Loader)
	local STEP = 1 / 30

	-- Cette méthode permet de charger un jeu où le ciel est installé, avec un joueur sur l'île de départ, pots pleins ; `trial` : réglages à l'essai.
	local function setup(trial: string?)
		local loader = Loader.new()
		local Sky = loader:require("src/shared/Sky")
		Sky.install()
		local kit = {
			loader = loader,
			Sky = Sky,
			Balance = loader:require("src/shared/Balance"),
			Fields = loader:require("src/shared/Fields"),
			Layout = loader:require("src/shared/Layout"),
			Road = loader:require("src/shared/Road"),
			Upgrades = loader:require("src/shared/Upgrades"),
			Zones = loader:require("src/shared/Zones"),
			Paving = loader:require("src/server/Paving"),
			Wallet = loader:require("src/server/Wallet"),
		}
		kit.Road.try(trial)
		local sim = loader:require("src/server/Sim").new(function()
			return 0.5
		end)
		local player = sim:addPlayer(1)
		player.welcome, player.zones.sky = nil, true
		player.wallet.PotTier = 7
		player.wallet.Ink = kit.Wallet.capacity(player.wallet)
		player.x, player.y, player.z = Sky.START.x, Sky.Y, Sky.START.z
		kit.sim, kit.player = sim, player
		sim:step(STEP)
		sim:drainEvents()
		return kit
	end

	-- Cette méthode permet de faire avancer la partie ; renvoie les événements de type `kind`.
	local function run(kit, seconds: number, kind: string?)
		local list = {}
		for _ = 1, math.round(seconds / STEP) do
			kit.sim:step(STEP)
			for _, event in kit.sim:drainEvents() do
				if event.type == kind then
					table.insert(list, event)
				end
			end
		end
		return list
	end

	-- Cette méthode permet de poser le joueur au bout du début de route, face au premier trou.
	local function atEdge(kit)
		local stub = kit.Sky.ISLANDS[2]
		kit.player.x, kit.player.y, kit.player.z = stub.x, kit.Sky.Y, stub.z - stub.halfZ + 0.5
		return kit.player.x, stub.z - stub.halfZ
	end

	T.describe("Le ciel", function()
		T.it("sans installation, il n'est nulle part", function()
			local loader = Loader.new()
			local Sky, Layout = loader:require("src/shared/Sky"), loader:require("src/shared/Layout")
			T.expect(not Sky.isOn() and not Sky.covers(Sky.START.x, Sky.START.z))
			T.expectEqual(#loader:require("src/shared/Zones").LIST, 5)
			T.expectEqual(#loader:require("src/shared/Fields").LIST, 11)
			T.expectEqual(Layout.zoneAt(Sky.START.x, Sky.START.z), nil)
			T.expectEqual(Layout.groundAt(Sky.START.x, Sky.START.z), 0.1)
		end)

		T.it("installé : fermé à tous, hors du monde, ses pages posées sur leurs îles, loin des bords", function()
			local kit = setup()
			kit.Sky.install()
			T.expectEqual(#kit.Zones.LIST, 6, "une seule fois")
			T.expect(kit.Zones.isComing("sky"))
			local open = kit.Zones.new()
			kit.Zones.open(open, 18)
			T.expect(not open.sky)
			local area = kit.Sky.AREA
			for id, other in kit.Layout.ZONES do
				T.expect(id == "sky" or area.minZ > other.maxZ, id)
			end
			local reach = kit.Balance.road.trials.long.reach
			for _, field in kit.Sky.PAGES do
				for _, side in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
					local x, z = field.x + side[1] * field.halfX, field.z + side[2] * field.halfZ
					T.expectNear(field.y - kit.Layout.floorAt(x, z), kit.Layout.PAGE_Y, 1e-6, field.id)
					for _, way in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
						T.expect(
							kit.Layout.hasFloor(x + way[1] * reach, z + way[2] * reach),
							`{field.id} : on y pose une route`
						)
					end
				end
			end
		end)

		T.it("le vide n'a pas de sol, une île si ; un gribouillis y passe sans tomber", function()
			local kit = setup()
			local x, z = atEdge(kit)
			T.expectEqual(kit.Layout.groundAt(x, z + 2), kit.Sky.Y)
			T.expect(kit.Layout.groundAt(x, z - 3) < kit.Sky.Y - 30)
			T.expectEqual(kit.Layout.treadAt(x, z - 3), kit.Sky.Y)
			T.expectEqual(kit.Layout.treadAt(0, 0), kit.Layout.groundAt(0, 0))
		end)
	end)

	T.describe("La route", function()
		T.it("chaque pastille coûte son encre ; elle porte, puis tombe à son heure", function()
			local kit = setup()
			local x, z = atEdge(kit)
			local before, cost = kit.player.wallet.Ink, kit.Road.cost()
			T.expectEqual(cost, math.round(kit.Balance.road.ink * kit.Balance.road.gap))
			kit.sim:pave(1, { 1, x, z - 0.5, 2, x, z - 4 })
			T.expectEqual(kit.player.wallet.Ink, before - 2 * cost)
			T.expectEqual(kit.Layout.groundAt(x, z - 5), kit.Sky.Y)
			run(kit, kit.Balance.road.dries - 0.2)
			T.expectEqual(kit.Layout.groundAt(x, z - 5), kit.Sky.Y)
			run(kit, 0.4)
			T.expect(kit.Layout.groundAt(x, z - 5) < kit.Sky.Y - 30)
			run(kit, 1)
			T.expectEqual(kit.sim.road.count, 0, "rien ne reste en mémoire")
		end)

		T.it("sans encre, pas de route : le client apprend lesquelles sont refusées", function()
			local kit = setup()
			local x, z = atEdge(kit)
			kit.player.wallet.Ink = kit.Road.cost() + 1
			kit.sim:pave(1, { 1, x, z - 0.5, 2, x, z - 4 })
			local no
			for _, event in kit.sim:drainEvents() do
				no = if event.type == "roadNo" then event else no
			end
			T.expectEqual(kit.player.wallet.Ink, 1)
			T.expectEqual(#no.list, 1)
			T.expectEqual(no.list[1], 2)
		end)

		T.it(
			"refusé : sur un sol, trop loin, sans attache, hors du ciel, zone fermée, et tout ce qui n'est pas un nombre",
			function()
				local kit = setup()
				local x, z = atEdge(kit)
				local before = kit.player.wallet.Ink
				for name, spot in
					{
						sol = { 1, x, z + 3 },
						loin = { 1, x, z - 80 },
						flottante = { 1, x, z - 14 },
						ailleurs = { 1, 0, 0 },
						nan = { 1, 0 / 0, z },
						texte = { 1, "x", z },
					} :: { [string]: { any } }
				do
					kit.sim:pave(1, spot)
					T.expectEqual(kit.sim.road.count, 0, name)
				end
				kit.sim:pave(1, "rien" :: any)
				kit.sim:pave(9, { 1, x, z - 0.5 })
				kit.player.zones.sky = nil
				kit.sim:pave(1, { 1, x, z - 0.5 })
				T.expectEqual(kit.sim.road.count, 0)
				T.expectEqual(kit.player.wallet.Ink, before)
			end
		)

		T.it("un client modifié ne pave pas plus vite qu'on ne court", function()
			local kit = setup()
			local x, z = atEdge(kit)
			local seq = 0
			for _ = 1, 30 do
				local list = {}
				for index = 0, 7 do
					seq += 1
					local turn = index * math.pi / 4 + seq
					table.insert(list, seq)
					table.insert(list, x + math.cos(turn) * 4)
					table.insert(list, z - 5 + math.sin(turn) * 4)
				end
				kit.sim:pave(1, list)
				kit.sim:step(STEP)
			end
			local most = 12 + kit.Balance.road.rush * 1.3 / kit.Balance.road.gap + 1
			T.expect(kit.player.paving.laid <= most, `{kit.player.paving.laid} pastilles en une seconde`)
		end)

		T.it("à l'arrêt, on ne dépense rien pour ce qui tient encore ; sur un sol, jamais rien", function()
			local kit = setup()
			local x, z = atEdge(kit)
			local road, floor = kit.Road.new(), kit.Layout.hasFloor
			local first = road:plan(x, z + 0.5, 0, -1, 0, false, 24, floor)
			T.expect(#first >= 2)
			for index, spot in first do
				road:add(tostring(index), spot.x, spot.z, 0)
			end
			T.expectEqual(#road:plan(x, z + 0.5, 0, -1, 3, false, 24, floor), 0)
			T.expectEqual(#road:plan(kit.Sky.START.x, kit.Sky.START.z, 0, -1, 0, true, 24, floor), 0)
			T.expectEqual(#road:plan(x, z - 40, 0, -1, 0, true, 24, floor), 0, "rien où s'attacher")
		end)

		T.it("arrêté au milieu, bouton tenu : il n'y a jamais de trou sous lui, et cela coûte peu", function()
			local kit = setup()
			local x, z = atEdge(kit)
			local road, laid = kit.Road.new(), 0
			for ahead = 0, 20, 3 do
				road:add(`old{ahead}`, x + 24, z - ahead, 0)
			end
			for step = 1, 20 / STEP do
				local now = step * STEP
				road:sweep(now)
				T.expect(road:holds(x + 24, z - 20, now), `un trou à {now} s`)
				for _, spot in road:plan(x + 24, z - 20, 0, -1, now, false, 24, kit.Layout.hasFloor) do
					laid += 1
					road:add(`new{laid}`, spot.x, spot.z, now)
				end
			end
			T.expect(laid <= 5 * 20 / (kit.Balance.road.dries - 0.5) + 5, `{laid} pastilles en 20 s`)
		end)

		T.it("un autre joueur y marche : il est en règle, sans rien payer", function()
			local kit = setup()
			local x, z = atEdge(kit)
			local other = kit.sim:addPlayer(2)
			other.welcome, other.zones.sky = nil, true
			kit.sim:pave(1, { 1, x, z - 0.5, 2, x, z - 4 })
			other.x, other.y, other.z = x, kit.Sky.Y, z - 5
			local ink = other.wallet.Ink
			T.expectEqual(#run(kit, 3, "caught"), 0)
			T.expectEqual(other.wallet.Ink, ink)
		end)
	end)

	T.describe("La chute", function()
		T.it("trop bas, un nuage ramène au départ ; il garde ses pièces et l'encre qui lui reste", function()
			local kit = setup()
			local x, z = atEdge(kit)
			kit.sim:pave(1, { 1, x, z - 0.5 })
			local ink, coins = kit.player.wallet.Ink, kit.player.wallet.Coins
			kit.player.z, kit.player.y = z - 20, kit.Sky.Y - kit.Balance.road.drop - 1
			local caught = run(kit, 1, "caught")
			T.expectEqual(#caught, 1)
			T.expectEqual(caught[1].toX, kit.Sky.START.x)
			T.expectEqual(caught[1].toZ, kit.Sky.START.z)
			kit.player.x, kit.player.y, kit.player.z = kit.Sky.START.x, kit.Sky.Y, kit.Sky.START.z
			T.expectEqual(#run(kit, 4, "caught"), 0)
			T.expectEqual(#run(kit, 1, "skyHome"), 0)
			T.expectEqual(kit.player.paving.rideUntil, nil)
			T.expectEqual(kit.player.wallet.Ink, ink)
			T.expectEqual(kit.player.wallet.Coins, coins)
			T.expect(not kit.loader:require("src/server/Health").isDown(kit.player), "ce n'est pas un KO")
		end)

		T.it("un saut ne compte pas ; tenir en l'air n'est pas en règle, et l'on n'y peint pas", function()
			local kit = setup()
			local x, z = atEdge(kit)
			kit.player.x, kit.player.y, kit.player.z = x + 24, kit.Sky.Y + 5, z - 6
			T.expectEqual(#run(kit, 0.6, "caught"), 0)
			T.expect(kit.Paving.trusts(kit.player, kit.sim.now))
			T.expectEqual(#run(kit, 1.5, "caught"), 1)
			kit.sim:pave(1, { 5, x, z - 0.5 })
			T.expectEqual(kit.sim.road.count, 0, "porté par le nuage, il ne peint pas")
		end)

		T.it("jamais arrivé, le serveur l'y repose", function()
			local kit = setup()
			local _, z = atEdge(kit)
			kit.player.z, kit.player.y = z - 20, kit.Sky.Y - 20
			T.expect(#run(kit, 6, "skyHome") >= 1)
		end)
	end)

	-- Cette méthode permet de jouer une traversée tout droit vers l'île lointaine : le client court et peint, ses nouvelles arrivent `lag` secondes plus
	-- tard et les réponses autant après. Renvoie ce qui s'est passé.
	local function cross(trial: string, shoes: number, lag: number)
		local kit = setup(trial)
		local player, set = kit.player, kit.Road.settings()
		player.wallet.ShoeTier = shoes
		local step, far = kit.Sky.ISLANDS[3], kit.Sky.ISLANDS[5]
		local x, z = step.x, step.z
		local goalX, goalZ = far.x, far.z + far.halfZ - 4
		local length = math.sqrt((goalX - x) ^ 2 + (goalZ - z) ^ 2)
		local dirX, dirZ = (goalX - x) / length, (goalZ - z) / length
		local speed, before = kit.Upgrades.walkSpeed(shoes), player.wallet.Ink
		player.x, player.y, player.z = x, kit.Sky.Y, z
		local road, mail, answers = kit.Road.new(), {}, {}
		local seq, now, spare = 0, 0, 10
		local result = { refused = 0, caught = 0, loose = 0, most = 0, seconds = 0, ink = 0, arrived = false }
		while now < 30 and not result.arrived do
			now += STEP
			spare = math.min(spare + set.rush / set.gap * STEP, 10)
			x, z = x + dirX * speed * STEP, z + dirZ * speed * STEP
			road:sweep(now)
			local list = {}
			for _, spot in road:plan(x, z, dirX, dirZ, now, true, math.floor(spare), kit.Layout.hasFloor) do
				seq += 1
				spare -= 1
				road:add(tostring(seq), spot.x, spot.z, now)
				table.move({ seq, spot.x, spot.z }, 1, 3, #list + 1, list)
			end
			result.loose += if kit.Layout.hasFloor(x, z) or road:holds(x, z, now) then 0 else 1
			table.insert(mail, { at = now + lag, x = x, z = z, list = list })
			while mail[1] and mail[1].at <= now do
				local letter = table.remove(mail, 1)
				player.x, player.z = letter.x, letter.z
				if #letter.list > 0 then
					kit.sim:pave(1, letter.list)
				end
			end
			kit.sim:step(STEP)
			for _, event in kit.sim:drainEvents() do
				if event.type == "roadNo" then
					table.insert(answers, { at = now + lag, list = event.list })
					result.refused += #event.list
				elseif event.type == "caught" then
					result.caught += 1
				end
			end
			while answers[1] and answers[1].at <= now do
				for _, refused in table.remove(answers, 1).list do
					road:remove(tostring(refused))
				end
			end
			result.most = math.max(result.most, road.count)
			result.arrived = (x - goalX) ^ 2 + (z - goalZ) ^ 2 < 4
		end
		run(kit, 0.5)
		result.seconds, result.ink = now, before - player.wallet.Ink
		return result
	end

	T.describe("La traversée", function()
		T.it("avec les meilleures chaussures et 300 ms de retard, jamais un pas dans le vide", function()
			for _, trial in { "", "short", "long" } do
				for _, shoes in { 0, 2, 3 } do
					for _, lag in { 0, 0.1, 0.3 } do
						local name = `{trial}, chaussures {shoes}, {lag} s`
						local result = cross(trial, shoes, lag)
						T.expect(result.arrived, name)
						T.expectEqual(result.loose, 0, `{name} : pas dans le vide`)
						T.expectEqual(result.caught, 0, `{name} : rattrapé à tort`)
						T.expectEqual(result.refused, 0, `{name} : pastilles refusées`)
						if shoes == 2 and lag == 0.1 then
							print(
								string.format(
									"[route %s] île lointaine : %.1f s, %d encre, %d pastilles au plus",
									if trial == "" then "medium" else trial,
									result.seconds,
									result.ink,
									result.most
								)
							)
						end
					end
				end
			end
		end)
	end)

	T.describe("La troupe", function()
		T.it("elle suit sur la route, serrée derrière lui, sans se figer", function()
			local kit = setup()
			for _, id in { "zippy", "grumpf", "plume", "krok" } do
				kit.player.collection.copies[id] = 1
			end
			kit.player.wallet.Slots = 5
			kit.player.collection.team = { "blot", "zippy", "grumpf", "plume", "krok" }
			kit.sim:syncTroop(kit.player)
			local x, z = atEdge(kit)
			for step = 1, 120 do
				kit.player.z = z - step * 25 * STEP
				kit.sim.road:add(tostring(step), x, kit.player.z - 6, kit.sim.now)
				kit.sim:step(STEP)
			end
			for _, scribble in kit.player.scribbles do
				local gap = math.sqrt((scribble.x - kit.player.x) ^ 2 + (scribble.z - kit.player.z) ^ 2)
				T.expect(gap < 12, `{scribble.id} à {gap} studs`)
			end
		end)
	end)
end
