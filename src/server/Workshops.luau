-- Qui occupe quel atelier : un par joueur, attribué à l'arrivée et rendu au départ. Règles pures, sans service Roblox.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))

local Workshops = {}

-- Ceux du milieu d'abord : ce sont les plus proches de la page
local ORDER = {}
for index in Layout.WORKSHOPS do
	ORDER[index] = index
end
table.sort(ORDER, function(a, b)
	local gapA, gapB = math.abs(Layout.WORKSHOPS[a].x), math.abs(Layout.WORKSHOPS[b].x)
	return if gapA == gapB then a > b else gapA < gapB
end)

-- Cette méthode permet de commencer avec tous les ateliers libres ; [numéro] = joueur qui l'occupe.
function Workshops.new(): { [number]: number }
	return {}
end

-- Cette méthode permet de connaître l'atelier d'un joueur ; 0 : la place commune, ou personne.
function Workshops.of(taken: { [number]: number }, id: number): number
	for index, owner in taken do
		if owner == id then
			return index
		end
	end
	return 0
end

-- Cette méthode permet de donner un atelier à un joueur qui arrive, toujours le même s'il en a déjà un ; 0 quand tous sont pris : il
-- partage alors la place commune (Layout.SPARE).
function Workshops.claim(taken: { [number]: number }, id: number): number
	local own = Workshops.of(taken, id)
	if own > 0 then
		return own
	end
	for _, index in ORDER do
		if not taken[index] then
			taken[index] = id
			return index
		end
	end
	return 0
end

-- Cette méthode permet de rendre l'atelier d'un joueur qui part.
function Workshops.release(taken: { [number]: number }, id: number)
	local own = Workshops.of(taken, id)
	if own > 0 then
		taken[own] = nil
	end
end

return table.freeze(Workshops)
