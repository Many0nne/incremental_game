-- Le planeur dans le monde bâti (tests/lib/Built) : rien de solide sur le trajet du nid aux ateliers, les bons murs qui s'ouvrent, et nulle part où un joueur
-- tombé du ciel resterait coincé.
return function(T)
	local Built = require("../lib/Built")
	local Walk = require("../lib/Walk")
	local loader, folder = Built.world()
	local Balance = loader:require("src/shared/Balance")
	local Glide = loader:require("src/shared/Glide")
	local Layout = loader:require("src/shared/Layout")
	local Zones = loader:require("src/shared/Zones")
	local solids = Built.solids(folder)

	-- Cette méthode permet de lister les pièces solides et les murs qui s'ouvrent pendant un vol.
	local function opened()
		local list = {}
		for _, part in folder:GetDescendants() do
			if part:IsA("BasePart") and part:HasTag(Glide.TAG) then
				table.insert(list, part)
			end
		end
		return list
	end

	-- Cette méthode permet de savoir si un mur invisible encore fermé en vol occupe un point.
	local function isWalled(x: number, z: number): string?
		for _, wall in Zones.walls() :: { any } do
			if
				not wall.glide
				and x > wall.minX - 1
				and x < wall.maxX + 1
				and z > wall.minZ - 1
				and z < wall.maxZ + 1
			then
				return wall.name
			end
		end
		return nil
	end

	T.describe("Planeur dans le monde", function()
		T.it(
			"du nid à chaque atelier, rien de solide ni d'invisible sur la ligne droite, à trois studs près",
			function()
				local glide = Balance.glide
				for _, from in { { 200, -146 }, { 190, -146 }, { 215, -146 }, { 178, -170 } } do
					for index, shop in Layout.WORKSHOPS do
						local dx, dz = shop.x - from[1], shop.spawn - from[2]
						local long = math.sqrt(dx * dx + dz * dz)
						dx, dz = dx / long, dz / long
						-- Un petit saut au lieu d'un grand : il part plus bas qu'un vrai joueur
						local feet = Layout.groundAt(from[1], from[2]) + 4
						T.expect(feet - long * glide.sink / glide.speed > 4, `atelier {index} : trop court`)
						for at = 4, long - 6, 1.5 do
							local y = feet - at * glide.sink / glide.speed
							for side = -3, 3, 1.5 do
								local x, z = from[1] + dx * at - dz * side, from[2] + dz * at + dx * side
								T.expect(not isWalled(x, z), `atelier {index} : mur {isWalled(x, z)} en {x}, {z}`)
								for _, hit in Built.drill(solids, x, z) do
									T.expect(
										hit.top < y or hit.low > y + 8,
										`atelier {index} : {hit.solid.model}/{hit.solid.name} en {x}, {z}, haut de {hit.top}`
									)
								end
							end
						end
					end
				end
			end
		)

		T.it("les murs du vol portent leur étiquette ; ceux du bord du monde et du fond de la mer, jamais", function()
			local count = 0
			for _, wall in Layout.WALLS :: { any } do
				count += if wall.glide then 1 else 0
				local isRim = wall.minX < -165 and wall.maxX < -165
					or wall.maxX > 440
					or wall.maxZ > 150
					or wall.minZ < -335
				T.expect(not (isRim and wall.glide), `{wall.name} en {wall.minX}, {wall.minZ}`)
				T.expect(not (wall.name == "Deep" and wall.glide))
			end
			-- Et le bloc invisible, plus haut que ses immeubles, au pied de la colline
			local parts = opened()
			T.expectEqual(#parts, count + 1)
			for _, part in parts do
				T.expect(part.CanCollide and part.Transparency == 1, "fermé tant que personne ne vole")
			end
		end)

		T.it("là où l'on a le droit de se poser, toits compris, on rentre toujours chez soi à pied", function()
			local walls = Zones.walls()
			local map = Walk.survey(solids, Layout.EDGE, walls, Layout.groundAt)
			local home = Walk.cellAt(map, 15, 92)
			local back = Walk.flood(map, { home }, true, {})
			-- Ce qui arrête une chute dans chaque case, et ce qu'on enjambe d'un saut ; plus haut que `SOLID`, un bloc invisible : on n'y entre pas
			local JUMP, SOLID = 5, 100
			local open = { downtown = true, docks = true, fair = true, hill = true, deep = true }
			local tops, good, queue = {}, {}, {}
			for cell = 0, map.wide * map.deep - 1 do
				local x, z = Walk.place(map, cell)
				local isFree = true
				for _, wall in walls :: { any } do
					if x > wall.minX and x < wall.maxX and z > wall.minZ and z < wall.maxZ then
						isFree = false
						break
					end
				end
				if isFree then
					local ground = Layout.groundAt(x, z)
					local top = ground
					for _, hit in Built.drill(solids, x, z) do
						top = math.max(top, hit.top)
					end
					tops[cell] = top
					if back[cell] and top < ground + 1.5 then
						good[cell] = true
						table.insert(queue, cell)
					end
				end
			end
			-- À rebours : d'une case d'où l'on rentre, à celles d'où l'on y saute ou l'on y tombe
			local at = 1
			while at <= #queue do
				local cell = queue[at]
				at += 1
				for _, step in { -1, 1, -map.wide, map.wide } do
					local other = cell + step
					local isNext = math.abs(other % map.wide - cell % map.wide) <= 1
					if isNext and tops[other] and not good[other] and tops[cell] <= tops[other] + JUMP then
						good[other] = true
						table.insert(queue, other)
					end
				end
			end
			local stuck, free, first = 0, 0, nil
			for cell, top in tops do
				local x, z = Walk.place(map, cell)
				if top < SOLID and Glide.canLand(open, x, z) then
					free += 1
					if not good[cell] then
						stuck += 1
						first = first or `{x}, {z}`
					end
				end
			end
			-- Et partout où l'on va à pied, jamais le nuage ne vient chercher un propriétaire de planeur
			for cell in Walk.flood(map, { home }, false, {}) do
				local x, z = Walk.place(map, cell)
				T.expect(not Glide.isLost(open, x, z), `le nuage viendrait en {x}, {z}`)
			end
			T.expect(free > 30000, `{free} cases seulement`)
			T.expectEqual(stuck, 0, `{stuck} cases sans retour sur {free}, dont {first}`)
		end)
	end)
end
