local Talk = require("../lib/Talk")
local Cloud = require("../lib/Cloud")

-- Sauvegardes de bout en bout : vrai PlayerSaves, vrai SaveFormat, vraie partie et vrai ProfileStore, sur un faux
-- DataStore partagé par plusieurs serveurs.
return function(T, Loader)
	local STORE, KEY = "PlayerData", "User_7"

	-- Cette méthode permet de lire la sauvegarde enregistrée du joueur 7.
	local function saved(cloud)
		local profile = cloud:peek(STORE, KEY)
		return profile and profile.Data
	end

	-- Cette méthode permet de savoir quel serveur tient le verrou du joueur 7.
	local function owner(cloud): string?
		local profile = cloud:peek(STORE, KEY)
		return profile and profile.MetaData.ActiveSession and profile.MetaData.ActiveSession[2]
	end

	-- Cette méthode permet de connecter le joueur 7 et d'attendre son entrée en jeu ; renvoie aussi l'attente.
	local function enter(cloud, server)
		local player = server:connect(7)
		local seconds = cloud:waitFor(120, "entrée en jeu", function()
			return player.isAnswered
		end)
		T.expect(player.state, `refusé : {player.kicked}`)
		return player, seconds
	end

	-- Cette méthode permet de laisser une sauvegarde de `coins` pièces, verrou rendu, avant un test.
	local function prepare(cloud, coins: number)
		local server = cloud:server(Loader)
		local player = enter(cloud, server)
		player.state.wallet.Coins = coins
		server:disconnect(player)
		cloud:advance(2)
		T.expectEqual(saved(cloud).coins, coins)
		T.expectEqual(owner(cloud), nil, "verrou rendu")
		return server
	end

	-- Cette méthode permet de vérifier qu'aucun fil n'a planté en silence.
	local function expectClean(cloud)
		for _, server in cloud.servers do
			T.expectEqual(#server.errors, 0, server.errors[1])
		end
	end

	T.describe("Sauvegarde du joueur", function()
		T.it("quitter puis revenir sur un autre serveur : la progression est là", function()
			local cloud = Cloud.new()
			local first, second = cloud:server(Loader), cloud:server(Loader)
			local player = enter(cloud, first)
			local wallet = player.state.wallet
			wallet.Ink, wallet.Coins, wallet.PotTier, wallet.BrushTier, wallet.BrushNotch = 77, 4200, 2, 2, 1
			wallet.Slots = 3
			player.state.pagesTurned = 2
			player.state.scenery[1].fill, player.state.scenery[1].spent = 0.5, 25
			player.state.quests.done.sketRamp = true
			player.state.posters.dragon = true
			player.state.welcome = nil
			first:disconnect(player)
			T.expectEqual(first.sim.players[7], nil)
			cloud:advance(2)

			local back = enter(cloud, second)
			for name, value in { Ink = 77, Coins = 4200, PotTier = 2, BrushTier = 2, BrushNotch = 1, Slots = 3 } do
				T.expectEqual(back.state.wallet[name], value, name)
			end
			T.expectEqual(back.state.pagesTurned, 2)
			T.expectEqual(back.state.scenery[1].spent, 25)
			T.expectEqual(Talk.of(back.state, "sket").id, "sketSkates")
			T.expectEqual(back.state.posters.dragon, true)
			T.expectEqual(back.state.welcome, nil)
			T.expectEqual(#back.state.scribbles, 3)
			T.expectEqual(cloud.stores[STORE][KEY].userIds[1], 7, "clé rattachée au joueur (droit à l'oubli)")
			expectClean(cloud)
		end)

		T.it("personne n'agit avant la fin de son chargement", function()
			local cloud = Cloud.new()
			local server = cloud:server(Loader)
			local player = server:connect(7)
			T.expectEqual(server.sim.players[7], nil)
			T.expect(not server.sim:stroke(7, 0, 46, 0, -1), "peindre")
			T.expect(not server.sim:buy(7, "pot"), "acheter")
			T.expectEqual(server.saves:join(player), nil, "une seconde demande ne double rien")
			cloud:advance(1)
			T.expect(server.sim.players[7] == player.state and player.state ~= nil)
			expectClean(cloud)
		end)

		T.it("enregistre toutes les 2 min, sans dépasser les limites de requêtes", function()
			local cloud = Cloud.new()
			local server = cloud:server(Loader)
			local player = enter(cloud, server)
			player.state.wallet.Coins = 50
			cloud:advance(server.PlayerSaves.AUTO_SAVE_SECONDS * 1.6)
			T.expectEqual(saved(cloud).coins, 50, "enregistré pendant la partie")
			T.expectEqual(owner(cloud), server.jobId, "verrou gardé")
			local before = cloud.requests
			cloud:advance(1200)
			local perMinute = (cloud.requests - before) / 20
			T.expect(perMinute > 0.4 and perMinute <= 1, `{perMinute} requêtes par minute`)
			expectClean(cloud)
		end)

		T.it("changement rapide de serveur : le premier rend la main, rien n'est perdu ni doublé", function()
			local cloud = Cloud.new()
			local first, second = cloud:server(Loader), cloud:server(Loader)
			local stuck = enter(cloud, first)
			stuck.state.wallet.Coins = 900
			-- Le premier serveur croit encore le joueur présent
			local player, seconds = enter(cloud, second)
			T.expectEqual(player.state.wallet.Coins, 900, "les pièces non enregistrées ont suivi")
			T.expect(seconds < 15, `{seconds} s d'attente`)
			T.expectEqual(stuck.kicked, first.PlayerSaves.MESSAGES.elsewhere)
			T.expectEqual(first.sim.players[7], nil, "il ne gagne plus rien sur l'ancien")
			T.expectEqual(owner(cloud), second.jobId)
			expectClean(cloud)
		end)

		T.it("verrou d'un serveur planté : repris après une attente bornée", function()
			local cloud = Cloud.new()
			local first, second = cloud:server(Loader), cloud:server(Loader)
			local player = enter(cloud, first)
			player.state.wallet.Coins = 300
			cloud:advance(first.PlayerSaves.AUTO_SAVE_SECONDS * 1.6)
			first:crash()
			local back, seconds = enter(cloud, second)
			T.expectEqual(back.state.wallet.Coins, 300)
			T.expect(seconds > 30 and seconds < second.PlayerSaves.LOAD_SECONDS, `{seconds} s d'attente`)
			expectClean(cloud)
		end)

		T.it("verrou périmé depuis plus de 10 min : repris tout de suite", function()
			local cloud = Cloud.new()
			local first, second = cloud:server(Loader), cloud:server(Loader)
			enter(cloud, first)
			first:crash()
			cloud:advance(700)
			local _, seconds = enter(cloud, second)
			T.expect(seconds < 2, `{seconds} s d'attente`)
		end)

		T.it("serveur dépossédé de son verrou : il n'écrit plus rien et renvoie le joueur", function()
			local cloud = Cloud.new()
			local first, second = cloud:server(Loader), cloud:server(Loader)
			local stale = enter(cloud, first)
			stale.state.wallet.Coins = 111
			-- Plus un message ni une requête ne sort du premier serveur : le second finit par prendre le verrou
			cloud.muted = true
			cloud.fail = function(_, server)
				return if server == first then "502: API Services rejected request" else nil
			end
			local player = enter(cloud, second)
			player.state.wallet.Coins = 222
			cloud.fail = nil
			cloud:waitFor(300, "renvoi du joueur", function()
				return stale.kicked
			end)
			cloud:advance(200)
			T.expectEqual(saved(cloud).coins, 222)
			T.expectEqual(owner(cloud), second.jobId)
			expectClean(cloud)
		end)

		T.it("lecture en échec : plusieurs essais, puis renvoi ; rien n'est écrit", function()
			local cloud = Cloud.new()
			local server = prepare(cloud, 500)
			local writes, requests = cloud.writes, cloud.requests
			cloud.fail = function()
				return "502: API Services rejected request"
			end
			local player = server:connect(7)
			local seconds = cloud:waitFor(120, "renvoi du joueur", function()
				return player.kicked
			end)
			T.expectEqual(player.kicked, server.PlayerSaves.MESSAGES.failed)
			T.expectEqual(player.state, nil)
			T.expectEqual(server.sim.players[7], nil)
			T.expect(cloud.requests - requests >= 5, `{cloud.requests - requests} essais`)
			T.expect(seconds < 100, `{seconds} s`)
			cloud.fail = nil
			cloud:advance(60)
			T.expectEqual(cloud.writes, writes, "aucune écriture, même une fois le service revenu")
			T.expectEqual(enter(cloud, server).state.wallet.Coins, 500, "il retrouve tout ensuite")
			expectClean(cloud)
		end)

		T.it("lecture en échec passager : le joueur entre avec sa vraie sauvegarde", function()
			local cloud = Cloud.new()
			local server = prepare(cloud, 500)
			local left = 3
			cloud.fail = function()
				left -= 1
				return if left >= 0 then "500: InternalServerError" else nil
			end
			T.expectEqual(enter(cloud, server).state.wallet.Coins, 500)
		end)

		T.it("écriture en échec pendant la partie, puis reprise : rien ne manque", function()
			local cloud = Cloud.new()
			local server = cloud:server(Loader)
			local player = enter(cloud, server)
			cloud.fail = function()
				return "502: API Services rejected request"
			end
			player.state.wallet.Coins = 640
			cloud:advance(server.PlayerSaves.AUTO_SAVE_SECONDS * 2)
			T.expectEqual(saved(cloud).coins, nil)
			T.expect(player.isHere and not player.kicked, "il continue de jouer")
			cloud.fail = nil
			cloud:advance(server.PlayerSaves.AUTO_SAVE_SECONDS * 1.2)
			T.expectEqual(saved(cloud).coins, 640)
			expectClean(cloud)
		end)

		T.it(
			"écriture en échec au départ : un retour immédiat sur le même serveur attend le dernier enregistrement",
			function()
				local cloud = Cloud.new()
				local server = cloud:server(Loader)
				local player = enter(cloud, server)
				player.state.wallet.Coins = 800
				local failing = true
				cloud.fail = function()
					return if failing then "502: API Services rejected request" else nil
				end
				server:disconnect(player)
				-- Le service revient entre deux essais du dernier enregistrement : une lecture immédiate passerait devant
				cloud:advance(5)
				failing = false
				local back = enter(cloud, server)
				T.expectEqual(back.state.wallet.Coins, 800)
				T.expectEqual(next(server.saves.unsaved), nil)
				expectClean(cloud)
			end
		)

		T.it("départ pendant le chargement : aucun fantôme, verrou rendu, sauvegarde intacte", function()
			local cloud = Cloud.new()
			local server = prepare(cloud, 70)
			local player = server:connect(7)
			server:disconnect(player)
			cloud:advance(5)
			T.expect(player.isAnswered and not player.state and not player.kicked)
			T.expectEqual(server.sim.players[7], nil)
			T.expectEqual(next(server.saves.sessions), nil)
			T.expectEqual(next(server.saves.loading), nil)
			T.expectEqual(owner(cloud), nil)
			T.expectEqual(saved(cloud).coins, 70)
			expectClean(cloud)
		end)

		T.it("départ pendant le chargement puis retour immédiat : il entre normalement", function()
			local cloud = Cloud.new()
			local server = prepare(cloud, 70)
			server:disconnect(server:connect(7))
			local player, seconds = enter(cloud, server)
			T.expectEqual(player.state.wallet.Coins, 70)
			T.expect(seconds < 5, `{seconds} s`)
			expectClean(cloud)
		end)

		T.it("même compte connecté deux fois au même serveur : la nouvelle connexion reprend la partie", function()
			local cloud = Cloud.new()
			local server = cloud:server(Loader)
			local old = enter(cloud, server)
			old.state.wallet.Coins = 12
			local player = enter(cloud, server)
			T.expectEqual(player.state.wallet.Coins, 12)
			server:disconnect(old)
			T.expect(server.sim.players[7] == player.state, "le départ de l'ancien ne retire pas le nouveau")
			expectClean(cloud)
		end)

		T.it("fermeture du serveur : tous enregistrés, verrous rendus, en moins de 30 s", function()
			local cloud = Cloud.new()
			local server = cloud:server(Loader)
			local players = {}
			for id = 1, 12 do
				players[id] = server:connect(id)
			end
			cloud:advance(2)
			for id, player in players do
				player.state.wallet.Coins = id * 10
			end
			-- Un joueur arrive à l'instant de la fermeture
			local late = server:connect(99)
			-- Une première requête sur deux échoue
			local count = 0
			cloud.fail = function()
				count += 1
				return if count <= 12 and count % 2 == 0 then "502: API Services rejected request" else nil
			end
			local seconds = server:shutdown()
			T.expect(seconds < 30, `{seconds} s`)
			for id = 1, 12 do
				local profile = cloud:peek(STORE, "User_" .. id)
				T.expectEqual(profile.Data.coins, id * 10, `joueur {id}`)
				T.expectEqual(profile.MetaData.ActiveSession, nil, `verrou {id}`)
				T.expectEqual(server.sim.players[id], nil)
			end
			T.expectEqual(late.state, nil, "personne n'entre pendant la fermeture")
			local lateProfile = cloud:peek(STORE, "User_99")
			T.expect(not lateProfile or lateProfile.MetaData.ActiveSession == nil, "aucun verrou oublié")
			expectClean(cloud)
		end)

		T.it("sauvegarde d'une version plus récente : renvoi, contenu intact, verrou rendu", function()
			local cloud = Cloud.new()
			local server = prepare(cloud, 70)
			local profile = cloud:peek(STORE, KEY)
			profile.Data = { version = 999, treasure = { 1, 2, 3 } }
			cloud:poke(STORE, KEY, profile)
			local player = server:connect(7)
			cloud:advance(5)
			T.expectEqual(player.kicked, server.PlayerSaves.MESSAGES.newer)
			T.expectEqual(saved(cloud).version, 999)
			T.expectEqual(#saved(cloud).treasure, 3)
			T.expectEqual(saved(cloud).coins, nil)
			T.expectEqual(owner(cloud), nil)
			expectClean(cloud)
		end)

		T.it("clé au contenu inconnu : jamais de partie neuve à la place, même au retour suivant", function()
			local cloud = Cloud.new()
			local server = cloud:server(Loader)
			cloud:poke(STORE, KEY, { something = "else" })
			for _ = 1, 2 do
				local player = server:connect(7)
				cloud:advance(5)
				T.expectEqual(player.kicked, server.PlayerSaves.MESSAGES.unreadable)
				T.expectEqual(server.sim.players[7], nil)
			end
			T.expectEqual(owner(cloud), nil)
			expectClean(cloud)
		end)

		T.it("Studio sans accès aux DataStores : on joue en mémoire, la console le dit", function()
			local cloud = Cloud.new()
			cloud.fail = function()
				return "403: Cannot write to DataStore from studio if API access is not enabled."
			end
			local server = cloud:server(Loader, { studio = true })
			local player = enter(cloud, server)
			player.state.wallet.Coins = 33
			server:disconnect(player)
			cloud:advance(1)
			T.expectEqual(enter(cloud, server).state.wallet.Coins, 33, "gardé tant que le serveur tourne")
			T.expectEqual(cloud.writes, 0)
			local said = false
			for _, line in server.log do
				said = said or string.find(line, "data will not be saved", 1, true) ~= nil
			end
			T.expect(said, table.concat(server.log, "\n"))
			T.expect(server:shutdown() < 1)
			expectClean(cloud)
		end)
	end)
end
