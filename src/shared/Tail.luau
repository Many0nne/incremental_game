-- La file de la troupe dans le ciel : sur une route étroite, chacun marche dans les pas de son joueur, l'un derrière l'autre, au lieu de l'entourer. Personne
-- n'est jamais envoyé là où rien ne porte. Calcul pur, le même pour la simulation (server/Troop) et pour l'affichage (client/TroopView).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))

-- Un pas est noté tous les tant de studs ; on en garde assez pour la plus longue file. Un saut plus long que `LEAP` : il a été ramené, on recommence
local STEP, KEPT, LEAP = 1, 90, 12
-- Distance du premier derrière son joueur, puis entre deux ; plus serrés s'ils sont nombreux, pour que la file reste sur la route qui tient encore
local FIRST, APART, LONGEST = 4, 2.6, 26
-- Autour de lui, on est à tant de studs au moins ; plus près, c'est que la place manque (Layout.followSpot) : sur un escalier, on le suit à la file
local ROOM = 4
-- Finesse avec laquelle il se rapproche tant que rien ne le porte
local CLOSER = 1

local Tail = {}

-- Cette méthode permet de commencer une trace vide.
function Tail.new(): { { x: number, z: number } }
	return {}
end

-- Cette méthode permet de noter où passe un joueur, à chaque pas de la partie ou à chaque image.
function Tail.push(tail, x: number, z: number)
	local last = tail[#tail]
	local gap = if last then math.sqrt((last.x - x) ^ 2 + (last.z - z) ^ 2) else math.huge
	if gap < STEP then
		return
	elseif gap > LEAP then
		table.clear(tail)
	end
	table.insert(tail, { x = x, z = z })
	if #tail > KEPT then
		table.remove(tail, 1)
	end
end

-- Cette méthode permet de situer le point de la trace à `back` studs derrière un joueur en (x, z), le long de son chemin ; le plus ancien si elle est trop courte.
function Tail.at(tail, x: number, z: number, back: number): (number, number)
	for index = #tail, 1, -1 do
		local step = tail[index]
		local gap = math.sqrt((step.x - x) ^ 2 + (step.z - z) ^ 2)
		if gap >= back and gap > 0 then
			local part = back / gap
			return x + (step.x - x) * part, z + (step.z - z) * part
		end
		back -= gap
		x, z = step.x, step.z
	end
	return x, z
end

-- Cette méthode permet de situer le n-ième gribouillis d'une troupe de `count` qui suit un joueur en (x, z) dans le ciel : autour de lui sur une île, comme
-- partout, et dans ses pas dès que lui, ou celui qui le suit, est sur la route.
function Tail.spot(tail, index: number, count: number, x: number, z: number): (number, number)
	local apart = math.min(APART, (LONGEST - FIRST) / math.max(count - 1, 1))
	local back = FIRST + apart * (index - 1)
	local px, pz = Tail.at(tail, x, z, back)
	if Layout.hasFloor(x, z) and Layout.hasFloor(px, pz) then
		local besideX, besideZ = Layout.followSpot(index, x, z)
		local isTight = (besideX - x) ^ 2 + (besideZ - z) ^ 2 < ROOM * ROOM
		if Layout.hasFloor(besideX, besideZ) and not isTight then
			return besideX, besideZ
		end
	end
	while back > 0 and not Layout.isHeld(px, pz) do
		back -= CLOSER
		px, pz = Tail.at(tail, x, z, math.max(back, 0))
	end
	return px, pz
end

return table.freeze(Tail)
