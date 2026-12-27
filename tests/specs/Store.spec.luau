-- La boutique en Robux, une fois payée : durées, cumul, pause, réserve du pack, passes, restriction, et ce que chaque article change vraiment dans la partie.
return function(T, Loader)
	local STEP = 1 / 30

	-- Cette méthode permet de préparer une partie dont le joueur voit le jeu, dans un pays où tout est permis.
	local function setup(isAllowed: boolean?)
		local loader = Loader.new()
		local sim = loader:require("src/server/Sim").new(function()
			return 0.5
		end)
		local player = sim:addPlayer(1)
		sim:arrive(1)
		player.welcome = nil
		player.store.isAllowed = isAllowed ~= false
		return {
			sim = sim,
			player = player,
			Balance = loader:require("src/shared/Balance"),
			Layout = loader:require("src/shared/Layout"),
			Premium = loader:require("src/shared/Premium"),
			Purchases = loader:require("src/server/Purchases"),
			Wallet = loader:require("src/server/Wallet"),
		}
	end

	-- Cette méthode permet de faire passer le temps ; renvoie les événements d'un genre.
	local function run(sim, seconds: number, kind: string?)
		local list = {}
		for _ = 1, math.round(seconds / STEP) do
			sim:step(STEP)
			for _, event in sim:drainEvents() do
				if event.type == kind then
					table.insert(list, event)
				end
			end
		end
		return list
	end

	T.describe("Boutique en Robux : durées", function()
		T.it("un achat commence tout de suite ; racheter allonge, sans renforcer", function()
			local kit = setup()
			local pay = kit.Premium.BY_ID.pay
			kit.Purchases.grant(kit.sim, kit.player, "pay")
			T.expectEqual(kit.player.wallet.PayTimes, 2)
			run(kit.sim, 60)
			T.expectNear(kit.player.store.left.pay, pay.seconds - 60, 0.1)
			kit.Purchases.grant(kit.sim, kit.player, "pay")
			T.expectNear(kit.player.store.left.pay, 2 * pay.seconds - 60, 0.1)
			T.expectEqual(kit.player.wallet.PayTimes, 2, "deux achats ne font pas x4")
		end)

		T.it("la fin arrive à l'heure, et tout revient comme avant", function()
			local kit = setup()
			for _, id in { "pay", "party", "vat" } do
				kit.Purchases.grant(kit.sim, kit.player, id)
				kit.player.store.left[id] = 2
			end
			T.expect(kit.sim:troopPace(kit.player) > 1)
			run(kit.sim, 1.9)
			T.expectEqual(kit.player.wallet.PayTimes, 2)
			run(kit.sim, 0.2)
			T.expectEqual(kit.player.wallet.PayTimes, 1)
			T.expectEqual(kit.sim:troopPace(kit.player), 1)
			T.expect(not kit.Purchases.isOn(kit.player, "vat"))
		end)

		T.it("rien ne s'écoule tant que le joueur ne voit pas le jeu", function()
			local kit = setup()
			kit.player.store.isHere = false
			kit.Purchases.grant(kit.sim, kit.player, "pay")
			run(kit.sim, 30)
			T.expectEqual(kit.player.store.left.pay, kit.Premium.BY_ID.pay.seconds)
			kit.sim:arrive(1)
			run(kit.sim, 10)
			T.expectNear(kit.player.store.left.pay, kit.Premium.BY_ID.pay.seconds - 10, 0.1)
		end)

		T.it("le temps s'écrit comme sur une montre", function()
			local clock = setup().Premium.clock
			T.expectEqual(clock(900), "15:00")
			T.expectEqual(clock(61.2), "1:02")
			T.expectEqual(clock(0), "0:00")
			T.expectEqual(clock(3725), "1:02:05")
		end)
	end)

	T.describe("Boutique en Robux : effets", function()
		T.it("double paie : l'encre vendue, la page tournée et les jetons paient exactement le double", function()
			local gains = {}
			for _, isPaid in { false, true } do
				local kit = setup()
				if isPaid then
					kit.Purchases.grant(kit.sim, kit.player, "pay")
				end
				local wallet = kit.player.wallet
				local list = {}
				-- Cette méthode permet de noter ce que rapporte une façon de gagner des pièces.
				local function note(earn: () -> ())
					local before = wallet.Coins
					earn()
					table.insert(list, wallet.Coins - before)
				end
				note(function()
					wallet.Ink = 150
					kit.Wallet.pour(wallet, 100)
				end)
				note(function()
					kit.sim:turnPage(kit.player)
				end)
				note(function()
					local drop =
						{ kind = "coins", amount = 40, x = kit.player.x, z = kit.player.z, untilAt = math.huge }
					table.insert(kit.player.drops, drop)
					run(kit.sim, STEP)
				end)
				gains[isPaid] = list
			end
			for index, plain in gains[false] do
				T.expect(plain > 0, `gain {index}`)
				T.expectEqual(gains[true][index], plain * 2, `gain {index}`)
			end
		end)

		T.it("troupe en fête : elle s'ajoute à la boombox, sans la multiplier", function()
			local kit = setup()
			local pace = kit.Premium.party.pace
			kit.Purchases.grant(kit.sim, kit.player, "party")
			T.expectNear(kit.sim:troopPace(kit.player), 1 + pace)
			kit.player.beatStacks = 3
			T.expectNear(kit.sim:troopPace(kit.player), 1 + pace + 3 * kit.Balance.beat.speedPerStack)
		end)

		T.it("averse : elle peint la page tout de suite, et s'arrête à l'heure", function()
			local kit = setup()
			local page = kit.player.page
			kit.player.x, kit.player.z = page.field.x, page.field.z
			kit.player.wallet.PotTier = 9
			-- Le temps que la page se trace
			run(kit.sim, 4)
			local before = kit.player.stats.ink.rain
			kit.Purchases.grant(kit.sim, kit.player, "shower")
			local rains = run(kit.sim, 3, "rain")
			T.expectEqual(#rains, kit.Premium.shower.clouds)
			T.expectEqual(rains[1].isBack, nil, "la première s'annonce")
			T.expectEqual(rains[2].isBack, true, "les autres non")
			-- Sa durée, et le temps que se tournent les pages qu'elle finit
			run(kit.sim, kit.Premium.BY_ID.shower.seconds + 25)
			T.expect(kit.player.stats.ink.rain > before, "elle a peint")
			T.expectEqual(kit.player.store.left.shower, 0)
			T.expectEqual(#run(kit.sim, 10, "rain"), 0)
		end)

		T.it("averse : hors d'une page ou pendant qu'elle se tourne, elle attend", function()
			local kit = setup()
			local shop = kit.Layout.workshop(kit.player.workshop)
			kit.player.x, kit.player.z = shop.x, shop.z
			kit.Purchases.grant(kit.sim, kit.player, "shower")
			T.expectEqual(#run(kit.sim, 5, "rain"), 0)
			T.expectEqual(kit.player.store.left.shower, kit.Premium.BY_ID.shower.seconds)
			local page = kit.player.page
			kit.player.x, kit.player.z = page.field.x, page.field.z
			T.expect(#run(kit.sim, 1, "rain") > 0)
			local left = kit.player.store.left.shower
			kit.sim:turnPage(kit.player)
			run(kit.sim, 1)
			T.expectEqual(kit.player.store.left.shower, left, "la page se tourne")
			T.expect(#run(kit.sim, 4, "rain") > 0, "elle reprend sur la suivante")
		end)

		T.it("cuve volante : elle verse où l'on est, à la demande, jusqu'à la dernière goutte", function()
			local kit = setup()
			local wallet = kit.player.wallet
			kit.player.x, kit.player.z = kit.player.page.field.x, kit.player.page.field.z
			wallet.Ink = 100
			local ok, reason = kit.Purchases.pour(kit.sim, 1)
			T.expect(not ok and reason == "vat", "sans l'avoir achetée")
			kit.Purchases.grant(kit.sim, kit.player, "vat")
			run(kit.sim, 1)
			T.expectEqual(wallet.Coins, 0, "elle ne vide pas les pots toute seule")
			T.expect(kit.sim:request(1, "flyPour"))
			local poured = run(kit.sim, 5, "poured")
			T.expectEqual(poured[1].vat, "fly")
			T.expectEqual(wallet.Ink, 0)
			T.expectEqual(wallet.Coins, 100)
			T.expect(not kit.player.store.isPouring)
			ok, reason = kit.Purchases.pour(kit.sim, 1)
			T.expect(not ok and reason == "dry")
		end)

		T.it("versement éclair : deux fois plus vite ; grands bocaux : moitié plus, encre gardée", function()
			local kit = setup()
			local wallet = kit.player.wallet
			local seconds, room = kit.Wallet.pourSeconds(wallet), kit.Wallet.capacity(wallet)
			kit.Purchases.grant(kit.sim, kit.player, "pour")
			T.expectNear(kit.Wallet.pourSeconds(wallet), seconds / 2)
			kit.Purchases.grant(kit.sim, kit.player, "jars")
			T.expectEqual(kit.Wallet.capacity(wallet), room * 1.5)
			wallet.Sheets = 1
			local share = kit.Balance.moves.buvard.share
			T.expectEqual(kit.Wallet.capacity(wallet), math.round(room * 1.5 * (1 + share)), "avec Buvard")
			wallet.Ink = kit.Wallet.capacity(wallet)
			kit.Wallet.drain(wallet, 1)
			T.expectEqual(wallet.Sheets, 1, "la feuille mouillée reste")
			kit.Purchases.revoke(kit.player, "jars")
			T.expect(wallet.Ink > kit.Wallet.capacity(wallet), "un pass retiré ne vide pas les pots")
			T.expectEqual(kit.Wallet.addInk(wallet, 10), 0)
		end)
	end)

	T.describe("Boutique en Robux : pack et restriction", function()
		T.it("le pack donne trois charges de chaque ; chacune se déclenche une fois", function()
			local kit = setup()
			kit.Purchases.grant(kit.sim, kit.player, "pack")
			local store = kit.player.store
			T.expectEqual(store.charges.pay, 3)
			T.expectEqual(store.charges.shower, 3)
			T.expectEqual(store.left.pay, nil, "rien ne part tout seul")
			for left = 2, 0, -1 do
				T.expect(kit.Purchases.use(kit.sim, 1, "pay"))
				T.expectEqual(store.charges.pay, left)
			end
			T.expectEqual(store.left.pay, 3 * kit.Premium.BY_ID.pay.seconds)
			local ok, reason = kit.Purchases.use(kit.sim, 1, "pay")
			T.expect(not ok and reason == "empty")
			for _, wrong in { "pack", "jars", "?", 3, {} } do
				T.expect(not kit.Purchases.use(kit.sim, 1, wrong), tostring(wrong))
			end
		end)

		T.it("pastille : après la première porte, jusqu'à ce qu'il l'ait vu ; jamais une fois acheté", function()
			local kit = setup()
			-- Cette méthode permet de lire la pastille du bouton.
			local function isNew(): boolean
				return kit.Purchases.describe(kit.player).StorePackNew
			end
			T.expect(not isNew(), "porte fermée")
			-- Il a déjà fouillé la boutique avant la porte : la pastille vient quand même
			kit.sim:request(1, "storeSeen")
			kit.player.zones[kit.Premium.PACK_ZONE] = true
			T.expect(isNew())
			kit.sim:request(1, "storeSeen")
			T.expect(not isNew(), "vu")
			kit.player.store.isPackSeen = false
			kit.Purchases.grant(kit.sim, kit.player, "pack")
			T.expect(not isNew(), "acheté")
		end)

		T.it(
			"là où c'est interdit : articles cachés, réserve refusée, temps en pause ; le reste marche",
			function()
				for _, answer in { false, "aucune" } do
					local kit = setup()
					for _, id in { "pay", "party", "vat", "jars" } do
						kit.Purchases.grant(kit.sim, kit.player, id)
					end
					kit.player.store.charges.pay = 1
					kit.player.store.isAllowed = if answer == false then false else nil
					run(kit.sim, 10)
					T.expectEqual(kit.player.wallet.PayTimes, 1)
					T.expectEqual(kit.sim:troopPace(kit.player), 1)
					T.expectEqual(kit.player.store.left.pay, kit.Premium.BY_ID.pay.seconds, "en pause")
					T.expectEqual(kit.player.store.left.vat, kit.Premium.BY_ID.vat.seconds, "la cuve volante aussi")
					T.expect(not kit.Purchases.pour(kit.sim, 1), "elle ne verse pas")
					T.expectEqual(kit.player.wallet.JarShare, kit.Premium.jars.share, "les passes, elles, servent")
					local ok, reason = kit.Purchases.use(kit.sim, 1, "pay")
					T.expect(not ok and reason == "policy")
					T.expectEqual(kit.player.store.charges.pay, 1, "la charge reste")
					local shown = {}
					local view = kit.Premium.read(function(name)
						return kit.Purchases.describe(kit.player)[name]
					end)
					for _, item in kit.Premium.shelf(view) do
						table.insert(shown, item.id)
					end
					T.expectEqual(table.concat(shown, " "), "shower pour jars")
				end
			end
		)

		T.it("ni pièces, ni boulettes, ni chance en vente : rien de tout cela ne bouge à l'achat", function()
			local kit = setup()
			for _, item in kit.Premium.LIST do
				local collection = kit.player.collection
				local before = { kit.player.wallet.Coins, #collection.gifts, collection.pity, collection.doubles }
				kit.Purchases.grant(kit.sim, kit.player, item.id)
				local after = { kit.player.wallet.Coins, #collection.gifts, collection.pity, collection.doubles }
				T.expectEqual(table.concat(after, " "), table.concat(before, " "), item.id)
			end
		end)

		T.it(
			"bouton : « Soon » sans identifiant en jeu publié, simulable dans Studio, prix de Roblox sinon",
			function()
				local kit = setup()
				local Premium = kit.Premium
				local item = Premium.BY_ID.pay
				item.robloxId = 0
				local view = { charges = {}, owned = {}, left = {}, isOpen = true }
				T.expectEqual(Premium.button(item, view, nil, false), "Soon")
				T.expectEqual((select(2, Premium.button(item, view, nil, true))), "buy")
				item.robloxId = 5
				T.expectEqual(
					Premium.button(item, view, nil, false),
					"Buy",
					"prix pas encore reçu : on n'en invente pas"
				)
				T.expect(string.find(Premium.button(item, view, 33, false), "33", 1, true) ~= nil)
				view.charges.pay = 2
				T.expectEqual((select(2, Premium.button(item, view, 33, false))), "use")
				T.expectEqual(Premium.find("product", 0), nil, "0 n'est l'identifiant de personne")
				T.expectEqual(Premium.find("product", 5), item)
				T.expectEqual(Premium.find("pass", 5), nil)
			end
		)
	end)

	T.describe("Boutique en Robux : sauvegarde", function()
		-- Cette méthode permet d'écrire puis de relire la partie d'un joueur ; `change` abîme la sauvegarde entre les deux.
		local function reload(kit, change: ((any) -> ())?)
			local loader = Loader.new()
			local SaveFormat = loader:require("src/server/SaveFormat")
			local data = SaveFormat.write(select(2, SaveFormat.read({})), kit.player)
			if change then
				change(data)
			end
			local progress, cleaned, repairs = SaveFormat.read(data)
			local sim = loader:require("src/server/Sim").new(function()
				return 0.5
			end)
			local state = sim:addPlayer(1)
			SaveFormat.restore(sim, state, progress)
			return state, repairs, SaveFormat, cleaned
		end

		T.it("aller-retour : temps, réserve, passes, reçus ; l'encre des grands bocaux n'est pas perdue", function()
			local kit = setup()
			for _, id in { "pay", "pack", "jars", "pour" } do
				kit.Purchases.grant(kit.sim, kit.player, id, "reçu-" .. id)
			end
			run(kit.sim, 12.5)
			kit.player.zones[kit.Premium.PACK_ZONE] = true
			kit.Purchases.see(kit.player)
			kit.player.wallet.Ink = kit.Wallet.capacity(kit.player.wallet)
			local state, repairs, SaveFormat, data = reload(kit)
			T.expectEqual(#repairs, 0, repairs[1])
			T.expectNear(state.store.left.pay, kit.player.store.left.pay, 0.06)
			T.expectEqual(state.store.charges.shower, 3)
			T.expect(state.store.owned.pack and state.store.owned.jars and state.store.owned.pour)
			T.expect(state.store.isPackSeen)
			T.expectEqual(state.wallet.Ink, 225)
			T.expectEqual(state.wallet.PourTimes, 2)
			T.expectEqual(#state.store.receipts, 4)
			T.expect(SaveFormat.hasReceipt(data, "reçu-pack"))
			T.expect(not SaveFormat.hasReceipt(data, "reçu-vat"))
			T.expect(not SaveFormat.hasReceipt(nil, "reçu-vat") and not SaveFormat.hasReceipt({ store = 3 }, "x"))
		end)

		T.it(
			"sauvegarde d'avant : rien n'est signalé ; abîmée : bornée, et un article inconnu est gardé",
			function()
				local state, repairs = reload(setup(), function(data)
					data.store = nil
				end)
				T.expectEqual(#repairs, 0)
				T.expectEqual(next(state.store.left), nil)
				local kit = setup()
				kit.Purchases.grant(kit.sim, kit.player, "pay", "bon")
				local data
				state, repairs, _, data = reload(kit, function(saved)
					saved.store.left.pay = -5
					saved.store.charges = "?"
					saved.store.owned.crown = true
					saved.store.receipts[2] = 12
				end)
				T.expectEqual(state.store.left.pay, 0)
				T.expect(#repairs >= 2, table.concat(repairs, ", "))
				T.expectEqual(table.concat(state.store.receipts, " "), "bon")
				local SaveFormat = Loader.new():require("src/server/SaveFormat")
				T.expectEqual(SaveFormat.write(data, state).store.owned.crown, true)
			end
		)

		T.it("les reçus gardés sont bornés : les plus récents restent", function()
			local kit = setup()
			for index = 1, kit.Purchases.MOST_RECEIPTS + 5 do
				kit.Purchases.grant(kit.sim, kit.player, "shower", "r" .. index)
			end
			local store = kit.player.store
			T.expectEqual(#store.receipts, kit.Purchases.MOST_RECEIPTS)
			T.expect(kit.Purchases.hasReceipt(store, "r" .. kit.Purchases.MOST_RECEIPTS + 5))
		end)
	end)
end
