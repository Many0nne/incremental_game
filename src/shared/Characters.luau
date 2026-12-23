-- Les gribouillis à collectionner, et rien que des données : en ajouter un, c'est ajouter une entrée à LIST (et ses images
-- dans assets/art/gribouillis). Les règles (server/Collection, server/Troop) n'en connaissent aucun en particulier.
--
-- `id` : nom enregistré dans la sauvegarde, envoyé au client et porté par ses images ; à ne jamais changer ni réutiliser.
-- `rarity` : `id` de Balance.boulettes.rarities. `family` : range le carnet, sans bonus.
-- `ink` : sa couleur, numéro de ModelKit.PAINTS (1 rouge, 2 bleu, 3 jaune) ; absent : violet, il va partout.
-- `perk` : son caractère en une phrase, au présentoir de l'atelier et dans le carnet.
-- `move` : son coup en six mots au plus, dans le carnet ; `{count}` : nombre de dessins, lu dans Balance.moves.
-- `height` : hauteur de l'autocollant en studs (5 par défaut). `tic` : ce qu'il fait à l'arrêt (client/Tics), `every` /
-- `lasts` : en secondes ; sans tic, il respire.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Balance"))

local LIST = {
	{
		id = "blot",
		name = "Blot",
		rarity = "crayon",
		ink = 2,
		family = "peintre",
		perk = "Always hungry for paint",
		move = "Splashes the {count} closest drawings",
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
		move = "Makes the whole crew run faster",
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
		move = "Punches paint into the big drawing",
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
		move = "Planes finish {count} faraway started drawings",
		tic = "trip",
		every = 4,
		lasts = 1.9,
	},
	{
		id = "mine",
		name = "Mine",
		rarity = "crayon",
		ink = 3,
		family = "peintre",
		perk = "Sharpens his own head",
		move = "Finishes every twin drawing, paid double",
		tic = "sharpen",
		every = 2.6,
		lasts = 1.5,
	},
	{
		id = "krok",
		name = "Krok",
		rarity = "feutre",
		ink = 1,
		family = "bagarreur",
		perk = "Bites first, asks later",
		move = "Eats the {count} closest small drawings",
		tic = "snap",
		every = 2.2,
		lasts = 1.2,
	},
	{
		id = "skwiz",
		name = "Skwiz",
		rarity = "feutre",
		ink = 2,
		family = "peintre",
		perk = "Hiccups paint",
		move = "Paints everything on its next run",
		tic = "hiccup",
		every = 2.4,
		lasts = 1.4,
	},
	{
		id = "radin",
		name = "Radin",
		rarity = "feutre",
		ink = 3,
		family = "porteur",
		perk = "Counts every coin",
		move = "Makes this drawing pay triple",
		tic = "rattle",
		every = 2.8,
		lasts = 1.6,
	},
	{
		id = "boucan",
		name = "Boucan",
		rarity = "feutre",
		ink = 2,
		family = "supporter",
		perk = "Thinks he can sing",
		move = "Wakes up {count} half-painted drawings",
		tic = "sing",
		every = 2.2,
		lasts = 2,
	},
	{
		id = "tako",
		name = "Tako",
		rarity = "aquarelle",
		ink = 2,
		family = "peintre",
		perk = "Judges every line",
		move = "Wets {count} drawings: they pay double",
		tic = "judge",
		every = 2.8,
		lasts = 2.2,
	},
	{
		id = "buvard",
		name = "Buvard",
		rarity = "aquarelle",
		family = "porteur",
		perk = "Hides behind his paper",
		move = "Adds paper sheets: jars hold more",
		tic = "hide",
		every = 2.6,
		lasts = 2.4,
	},
	{
		id = "piko",
		name = "Piko",
		rarity = "aquarelle",
		ink = 1,
		family = "bagarreur",
		perk = "Just wants a hug",
		move = "Spikes every drawing all around",
		tic = "hug",
		every = 2.4,
		lasts = 1.8,
	},
	{
		id = "volt",
		name = "Volt",
		rarity = "neon",
		ink = 3,
		family = "supporter",
		perk = "Blows every fuse",
		move = "Zaps the {count} closest drawings",
		tic = "zap",
		every = 2,
		lasts = 1.2,
	},
	{
		id = "megalo",
		name = "Mégalo",
		rarity = "neon",
		ink = 1,
		family = "bagarreur",
		perk = "Thinks he is huge",
		move = "Turns giant and stomps on drawings",
		tic = "roar",
		every = 2.4,
		lasts = 1.6,
	},
}

local Characters = { LIST = LIST, BY_ID = {} }

for _, character: any in LIST do
	character.height = character.height or 5
	character.move = string.gsub(character.move, "{count}", tostring((Balance.moves :: any)[character.id].count))
	character.rest = `gribouillis/{character.id}_repos`
	character.paint = `gribouillis/{character.id}_peinture`
	Characters.BY_ID[character.id] = character
end

-- Cette méthode permet de savoir si un gribouillis est un Bagarreur : lui et ses coups visent d'abord les monstres.
function Characters.isFighter(id: string): boolean
	return Characters.BY_ID[id].family == "bagarreur"
end

return table.freeze(Characters)
