-- Petit monde d'essai, pour les tests et tools/fields.luau seulement : la page du jeu, une petite page sans grand dessin, sa voisine à
-- deux studs, et une grande avec grand dessin. À des hauteurs et des places différentes ; rien de tout cela n'existe dans le jeu.
local TrialWorld = {}

-- Cette méthode permet de lister les pages d'essai ; la première est celle du jeu.
function TrialWorld.fields(loader)
	local Fields = loader:require("src/shared/Fields")
	return {
		Fields.LIST[1],
		{ id = "small", x = 200, z = 10, halfX = 20, halfZ = 15, y = 6, small = 4, medium = 0, work = 1, gain = 1 },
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
			work = 2,
			gain = 1.5,
		},
	}
end

-- Pages prévues par le plan du monde ouvert, avec les monstres de leur zone (shared/Species) : centre, taille, dessins, difficulté et gain
-- provisoires. À retirer quand Fields les aura toutes.
local PLANNED = {
	{ "skatepark", 135, -10, 84, 60, 0.4, 8, 4, 1.1, 1.05 },
	{ "quay", -20, -132, 160, 44, 0.9, 11, 5, 1.2, 1.2 },
	{ "deck", 110, -140, 72, 60, 12, 7, 3, 1.3, 1.25 },
	{ "bigtop", 320, 0, 100, 100, 16.4, 10, 6, 1.5, 1.45, { x = 0, z = -20 } },
	{ "ghosts", 340, 95, 130, 40, 16.4, 8, 4, 1.6, 1.5 },
	{ "nest", 205, -190, 56, 44, 44, 6, 1, 1.9, 1.8 },
	{ "hill", 330, -235, 180, 140, 36.4, 24, 13, 2, 1.9, { x = 0, z = -26 } },
}

-- Cette méthode permet de lister les pages du monde ouvert où vivent des monstres ; la première est celle du jeu.
function TrialWorld.planned(loader)
	local list = { loader:require("src/shared/Fields").LIST[1] }
	for _, row in PLANNED do
		local id, x, z, width, depth, y, small, medium, work, gain, big = table.unpack(row :: any)
		table.insert(list, {
			id = id,
			x = x,
			z = z,
			halfX = width / 2,
			halfZ = depth / 2,
			y = y,
			small = small,
			medium = medium,
			work = work,
			gain = gain,
			big = big,
		})
	end
	return list
end

return TrialWorld
