-- La cité du ciel (docs/design/ciel.md) : l'encre versée étage par étage, le droit de monter, ce que donnent les étages, le haricot, la sauvegarde ; et la
-- tournée du joueur simulé.
local Bot = require("../lib/Bot")
local Deep = require("../lib/Deep")
local Tour = require("../lib/Tour")

return function(T, Loader)
	local STEP = 1 / 30

	-- Cette méthode permet de charger un jeu où la cité est là, avec un joueur sur l'île d'arrivée, pots pleins : `pot`, leur palier.
	local function setup(pot: number?)
		local loader = Deep.sky(nil, { Vector2 = require("@lune/roblox").Vector2 })
		local kit = {
			loader = loader,
			Balance = loader:require("src/shared/Balance"),
			City = loader:require("src/shared/City"),
			Fields = loader:require("src/shared/Fields"),
			Layout = loader:require("src/shared/Layout"),
			Sky = loader:require("src/shared/Sky"),
			Rules = loader:require("src/server/City"),
			Collection = loader:require("src/server/Collection"),
			Health = loader:require("src/server/Health"),
			SaveFormat = loader:require("src/server/SaveFormat"),
			Wallet = loader:require("src/server/Wallet"),
		}
		local sim = loader:require("src/server/Sim").new(function()
			return 0.5
		end)
		kit.sim = sim
		-- Cette méthode permet d'accueillir un joueur monté par le haricot ; `castle` : étages du château déjà peints.
		function kit.join(id: number, castle: number?)
			local player = sim:addPlayer(id)
			player.welcome, player.zones.sky = nil, true
			player.wallet.PotTier = pot or 7
			player.wallet.Ink = kit.Wallet.capacity(player.wallet)
			player.x, player.z = kit.Sky.START.x, kit.Sky.START.z
			player.city.castle.floors = castle or 0
			kit.Rules.complete(player, "bean")
			return player
		end
		kit.player = kit.join(1)
		sim:step(STEP)
		sim:drainEvents()
		return kit
	end

	-- Cette méthode permet de tenir le pinceau pendant `seconds` secondes vers (dirX, dirZ) ; renvoie les événements "city" et le nombre de coups acceptés.
	local function paint(kit, player, seconds: number, dirX: number, dirZ: number)
		local events, accepted, nextAt = {}, 0, 0
		for step = 1, math.round(seconds / STEP) do
			if step * STEP >= nextAt then
				nextAt += 0.46
				accepted += if kit.sim:stroke(player.id, player.x, player.z, dirX, dirZ) then 1 else 0
			end
			kit.sim:step(STEP)
			for _, event in kit.sim:drainEvents() do
				if event.type == "city" then
					table.insert(events, event)
				end
			end
		end
		return events, accepted
	end

	-- Cette méthode permet de poser un joueur devant le moulin, pinceau vers l'ouest.
	local function atMill(player)
		player.x, player.z = -60, -574
	end

	-- Cette méthode permet de poser un joueur au pied de la marche de l'étage `floor` du château, pinceau vers le nord.
	local function atWall(kit, player, floor: number)
		player.x, player.z = 0, kit.Sky.site("castle", floor).z + 5
	end

	T.describe("Peindre un étage", function()
		T.it(
			"l'encre passe des pots au bâtiment, en plusieurs voyages, sans en perdre ni donner de pièces",
			function()
				local kit = setup()
				local player = kit.player
				local mill, wallet = player.city.mill, player.wallet
				local need = kit.Balance.city.buildings.mill.floors[1].ink
				atMill(player)
				local events = paint(kit, player, 3, -1, 0)
				T.expect(mill.spent > 0 and mill.spent < 18000, `versé {mill.spent}`)
				T.expectEqual(wallet.Ink + mill.spent, 18000)
				T.expectEqual(events[1].result, "paint")
				T.expectEqual(events[1].id, "mill")
				-- Il s'en va, l'étage l'attend ; au débit de la cuve, ses pots se vident en 15 s
				paint(kit, player, 13, -1, 0)
				T.expectEqual(wallet.Ink, 0)
				T.expectEqual(mill.spent, 18000)
				T.expectEqual(mill.floors, 0)
				local dry = paint(kit, player, 1, -1, 0)
				T.expectEqual(dry[1].result, "dry")
				player.x, player.z = 0, -520
				kit.sim:step(STEP)
				atMill(player)
				wallet.Ink = 18000
				local finish = nil
				for _, event in paint(kit, player, 12, -1, 0) do
					finish = finish or (if event.result == "finish" then event else nil)
				end
				T.expectEqual(finish.floor, 1)
				T.expectEqual(mill.floors, 1)
				T.expectEqual(
					wallet.Ink + mill.spent,
					36000 - need,
					"le surplus reste à lui, ou commence l'étage suivant"
				)
				T.expectEqual(wallet.Coins, 0)
			end
		)

		T.it(
			"un étage fini, le bouton toujours tenu : l'étage suivant ne boit rien, jusqu'à ce qu'on relâche et reprenne",
			function()
				for _, isTold in { true, false } do
					local kit = setup()
					local player = kit.player
					local need = kit.Balance.city.buildings.mill.floors[1].ink
					player.city.mill.spent = need - 1000
					atMill(player)
					local events = paint(kit, player, 6, -1, 0)
					T.expectEqual(events[#events].result, "finish", "plus rien après")
					T.expectEqual(player.city.mill.floors, 1)
					T.expectEqual(player.city.mill.spent, 0)
					T.expectEqual(player.wallet.Ink, 17000)
					if isTold then
						-- Son écran le dit au serveur dès qu'il relâche
						T.expect(kit.sim:request(player.id, "release"))
					else
						-- Il ne l'a pas su : une seconde sans un coup suffit
						for _ = 1, 33 do
							kit.sim:step(STEP)
						end
					end
					paint(kit, player, 1, -1, 0)
					T.expect(player.city.mill.spent > 0, "il a choisi de continuer")
				end
			end
		)

		T.it("bouton tenu depuis le moulin, on peint quand même la page d'à côté", function()
			local kit = setup()
			local player = kit.player
			player.city.mill.spent = kit.Balance.city.buildings.mill.floors[1].ink - 500
			atMill(player)
			paint(kit, player, 2, -1, 0)
			player.x, player.z = 0, -560
			kit.sim:step(STEP)
			T.expectEqual(player.page.field.id, "kites")
			local touched = nil
			for _, item in player.page.items do
				touched = touched or if item.state == "alive" and item.x > 0 then item else nil
			end
			player.x, player.z = touched.x, touched.z + kit.Balance.stroke.offset
			local before = touched.painted
			paint(kit, player, 0.6, 0, -1)
			T.expect(touched.painted > before or touched.state ~= "alive", "son pinceau ne marque plus la page")
		end)

		T.it("fini, un bâtiment ne boit plus rien", function()
			local kit = setup()
			local player = kit.player
			kit.Rules.complete(player, "mill")
			atMill(player)
			T.expectEqual(#paint(kit, player, 2, -1, 0), 0)
			T.expectEqual(player.wallet.Ink, 18000)
			T.expect(kit.City.isDone(player.city, "mill"))
			T.expectEqual(kit.City.next(player.city, "mill"), nil)
		end)

		T.it("les feuilles de Buvard se vident avec les pots, comme à la cuve", function()
			local kit = setup(3)
			local wallet = kit.player.wallet
			kit.Wallet.addSheet(wallet)
			wallet.Ink = kit.Wallet.capacity(wallet)
			atMill(kit.player)
			paint(kit, kit.player, 6, -1, 0)
			T.expectEqual(wallet.Ink, 0)
			T.expectEqual(wallet.Sheets, 0)
		end)

		T.it(
			"moulin, phare, beffroi et chaque marche se peignent d'où l'on se tient, jamais depuis une page",
			function()
				local kit = setup()
				local player = kit.player
				for id, spot in
					{
						mill = { -60, -574, -1, 0 },
						light = { 143, -686, 0.8, -0.6 },
						bell = { -143, -696, -0.8, -0.6 },
					}
				do
					player.x, player.z = spot[1], spot[2]
					local events = paint(kit, player, 0.5, spot[3], spot[4])
					T.expectEqual(events[1] and events[1].id, id)
				end
				for floor = 1, 6 do
					player.city.castle = { floors = floor - 1, spent = 0 }
					player.wallet.Ink = 18000
					atWall(kit, player, floor)
					local events = paint(kit, player, 0.5, 0, -1)
					T.expectEqual(events[1] and events[1].floor, floor)
				end
				player.city.castle = { floors = 0, spent = 0 }
				for _, field in kit.Sky.PAGES do
					for _, side in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
						local x, z = field.x + side[1] * field.halfX, field.z + side[2] * field.halfZ
						for turn = 0, 7 do
							local tipX = x + math.cos(turn * math.pi / 4) * kit.Balance.stroke.offset
							local tipZ = z + math.sin(turn * math.pi / 4) * kit.Balance.stroke.offset
							T.expectEqual(kit.City.siteAt(player.city, x, z, tipX, tipZ), nil, field.id)
						end
					end
				end
			end
		)

		T.it("KO en plein versement : ce qui est versé l'est, le reste suit la règle d'un KO", function()
			local kit = setup()
			local player = kit.player
			atMill(player)
			paint(kit, player, 3, -1, 0)
			local spent, ink = player.city.mill.spent, player.wallet.Ink
			kit.Health.knockOut(kit.sim, player)
			T.expect(not kit.sim:stroke(1, player.x, player.z, -1, 0), "à terre, il ne peint pas")
			paint(kit, player, 0.5, -1, 0)
			T.expectEqual(player.city.mill.spent, spent)
			T.expectEqual(player.wallet.Ink, ink - math.floor(ink * kit.Balance.health.spill))
		end)
	end)

	T.describe("Le droit de monter", function()
		T.it(
			"les escaliers mènent du vestibule à la terrasse sans une marche trop haute, chacun dans l'étage où il mène",
			function()
				local kit = setup()
				local Layout, Sky = kit.Layout, kit.Sky
				local x, z = 0, Sky.gradin(0).z
				local last = Layout.groundAt(x, z)
				T.expectEqual(last, Sky.Y)
				for storey = 1, 6 do
					local stair = Sky.CASTLE[storey]
					local side = math.sign(stair.x)
					for _, point in { { side * 8, stair.z }, { side * 41.8, stair.z }, { side * 41.8, stair.z - 6 } } do
						local fromX, fromZ = x, z
						for part = 1, 200 do
							x = fromX + (point[1] - fromX) * part / 200
							z = fromZ + (point[2] - fromZ) * part / 200
							local y = Layout.groundAt(x, z)
							T.expect(math.abs(y - last) < 0.6, `étage {storey} : marche de {y - last} en {x}, {z}`)
							last = y
							T.expect(Sky.storeyAt(x, z) :: number <= storey)
						end
					end
					T.expectEqual(Sky.storeyAt(x, z), storey)
					T.expectNear(last, Sky.Y + 12 * storey, 1e-6)
				end
			end
		)

		T.it("sur un étage qui n'est pas à lui : ni peindre, ni page, et il est ramené sans rien perdre", function()
			local kit = setup()
			local player, sim = kit.player, kit.sim
			player.city.castle.floors = 1
			local ink = player.wallet.Ink
			atWall(kit, player, 3)
			T.expect(not kit.Rules.allows(player, player.x, player.z))
			T.expect(not sim:stroke(1, player.x, player.z, 0, -1), "au pied de la troisième marche")
			local back = nil
			for _ = 1, 30 do
				sim:step(STEP)
				for _, event in sim:drainEvents() do
					back = back or (if event.type == "cityBack" then event else nil)
				end
			end
			T.expect(back.seconds > 0.5 and not back.isHard, "en douceur, sur un nuage")
			T.expectEqual(kit.Sky.storeyAt(back.x, back.z), 1)
			T.expectEqual(back.y, kit.Sky.Y + 12)
			T.expectEqual(player.wallet.Ink, ink)
			T.expectEqual(player.city.castle.floors, 1)
			-- Le nuage n'est pas venu à bout de lui : le serveur l'y pose lui-même
			local tries = {}
			for _ = 1, 90 do
				atWall(kit, player, 3)
				sim:step(STEP)
				for _, event in sim:drainEvents() do
					if event.type == "cityBack" then
						table.insert(tries, event.isHard)
					end
				end
			end
			T.expectEqual(#tries, 2)
			T.expect(not tries[1] and tries[2])
			-- La terrasse, et sa page
			player.x, player.y, player.z = 0, nil, -980
			sim:step(STEP)
			T.expect(player.page.field.id ~= "roof")
			player.city.castle.floors = 6
			player.x, player.z = 0, -980
			sim:step(STEP)
			T.expectEqual(player.page.field.id, "roof")
		end)

		T.it(
			"deux joueurs à des étages différents : chacun sa cité, et le plus avancé n'est jamais gêné",
			function()
				local kit = setup()
				local friend = kit.join(2, 4)
				local player = kit.player
				for _, each in { player, friend } do
					atWall(kit, each, if each == friend then 5 else 1)
				end
				for _ = 1, 60 do
					kit.sim:step(STEP)
					for _, event in kit.sim:drainEvents() do
						T.expect(event.type ~= "cityBack", "personne n'est ramené")
					end
				end
				local theirs = paint(kit, friend, 1, 0, -1)
				local mine = paint(kit, player, 1, 0, -1)
				T.expectEqual(theirs[1].floor, 5)
				T.expectEqual(mine[1].floor, 1)
				T.expectEqual(player.city.castle.spent + player.wallet.Ink, 18000)
				T.expectEqual(friend.city.castle.spent + friend.wallet.Ink, 18000)
				T.expectEqual(friend.city.castle.floors, 4)
			end
		)

		T.it(
			"en planeur ou porté par le nuage, on ne verse rien ; et le planeur ne s'ouvre nulle part dans la cité",
			function()
				local kit = setup()
				local player, sim = kit.player, kit.sim
				atMill(player)
				player.glide = { isOpen = true }
				T.expect(not sim:stroke(1, player.x, player.z, -1, 0))
				player.glide = nil
				player.paving.rideUntil = sim.now + 9
				sim:stroke(1, player.x, player.z, -1, 0)
				T.expectEqual(player.city.mill.spent, 0)
				T.expectEqual(player.wallet.Ink, 18000)
				player.paving.rideUntil = nil
				-- Du haut de la terrasse, d'un bord d'île, d'un rocher : partout où il y a du vide dessous
				player.wallet.GliderTier = 1
				player.city.castle.floors = 6
				local Glide = kit.loader:require("src/shared/Glide")
				local castle = kit.Sky.ISLANDS[2]
				for _, spot in
					{
						{ 0, -955, 152, 0 },
						{ castle.x - castle.halfX, -760, 80, -math.pi / 2 },
						{ 0, -624, 80, math.pi },
						{ 150, -668, 80, 0 },
					}
				do
					local x, z, y, yaw = spot[1], spot[2], spot[3] + 7, spot[4]
					T.expect(not Glide.canOpen(x, z, y, math.sin(yaw), math.cos(yaw), 6), `{x}, {z}`)
					player.x, player.y, player.z = x, y, z
					T.expect(not sim:request(1, "glide", true, yaw) or not (player.glide and player.glide.isOpen))
					T.expectEqual(player.glide, nil, "aucun second nuage")
					sim:step(0.2)
				end
			end
		)

		T.it("sans le haricot, rien ne se fait dans la cité, même la porte ouverte", function()
			local kit = setup()
			local player = kit.player
			player.city.bean = { floors = 2, spent = 0 }
			T.expect(not kit.City.canClimb(player.city, player.zones))
			atMill(player)
			T.expect(not kit.sim:stroke(1, player.x, player.z, -1, 0))
			player.x, player.z = kit.Sky.VAT.x, kit.Sky.VAT.z
			kit.sim:step(1)
			T.expectEqual(player.wallet.Coins, 0)
			T.expect(kit.Rules.allows(player, 0, 0), "en ville, rien ne change")
		end)
	end)

	T.describe("Le haricot", function()
		T.it(
			"90 000 encre en trois poussées ; ses barricades tombent avec la porte, dont le vrai chiffre attend",
			function()
				local kit = setup()
				local player = kit.player
				player.city.bean = { floors = 0, spent = 0 }
				local total = 0
				for _, floor in kit.Balance.city.buildings.bean.floors do
					total += floor.ink
				end
				T.expectEqual(total, 90000)
				T.expectEqual(#kit.Balance.city.buildings.bean.floors, 3)
				T.expectEqual(kit.Sky.NEED, 17)
				local open = kit.loader:require("src/shared/Zones").new()
				kit.loader:require("src/shared/Zones").open(open, 18)
				T.expect(not open.sky, "personne n'entre encore")
				player.x, player.z = kit.Sky.LEAF.x, kit.Sky.LEAF.z
				player.zones.sky = nil
				T.expectEqual(#paint(kit, player, 1, 0, -1), 0, "barricades")
				T.expectEqual(player.wallet.Ink, 18000)
				player.zones.sky = true
				-- Trois poussées : à chacune, il relâche avant de payer la suivante
				for _ = 1, 7 do
					player.wallet.Ink = 18000
					kit.sim:request(player.id, "release")
					paint(kit, player, 16, 0, -1)
				end
				T.expect(kit.City.canClimb(player.city, player.zones))
			end
		)

		T.it("aller de son atelier à la page, pinceau allumé, ne lui donne pas une goutte", function()
			local kit = setup()
			local city = kit.City.new()
			for index, shop in kit.Layout.WORKSHOPS do
				for z = shop.spawn, 54, -1 do
					local tipZ = z - kit.Balance.stroke.offset
					T.expectEqual(kit.City.siteAt(city, shop.x, z, shop.x, tipZ), nil, `atelier {index}`)
				end
			end
			local spare = kit.Layout.SPARE
			T.expect(math.abs(spare.x - kit.Sky.SITES.bean.x) > spare.radius + 4)
		end)
	end)

	T.describe("La feuille et le toboggan", function()
		-- Cette méthode permet de demander un vol, puis de le suivre comme le client ; renvoie les événements.
		local function fly(kit, player, way: string)
			local Lift = kit.loader:require("src/shared/Lift")
			local ok, reason = kit.sim:request(player.id, "lift", way)
			local events = kit.sim:drainEvents()
			if not ok then
				return ok, reason, events
			end
			local go = events[#events]
			local V = require("@lune/roblox").Vector3.new
			for step = 1, math.round(4 / STEP) do
				local at = Lift.at(way, V(go.x, go.y, go.z), V(go.toX, go.toY, go.toZ), step * STEP / go.seconds)
				player.x, player.y, player.z = at.X, at.Y, at.Z
				kit.sim:step(STEP)
				for _, event in kit.sim:drainEvents() do
					table.insert(events, event)
				end
			end
			return ok, reason, events
		end

		T.it(
			"elle monte sur l'île d'arrivée, il ramène devant son atelier, sans une goutte perdue ni un nuage",
			function()
				local kit = setup()
				local player = kit.player
				player.x, player.y, player.z = kit.Sky.LEAF.x, 0, kit.Sky.LEAF.z
				kit.sim:step(1)
				local ok, _, events = fly(kit, player, "up")
				T.expect(ok)
				T.expectNear(player.x, kit.Sky.START.x, 0.1)
				T.expectNear(player.y, kit.Sky.Y, 0.1)
				player.x, player.z = kit.Sky.SLIDE.x, kit.Sky.SLIDE.z
				kit.sim:step(1)
				local down, _, more = fly(kit, player, "down")
				T.expect(down)
				local home = kit.Layout.workshop(player.workshop)
				T.expectNear(player.x, home.x, 0.1)
				T.expectNear(player.z, home.spawn, 0.1)
				T.expect(math.abs(player.y - kit.Layout.groundAt(home.x, home.spawn)) < 0.2)
				for _, list in { events, more } do
					for _, event in list do
						T.expect(event.type ~= "caught" and event.type ~= "cityBack", event.type)
					end
				end
				T.expectEqual(player.wallet.Ink, 18000)
			end
		)

		T.it("refusés de loin, haricot pas fini, porte fermée, ou à qui demande n'importe quoi", function()
			local kit = setup()
			local player = kit.player
			player.x, player.y, player.z = 40, 0, 66
			local ok, reason, events = fly(kit, player, "up")
			T.expect(not ok)
			T.expectEqual(reason, "far")
			T.expectEqual(events[1].type, "lift")
			kit.sim:step(2)
			kit.sim:drainEvents()
			player.x, player.z = kit.Sky.LEAF.x, kit.Sky.LEAF.z
			player.city.bean = { floors = 2, spent = 39000 }
			T.expectEqual(select(2, fly(kit, player, "up")), "closed")
			kit.sim:step(2)
			kit.Rules.complete(player, "bean")
			player.zones.sky = nil
			T.expectEqual(select(2, fly(kit, player, "up")), "closed")
			for _, way in { "sideways", 4, {}, 0 / 0 } :: { any } do
				kit.sim:step(2)
				T.expect(not kit.sim:request(1, "lift", way))
			end
			T.expect(not kit.sim:request(1, "lift"))
		end)

		T.it(
			"les deux vols ne sautent que sous le nuage, écran tout blanc, et ne passent jamais sous la hauteur de la cité au-dessus d'elle",
			function()
				local kit = setup()
				local Lift = kit.loader:require("src/shared/Lift")
				local V = require("@lune/roblox").Vector3.new
				for index = 0, 4 do
					for _, way in { "up", "down" } do
						local spot = Lift.spot(way)
						local from = V(spot.x, kit.Layout.floorAt(spot.x, spot.z) + 3, spot.z)
						local to = Lift.landing(way, index) + V(0, 3, 0)
						local last, jumps = from, 0
						for step = 0, 300 do
							local at = Lift.at(way, from, to, step / 300)
							if (at - last).Magnitude > 3 then
								jumps += 1
								T.expectNear(Lift.veil(way, step / 300), 1, 1e-6)
								T.expectNear(Lift.veil(way, (step - 1) / 300), 1, 1e-6)
							end
							T.expect(
								not Lift.isCrossing(way, at) or Lift.veil(way, step / 300) == 1,
								`{way} : caché aux autres à {at}`
							)
							if kit.Sky.covers(at.X, at.Z) then
								T.expect(at.Y > kit.Sky.Y - 1, `{way} : à {at.Y} dans la cité`)
							end
							last = at
						end
						T.expectNear((last - to).Magnitude, 0, 1e-3)
						T.expectEqual(jumps, 1, way)
						T.expectEqual(Lift.veil(way, 0), 0)
						T.expectEqual(Lift.veil(way, 1), 0)
					end
				end
			end
		)

		T.it(
			"la feuille monte à la verticale jusque dans le nuage, puis l'on sort à côté du bout de la tige",
			function()
				local kit = setup()
				local Lift, Loft = kit.loader:require("src/shared/Lift"), kit.loader:require("src/shared/Loft")
				local V = require("@lune/roblox").Vector3.new
				local bean, tip = kit.Sky.SITES.bean, kit.Sky.TIP
				local from, to = V(kit.Sky.LEAF.x, 0, kit.Sky.LEAF.z), Lift.landing("up")
				local high = 0
				for step = 0, 299 do
					local t = step / 600
					local at = Lift.at("up", from, to, t)
					T.expect((V(at.X, 0, at.Z) - V(bean.x, 0, bean.z)).Magnitude < 7.5, `loin de la tige à {t}`)
					T.expect(at.Y >= high, `il redescend à {t}`)
					high = at.Y
					if Lift.veil("up", t) == 1 then
						local isIn = false
						for _, puff in Loft.puffs() do
							isIn = isIn or ((at + V(0, 3, 0) - puff.at) / (puff.size / 2)).Magnitude < 1
						end
						T.expect(isIn, `écran blanc hors du nuage, en {at}`)
					end
				end
				local out = Lift.at("up", from, to, Lift.CUT)
				T.expect((V(out.X, 0, out.Z) - V(tip.x, 0, tip.z)).Magnitude < 8, `il sort en {out}`)
			end
		)

		T.it("les autres ne voient jamais un voyageur glisser d'un lieu à l'autre", function()
			local kit = setup()
			local Lift = kit.loader:require("src/shared/Lift")
			for _, way in { "up", "down" } do
				local spot = Lift.spot(way)
				local V = require("@lune/roblox").Vector3.new
				local from = V(spot.x, kit.Layout.floorAt(spot.x, spot.z) + 3, spot.z)
				local to = Lift.landing(way, 2) + V(0, 3, 0)
				local a, b = Lift.at(way, from, to, Lift.CUT - 1e-4), Lift.at(way, from, to, Lift.CUT)
				for part = 10, 90 do
					local at = a:Lerp(b, part / 100)
					T.expect(Lift.isCrossing(way, at), `{way} : vu en {at}`)
				end
				T.expect(not Lift.isCrossing(way, from))
				T.expect(not Lift.isCrossing(way, to))
			end
			T.expect(not Lift.isCrossing("plane", Lift.landing("up")))
		end)
	end)

	T.describe("Ce que donnent les étages", function()
		T.it("troupe + 25 %, doré 14 %, encre vendue + 20 %, néon 2 % : pas plus, et une seule table", function()
			local kit = setup()
			for id in kit.Balance.city.buildings do
				T.expect(table.find(kit.City.LIST, id), id)
				kit.Rules.complete(kit.player, id)
			end
			local city = kit.player.city
			T.expectNear(kit.City.bonus(city, "crew"), 0.25)
			T.expectNear(kit.City.bonus(city, "gold"), 0.14)
			T.expectNear(kit.City.bonus(city, "sell"), 0.2)
			T.expectNear(kit.City.bonus(city, "neon"), 0.01)
			local read = kit.City.read(kit.City.describe(city))
			for id, building in city do
				T.expectEqual(read[id].floors, building.floors, id)
				T.expectEqual(read[id].spent, building.spent, id)
			end
			T.expectEqual(kit.City.read(nil).castle.floors, 0)
		end)

		T.it("le moulin s'ajoute aux étoiles, dès l'étage fini", function()
			local kit = setup()
			local player = kit.player
			player.collection.copies.blot = 4
			kit.sim:syncTroop(player)
			T.expectNear(player.scribbles[1].power, 1.2)
			player.city.mill.spent = 29990
			atMill(player)
			paint(kit, player, 0.2, -1, 0)
			T.expectEqual(player.city.mill.floors, 1)
			T.expectNear(player.scribbles[1].power, 1.35)
		end)

		T.it("l'encre vendue rapporte 20 % de plus, à la pièce près ; sans château, rien ne change", function()
			local kit = setup()
			for floors, coins in { [0] = 17777, [2] = 19554, [6] = 21332 } do
				local wallet = kit.Wallet.new()
				wallet.PotTier, wallet.Ink = 7, 17777
				local player: any = { wallet = wallet, city = kit.City.new() }
				player.city.castle.floors = floors
				kit.Rules.sync(player)
				for _ = 1, 1000 do
					kit.Wallet.pour(wallet, 1 / 60, 3)
				end
				wallet.TailTier = 1
				T.expectNear(
					kit.Wallet.sellBonus(wallet),
					0.12 + kit.City.bonus(player.city, "sell"),
					1e-9,
					"elles s'ajoutent"
				)
				T.expectEqual(wallet.Ink, 0)
				T.expectEqual(wallet.Coins, coins, `{floors} étages`)
				T.expect(wallet.coinPart >= -1e-6 and wallet.coinPart < 1)
			end
		end)

		-- Cette méthode permet de faire finir un petit dessin par la troupe, encore frais, et de rendre ce qu'il paie et ce qu'on en annonce ; `draw` : le tirage
		-- du phare ; `isRadin` : Radin le finit, et fait son coup.
		local function finish(draw: number, isRadin: boolean): (number, any, number)
			local kit = setup()
			local sim, player = kit.sim, kit.player
			kit.Rules.complete(player, "light")
			player.wallet.Ink = 0
			local id = if isRadin then "radin" else "blot"
			player.collection.copies[id] = 1
			player.collection.team = { id }
			sim:syncTroop(player)
			player.x, player.z = 10, -568
			-- Le temps que la page se trace
			for _ = 1, 90 do
				sim:step(STEP)
			end
			sim:drainEvents()
			for index, item in player.page.items do
				if item.class == "small" and item.state == "alive" then
					local worth = player.page:worth(item)
					sim:paint(player, index, 1, "brush")
					sim.random = function()
						return draw
					end
					if not isRadin then
						kit.loader:require("src/server/Moves").LIST.blot = nil
					end
					sim:paint(player, index, item.work, "scribble", player.scribbles[1])
					for _, event in sim:drainEvents() do
						if event.type == "pop" then
							return player.wallet.Ink, event, worth
						end
					end
				end
			end
			error("aucun dessin")
		end

		T.it("un dessin doré paie cinq fois plus ; avec le x7 de Radin, le plus grand des deux compte", function()
			local plain, dull, worth = finish(0.5, false)
			T.expectEqual(plain, worth * 2, "frais : double")
			T.expectEqual(dull.gold, nil)
			local rich, bright = finish(0.1, false)
			T.expectEqual(rich, worth * 10)
			T.expectEqual(bright.gold, true)
			local radin = finish(0.5, true)
			T.expectNear(radin, worth * 7, 2)
			local both, event = finish(0.1, true)
			T.expectEqual(both, worth * 10, "ni x35, ni x15")
			T.expectEqual(event.gold, true)
		end)

		T.it("beffroi : les chances écrites sont celles du tirage, et font toujours 100 %", function()
			local kit = setup()
			local Rarity = kit.loader:require("src/shared/Rarity")
			local shown = {}
			for floors = 0, 2 do
				kit.player.city.bell.floors = floors
				local neon = kit.City.bonus(kit.player.city, "neon")
				local total = 0
				for rank = 1, 4 do
					total += Rarity.oddsOf(rank, neon)
				end
				T.expectNear(total, 1)
				table.insert(shown, Rarity.chanceOf(4, neon))
				-- Juste sous la limite, un néon ; juste au-dessus, non
				for side, rarity in { [1] = "neon", [-1] = "aquarelle" } do
					local collection = kit.Collection.new()
					local draws = { 1 - Rarity.oddsOf(4, neon) + side * 1e-6, 0 }
					local result = kit.Collection.open(collection, function()
						return table.remove(draws, 1) :: number
					end, nil, { deep = true }, neon)
					T.expectEqual(result.rarity, rarity, `{floors} étages`)
				end
			end
			T.expectEqual(table.concat(shown, " "), "1% 1.5% 2%")
		end)
	end)

	T.describe("La sauvegarde de la cité", function()
		-- Cette méthode permet de relire une sauvegarde dans une partie neuve ; renvoie le joueur, ce qui a été lu et les corrections.
		local function load(kit, raw)
			local progress, data, repairs = kit.SaveFormat.read(raw)
			local sim = kit.loader:require("src/server/Sim").new(function()
				return 0.5
			end)
			local player = sim:addPlayer(1)
			kit.SaveFormat.restore(sim, player, progress)
			return player, data, repairs :: { string }
		end

		T.it(
			"parti en plein versement, il retrouve l'étage commencé, ses étages finis et ce qu'ils donnent",
			function()
				local kit = setup()
				local player = kit.player
				player.city.mill.floors, player.city.castle.floors = 1, 2
				kit.Rules.sync(player)
				atMill(player)
				paint(kit, player, 3, -1, 0)
				local spent, ink = player.city.mill.spent, player.wallet.Ink
				T.expect(spent > 0)
				local raw = kit.SaveFormat.write({ version = 4, scenery = {} }, player)
				kit.sim:removePlayer(1)
				local back, _, repairs = load(kit, raw)
				T.expectEqual(#repairs, 0, table.concat(repairs, ", "))
				T.expectEqual(back.city.mill.floors, 1)
				T.expectEqual(back.city.mill.spent, spent)
				T.expectEqual(back.city.castle.floors, 2)
				T.expectEqual(back.wallet.Ink, ink)
				T.expectNear(kit.Wallet.sellBonus(back.wallet), 0.1)
				T.expectNear(back.scribbles[1].power, 1.15)
			end
		)

		T.it(
			"une ancienne sauvegarde : une cité blanche, rien de perdu, rien d'écrit tant qu'il n'y touche pas",
			function()
				local kit = setup()
				local player, data, repairs =
					load(kit, { version = 4, coins = 500, potTier = 7, zones = { hill = true } })
				T.expectEqual(#repairs, 0)
				T.expectEqual(player.wallet.Coins, 500)
				for id, building in player.city do
					T.expectEqual(building.floors + building.spent, 0, id)
				end
				local saved = kit.SaveFormat.write(data, player)
				T.expectEqual(next(saved.city), nil)
				T.expectEqual(saved.version, 4)
			end
		)

		T.it(
			"ce que cette version ne connaît pas reste, une valeur abîmée se corrige, un prix qui baisse finit l'étage",
			function()
				local kit = setup()
				local player, data, repairs = load(kit, {
					version = 4,
					city = {
						harbor = { floors = 3, spent = 7 },
						mill = { floors = 9, spent = 12 },
						light = { floors = 0, spent = 60000 },
						bell = { floors = -2, spent = "x" },
						castle = 5,
					},
				})
				T.expectEqual(player.city.mill.floors, 2)
				T.expectEqual(player.city.light.floors, 1, "il avait déjà versé plus que le prix")
				T.expectEqual(player.city.light.spent, 0)
				T.expectEqual(player.city.bell.floors, 0)
				for _, name in { "city.bell.floors", "city.bell.spent", "city.castle" } do
					T.expect(table.find(repairs, name), name)
				end
				local saved = kit.SaveFormat.write(data, player)
				T.expectEqual(saved.city.harbor.floors, 3)
				T.expectEqual(saved.city.mill.floors, 9)
				T.expectEqual(saved.city.light.floors, 1)
			end
		)
	end)

	T.describe("La tournée", function()
		T.it(
			"avec des pots de 18 000, le premier étage du moulin prend deux voyages, sans un pas sur la route",
			function()
				local log = Tour.play({ order = { "mill" }, sells = 0, minutes = 20, pot = 7, ["until"] = true })
				T.expectEqual(#log.tour.floors, 1)
				T.expectEqual(log.tour.floors[1].trips, 2)
				T.expectEqual(log.player.paving.laid, 0)
			end
		)

		T.it("vendre une fois sur deux, phare, château et beffroi compris : personne ne reste coincé", function()
			local order = { "light", "castle", "mill" }
			local log = Tour.play({ order = order, sells = 0.5, minutes = 60, ["until"] = true })
			T.expectEqual(#log.tour.floors, 3)
			T.expect(log.tour.sales >= 1 and log.player.wallet.Coins > 0)
			T.expect(log.player.paving.lost < 5000, `{log.player.paving.lost} encre renversée`)
		end)

		T.it("partie entière : le haricot, le moulin, Loopy, puis des achats en ville entre deux tournées", function()
			local own = Deep.city()
			-- La même histoire en petit : la porte à un gribouillis, des étages à la portée d'un débutant
			own:require("src/shared/Zones").BY_ID.sky.need = 1
			for _, building in own:require("src/shared/Balance").city.buildings do
				for _, floor in building.floors do
					floor.ink = 150
				end
			end
			local log = Bot.play(own, 25, {
				hesitation = 1,
				lost = 0.3,
				collect = true,
				climbs = { make = Tour.new, order = { "mill", "castle", "light" }, sells = 0.5 },
			})
			local at = {}
			for _, floor in log.city do
				at[`{floor.id}{floor.floor}`] = floor.at
			end
			T.expect(at.bean3 and at.mill1 and at.castle1 and at.light1, "un étage manque")
			T.expect(at.bean3 < at.mill1, "monté avant la fin du haricot")
			T.expect(log.player.quests.done.loopyMill, "Loopy n'a pas été payée de sa quête")
			local isBack = false
			for _, item in log.purchases do
				isBack = isBack or item.at > at.mill1
			end
			T.expect(isBack, "jamais redescendu acheter")
		end)

		T.it("redescendu en ville, il rend toute quête finie, et n'en accepte aucune", function()
			local own = Deep.city()
			own:require("src/shared/Zones").BY_ID.sky.need = 1
			for _, building in own:require("src/shared/Balance").city.buildings do
				for _, floor in building.floors do
					floor.ink = 150
				end
			end
			local Quests = own:require("src/server/Quests")
			local isSet = false
			local log = Bot.play(own, 25, {
				hesitation = 1,
				lost = 0.3,
				collect = true,
				climbs = { make = Tour.new, order = { "mill", "castle", "light" }, sells = 0.5 },
				onStep = function(_, player)
					if isSet or player.city.mill.floors < 1 then
						return
					end
					-- Là-haut : Sket n'a qu'une quête à proposer, Pigeon en a une à se faire rendre, puis une autre à proposer
					isSet = true
					local state = player.quests
					table.clear(state.active)
					state.done.sketRamp, state.done.pigeonThree, state.done.pigeonGum = nil, nil, nil
					state.active.pigeonThree = { quest = Quests.find(state, "pigeonThree"), count = 3, isReady = true }
					player.pagesTurned = math.max(player.pagesTurned, 1)
				end,
			})
			local state = log.player.quests
			T.expect(isSet and state.done.pigeonThree, "la quête finie n'est pas rendue")
			for _, id in { "sketRamp", "pigeonGum" } do
				T.expect(not state.active[id] and not state.done[id], `{id} : acceptée en ville`)
			end
		end)

		T.it(
			"une course part de l'arrivée ou de la même île : jamais du phare ni de la cour, dans le vide",
			function()
				local own = Deep.city()
				local place = own:require("src/shared/Sky")
				local sim = own:require("src/server/Sim").new(function()
					return 0.5
				end)
				local player = sim:addPlayer(1)
				player.welcome, player.zones.sky = nil, true
				own:require("src/server/City").complete(player, "bean")
				local steps = 0
				local tour = Tour.new({
					loader = own,
					sim = sim,
					player = player,
					step = function()
						steps += 1
						return false, 0, 1
					end,
					order = { "castle" },
					reads = 4,
					errands = {
						wantsTown = function()
							return false
						end,
						nextCloud = function()
							return if player.city.castle.floors >= 3 then "pot" else nil, { shop = "cloud" }
						end,
					},
				})
				-- Cette méthode permet de le poser quelque part, pots vides, et de savoir s'il part en course.
				local function goes(x: number, z: number, castle: number): boolean
					player.x, player.z, steps = x, z, 0
					player.city.castle.floors = castle
					tour:arrive()
					local isBusy = tour:run()
					T.expectEqual(steps > 0, isBusy, `({x}, {z}) : il marche sans être occupé, ou l'inverse`)
					return isBusy
				end
				local light, bell = place.SITES.light, place.SITES.bell
				T.expect(not goes(light.x, light.z + 10, 3), "du phare")
				T.expect(not goes(bell.x, bell.z + 10, 3), "du beffroi")
				-- Aucun étage : Loopy est encore à l'arrivée, de l'autre côté du vide
				T.expect(not goes(0, -760, 0), "de la cour vers l'arrivée")
				T.expect(goes(0, -760, 3), "de la cour, Loopy est dans son hangar")
				T.expect(goes(place.START.x + 40, place.START.z, 3), "de l'arrivée, par l'avion")
			end
		)

		-- Tout au maximum, queue du Fossil Shop comprise (+ 12 %), contre rien
		local ALL = { mill = 2, light = 2, bell = 2, castle = 6 }
		-- Douze parties : d'une à l'autre, le revenu varie de 5 % ; sur quatre, le hasard passait le plafond à lui seul
		local cases = {}
		for seed = 1, 12 do
			table.insert(cases, { seed = seed, isAll = true })
			table.insert(cases, { seed = seed, isAll = false })
		end
		T.itSplit("tout au maximum, le revenu ne dépasse pas x1,5", cases, function(case)
			local _, pay = Tour.play({
				order = {},
				sells = 1,
				minutes = 15,
				seed = case.seed,
				city = if case.isAll then ALL else nil,
				tail = if case.isAll then 1 else 0,
			})
			return { isAll = case.isAll, pay = pay }
		end, function(results)
			local sums = { [true] = 0, [false] = 0 }
			for _, result in results do
				sums[result.isAll] += result.pay
			end
			local more = sums[true] / sums[false]
			T.expect(more <= 1.5 and more >= 1.3, string.format("x%.2f", more))
		end)
	end)
end
