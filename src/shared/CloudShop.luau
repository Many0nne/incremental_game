-- La Cloud Shop, à l'étage 3 du château du ciel (docs/design/ciel.md, partie 6) : deux paires de pots et un rouleau, pour qui a déjà la baignoire et
-- l'Airbrush. Elle n'existe qu'avec la cité : `install` ajoute ses articles aux listes du jeu, avant qu'on ne les lise (shared/Sky). Étagères : Shelves ;
-- modèles : PotModel, BrushModel.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Layout = require(Shared:WaitForChild("Layout"))
local Zones = require(Shared:WaitForChild("Zones"))

local CloudShop = {
	ID = "cloud",
	-- L'étage du château où elle est : peint, on y achète
	STOREY = 3,
	-- Au fond à gauche, dos au coin, tournée vers le milieu de la salle et vers la caméra, qui vient du sud
	PLACE = { x = -29, z = -888, turn = 45, counter = { x = -23, z = -882, radius = 13 } },
	POTS = {
		{
			name = "Rain Cloud",
			perk = "Holds 100,000 ink",
			price = 600000,
			capacity = 100000,
			pour = 26,
			shop = "cloud",
		},
		{
			name = "Storm Cloud",
			perk = "Holds 200,000 ink",
			price = 3000000,
			capacity = 200000,
			pour = 32,
			shop = "cloud",
		},
	},
	-- Aucun cran pour lui (Balance.notches.shops) : il vaut d'emblée mieux que l'Airbrush et ses quatre crans
	BRUSH = {
		name = "Cloud Roller",
		shop = "cloud",
		perk = "Paints a giant band",
		price = 1500000,
		shape = "band",
		width = 34,
		depth = 22,
		work = 12,
	},
}

-- Cette méthode permet d'ouvrir la boutique dans les listes du jeu, avec la cité.
function CloudShop.install()
	(Layout.SHOPS :: any)[CloudShop.ID] = CloudShop.PLACE;
	(Zones.SHOPS :: any)[CloudShop.ID] = "Cloud Shop"
	for _, pot in CloudShop.POTS do
		table.insert(Balance.pots, pot)
	end
	table.insert(Balance.brushes, CloudShop.BRUSH :: any)
end

return table.freeze(CloudShop)
