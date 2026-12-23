-- Les quatre grands décors : ce que chacun rend une fois colorié, tout ce qui le refuse avant, et leur place sur la carte.
return function(T, Loader)
	local loader = Loader.new()
	local Balance = loader:require("src/shared/Balance")
	local Boost = loader:require("src/shared/Boost")
	local Fields = loader:require("src/shared/Fields")
	local Layout = loader:require("src/shared/Layout")
	local Brush = loader:require("src/server/Brush")
	local Page = loader:require("src/server/Page")
	local Perks = loader:require("src/server/Perks")
	local Scenery = loader:require("src/server/Scenery")
	local SaveFormat = loader:require("src/server/SaveFormat")
	local Sim = loader:require("src/server/Sim")

	local STEP = 1 / 30
	local NEW = { "truck", "hoop", "speakers", "tower" }
	local perks = Balance.perks

	-- Cette méthode permet de trouver un décor et son état par son nom.
	local function spotOf(id: string)
		return Layout.SCENERY[Layout.SCENERY_INDEX[id]]
	end

	-- Cette méthode permet de préparer une partie, page tracée, sans gribouillis, avec les décors `colored` déjà coloriés.
	local function setup(colored: { string }?)
		local seed = 11
		local sim = Sim.new(function()
			seed = (seed * 1103515245 + 12345) % 2147483648
			return seed / 2147483648
		end)
		local player = sim:addPlayer(1)
		player.welcome = nil
		player.scribbles = {}
		player.wallet.PotTier = #Balance.pots
		for _, id in colored or {} do
			player.scenery[Layout.SCENERY_INDEX[id]].fill = 1
		end
		for _ = 1, 90 do
			sim:step(STEP)
		end
		sim:drainEvents()
		return sim, player
	end

	-- Cette méthode permet d'avancer la partie et de relever les événements d'un type.
	local function run(sim, seconds: number, kind: string)
		local found = {}
		for _ = 1, math.round(seconds / STEP) do
			sim:step(STEP)
			for _, event in sim:drainEvents() do
				if event.type == kind then
					table.insert(found, event)
				end
			end
		end
		return found
	end

	-- Cette méthode permet de finir le grand dessin : la page se tourne.
	local function finishBig(sim, player)
		for index = Page.SLOTS + 1, Page.FIRST_DOODLE - 1 do
			sim:paint(player, index, 1e6, "brush")
		end
	end

	T.describe("Mur d'enceintes", function()
		-- Il est à la fête : tout près de lui, et à l'autre bout du chapiteau
		local near, far = { x = 356, z = 30 }, { x = 285, z = -30 }
		local TENT = Fields.find("bigtop")

		T.it("presse qui peint près de lui, pas à l'autre bout de la page", function()
			local _, player = setup({ "speakers" })
			T.expectEqual(Perks.paintPace(player, near.x, near.z), perks.speakers.pace)
			T.expectEqual(Perks.paintPace(player, far.x, far.z), 1)
		end)

		T.it("rien tant qu'il n'est pas fini, même à une goutte près", function()
			local _, player = setup()
			player.scenery[Layout.SCENERY_INDEX.speakers].fill = 0.99
			T.expectEqual(Perks.paintPace(player, near.x, near.z), 1)
		end)

		T.it("couvre une part de la page qui laisse le choix : entre un cinquième et la moitié", function()
			local _, player = setup({ "speakers" })
			local loud, total = 0, 0
			for x = TENT.x - TENT.halfX, TENT.x + TENT.halfX, 2 do
				for z = TENT.z - TENT.halfZ, TENT.z + TENT.halfZ, 2 do
					total += 1
					loud += if Perks.paintPace(player, x, z) > 1 then 1 else 0
				end
			end
			T.expect(loud / total > 0.2 and loud / total < 0.5, `{loud / total * 100} % de la page`)
		end)

		T.it("un gribouillis finit son dessin plus tôt à côté du mur", function()
			-- Cette méthode permet de mesurer le temps que met Blot, seul, à finir un même dessin.
			local function time(isColored: boolean): number
				local sim, player = setup(if isColored then { "speakers" } else nil)
				player.zones.fair = true
				player.x, player.z = near.x, near.z + 6
				sim:step(STEP)
				T.expectEqual(player.page.field, TENT)
				player.scribbles = {}
				sim:syncTroop(player)
				run(sim, 3, "pop")
				local item = player.page.items[1]
				item.x, item.z, item.work = near.x, near.z, 60
				for _, other in player.page.items do
					if other ~= item then
						other.state = "gone"
					end
				end
				local start = sim.now
				while item.state == "alive" and sim.now - start < 90 do
					sim:step(STEP)
				end
				return sim.now - start
			end
			local quiet, loud = time(false), time(true)
			T.expect(quiet < 90, "le dessin doit se finir")
			T.expect(loud < quiet * 0.55, `{loud} s contre {quiet} s`)
		end)
	end)

	T.describe("Camion à pizzas", function()
		local truck = spotOf("truck")

		T.it("sert une part dès qu'il est fini, puis une par page tournée, sans dépasser son comptoir", function()
			local sim, player = setup()
			player.wallet.Ink = Balance.scenery.truck.ink
			player.x, player.z = truck.x, truck.z + truck.radius + Balance.stroke.offset + 2
			for _ = 1, Balance.sceneryStrokes do
				player.nextStrokeAt = 0
				sim:stroke(1, player.x, player.z, 0, -1)
			end
			T.expectEqual(player.wallet.Ink, 0, "le prix exact")
			T.expectEqual(player.slices, 1)
			-- Elle attend sur le comptoir, le temps que le camion surgisse, puis elle est prise
			player.z = truck.z + 14
			T.expectEqual(#run(sim, perks.truck.first - 0.2, "beat"), 0)
			T.expectEqual(#run(sim, 0.4, "beat"), 1)
			player.x, player.z = 0, 0
			for _ = 1, 5 do
				Perks.onTurn(player)
			end
			T.expectEqual(player.slices, perks.truck.most)
		end)

		T.it("une page tournée en sert une ; pas de part tant qu'il est au trait", function()
			for _, isColored in { true, false } do
				local sim, player = setup(if isColored then { "truck" } else nil)
				finishBig(sim, player)
				T.expectEqual(player.pagesTurned, 1)
				T.expectEqual(player.slices, if isColored then 1 else 0)
			end
		end)

		T.it("passer à côté donne à la troupe l'effet d'autant de boombox, une seule fois", function()
			local sim, player = setup({ "truck" })
			player.slices = 2
			player.x, player.z = truck.x, truck.z + 14
			local beats = run(sim, 0.5, "beat")
			T.expectEqual(#beats, 1)
			T.expectEqual(beats[1].source, "truck")
			T.expectEqual(player.slices, 0)
			T.expectEqual(player.beatStacks, 2)
			T.expectEqual(sim:troopPace(player), 1 + 2 * Balance.beat.speedPerStack)
			run(sim, Balance.beat.seconds + 0.1, "beat")
			T.expectEqual(player.beatStacks, 0)
		end)

		T.it("pendant le calme, ou à x3 déjà : les parts attendent au comptoir", function()
			local sim, player = setup({ "truck" })
			sim:addBeat(player, 0, 0, 3)
			sim:drainEvents()
			player.slices = 1
			player.x, player.z = truck.x, truck.z + 14
			T.expectEqual(#run(sim, 1, "beat"), 0, "déjà au plus vite")
			T.expectEqual(#run(sim, Balance.beat.seconds, "beat"), 0, "puis au calme")
			T.expectEqual(player.slices, 1)
			T.expectEqual(#run(sim, Balance.beat.rest[3], "beat"), 1)
			T.expectEqual(player.slices, 0)
		end)

		T.it("camion fini pendant le calme : sa première part attend que la troupe ait soufflé", function()
			local sim, player = setup({ "truck" })
			sim:addBeat(player, 0, 0, 1)
			run(sim, Balance.beat.seconds + 0.1, "beat")
			Perks.onFinish(sim, player, "truck")
			player.x, player.z = truck.x, truck.z + 14
			T.expectEqual(#run(sim, Balance.beat.rest[1] - 1, "beat"), 0)
			T.expectEqual(player.slices, 1, "on la voit au comptoir")
			T.expectEqual(#run(sim, 1.5, "beat"), 1)
		end)

		T.it("refuse de loin, ou un comptoir vide", function()
			local sim, player = setup({ "truck" })
			player.slices = 1
			player.x, player.z = 0, 0
			T.expectEqual(#run(sim, 0.3, "beat"), 0)
			T.expectEqual(player.slices, 1, "elle attend")
			player.slices = 0
			player.x, player.z = truck.x, truck.z + 14
			T.expectEqual(#run(sim, 0.3, "beat"), 0)
		end)

		T.it("ne se déclenche ni depuis la page, ni depuis la cuve ou une boutique", function()
			local reach = perks.truck.radius
			T.expect(truck.z - reach > Layout.PAGE.halfZ, "depuis la page")
			for name, shop in Layout.SHOPS do
				local gap = math.sqrt((shop.counter.x - truck.x) ^ 2 + (shop.counter.z - truck.z) ^ 2)
				T.expect(gap > reach + 5, name)
			end
			for index, shop in Layout.WORKSHOPS do
				local gap = math.sqrt((shop.x - truck.x) ^ 2 + (shop.z - truck.z) ^ 2)
				T.expect(gap > reach + shop.radius, `depuis l'atelier {index}`)
			end
		end)
	end)

	T.describe("Château d'eau", function()
		T.it("arrose chaque nouvelle page près du joueur, et ces gouttes peignent", function()
			local sim, player = setup({ "tower" })
			player.x, player.z = 20, 10
			finishBig(sim, player)
			sim:drainEvents()
			local rains = run(sim, 4, "rain")
			T.expectEqual(#rains, 1)
			T.expectEqual(rains[1].source, "tower")
			T.expectEqual(rains[1].x, 20)
			T.expectEqual(rains[1].z, 10)
			-- D'autres peuvent tomber : la troupe n'est pas là, mais ses gouttes finissent parfois une bombe
			local others = run(sim, 5, "rain")
			local wet = player.stats.ink.rain
			for _, item in player.page.items do
				wet += item.by.rain or 0
			end
			T.expect(wet > 0, "aucune goutte n'a peint")
			T.expect(#player.rains <= #others, "elle s'arrête")
		end)

		T.it("pour un joueur à l'atelier, elle tombe sur la page, au plus près de lui", function()
			local sim, player = setup({ "tower" })
			player.x, player.z = Layout.WORKSHOPS[4].x, Layout.WORKSHOPS[4].z
			finishBig(sim, player)
			sim:drainEvents()
			local rain = run(sim, 4, "rain")[1]
			T.expect(Layout.onPage(rain.x, rain.z, -5), `{rain.x}, {rain.z}`)
		end)

		T.it("sa première averse et les suivantes ne touchent ni boombox ni bombe", function()
			local sim, player = setup({ "tower" })
			Perks.onFinish(sim, player, "tower")
			for index = 1, player.page.slots do
				local item = player.page.items[index]
				item.kind = if item.class == "medium" then "boombox" else "spray"
				sim:paint(player, index, 1, "brush")
			end
			run(sim, perks.tower.first + Balance.rain.seconds + 1, "rain")
			for index = 1, player.page.slots do
				T.expectEqual(player.page.items[index].by.rain, 0)
			end
			T.expectEqual(#player.rains, 0)
		end)

		T.it("page tournée par la troupe seule : l'averse attend que le joueur peigne, une fois", function()
			local sim, player = setup({ "tower" })
			for index = Page.SLOTS + 1, Page.FIRST_DOODLE - 1 do
				sim:paint(player, index, 1e6, "scribble")
			end
			T.expectEqual(#run(sim, 30, "rain"), 0, "il n'a rien peint")
			sim:paint(player, 1, 1, "brush")
			T.expectEqual(#run(sim, 1, "rain"), 1)
			sim:paint(player, 2, 1, "brush")
			T.expectEqual(#run(sim, 1, "rain"), 0, "une seule par page")
		end)

		T.it("rien tant qu'il est au trait", function()
			local sim, player = setup()
			finishBig(sim, player)
			sim:drainEvents()
			T.expectEqual(#run(sim, 4, "rain"), 0)
		end)

		T.it("à peine fini, il arrose la page à ses pieds, même pour qui venait du parc", function()
			local sim, player = setup()
			local tower, skatepark = spotOf("tower"), Fields.find("skatepark")
			player.wallet.Ink = Balance.scenery.tower.ink
			T.expect(player.page.field ~= skatepark, "il vient d'une autre page")
			player.x, player.z = tower.x, tower.z - tower.radius - Balance.stroke.offset - 2
			local order = {}
			for _ = 1, Balance.sceneryStrokes do
				player.nextStrokeAt = 0
				sim:stroke(1, player.x, player.z, 0, 1)
			end
			for _, event in sim:drainEvents() do
				if event.type == "field" or event.type == "rain" then
					table.insert(order, event)
				end
			end
			T.expectEqual(#order, 2)
			T.expectEqual(order[1].type, "field", "la page d'abord : le client y joue la pluie")
			T.expectEqual(order[2].source, "tower")
			T.expectEqual(order[2].delay, perks.tower.first)
			T.expectEqual(player.page.field, skatepark)
			T.expect(Fields.covers(skatepark, order[2].x, order[2].z, -5), `{order[2].x}, {order[2].z}`)
			player.scribbles = {}
			run(sim, perks.tower.first + Balance.rain.seconds + 1, "pop")
			local wet = player.stats.ink.rain
			for _, item in player.page.items do
				wet += item.by.rain or 0
			end
			T.expect(wet > 0, "aucune goutte n'a peint")
		end)
	end)

	T.describe("Panier", function()
		local hoop = spotOf("hoop")
		local mouthX, mouthZ = Boost.origin(hoop)

		-- Cette méthode permet de marcher vers la gueule depuis un point, et de compter les sauts annoncés.
		local function enter(sim, player, fromX: number, fromZ: number)
			player.x, player.z = fromX, fromZ
			sim:step(STEP)
			sim:drainEvents()
			local boosts = {}
			for step = 1, 60 do
				player.x = fromX + (mouthX - fromX) * step / 60
				player.z = fromZ + (mouthZ - fromZ) * step / 60
				for _, event in run(sim, STEP, "boost") do
					table.insert(boosts, event)
				end
			end
			return boosts
		end

		T.it("recrache une fois qui entre dans sa gueule, d'où qu'il vienne", function()
			for _, offset in { { 14, 0 }, { 0, 14 }, { -14, 0 }, { 0, -14 } } do
				local sim, player = setup({ "hoop" })
				local boosts = enter(sim, player, mouthX + offset[1], mouthZ + offset[2])
				T.expectEqual(#boosts, 1)
				T.expectEqual(boosts[1].index, Layout.SCENERY_INDEX.hoop)
			end
		end)

		T.it("rien au trait, ni en passant à côté, ni en se téléportant dedans", function()
			local sim, player = setup()
			T.expectEqual(#enter(sim, player, mouthX + 14, mouthZ), 0)
			local reach = Balance.boost.mouth.radius * hoop.scale + 1
			T.expectEqual(Boost.enters(hoop, mouthX - 4, mouthZ + reach, mouthX + 4, mouthZ + reach), nil, "à côté")
			T.expectEqual(Boost.enters(hoop, 0, 0, mouthX, mouthZ), nil, "téléporté")
		end)

		T.it("envoie le joueur sur la page", function()
			local launch = Boost.launch(hoop, 1)
			T.expect(Layout.onPage(launch.landX, launch.landZ, -4), `{launch.landX}, {launch.landZ}`)
		end)
	end)

	T.describe("Grands décors : prix, place et sauvegarde", function()
		T.it("de plus en plus chers, après le bus", function()
			local last = Balance.scenery.bus.ink
			for _, id in NEW do
				local price = Balance.scenery[id].ink
				T.expect(price > last, id)
				last = price
			end
		end)

		T.it("aucun ne boit l'encre de qui peint sur la page, verse ou achète", function()
			local reach, offset = Balance.sceneryReach, Balance.stroke.offset
			for _, id in NEW do
				for x = -Layout.PAGE.halfX, Layout.PAGE.halfX, 2 do
					for z = -Layout.PAGE.halfZ, Layout.PAGE.halfZ, 2 do
						T.expect(Layout.sceneryAt(x, z, reach) ~= Layout.SCENERY_INDEX[id], `{id} depuis {x}, {z}`)
					end
				end
				local stops = table.clone(Layout.WORKSHOPS)
				for _, shop in Layout.SHOPS do
					table.insert(stops, shop.counter)
				end
				for _, stop in stops do
					-- `extra` : la pointe du pinceau, et un pas de côté
					T.expect(Layout.sceneryAt(stop.x, stop.z, reach, offset + 4) ~= Layout.SCENERY_INDEX[id], id)
				end
			end
		end)

		T.it("chacun a sa place, et ne gêne ni un autre décor, ni une chute de rampe", function()
			for a, one in Layout.SCENERY do
				for b = a + 1, #Layout.SCENERY do
					local other = Layout.SCENERY[b]
					local gap = math.sqrt((one.x - other.x) ^ 2 + (one.z - other.z) ^ 2)
					T.expect(gap > one.radius + other.radius, `{one.id} et {other.id} : {gap}`)
				end
				if one.kind == "ramp" then
					for _, side in { -1, 1 } do
						local launch = Boost.launch(one, side)
						for _, id in NEW do
							local spot = spotOf(id)
							local gap = math.sqrt((launch.landX - spot.x) ^ 2 + (launch.landZ - spot.z) ^ 2)
							T.expect(gap > spot.radius + 2, `{one.id} tombe sur {id}`)
						end
					end
				end
			end
		end)

		T.it("les petits décors laissent libres les pages, la rivière, les ateliers et le distributeur", function()
			for _, prop in Layout.PROPS do
				local name = `{prop.image} en {prop.x}, {prop.z}`
				T.expect(not Fields.onAny(prop.x, prop.z, 2), name)
				T.expect(math.abs(prop.z - Layout.RIVER.z) > Layout.RIVER.halfWidth + 3, name)
				for _, shop in Layout.WORKSHOPS do
					T.expect(not Layout.inside({ x = shop.x, z = shop.z, radius = 14 }, prop.x, prop.z), name)
				end
				local machine = Layout.DISPENSER
				T.expect(not Layout.inside({ x = machine.x, z = machine.z, radius = 14 }, prop.x, prop.z), name)
			end
		end)

		T.it("un décor à moitié payé garde son encre, un comptoir plein garde ses parts", function()
			local _, before = setup({ "truck" })
			before.slices = 3
			before.wallet.Ink = 500
			local index = Layout.SCENERY_INDEX.tower
			for _ = 1, 3 do
				Scenery.paint(before.scenery, index, before.wallet, 0)
			end
			T.expectEqual(Scenery.paint(before.scenery, index, before.wallet, 0), "dry")
			T.expectEqual(before.scenery[index].spent, 500)
			local progress, _, repairs = SaveFormat.read(SaveFormat.write({ scenery = {} }, before))
			T.expectEqual(#repairs, 0)
			local sim, after = setup()
			SaveFormat.restore(sim, after, progress)
			T.expectEqual(after.scenery[index].spent, 500)
			T.expectEqual(after.scenery[index].fill, 500 / Balance.scenery.tower.ink)
			T.expectEqual(after.scenery[Layout.SCENERY_INDEX.truck].fill, 1)
			T.expectEqual(after.slices, 3)
		end)

		T.it("une sauvegarde d'avant eux se relit sans rien corriger, tout au trait", function()
			local old = {
				version = 1,
				coins = 900,
				ink = 40,
				pagesTurned = 5,
				potTier = 3,
				scenery = { bus = { spent = 600, fill = 1 }, ramp3 = { spent = 120, fill = 0.4 } },
			}
			local progress, data, repairs = SaveFormat.read(old)
			T.expectEqual(#repairs, 0)
			T.expectEqual(progress.slices, 0)
			local sim, player = setup()
			SaveFormat.restore(sim, player, progress)
			for _, id in NEW do
				T.expectEqual(player.scenery[Layout.SCENERY_INDEX[id]].fill, 0, id)
			end
			local saved = SaveFormat.write(data, player)
			T.expectEqual(saved.scenery.ramp3.spent, 120)
			T.expectEqual(saved.scenery.bus.fill, 1)
			T.expectEqual(saved.scenery.tower, nil, "rien d'inventé")
		end)

		T.it("des parts abîmées sont bornées", function()
			local progress, _, repairs = SaveFormat.read({ version = 1, slices = 99 })
			T.expectEqual(progress.slices, perks.truck.most)
			T.expect(table.find(repairs, "slices") ~= nil)
			T.expectEqual(SaveFormat.read({ version = 1, slices = "trois" }).slices, 0)
		end)
	end)

	T.describe("Atteindre un décor", function()
		T.it("chaque nouveau décor se peint depuis le pied de sa façade", function()
			for _, id in NEW do
				local spot = spotOf(id)
				local x, z = spot.x, spot.z + spot.radius + Balance.stroke.offset + 2
				local tipX, tipZ = Brush.tip(x, z, 0, -1)
				T.expectEqual(Layout.sceneryAt(tipX, tipZ, Balance.sceneryReach), Layout.SCENERY_INDEX[id], id)
			end
		end)
	end)
end
