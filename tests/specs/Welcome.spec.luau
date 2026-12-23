return function(T, Loader)
	local loader = Loader.new()
	local Balance = loader:require("src/shared/Balance")
	local Drawings = loader:require("src/shared/Drawings")
	local Layout = loader:require("src/shared/Layout")
	local Page = loader:require("src/server/Page")
	local Sim = loader:require("src/server/Sim")

	local SEEDS = 40
	local WALK_SPEED = 16

	-- Cette méthode permet d'obtenir un hasard reproductible.
	local function dice(seed: number)
		return function(): number
			seed = (seed * 1103515245 + 12345) % 2147483648
			return seed / 2147483648
		end
	end

	-- Cette méthode permet d'accueillir un nouveau joueur qui vient de voir la page.
	local function newcomer(seed: number)
		local sim = Sim.new(dice(seed))
		local player = sim:addPlayer(1)
		sim:arrive(1)
		return sim, player, player.page.items[Page.WELCOME_SLOT]
	end

	-- Cette méthode permet de jouer `seconds` secondes, pinceau allumé et face au nord, en marchant tout droit jusqu'au dessin si
	-- `walks` ; renvoie les événements avec leur instant.
	local function play(sim, player, seconds: number, walks: boolean)
		local log = {}
		for _ = 1, math.round(seconds * 30) do
			if walks then
				local goal = Layout.welcomeAt(player.workshop)
				player.z = math.max(player.z - WALK_SPEED / 30, goal.z + Balance.stroke.offset)
			end
			sim:stroke(1, player.x, player.z, 0, -1)
			sim:step(1 / 30)
			for _, event in sim:drainEvents() do
				event.at = sim.now
				table.insert(log, event)
			end
		end
		return log
	end

	T.describe("Accueil", function()
		T.it("le crayon trace d'abord un crâne droit devant, puis le reste de la page", function()
			local sim, _, skull = newcomer(1)
			T.expectEqual(skull.kind, "skull")
			local goal = Layout.welcomeAt(sim.players[1].workshop)
			T.expectEqual(skull.x, goal.x)
			T.expectEqual(skull.z, goal.z)
			local page = sim.players[1].page
			for index = 1, Page.SLOTS do
				T.expectEqual(page.items[index].state, if index == Page.WELCOME_SLOT then "draw" else "wait")
			end
			while sim.now < Balance.welcome.drawSeconds + 0.1 do
				sim:step(1 / 30)
			end
			T.expectEqual(skull.state, "alive")
			while sim.now < Balance.welcome.drawSeconds + Balance.page.introSeconds + 0.5 do
				sim:step(1 / 30)
			end
			for index = 1, Page.SLOTS do
				T.expectEqual(page.items[index].state, "alive", `dessin {index}`)
			end
		end)

		T.it("première page bien disposée malgré le crâne à sa place, quelle que soit la graine", function()
			for seed = 1, SEEDS do
				local _, player = newcomer(seed)
				local items = player.page.items
				T.expectEqual(#items, Page.SLOTS + Drawings.BIG_ZONES)
				for i = 1, Page.SLOTS do
					local a = items[i]
					T.expect(Layout.onPage(a.x, a.z, -5), `graine {seed} : {i} hors de la page`)
					for j = i + 1, Page.SLOTS do
						local b = items[j]
						local distance = math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
						T.expect(distance > a.radius + b.radius, `graine {seed} : {i} et {j} se touchent`)
					end
				end
			end
		end)

		T.it("marcher droit devant finit le crâne en moins de 10 s", function()
			local worst = 0
			for seed = 1, SEEDS do
				local sim, player = newcomer(seed)
				local first
				for _, event in play(sim, player, 10, true) do
					first = first or (event.type == "pop" and event) or nil
				end
				T.expect(first ~= nil, `graine {seed} : rien de fini`)
				T.expectEqual(first.index, Page.WELCOME_SLOT, `graine {seed}`)
				worst = math.max(worst, first.at)
				T.expectEqual(player.welcome, nil)
			end
			print(string.format("  premier dessin fini en %.1f s au plus sur %d pages", worst, SEEDS))
			T.expect(worst < 10, `{worst} s`)
		end)

		T.it(
			"immobile, pinceau allumé : rien ne se peint tout seul, et trois aides arrivent à 5, 10 et 15 s",
			function()
				for seed = 1, SEEDS do
					local sim, player, skull = newcomer(seed)
					local help = {}
					for _, event in play(sim, player, 25, false) do
						T.expect(event.type ~= "pop", `graine {seed} : un dessin fini sans lui`)
						if event.type == "help" then
							table.insert(help, event)
						end
					end
					T.expectEqual(#help, 3)
					for step, after in Balance.welcome.helpAt do
						T.expectEqual(help[step].step, step)
						T.expectEqual(help[step].index, Page.WELCOME_SLOT)
						T.expectNear(help[step].at, after, 0.05)
					end
					T.expect(player.welcome ~= nil and skull.painted == 0, `graine {seed}`)
				end
			end
		)

		T.it("à 10 s, Blot va montrer le dessin sans le peindre ; au premier coup de pinceau il s'y met", function()
			local sim, player, skull = newcomer(3)
			play(sim, player, 9, false)
			local blot = player.scribbles[1]
			T.expectEqual(blot.mode, "follow")
			play(sim, player, 4, false)
			T.expectEqual(blot.mode, "point")
			T.expect(math.sqrt((blot.x - skull.x) ^ 2 + (blot.z - skull.z) ^ 2) <= skull.radius, "à côté du dessin")
			player.x, player.z = skull.x, skull.z + Balance.stroke.offset
			sim:paint(player, Page.WELCOME_SLOT, 2, "brush")
			for _ = 1, 30 * 5 do
				sim:step(1 / 30)
			end
			T.expect(player.stats.doubles >= 1, "Blot a fini le dessin frais")
		end)

		T.it("peindre un autre dessin suffit : plus aucune aide", function()
			local sim, player = newcomer(4)
			play(sim, player, 3, false)
			sim:paint(player, 1, 1, "brush")
			T.expectEqual(player.welcome, nil)
			for _, event in play(sim, player, 15, false) do
				T.expect(event.type ~= "help")
			end
		end)

		T.it("ne recommence pas si le client se déclare prêt deux fois, ni pour un joueur qui revient", function()
			local sim, player, skull = newcomer(5)
			sim:arrive(1)
			T.expectEqual(player.page.items[Page.WELCOME_SLOT], skull)
			local back = sim:addPlayer(2)
			back.welcome = nil
			local page = back.page.items
			sim:arrive(2)
			T.expectEqual(back.page.items, page)
			sim:arrive(99)
		end)
	end)
end
