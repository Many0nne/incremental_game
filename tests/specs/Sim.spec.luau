return function(T, Loader)
	local loader = Loader.new()
	local Balance = loader:require("src/shared/Balance")
	local Drawings = loader:require("src/shared/Drawings")
	local Fields = loader:require("src/shared/Fields")
	local Layout = loader:require("src/shared/Layout")
	local Brush = loader:require("src/server/Brush")
	local Page = loader:require("src/server/Page")
	local Scenery = loader:require("src/server/Scenery")
	local Sim = loader:require("src/server/Sim")

	local DOUBLE = Balance.page.freshMultiplier

	-- Cette méthode permet d'obtenir un hasard reproductible lorsqu'un test a besoin d'une vraie page.
	local function dice(seed: number)
		return function(): number
			seed = (seed * 1103515245 + 12345) % 2147483648
			return seed / 2147483648
		end
	end

	-- Cette méthode permet de préparer une partie à un joueur, page déjà dessinée, sans gribouillis (aucun ne prend
	-- d'initiative pendant le test), pots immenses.
	local function setup()
		local sim = Sim.new(dice(7))
		local player = sim:addPlayer(1)
		player.scribbles = {}
		for _ = 1, 90 do
			sim:step(1 / 30)
		end
		player.wallet.PotTier = #Balance.pots
		sim:drainEvents()
		return sim, player
	end

	-- Cette méthode permet de faire avancer la partie par petits pas lorsqu'un test attend un effet.
	local function run(sim, seconds: number)
		for _ = 1, math.round(seconds * 30) do
			sim:step(1 / 30)
		end
	end

	-- Cette méthode permet de trouver un dessin d'un genre (ou sans effet) lorsqu'un test veut le finir.
	local function find(player, kind: string?)
		for _, item in player.page.items do
			local drawing = Drawings.KINDS[item.kind]
			if drawing and (item.kind == kind or (not kind and not drawing.effect)) then
				return item
			end
		end
		error("dessin absent de la page : " .. tostring(kind))
	end

	-- Cette méthode permet de finir toutes les zones du grand dessin d'un coup.
	local function finishBig(sim, player)
		for index = Page.SLOTS + 1, Page.SLOTS + Drawings.BIG_ZONES do
			sim:paint(player, index, 1e6, "brush")
		end
	end

	T.describe("Peinture fraîche", function()
		T.it("fini par le pinceau, un dessin paie simple", function()
			local sim, player = setup()
			local item = find(player)
			T.expect(not sim:paint(player, item.index, 1, "brush"))
			T.expect(Page.isFresh(item, sim.now), "touché sans être fini : il brille")
			T.expect(sim:paint(player, item.index, item.work, "brush"))
			T.expectEqual(player.wallet.Ink, item.work * Balance.page.inkPerWork)
			T.expectEqual(player.stats.doubles, 0)
		end)

		T.it("fini par un gribouillis pendant qu'il brille, il paie double", function()
			local sim, player = setup()
			local item = find(player)
			sim:paint(player, item.index, 1, "brush")
			T.expect(sim:paint(player, item.index, item.work, "scribble"))
			T.expectEqual(player.wallet.Ink, item.work * Balance.page.inkPerWork * DOUBLE)
			T.expectEqual(player.stats.doubles, 1)
		end)

		T.it("sèche après freshSeconds : les couches restent, le double est perdu", function()
			local sim, player = setup()
			local item = find(player)
			sim:paint(player, item.index, 3, "brush")
			run(sim, Balance.page.freshSeconds + 0.1)
			T.expect(not Page.isFresh(item, sim.now))
			T.expectEqual(item.painted, 3)
			sim:paint(player, item.index, item.work, "scribble")
			T.expectEqual(player.wallet.Ink, item.work * Balance.page.inkPerWork)
		end)

		T.it("un gribouillis court finir le dessin frais et touche le double", function()
			local sim, player = setup()
			local item = find(player)
			player.x, player.z = item.x, item.z
			sim:syncTroop(player)
			sim:paint(player, item.index, item.work - 2, "brush")
			run(sim, 3)
			T.expect(player.stats.doubles >= 1, "le dessin doit être fini par la troupe")
		end)

		T.it("chaque joueur a sa propre page", function()
			local sim, player = setup()
			local friend = sim:addPlayer(2)
			sim:paint(player, 1, 1e6, "brush")
			T.expectEqual(friend.wallet.Ink, 0)
			T.expectEqual(friend.page.items[1].painted, 0)
		end)
	end)

	T.describe("Page", function()
		T.it("pose 15 à 25 dessins sur la page, sans qu'ils se recouvrent, quelle que soit la graine", function()
			local total = Page.SLOTS + 1
			T.expect(total >= 15 and total <= 25, `{total} dessins`)
			for seed = 1, 40 do
				local page = Page.new(dice(seed))
				for i = 1, Page.SLOTS do
					local a = page.items[i]
					T.expect(Layout.onPage(a.x, a.z, -5), `graine {seed} : dessin {i} hors de la page`)
					local gapX = math.abs(a.x - Layout.BIG.x) - Drawings.BIG_SIZE.x / 2
					local gapZ = math.abs(a.z - Layout.BIG.z) - Drawings.BIG_SIZE.z / 2
					T.expect(math.max(gapX, gapZ) > a.radius * 0.7, `graine {seed} : {i} mord sur le grand dessin`)
					for j = i + 1, Page.SLOTS do
						local b = page.items[j]
						local distance = math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
						T.expect(distance > a.radius + b.radius, `graine {seed} : {i} et {j} se touchent`)
					end
				end
			end
		end)

		T.it("garde toujours une boombox et une bombe de peinture à l'arrivée d'une page", function()
			for seed = 1, 20 do
				local page = Page.new(dice(seed))
				local seen = {}
				for _, item in page.items do
					seen[item.kind] = true
				end
				T.expect(seen.boombox and seen.spray, `graine {seed}`)
			end
		end)

		T.it("un dessin fini est redessiné par le crayon, différent et payable à nouveau", function()
			local sim, player = setup()
			local item = find(player)
			local before = item.kind
			sim:paint(player, item.index, 1e6, "brush")
			T.expect(not sim:paint(player, item.index, 1, "brush"), "rien à peindre avant le retour du crayon")
			run(sim, Balance.page.restSeconds + Balance.page.drawSeconds + 0.2)
			T.expectEqual(item.state, "alive")
			T.expectEqual(item.painted, 0)
			T.expect(item.kind ~= before, "le même dessin est revenu")
		end)

		T.it("le crayon redessine d'abord près du joueur", function()
			local sim, player = setup()
			local ends = { find(player), nil }
			for index = 1, Page.SLOTS do
				local item = player.page.items[index]
				if (item.x - ends[1].x) ^ 2 + (item.z - ends[1].z) ^ 2 > 60 ^ 2 then
					ends[2] = item
				end
			end
			player.x, player.z = ends[2].x, ends[2].z
			sim:paint(player, ends[1].index, 1e6, "rain")
			sim:paint(player, ends[2].index, 1e6, "rain")
			run(sim, Balance.page.restSeconds + 0.1)
			T.expectEqual(ends[2].state, "draw")
			T.expectEqual(ends[1].state, "rest")
		end)

		T.it("signale les dessins modifiés une seule fois", function()
			local sim, player = setup()
			player.page:drainChanges()
			sim:paint(player, 7, 1, "brush")
			local changes = player.page:drainChanges()
			T.expectEqual(#changes, 1)
			T.expectEqual(changes[1][1], 7)
			T.expectEqual(changes[1][9], true, "peinture fraîche")
			T.expectEqual(#player.page:drainChanges(), 0)
		end)
	end)

	T.describe("Page tournée", function()
		T.it("le grand dessin fini tourne la page, paie, et la suivante est plus riche", function()
			local sim, player = setup()
			local small = find(player)
			local oldWork = small.work
			sim:paint(player, small.index, 3, "brush")
			local zoneInk = Drawings.BIG_ZONES * Balance.page.work.zone * Balance.page.inkPerWork
			finishBig(sim, player)
			T.expectEqual(player.pagesTurned, 1)
			T.expectEqual(player.wallet.Ink, zoneInk + 3, "le travail en cours est rendu")
			T.expect(player.wallet.Coins > 0)
			T.expect(not sim:paint(player, small.index, 1, "brush"), "rien à peindre pendant que la feuille passe")
			run(sim, Balance.page.riseSeconds + Balance.page.turnSeconds + 0.1)
			T.expectEqual(player.page.number, 2)
			T.expect(Page.isAlive(player.page.items[Page.SLOTS + 1]), "le nouveau grand dessin attend déjà")
			T.expect(player.page.items[1].work >= oldWork * 0.5)
			T.expect(player.page:workOf("zone") > Balance.page.work.zone)
			run(sim, Balance.page.introSeconds + 0.3)
			for index = 1, Page.SLOTS do
				T.expectEqual(player.page.items[index].state, "alive", `dessin {index}`)
			end
		end)

		T.it("survit à une page tournée par la troupe ou par la pluie", function()
			for _, source in { "scribble", "rain" } do
				local sim, player = setup()
				player.wallet.Slots = 4
				sim:syncTroop(player)
				player.x, player.z = Layout.BIG.x, Layout.BIG.z
				for index = Page.SLOTS + 1, Page.SLOTS + Drawings.BIG_ZONES do
					local item = player.page.items[index]
					sim:paint(player, index, item.work - 1, "brush")
				end
				if source == "rain" then
					player.scribbles = {}
					table.insert(
						player.rains,
						{ x = Layout.BIG.x, z = Layout.BIG.z, untilAt = sim.now + 120, nextAt = sim.now }
					)
				end
				run(sim, 40)
				T.expect(player.pagesTurned >= 1, source)
			end
		end)
	end)

	T.describe("Récompenses en S", function()
		T.it("page tournée : 6 petits dessins de la page finie, en pièces", function()
			local sim, player = setup()
			player.page.number = 11
			local small = player.page:workOf("small")
			finishBig(sim, player)
			local coins = Balance.page.turnCoins * small * Balance.workshop.coinsPerInk * Balance.testCoinMultiplier
			T.expectEqual(player.wallet.Coins, coins)
		end)

		T.it("une goutte de pluie pèse 0,3 petit dessin de la page, en couches entières", function()
			local sim, player = setup()
			player.page.number = 20
			local item = find(player)
			item.work = 1000
			-- Seul ce dessin reste à peindre : la goutte tombe forcément dessus
			for _, other in player.page.items do
				if other ~= item then
					other.state = "rest"
					other.readyAt = math.huge
				end
			end
			table.insert(player.rains, { x = item.x, z = item.z, untilAt = sim.now + 0.01, nextAt = sim.now })
			sim:step(1 / 30)
			T.expectEqual(item.painted, math.round(Balance.rain.work * player.page:workOf("small")))
		end)
	end)

	T.describe("Effets des dessins", function()
		T.it(
			"boombox et bombe : l'effet ne part que si le joueur a touché le dessin ; sinon il paie, rien de plus",
			function()
				for _, kind in { "boombox", "spray" } do
					for _, source in { "scribble", "move", "rain" } do
						for _, isTouched in { true, false } do
							local sim, player = setup()
							local item = find(player, kind)
							if isTouched then
								sim:paint(player, item.index, 1, "brush")
							end
							local ink = player.wallet.Ink
							sim:drainEvents()
							sim:paint(player, item.index, 1e6, source)
							local pop = nil
							for _, event in sim:drainEvents() do
								pop = if event.type == "pop" then event else pop
							end
							local name = `{kind}, {source}, {isTouched}`
							T.expect(player.wallet.Ink > ink, name)
							T.expectEqual(player.beatStacks > 0 or #player.rains > 0, isTouched, name)
							T.expectEqual(pop.effect ~= nil, isTouched, name)
						end
					end
				end
			end
		)

		T.it(
			"boombox : celles de la fête ajoutent un cran, jamais une seconde ; puis le calme, sans boombox",
			function()
				local sim, player = setup()
				-- Cette méthode permet de compter les boombox à peindre, sur toutes les pages du joueur.
				local function boomboxes(): number
					local count = 0
					for _, page in player.pages do
						count += page:countKinds().boombox or 0
					end
					return count
				end
				for stacks = 1, 3 do
					T.expect(sim:addBeat(player, 0, 0, 1))
					T.expectEqual(player.beatStacks, stacks)
					run(sim, 4)
				end
				local half = find(player, "boombox")
				sim:paint(player, half.index, 5, "brush")
				run(sim, Balance.beat.seconds - 12 + 0.1)
				T.expectEqual(player.beatStacks, 0, "quinze secondes après la première, pas après la dernière")
				T.expectEqual(boomboxes(), 0, "elles partent avec la musique")
				T.expectEqual(half.painted, 5, "la peinture du joueur reste, sur un autre dessin")
				T.expect(not sim:addBeat(player, 0, 0, 1), "le calme")
				for _ = 1, Balance.beat.rest[3] - 1 do
					run(sim, 1)
					T.expectEqual(boomboxes(), 0)
					T.expectEqual(sim:troopPace(player), 1)
				end
				run(sim, 1.1)
				T.expect(sim:addBeat(player, 0, 0, 1), "une nouvelle fête")
			end
		)

		T.it("une averse au milieu de boombox et de bombes n'en touche aucune, même commencée", function()
			local sim, player = setup()
			for index = 1, 12 do
				local item = player.page.items[index]
				item.kind = if item.class == "medium" then "boombox" else "spray"
				sim:paint(player, index, 1, "brush")
			end
			local effects = {}
			for index = 1, player.page.slots do
				local item = player.page.items[index]
				if item.kind == "boombox" or item.kind == "spray" then
					table.insert(effects, item)
				end
			end
			sim:addRain(player, 0, 0, 0)
			sim:addRain(player, 20, 10, 0)
			run(sim, Balance.rain.seconds + 1)
			for _, item in effects do
				T.expectEqual(item.by.rain, 0, item.kind)
			end
			T.expectEqual(#player.rains, 0)
			local wet = player.stats.ink.rain
			for _, item in player.page.items do
				wet += item.by.rain
			end
			T.expect(wet > 0, "le reste est bien arrosé")
		end)

		T.it("boombox : accélère la troupe, se cumule jusqu'au plafond, puis s'arrête", function()
			local sim, player = setup()
			for _ = 1, Balance.beat.maxStacks + 2 do
				sim:trigger(player, { kind = "boombox", x = 0, z = 0 })
			end
			T.expectEqual(player.beatStacks, Balance.beat.maxStacks)
			T.expect(sim:troopPace(player) > 1)
			run(sim, Balance.beat.seconds + 0.1)
			T.expectEqual(sim:troopPace(player), 1)
		end)

		T.it("bombe de peinture : arrose les dessins autour d'elle, puis s'arrête", function()
			local sim, player = setup()
			local spray = find(player, "spray")
			sim:paint(player, spray.index, 1e6, "brush")
			local before, rain = player.stats.ink.rain, player.rains[1]
			run(sim, Balance.rain.seconds + 0.5)
			local wet = 0
			for _, item in player.page.items do
				wet += item.by.rain
			end
			T.expect(wet + player.stats.ink.rain - before > 0, "aucun dessin arrosé")
			-- Une bombe finie par cette pluie peut en avoir lancé une autre
			T.expect(rain ~= nil and not table.find(player.rains, rain), "la pluie ne s'arrête pas")
		end)
	end)

	T.describe("Pinceau", function()
		T.it("touche 1 dessin, puis 2 au plus, puis toute une bande devant le joueur", function()
			local _, player = setup()
			local item = find(player)
			local x, z = item.x, item.z + Balance.stroke.offset
			local one = Brush.targets(player.page, 1, x, z, 0, -1)
			T.expectEqual(#one, 1)
			T.expectEqual(one[1], item.index)
			T.expect(#Brush.targets(player.page, 2, x, z, 0, -1) <= 2)
			-- Au milieu du grand dessin, la bande couvre plusieurs zones
			local big = Layout.BIG
			local band = Brush.targets(player.page, 3, big.x, big.z + Balance.stroke.offset, 0, -1)
			T.expect(#band >= 3, `bande de {#band} dessins`)
		end)

		T.it("aucun pinceau ne finit un dessin neuf d'un seul coup, sinon la troupe n'a rien à finir", function()
			for _, brush in Balance.brushes do
				T.expect(brush.work < Balance.page.work.small, brush.name)
			end
		end)

		T.it("refuse une cadence trop rapide, une position lointaine et des valeurs invalides", function()
			local sim, player = setup()
			player.x, player.z = 0, 0
			T.expect(sim:stroke(1, 0, 0, 0, -1))
			T.expect(not sim:stroke(1, 0, 0, 0, -1), "deux coups dans le même instant")
			run(sim, Balance.stroke.interval)
			T.expect(not sim:stroke(1, 0, 40, 0, -1), "trop loin de sa position réelle")
			T.expect(not sim:stroke(1, 0 / 0, 0, 0, -1), "NaN")
			T.expect(not sim:stroke(1, 0, 0, 0, 0), "sans direction")
			T.expect(sim:stroke(1, player.x, player.z, 0, -1))
		end)

		T.it("ne dépasse pas la cadence prévue sur la durée, malgré la tolérance", function()
			local sim, player = setup()
			player.x, player.z = 0, 0
			local accepted = 0
			for _ = 1, 60 * 10 do
				sim:step(1 / 60)
				if sim:stroke(1, 0, 0, 0, -1) then
					accepted += 1
				end
			end
			T.expect(accepted <= 10 / Balance.stroke.interval + 2, `{accepted} coups en 10 s`)
		end)
	end)

	T.describe("Décor à colorier", function()
		-- Cette méthode permet de donner un coup de pinceau au pied d'un élément du décor.
		local function strokeAt(sim, player, index: number)
			local spot = Layout.SCENERY[index]
			player.x, player.z = spot.x, spot.z + spot.radius + Balance.stroke.offset
			sim:stroke(1, player.x, player.z, 0, -1)
			run(sim, Balance.stroke.interval + 0.05)
		end

		T.it("une rampe boit l'encre des pots, coûte son prix exact, puis reste colorié", function()
			local sim, player = setup()
			local cost = Balance.scenery[Layout.SCENERY[1].id].ink
			player.wallet.Ink = cost + 25
			for _ = 1, Balance.sceneryStrokes + 3 do
				strokeAt(sim, player, 1)
			end
			T.expectEqual(player.scenery[1].fill, 1)
			T.expectEqual(player.wallet.Ink, 25)
			finishBig(sim, player)
			run(sim, 10)
			T.expectEqual(player.scenery[1].fill, 1, "tourner la page n'efface pas le décor")
		end)

		T.it("pots vides : rien ne se passe, et ce qui est déjà versé reste", function()
			local _, player = setup()
			player.wallet.Ink = 7
			T.expectEqual(Scenery.paint(player.scenery, 2, player.wallet, 0), "paint")
			T.expectEqual(player.wallet.Ink, 0)
			local fill = player.scenery[2].fill
			T.expect(fill > 0)
			T.expectEqual(Scenery.paint(player.scenery, 2, player.wallet, 0), "dry")
			T.expectEqual(player.scenery[2].fill, fill)
		end)

		T.it("aucun élément du décor ne touche une page ni un atelier, et tous ont un prix", function()
			for _, spot in Layout.SCENERY do
				T.expect(Balance.scenery[spot.id] ~= nil, spot.id)
				T.expect(not Fields.onAny(spot.x, spot.z, spot.radius), spot.id)
				for _, shop in Layout.WORKSHOPS do
					local gap = math.sqrt((spot.x - shop.x) ^ 2 + (spot.z - shop.z) ^ 2)
					T.expect(gap > spot.radius + shop.radius, spot.id)
				end
			end
		end)
	end)

	T.describe("Atelier", function()
		T.it("vend seulement sur place, et le gribouillis acheté rejoint la troupe", function()
			local sim, player = setup()
			sim:syncTroop(player)
			player.wallet.Coins = Balance.slots.prices[2]
			local ok, reason = sim:buy(1, "scribble")
			T.expect(not ok)
			T.expectEqual(reason, "far")
			player.x, player.z = Layout.SHOPS.kiosk.counter.x, Layout.SHOPS.kiosk.counter.z
			T.expect(sim:buy(1, "scribble"))
			T.expectEqual(#player.scribbles, 2)
			T.expectEqual(player.wallet.Coins, 0)
		end)

		T.it("ne verse que devant la cuve", function()
			local sim, player = setup()
			player.wallet.Ink = 50
			run(sim, 1)
			T.expectEqual(player.wallet.Coins, 0)
			player.x, player.z = Layout.WORKSHOPS[player.workshop].x, Layout.WORKSHOPS[player.workshop].z
			run(sim, Balance.workshop.pourSeconds)
			T.expectEqual(player.wallet.Coins, 50 * Balance.workshop.coinsPerInk * Balance.testCoinMultiplier)
		end)

		T.it("un joueur immobile qui ne peint pas gagne, mais ne tourne pas la page", function()
			local sim, player = setup()
			-- Il a déjà peint une fois : avant ce premier geste, la troupe l'attend (voir Welcome.spec)
			player.welcome = nil
			sim:syncTroop(player)
			player.x, player.z = 0, 46
			run(sim, 90)
			T.expect(player.stats.pops > 0)
			T.expectEqual(player.pagesTurned, 0)
		end)
	end)
end
