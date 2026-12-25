-- Le planeur : ce qu'il permet, et tout ce qu'il n'a pas le droit de faire (docs/design/fossil.md). Le vol est joué des deux côtés (tests/lib/Flight).
local Flight = require("../lib/Flight")

return function(T, Loader)
	local loader = Loader.new()
	local Balance = loader:require("src/shared/Balance")
	local Fields = loader:require("src/shared/Fields")
	local Glide = loader:require("src/shared/Glide")
	local Layout = loader:require("src/shared/Layout")
	local Sling = loader:require("src/shared/Sling")
	local settings = Balance.glide

	local NEST = { x = 200, z = -146 }
	local ALL = { downtown = true, docks = true, fair = true, hill = true, deep = true }

	-- Cette méthode permet de situer le seuil d'un atelier, là où l'on veut arriver.
	local function door(index: number)
		local shop = Layout.WORKSHOPS[index]
		return { x = shop.x, z = shop.spawn }
	end

	-- Cette méthode permet de jouer un vol dans une partie neuve.
	local function fly(plan, zones: { string }?)
		local sim, player = Flight.setup(loader, zones)
		local events, state, flown = Flight.fly(loader, sim, player, plan)
		return events, state, flown, player, sim
	end

	T.describe("Planeur : un joueur honnête", function()
		T.it(
			"du nid à chacun des quatre ateliers, en moins de 10 s, sans jamais être ramené, quelle que soit la latence",
			function()
				for index in Layout.WORKSHOPS do
					for _, line in
						{
							{ latency = 0 },
							{ latency = 0.1, jitter = 0.05 },
							{ latency = 0.2, jitter = 0.08 },
							{ latency = 0.2, jitter = 0.08, stall = { 3, 0.6 } },
							{ latency = 0.2, jitter = 0.05, stall = { 0.3, 0.5 } },
						}
					do
						for seed = 1, 3 do
							local plan: any = table.clone(line)
							plan.from, plan.to, plan.seed, plan.seconds = NEST, door(index), seed * 31, 14
							local events, state, flown, player = fly(plan)
							local label = `atelier {index}, {line.latency * 1000} ms`
							T.expectEqual(Flight.count(events, "caught"), 0, `{label} : ramené`)
							T.expectEqual(Flight.count(events, "glideNo"), 0, `{label} : refusé`)
							T.expect(flown > 5 and flown < 10, `{label} : {flown} s`)
							local gap = math.sqrt((state.x - plan.to.x) ^ 2 + (state.z - plan.to.z) ^ 2)
							T.expect(gap < 12, `{label} : à {gap} studs du seuil`)
							T.expectEqual(player.glide, nil, `{label} : posé, plus rien ne le suit`)
							T.expectEqual(player.stats.glides.count, 1)
						end
					end
				end
			end
		)

		-- Mesuré en jeu à 20 images par seconde : 88 % ; il arrivait trop haut pour la montre du serveur, et le nuage le prenait au dernier moment
		T.it("sur un appareil lent, où sa physique prend du retard, il arrive quand même", function()
			for index in Layout.WORKSHOPS do
				for _, pace in { 0.95, 0.88, 0.8, 0.7 } do
					local plan =
						{ from = NEST, to = door(index), pace = pace, latency = 0.1, jitter = 0.05, seconds = 20 }
					local events, state = fly(plan)
					T.expectEqual(Flight.count(events, "caught"), 0, `atelier {index}, à {pace} : ramené`)
					local gap = math.sqrt((state.x - plan.to.x) ^ 2 + (state.z - plan.to.z) ^ 2)
					T.expect(gap < 12, `atelier {index}, à {pace} : à {gap} studs du seuil`)
				end
			end
		end)

		T.it("replier et rouvrir en route ne le fait pas ramener", function()
			local sim, player = Flight.setup(loader)
			Flight.stand(loader, sim, player, NEST.x, NEST.z)
			local x, y, z = NEST.x - 3, Layout.groundAt(NEST.x, NEST.z) + 7, NEST.z + 6
			local isOpen = true
			sim:locate(player, x, y, z)
			T.expect(sim:request(1, "glide", true, math.atan2(-0.6, 0.8)))
			for step = 1, 190 do
				if step % 50 == 0 then
					isOpen = not isOpen
					T.expect(sim:request(1, "glide", isOpen, math.atan2(-0.6, 0.8)), `pas {step}`)
				end
				if y > 3 then
					x, z = x - 0.6 * 45 / 30, z + 0.8 * 45 / 30
					y -= (if isOpen then 5 else 12) / 30
				end
				sim:locate(player, x, y, z)
				sim:step(1 / 30)
			end
			T.expectEqual(player.stats.glides.caught, 0)
		end)

		T.it("il ne s'ouvre que loin du sol, sous lui ou devant lui", function()
			local top = Layout.groundAt(NEST.x, NEST.z)
			T.expect(Glide.canOpen(179, -178, top + 6, -1, 0), "au bord du nid, vers la ville")
			T.expect(not Glide.canOpen(179, -178, top + 6, 1, 0), "vers la prairie : la page du nid")
			T.expect(not Glide.canOpen(320, -232, 36 + 7, 0, 1), "au milieu de la prairie")
			T.expect(not Glide.canOpen(0, 80, 7, 0, 1), "un double saut en ville")
			T.expect(Glide.canOpen(0, 80, 11.5, 0, 1), "tombé d'un toit")
			T.expect(not Glide.canOpen(246, 0, 8, 1, 0), "face à la falaise de la fête")
		end)

		T.it(
			"cap et vitesse : il tourne sans à-coup, file droit sans direction, prend sa vitesse en un instant",
			function()
				local x, z = 0, -1
				for _ = 1, 60 do
					x, z = Glide.steer(x, z, 1, 0, 1 / 60)
					T.expectNear(x * x + z * z, 1, 1e-6)
				end
				T.expect(x > 0.99, `{x}`)
				local sameX, sameZ = Glide.steer(0.6, 0.8, 0, 0, 1)
				T.expect(sameX == 0.6 and sameZ == 0.8)
				-- Demi-tour demandé pile dans son dos : il en choisit un côté
				local backX = Glide.steer(0, -1, 0, 1, 0.1)
				T.expect(math.abs(backX) > 0.1)
				T.expectEqual(Glide.speedAt(0, 20), 20)
				T.expectEqual(Glide.speedAt(5, 20), settings.speed)
			end
		)
	end)

	T.describe("Planeur : ce qu'il n'a pas le droit de faire", function()
		-- Cette méthode permet de tricher en avançant tout droit : `speed`, et ce qu'on perd de hauteur par seconde (`sink`).
		local function cruise(speed: number, sink: number)
			return function(state, dt: number)
				state.x += state.dirX * speed * dt
				state.z += state.dirZ * speed * dt
				state.y -= sink * dt
			end
		end

		-- Cette méthode permet de vérifier qu'un tricheur est ramené d'où il est parti, et avant `most` secondes.
		local function expectBack(plan, label: string, zones: { string }?)
			for _, latency in { 0, 0.2 } do
				plan.latency, plan.seconds = latency, 9
				local events, _, _, player, sim = fly(plan, zones)
				local count, event = Flight.count(events, "caught")
				T.expect(count >= 1, `{label}, {latency * 1000} ms : pas ramené`)
				local gap = math.sqrt((event.toX - plan.from.x) ^ 2 + (event.toZ - plan.from.z) ^ 2)
				T.expect(gap < 4, `{label} : ramené à {gap} studs de son départ`)
				T.expectEqual(event.ink, 0, "rien de renversé")
				T.expect(sim.now < plan.most + 0.5, `{label} : ramené après {sim.now} s`)
				T.expectEqual(player.stats.glides.caught, count)
			end
		end

		T.it(
			"passer une porte fermée : The Deep End, toujours ; la fête et les quais, tant qu'ils le sont",
			function()
				local nestWest, meadow = { x = 178, z = -200 }, { x = 280, z = -134 }
				expectBack(
					{ from = nestWest, to = { x = 0, z = -260 }, cheat = cruise(45, 5), most = 4 },
					"fond de la mer"
				)
				expectBack(
					{ from = meadow, to = { x = 290, z = 60 }, cheat = cruise(45, 5), most = 5 },
					"fête fermée",
					{ "downtown", "docks", "hill" }
				)
				expectBack(
					{ from = { x = 178, z = -170 }, to = { x = 60, z = -150 }, cheat = cruise(45, 5), most = 4 },
					"quais fermés",
					{ "downtown", "fair", "hill" }
				)
				-- Ouverte, la fête s'atteint
				local events = fly({ from = meadow, to = { x = 300, z = 20 }, latency = 0.1, seconds = 10 })
				T.expectEqual(Flight.count(events, "caught"), 0)
			end
		)

		T.it("remonter, ou seulement ne pas descendre", function()
			expectBack({ from = NEST, to = door(1), cheat = cruise(45, -4), most = 5 }, "il monte")
			expectBack({ from = NEST, to = door(1), cheat = cruise(45, 0), most = 6 }, "il plane à plat")
			expectBack({ from = NEST, to = door(1), cheat = cruise(20, 0), most = 6 }, "à plat, lentement")
		end)

		T.it(
			"sauver d'une chute dans le ciel : il y reste plié, et c'est le nuage de la route qui vient, une seule fois",
			function()
				local own = Loader.new()
				local Sky = own:require("src/shared/Sky")
				Sky.install()
				local sim, player = Flight.setup(own)
				player.zones[Sky.ID] = true
				local SkyGlide = own:require("src/shared/Glide")
				-- Au bord de l'île de départ, vers le vide ; puis déjà dans le vide
				local x, z = Sky.START.x + 39, Sky.START.z
				for _, at in { { x, 5 }, { x + 12, 5 }, { x + 12, -5 } } do
					T.expect(not SkyGlide.canOpen(at[1], z, Sky.Y + at[2], 1, 0), `{at[1]}, {at[2]}`)
				end
				for _ = 1, 5 do
					sim:locate(player, x, Sky.Y, z)
					sim:step(1 / 30)
				end
				sim:drainEvents()
				sim:locate(player, x + 12, Sky.Y + 5, z)
				T.expect(not sim:request(1, "glide", true, math.pi / 2))
				T.expectEqual(player.glide, nil)
				for step = 1, 30 do
					if not player.paving.rideUntil then
						sim:locate(player, x + 12, Sky.Y - step, z)
					end
					sim:step(1 / 30)
				end
				local events = sim:drainEvents()
				T.expectEqual(Flight.count(events, "glideNo"), 1)
				local count, event = Flight.count(events, "caught")
				T.expectEqual(count, 1)
				T.expect(event.toX == Sky.START.x and event.toZ == Sky.START.z)
			end
		)

		T.it("aller trop vite, ou plus loin que sa pente", function()
			expectBack({ from = NEST, to = door(1), cheat = cruise(90, 5), most = 4 }, "deux fois trop vite")
			expectBack({ from = NEST, to = door(1), cheat = cruise(70, 8), most = 5 }, "trop vite, en descendant")
		end)

		T.it("replier et rouvrir sans arrêt n'efface pas le compte", function()
			local since, isOpen = 0, true
			local move = cruise(80, 5)
			expectBack({
				from = NEST,
				to = door(1),
				most = 5,
				cheat = function(state, dt: number, send)
					move(state, dt)
					since += dt
					if since > 0.2 then
						since, isOpen = 0, not isOpen
						send("order", isOpen, math.atan2(state.dirX, state.dirZ))
					end
				end,
			}, "il triche en repliant")
		end)

		T.it("se téléporter pendant le vol", function()
			local hasJumped = false
			expectBack({
				from = NEST,
				to = door(1),
				most = 4,
				cheat = function(state, dt: number)
					cruise(45, 5)(state, dt)
					if state.age > 1 and state.age < 1.1 then
						state.x, state.z, hasJumped = 0, 0, true
					end
				end,
			}, "saut")
			T.expect(hasJumped)
		end)

		T.it("ignorer le nuage : le serveur le repose lui-même, encore et encore", function()
			local events, _, _, player = fly({
				from = NEST,
				to = door(1),
				cheat = cruise(90, 0),
				ignores = true,
				seconds = 12,
			})
			local count, event = Flight.count(events, "glideHome")
			T.expect(count >= 3, `{count} fois`)
			T.expect(math.abs(event.x - NEST.x) + math.abs(event.z - NEST.z) < 4, `{event.x}, {event.z}`)
			T.expectEqual(event.y, Layout.groundAt(event.x, event.z))
			T.expect(player.glide and player.glide.goal, "tant qu'il n'y est pas, il n'est pas libre")
		end)

		T.it(
			"l'ouvrir sans l'avoir, à terre, au lance-pierres, sur une rampe, ou avec n'importe quoi pour cap",
			function()
				local yaw = math.atan2(-1, 0)
				-- Cette méthode permet de demander un vol depuis le bord du nid, en plein saut.
				local function ask(prepare: (any, any) -> (), order: any?): (boolean, any)
					local sim, player = Flight.setup(loader)
					Flight.stand(loader, sim, player, 178, -178)
					sim:locate(player, 177, Layout.groundAt(178, -178) + 6, -178)
					prepare(sim, player)
					local ok = sim:request(1, "glide", true, order or yaw)
					return ok, player
				end
				T.expect(ask(function() end), "le même vol, permis")
				T.expect(not ask(function(_, player)
					player.wallet.GliderTier = 0
				end))
				local _, poor = ask(function(_, player)
					player.wallet.GliderTier = 0
				end)
				T.expectEqual(poor.glide, nil, "sans planeur, rien ne le suit")
				T.expect(not ask(function(sim, player)
					player.boostUntil = sim.now + 2
				end), "en plein saut de rampe")
				T.expect(not ask(function(sim, player)
					player.flyingUntil = sim.now + Sling.FLIGHT
				end), "au lance-pierres")
				T.expect(not ask(function(sim)
					sim:die(1)
				end), "à terre")
				for _, order in { 0 / 0, math.huge, "nord", {}, true } do
					T.expect(not ask(function() end, order), tostring(order))
				end
			end
		)
	end)

	T.describe("Planeur : jamais coincé", function()
		-- Cette méthode permet de replier un planeur au-dessus d'un point et d'y tomber ; `floor` : hauteur de ce qui arrête sa chute.
		local function dropAt(x: number, z: number, floor: number?)
			local sim, player = Flight.setup(loader)
			Flight.stand(loader, sim, player, NEST.x, NEST.z)
			local fromX, fromY, fromZ = NEST.x, Layout.groundAt(NEST.x, NEST.z) + 7, NEST.z
			sim:locate(player, fromX, fromY, fromZ)
			local long = math.sqrt((x - fromX) ^ 2 + (z - fromZ) ^ 2)
			T.expect(sim:request(1, "glide", true, math.atan2((x - fromX) / long, (z - fromZ) / long)))
			local steps = math.ceil(long / 45 * 30)
			local y = fromY
			for step = 1, steps do
				y -= 5 / 30
				sim:locate(player, fromX + (x - fromX) * step / steps, y, fromZ + (z - fromZ) * step / steps)
				sim:step(1 / 30)
			end
			sim:request(1, "glide", false)
			local events, bottom = {}, floor or Layout.groundAt(x, z)
			for _ = 1, 60 do
				y = math.max(y - 1.5, bottom)
				if not (player.glide and player.glide.goal) then
					sim:locate(player, x, y, z)
				end
				sim:step(1 / 30)
				for _, event in sim:drainEvents() do
					table.insert(events, event)
				end
			end
			local _, caught = Flight.count(events, "caught")
			return caught, player, sim
		end

		T.it(
			"dans la rivière, le ravin, sur le toit d'un immeuble : le nuage le pose sur la page la plus proche",
			function()
				for _, spot in
					{
						{ 120, -96, nil, "rivière" },
						{ 200, -115, nil, "ravin de la ville" },
						{ 213, -56, 30, "toit d'immeuble" },
						{ 0, 140, 8, "derrière les ateliers" },
					}
				do
					local caught, player, sim = dropAt(spot[1], spot[2], spot[3])
					T.expect(caught, `{spot[4]} : laissé là`)
					T.expect(Fields.onAny(caught.toX, caught.toZ, -3), `{spot[4]} : pas sur une page`)
					T.expect(Glide.canLand(ALL, caught.toX, caught.toZ), spot[4])
					-- Porté jusque-là, il est libre
					for _ = 1, 60 do
						sim:locate(player, caught.toX, caught.toY, caught.toZ)
						sim:step(1 / 30)
					end
					T.expectEqual(player.glide, nil, `{spot[4]} : encore suivi`)
				end
			end
		)

		T.it("sur une page, une rue, les conteneurs ou le pont : il y reste", function()
			for _, spot in { { 0, 0 }, { 60, 80 }, { 110, -139 }, { 8, -96 }, { 100, 20 } } do
				local caught, player = dropAt(spot[1], spot[2])
				T.expect(not caught, `ramené de {spot[1]}, {spot[2]}`)
				T.expectEqual(player.glide, nil)
			end
		end)

		T.it(
			"posé sur une clôture, puis descendu dans la rivière : le nuage vient encore ; sans planeur, rien ne change",
			function()
				for _, tier in { 1, 0 } do
					local sim, player = Flight.setup(loader)
					player.wallet.GliderTier = tier
					Flight.stand(loader, sim, player, 142, -80)
					for _ = 1, 90 do
						sim:locate(player, 142, 5, -87)
						sim:step(1 / 30)
					end
					T.expectEqual(Flight.count(sim:drainEvents(), "caught"), 0, "sur la clôture, il est libre")
					for _ = 1, 45 do
						sim:locate(player, 142, 0.1, -95)
						sim:step(1 / 30)
					end
					local count, event = Flight.count(sim:drainEvents(), "caught")
					T.expectEqual(count, tier)
					T.expect(not event or Fields.onAny(event.toX, event.toZ, -3))
				end
			end
		)

		T.it("refusé alors qu'il a déjà sauté dans le vide : on regarde quand même où il tombe", function()
			local sim, player = Flight.setup(loader)
			Flight.stand(loader, sim, player, 178, -178)
			player.boostUntil = sim.now + 3
			sim:locate(player, 177, 46, -178)
			T.expect(not sim:request(1, "glide", true, math.atan2(-1, 0)))
			T.expectEqual(Flight.count(sim:drainEvents(), "glideNo"), 1)
			T.expect(player.glide and not player.glide.isOpen)
			for _ = 1, 50 do
				sim:locate(player, 163, 0.1, -178)
				sim:step(1 / 30)
			end
			T.expectEqual(Flight.count(sim:drainEvents(), "caught"), 1, "entre la colline et les quais")
		end)

		T.it("KO en vol : tout s'arrête, et il se réveille chez lui", function()
			local sim, player = Flight.setup(loader)
			Flight.stand(loader, sim, player, NEST.x, NEST.z)
			sim:locate(player, NEST.x, 50, NEST.z)
			T.expect(sim:request(1, "glide", true, math.atan2(-0.6, 0.8)))
			sim:locate(player, 186, 48, -128)
			sim:step(1 / 30)
			loader:require("src/server/Health").knockOut(sim, player)
			T.expectEqual(player.glide, nil)
			for _ = 1, 90 do
				sim:step(1 / 30)
			end
			T.expectEqual(player.z, Layout.workshop(player.workshop).spawn)
			T.expectEqual(Flight.count(sim:drainEvents(), "caught"), 0)
		end)

		T.it("le refuge est toujours une page d'une zone ouverte, d'où que l'on tombe", function()
			for _, open in { { downtown = true }, { downtown = true, docks = true, fair = true }, ALL } do
				for x = Layout.EDGE.minX, Layout.EDGE.maxX, 23 do
					for z = Layout.EDGE.minZ, Layout.EDGE.maxZ, 23 do
						local safeX, safeZ = Glide.refuge(open, x, z)
						T.expect(Fields.onAny(safeX, safeZ, -3), `{x}, {z}`)
						T.expect(Glide.canLand(open, safeX, safeZ), `{x}, {z} : {safeX}, {safeZ}`)
					end
				end
			end
		end)
	end)

	T.describe("Planeur : pendant le vol", function()
		T.it("il ne peint pas, ne verse pas, et les pages survolées ne deviennent pas la sienne", function()
			local sim, player = Flight.setup(loader)
			Flight.stand(loader, sim, player, 200, -170)
			T.expectEqual(player.page.field.id, "nest")
			player.wallet.Ink = 100
			sim:locate(player, 200, 51, -146)
			T.expect(sim:request(1, "glide", true, math.atan2(-0.6, 0.8)))
			-- Au-dessus du parc, puis de sa propre cuve
			local shop = Layout.workshop(player.workshop)
			for step = 1, 225 do
				local part = step / 225
				sim:locate(player, 200 + (shop.x - 200) * part, 51 - 40 * part, -146 + (shop.z + 146) * part)
				sim:step(1 / 30)
				if step == 150 then
					T.expect(not sim:stroke(1, player.x, player.z, 0, -1), "il peint en vol")
				end
			end
			T.expectEqual(player.page.field.id, "nest")
			T.expectEqual(player.wallet.Ink, 100)
			-- Posé, tout reprend
			sim:request(1, "glide", false)
			for _ = 1, 40 do
				sim:locate(player, shop.x, 0.1, shop.z)
				sim:step(1 / 30)
			end
			T.expect(player.wallet.Ink < 100, "il verse une fois posé")
		end)
	end)
end
