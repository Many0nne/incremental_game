-- Les gribouillis à collectionner, et rien que des données : en ajouter un, c'est ajouter une entrée à LIST (et ses images
-- dans assets/art/gribouillis). Les règles (server/Collection, server/Troop) n'en connaissent aucun en particulier.
--
-- `id` : nom enregistré dans la sauvegarde, envoyé au client et porté par ses images ; à ne jamais changer ni réutiliser.
-- `rarity` : `id` de Balance.boulettes.rarities. `family` : range le carnet, sans bonus.
-- `ink` : sa couleur, numéro de ModelKit.PAINTS (1 rouge, 2 bleu, 3 jaune) ; absent : violet, il va partout.
-- `perk` : sa phrase au présentoir de l'atelier, pour ceux qui y sont vendus avec leur case.
-- `height` : hauteur de l'autocollant en studs (5 par défaut). `tic` : ce qu'il fait à l'arrêt (joué par TroopView), `every` /
-- `lasts` : en secondes ; sans tic, il respire.
local LIST = {
	{
		id = "blot",
		name = "Blot",
		rarity = "crayon",
		ink = 2,
		family = "peintre",
		perk = "Always hungry for paint",
		tic = "lick",
		every = 2.6,
		lasts = 1.5,
	},
	{
		id = "zippy",
		name = "Zippy",
		rarity = "crayon",
		ink = 3,
		family = "supporter",
		perk = "Way too much energy",
		tic = "circle",
		every = 0.6,
		lasts = 3.2,
	},
	{
		id = "grumpf",
		name = "Grumpf",
		rarity = "crayon",
		ink = 1,
		family = "bagarreur",
		perk = "Picks fights with air",
		height = 5.2,
		tic = "box",
		every = 1.8,
		lasts = 1.7,
	},
	{
		id = "plume",
		name = "Plume",
		rarity = "crayon",
		family = "porteur",
		perk = "Head in the clouds",
		tic = "trip",
		every = 4,
		lasts = 1.9,
	},
	{ id = "mine", name = "Mine", rarity = "crayon", ink = 3, family = "peintre" },
	{ id = "krok", name = "Krok", rarity = "feutre", ink = 1, family = "bagarreur" },
	{ id = "skwiz", name = "Skwiz", rarity = "feutre", ink = 2, family = "peintre" },
	{ id = "radin", name = "Radin", rarity = "feutre", ink = 3, family = "porteur" },
	{ id = "boucan", name = "Boucan", rarity = "feutre", ink = 2, family = "supporter" },
	{ id = "tako", name = "Tako", rarity = "aquarelle", ink = 2, family = "peintre" },
	{ id = "buvard", name = "Buvard", rarity = "aquarelle", family = "porteur" },
	{ id = "piko", name = "Piko", rarity = "aquarelle", ink = 1, family = "bagarreur" },
	{ id = "volt", name = "Volt", rarity = "neon", ink = 3, family = "supporter" },
	{ id = "megalo", name = "Mégalo", rarity = "neon", ink = 1, family = "bagarreur" },
}

local Characters = { LIST = LIST, BY_ID = {} }

for _, character: any in LIST do
	character.height = character.height or 5
	character.rest = `gribouillis/{character.id}_repos`
	character.paint = `gribouillis/{character.id}_peinture`
	Characters.BY_ID[character.id] = character
end

return table.freeze(Characters)
