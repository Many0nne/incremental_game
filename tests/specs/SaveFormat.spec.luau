return function(T, Loader)
	local loader = Loader.new()
	local Balance = loader:require("src/shared/Balance")
	local SaveFormat = loader:require("src/server/SaveFormat")
	local Sim = loader:require("src/server/Sim")
	local Wallet = loader:require("src/server/Wallet")

	local START = {
		ink = 0,
		coins = 0,
		pagesTurned = 0,
		potTier = 1,
		brushTier = 1,
		brushNotch = 0,
		scribbles = 1,
	}

	-- Cette méthode permet d'accueillir un joueur neuf dans une partie à lui.
	local function newPlayer()
		local sim = Sim.new(function()
			return 0.5
		end)
		return sim, sim:addPlayer(1)
	end

	-- Cette méthode permet de trouver un élément du décor par son nom, quel que soit son rang.
	local function find(state, id: string)
		for _, item in state.scenery do
			if item.id == id then
				return item
			end
		end
		error("décor absent : " .. id)
	end

	-- Cette méthode permet de comparer les champs simples d'une progression.
	local function expectFields(progress, expected)
		for name, value in expected do
			T.expectEqual(progress[name], value, name)
		end
	end

	T.describe("Format de sauvegarde", function()
		T.it("aller-retour : tout ce qui est acquis revient, la page repart à neuf au même niveau", function()
			local _, before = newPlayer()
			local wallet = before.wallet
			wallet.Ink, wallet.Coins = 321, 98765
			wallet.PotTier, wallet.BrushTier, wallet.BrushNotch, wallet.Scribbles = 3, 2, 3, 4
			before.pagesTurned = 6
			before.page.items[1].painted = 5
			local bus, bridge = find(before, "bus"), find(before, "bridge")
			bus.spent, bus.fill = 150, 150 / Balance.scenery.bus.ink
			bridge.fill = 1

			local progress, data, repairs = SaveFormat.read(SaveFormat.write({ scenery = {} }, before))
			T.expectEqual(#repairs, 0)
			T.expectEqual(data.version, SaveFormat.VERSION)
			local sim, after = newPlayer()
			SaveFormat.restore(sim, after, progress)
			for name, value in Wallet.new() do
				T.expectEqual(after.wallet[name], if wallet[name] ~= nil then wallet[name] else value, name)
			end
			T.expectEqual(after.pagesTurned, 6)
			T.expectEqual(#after.scribbles, 4, "la troupe est au complet")
			T.expectEqual(find(after, "bus").spent, 150)
			T.expectEqual(find(after, "bus").fill, bus.fill)
			T.expectEqual(find(after, "bridge").fill, 1)
			T.expectEqual(find(after, "ramp1").fill, 0)
			T.expectEqual(after.page.number, 7, "ses dessins valent ceux de la page 7")
			T.expectEqual(after.page.items[1].work, after.page:workOf(after.page.items[1].class))
			T.expectEqual(after.page.items[1].painted, 0)
		end)

		T.it(
			"sauvegarde du prototype (5 pots, pont mérité à 2 pages) : rien n'est perdu avec les nouveaux paliers",
			function()
				local raw = {
					version = 1,
					ink = 5000,
					coins = 1234567,
					pagesTurned = 3,
					potTier = 5,
					brushTier = 3,
					brushNotch = 4,
					scribbles = 4,
					scenery = { bus = { spent = 600, fill = 1 }, bridge = { spent = 0, fill = 0.375 } },
				}
				local progress, data, repairs = SaveFormat.read(raw)
				T.expectEqual(#repairs, 0)
				local sim, state = newPlayer()
				SaveFormat.restore(sim, state, progress)
				local saved = SaveFormat.write(data, state)
				for _, name in { "ink", "coins", "pagesTurned", "potTier", "brushTier", "brushNotch", "scribbles" } do
					T.expectEqual(saved[name], raw[name], name)
				end
				T.expectEqual(saved.scenery.bus.fill, 1)
				T.expectEqual(
					saved.scenery.bridge.fill,
					0.375,
					"commencé avant les 4 pages : il attend, sans se défaire"
				)
				T.expectEqual(Wallet.capacity(state.wallet), 5000)
				state.wallet.Coins = Balance.pots[6].price
				T.expect(Wallet.buy(state.wallet, "pot"), "les nouveaux pots prolongent les anciens")
			end
		)

		T.it("sauvegarde vide : partie neuve, sans correction signalée", function()
			local progress, data, repairs = SaveFormat.read({})
			expectFields(progress, START)
			T.expectEqual(data.version, SaveFormat.VERSION)
			T.expectEqual(#repairs, 0)
			local sim, state = newPlayer()
			SaveFormat.restore(sim, state, progress)
			T.expectEqual(state.wallet.Coins, 0)
			T.expectEqual(state.page.number, 1)
		end)

		T.it("migration : chaque étape s'applique une fois, dans l'ordre, depuis la version enregistrée", function()
			local steps = {
				function(data)
					data.coins = data.gold
					data.gold = nil
				end,
				function(data)
					data.coins *= 10
				end,
			}
			local old = { version = 1, gold = 5 }
			SaveFormat.migrate(old, steps, 3)
			T.expectEqual(old.version, 3)
			T.expectEqual(old.coins, 50)
			T.expectEqual(old.gold, nil)
			local recent = { version = 2, coins = 7 }
			SaveFormat.migrate(recent, steps, 3)
			T.expectEqual(recent.coins, 70)
			SaveFormat.migrate(recent, steps, 3)
			T.expectEqual(recent.coins, 70, "déjà à jour")
		end)

		T.it("migration : une étape existe pour chaque ancienne version", function()
			T.expectEqual(#SaveFormat.MIGRATIONS, SaveFormat.VERSION - 1)
		end)

		T.it("sauvegarde d'une version plus récente, marquée ou d'un autre type : on n'y touche pas", function()
			local _, newer = SaveFormat.read({ version = SaveFormat.VERSION + 1, coins = 5 })
			T.expectEqual(newer, "newer")
			local _, marked = SaveFormat.read({ unreadable = true })
			T.expectEqual(marked, "unreadable")
			local _, text = SaveFormat.read("abc")
			T.expectEqual(text, "unreadable")
		end)

		T.it("valeurs abîmées : bornées et signalées, le reste de la sauvegarde est gardé", function()
			local raw = {
				version = 1,
				ink = 1e9,
				coins = 1234,
				potTier = 2,
				brushTier = 99,
				brushNotch = -3,
				scribbles = "four",
				pagesTurned = 0 / 0,
				scenery = {
					ramp1 = "red",
					ramp2 = { fill = 7 },
					bus = { spent = -5, fill = 0.2 },
					bridge = { fill = 0.5 },
				},
			}
			local progress, _, repairs = SaveFormat.read(raw)
			expectFields(progress, {
				ink = Balance.pots[2].capacity,
				coins = 1234,
				potTier = 2,
				brushTier = #Balance.brushes,
				brushNotch = 0,
				scribbles = 1,
				pagesTurned = 0,
			})
			T.expectEqual(progress.scenery.ramp1, nil)
			T.expectEqual(progress.scenery.ramp2.fill, 1)
			T.expectEqual(progress.scenery.ramp2.spent, Balance.scenery.ramp2.ink)
			T.expectEqual(progress.scenery.bus.fill, 0)
			T.expectEqual(progress.scenery.bridge.fill, 0.5)
			for _, name in { "ink", "brushTier", "brushNotch", "scribbles", "pagesTurned", "scenery.ramp1" } do
				T.expect(table.find(repairs, name), `{name} doit être signalé`)
			end
			T.expect(not table.find(repairs, "coins"))
			T.expectEqual(raw.brushTier, 99, "la lecture ne modifie pas l'original")
			for _, value in { -1, math.huge, -math.huge, 0 / 0, "12", true, {} } do
				T.expectEqual(SaveFormat.read({ version = 1, coins = value }).coins, 0, tostring(value))
			end
			T.expectEqual(SaveFormat.read({ version = 1, scenery = 3 }).coins, 0)
		end)

		T.it("ce que cette version ne connaît pas est conservé : champ, décor retiré, palier plus haut", function()
			local raw = {
				version = 1,
				coins = 10,
				quests = { daily = 3 },
				potTier = #Balance.pots + 2,
				scenery = { fountain = { fill = 1, color = "blue" }, bus = { spent = 60, fill = 0.1, note = "x" } },
			}
			local progress, data = SaveFormat.read(raw)
			local sim, state = newPlayer()
			SaveFormat.restore(sim, state, progress)
			T.expectEqual(state.wallet.PotTier, #Balance.pots)
			state.wallet.Coins += 5
			local saved = SaveFormat.write(data, state)
			T.expectEqual(saved.coins, 15)
			T.expectEqual(saved.quests.daily, 3)
			T.expectEqual(saved.potTier, #Balance.pots + 2)
			T.expectEqual(saved.scenery.fountain.color, "blue")
			T.expectEqual(saved.scenery.bus.note, "x")
			T.expectEqual(saved.scenery.bus.spent, 60)
		end)

		T.it(
			"décor : retrouvé par son nom même si la liste change d'ordre ; un prix qui change ne défait rien",
			function()
				local progress = SaveFormat.read({
					version = 1,
					scenery = { ramp1 = { spent = 20, fill = 1 }, ramp3 = { spent = 150, fill = 0.9 } },
				})
				local sim, state = newPlayer()
				state.scenery[1], state.scenery[3] = state.scenery[3], state.scenery[1]
				SaveFormat.restore(sim, state, progress)
				T.expectEqual(find(state, "ramp1").fill, 1, "fini à l'ancien prix, il le reste")
				T.expectEqual(find(state, "ramp3").spent, 150)
				T.expectEqual(find(state, "ramp3").fill, 150 / Balance.scenery.ramp3.ink, "l'encre versée fait foi")
			end
		)
	end)
end
