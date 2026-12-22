-- Catalogue des achats : ce que le joueur possède, ce qui vient ensuite et à quel prix. Lu par le serveur et l'interface.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Balance"))

local Upgrades = {
	KINDS = { "pot", "brush", "scribble" },
	-- Attribut du joueur (et champ de son portefeuille) qui porte le palier de chaque famille d'achat
	FIELDS = { pot = "PotTier", brush = "BrushTier", scribble = "Scribbles" },
	LISTS = { pot = Balance.pots, brush = Balance.brushes, scribble = Balance.scribbles },
}

-- Cette méthode permet d'obtenir le prochain article d'une famille lorsqu'on connaît le palier possédé (nil au maximum).
function Upgrades.next(kind: string, tier: number)
	return Upgrades.LISTS[kind][tier + 1]
end

-- Cette méthode permet de trouver le prochain achat le moins cher, toutes familles confondues, lorsque l'interface
-- l'annonce ; `tierOf` renvoie le palier possédé d'une famille.
function Upgrades.cheapest(tierOf: (kind: string) -> number): (string?, any)
	local bestKind, best = nil, nil
	for _, kind in Upgrades.KINDS do
		local item = Upgrades.next(kind, tierOf(kind))
		if item and (best == nil or item.price < best.price) then
			bestKind, best = kind, item
		end
	end
	return bestKind, best
end

return table.freeze(Upgrades)
