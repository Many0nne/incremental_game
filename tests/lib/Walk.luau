-- Parcours automatique du monde bâti (Built) : partout où un joueur peut aller à pied, en tombant ou en sautant un petit muret, et d'où il peut revenir.
local Built = require("./Built")

local Walk = {}

-- Pas du quadrillage, carrure d'un joueur, hauteur qu'il lui faut, marche qu'il monte sans sauter
local GRID, WIDE, TALL, STEP_UP = 2, 0.9, 5, 1.1

-- Cette méthode permet de relever, sur un quadrillage, où un joueur tient debout, et à quelle hauteur ; `walls` : les murs invisibles du monde.
function Walk.survey(solids, area, walls, groundAt: (number, number) -> number)
	local map = { minX = area.minX, minZ = area.minZ, cells = {}, wide = 0, deep = 0 }
	map.wide = math.floor((area.maxX - area.minX) / GRID)
	map.deep = math.floor((area.maxZ - area.minZ) / GRID)
	for row = 0, map.deep - 1 do
		for column = 0, map.wide - 1 do
			local x, z = area.minX + (column + 0.5) * GRID, area.minZ + (row + 0.5) * GRID
			local ground = groundAt(x, z)
			local isFree = true
			for _, wall in walls do
				if x > wall.minX - WIDE and x < wall.maxX + WIDE and z > wall.minZ - WIDE and z < wall.maxZ + WIDE then
					isFree = false
					break
				end
			end
			for _, shift in if isFree then { { -WIDE, 0 }, { WIDE, 0 }, { 0, -WIDE }, { 0, WIDE }, { 0, 0 } } else {} do
				for _, hit in Built.drill(solids, x + shift[1], z + shift[2]) do
					-- Le bord d'une terrasse, à côté, se monte ou se descend : c'est l'affaire du voisin
					local isBody = hit.top > ground + STEP_UP and hit.low < ground + TALL
					local isLedge = math.abs(hit.top - groundAt(x + shift[1], z + shift[2])) < 0.6
					if isBody and not isLedge and hit.solid.name ~= "TerraceBody" and hit.solid.name ~= "RampBase" then
						isFree = false
						break
					end
				end
				if not isFree then
					break
				end
			end
			map.cells[row * map.wide + column] = if isFree then ground else nil
		end
	end
	return map
end

-- Cette méthode permet de trouver le numéro de la case d'un point.
function Walk.cellAt(map, x: number, z: number): number
	return math.floor((z - map.minZ) / GRID) * map.wide + math.floor((x - map.minX) / GRID)
end

-- Cette méthode permet de situer le milieu d'une case.
function Walk.place(map, cell: number): (number, number)
	return map.minX + (cell % map.wide + 0.5) * GRID, map.minZ + (cell // map.wide + 0.5) * GRID
end

-- Cette méthode permet de marquer toutes les cases qu'on atteint depuis `starts` ; `isBack` : à rebours, celles d'où l'on peut y aller. On tombe de
-- n'importe quelle hauteur, on ne remonte que d'une marche ; `lifts` : { d'une case, à une autre }, les lance-pierres et l'échelle.
function Walk.flood(map, starts: { number }, isBack: boolean, lifts: { { number } })
	local seen, queue = {}, table.clone(starts)
	for _, cell in starts do
		seen[cell] = true
	end
	local at = 1
	-- Cette méthode permet d'entrer dans une case voisine si le pas est possible.
	local function try(from: number, to: number)
		local here, there = map.cells[from], map.cells[to]
		if seen[to] or not here or not there then
			return
		end
		local rise = if isBack then here - there else there - here
		if rise <= STEP_UP then
			seen[to] = true
			table.insert(queue, to)
		end
	end
	while at <= #queue do
		local cell = queue[at]
		at += 1
		local column = cell % map.wide
		if column > 0 then
			try(cell, cell - 1)
		end
		if column < map.wide - 1 then
			try(cell, cell + 1)
		end
		try(cell, cell - map.wide)
		try(cell, cell + map.wide)
		for _, lift in lifts do
			local from, to = if isBack then lift[2] else lift[1], if isBack then lift[1] else lift[2]
			if cell == from and not seen[to] then
				seen[to] = true
				table.insert(queue, to)
			end
		end
	end
	return seen, #queue
end

-- Cette méthode permet de mesurer, en studs, le plus court chemin à pied d'un point à un autre, en huit directions ; infini s'il n'y en a pas. Du
-- milieu d'une case à l'autre, il est au plus 8 % plus long que le vrai.
function Walk.length(map, fromX: number, fromZ: number, toX: number, toZ: number): number
	local start, goal = Walk.cellAt(map, fromX, fromZ), Walk.cellAt(map, toX, toZ)
	-- Files par longueur arrondie au stud : assez fin, et sans tas à tenir
	local best, queues, last = { [start] = 0 }, { [0] = { start } }, 0
	local at = 0
	while at <= last do
		for _, cell in queues[at] or {} do
			if math.floor(best[cell]) ~= at then
				continue
			elseif cell == goal then
				return best[cell]
			end
			for row = -1, 1 do
				for column = -1, 1 do
					local other = cell + row * map.wide + column
					local here, there = map.cells[cell], map.cells[other]
					-- En biais, les deux cases d'à côté doivent être libres aussi
					local isOpen = here and there and there - here <= STEP_UP
					isOpen = isOpen and map.cells[cell + column] ~= nil and map.cells[cell + row * map.wide] ~= nil
					local length = best[cell] + GRID * math.sqrt(row * row + column * column)
					if isOpen and other ~= cell and length < (best[other] or math.huge) then
						best[other] = length
						local slot = math.floor(length)
						queues[slot] = queues[slot] or {}
						table.insert(queues[slot], other)
						last = math.max(last, slot)
					end
				end
			end
		end
		at += 1
	end
	return math.huge
end

return Walk
