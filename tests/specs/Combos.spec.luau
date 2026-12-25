local Combo = require("../lib/Combo")

-- Aucune combinaison ne joue à la place du joueur : les plus risquées, une partie chacune. Toutes les autres, et les équipes entières, se cherchent
-- avec `lune run tools/combos.luau` (docs/design/equilibrage.md, « Ce qu'un coup n'a pas le droit de faire »).
return function(T, Loader)
	local loader = Loader.new()
	local Characters = loader:require("src/shared/Characters")
	local Moves = loader:require("src/server/Moves")

	T.describe("Combinaisons de gribouillis", function()
		-- Ceux qui finissent, mouillent ou accélèrent le plus ; la troupe entière ; et chaque ajout du jeu
		T.itSplit("le jeu s'arrête avec le joueur, la fête a une fin, l'encre passe par les pots", {
			{ stage = "3h", field = "ghosts", movers = { "plume", "megalo" }, extra = "decor" },
			{ stage = "3h", field = "bigtop", movers = { "zippy", "volt" }, extra = "decor" },
			{ stage = "3h", field = "first", movers = { "boucan", "tako" }, extra = "decor" },
			{ stage = "40min", field = "skatepark", movers = { "mine", "buvard" }, extra = "decor" },
			{ stage = "3h", field = "ghosts", extra = "decor" },
			{ stage = "3h", field = "hill", extra = "decor" },
			{ stage = "3h", field = "ghosts", extra = "monstre" },
			{ stage = "40min", field = "skatepark", movers = { "volt", "piko" }, extra = "monstre" },
			-- La poche de Smudge, jamais vide
			{ stage = "3h", field = "ghosts", extra = "poche" },
			{ stage = "40min", field = "first", extra = "poche" },
			-- La cité du ciel au plafond, là où la fête est la plus longue, et sur sa plus grande page
			{
				stage = "3h",
				field = "quay",
				team = {
					"plume",
					"mine",
					"zippy",
					"boucan",
					"krok",
					"kado",
					"meduz",
					"tako",
					"plouf",
					"megalo",
					"volt",
				},
				extra = "cite",
			},
			{ stage = "3h", field = "kites", extra = "cite" },
			-- Ses quatre gribouillis, à la cour et sur la terrasse, où l'on ne va que par la route, l'avion et le toboggan
			{ stage = "3h", field = "court", isSky = true, extra = "cite" },
			{ stage = "3h", field = "roof", isSky = true, extra = "calme" },
			-- The Deep End : le pire cas trouvé, les deux qui renforcent le joueur, et l'équipe de ses gribouillis
			{ stage = "3h", field = "tongue", movers = { "boucan", "meduz" }, extra = "decor" },
			{ stage = "3h", field = "tongue", movers = { "meduz", "splaf" }, extra = "decor" },
			{ stage = "3h", field = "tongue", isDeep = true, extra = "decor" },
			{ stage = "3h", field = "ghosts", isDeep = true, extra = "monstre" },
		}, function(job)
			local size = Combo.STAGES[job.stage].size
			local best = if job.isDeep
				then { "splaf", "volt", "meduz", "plouf", "tako", "kado" }
				elseif job.isSky then { "flash", "volt", "ouate", "bizou", "vrill" }
				else { "volt", "megalo", "tako", "buvard", "piko" }
			job.team = job.team or Combo.crew(job.movers or best, size)
			local row = Combo.play(job)
			row.extra = job.extra
			row.name = `{table.concat(job.movers or { "équipe entière" }, " + ")}, {job.field}`
			return row
		end, function(rows)
			for _, row in rows do
				local wrong = Combo.judge(row)
				T.expect(#wrong == 0, `{row.name} : {table.concat(wrong, ", ")}`)
				T.expect(row.extra ~= "poche" or row.pocket >= 10, `{row.name} : {row.pocket} objets seulement`)
				T.expect(
					row.income > 0 and next(row.moves) ~= nil,
					`{row.name} : rien ne s'est passé, le test ne prouve rien`
				)
			end
		end)

		T.it("une partie sans pauses est refusée : trois limites y vaudraient zéro sans rien vérifier", function()
			local ok, problem = pcall(Combo.play, {
				stage = "3h",
				field = "court",
				extra = "cite",
				team = Combo.crew({ "volt" }, 11),
				minutes = 1,
			})
			T.expect(not ok and string.find(tostring(problem), "pause", 1, true) ~= nil, tostring(problem))
		end)

		T.it("le juge voit chaque dépassement, et seulement eux", function()
			local fine = {
				tail = 5,
				tailBy = "un coup",
				rush = 1,
				party = 20,
				full = 10,
				outside = 0,
				hasty = 20,
				still = 0.2,
				isWhole = true,
			}
			T.expectEqual(#Combo.judge(fine), 0)
			T.expectEqual(#Combo.judge({
				tail = 5,
				tailBy = "",
				rush = 1,
				party = 20,
				full = 10,
				outside = 0,
				hasty = 20,
				still = 0.9,
			}), 0, "une paire")
			for name, limit in Combo.LIMITS do
				if fine[name] then
					local row = table.clone(fine)
					row[name] = limit + 1
					T.expectEqual(#Combo.judge(row), 1, name)
				end
			end
		end)

		T.it(
			"une équipe se compare à celles de mêmes raretés, et une équipe d'essai ne se répète pas",
			function()
				T.expectEqual(Combo.raritiesOf(loader, { "volt", "blot", "tako" }), "134")
				local powers = Combo.powers(
					{ { income = 10 }, { income = 20 }, { income = 90 }, { income = 5 } },
					{ "a", "a", "a", "b" }
				)
				T.expectEqual(powers[3], 4.5)
				T.expectEqual(powers[4], 1)
				for _, character in Characters.LIST do
					local seen = {}
					for _, id in Combo.crew({ character.id }, 11) do
						T.expect(not seen[id] and Moves.LIST[id], id)
						seen[id] = true
					end
				end
			end
		)
	end)
end
