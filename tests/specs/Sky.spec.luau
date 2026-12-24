-- Le ciel (issue #141), ses îles et sa route ; ses bâtiments et ses étages : City.spec. Il n'existe pas tant qu'on ne l'installe pas ; l'encre de la route, ce qui est solide, la chute et le retour ; et une
-- course entière, client et serveur séparés par de la latence.
local fs = require("@lune/fs")

local Built = require("../lib/Built")
local Cloud = require("../lib/Cloud")

return function(T, Loader)
	local STEP = 1 / 30

	-- Cette méthode permet de charger un jeu où le ciel est installé, avec un joueur sur l'île de départ, pots pleins.
	local function setup()
		local loader = Loader.new()
		local Sky = loader:require("src/shared/Sky")
		Sky.install()
		local kit = {
			loader = loader,
			Sky = Sky,
			Balance = loader:require("src/shared/Balance"),
			Fields = loader:require("src/shared/Fields"),
			Tail = loader:require("src/shared/Tail"),
			Layout = loader:require("src/shared/Layout"),
			Road = loader:require("src/shared/Road"),
			Upgrades = loader:require("src/shared/Upgrades"),
			Zones = loader:require("src/shared/Zones"),
			Paving = loader:require("src/server/Paving"),
			Wallet = loader:require("src/server/Wallet"),
		}
		local sim = loader:require("src/server/Sim").new(function()
			return 0.5
		end)
		local player = sim:addPlayer(1)
		player.welcome, player.zones.sky = nil, true
		loader:require("src/server/City").complete(player, "bean")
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

	-- Cette méthode permet de poser le joueur au bord nord de l'île d'arrivée, face au vide et au château.
	local function atEdge(kit)
		local town = kit.Sky.ISLANDS[1]
		kit.player.x, kit.player.y, kit.player.z = town.x, kit.Sky.Y, town.z - town.halfZ + 0.5
		return kit.player.x, town.z - town.halfZ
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

		T.it(
			"hors de Studio, rien n'en existe : ni zone, ni page, ni île, ni panneau, et l'événement Road est ignoré",
			function()
				for _, path in { "src/server/init.server.luau", "src/client/init.client.luau" } do
					local source = string.gsub(fs.readFile(path), "\r", "")
					local _, installs = string.gsub(source, "Sky%.install%(%)", "")
					T.expectEqual(installs, 1, path)
					T.expect(
						string.find(source, "if RunService:IsStudio() then\n\tSky.install()\nend", 1, true),
						`{path} : dans Studio seulement`
					)
				end
				local _, world = Built.world()
				T.expect(world:FindFirstChild("downtownGround") ~= nil, "le monde est bâti")
				T.expectEqual(world:FindFirstChild("skyGround"), nil)
				local server = Cloud.new():server(Loader, { studio = false })
				local sim, load = server.sim, server.loader
				local Sky, TrialStart = load:require("src/shared/Sky"), load:require("src/server/TrialStart")
				local player = sim:addPlayer(1)
				-- Ni joueur suivi, ni panneau : le moindre service demandé ferait échouer ce test
				TrialStart.start(sim, server.saves, nil)
				T.expectEqual(TrialStart.use(sim, server.saves, 1, true), nil)
				player.x, player.z, player.zones.sky, player.wallet.Ink = Sky.START.x, Sky.START.z - 60, true, 150
				sim:drainEvents()
				sim:pave(1, { 1, player.x, player.z, 2, player.x, player.z - 3 })
				T.expectEqual(#sim:drainEvents(), 0, "aucune réponse")
				T.expectEqual(sim.road.count, 0)
				T.expectEqual(player.wallet.Ink, 150)
			end
		)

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
				T.expect(id == "sky" or area.maxZ < other.minZ, id)
			end
			local reach = kit.Balance.road.reach
			for _, field in kit.Sky.PAGES do
				for _, side in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
					local x, z = field.x + side[1] * field.halfX, field.z + side[2] * field.halfZ
					T.expectNear(field.y - kit.Layout.floorAt(x, z), kit.Layout.PAGE_Y, 1e-6, field.id)
					for _, way in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
						-- Du haut du château, on ne pose jamais de route : il est trop au-dessus d'elle (Paving.pave)
						T.expect(
							field.y > kit.Sky.Y + 12 or kit.Layout.hasFloor(x + way[1] * reach, z + way[2] * reach),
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
			local before, cost = kit.player.wallet.Ink, kit.Road.costFor(7)
			T.expectEqual(cost, 101, "0,16 % de 18 000 par stud, une pastille tous les 3,5 studs")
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

		T.it(
			"elle coûte la même part des pots à chaque palier, en encre entière, et les feuilles de Buvard n'y changent rien",
			function()
				local kit = setup()
				-- Pastilles d'une ligne droite vers le château
				local count = 26
				for tier, pot in kit.Balance.pots do
					local cost = kit.Road.costFor(tier)
					T.expect(cost >= 1 and cost == math.floor(cost), `palier {tier} : {cost}`)
					if pot.capacity >= 1000 then
						local share = cost * count / pot.capacity
						T.expect(share > 0.12 and share < 0.18, `palier {tier} : {share}`)
					end
				end
				local x, z = atEdge(kit)
				kit.player.wallet.Sheets = 6
				local before = kit.player.wallet.Ink
				kit.sim:pave(1, { 1, x, z - 0.5 })
				T.expectEqual(before - kit.player.wallet.Ink, kit.Road.costFor(7))
			end
		)

		T.it("sans encre, pas de route : le client apprend lesquelles sont refusées", function()
			local kit = setup()
			local x, z = atEdge(kit)
			kit.player.wallet.Ink = kit.Road.costFor(7) + 1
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
			kit.loader:require("src/server/City").complete(other, "bean")
			kit.sim:pave(1, { 1, x, z - 0.5, 2, x, z - 4 })
			other.x, other.y, other.z = x, kit.Sky.Y, z - 5
			local ink = other.wallet.Ink
			T.expectEqual(#run(kit, 3, "caught"), 0)
			T.expectEqual(other.wallet.Ink, ink)
		end)
	end)

	T.describe("La chute", function()
		T.it(
			"trop bas, un nuage ramène au départ ; la moitié de l'encre est renversée, une seule fois, et rien d'autre",
			function()
				local kit = setup()
				local x, z = atEdge(kit)
				kit.sim:pave(1, { 1, x, z - 0.5 })
				local ink, coins = kit.player.wallet.Ink, kit.player.wallet.Coins
				local lost = math.floor(ink * kit.Balance.health.spill)
				kit.player.x, kit.player.z, kit.player.y = x + 24, z - 20, kit.Sky.Y - kit.Balance.road.drop - 1
				local caught = run(kit, 1, "caught")
				T.expectEqual(#caught, 1)
				T.expectEqual(caught[1].ink, lost)
				T.expectEqual(caught[1].toX, kit.Sky.START.x)
				T.expectEqual(caught[1].toZ, kit.Sky.START.z)
				kit.player.x, kit.player.y, kit.player.z = kit.Sky.START.x, kit.Sky.Y, kit.Sky.START.z
				T.expectEqual(#run(kit, 4, "caught"), 0)
				T.expectEqual(#run(kit, 1, "skyHome"), 0)
				T.expectEqual(kit.player.paving.rideUntil, nil)
				T.expectEqual(kit.player.wallet.Ink, ink - lost)
				T.expectEqual(kit.player.wallet.Coins, coins)
				T.expectEqual(#kit.player.drops, 0, "pas de flaque")
				T.expect(not kit.loader:require("src/server/Health").isDown(kit.player), "ce n'est pas un KO")
			end
		)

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
			local ink = kit.player.wallet.Ink
			T.expect(#run(kit, 6, "skyHome") >= 1)
			T.expectEqual(kit.player.wallet.Ink, ink - math.floor(ink / 2), "une chute, une seule perte")
		end)
	end)

	-- Cette méthode permet de jouer une traversée tout droit vers le château : le client court et peint, ses nouvelles arrivent `lag` secondes plus
	-- tard et les réponses autant après. `from` : où en est l'orage au départ ; `ink` : ce que portent ses pots. Renvoie ce qui s'est passé.
	local function cross(shoes: number, lag: number, from: number, ink: number?)
		local kit = setup()
		local player, set, Road = kit.player, kit.Balance.road, kit.Road
		player.wallet.ShoeTier, player.wallet.Ink = shoes, ink or player.wallet.Ink
		kit.sim.now += from
		local storm = kit.sim.now
		local town, castle = kit.Sky.ISLANDS[1], kit.Sky.ISLANDS[2]
		local x, z = town.x, town.z - town.halfZ + 9
		local goalX, goalZ = castle.x, castle.z + castle.halfZ - 4
		local length = math.sqrt((goalX - x) ^ 2 + (goalZ - z) ^ 2)
		local dirX, dirZ = (goalX - x) / length, (goalZ - z) / length
		local speed, before = kit.Upgrades.walkSpeed(shoes), player.wallet.Ink
		local capacity, cost = kit.Wallet.capacity(player.wallet), Road.costFor(player.wallet.PotTier)
		player.x, player.y, player.z = x, kit.Sky.Y, z
		local road, mail, answers = Road.new(), {}, {}
		local seq, now, spare, left = 0, 0, 10, before
		local result = {
			refused = 0,
			caught = 0,
			loose = 0,
			most = 0,
			seconds = 0,
			ink = 0,
			wet = 0,
			narrow = 99,
			dryAt = nil,
			arrived = false,
		}
		while now < 30 and not result.arrived and not result.dryAt do
			now += STEP
			storm += STEP
			spare = math.min(spare + set.rush / set.gap * STEP, 10)
			x, z = x + dirX * speed * STEP, z + dirZ * speed * STEP
			local stormX, stormZ = kit.Sky.stormAt(storm)
			result.wet += if (stormX - x) ^ 2 + (stormZ - z) ^ 2 < set.storm.radius ^ 2 then STEP else 0
			road:weather(stormX, stormZ, STEP)
			road:sweep(now)
			local list = {}
			for _, spot in road:plan(x, z, dirX, dirZ, now, true, math.floor(spare), kit.Layout.hasFloor) do
				if left < cost then
					result.dryAt = z
					break
				end
				seq += 1
				spare -= 1
				local wide = Road.widthFor(left, capacity)
				result.narrow = math.min(result.narrow, wide)
				left -= cost
				road:add(tostring(seq), spot.x, spot.z, now, wide)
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
		if result.arrived then
			run(kit, 0.5)
		end
		result.seconds, result.ink = now, before - player.wallet.Ink
		return result
	end

	T.describe("La traversée", function()
		T.it(
			"de pieds nus aux meilleures chaussures, jusqu'à 300 ms de retard, avec ou sans orage : jamais un pas dans le vide",
			function()
				local wettest = 0
				for _, shoes in { 0, 2, 3 } do
					for _, lag in { 0, 0.1, 0.3 } do
						for from = 0, 40, 8 do
							local name = `chaussures {shoes}, {lag} s, orage à {from} s`
							local result = cross(shoes, lag, from)
							T.expect(result.arrived, name)
							T.expectEqual(result.loose, 0, `{name} : pas dans le vide`)
							T.expectEqual(result.caught, 0, `{name} : rattrapé à tort`)
							T.expectEqual(result.refused, 0, `{name} : pastilles refusées`)
							wettest = math.max(wettest, result.wet)
						end
					end
				end
				T.expect(wettest > 1, `sous l'orage {wettest} s au plus : l'essai ne le traverse pas`)
			end
		)

		T.it("le château demande 12 à 17 % des pots en ligne directe", function()
			local result = cross(2, 0.1, 0)
			local share = result.ink / 18000
			print(
				string.format(
					"[route] château : %.1f s, %d encre (%.0f %%), %d pastilles au plus",
					result.seconds,
					result.ink,
					share * 100,
					result.most
				)
			)
			T.expect(share > 0.12 and share < 0.17, `{share}`)
		end)

		T.it("pots presque vides : elle se rétrécit jusqu'à la panne, sans jamais manquer sous lui avant", function()
			for _, lag in { 0, 0.1, 0.3 } do
				local result = cross(3, lag, 20, 1600)
				T.expect(result.dryAt ~= nil, "il tombe en panne")
				T.expectEqual(result.loose, 0, `{lag} s`)
				T.expectEqual(result.refused, 0, `{lag} s`)
				T.expect(result.narrow < 5.3, `{result.narrow} studs au plus étroit`)
			end
		end)
	end)

	T.describe("L'orage", function()
		T.it("il passe sur la ligne droite, jamais sur le détour par les îlots, et va lentement", function()
			local kit = setup()
			local radius, onLine, fastest = kit.Balance.road.storm.radius, 0, 0
			local lastX, lastZ = kit.Sky.stormAt(0)
			for second = 1, kit.Balance.road.storm.lap do
				local x, z = kit.Sky.stormAt(second)
				fastest = math.max(fastest, math.sqrt((x - lastX) ^ 2 + (z - lastZ) ^ 2))
				lastX, lastZ = x, z
				onLine += if math.abs(x) < radius then 1 else 0
				for _, stone in kit.Sky.ISLANDS do
					if stone.isStone then
						local dx = math.max(math.abs(x - stone.x) - stone.halfX, 0)
						local dz = math.max(math.abs(z - stone.z) - stone.halfZ, 0)
						local gap = math.sqrt(dx * dx + dz * dz)
						T.expect(gap > radius, `{stone.id} mouillé à {second} s`)
					end
				end
			end
			local share = onLine / kit.Balance.road.storm.lap
			T.expect(share > 0.25 and share < 0.6, `sur la ligne droite {share} du temps`)
			T.expect(fastest < 10, `{fastest} studs par seconde`)
		end)

		T.it("sous lui, la route tient trois fois et demie moins longtemps ; ailleurs, rien ne change", function()
			local kit = setup()
			local road, set = kit.Road.new(), kit.Balance.road
			road:add("dessous", 100, 500, 0)
			road:add("ailleurs", 200, 500, 0)
			local fell = {}
			for step = 1, 7 / STEP do
				road:weather(100, 500, STEP)
				for _, key in road:sweep(step * STEP) do
					fell[key] = step * STEP
				end
			end
			T.expectNear(fell.dessous, set.dries / set.storm.pace, 0.05)
			T.expectNear(fell.ailleurs, set.dries, 0.05)
		end)
	end)

	T.describe("La cuve du ciel", function()
		T.it("on y vend son encre sur l'île de départ, sans redescendre", function()
			local kit = setup()
			local vat, ink = kit.Sky.VAT, kit.player.wallet.Ink
			T.expect(kit.Layout.hasFloor(vat.x + vat.radius, vat.z) and kit.Layout.hasFloor(vat.x, vat.z - vat.radius))
			for _, field in kit.Sky.PAGES do
				T.expect(kit.Fields.distance(field, vat.x, vat.z) >= vat.radius, `sur la page {field.id}`)
			end
			kit.player.x, kit.player.z = vat.x, vat.z
			T.expectEqual(#run(kit, 16, "poured"), 1)
			T.expectEqual(kit.player.wallet.Coins, ink)
			T.expectEqual(kit.player.wallet.Ink, 0)
		end)
	end)

	T.describe("La troupe", function()
		T.it("en virage serré comme en ligne droite, ses neuf gribouillis restent sur la route, à la file", function()
			for _, radius in { 0, 14, 25, 60 } do
				local kit = setup()
				local team = { "blot", "zippy", "grumpf", "plume", "krok", "mine", "skwiz", "radin", "boucan" }
				for _, id in team do
					kit.player.collection.copies[id] = 1
				end
				kit.player.wallet.Slots, kit.player.wallet.ShoeTier = 9, 2
				kit.player.collection.team = team
				kit.sim:syncTroop(kit.player)
				-- Du rocher du beffroi, vers le grand vide : ailleurs, il croiserait une page, et sa troupe irait y peindre
				local rock = kit.Sky.ISLANDS[4]
				local x, z, heading, seq, outside, looks = rock.x, rock.z - rock.halfZ + 4, -math.pi / 2, 0, 0, 0
				local speed = kit.Upgrades.walkSpeed(2)
				for _, scribble in kit.player.scribbles do
					scribble.x, scribble.z = x, z + 3
				end
				for step = 1, 7 / STEP do
					heading += if radius > 0 then speed / radius * STEP * (if step % 120 < 60 then 1 else -1) else 0
					x, z = x + math.cos(heading) * speed * STEP, z + math.sin(heading) * speed * STEP
					kit.player.x, kit.player.y, kit.player.z = x, kit.Sky.Y, z
					local list = {}
					for _, spot in
						kit.sim.road:plan(
							x,
							z,
							math.cos(heading),
							math.sin(heading),
							kit.sim.now,
							true,
							10,
							kit.Layout.hasFloor
						)
					do
						seq += 1
						table.move({ seq, spot.x, spot.z }, 1, 3, #list + 1, list)
					end
					if #list > 0 then
						kit.sim:pave(1, list)
					end
					kit.sim:step(STEP)
					if step > 60 then
						for _, scribble in kit.player.scribbles do
							looks += 1
							outside += if kit.Layout.isHeld(scribble.x, scribble.z) then 0 else 1
							local gap = math.sqrt((scribble.x - x) ^ 2 + (scribble.z - z) ^ 2)
							T.expect(gap < 34, `{scribble.id} à {gap} studs, virage {radius}`)
						end
					end
				end
				T.expect(
					outside / looks < 0.01,
					`virage {radius} : {math.round(outside / looks * 100)} % du temps dans le vide`
				)
			end
		end)

		T.it("il s'arrête et la route tombe derrière lui : elle se serre sur ce qui tient encore", function()
			local kit = setup()
			local road, x, z = kit.sim.road, 0, -680
			local tail = kit.Tail.new()
			for step = 0, 30 do
				kit.Tail.push(tail, x, z + 30 - step)
			end
			road:add("seule", x, z, kit.sim.now)
			for index = 1, 9 do
				local px, pz = kit.Tail.spot(tail, index, 9, x, z)
				T.expect(kit.Layout.isHeld(px, pz), `le {index}e est dans le vide`)
			end
		end)
	end)
end
