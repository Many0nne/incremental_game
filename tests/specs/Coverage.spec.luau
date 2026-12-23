return function(T, Loader)
	local loader = Loader.new()
	local ArtIds = loader:require("src/shared/ArtIds")
	local ArtMasks = loader:require("src/shared/ArtMasks")
	local Coverage = loader:require("src/shared/Coverage")
	local Drawings = loader:require("src/shared/Drawings")
	local GRID = 24

	-- Cette méthode permet de tirer des nombres toujours identiques d'un test à l'autre.
	local function sequence(seed: number): () -> number
		return function()
			seed = (seed * 16807) % 2147483647
			return seed / 2147483647
		end
	end

	-- Cette méthode permet de mesurer la part du dessin que couvrent des taches, à partir de la taille de leurs dégradés.
	local function covered(name: string, blots, level: number): number
		local mask, image = ArtMasks[name], ArtIds[name]
		local plan, share = Coverage.plan(name, blots), Coverage.visible(level)
		local painted, total = 0, 0
		for cell = 1, #mask.cells do
			local weight = tonumber(string.sub(mask.cells, cell, cell), 16) :: number
			local column, row = (cell - 1) % GRID, (cell - 1) // GRID
			local x = mask.box[1] + (column + 0.5) * mask.box[3] / GRID
			local y = mask.box[2] + (row + 0.5) * mask.box[4] / GRID
			total += weight
			for index, blot in blots do
				local radius = Coverage.scale(plan, index, share) * image.width / 2 * 0.955
				local dx, dy = x - (0.5 + blot.x) * image.width, y - (0.5 + blot.y) * image.height
				if radius > 0 and dx * dx + dy * dy <= radius * radius then
					painted += weight
					break
				end
			end
		end
		return painted / total
	end

	-- Cette méthode permet de lister chaque dessin à peindre avec des taches placées comme en jeu.
	local function cases()
		local list, random = {}, sequence(11)
		for turn = 0, 5 do
			local angle = turn * math.pi / 3
			for _, kind in Drawings.KINDS do
				table.insert(list, { name = kind.fill, blots = Coverage.aim(angle, random) })
			end
			for _, big in Drawings.BIG_ART do
				for _, zone in big.zones do
					local size = Drawings.BIG_SIZE
					local center = { x = zone.x / size.x, y = zone.z / size.z }
					local blot = Coverage.aimZone(center, zone.width / size.x, zone.depth / size.z, angle)
					table.insert(list, { name = zone.image, blots = { blot } })
				end
			end
		end
		return list
	end

	T.describe("Coverage", function()
		T.it("la surface en couleur suit l'avancement, à quatre points près", function()
			for _, case in cases() do
				for _, level in { 0.1, 0.25, 0.5, 0.75, 0.95 } do
					local got = covered(case.name, case.blots, level)
					T.expectNear(got, Coverage.visible(level), 0.04, `{case.name} à {level}`)
				end
			end
		end)

		T.it("il reste au moins 10 % au crayon tant qu'il manque une couche", function()
			for _, case in cases() do
				for _, level in { 0.95, 0.99, 319 / 320 } do
					local got = covered(case.name, case.blots, level)
					T.expect(got <= 0.9, `{case.name} : {got} couvert à {level}`)
				end
			end
		end)

		T.it("rien avant le premier coup, tout après le dernier", function()
			T.expectEqual(Coverage.visible(0), 0)
			T.expectEqual(Coverage.visible(1), 1)
			T.expect(Coverage.visible(0.01) > 0.05, "le premier coup ne se voit pas")
		end)

		T.it("les relevés correspondent aux images du jeu", function()
			for name, mask in ArtMasks do
				for index, value in mask.box do
					T.expectEqual(value, ArtIds[name].box[index], `{name} : relancer tools/art/masks.luau`)
				end
			end
		end)
	end)
end
