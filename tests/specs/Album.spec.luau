local Deep = require("../lib/Deep")

return function(T, Loader)
	local loader = Loader.new()
	local Album = loader:require("src/shared/Album")
	local ArtIds = loader:require("src/shared/ArtIds")
	local Balance = loader:require("src/shared/Balance")
	local Characters = loader:require("src/shared/Characters")
	local Layout = loader:require("src/shared/Layout")
	local Rarity = loader:require("src/shared/Rarity")
	local Collection = loader:require("src/server/Collection")
	local Sim = loader:require("src/server/Sim")
	local OpeningTimes = loader:require("src/client/OpeningTimes")
	local Tics = loader:require("src/client/Tics")

	-- Cette méthode permet de lire un carnet à partir d'attributs écrits à la main.
	local function read(attributes)
		return Album.read(function(name)
			return attributes[name]
		end)
	end

	-- Cette méthode permet de préparer un joueur de la simulation, au kiosque, et de relire son carnet comme le ferait son client.
	local function setup(coins: number)
		local sim = Sim.new(function()
			return 0.5
		end)
		local player = sim:addPlayer(1)
		player.welcome = nil
		player.x, player.z = Layout.SHOPS.kiosk.counter.x, Layout.SHOPS.kiosk.counter.z
		player.wallet.Coins = coins
		local function screen()
			local attributes = table.clone(Collection.describe(player.collection))
			attributes.Slots = player.wallet.Slots
			return read(attributes)
		end
		-- Cette méthode permet de laisser passer le délai entre deux demandes.
		local function rest()
			for _ = 1, 6 do
				sim:step(1 / 30)
			end
			sim:drainEvents()
		end
		return sim, player, screen, rest
	end

	-- Cette méthode permet de trouver la réponse à une demande parmi les événements de la partie.
	local function answers(sim, name: string)
		local list = {}
		for _, event in sim:drainEvents() do
			if event.type == name then
				table.insert(list, event)
			end
		end
		return list
	end

	T.describe("Carnet : ce qu'il réclame", function()
		T.it("une case pour qui attend, seulement si le joueur peut la donner", function()
			local team = "blot,zippy,grumpf,plume"
			local full = { Slots = 4, Team = team, Carnet = "blot=1,zippy=1,grumpf=1,plume=1,krok=1" }
			local album = read(full)
			T.expectEqual(#album.waiting, 1)
			T.expectEqual(Album.call(album, album.slotPrice - 1), nil, "pas de quoi l'acheter")
			T.expectEqual(Album.call(album, album.slotPrice), "buy")
			full.Slots = 5
			T.expectEqual(Album.call(read(full), 0), "place", "une case vide")
			-- Les premières cases arrivent avec leur gribouillis : elles ne servent pas à qui attend
			local early = read({ Slots = 2, Team = "blot,zippy", Carnet = "blot=1,zippy=1,krok=1" })
			T.expectEqual(Album.call(early, 1e6), nil)
			-- Une case vide sans personne à y mettre : rien à faire dans le carnet
			T.expectEqual(Album.call(read({ Slots = 5, Team = team, Carnet = "blot=1" }), 1e6), nil)
		end)
	end)

	T.describe("Carnet : lecture", function()
		T.it("avant la sauvegarde, un carnet vide et rien qui plante", function()
			local album = read({})
			T.expectEqual(album.slots, 1)
			T.expectEqual(album.found, 0)
			T.expectEqual(#album.waiting, 0)
			T.expectEqual(album.price, 1500)
		end)

		T.it("tout ce qu'il lit est surveillé : un étage du beffroi change aussitôt la chance écrite", function()
			local Album = Loader.new():require("src/shared/Album")
			local asked = {}
			Album.read(function(name: string)
				asked[name] = true
				return nil
			end)
			for name in asked do
				T.expect(table.find(Album.FIELDS, name) ~= nil, `{name} n'est pas surveillé`)
			end
			for _, name in Album.FIELDS do
				T.expect(asked[name], `{name} est surveillé pour rien`)
			end
		end)

		T.it("équipe, exemplaires, qui attend, première case vide", function()
			local album = read({
				Slots = 6,
				Team = "blot,zippy,,plume,,krok",
				Carnet = "blot=2,zippy=1,plume=1,krok=1,tako=3,volt=1",
				Pity = 4,
				BoulettesGifted = 1,
			})
			T.expectEqual(album.empty, 3)
			T.expectEqual(album.found, 6)
			T.expectEqual(table.concat(album.waiting, ","), "tako,volt")
			T.expectEqual(album.slotOf.krok, 6)
			T.expectEqual(album.copies.tako, 3)
			T.expect(
				Album.isFree(album, "volt") and not Album.isFree(album, "krok") and not Album.isFree(album, "piko")
			)
			T.expectEqual(album.price, 3500)
			T.expectEqual(album.slotPrice, 6500)
		end)

		T.it("étoiles : gagnées, doublons depuis la dernière, doublons à réunir", function()
			for copies, expected in
				{ [1] = "0 0 1", [2] = "1 0 2", [3] = "1 1 2", [4] = "2 0 4", [8] = "3 0 8", [16] = "4 0 nil" }
			do
				local stars, have, need = Album.progress(copies)
				T.expectEqual(`{stars} {have} {need}`, expected, `{copies} exemplaires`)
			end
		end)

		T.it("les quatre chances écrites sont celles de Balance, et font 100 %", function()
			local texts, total = {}, 0
			for index, rarity in Rarity.LIST do
				T.expectEqual(rarity.odds, Balance.boulettes.rarities[index].odds)
				total += rarity.odds
				table.insert(texts, rarity.chance)
			end
			T.expectNear(total, 1)
			T.expectEqual(table.concat(texts, " "), "60% 30% 9% 1%")
			T.expectEqual(Rarity.percent(0.125), "12.5%")
		end)
	end)

	T.describe("Carnet : encre rapportée", function()
		T.it("celle de chacun, zéro pour qui n'a rien rapporté ou avant la sauvegarde", function()
			T.expectEqual(Album.earned("blot=120,zippy=45", "zippy"), 45)
			T.expectEqual(Album.earned("blot=120", "krok"), 0)
			T.expectEqual(Album.earned(nil, "blot"), 0)
		end)
	end)

	T.describe("Carnet : toucher", function()
		local album = read({ Slots = 3, Team = "blot,zippy,", Carnet = "blot=1,zippy=1,krok=1,volt=1" })

		T.it("une case puis un autocollant, ou l'inverse : le même échange", function()
			local choice, slot, id = Album.touchSlot(album, {}, 1)
			T.expectEqual(slot, nil)
			choice, slot, id = Album.touchSticker(album, choice, "krok")
			T.expectEqual(`{slot} {id}`, "1 krok")
			choice, slot = Album.touchSticker(album, {}, "krok")
			T.expectEqual(slot, nil)
			choice, slot, id = Album.touchSlot(album, choice, 1)
			T.expectEqual(`{slot} {id}`, "1 krok")
			T.expect(not choice.isArmed, "l'échange fait, un autre autocollant ne part pas tout seul")
		end)

		T.it("regarder un autocollant après l'autre n'échange rien", function()
			local choice, slot = {} :: any, nil
			for _, id in { "blot", "krok", "volt", "zippy", "krok", "piko" } do
				choice, slot = Album.touchSticker(album, choice, id)
				T.expectEqual(slot, nil, id)
			end
		end)

		T.it(
			"ni une ombre, ni quelqu'un déjà dans l'équipe, ni une case pas achetée ne partent au serveur",
			function()
				local armed = Album.touchSlot(album, {}, 3)
				local choice, slot = Album.touchSticker(album, armed, "piko")
				T.expectEqual(slot, nil)
				choice, slot = Album.touchSticker(album, choice, "volt")
				T.expectEqual(slot, 3, "l'ombre regardée n'a pas fait oublier la case")
				choice, slot = Album.touchSticker(album, armed, "blot")
				T.expectEqual(slot, nil)
				choice, slot = Album.touchSlot(album, { id = "krok" }, 4)
				T.expectEqual(slot, nil)
				T.expectEqual(choice.slot, 4)
				choice, slot = Album.touchSticker(album, choice, "krok")
				T.expectEqual(slot, nil)
			end
		)

		T.it("au hasard, 20 000 appuis : le serveur n'en refuse aucun chez soi", function()
			local sim, player, screen, rest = setup(1e9)
			local seed = 7
			local function random(count: number): number
				seed = seed * 16807 % 2147483647
				return seed % count + 1
			end
			for _ = 1, 4 do
				sim:buySlot(1)
			end
			for _ = 1, 12 do
				Collection.open(player.collection, sim.random, "any")
			end
			sim:syncTroop(player)
			player.x, player.z = Layout.WORKSHOPS[player.workshop].x, Layout.WORKSHOPS[player.workshop].z
			local choice, asked = {} :: any, 0
			local now = screen()
			for _ = 1, 20000 do
				local slot, id
				if random(2) == 1 then
					choice, slot, id = Album.touchSlot(now, choice, random(now.slots + 1))
				else
					choice, slot, id = Album.touchSticker(now, choice, Characters.LIST[random(#Characters.LIST)].id)
				end
				if slot then
					asked += 1
					local ok, reason = sim:equip(1, slot, id)
					T.expect(ok, `case {slot}, {id} : {reason}`)
					now = screen()
				end
			end
			T.expect(asked > 1000, `{asked} échanges`)
			rest()
		end)
	end)

	T.describe("Réponses du serveur", function()
		T.it("loin de tout : chaque demande reçoit son refus, rien n'est payé", function()
			local sim, player, _, rest = setup(1e6)
			player.x, player.z = 0, 0
			for _, case in { { "boulette", "boulette" }, { "slot", "slot" }, { "equip", "equip" }, { "buy", "buy" } } do
				rest()
				sim:request(1, case[1], if case[1] == "buy" then "pot" else 1, "blot")
				local list = answers(sim, case[2])
				T.expectEqual(#list, 1, case[1])
				T.expect(not list[1].ok and list[1].reason == "far", case[1])
				T.expectEqual(list[1].kind, if case[1] == "buy" then "pot" else nil)
			end
			T.expectEqual(player.wallet.Coins, 1e6)
		end)

		T.it("double appui : une boulette, un seul refus « trop vite », payée une fois", function()
			local sim, player, _, rest = setup(5000)
			rest()
			for _ = 1, 30 do
				sim:request(1, "boulette")
			end
			local list = answers(sim, "boulette")
			T.expectEqual(#list, 2, "une rafale ne multiplie pas les réponses")
			T.expect(list[1].ok and not list[2].ok and list[2].reason == "fast")
			T.expectEqual(player.wallet.Coins, 3500)
			T.expectEqual(player.collection.bought, 1)
		end)

		T.it(
			"le prix du kiosque est celui qu'on paie, même juste après une boulette offerte ouverte sur place",
			function()
				local sim, player, screen, rest = setup(1e6)
				for step = 1, 14 do
					-- L'étiquette d'avant : il a la boutique sous les yeux, et ouvre une boulette offerte
					local before = screen().price
					player.collection.gifts = { "any" }
					rest()
					T.expect(sim:request(1, "gift"), `offerte {step}`)
					local coins, now = player.wallet.Coins, screen().price
					rest()
					answers(sim, "boulette")
					if now ~= before then
						T.expect(not sim:request(1, "boulette", before), "l'ancienne étiquette ne débite rien")
						T.expectEqual(answers(sim, "boulette")[1].reason, "price")
						T.expectEqual(player.wallet.Coins, coins)
						rest()
					end
					T.expect(sim:request(1, "boulette", now), `achetée {step}`)
					T.expectEqual(player.wallet.Coins, coins - now, `payée {step}`)
					answers(sim, "boulette")
				end
			end
		)

		T.it("boulette offerte demandée sans en avoir : un refus, sous le nom que l'écran attend", function()
			local sim, _, _, rest = setup(0)
			rest()
			sim:request(1, "gift")
			local list = answers(sim, "boulette")
			T.expect(#list == 1 and not list[1].ok and list[1].reason == "none")
		end)

		T.it("départ juste après l'achat : la boulette est déjà dans la collection sauvegardée", function()
			local sim, player, _, rest = setup(1500)
			rest()
			sim:request(1, "boulette")
			local result = answers(sim, "boulette")[1]
			T.expectEqual(player.wallet.Coins, 0)
			T.expectEqual(player.collection.copies[result.id], result.copies)
			sim:removePlayer(1)
			T.expectEqual(sim:request(1, "gift"), false)
		end)
	end)

	T.describe("Ouverture et tics", function()
		T.it(
			"sans appui : trois coups à leur heure ; 3 s pour un doublon ordinaire, 4 s pour ce qui compte",
			function()
				T.expectEqual(#OpeningTimes.HITS, 3)
				T.expect(OpeningTimes.HITS[3] < OpeningTimes.LEAP and OpeningTimes.LEAP < OpeningTimes.LAND)
				T.expectEqual(OpeningTimes.hits(0), 0)
				T.expectEqual(OpeningTimes.hits(1), 2)
				T.expectEqual(OpeningTimes.hits(2), 3)
				T.expectNear(OpeningTimes.close(false), 2.95)
				T.expectNear(OpeningTimes.close(true), 3.9)
				local matters = OpeningTimes.matters
				T.expect(
					matters(true, false, 1)
						and matters(false, true, 1)
						and matters(false, false, 3)
						and matters(false, false, 4)
				)
				T.expect(not matters(false, false, 1) and not matters(false, false, 2))
			end
		)

		-- Cette méthode permet de jouer une ouverture image par image avec des appuis aux instants donnés (secondes réelles) ;
		-- renvoie l'instant de chaque coup, du résultat et de la fermeture.
		local function open(presses: { number }, isBig: boolean)
			local close = OpeningTimes.close(isBig)
			local t, clock, hits, seen, next = 0, 0, {}, nil, 1
			while t < close do
				clock += 1 / 60
				t += 1 / 60
				while presses[next] and clock >= presses[next] do
					next += 1
					t = OpeningTimes.press(t, close)
				end
				if OpeningTimes.hits(t) > #hits then
					T.expectEqual(OpeningTimes.hits(t), #hits + 1, "un coup à la fois")
					table.insert(hits, clock)
				end
				seen = seen or if t >= OpeningTimes.LAND then clock else nil
			end
			T.expectEqual(#hits, 3, "toujours trois coups")
			return hits, seen :: number, clock
		end

		T.it(
			"un, deux ou trois appuis : la boulette encaisse à l'instant de l'appui, le reste suit son cours",
			function()
				local free, _, freeEnd = open({}, false)
				T.expectNear(freeEnd, 2.95, 0.03)
				local one = open({ 0.3 }, false)
				T.expectNear(one[1], 0.3, 0.02)
				T.expectNear(one[2] - one[1], free[2] - free[1], 0.03, "sans autre appui, le coup suivant vient seul")
				local two = open({ 0.3, 0.5 }, false)
				T.expectNear(two[2], 0.5, 0.02)
				local three, seen, last = open({ 0.3, 0.45, 0.6 }, false)
				T.expectNear(three[3], 0.6, 0.02)
				T.expect(seen < 1.2 and last < freeEnd - 0.6, `{seen}, {last}`)
			end
		)

		T.it("l'appui de l'achat n'est pas un coup ; le quatrième montre le résultat, le cinquième ferme", function()
			T.expectEqual(OpeningTimes.press(0.05, 2.95), 0.05)
			local hits, seen, last = open({ 0.3, 0.5, 0.7, 0.8, 1.5 }, true)
			T.expectNear(hits[3], 0.7, 0.02)
			T.expectNear(seen, 0.8, 0.02)
			T.expectNear(last, 1.5, 0.02)
		end)

		T.it("rafale : jamais deux coups d'un même appui, et le résultat reste visible", function()
			for _, gap in { 1 / 60, 0.05, 0.1, 0.13, 0.2 } do
				local presses = {}
				for index = 1, 200 do
					presses[index] = index * gap
				end
				local hits, seen, last = open(presses, true)
				T.expect(hits[1] >= OpeningTimes.FALL, "la boulette est tombée")
				T.expect(hits[2] - hits[1] >= 0.07 and hits[3] - hits[2] >= 0.07, `{gap} : coups trop serrés`)
				T.expect(last - seen >= OpeningTimes.SEEN - 0.02, `{gap} : vu {last - seen} s`)
			end
		end)

		T.it(
			"les dix-huit ont un tic, une phrase et toutes leurs images ; un tic part du repos et y revient",
			function()
				for _, character in Deep.new():require("src/shared/Characters").LIST do
					local id = character.id
					T.expect(character.perk and character.every and character.lasts, id)
					for _, name in { character.rest, character.paint, `bords/{id}_repos_bord` } do
						T.expect(ArtIds[name] and ArtIds[name].id ~= "", `{name} : pas envoyée`)
					end
					local move = Tics.MOVES[character.tic]
					T.expect(move, `{id} : tic {character.tic}`)
					for step = 0, 200 do
						local pose = move(step / 200)
						for field, value in pose do
							T.expect(value == value and math.abs(value) < 3, `{id} {field} {value}`)
							if (step == 0 or step == 200) and field ~= "hop" then
								T.expect(math.abs(value) < 0.12, `{id} saute au début ou à la fin : {field} {value}`)
							end
						end
					end
				end
			end
		)

		T.it("boulettes, distributeur et signes : toutes les images sont dans le jeu", function()
			local names = { "decor/distributeur_rempli", "boulettes/boulette_ouverte" }
			for _, shape in { "froissee", "scotchee", "ouverte" } do
				table.insert(names, `boulettes/boulette_{shape}`)
				for _, rarity in Rarity.LIST do
					table.insert(names, `bords/boulette_{shape}_bord_{rarity.id}`)
				end
			end
			for _, name in
				{ "signe_rouge", "signe_bleu", "signe_jaune", "signe_tous", "etoile", "etoile_vide", "carnet" }
			do
				table.insert(names, `interface/{name}`)
			end
			for _, name in names do
				T.expect(ArtIds[name] and ArtIds[name].id ~= "", `{name} : pas envoyée`)
			end
		end)
	end)
end
