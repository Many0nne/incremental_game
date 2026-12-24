return function(T, Loader)
	local loader = Loader.new()
	local Balance = loader:require("src/shared/Balance")
	local Upgrades = loader:require("src/shared/Upgrades")
	local Wallet = loader:require("src/server/Wallet")
	-- Tout le catalogue se juge, celui de The Deep End compris : ici, sa zone n'est plus en chantier
	loader:require("src/shared/Zones").BY_ID.deep.need = 14

	T.describe("Wallet", function()
		T.it("les feuilles de Buvard se vident les premières, et repartent toutes avec l'encre", function()
			local wallet = Wallet.new()
			wallet.PotTier = 3
			for _ = 1, 3 do
				Wallet.addSheet(wallet)
			end
			local share = Balance.moves.buvard.share
			T.expectEqual(Wallet.addInk(wallet, 1e6), math.round(1000 * (1 + 3 * share)))
			local coins = 0
			for _ = 1, 240 do
				coins += Wallet.pour(wallet, 1 / 60)
				local over = math.max(wallet.Ink - 1000, 0)
				T.expect(
					wallet.Sheets <= math.ceil(over / (1000 * share)),
					`{wallet.Sheets} feuilles pour {wallet.Ink}`
				)
				T.expect(wallet.Ink <= Wallet.capacity(wallet), "jamais plus d'encre que de place")
			end
			T.expectEqual(tostring(wallet.Sheets), "0", "zéro, pas moins zéro : l'attribut s'affiche")
			T.expectEqual(wallet.Ink, 0)
			T.expectEqual(coins, math.round(1000 * (1 + 3 * share)))
		end)

		T.it("remplit les pots sans dépasser leur contenance", function()
			local wallet = Wallet.new()
			local capacity = Balance.pots[1].capacity
			T.expectEqual(Wallet.addInk(wallet, capacity - 1), capacity - 1)
			T.expectEqual(Wallet.addInk(wallet, 6), 1, "seule la place restante est stockée")
			T.expectEqual(wallet.Ink, capacity)
			T.expectEqual(Wallet.addInk(wallet, 6), 0)
		end)

		T.it(
			"verse des pots pleins dans le temps de leur palier, plus vite avec une grande troupe, sans perdre ni créer de pièces",
			function()
				for tier, pot in Balance.pots do
					local before = math.huge
					for _, crew in { 1, 2, 5, 10, 18 } do
						local wallet = Wallet.new()
						wallet.PotTier = tier
						wallet.Ink = pot.capacity
						local elapsed, dt = 0, 1 / 30
						while wallet.Ink > 0 and elapsed < 30 do
							Wallet.pour(wallet, dt, crew)
							elapsed += dt
						end
						T.expectEqual(
							wallet.Coins,
							pot.capacity * Balance.workshop.coinsPerInk * Balance.testCoinMultiplier
						)
						T.expectNear(elapsed, pot.pour / (1 + Balance.workshop.pourHelp * (crew - 1)), 0.1)
						T.expect(elapsed < before, `{pot.name}, {crew} gribouillis`)
						before = elapsed
					end
					T.expect(
						tier == 1 or pot.pour >= Balance.pots[tier - 1].pour,
						"jamais plus court que le palier d'avant"
					)
				end
			end
		)

		T.it(
			"la queue de dinosaure fait payer l'encre 12 % de plus, à la pièce près, quelle que soit la cadence",
			function()
				for _, size in { 7, 150, 5000, 18000 } do
					for _, dt in { 1 / 60, 1 / 30, 0.25 } do
						local wallet = Wallet.new()
						T.expectEqual(Wallet.sellBonus(wallet), 0)
						wallet.PotTier, wallet.TailTier = 7, 1
						T.expectNear(Wallet.sellBonus(wallet), 0.12, 1e-9)
						wallet.Ink = size
						local paid = 0
						for _ = 1, 4000 do
							paid += Wallet.pour(wallet, dt, 1)
							T.expect(wallet.Coins == math.floor(wallet.Coins), "des pièces entières")
						end
						T.expectEqual(wallet.Ink, 0)
						T.expectEqual(paid, wallet.Coins)
						T.expectEqual(
							wallet.Coins,
							math.floor(size * 1.12 * Balance.testCoinMultiplier + 1e-6),
							`{size}, {dt}`
						)
					end
				end
			end
		)

		T.it("la fraction de pièce attend le versement suivant : dix petits valent un grand", function()
			local wallet = Wallet.new()
			wallet.TailTier = 1
			for _ = 1, 10 do
				wallet.Ink = 5
				for _ = 1, 30 do
					Wallet.pour(wallet, 1 / 30, 1)
				end
				Wallet.stopPour(wallet)
			end
			T.expectEqual(wallet.Coins, 56 * Balance.testCoinMultiplier)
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
			wallet.Slots = #Upgrades.LISTS.scribble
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
		T.it("chaque palier de pots se vend, jusqu'au dernier", function()
			local wallet = Wallet.new()
			wallet.Coins = 1e9
			while Wallet.buy(wallet, "pot") do
			end
			T.expectEqual(wallet.PotTier, 9)
			T.expectEqual(Wallet.capacity(wallet), 50000)
		end)

		T.it("annonce le prochain achat le moins cher, puis rien quand tout est acheté", function()
			local tiers = table.clone(Upgrades.START)
			local kind, item = Upgrades.cheapest(function(name)
				return tiers[name]
			end)
			T.expect(kind ~= nil)
			for _, other in Upgrades.KINDS do
				T.expect(item.price <= Upgrades.next(other, function(name)
					return tiers[name]
				end).price)
			end
			kind = Upgrades.cheapest(function(name)
				return if name == "notch" then Balance.notches.count else #Upgrades.LISTS[name]
			end)
			T.expectEqual(kind, nil)
		end)

		T.it(
			"les crans montent du prix du pinceau tenu à celui du suivant, et repartent de zéro à l'achat",
			function()
				local wallet = Wallet.new()
				wallet.Coins = 1e9
				for brush = 1, #Balance.brushes do
					local previous = Balance.brushes[brush].price
					for notch = 1, Balance.notches.count do
						local before = wallet.Coins
						T.expect(Wallet.buy(wallet, "notch"))
						local price = before - wallet.Coins
						T.expect(price > previous, `cran {notch} du pinceau {brush} : {price}`)
						previous = price
					end
					local ok, reason = Wallet.buy(wallet, "notch")
					T.expect(not ok)
					T.expectEqual(reason, "max")
					if Balance.brushes[brush + 1] then
						T.expect(previous < Balance.brushes[brush + 1].price)
						T.expect(Wallet.buy(wallet, "brush"))
						T.expectEqual(wallet.BrushNotch, 0)
					end
				end
			end
		)

		T.it("quatre crans accélèrent la cadence comme annoncé", function()
			T.expectNear(
				Balance.stroke.interval / Upgrades.strokeInterval(Balance.notches.count),
				1 + Balance.notches.gain * Balance.notches.count
			)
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
