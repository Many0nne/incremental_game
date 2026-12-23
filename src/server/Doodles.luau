-- Griffonnages : les petits dessins que le crayon ajoute sur les zones déjà peintes du grand dessin, pour que son milieu
-- reste vivant jusqu'au bout. Ce module ne dit qu'une chose : où en poser un. Règles pures, sans service Roblox.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArtMasks = require(Shared:WaitForChild("ArtMasks"))
local Balance = require(Shared:WaitForChild("Balance"))
local Drawings = require(Shared:WaitForChild("Drawings"))

local settings = Balance.page.doodle
local SIDE = Drawings.CLASS_SIZE.doodle
-- Demi-côté du carré que la vignette, ronde, ne dépasse jamais : son trait et son ombre compris
local HALF = SIDE / 2 + 0.5
-- Écart entre deux places essayées
local STEP = 1.5
-- Part de la vignette posée sur de la peinture : ailleurs, ce serait un dessin perdu sur le papier blanc
local PAINTED = 0.35
-- Studs de détour acceptés pour ne pas cacher le visage
local FACE_COST = 8

local Doodles = {}
local known = {}

-- Cette méthode permet de relever, une fois par grand dessin, les places possibles et les zones que chacune recouvre. Une case
-- peinte ne visite que les places qui l'entourent : tout comparer figerait le serveur un dixième de seconde.
local function spotsOf(id: string)
	if known[id] then
		return known[id]
	end
	local size = Drawings.BIG_SIZE
	local left, top = HALF - size.x / 2, HALF - size.z / 2
	local columns, rows = (size.x - HALF * 2) // STEP + 1, (size.z - HALF * 2) // STEP + 1
	local grid = {}
	for at = 0, columns * rows - 1 do
		grid[at + 1] = { x = left + at % columns * STEP, z = top + at // columns * STEP, zones = {}, paint = 0 }
	end
	for index, zone in Drawings.BIG_ART[id].zones do
		local cells = ArtMasks[zone.image].cells
		local side = math.round(math.sqrt(#cells))
		local width, depth = zone.width / side, zone.depth / side
		local reachX, reachZ = HALF + width / 2, HALF + depth / 2
		for cell = 1, #cells do
			local weight = tonumber(string.sub(cells, cell, cell), 16) :: number
			if weight > 0 then
				local x = zone.x - zone.width / 2 + ((cell - 1) % side + 0.5) * width - left
				local z = zone.z - zone.depth / 2 + ((cell - 1) // side + 0.5) * depth - top
				for row = math.max(math.ceil((z - reachZ) / STEP), 0), math.min((z + reachZ) // STEP, rows - 1) do
					for column = math.max(math.ceil((x - reachX) / STEP), 0), math.min((x + reachX) // STEP, columns - 1) do
						local spot = grid[row * columns + column + 1]
						spot.zones[index] = true
						spot.paint += weight / 15 * width * depth
					end
				end
			end
		end
	end
	local spots = {}
	for _, spot in grid do
		if spot.paint >= SIDE * SIDE * PAINTED then
			table.insert(spots, spot)
		end
	end
	known[id] = spots
	return spots
end

-- Cette méthode permet de relever d'avance les places de tous les grands dessins lorsque le serveur démarre : une quinzaine de millisecondes
-- chacun, qui tombaient en pleine partie quand un joueur arrivait sur une page.
function Doodles.prepare()
	for _, id in Drawings.BIGS do
		spotsOf(id)
	end
end

-- Cette méthode permet de savoir si une place est libre : que des zones finies dessous, et aucun autre griffonnage.
-- `items` : les dessins de la page ; `first` : numéro de la première zone, les griffonnages suivant la dernière.
local function isFree(spot, x: number, z: number, items, first: number): boolean
	for zone in spot.zones do
		if items[first + zone - 1].state ~= "done" then
			return false
		end
	end
	for index = first + Drawings.BIG_ZONES, #items do
		local other = items[index]
		if other.state ~= "rest" and math.max(math.abs(other.x - x), math.abs(other.z - z)) < HALF * 2 then
			return false
		end
	end
	return true
end

-- Cette méthode permet de trouver où griffonner lorsque le joueur est en (`x`, `z`) : la place la plus vide près de lui, où
-- rien d'autre n'est à peindre à moins de `settings.gap`. `page` : une page qui a un grand dessin ; `isAlone` : il n'a plus rien à portée, on accepte alors de cacher le
-- visage du grand dessin. Renvoie nil s'il n'y a pas de place.
function Doodles.find(page, distanceTo, x: number, z: number, isAlone: boolean): (number?, number?)
	local items, first = page.items, page.slots + 1
	local bestX, bestZ, bestScore = nil, nil, math.huge
	local face = Drawings.BIG_ART[page.big].face
	for _, spot in spotsOf(page.big) do
		local ownX, ownZ = page.bigX + spot.x, page.bigZ + spot.z
		local hidesFace = face ~= nil and spot.zones[face] ~= nil
		if (isAlone or not hidesFace) and isFree(spot, ownX, ownZ, items, first) then
			local empty = math.huge
			for _, item in items do
				if item.state == "alive" or item.state == "draw" then
					empty = math.min(empty, distanceTo(item, ownX, ownZ))
				end
			end
			local score = math.sqrt((ownX - x) ^ 2 + (ownZ - z) ^ 2) - math.min(empty, 20)
			score += if hidesFace then FACE_COST else 0
			if empty >= settings.gap and score < bestScore then
				bestX, bestZ, bestScore = ownX, ownZ, score
			end
		end
	end
	return bestX, bestZ
end

return table.freeze(Doodles)
