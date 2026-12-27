-- Les chances écrites avant d'acheter une boulette sont celles du tirage, garanties comprises, et font 100 % : la règle de Roblox pour les objets aléatoires.
return function(T)
	local Deep = require("../lib/Deep")
	local loader = Deep.city()
	local Balance = loader:require("src/shared/Balance")
	local Characters = loader:require("src/shared/Characters")
	local Collection = loader:require("src/server/Collection")
	local Odds = loader:require("src/shared/Odds")
	local settings = Balance.boulettes
	local ALL = { downtown = true, docks = true, fair = true, hill = true, deep = true, sky = true }

	-- Cette méthode permet de composer une collection ; `missing` : raretés jamais trouvées ; les autres le sont toutes.
	local function owner(missing: { string }, pity: number, doubles: number)
		local collection = Collection.new()
		for _, character in Characters.LIST do
			collection.copies[character.id] = if table.find(missing, character.rarity) then nil else 1
		end
		collection.pity, collection.doubles = pity, doubles
		return collection
	end

	-- Cette méthode permet de lire les chances de ce joueur, comme le fait l'écran ; renvoie aussi [gribouillis] = chance.
	local function read(collection, zones, neon: number?)
		local odds = Odds.read({
			copies = collection.copies,
			pity = collection.pity,
			doubles = collection.doubles,
			zones = zones,
			neon = neon,
		})
		local byId, total = {}, 0
		for _, tier in odds.tiers do
			local sum = 0
			for _, row in tier.rows do
				byId[row.id] = row.odds
				sum += row.odds
				total += row.odds
			end
			T.expectNear(sum, tier.odds, 1e-9)
		end
		return odds, byId, total
	end

	-- Ce qui change les chances : rien, un doublon, la douzième, les deux, des raretés complètes, une porte fermée, le beffroi
	local LAST = settings.sureAfter - 1
	local CASES = {
		{ name = "nouveau joueur", missing = { "crayon", "feutre", "aquarelle", "neon" }, pity = 0, doubles = 0 },
		{ name = "après un doublon", missing = { "feutre", "aquarelle", "neon" }, pity = 3, doubles = 1 },
		{ name = "la douzième", missing = { "aquarelle", "neon" }, pity = LAST, doubles = 0 },
		{ name = "la douzième, après un doublon", missing = { "crayon", "neon" }, pity = LAST, doubles = 1 },
		{ name = "il ne manque que des néons", missing = { "neon" }, pity = 2, doubles = 1 },
		{ name = "tout trouvé", missing = {}, pity = 0, doubles = 1 },
		{ name = "beffroi", missing = { "neon" }, pity = 0, doubles = 0, neon = 0.01 },
		{ name = "en ville seulement", missing = { "feutre" }, pity = 0, doubles = 1, zones = { downtown = true } },
	}

	T.describe("Chances d'une boulette", function()
		T.it("elles font 100 %, dans tous les cas", function()
			for _, case in CASES do
				local _, _, total = read(owner(case.missing, case.pity, case.doubles), case.zones or ALL, case.neon)
				T.expectNear(total, 1, 1e-9)
			end
		end)

		T.it("ce qui est écrit est ce qui sort : 40 000 tirages par cas, à 1 point près, et rien d'autre", function()
			for index, case in CASES do
				local _, byId = read(owner(case.missing, case.pity, case.doubles), case.zones or ALL, case.neon)
				-- Le hasard de Luau, rejouable : un générateur plus simple lie deux tirages de suite, la rareté puis le gribouillis, et fausse la mesure
				math.randomseed(7 * index + 1)
				local count, draws, base = {}, 40000, owner(case.missing, case.pity, case.doubles).copies
				for _ = 1, draws do
					-- Toujours la même boulette : la collection repart du même point
					local fresh = {
						copies = table.clone(base),
						pity = case.pity,
						doubles = case.doubles,
						team = {},
					}
					local id = Collection.open(fresh, math.random, nil, case.zones or ALL, case.neon).id
					count[id] = (count[id] or 0) + 1
				end
				for id, drawn in count do
					T.expect(byId[id], `{case.name} : {id} sort sans être annoncé`)
					T.expect(
						math.abs(drawn / draws - byId[id]) < 0.01,
						`{case.name} : {id} annoncé {byId[id]}, sorti {drawn / draws}`
					)
				end
			end
		end)

		T.it(
			"la garantie se voit : à la douzième, ni crayon ni feutre ; après un doublon, que des nouveaux",
			function()
				local odds = read(owner({ "aquarelle", "neon" }, LAST, 0), ALL)
				T.expectEqual(odds.tiers[1].odds, 0)
				T.expectEqual(odds.tiers[2].odds, 0)
				T.expectNear(odds.tiers[3].odds, 0.99)
				local collection = owner({ "feutre", "aquarelle" }, 0, 1)
				for _, tier in read(collection, ALL).tiers do
					for _, row in tier.rows do
						T.expect(row.isNew or tier.rarity.id == "neon", `{row.id} n'est pas nouveau`)
					end
				end
			end
		)

		T.it(
			"un pour cent juste s'écrit court ; arrondi, il garde quatre décimales après son premier chiffre",
			function()
				for odds, expected in
					{
						[0.6] = "60%",
						[0.12] = "12%",
						[0.005] = "0.5%",
						[0] = "0%",
						[1] = "100%",
						[0.6 / 7] = "8.5714%",
						[0.01 / 3] = "0.33333%",
						[0.001 / 7] = "0.014286%",
					}
				do
					T.expectEqual(Odds.percent(odds), expected)
				end
				T.expectEqual((select(2, Odds.percent(0.12))), false)
				T.expectEqual((select(2, Odds.percent(0.6 / 7))), true)
			end
		)
	end)
end
