-- Catalogue des dessins de la zone Le Terrain vague : taille, effet, couleur de l'encre, images, et zones du grand dessin.
-- Les noms d'images sont ceux de assets/art/ (voir Art.luau).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Art = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Art"))

local Drawings = {
	-- Côté du carré de papier qu'occupe un dessin, en studs
	CLASS_SIZE = { small = 14, medium = 20 },
	-- Rayon où le pinceau touche un dessin, en part de ce côté : un dessin ne remplit pas tout son carré
	TOUCH_RATIO = 0.4,

	-- `effect` : ce que déclenche le dessin une fois fini ; `ink` : couleur des gouttes, numéro de ModelKit.PAINTS
	KINDS = {
		boombox = {
			class = "medium",
			effect = "beat",
			ink = 3,
			line = "page/boombox_trait",
			fill = "page/boombox_rempli",
		},
		spray = { class = "medium", effect = "rain", ink = 1, line = "page/bombe_trait", fill = "page/bombe_rempli" },
		truck = { class = "medium", ink = 2, line = "page/truck_trait", fill = "page/truck_rempli" },
		shark = { class = "medium", ink = 2, line = "page/requin_trait", fill = "page/requin_rempli" },
		skull = { class = "small", ink = 1, line = "page/crane_trait", fill = "page/crane_rempli" },
		skate = { class = "small", ink = 3, line = "page/skate_trait", fill = "page/skate_rempli" },
		rat = { class = "small", ink = 2, line = "page/rat_trait", fill = "page/rat_rempli" },
		eye = { class = "small", ink = 1, line = "page/oeil_trait", fill = "page/oeil_rempli" },
	},

	-- Le grand dessin, un dragon endormi : encombrement et images. ZONES : centre et rayon de chaque zone par rapport au
	-- sien, déduits de la boîte de son image
	BIG_SIZE = { x = 76, z = 38 },
	BIG_LINE = "dragon/dragon_trait",
	BIG_FILL = "dragon/dragon_rempli",
	ZONES = {},
}

for zone = 1, 10 do
	local name = string.format("dragon/dragon_zone_%02d", zone)
	local box = Art.box(name)
	Drawings.ZONES[zone] = {
		x = (box.x + box.width / 2 - 0.5) * Drawings.BIG_SIZE.x,
		z = (box.y + box.height / 2 - 0.5) * Drawings.BIG_SIZE.z,
		radius = (box.width * Drawings.BIG_SIZE.x + box.height * Drawings.BIG_SIZE.z) * 0.2,
		image = name,
	}
end

-- Cette méthode permet de lister les dessins d'une taille, toujours dans le même ordre, lorsqu'un emplacement se dessine.
function Drawings.byClass(class: string): { string }
	local list = {}
	for kind, drawing in Drawings.KINDS do
		if drawing.class == class then
			table.insert(list, kind)
		end
	end
	table.sort(list)
	return list
end

return table.freeze(Drawings)
