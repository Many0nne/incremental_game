-- La caisse de la boutique en Robux, de bout en bout : vrais reçus, vraie sauvegarde, vrai ProfileStore sur un faux DataStore partagé par plusieurs serveurs. Rien
-- n'est perdu, rien n'est donné deux fois, et rien ne se simule hors de Studio.
local Cloud = require("../lib/Cloud")

return function(T, Loader)
	local STORE, KEY, PRODUCT, PASS = "PlayerData", "User_7", 111, 222
	local DOWN = "502: API Services rejected request"

	-- Cette méthode permet d'ouvrir un serveur et sa caisse ; `options` : isStudio, policy (réponse de PolicyService, ou une fonction), owns (passes possédés),
	-- hasIds (faux : aucun article n'a son identifiant).
	local function open(cloud, options: any?)
		local set = options or {}
		local server = cloud:server(Loader)
		local Premium = server.loader:require("src/shared/Premium")
		-- Les vrais identifiants sont mis de côté : chaque cas choisit les siens
		for _, item in Premium.LIST do
			item.robloxId = 0
		end
		if set.hasIds ~= false then
			Premium.BY_ID.pay.robloxId, Premium.BY_ID.jars.robloxId = PRODUCT, PASS
			Premium.BY_ID.pack.robloxId, Premium.BY_ID.shower.robloxId = PRODUCT + 1, PRODUCT + 2
		end
		local here, prompted = {}, {}
		local finished
		local market = {
			PromptProductPurchase = function(_, _, id)
				table.insert(prompted, "product " .. id)
			end,
			PromptGamePassPurchase = function(_, _, id)
				table.insert(prompted, "pass " .. id)
			end,
			UserOwnsGamePassAsync = function(_, _, id)
				server.task.wait(0.2)
				return (set.owns or {})[id] == true
			end,
			PromptGamePassPurchaseFinished = {
				Connect = function(_, listener)
					finished = listener
				end,
			},
		}
		local policy = {
			GetPolicyInfoForPlayerAsync = function()
				server.task.wait(0.2)
				local answer = set.policy
				if type(answer) == "function" then
					answer = answer()
				end
				return { ArePaidRandomItemsRestricted = answer == true }
			end,
		}
		local count = 0
		local checkout = server.loader:require("src/server/Checkout").new({
			market = market,
			policy = policy,
			players = {
				GetPlayerByUserId = function(_, id)
					return here[id]
				end,
			},
			isStudio = set.isStudio == true,
			newId = function()
				count += 1
				return tostring(count)
			end,
		}, server.sim, server.saves)
		checkout:open()
		local shop = { server = server, checkout = checkout, prompted = prompted, market = market, Premium = Premium }

		-- Cette méthode permet de connecter le joueur 7 ; `isEarly` : sans attendre que sa sauvegarde soit lue.
		function shop.enter(isEarly: boolean?)
			local player = server:connect(7)
			player.Parent = true
			here[7] = player
			server.task.spawn(function()
				while not player.isAnswered do
					server.task.wait()
				end
				if player.state then
					server.sim:arrive(7)
					checkout:join(player)
				end
			end)
			if not isEarly then
				cloud:waitFor(120, "entrée en jeu", function()
					return player.state and player.state.store.isAllowed ~= nil
				end)
			end
			return player
		end
		-- Cette méthode permet de faire partir le joueur 7.
		function shop.exit(player)
			player.Parent, here[7] = nil, nil
			server:disconnect(player)
		end
		-- Cette méthode permet de présenter un reçu, comme Roblox ; renvoie de quoi lire la réponse, vide tant qu'elle n'est pas venue.
		function shop.receipt(id: string, product: number?)
			local reply = {}
			server.task.spawn(function()
				local decision =
					market.ProcessReceipt({ PlayerId = 7, ProductId = product or PRODUCT, PurchaseId = id })
				reply.decision = decision.Name
			end)
			return reply
		end
		function shop.finishPass(player, id: number, isBought: boolean)
			finished(player, id, isBought)
		end
		return shop
	end

	-- Cette méthode permet de lire les achats enregistrés du joueur 7.
	local function saved(cloud)
		local profile = cloud:peek(STORE, KEY)
		return profile and profile.Data.store
	end

	-- Cette méthode permet d'attendre la réponse à un reçu.
	local function answer(cloud, reply): string
		cloud:waitFor(200, "réponse au reçu", function()
			return reply.decision
		end)
		return reply.decision
	end

	-- Cette méthode permet de vérifier qu'aucun fil n'a planté en silence.
	local function expectClean(cloud)
		for _, server in cloud.servers do
			T.expectEqual(#server.errors, 0, server.errors[1])
		end
	end

	T.describe("Caisse : reçus", function()
		T.it("l'effet part tout de suite ; le reçu n'est accepté qu'une fois écrit", function()
			local cloud = Cloud.new()
			local shop = open(cloud)
			local player = shop.enter()
			cloud.fail = function()
				return DOWN
			end
			local reply = shop.receipt("a")
			cloud:advance(1)
			T.expectEqual(player.state.store.left.pay, 900, "le joueur n'attend pas le DataStore")
			cloud:advance(25)
			T.expectEqual(reply.decision, nil, "rien n'est écrit : Roblox ne doit pas croire le contraire")
			cloud.fail = nil
			T.expectEqual(answer(cloud, reply), "PurchaseGranted")
			T.expectEqual(saved(cloud).receipts[1], "a")
			T.expect(saved(cloud).left.pay > 0, "l'effet et le reçu, ensemble")
			expectClean(cloud)
		end)

		T.it("le même reçu représenté : accepté, sans rien redonner", function()
			local cloud = Cloud.new()
			local shop = open(cloud)
			local player = shop.enter()
			T.expectEqual(answer(cloud, shop.receipt("a")), "PurchaseGranted")
			T.expectEqual(answer(cloud, shop.receipt("a")), "PurchaseGranted")
			T.expectEqual(player.state.store.left.pay, 900)
			-- Deux achats différents, eux, comptent tous les deux, même présentés ensemble
			local first, second = shop.receipt("b"), shop.receipt("c")
			T.expectEqual(answer(cloud, first), "PurchaseGranted")
			T.expectEqual(answer(cloud, second), "PurchaseGranted")
			T.expectEqual(player.state.store.left.pay, 2700)
			expectClean(cloud)
		end)

		T.it("serveur planté avant l'écriture : le reçu revient ailleurs, et donne une fois", function()
			local cloud = Cloud.new()
			local first, second = open(cloud), open(cloud)
			first.enter()
			cloud.fail = function(_, server)
				return if server == first.server then DOWN else nil
			end
			local lost = first.receipt("a")
			cloud:advance(5)
			first.server:crash()
			T.expectEqual(lost.decision, nil)
			local player = second.enter()
			T.expectEqual(player.state.store.left.pay, nil)
			T.expectEqual(answer(cloud, second.receipt("a")), "PurchaseGranted")
			T.expectEqual(player.state.store.left.pay, 900)
			expectClean(cloud)
		end)

		T.it(
			"parti aussitôt après avoir payé : l'achat l'attend, et le reçu représenté ne le double pas",
			function()
				local cloud = Cloud.new()
				local first, second = open(cloud), open(cloud)
				local player = first.enter()
				local reply = first.receipt("a")
				first.exit(player)
				T.expectEqual(answer(cloud, reply), "PurchaseGranted")
				-- Une heure plus tard : le temps ne s'est pas écoulé
				cloud:advance(600)
				local back = second.enter()
				T.expectNear(back.state.store.left.pay, 900, 0.2)
				T.expectEqual(answer(cloud, second.receipt("a")), "PurchaseGranted")
				T.expectNear(back.state.store.left.pay, 900, 0.2)
				expectClean(cloud)
			end
		)

		T.it("reçu arrivé avant la sauvegarde (achat fait sur la page du jeu) : il l'attend", function()
			local cloud = Cloud.new()
			local shop = open(cloud)
			local player = shop.enter(true)
			local reply = shop.receipt("a")
			T.expectEqual(player.state, nil)
			T.expectEqual(answer(cloud, reply), "PurchaseGranted")
			T.expectEqual(player.state.store.left.pay, 900)
			expectClean(cloud)
		end)

		T.it("joueur absent ou produit inconnu : à représenter, jamais accepté", function()
			local cloud = Cloud.new()
			local shop = open(cloud)
			T.expectEqual(answer(cloud, shop.receipt("a")), "NotProcessedYet")
			shop.enter()
			T.expectEqual(answer(cloud, shop.receipt("b", 999)), "NotProcessedYet")
			T.expectEqual(answer(cloud, shop.receipt("c", 0)), "NotProcessedYet")
			expectClean(cloud)
		end)

		T.it("pack payé deux fois (deux fenêtres ouvertes) : sa réserve est redonnée, il a été payé", function()
			local cloud = Cloud.new()
			local shop = open(cloud)
			local player = shop.enter()
			T.expectEqual(answer(cloud, shop.receipt("a", PRODUCT + 1)), "PurchaseGranted")
			local ok, reason = shop.checkout:buy(player, "pack")
			T.expect(not ok and reason == "owned", "la boutique ne le propose plus")
			T.expectEqual(answer(cloud, shop.receipt("b", PRODUCT + 1)), "PurchaseGranted")
			T.expectEqual(player.state.store.charges.pay, 6)
			expectClean(cloud)
		end)
	end)

	T.describe("Caisse : pays où les objets aléatoires payants sont interdits", function()
		T.it("ni fenêtre d'achat, ni reçu accepté pour ce qui fait gagner plus ; le reste se vend", function()
			local cloud = Cloud.new()
			local shop = open(cloud, { policy = true })
			local player = shop.enter()
			for _, id in { "pay", "party", "vat", "pack" } do
				local ok, reason = shop.checkout:buy(player, id)
				T.expect(not ok and reason == "policy", id)
				cloud:advance(1)
			end
			T.expectEqual(#shop.prompted, 0)
			T.expectEqual(answer(cloud, shop.receipt("a")), "NotProcessedYet")
			T.expectEqual(player.state.store.left.pay, nil)
			T.expect(shop.checkout:buy(player, "shower"))
			T.expectEqual(shop.prompted[1], `product {PRODUCT + 2}`)
			T.expectEqual(answer(cloud, shop.receipt("b", PRODUCT + 2)), "PurchaseGranted")
			expectClean(cloud)
		end)

		T.it("Roblox ne répond pas : interdit en attendant, puis permis dès qu'il répond", function()
			local cloud = Cloud.new()
			local isDown = true
			local shop = open(cloud, {
				policy = function()
					if isDown then
						error("503", 0)
					end
					return false
				end,
			})
			local player = shop.enter()
			T.expectEqual(player.state.store.isAllowed, false)
			T.expect(not shop.checkout:buy(player, "pay"))
			isDown = false
			cloud:advance(70)
			T.expectEqual(player.state.store.isAllowed, true)
			T.expect(shop.checkout:buy(player, "pay"))
			expectClean(cloud)
		end)
	end)

	T.describe("Caisse : passes", function()
		T.it("acheté sur le site : reconnu à l'arrivée ; acheté en jeu : tout de suite ; annulé : rien", function()
			local cloud = Cloud.new()
			local shop = open(cloud, { owns = { [PASS] = true } })
			local player = shop.enter()
			cloud:advance(1)
			T.expect(player.state.store.owned.jars)
			local other = Cloud.new()
			shop = open(other)
			player = shop.enter()
			other:advance(1)
			T.expect(not player.state.store.owned.jars)
			T.expect(shop.checkout:buy(player, "jars"))
			T.expectEqual(shop.prompted[1], `pass {PASS}`)
			shop.finishPass(player, PASS, false)
			T.expect(not player.state.store.owned.jars)
			shop.finishPass(player, PASS, true)
			T.expect(player.state.store.owned.jars)
			T.expectEqual(player.state.wallet.JarShare, 0.5)
			expectClean(cloud)
			expectClean(other)
		end)

		T.it("Roblox ne le lui connaît plus : il est retiré à l'arrivée suivante", function()
			local cloud = Cloud.new()
			local shop = open(cloud)
			local player = shop.enter()
			cloud:advance(1)
			shop.finishPass(player, PASS, true)
			shop.exit(player)
			cloud:advance(2)
			T.expect(saved(cloud).owned.jars)
			player = shop.enter()
			cloud:advance(1)
			T.expect(not player.state.store.owned.jars)
			expectClean(cloud)
		end)
	end)

	T.describe("Caisse : achats simulés", function()
		T.it("en jeu publié, un article sans identifiant ne donne rien, même à un client modifié", function()
			local cloud = Cloud.new()
			local shop = open(cloud, { hasIds = false })
			local player = shop.enter()
			for _, item in shop.Premium.LIST do
				local ok, reason = shop.checkout:buy(player, item.id)
				T.expect(not ok and reason == "soon", item.id)
				T.expect(not shop.checkout:simulate(player, item), item.id)
				cloud:advance(1)
			end
			for _, wrong in { "?", 0, true, {}, "studio-1" } do
				T.expect(not shop.checkout:buy(player, wrong), tostring(wrong))
				cloud:advance(1)
			end
			T.expectEqual(#shop.prompted, 0)
			T.expectEqual(next(player.state.store.left), nil)
			T.expectEqual(next(player.state.store.owned), nil)
			T.expectEqual(#player.state.store.receipts, 0)
			expectClean(cloud)
		end)

		T.it(
			"dans Studio, il se simule par le chemin des vrais reçus ; un article qui a son identifiant, non",
			function()
				local cloud = Cloud.new()
				local shop = open(cloud, { hasIds = false, isStudio = true })
				local player = shop.enter()
				for _, item in shop.Premium.LIST do
					T.expect(shop.checkout:buy(player, item.id), item.id)
					cloud:advance(1)
				end
				local store = player.state.store
				T.expect(store.owned.pack and store.owned.jars and store.owned.pour)
				T.expect(store.left.pay > 0 and store.left.party > 0 and store.left.vat > 0)
				cloud:advance(60)
				T.expectEqual(#saved(cloud).receipts, 5, "les cinq produits, écrits")
				T.expectEqual(#shop.prompted, 0)
				local real = open(Cloud.new(), { isStudio = true })
				T.expect(not real.checkout:simulate({ UserId = 7 }, real.Premium.BY_ID.pay))
				expectClean(cloud)
			end
		)

		T.it("rafale de demandes : une seule fenêtre", function()
			local cloud = Cloud.new()
			local shop = open(cloud)
			local player = shop.enter()
			for _ = 1, 20 do
				shop.checkout:buy(player, "pay")
			end
			T.expectEqual(#shop.prompted, 1)
			expectClean(cloud)
		end)
	end)
end
