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
-- `zone` : il ne sort d'une boulette qu'une fois cette zone (shared/Zones) ouverte ; absent : dès le début. Tant qu'elle est en chantier (Zones.isComing),
-- ou absente de cette partie (la cité du ciel hors de Studio, shared/Sky), il va dans COMING, pas dans LIST ni BY_ID : le jeu ne le connaît pas (ni
-- boulette, ni carnet, ni case, ni sauvegarde).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Zones = require(Shared:WaitForChild("Zones"))

local ALL: { any } = {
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
		move = "Wets every twin drawing: pays double",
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
		move = "Makes this drawing pay x7",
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
	-- Avec les deux suivants, et ceux d'avant sauf les néons, cela fait quatorze sans aucune chance à 1 % : le chiffre de The Deep End
	{
		id = "kado",
		name = "Kado",
		rarity = "feutre",
		ink = 1,
		family = "porteur",
		perk = "Never travels light",
		move = "Drops ink blobs: go grab them!",
		tic = "rummage",
		every = 2.6,
		lasts = 1.8,
	},
	{
		id = "plouf",
		name = "Plouf",
		rarity = "aquarelle",
		ink = 3,
		family = "bagarreur",
		perk = "Belly flops everywhere",
		move = "Belly flops on everything around",
		tic = "flop",
		every = 2.4,
		lasts = 1.6,
	},
	{
		id = "meduz",
		name = "Méduz",
		rarity = "aquarelle",
		ink = 2,
		family = "supporter",
		zone = "deep",
		perk = "Hair by lightning",
		move = "Makes YOUR brush giant",
		tic = "buzz",
		every = 2.4,
		lasts = 1.6,
	},
	{
		id = "splaf",
		name = "Splaf",
		rarity = "neon",
		family = "peintre",
		zone = "deep",
		perk = "Thinks he is a tsunami",
		move = "Rides a wave across the page",
		tic = "surf",
		every = 2.6,
		lasts = 1.8,
	},
	-- Les trois suivants sortent dès The Deep End : dix-huit sans aucun néon, pour les 17 que demande la cité du ciel (docs/design/ciel.md, partie 5)
	{
		id = "vrill",
		name = "Vrill",
		rarity = "feutre",
		ink = 2,
		family = "peintre",
		zone = "deep",
		perk = "Dizzy since day one",
		move = "Drills straight through a few drawings",
		tic = "dizzy",
		every = 2.6,
		lasts = 1.8,
	},
	{
		id = "ouate",
		name = "Ouate",
		rarity = "aquarelle",
		family = "supporter",
		zone = "deep",
		perk = "Rains on every party",
		move = "Keeps your paint wet much longer",
		tic = "wring",
		every = 2.8,
		lasts = 2,
	},
	{
		id = "bizou",
		name = "Bizou",
		rarity = "aquarelle",
		ink = 1,
		family = "bagarreur",
		zone = "deep",
		perk = "Pirate with a sweet nose",
		move = "Stings the {count} closest drawings",
		tic = "kiss",
		every = 2.4,
		lasts = 1.6,
	},
	{
		id = "flash",
		name = "Flash",
		rarity = "neon",
		ink = 3,
		family = "peintre",
		zone = "sky",
		perk = "Trips on his own laces",
		move = "Zigzags across the page like lightning",
		tic = "ready",
		every = 2.2,
		lasts = 1.4,
	},
}

local Characters = { LIST = {} :: { any }, BY_ID = {}, COMING = {} :: { any } }

-- Cette méthode permet de compléter une fiche : hauteur, phrase de son coup, images.
local function finish(character: any)
	character.height = character.height or 5
	character.move = string.gsub(character.move, "{count}", tostring((Balance.moves :: any)[character.id].count))
	character.rest = `gribouillis/{character.id}_repos`
	character.paint = `gribouillis/{character.id}_peinture`
end

for _, character in ALL do
	finish(character)
	if character.zone and (not Zones.BY_ID[character.zone] or Zones.isComing(character.zone)) then
		table.insert(Characters.COMING, character)
	else
		table.insert(Characters.LIST, character)
		Characters.BY_ID[character.id] = character
	end
end

-- Cette méthode permet de savoir si un gribouillis peut sortir d'une boulette, selon les zones ouvertes du joueur ; nil : aucune.
function Characters.isOut(character: any, zones: { [string]: boolean }?): boolean
	return character.zone == nil or (zones ~= nil and zones[character.zone] == true)
end

-- Cette méthode permet de savoir si un gribouillis est un Bagarreur : lui et ses coups visent d'abord les monstres.
function Characters.isFighter(id: string): boolean
	return Characters.BY_ID[id].family == "bagarreur"
end

return table.freeze(Characters)
