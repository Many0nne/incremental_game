local Deep = require("../lib/Deep")

return function(T, Loader)
	local loader = Loader.new()
	-- Sans monstres : ils ont leurs propres tests (Monsters.spec)
	table.clear(loader:require("src/shared/Species").PAGES)
	local ArtIds = loader:require("src/shared/ArtIds")
	local Balance = loader:require("src/shared/Balance")
	local Characters = loader:require("src/shared/Characters")
	local Layout = loader:require("src/shared/Layout")
	local Upgrades = loader:require("src/shared/Upgrades")
	local Collection = loader:require("src/server/Collection")
	local Page = loader:require("src/server/Page")
	local Sim = loader:require("src/server/Sim")
	local career = loader:require("tools/balance/career")
	local config = loader:require("tools/balance/config")

	local RARITIES = Balance.boulettes.rarities
	local SURE_AFTER = Balance.boulettes.sureAfter

	-- Cette méthode permet d'obtenir un hasard reproductible et bien réparti (Park-Miller) lorsqu'un test tire beaucoup.
	local function dice(seed: number)
		return function(): number
			seed = seed * 16807 % 2147483647
			return (seed - 1) / 2147483646
		end
	end

	-- Cette méthode permet de créer une collection avec ses `slots` premières cases.
	local function newCollection(slots: number)
		local collection = Collection.new()
		Collection.fill(collection, slots)
		return collection
	end

	-- Cette méthode permet de préparer un joueur riche, debout au kiosque, ou devant son atelier (`isHome`).
	local function atPlace(coins: number, isHome: boolean?)
		local sim = Sim.new(dice(5))
		local player = sim:addPlayer(1)
		player.welcome = nil
		local spot = if isHome then Layout.workshop(player.workshop) else Layout.SHOPS.kiosk.counter
		player.x, player.z = spot.x, spot.z
		player.wallet.Coins = coins
		sim:step(1 / 30)
		sim:drainEvents()
		return sim, player
	end

	-- Cette méthode permet de vérifier un refus : sa raison, et rien de changé chez le joueur.
	local function expectRefused(player, reason: string, ask: () -> (boolean, string?))
		local function snapshot(): string
			local wallet, collection = player.wallet, player.collection
			local copies = {}
			for _, character in Characters.LIST do
				table.insert(copies, collection.copies[character.id] or 0)
			end
			return table.concat({
				wallet.Coins,
				wallet.Slots,
				table.concat(collection.team, ","),
				table.concat(copies, ","),
				collection.pity,
				collection.bought,
				#collection.gifts,
				#player.scribbles,
			}, "|")
		end
		local before = snapshot()
		local ok, why = ask()
		T.expectEqual(ok, false, reason)
		T.expectEqual(why, reason)
		T.expectEqual(snapshot(), before, "rien ne change")
	end

	T.describe("Gribouillis en données", function()
		T.it("le coup de chacun se dit en six mots au plus, avec les nombres du jeu", function()
			for _, character in Characters.LIST do
				local _, words = string.gsub(character.move, "%S+", "")
				T.expect(words >= 3 and words <= 6, `{character.id} : {words} mots`)
				T.expect(
					not string.find(character.move, "[{}]") and not string.find(character.move, "nil"),
					character.move
				)
				local count = (Balance.moves :: any)[character.id].count
				-- La vague de Splaf traverse toute la page : ses douze dessins sont un plafond, pas une promesse
				local isSaid = character.id == "splaf" or string.find(character.move, tostring(count)) ~= nil
				T.expect(not count or isSaid, character.move)
			end
		end)

		T.it("seize, chacun avec un nom, une rareté, une famille ; ceux du présentoir ont leurs images", function()
			local Characters = require("../lib/Deep").closed():require("src/shared/Characters")
			T.expectEqual(#Characters.LIST, 16)
			local count, seen = {}, {}
			for _, character in Characters.LIST do
				T.expect(not seen[character.id], `{character.id} en double`)
				seen[character.id] = true
				T.expect(Collection.RANKS[character.rarity], `{character.id} : rareté`)
				T.expect(character.name and character.family and character.height, character.id)
				T.expect(character.ink == nil or (character.ink >= 1 and character.ink <= 3), character.id)
				count[character.rarity] = (count[character.rarity] or 0) + 1
			end
			for _, id in Balance.slots.starters do
				local style = Characters.BY_ID[id]
				T.expect(ArtIds[style.rest].id ~= "" and ArtIds[style.paint].id ~= "", `{id} : images`)
			end
			for rank, expected in { 5, 5, 4, 2 } do
				T.expectEqual(count[RARITIES[rank].id], expected, RARITIES[rank].id)
			end
		end)

		T.it("six de plus attendent leur zone, au complet, sans que le jeu les connaisse", function()
			local closed = require("../lib/Deep").closed()
			local Characters, Collection =
				closed:require("src/shared/Characters"), closed:require("src/server/Collection")
			local ids = {}
			for _, character in Characters.COMING do
				table.insert(ids, character.id)
				T.expectEqual(Characters.BY_ID[character.id], nil, `{character.id} : ni sauvegarde, ni équipe`)
				T.expect(Collection.RANKS[character.rarity], `{character.id} : rareté`)
				T.expect((Balance.moves :: any)[character.id], `{character.id} : réglages de son coup`)
				T.expect(ArtIds[character.rest] and ArtIds[character.paint], `{character.id} : images`)
				T.expect(character.perk and character.tic and character.height == 5, character.id)
			end
			T.expectEqual(table.concat(ids, " "), "meduz splaf vrill ouate bizou flash")
			T.expectEqual(#Characters.LIST + #ids, 22)
			-- Boulettes par milliers, au hasard comme offertes : jamais l'un d'eux
			local random = dice(8)
			local collection = Collection.new()
			for index = 1, 4000 do
				local won = Collection.open(collection, random, if index % 5 == 0 then "aquarelle" else nil)
				T.expect(not table.find(ids, won.id), won.id)
			end
			T.expectEqual(Collection.found(collection), 16, "le carnet se remplit sans eux")
			T.expectEqual(closed:require("src/shared/Upgrades").MAX_SLOTS, 16, "ni case de plus")
		end)

		-- Le même jeu, The Deep End ouverte à 14
		local deep = Deep.new()
		local Open = deep:require("src/server/Collection")

		T.it("quatorze sans aucun néon : la porte de The Deep End n'attend jamais une chance à 1 %", function()
			local count = 0
			for _, character in deep:require("src/shared/Characters").LIST do
				count += if character.rarity ~= "neon" and not character.zone then 1 else 0
			end
			T.expect(count >= Deep.NEED, `{count} sans néon`)
			-- Le pire hasard, néons refusés : la garantie contre les doublons les donne tous
			for seed = 1, 40 do
				local collection, random = Open.new(), dice(seed)
				Open.fill(collection, 1)
				local bought = 0
				while Open.found(collection) < Deep.NEED and bought < 200 do
					bought += 1
					Open.open(collection, function()
						return math.min(random(), 0.98)
					end)
				end
				T.expect(not collection.copies.volt and not collection.copies.megalo)
				T.expectEqual(Open.found(collection), Deep.NEED, `graine {seed}, {bought} boulettes`)
			end
		end)

		T.it(
			"ceux de The Deep End ne sortent pas zone fermée, même d'une boulette offerte ; ouverte, vingt et un en tout",
			function()
				local random, closed = dice(8), { downtown = true, docks = true, fair = true, hill = true }
				local collection = Open.new()
				for index = 1, 4000 do
					local gift = if index % 5 == 0
						then "aquarelle"
						elseif index % 7 == 0 then "neon"
						elseif index % 11 == 0 then "any"
						else nil
					local won = Open.open(collection, random, gift, closed)
					T.expect(deep:require("src/shared/Characters").BY_ID[won.id].zone == nil, won.id)
				end
				T.expectEqual(Open.found(collection), 16)
				T.expect(
					not deep:require("src/shared/Upgrades").promisesNew(collection.copies, closed),
					"plus rien à promettre"
				)
				local open = table.clone(closed)
				open.deep = true
				T.expect(deep:require("src/shared/Upgrades").promisesNew(collection.copies, open), "Méduz est promise")
				local fresh = {}
				for _, rarity in { "aquarelle", "aquarelle", "aquarelle", "feutre", "neon" } do
					local won = Open.open(collection, random, rarity, open)
					T.expect(won.isNew and won.rarity == rarity, `{won.id} pour {rarity}`)
					table.insert(fresh, won.id)
				end
				table.sort(fresh)
				T.expectEqual(table.concat(fresh, " "), "bizou meduz ouate splaf vrill")
				T.expectEqual(Open.found(collection), 21)
				T.expectEqual(deep:require("src/shared/Upgrades").MAX_SLOTS, 21)
			end
		)

		T.it("Flash n'existe nulle part tant que la cité est fermée ou absente ; ouverte, il sort", function()
			-- The Deep End seule, comme hors de Studio ; puis la cité installée mais fermée, comme dans Studio
			for _, name in { "new", "sky" } do
				local loader = Deep[name]()
				local list = loader:require("src/shared/Characters")
				T.expectEqual(list.BY_ID.flash, nil, name)
				T.expectEqual(#list.LIST, 21, name)
				T.expectEqual(#list.COMING, 1, name)
				local rules, collection, random = loader:require("src/server/Collection"), nil, dice(3)
				collection = rules.new()
				local open = { downtown = true, docks = true, fair = true, hill = true, deep = true, sky = true }
				for index = 1, 3000 do
					T.expect(rules.open(collection, random, if index % 3 == 0 then "neon" else nil, open).id ~= "flash")
				end
				T.expectEqual(rules.found(collection), 21, name)
			end
			local loader = Deep.city()
			T.expectEqual(#loader:require("src/shared/Characters").LIST, 22)
			local rules = loader:require("src/server/Collection")
			local collection = rules.new()
			for _, id in { "volt", "megalo", "splaf" } do
				collection.copies[id] = 1
			end
			T.expect(rules.open(collection, dice(3), "neon", { deep = true }).id ~= "flash", "pas avant la cité")
			T.expectEqual(rules.open(collection, dice(3), "neon", { deep = true, sky = true }).id, "flash")
		end)

		T.it("dix-huit sans aucun néon dès The Deep End, pour les 17 de la cité : une place d'avance", function()
			local need = deep:require("src/shared/Sky").NEED
			local open = { deep = true }
			local count = 0
			for _, character in deep:require("src/shared/Characters").LIST do
				count += if character.rarity ~= "neon" and (not character.zone or open[character.zone]) then 1 else 0
			end
			T.expectEqual(count, need + 1)
			-- Le pire hasard, néons refusés : la garantie contre les doublons mène à 17
			for seed = 1, 40 do
				local collection, random, bought = Open.new(), dice(seed), 0
				Open.fill(collection, 1)
				while Open.found(collection) < need and bought < 200 do
					bought += 1
					Open.open(collection, function()
						return math.min(random(), 0.98)
					end, nil, open)
				end
				T.expectEqual(Open.found(collection), need, `graine {seed}, {bought} boulettes`)
			end
		end)

		T.it("dans la partie, ce sont les zones du joueur qui comptent", function()
			local Rules = deep:require("src/server/Sim")
			for _, isOpen in { false, true } do
				local sim = Rules.new(dice(2))
				local player = sim:addPlayer(1)
				for _, character in deep:require("src/shared/Characters").LIST do
					player.collection.copies[character.id] = if character.zone then nil else 1
				end
				player.zones.deep = isOpen or nil
				Open.give(player.collection, "aquarelle")
				sim:openGift(1)
				local fresh = 0
				for _, character in deep:require("src/shared/Characters").LIST do
					fresh += if character.zone and player.collection.copies[character.id] then 1 else 0
				end
				T.expectEqual(fresh, if isOpen then 1 else 0)
			end
		end)

		T.it("mêmes rareté et couleur que dans le simulateur du document", function()
			for index, character in Characters.LIST do
				local model = config.characters[index]
				-- Il s'arrête aux quatorze premiers ; la suite y est supposée
				if index > 14 then
					break
				end
				T.expectEqual(character.id, model.id)
				T.expectEqual(Collection.RANKS[character.rarity], model.rarity, character.id)
				T.expectEqual(character.ink, model.color, character.id)
			end
		end)

		T.it("un de plus s'ajoute dans la table, sans toucher aux règles", function()
			local other = require("../lib/Deep").closed()
			local list = other:require("src/shared/Characters")
			local new = { id = "new", name = "New", rarity = "neon", ink = 1, family = "peintre", height = 5 }
			table.insert(list.LIST, new)
			list.BY_ID.new = new
			local rules = other:require("src/server/Collection")
			T.expectEqual(other:require("src/shared/Upgrades").MAX_SLOTS, 17)
			local collection = rules.new()
			rules.fill(collection, 1)
			for _ = 1, 16 do
				rules.open(collection, dice(3), "any")
			end
			T.expect(collection.copies.new, "trouvé dans une boulette")
		end)
	end)

	T.describe("Prix", function()
		T.it("cases : toujours en hausse, jamais le double de la précédente passé la 5e", function()
			for slot = 2, Upgrades.MAX_SLOTS do
				local price, before = Upgrades.slotPrice(slot) :: number, Upgrades.slotPrice(slot - 1) :: number
				T.expect(price > before, `case {slot}`)
				T.expect(slot <= 5 or price < before * 2, `case {slot} : {before} puis {price}`)
			end
			T.expectEqual(Upgrades.slotPrice(5), 2400)
			T.expectEqual(Upgrades.slotPrice(Upgrades.MAX_SLOTS + 1), nil)
		end)

		T.it("boulettes : le prix suit les gribouillis trouvés, ni les doublons ni les achats", function()
			local copies, last = {}, 0
			T.expectEqual(Upgrades.boulettePrice({}), Upgrades.boulettePrice({ blot = 1 }), "dès le départ")
			for found, character in Characters.LIST do
				copies[character.id] = 1
				local price = Upgrades.boulettePrice(copies)
				T.expect(price >= last, `{found} trouvés`)
				copies[character.id] = 9
				T.expectEqual(Upgrades.boulettePrice(copies), price, "huit doublons plus tard")
				last = price
			end
			T.expectEqual(last, Balance.boulettes.prices[#Balance.boulettes.prices])
		end)
	end)

	T.describe("Boulettes", function()
		T.it("100 000 tirages : les chances annoncées à 0,5 point près, et jamais 12 de suite sans rien", function()
			local collection, random = newCollection(1), dice(41)
			local count, rolled, sure, streak, longest, pity = {}, 0, 0, 0, 0, 0
			for _ = 1, 100000 do
				local result = Collection.open(collection, random)
				if result.isSure then
					sure += 1
				else
					rolled += 1
					count[result.rarity] = (count[result.rarity] or 0) + 1
				end
				streak = if Collection.RANKS[result.rarity] >= 3 then 0 else streak + 1
				longest = math.max(longest, streak)
				pity = math.max(pity, collection.pity)
			end
			local shares = {}
			for _, rarity in RARITIES do
				local share = count[rarity.id] / rolled
				table.insert(shares, string.format("%s %.2f %%", rarity.id, share * 100))
				T.expect(math.abs(share - rarity.odds) <= 0.005, `{rarity.id} : {share}`)
			end
			print(
				string.format(
					"  boulettes : %s ; garanties %.2f %% ; %d de suite au plus sans aquarelle",
					table.concat(shares, ", "),
					sure / 1000,
					longest
				)
			)
			T.expectEqual(longest, SURE_AFTER - 1)
			T.expect(pity < SURE_AFTER)
		end)

		T.it("la même graine rejoue les mêmes tirages", function()
			local first, second = {}, {}
			for _, list in { first, second } do
				local collection, random = newCollection(1), dice(9)
				for _ = 1, 200 do
					table.insert(list, Collection.open(collection, random).id)
				end
			end
			T.expectEqual(table.concat(first, ","), table.concat(second, ","))
		end)

		T.it(
			"après deux doublons, la suivante est nouvelle, sans jamais promettre un néon ; tout trouvé, plus de promesse",
			function()
				for seed = 1, 200 do
					local collection, random = newCollection(1), dice(seed)
					local doubles, opened = 0, 0
					while Upgrades.promisesNew(collection.copies) do
						local result = Collection.open(collection, random)
						opened += 1
						local isPromised = doubles >= Balance.boulettes.newAfter and not result.isSure
						T.expect(result.isNew or not isPromised, `graine {seed}, boulette {opened}`)
						doubles = if result.isNew then 0 else doubles + 1
					end
					T.expect(opened <= 36, `graine {seed} : {opened} boulettes pour les douze premiers`)
				end
				-- Il ne manque que les néons : un tirage à zéro reste un crayon
				local collection = newCollection(1)
				for _, character in Characters.LIST do
					collection.copies[character.id] = if character.rarity == "neon" then nil else 1
				end
				for _ = 1, 5 do
					local result = Collection.open(collection, function()
						return 0
					end)
					T.expectEqual(result.rarity, "crayon")
				end
			end
		)

		T.it("un doublon, puis un nouveau : quel que soit le nombre trouvé, et le carnet le dit", function()
			local own = require("../lib/Deep").new()
			local Rules, Album = own:require("src/server/Collection"), own:require("src/shared/Album")
			local List = own:require("src/shared/Characters").LIST
			-- Un tirage à zéro : un crayon déjà trouvé, tant que rien n'est promis
			local function zero(): number
				return 0
			end
			for found = 5, 13 do
				local collection, left = Rules.new(), found
				for _, character in List do
					if left > 0 and character.rarity ~= "neon" and not character.zone then
						collection.copies[character.id], left = 1, left - 1
					end
				end
				-- Cette méthode permet de lire la promesse écrite dans le carnet.
				local function promise(): string
					return Album.promise(Album.read(function(name: string): any
						return if name == "Zones" then "downtown" else Rules.describe(collection)[name]
					end))
				end
				T.expectEqual(promise(), "Double? Next is NEW!")
				T.expect(not Rules.open(collection, zero, nil, { downtown = true }).isNew, `{found} trouvés`)
				T.expectEqual(promise(), "Next one is NEW!")
				T.expect(Rules.open(collection, zero, nil, { downtown = true }).isNew, `{found} trouvés, la suivante`)
			end
		end)

		T.it("la douzième de suite sans aquarelle ni néon en est une, et le compteur repart", function()
			local collection = newCollection(1)
			-- Tous trouvés : la garantie contre les doublons ne s'en mêle pas
			for _, character in Characters.LIST do
				collection.copies[character.id] = 1
			end
			-- Un tirage à zéro donne toujours un crayon : seule la garantie peut faire mieux
			local function worst(): number
				return 0
			end
			for index = 1, SURE_AFTER - 1 do
				T.expectEqual(Collection.open(collection, worst).rarity, "crayon")
				T.expectEqual(collection.pity, index)
			end
			local result = Collection.open(collection, worst)
			T.expectEqual(result.rarity, "aquarelle")
			T.expect(result.isSure)
			T.expectEqual(collection.pity, 0)
		end)

		T.it(
			"offerte : toujours un nouveau tant qu'il en reste, quelle que soit la graine ; ensuite un doublon",
			function()
				-- Sans zone ouverte : ceux qui vivent derrière une porte ne sortent pas
				local reachable = 0
				for _, character in Characters.LIST do
					reachable += if Characters.isOut(character, nil) then 1 else 0
				end
				T.expectEqual(reachable, 16)
				for seed = 1, 200 do
					local collection, random = newCollection(1), dice(seed)
					for index = 1, reachable - 1 do
						T.expect(Collection.open(collection, random, "any").isNew, `graine {seed}, boulette {index}`)
						T.expect(collection.pity < SURE_AFTER)
					end
					T.expect(not Collection.open(collection, random, "any").isNew)
				end
			end
		)

		T.it(
			"offerte avec une rareté promise : elle est tenue ; complète, on passe à la plus rare suivante",
			function()
				local collection, random = newCollection(1), dice(2)
				for _ = 1, 5 do
					T.expectEqual(Collection.open(collection, random, "feutre").rarity, "feutre")
				end
				T.expectEqual(Collection.open(collection, random, "feutre").rarity, "aquarelle")
			end
		)

		T.it(
			"offerte à la douzième, aquarelles et néons tous trouvés : un nouveau, et la garantie reste due",
			function()
				local collection = newCollection(1)
				for _, character in Characters.LIST do
					if Collection.RANKS[character.rarity] >= 3 then
						collection.copies[character.id] = 1
					end
				end
				collection.pity = SURE_AFTER - 1
				T.expect(Collection.open(collection, dice(1), "any").isNew)
				T.expectEqual(collection.pity, SURE_AFTER - 1)
				T.expect(Collection.open(collection, dice(1)).isSure)
			end
		)

		T.it("doublons : une étoile au 1er, 3e, 7e et 15e, chacune +10 % de vitesse", function()
			local at = { [1] = 0, [2] = 1, [3] = 1, [4] = 2, [7] = 2, [8] = 3, [15] = 3, [16] = 4, [500] = 4 }
			local collection = newCollection(1)
			for copies, stars in at do
				T.expectEqual(Upgrades.stars(copies), stars, `{copies} exemplaires`)
				collection.copies.blot = copies
				T.expectNear(Collection.power(collection, "blot"), 1 + 0.1 * stars)
			end
			-- Un tirage à zéro donne toujours Blot, le premier crayon
			collection.copies.blot = 1
			local result = Collection.open(collection, function()
				return 0
			end)
			T.expect(not result.isNew and result.hasStar and result.stars == 1 and result.copies == 2)
			T.expectEqual(table.concat(collection.team, ","), "blot", "un seul exemplaire dans la troupe")
		end)
	end)

	T.describe("Cases et équipe", function()
		T.it("les cases 2 à 4 amènent Zippy, Grumpf puis Plume ; la 5e est vide", function()
			local sim, player = atPlace(1e9)
			for slot = 2, 4 do
				local expected = ({ "blot", "zippy", "grumpf", "plume" })[slot]
				local coins = player.wallet.Coins
				-- Par le présentoir ou par la demande du carnet : la même case, au même prix
				T.expect(if slot == 3 then sim:buySlot(1) else sim:buy(1, "scribble"))
				T.expectEqual(coins - player.wallet.Coins, Balance.slots.prices[slot])
				T.expectEqual(player.collection.team[slot], expected)
				T.expectEqual(player.scribbles[slot].id, expected)
			end
			T.expect(sim:buySlot(1))
			T.expectEqual(player.wallet.Slots, 5)
			T.expectEqual(player.collection.team[5], "")
			T.expectEqual(#player.scribbles, 4, "personne dans la case vide")
			for index = 1, 28 do
				for other = 1, index - 1 do
					local x, z = Layout.followOffset(index)
					local otherX, otherZ = Layout.followOffset(other)
					T.expect((x - otherX) ^ 2 + (z - otherZ) ^ 2 > 3 ^ 2, `places {index} et {other}`)
				end
			end
		end)

		T.it(
			"case dont on a déjà le gribouillis : elle compte, plus un exemplaire, donc une étoile ; annoncée telle quelle",
			function()
				for _, case in
					{
						{ copies = nil, gift = "new", after = 1, stars = 0 },
						{ copies = 1, gift = "star", after = 2, stars = 1 },
						{ copies = 2, gift = "more", after = 3, stars = 1 },
					}
				do
					for _, way in { "slot", "buy" } do
						local sim, player = atPlace(1e9)
						player.collection.copies.zippy = case.copies
						sim:drainEvents()
						T.expect(if way == "slot" then sim:buySlot(1) else sim:buy(1, "scribble"))
						T.expectEqual(player.collection.copies.zippy, case.after, way)
						T.expectEqual(Upgrades.stars(player.collection.copies.zippy), case.stars)
						T.expectEqual(player.collection.team[2], "zippy")
						for _, event in sim:drainEvents() do
							if event.type == "slot" then
								T.expectEqual(event.gift, case.gift)
								T.expectEqual(event.starter, "zippy")
							end
						end
					end
				end
				-- Déjà placé à la main : un autre prend la case, et Zippy gagne quand même son étoile
				local sim, player = atPlace(1e9)
				player.collection.copies.zippy = 1
				T.expect(Collection.equip(player.collection, 1, "zippy"))
				T.expect(sim:buySlot(1))
				T.expectEqual(table.concat(player.collection.team, ","), "zippy,blot")
				T.expectEqual(player.collection.copies.zippy, 2)
				-- Une case vide est annoncée vide
				player.wallet.Slots = 4
				sim:syncTroop(player)
				sim:drainEvents()
				T.expect(sim:buySlot(1))
				for _, event in sim:drainEvents() do
					T.expectEqual(event.gift, if event.type == "slot" then "empty" else nil)
				end
			end
		)

		T.it(
			"Zippy déjà trouvé attend sa case, sans exemplaire de plus ; déjà placé, un autre la prend",
			function()
				local collection = newCollection(1)
				collection.copies.zippy = 1
				Collection.fill(collection, 2)
				T.expectEqual(collection.team[2], "zippy")
				T.expectEqual(collection.copies.zippy, 1)

				collection = newCollection(1)
				collection.copies.zippy = 1
				T.expect(Collection.equip(collection, 1, "zippy"))
				Collection.fill(collection, 2)
				T.expectEqual(table.concat(collection.team, ","), "zippy,blot")
			end
		)

		T.it("un nouveau prend la case vide ; sans case libre, il attend", function()
			local collection = newCollection(5)
			local first = Collection.open(collection, dice(3), "feutre")
			T.expectEqual(collection.team[5], first.id)
			local second = Collection.open(collection, dice(4), "feutre")
			T.expect(not table.find(collection.team, second.id))
			T.expectEqual(collection.copies[second.id], 1)
		end)

		T.it("échange : l'ancien lâche son dessin, le nouveau entre dans la troupe, à sa place", function()
			local sim, player = atPlace(0, true)
			player.wallet.Slots = 4
			sim:syncTroop(player)
			player.collection.copies.volt = 2
			local blot, zippy = player.scribbles[1], player.scribbles[2]
			local item = player.page.items[1]
			item.claims, blot.target = 1, item
			T.expect(sim:equip(1, 1, "volt"))
			T.expectEqual(item.claims, 0, "le dessin est libéré")
			T.expectEqual(player.scribbles[1].id, "volt")
			T.expectNear(player.scribbles[1].power, 1.1)
			T.expectEqual(player.scribbles[2], zippy, "les autres continuent")
			T.expectEqual(player.collection.copies.blot, 1, "Blot reste dans le carnet")
			T.expect(sim:equip(1, 1, "blot"), "et peut revenir")
		end)

		T.it("résumé publié : à jour après chaque changement", function()
			local collection = newCollection(5)
			T.expectEqual(Collection.describe(collection).Team, "blot,zippy,grumpf,plume,")
			T.expectEqual(Collection.describe(collection).Carnet, "blot=1,zippy=1,grumpf=1,plume=1")
			Collection.give(collection, "feutre")
			T.expectEqual(Collection.describe(collection).BoulettesGifted, 1)
			collection.copies.krok = 3
			Collection.equip(collection, 5, "krok")
			T.expectEqual(Collection.describe(collection).Team, "blot,zippy,grumpf,plume,krok")
		end)
	end)

	T.describe("Demandes refusées", function()
		T.it("sans pièces : ni case, ni boulette, ni palier", function()
			local sim, player = atPlace(319)
			expectRefused(player, "poor", function()
				return sim:buySlot(1)
			end)
			expectRefused(player, "poor", function()
				return sim:buy(1, "scribble")
			end)
			expectRefused(player, "poor", function()
				return sim:buyBoulette(1)
			end)
			-- De quoi en payer une, pas deux
			player.wallet.Coins = 2000
			T.expect(sim:buyBoulette(1))
			T.expectEqual(player.wallet.Coins, 500)
			expectRefused(player, "poor", function()
				return sim:buyBoulette(1)
			end)
		end)

		T.it("gribouillis non possédé, inconnu ou d'un autre type", function()
			local sim, player = atPlace(0, true)
			for _, id in { "volt", "", "nobody", 3, true, {}, 0 / 0 } :: { any } do
				expectRefused(player, "locked", function()
					return sim:equip(1, 1, id)
				end)
			end
			expectRefused(player, "locked", function()
				return sim:equip(1, 1, nil)
			end)
		end)

		T.it("deux fois le même dans l'équipe", function()
			local sim, player = atPlace(0, true)
			player.wallet.Slots = 2
			sim:syncTroop(player)
			expectRefused(player, "twice", function()
				return sim:equip(1, 2, "blot")
			end)
			expectRefused(player, "twice", function()
				return sim:equip(1, 1, "blot")
			end)
		end)

		T.it("case inexistante, pas encore achetée ou absurde", function()
			local sim, player = atPlace(0, true)
			player.collection.copies.volt = 1
			for _, slot in { 2, 0, -1, 1.5, 99, math.huge, 0 / 0, "1", {}, true } :: { any } do
				expectRefused(player, "slot", function()
					return sim:equip(1, slot, "volt")
				end)
			end
			expectRefused(player, "slot", function()
				return sim:equip(1, nil, "volt")
			end)
		end)

		T.it("plus de cases à vendre : au présentoir après la 4e, partout après la dernière", function()
			local sim, player = atPlace(1e12)
			player.wallet.Slots = 4
			sim:syncTroop(player)
			expectRefused(player, "max", function()
				return sim:buy(1, "scribble")
			end)
			player.wallet.Slots = Upgrades.MAX_SLOTS
			sim:syncTroop(player)
			expectRefused(player, "max", function()
				return sim:buySlot(1)
			end)
		end)

		T.it("chaque chose à sa place : au kiosque les cases et les boulettes, chez soi l'équipe", function()
			local sim, player = atPlace(1e6)
			expectRefused(player, "far", function()
				return sim:equip(1, 1, "blot")
			end)
			expectRefused(player, "far", function()
				return sim:buy(1, "pot")
			end)
			sim, player = atPlace(1e6, true)
			for _, ask in { sim.buySlot, sim.buyBoulette } do
				expectRefused(player, "far", function()
					return ask(sim, 1)
				end)
			end
			-- Chez un autre, ce n'est pas chez soi
			player.collection.copies.volt = 1
			player.x = Layout.WORKSHOPS[player.workshop % #Layout.WORKSHOPS + 1].x
			expectRefused(player, "far", function()
				return sim:equip(1, 1, "volt")
			end)
		end)

		T.it("loin de tout ; une boulette offerte, elle, s'ouvre partout, si on en a une", function()
			local sim, player = atPlace(1e6)
			player.x, player.z = 0, 0
			for _, ask in
				{
					function()
						return sim:buySlot(1)
					end,
					function()
						return sim:buyBoulette(1)
					end,
					function()
						return sim:equip(1, 1, "blot")
					end,
				}
			do
				expectRefused(player, "far", ask)
			end
			expectRefused(player, "none", function()
				return sim:openGift(1)
			end)
			Collection.give(player.collection, "feutre")
			T.expect(sim:openGift(1))
			T.expectEqual(#player.collection.gifts, 0)
			expectRefused(player, "none", function()
				return sim:openGift(1)
			end)
		end)

		T.it("trop vite, action inconnue ou joueur absent", function()
			local sim, player = atPlace(1e6)
			T.expect(sim:request(1, "boulette"))
			expectRefused(player, "fast", function()
				return sim:request(1, "boulette")
			end)
			for _ = 1, 6 do
				sim:step(1 / 30)
			end
			T.expect(sim:request(1, "slot"))
			for _, action in { "give", "", 1, {}, 0 / 0, true } :: { any } do
				expectRefused(player, "unknown", function()
					return sim:request(1, action)
				end)
			end
			expectRefused(player, "unknown", function()
				return sim:request(1, nil)
			end)
			T.expectEqual(sim:request(2, "slot"), false)
		end)

		T.it("en rafale pendant 10 s : pas plus d'une demande toutes les 0,15 s", function()
			local sim = atPlace(1e15)
			local accepted = 0
			for _ = 1, 600 do
				sim:step(1 / 60)
				for _ = 1, 5 do
					accepted += if sim:request(1, "boulette") then 1 else 0
				end
			end
			T.expect(accepted <= 10 / 0.15 + 1, `{accepted} demandes`)
		end)
	end)

	T.describe("La couleur appelle", function()
		-- Cette méthode permet de préparer une troupe de quatre autour du joueur et de rendre frais certains petits dessins :
		-- `wet` = { { x, z, encre } }. Les autres dessins disparaissent.
		local function setup(wet)
			local sim = Sim.new(dice(11))
			local player = sim:addPlayer(1)
			player.welcome = nil
			player.wallet.Slots = 4
			sim:syncTroop(player)
			player.x, player.z = 0, 30
			local kinds = { "skull", "eye", "banana" }
			for _, item in player.page.items do
				item.state = "gone"
			end
			local items = {}
			for index, spot in wet do
				local item = player.page.items[Page.WELCOME_SLOT + index]
				item.state, item.kind, item.x, item.z = "alive", kinds[spot[3]], spot[1], spot[2]
				item.freshUntil, item.work = sim.now + Balance.page.freshSeconds, 1000
				table.insert(items, item)
			end
			for _, scribble in player.scribbles do
				scribble.x, scribble.z = 0, 30
			end
			return sim, player, items
		end

		-- Cette méthode permet de lister qui court à un dessin, dans l'ordre des cases.
		local function runners(player, item): string
			local list = {}
			for _, scribble in player.scribbles do
				if scribble.target == item then
					table.insert(list, scribble.id)
				end
			end
			return table.concat(list, ",")
		end

		T.it("un dessin rouge appelle le rouge ; les bleus et jaunes le lui laissent, le violet va partout", function()
			for ink, expected in { "grumpf,plume", "blot,plume", "zippy,plume" } do
				local sim, player, items = setup({ { 10, 20, ink } })
				sim:step(1 / 30)
				T.expectEqual(runners(player, items[1]), expected)
			end
		end)

		T.it("deux dessins frais : chacun reçoit sa couleur, même si l'autre est plus près", function()
			local sim, player, items = setup({ { 8, 24, 1 }, { -14, 24, 2 } })
			sim:step(1 / 30)
			T.expect(string.find(runners(player, items[1]), "grumpf"), runners(player, items[1]))
			T.expect(string.find(runners(player, items[2]), "blot"), runners(player, items[2]))
		end)

		T.it("sa couleur est occupée : un autre vient", function()
			local sim, player, items = setup({ { 10, 20, 1 }, { -10, 20, 1 } })
			local grumpf = player.scribbles[3]
			grumpf.target, grumpf.targetFresh, grumpf.mode = items[1], true, "paint"
			items[1].claims = 1
			sim:step(1 / 30)
			T.expect(runners(player, items[2]) ~= "", "le second dessin rouge n'attend pas Grumpf")
		end)

		T.it("le sien est trop loin, ou sécherait avant son arrivée : il va au plus proche", function()
			local sim, player, items = setup({ { 2, 28, 1 }, { -40, 28, 2 } })
			player.scribbles = { player.scribbles[1] }
			sim:step(1 / 30)
			T.expectEqual(runners(player, items[1]), "blot")
			sim, player, items = setup({ { 2, 28, 1 }, { -16, 28, 2 } })
			player.scribbles = { player.scribbles[1] }
			items[2].freshUntil = sim.now + 0.4
			sim:step(1 / 30)
			T.expectEqual(runners(player, items[1]), "blot")
		end)

		T.it("une zone du grand dessin appelle toute la troupe", function()
			local sim, player = setup({})
			local zone = player.page.items[Page.SLOTS + 1]
			zone.state, zone.freshUntil, zone.work = "alive", sim.now + 6, 1000
			player.x, player.z = zone.x, zone.z + 10
			sim:step(1 / 30)
			T.expectEqual(runners(player, zone), "blot,zippy,grumpf,plume")
		end)

		T.it("jamais un dessin frais sans personne alors qu'un gribouillis est libre (12 pages au hasard)", function()
			local alone, checks = 0, 0
			for seed = 1, 12 do
				local random = dice(seed)
				local sim = Sim.new(random)
				local player = sim:addPlayer(1)
				player.welcome = nil
				player.wallet.Slots = 4
				sim:syncTroop(player)
				for tick = 1, 60 * 30 do
					if tick % 25 == 0 then
						-- Une touche au hasard, tout près : souvent plusieurs dessins frais à la fois
						local near = player.page:near(player.x, player.z, 40)
						if #near > 0 then
							sim:paint(player, near[math.floor(random() * #near) + 1].index, 2, "brush")
						end
					end
					player.x = 40 * math.sin(tick / 300 + seed)
					player.z = 25 * math.cos(tick / 170)
					sim:step(1 / 30)
					local isFree = false
					for _, scribble in player.scribbles do
						local target = scribble.target
						-- Arrivé trop tard sur un dessin frais, il le finit quand même : il n'est pas libre
						local isBusy = target
							and Page.isAlive(target)
							and (scribble.targetFresh or Page.isFresh(target, sim.now))
						-- En plein coup (Moves), il ne court nulle part
						local isMoving = scribble.act ~= nil or sim.now < scribble.busyUntil
						isFree = isFree or not (isBusy or isMoving)
					end
					for _, item in player.page.items do
						if Page.isFresh(item, sim.now) and item.claims == 0 then
							local isNear = Page.distance(item, player.x, player.z) <= Balance.scribble.leash
							checks += 1
							item.aloneFor = if isFree and isNear then (item.aloneFor or 0) + 1 else 0
							alone = math.max(alone, item.aloneFor)
						else
							item.aloneFor = 0
						end
					end
				end
			end
			T.expect(checks > 100, `{checks} dessins sans personne : le test ne prouve rien`)
			-- Le temps de se répartir quand l'un d'eux lâche son dessin : 0,1 s au plus, pour 6 s de brillance
			T.expect(alone <= 3, `{alone} pas de suite`)
		end)

		T.it("une étoile fait peindre plus vite, sans faire courir plus vite", function()
			-- Cette méthode permet de compter les couches que Blot passe en 20 s avec `copies` exemplaires.
			local function layers(copies: number): number
				local sim, player, items = setup({ { 4, 26, 2 } })
				player.collection.copies.blot = copies
				sim:syncTroop(player)
				player.scribbles = { player.scribbles[1] }
				for _ = 1, 20 * 30 do
					sim:step(1 / 30)
				end
				return items[1].painted
			end
			local plain, starred = layers(1), layers(16)
			T.expect(math.abs(starred / plain - 1.4) < 0.05, `{plain} puis {starred} couches`)
		end)

		T.it("les événements nomment le gribouillis par son id, jamais par son rang", function()
			local sim = setup({ { 10, 20, 1 } })
			sim:step(1 / 30)
			local seen = 0
			for _, event in sim:drainEvents() do
				if event.type == "scribble" then
					seen += 1
					T.expect(Characters.BY_ID[event.id], tostring(event.id))
					T.expectEqual(event.index, nil)
				end
			end
			T.expect(seen >= 2)
		end)
	end)
end
