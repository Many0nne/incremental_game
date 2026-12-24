-- Petit monde d'essai, pour les tests et tools/fields.luau seulement : la page du jeu, une petite page sans grand dessin, sa voisine à
-- deux studs, et une grande avec grand dessin. À des hauteurs et des places différentes ; rien de tout cela n'existe dans le jeu.
local TrialWorld = {}

-- Cette méthode permet de lister les pages d'essai ; la première est celle du jeu.
function TrialWorld.fields(loader)
	local Fields = loader:require("src/shared/Fields")
	-- Les dessins du Parc : un genre de plus dans le jeu ne change pas ces mesures
	local town = Fields.LIST[1].kinds
	return {
		Fields.LIST[1],
		{
			id = "small",
			x = 200,
			z = 10,
			halfX = 20,
			halfZ = 15,
			y = 6,
			small = 4,
			medium = 0,
			kinds = town,
			work = 1,
			gain = 1,
		},
		{
			id = "neighbour",
			x = 242,
			z = 10,
			halfX = 20,
			halfZ = 15,
			y = 6,
			small = 4,
			medium = 0,
			kinds = { "banana", "eye" },
			work = 1.5,
			gain = 1.25,
		},
		{
			id = "large",
			x = -200,
			z = 20,
			halfX = 90,
			halfZ = 70,
			y = -3,
			small = 24,
			medium = 13,
			big = { x = 10, z = -26 },
			bigs = Fields.LIST[1].bigs,
			kinds = town,
			work = 2,
			gain = 1.5,
		},
	}
end

-- Cette méthode permet de lister les pages du jeu où vivent des monstres (shared/Species) ; la première est celle où l'on arrive.
function TrialWorld.planned(loader)
	local Fields = loader:require("src/shared/Fields")
	local Species = loader:require("src/shared/Species")
	local list = {}
	for _, field in Fields.LIST do
		if Species.PAGES[field.id] then
			table.insert(list, field)
		end
	end
	return list
end

return TrialWorld
