return function(T, Loader)
	local loader = Loader.new()
	local Balance = loader:require("src/shared/Balance")
	local Upgrades = loader:require("src/shared/Upgrades")
	local Wallet = loader:require("src/server/Wallet")

	T.describe("Wallet", function()
		T.it("remplit les pots sans dépasser leur contenance", function()
			local wallet = Wallet.new()
			local capacity = Balance.pots[1].capacity
			T.expectEqual(Wallet.addInk(wallet, capacity - 1), capacity - 1)
			T.expectEqual(Wallet.addInk(wallet, 6), 1, "seule la place restante est stockée")
			T.expectEqual(wallet.Ink, capacity)
			T.expectEqual(Wallet.addInk(wallet, 6), 0)
		end)

		T.it("verse des pots pleins en pourSeconds, sans perdre ni créer de pièces, à tous les paliers", function()
			for tier, pot in Balance.pots do
				local wallet = Wallet.new()
				wallet.PotTier = tier
				wallet.Ink = pot.capacity
				local elapsed, dt = 0, 1 / 30
				while wallet.Ink > 0 and elapsed < 20 do
					Wallet.pour(wallet, dt)
					elapsed += dt
				end
				T.expectEqual(wallet.Coins, pot.capacity * Balance.workshop.coinsPerInk * Balance.testCoinMultiplier)
				T.expectNear(elapsed, Balance.workshop.pourSeconds, 0.1)
			end
		end)

		T.it("achète le palier suivant et débite son prix", function()
			local wallet = Wallet.new()
			wallet.Coins = Balance.brushes[2].price + 5
			local ok = Wallet.buy(wallet, "brush")
			T.expect(ok)
			T.expectEqual(wallet.BrushTier, 2)
			T.expectEqual(wallet.Coins, 5)
		end)

		T.it("refuse un achat trop cher, au maximum ou inconnu, sans rien débiter", function()
			local wallet = Wallet.new()
			wallet.Coins = Balance.brushes[2].price - 1
			local ok, reason = Wallet.buy(wallet, "brush")
			T.expect(not ok)
			T.expectEqual(reason, "poor")

			wallet.Coins = 1e9
			wallet.Scribbles = #Balance.scribbles
			ok, reason = Wallet.buy(wallet, "scribble")
			T.expect(not ok)
			T.expectEqual(reason, "max")

			ok, reason = Wallet.buy(wallet, "Coins")
			T.expect(not ok)
			T.expectEqual(reason, "unknown")
			T.expectEqual(wallet.Coins, 1e9)
		end)
	end)

	T.describe("Upgrades", function()
		T.it("annonce le prochain achat le moins cher, puis rien quand tout est acheté", function()
			local tiers = { pot = 1, brush = 1, scribble = 1 }
			local kind, item = Upgrades.cheapest(function(name)
				return tiers[name]
			end)
			T.expect(kind ~= nil)
			for _, other in Upgrades.KINDS do
				T.expect(item.price <= Upgrades.next(other, 1).price)
			end
			kind = Upgrades.cheapest(function(name)
				return #Upgrades.LISTS[name]
			end)
			T.expectEqual(kind, nil)
		end)

		T.it("chaque palier coûte plus cher et fait mieux que le précédent", function()
			for _, list in Upgrades.LISTS do
				for tier = 2, #list do
					T.expect(list[tier].price > list[tier - 1].price, list[tier].name)
				end
			end
			for tier = 2, #Balance.pots do
				T.expect(Balance.pots[tier].capacity > Balance.pots[tier - 1].capacity)
			end
		end)
	end)
end
