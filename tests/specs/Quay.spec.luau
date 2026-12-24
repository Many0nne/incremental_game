local Talk = require("../lib/Talk")

return function(T, Loader)
	local loader = Loader.new()
	local ArtIds = loader:require("src/shared/ArtIds")
	local Balance = loader:require("src/shared/Balance")
	local Boost = loader:require("src/shared/Boost")
	local Layout = loader:require("src/shared/Layout")
	local QuestList = loader:require("src/shared/QuestList")
	local Sluice = loader:require("src/shared/Sluice")
	local Story = loader:require("src/shared/Story")
	local SaveFormat = loader:require("src/server/SaveFormat")
	local Sim = loader:require("src/server/Sim")

	local PIGEON = Layout.CHARACTERS.pigeon
	-- Au sud de la première page
	local SOUTH = 46
	local STEP = 1 / 30

	-- Cette méthode permet de faire avancer la partie par petits pas.
	local function run(sim, seconds: number)
		for _ = 1, math.round(seconds / STEP) do
			sim:step(STEP)
		end
	end

	-- Cette méthode permet de faire revenir un joueur avec la sauvegarde `raw`.
	local function load(raw)
		local progress, _, repairs = SaveFormat.read(raw)
		T.expectEqual(#repairs, 0, "rien à réparer")
		local sim = Sim.new(function()
			return 0.5
		end)
		local player = sim:addPlayer(1)
		SaveFormat.restore(sim, player, progress)
		run(sim, 0.1)
		return sim, player
	end

	-- Cette méthode permet d'écrire la sauvegarde d'un joueur d'avant le quai : les trois quêtes de Sket rendues, `pages` tournées.
	local function oldSave(pages: number, scenery)
		return {
			version = 1,
			pagesTurned = pages,
			welcomed = true,
			posters = { dragon = true },
			scenery = scenery,
			quests = { sketRamp = { done = true }, sketSkates = { done = true }, sketPages = { done = true } },
		}
	end

	T.describe("Quête 4 : Pigeon et la porte des quais", function()
		T.it("suit celles de Sket ; quatre gribouillis différents, et 500 pièces une seule fois", function()
			local sim, player = load(oldSave(3, { ramp1 = { fill = 1 } }))
			T.expectEqual(Talk.of(player, "pigeon").id, "pigeonThree")
			T.expect(sim:talk(1, "accept", "pigeonThree") == false, "trop loin")
			player.x, player.z = PIGEON.x, PIGEON.z
			run(sim, 0.2)
			T.expect(sim:talk(1, "accept", "pigeonThree"))
			run(sim, 0.1)
			T.expectEqual(Talk.of(player, "pigeon").count, 1, "Blot compte déjà")
			player.collection.copies.blot = 9
			run(sim, 0.1)
			T.expectEqual(Talk.of(player, "pigeon").count, 1, "neuf fois le même n'en font pas deux")
			for _, id in { "krok", "volt", "tako" } do
				player.collection.copies[id] = 1
			end
			T.expect(not player.zones.docks)
			run(sim, 0.1)
			T.expect(Talk.of(player, "pigeon").isReady and player.zones.docks, "la porte s'ouvre en même temps")
			T.expectEqual(player.wallet.Coins, 0, "il faut le lui dire")
			T.expect(sim:talk(1, "finish", "pigeonThree"))
			T.expectEqual(player.wallet.Coins, 500 * Balance.testCoinMultiplier)
			run(sim, 5)
			T.expectEqual(player.wallet.Coins, 500 * Balance.testCoinMultiplier)
		end)

		T.it(
			"sauvegarde d'avant, pont déjà rendu : elle ne se refait pas, et le pont colorié reste noté",
			function()
				local raw = oldSave(9, { ramp1 = { fill = 1 }, bridge = { fill = 1 } })
				raw.quests.pigeonBridge = { done = true }
				local progress, data = SaveFormat.read(raw)
				local sim = Sim.new(function()
					return 0.5
				end)
				local player = sim:addPlayer(1)
				SaveFormat.restore(sim, player, progress)
				T.expectEqual(Talk.of(player, "pigeon").id, "pigeonGum")
				local saved = SaveFormat.write(data, player)
				T.expect(saved.quests.pigeonThree.done and saved.quests.pigeonBridge.done)
				T.expectEqual(saved.scenery.bridge.fill, 1)
			end
		)

		T.it("Pigeon n'a sa tête qu'une fois la gomme battue, et ne se remet jamais en travers", function()
			for _, quest in QuestList do
				T.expectEqual(quest.pose == "head", quest.id == "pigeonGum", quest.id)
			end
			local DONE = { state = "done", count = 0 }
			T.expectEqual(Story.place("pigeon", {}), PIGEON, "là dès le début")
			T.expectEqual(Story.place("pigeon", { pigeonThree = { state = "ready", count = 3 } }), PIGEON)
			T.expectEqual(Story.place("pigeon", { pigeonThree = DONE }), PIGEON.places.aside)
			T.expectEqual(Story.place("pigeon", { pigeonThree = DONE, pigeonGum = DONE }), PIGEON.places.head)
			T.expect(PIGEON.places.head.x == PIGEON.places.aside.x and PIGEON.places.head.z == PIGEON.places.aside.z)
		end)

		T.it(
			"le mur des affiches ne le cache pas : ni de l'arrivée, ni du centre, ni de la gauche de la page",
			function()
				-- Bout du mur et de son trait (WallView), demi-largeur du dessin de Pigeon
				local wall, half = Layout.WALL.x + 24.6, 9.6 * 0.93 / 2
				for _, place in { PIGEON, PIGEON.places.aside } do
					for _, eye in { { x = 0, z = 70.5 }, { x = 0, z = 24.5 }, { x = -40, z = 24.5 } } do
						-- Où passe, à hauteur du mur, la ligne vers son bord gauche ; devant le mur, rien ne le cache
						local t = math.min((eye.z - Layout.WALL.z) / (eye.z - place.z), 1)
						local x = eye.x + (place.x - half - eye.x) * t
						T.expect(place.z > Layout.WALL.z or x > wall, `de {eye.x}, {eye.z} : {x}, mur à {wall}`)
					end
				end
			end
		)

		T.it("on lui parle depuis le pont, jamais depuis la page", function()
			local spot = Layout.BRIDGE
			T.expect(
				Layout.inside(PIGEON.desk, spot.x, Layout.RIVER.z + Layout.RIVER.halfWidth),
				"à l'entrée du pont"
			)
			T.expect(PIGEON.desk.z + PIGEON.desk.radius < -Layout.PAGE.halfZ, "pas depuis la page")
			for _, place in { PIGEON, PIGEON.places.aside } do
				T.expect(place.z + place.radius < -Layout.PAGE.halfZ)
				T.expect(place.z > Layout.RIVER.z + Layout.RIVER.halfWidth, "côté page")
			end
			-- Écarté, il laisse libre toute la largeur du tablier
			local half = 9.6 * 0.93 / 2
			T.expect(PIGEON.places.aside.x + half < spot.x - 5 + 0.5, "le passage")
		end)
	end)

	T.describe("Vanne", function()
		T.it("une case par gribouillis trouvé, de 0 à 14, puis plus rien ne bouge", function()
			T.expectEqual(#Sluice.CELLS, Balance.sluice.found)
			T.expectEqual(Balance.sluice.found, 14)
			for found = 0, 40 do
				T.expectEqual(Sluice.filled(found), math.min(found, 14), `{found} trouvés`)
				T.expectEqual(Sluice.isFull(found), found >= 14, `{found} trouvés`)
			end
			-- Ouverte aux joueurs, la zone demande exactement ce que montre sa vanne
			local Zones = loader:require("src/shared/Zones")
			T.expect(Zones.isComing("deep") or Zones.BY_ID.deep.need == Balance.sluice.found)
		end)

		T.it("elle s'ouvre dans l'ordre : le volant, la porte, puis la mer ; rien ne revient en arrière", function()
			local times = Sluice.OPENING
			local last = Sluice.opening(0)
			T.expect(last.turn == 0 and last.lift == 0 and last.sea == 1 and not last.isOver)
			for step = 1, 130 do
				local now = Sluice.opening(step / 20)
				T.expect(now.turn >= last.turn and now.lift >= last.lift and now.sea <= last.sea, `à {step / 20} s`)
				T.expect(now.lift == 0 or now.turn == 2, "la porte attend le volant")
				T.expect(now.sea == 1 or now.lift == 1, "la mer attend la porte")
				last = now
			end
			T.expect(last.lift == 1 and last.sea == 0 and last.isOver)
			T.expect(times.turn + times.lift + times.sink <= 6, "pas plus de 6 s")
		end)

		T.it("levée, sa porte passe loin au-dessus de la tête ; la mer partie est sous le fond", function()
			for z = -89, -260, -5 do
				local scale, y = Sluice.pose(z)
				-- Le bas de la porte : 20 pixels au-dessus du pied du dessin
				local low = y + (20 * Layout.SLUICE.width / 1024 + Sluice.LIFT) * scale
				T.expect(low > Layout.QUAY.y + 11, `{low} en {z}`)
			end
			T.expectEqual(Sluice.seaAt(1), Sluice.SEA.y)
			T.expect(Sluice.seaAt(0) < Layout.floorAt(-58, -230), "sous le sable")
			T.expect(Sluice.SEA.y < Layout.SLUICE.y - 0.8, "le barrage la retient")
		end)

		T.it("la couleur monte sans jamais redescendre ; vide au début, entière à la fin", function()
			for _, rect in { { 204, 694 }, { 345, 692 }, { 96, 204 } } do
				local last = 0
				for count = 0, Balance.sluice.found do
					local amount = Sluice.wipe(count, rect[1], rect[2])
					T.expect(amount >= last and amount <= 1, `{count} cases`)
					last = amount
				end
				T.expectEqual(Sluice.wipe(0, rect[1], rect[2]), 0)
				T.expectEqual(last, 1)
			end
		end)

		T.it("ses cases sont sur le dessin, sans se toucher, et se remplissent par le bas", function()
			local pixels = ArtIds["decor/vanne_rempli"]
			for index, cell in Sluice.CELLS do
				T.expect(cell.x > 240 and cell.x < 784 and cell.y < pixels.height, `case {index}`)
				for other = index + 1, #Sluice.CELLS do
					local gap = math.sqrt((cell.x - Sluice.CELLS[other].x) ^ 2 + (cell.y - Sluice.CELLS[other].y) ^ 2)
					T.expect(gap > Sluice.CELL_RADIUS * 2, `cases {index} et {other}`)
				end
			end
			T.expect(Sluice.CELLS[1].y > Sluice.CELLS[14].y)
		end)

		-- Caméra par défaut, relevée en jeu : 24,5 studs derrière le joueur, à 16,2 de haut
		local EYE_Y, BEHIND = 16.2, 24.5

		-- Cette méthode permet de connaître la hauteur d'une ligne du dessin (en pixels) lorsque le joueur est à la profondeur `z`.
		local function heightOf(pixel: number, z: number): number
			local scale, y = Sluice.pose(z)
			return y + (712 - pixel) * Layout.SLUICE.width / 1024 * scale
		end

		T.it("de la page, toutes ses cases dépassent le mur des affiches", function()
			local lowest = Sluice.CELLS[1].y + Sluice.CELL_RADIUS
			for _, z in { SOUTH, 20, 0 } do
				local eyeZ = z + BEHIND
				for _, block in { { top = 10.5, z = Layout.WALL.z } } do
					local line = EYE_Y - (EYE_Y - block.top) / (eyeZ - block.z) * (eyeZ - Layout.SLUICE.z)
					T.expect(
						heightOf(lowest, z) > line,
						`joueur en {z} : cases à {heightOf(lowest, z)}, vue à {line}`
					)
				end
			end
		end)

		T.it("du quai, le volant entier tient sous les jauges, sur PC comme sur Galaxy A06", function()
			local pitch, tangent = math.atan(0.46), math.tan(math.rad(35))
			for name, hud in { pc = 68 / 685, a06 = 50 / 378 } do
				for _, z in { -150, -156 } do
					local slope = math.tan(math.atan((1 - 2 * hud) * tangent) - pitch)
					local highest = EYE_Y + slope * (z + BEHIND - Layout.SLUICE.z)
					local top = heightOf(Sluice.WHEEL.y - Sluice.WHEEL.radius, z)
					T.expect(top < highest, `{name} : volant à {top}, jauges à {highest}`)
				end
			end
		end)

		T.it(
			"à l'écran, elle ne rapetisse jamais quand on approche, et ne change plus une fois sur le pont",
			function()
				local last = 0
				for z = SOUTH, -168, -1 do
					local size = Sluice.pose(z) / (z + BEHIND - Layout.SLUICE.z)
					T.expect(size > last, `en {z}`)
					last = size
				end
				T.expectEqual(Sluice.pose(-90), Sluice.pose(-168))
			end
		)
	end)

	T.describe("Quai", function()
		local ramp = Layout.SCENERY[Layout.SCENERY_INDEX.ramp4]

		T.it("sa rampe renvoie sur la page, par-dessus la rivière ; dans l'autre sens, elle garde au sec", function()
			local launch = Boost.launch(ramp, 1)
			T.expect(Layout.onPage(launch.landX, launch.landZ, -5), `{launch.landX}, {launch.landZ}`)
			local back = Boost.launch(ramp, -1)
			T.expect(Layout.onQuay(back.landX, back.landZ), `{back.landX}, {back.landZ}`)
			-- Plus haut que le mur des affiches quand il passe au-dessus
			local t = (Layout.WALL.z - ramp.z) / (launch.landZ - ramp.z)
			T.expect(4 * ramp.leap.height * t * (1 - t) > 15, "au-dessus du mur des affiches")
		end)

		T.it("le serveur accepte les coups de pinceau pendant ce grand saut, avec 0,5 s de retard", function()
			local sim = Sim.new(function()
				return 0.5
			end)
			local player = sim:addPlayer(1)
			player.scenery[Layout.SCENERY_INDEX.ramp4].fill, player.zones.docks = 1, true
			player.x, player.z = ramp.x, ramp.z - 1
			run(sim, STEP)
			player.z = ramp.z + 1
			run(sim, STEP)
			T.expect(player.boostUntil > sim.now, "il décolle")
			local launch = Boost.launch(ramp, 1)
			local lead = 0.5 * launch.speed
			T.expect(sim:stroke(1, player.x, player.z + lead, 0, -1))
		end)

		T.it("sa rampe a un prix entre celles de la page et le bus, et ne boit l'encre de personne en face", function()
			local cost = Balance.scenery.ramp4.ink
			T.expect(cost > Balance.scenery.ramp2.ink and cost < Balance.scenery.bus.ink)
			local bank = Layout.RIVER.z + Layout.RIVER.halfWidth
			for x = Layout.QUAY.minX, Layout.QUAY.maxX, 2 do
				local index = Layout.sceneryAt(x, bank, Balance.sceneryReach, Balance.stroke.offset)
				T.expect(index ~= Layout.SCENERY_INDEX.ramp4, `depuis {x}`)
			end
			-- Ni de qui longe la jetée ou sort du pont
			for z = Layout.JETTY.north, Layout.QUAY.south do
				T.expectEqual(Layout.sceneryAt(Layout.JETTY.x, z, Balance.sceneryReach), nil)
			end
		end)

		T.it("les ombres et les gribouillis se posent sur les planches et sur le pont, pas dessous", function()
			local bridge = Layout.BRIDGE
			T.expect(Layout.groundAt(bridge.x, bridge.z) > 0.9, "tablier")
			T.expect(Layout.groundAt(bridge.x, -106) > Layout.QUAY.y, "quai")
			T.expect(Layout.groundAt(bridge.x, -180) > Layout.QUAY.y, "jetée")
			T.expectEqual(Layout.groundAt(-120, -60), Layout.GROUND_Y + 0.1, "terrain")
			T.expectEqual(Layout.groundAt(bridge.x, -80), Layout.GROUND_Y + 0.1, "devant le pont")
		end)
	end)
end
