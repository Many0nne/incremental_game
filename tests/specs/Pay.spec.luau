local Deep = require("../lib/Deep")
local Gear = require("../lib/Gear")
local Tour = require("../lib/Tour")

-- Ce que rapporte le monde à un bon joueur (docs/design/equilibrage.md, « Une porte doit rapporter »), avec le calcul de tools/rythme.luau
return function(T)
	-- Cette méthode permet de trouver la valeur du milieu.
	local function middle(list: { number }): number
		table.sort(list)
		return list[math.ceil(#list / 2)]
	end

	T.describe("Une porte doit rapporter", function()
		-- Palier, puis les pages de chaque zone de la plus basse à la plus haute, et leur numéro quand on en est là. Les pages qui paient moins que leur
		-- voisine de zone n'y sont pas : c'est la meilleure de chaque zone qui compte
		local LADDER = {
			{ "large", { "skatepark", 4 }, { "quay", 1 } },
			{ "rouleau", { "first", 10 }, { "quay", 1 }, { "bigtop", 2 } },
			{ "colline", { "first", 12 }, { "deck", 1 }, { "bigtop", 4 }, { "hill", 2 } },
			{ "fond", { "first", 15 }, { "quay", 1 }, { "bigtop", 6 }, { "hill", 5 }, { "reef", 2 } },
		} :: { any }
		local cases = {}
		for rank, row in LADDER do
			for place = 2, #row do
				table.insert(cases, { rank = rank, place = place })
			end
		end
		local SEEDS, MINUTES = 4, 15
		-- Réglé à + 20 % au moins, mesuré ici à 2 points près
		local LEAST = 1.17

		T.itSplit("à équipement égal, trajets et butin compris, la zone suivante paie mieux", cases, function(case)
			local row = LADDER[case.rank]
			local total = 0
			for seed = 1, SEEDS do
				local field, page = row[case.place][1], row[case.place][2]
				total += Gear.income(Deep.new(), Gear.PROFILES.bon, Gear.stage(row[1]), field, page, seed, MINUTES)
			end
			return { rank = case.rank, place = case.place, pay = total / SEEDS }
		end, function(results)
			local pay = {}
			for _, result in results do
				pay[result.rank] = pay[result.rank] or {}
				pay[result.rank][result.place] = result.pay
			end
			for rank, row in LADDER do
				for place = 3, #row do
					local more = pay[rank][place] / pay[rank][place - 1]
					local label =
						`{row[1]} : {row[place][1]} contre {row[place - 1][1]}, x{string.format("%.2f", more)}`
					T.expect(more >= LEAST, label)
				end
			end
		end)
	end)

	T.describe("La cité du ciel", function()
		local cases = {}
		for seed = 1, 4 do
			table.insert(cases, { seed = seed, field = "kites" })
			table.insert(cases, { seed = seed, field = "reef" })
		end

		T.itSplit(
			"vendre aux cerfs-volants paie mieux que le récif, même sans rien avoir peint",
			cases,
			function(case)
				if case.field == "kites" then
					local _, pay = Tour.play({ order = {}, sells = 1, minutes = 15, seed = case.seed, tail = 0 })
					return { field = case.field, pay = pay }
				end
				local stage = Gear.stage("baignoire")
				local pay = Gear.income(Deep.new(), Gear.PROFILES.bon, stage, "reef", stage.page, case.seed, 15)
				return { field = case.field, pay = pay }
			end,
			function(results)
				local sums = { kites = 0, reef = 0 }
				for _, result in results do
					sums[result.field] += result.pay
				end
				local more = sums.kites / sums.reef
				T.expect(more >= 1.17, string.format("x%.2f", more))
			end
		)
	end)

	T.describe("Remplir ses pots", function()
		-- Secondes au milieu : au moins, au plus ; et jamais plus vite que `never`
		local LIMITS = {
			debut = { 18, 40 },
			rouleau = { 58, 95 },
			fond = { 110, 150, never = 85 },
		} :: { [string]: any }
		local cases = {}
		for id in LIMITS do
			for seed = 1, 3 do
				table.insert(cases, { id = id, seed = seed })
			end
		end

		T.itSplit("de plus en plus longtemps, d'un palier à l'autre", cases, function(case)
			local result = Gear.pots(Deep.new(), Gear.PROFILES.bon, Gear.stage(case.id), case.seed, 20)
			return { id = case.id, fills = result.fills }
		end, function(results)
			for id, limit in LIMITS do
				local fills = {}
				for _, result in results do
					if result.id == id then
						table.move(result.fills, 1, #result.fills, #fills + 1, fills)
					end
				end
				local half = middle(fills)
				T.expect(half >= limit[1] and half <= limit[2], `{id} : {half} s au milieu`)
				T.expect(fills[1] >= (limit.never or 0), `{id} : {fills[1]} s au plus vite`)
			end
		end)
	end)
end
