return function(T, Loader)
	local loader = Loader.new()
	local Balance = loader:require("src/shared/Balance")
	local Grid = loader:require("src/shared/Grid")
	local Layout = loader:require("src/shared/Layout")
	local Brush = loader:require("src/server/Brush")
	local Sim = loader:require("src/server/Sim")

	local DOUBLE = Balance.field.freshMultiplier

	-- Cette méthode permet de préparer une partie à un joueur, champ entièrement composé de fleurs à `layers` couches,
	-- gribouillis endormi (il ne prend aucune initiative pendant le test).
	local function setup(layers: number)
		local sim = Sim.new(function()
			return 0.5
		end)
		local player = sim:addPlayer(1)
		for _, cell in player.field.cells do
			cell.layers = layers
		end
		player.x, player.z = 0, 0
		player.scribbles = {}
		return sim, player
	end

	-- Cette méthode permet de faire avancer la partie par petits pas lorsqu'un test attend un effet.
	local function run(sim, seconds: number)
		for _ = 1, math.round(seconds * 30) do
			sim:step(1 / 30)
		end
	end

	T.describe("Peinture fraîche", function()
		T.it("finie par le pinceau, une fleur paie simple", function()
			local sim, player = setup(2)
			T.expect(not sim:paint(player, 1, 1, "brush"))
			T.expect(player.field:isFresh(1, sim.now), "touchée sans être finie : elle brille")
			T.expect(sim:paint(player, 1, 1, "brush"))
			T.expectEqual(player.wallet.Ink, 2 * Balance.field.inkPerLayer)
			T.expectEqual(player.stats.doubles, 0)
		end)

		T.it("finie par un gribouillis pendant qu'elle brille, elle paie double", function()
			local sim, player = setup(2)
			sim:paint(player, 1, 1, "brush")
			T.expect(sim:paint(player, 1, 1, "scribble"))
			T.expectEqual(player.wallet.Ink, 2 * Balance.field.inkPerLayer * DOUBLE)
			T.expectEqual(player.stats.doubles, 1)
		end)

		T.it("sèche après freshSeconds : la couche reste, le double est perdu", function()
			local sim, player = setup(2)
			sim:paint(player, 1, 1, "brush")
			run(sim, Balance.field.freshSeconds + 0.1)
			T.expect(not player.field:isFresh(1, sim.now))
			T.expectEqual(player.field.cells[1].painted, 1)
			sim:paint(player, 1, 1, "scribble")
			T.expectEqual(player.wallet.Ink, 2 * Balance.field.inkPerLayer)
		end)

		T.it("jamais touchée par le joueur, une fleur finie par un gribouillis paie simple", function()
			local sim, player = setup(1)
			sim:paint(player, 1, 1, "scribble")
			T.expectEqual(player.wallet.Ink, 1 * Balance.field.inkPerLayer)
		end)

		T.it("chaque joueur a ses propres fleurs", function()
			local sim, player = setup(2)
			local friend = sim:addPlayer(2)
			sim:paint(player, 1, 2, "brush")
			T.expect(not player.field.cells[1].alive)
			T.expect(friend.field.cells[1].alive, "la fleur de l'ami n'a pas bougé")
			T.expectEqual(friend.wallet.Ink, 0)
		end)

		T.it("aucun pinceau ne finit une fleur neuve d'un seul coup, même juste après l'achat du rouleau", function()
			local sim, player = setup(2)
			player.x, player.z = Layout.STANDS.brush.x, Layout.STANDS.brush.z
			player.wallet.Coins = 1e9
			for tier = 1, #Balance.brushes do
				if tier > 1 then
					T.expect(sim:buy(1, "brush"))
				end
				for index, cell in player.field.cells do
					T.expect(cell.layers > Balance.brushes[tier].coats, `palier {tier}, fleur {index}`)
				end
			end
		end)

		T.it("un gribouillis court finir la fleur fraîche et touche le double", function()
			local sim, player = setup(2)
			sim:syncTroop(player)
			local near = player.field:near(12, 0, 6)[1].index
			sim:paint(player, near, 1, "brush")
			run(sim, 2.5)
			T.expect(not player.field.cells[near].alive, "la fleur doit être finie")
			T.expectEqual(player.stats.doubles, 1)
		end)

		T.it("deux gribouillis ne visent jamais la même fleur", function()
			local sim, player = setup(3)
			player.wallet.Scribbles = 3
			sim:syncTroop(player)
			for _ = 1, 300 do
				sim:step(1 / 30)
				local seen = {}
				for _, scribble in player.scribbles do
					if scribble.target then
						T.expect(not seen[scribble.target], "fleur visée deux fois")
						seen[scribble.target] = true
					end
				end
			end
		end)
	end)

	T.describe("Champ", function()
		T.it("une fleur finie repousse, esquissée et payable à nouveau", function()
			local sim, player = setup(1)
			sim:paint(player, 1, 1, "brush")
			T.expect(not sim:paint(player, 1, 1, "brush"), "rien à peindre avant la repousse")
			run(sim, Balance.field.regrowSeconds + Balance.field.regrowJitter + 0.1)
			T.expect(player.field.cells[1].alive)
			T.expectEqual(player.field.cells[1].painted, 0)
		end)

		T.it("signale les fleurs modifiées une seule fois", function()
			local sim, player = setup(2)
			player.field:drainChanges()
			sim:paint(player, 7, 1, "brush")
			local changes = player.field:drainChanges()
			T.expectEqual(#changes, 1)
			T.expectEqual(changes[1][1], 7)
			T.expectEqual(changes[1][5], true, "peinture fraîche")
			T.expectEqual(#player.field:drainChanges(), 0)
		end)
	end)

	T.describe("Pinceau", function()
		T.it("touche 2 puis 4 fleurs, puis une bande plus large que profonde", function()
			local _, player = setup(3)
			T.expectEqual(#Brush.targets(player.field, 1, 0, 0, 0, -1), 2)
			T.expectEqual(#Brush.targets(player.field, 2, 0, 0, 0, -1), 4)
			local band = Brush.targets(player.field, 3, 0, 0, 0, -1)
			T.expect(#band >= 4, `bande de {#band} fleurs`)
			for _, index in band do
				local _, z = Grid.position(Balance.field, index)
				T.expect(z < 0, "la bande est devant le joueur")
			end
		end)

		T.it("refuse une cadence trop rapide, une position lointaine et des valeurs invalides", function()
			local sim, player = setup(3)
			T.expect(sim:stroke(1, 0, 0, 0, -1))
			T.expect(not sim:stroke(1, 0, 0, 0, -1), "deux coups dans le même instant")
			run(sim, Balance.stroke.interval)
			T.expect(not sim:stroke(1, 0, 40, 0, -1), "trop loin de sa position réelle")
			T.expect(not sim:stroke(1, 0 / 0, 0, 0, -1), "NaN")
			T.expect(not sim:stroke(1, 0, 0, 0, 0), "sans direction")
			T.expect(sim:stroke(1, player.x, player.z, 0, -1))
		end)

		T.it("ne dépasse pas la cadence prévue sur la durée, malgré la tolérance", function()
			local sim = setup(3)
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

	T.describe("Bulles", function()
		-- Cette méthode permet de poser une bulle lorsqu'un test en a besoin, sans attendre un gribouillis.
		local function place(sim, player, kind: string, x: number)
			player.bubbles[99] = { kind = kind, x = x, z = 0, expiresAt = sim.now + Balance.bubble.lifetime }
		end

		T.it("un joueur immobile qui ne peint pas ne reçoit aucune bulle", function()
			local sim, player = setup(2)
			sim:syncTroop(player)
			run(sim, 60)
			T.expect(player.stats.pops > 0, "le gribouillis s'occupe tout de même")
			T.expectEqual(player.scribbles[1].drops, 0)
		end)

		T.it("splash : finit toutes les fleurs autour, double sur la peinture fraîche", function()
			local sim, player = setup(2)
			local around = player.field:near(0, 0, Balance.bubble.splashRadius)
			sim:paint(player, around[1].index, 1, "brush")
			player.wallet.PotTier = #Balance.pots
			place(sim, player, "splash", 0)
			sim:step(1 / 30)
			T.expectEqual(player.wallet.Ink, (#around + DOUBLE - 1) * 2 * Balance.field.inkPerLayer)
			T.expectEqual(next(player.bubbles), nil)
		end)

		T.it("hourra : accélère la troupe, se cumule jusqu'au plafond, puis s'arrête", function()
			local sim, player = setup(2)
			for _ = 1, Balance.bubble.cheerMaxStacks + 2 do
				place(sim, player, "cheer", 0)
				sim:step(1 / 30)
			end
			T.expectEqual(player.cheerStacks, Balance.bubble.cheerMaxStacks)
			T.expect(sim:troopPace(player) > 1)
			run(sim, Balance.bubble.cheerSeconds + 0.1)
			T.expectEqual(sim:troopPace(player), 1)
		end)

		T.it("trop loin, la bulle disparaît au bout de sa durée de vie sans effet", function()
			local sim, player = setup(2)
			place(sim, player, "splash", 30)
			run(sim, Balance.bubble.lifetime + 0.1)
			T.expectEqual(next(player.bubbles), nil)
			T.expectEqual(player.wallet.Ink, 0)
		end)
	end)

	T.describe("Atelier", function()
		T.it("vend seulement sur place, et le gribouillis acheté rejoint la troupe", function()
			local sim, player = setup(2)
			sim:syncTroop(player)
			player.wallet.Coins = Balance.scribbles[2].price
			local ok, reason = sim:buy(1, "scribble")
			T.expect(not ok)
			T.expectEqual(reason, "far")
			player.x, player.z = Layout.STANDS.scribble.x, Layout.STANDS.scribble.z
			T.expect(sim:buy(1, "scribble"))
			T.expectEqual(#player.scribbles, 2)
			T.expectEqual(player.wallet.Coins, 0)
		end)

		T.it("ne verse que devant la cuve", function()
			local sim, player = setup(2)
			player.wallet.Ink = 50
			run(sim, 1)
			T.expectEqual(player.wallet.Coins, 0)
			player.x, player.z = Layout.POUR.x, Layout.POUR.z
			run(sim, Balance.workshop.pourSeconds)
			T.expectEqual(player.wallet.Coins, 50 * Balance.workshop.coinsPerInk * Balance.testCoinMultiplier)
		end)
	end)
end
