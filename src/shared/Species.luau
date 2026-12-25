-- Les monstres des pages, et rien que des données : en ajouter un, c'est ajouter une entrée à LIST, puis dire dans PAGES où il vit. Les
-- règles (server/Monsters) n'en connaissent aucun en particulier ; celles qui valent pour tous sont dans Balance.monsters.
--
-- `id` : nom envoyé au client et cité par les quêtes (`where = { monster = "eraser" }`) ; à ne jamais changer ni réutiliser.
-- `level` : le plus bas auquel on le rencontre ; `health`, `coins` et `ink` valent à ce niveau, et montent avec lui (Balance.monsters.perLevel).
-- `health` : un coup de gribouillis en enlève 1. `speed` : studs par seconde (un joueur marche à 16). `radius` : son encombrement au sol.
-- `windup` : secondes où il s'arrête et annonce son coup ; `every` : secondes entre deux coups. `hit` : points de vie qu'un coup enlève (Balance.health).
-- `back` : secondes avant qu'il revienne, une fois battu.
-- `coins`, `ink` : ce que valent ses jetons, en tout ; `boulette` : chance qu'il en laisse une.
-- Facultatifs : `clips`, les trombones qu'il laisse à coup sûr ; `isBoss` : un mini-boss, de passage (server/Grumble). Il ne craint la troupe que si son joueur
-- peint lui aussi (Monsters.hurt), et aucune moustache ne lui va (server/Pocket).
--
-- Ceux de la cité du ciel sont dans SkyFolk, qui les ajoute ici quand elle est là.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Balance"))

export type Species = {
	id: string,
	name: string,
	level: number,
	health: number,
	speed: number,
	radius: number,
	windup: number,
	every: number,
	hit: number,
	back: number,
	coins: number,
	ink: number,
	boulette: number,
	clips: number?,
	isBoss: boolean?,
}

-- Un repaire : l'espèce, son niveau, et sa place sur la page, de -1 à 1 du bord ouest au bord est (`x`) et du nord au sud (`z`)
export type Lair = { species: string, level: number, x: number, z: number }

local LIST: { Species } = {
	-- La gomme de la ville : lente, elle prévient longtemps
	{
		id = "eraser",
		name = "Eraser",
		level = 1,
		health = 26,
		speed = 9,
		radius = 2.5,
		windup = 0.9,
		every = 2.6,
		hit = 15,
		back = 100,
		coins = 45,
		ink = 20,
		boulette = 0.01,
	},
	-- Le crabe agrafeuse du port : il pince plus souvent
	{
		id = "crab",
		name = "Stapler Crab",
		level = 3,
		health = 72,
		speed = 10.5,
		radius = 2.5,
		windup = 0.8,
		every = 2.3,
		hit = 20,
		back = 130,
		coins = 100,
		ink = 50,
		boulette = 0.015,
	},
	-- Le ballon clown de la fête : le plus rapide
	{
		id = "clown",
		name = "Balloon Clown",
		level = 5,
		health = 76,
		speed = 12,
		radius = 2.5,
		windup = 0.75,
		every = 2.4,
		hit = 25,
		back = 170,
		coins = 220,
		ink = 110,
		boulette = 0.02,
	},
	-- Le taille-crayosaure de la colline : gros, lourd, et il frappe fort
	{
		id = "sharpener",
		name = "Sharpenosaur",
		level = 8,
		health = 94,
		speed = 11,
		radius = 4,
		windup = 0.9,
		every = 2.6,
		hit = 33,
		back = 240,
		coins = 1200,
		ink = 600,
		boulette = 0.03,
	},
	-- Le poisson perforatrice du fond de la mer
	{
		id = "punch",
		name = "Punch Fish",
		level = 10,
		health = 130,
		speed = 12,
		radius = 3,
		windup = 0.8,
		every = 2.4,
		hit = 33,
		back = 240,
		coins = 2600,
		ink = 1300,
		boulette = 0.04,
	},
}

local Species = {
	LIST = LIST,
	BY_ID = {} :: { [string]: Species },
	-- Qui vit où, par `id` de page (Fields) : un ou deux par page. Une page absente n'en a aucun ; la ruelle (`alley`) n'en aura jamais
	PAGES = {
		first = {
			{ species = "eraser", level = 1, x = 0.62, z = 0.3 },
			{ species = "eraser", level = 2, x = -0.62, z = -0.35 },
		},
		skatepark = { { species = "eraser", level = 3, x = 0.3, z = -0.3 } },
		quay = {
			{ species = "crab", level = 3, x = -0.6, z = 0 },
			{ species = "crab", level = 3, x = 0.6, z = 0 },
		},
		deck = { { species = "crab", level = 4, x = 0, z = -0.4 } },
		bigtop = {
			{ species = "clown", level = 5, x = -0.6, z = 0.4 },
			{ species = "clown", level = 6, x = 0.6, z = -0.4 },
		},
		ghosts = { { species = "clown", level = 6, x = 0.5, z = 0 } },
		nest = { { species = "sharpener", level = 8, x = 0, z = -0.3 } },
		hill = {
			{ species = "sharpener", level = 8, x = 0.6, z = 0.4 },
			{ species = "sharpener", level = 9, x = -0.6, z = -0.4 },
		},
		reef = {
			{ species = "punch", level = 10, x = 0.6, z = 0.4 },
			{ species = "punch", level = 11, x = -0.6, z = -0.4 },
		},
		tongue = { { species = "punch", level = 10, x = 0.5, z = 0.2 } },
	} :: { [string]: { Lair } },
	-- Le mini-boss qui se pose parfois au milieu d'une page, par `id` de page ; son rang y suit ceux des repaires
	GUESTS = {} :: { [string]: Lair },
}

for _, species in LIST do
	Species.BY_ID[species.id] = species
end

-- Cette méthode permet de situer un repaire sur sa page (`field`), assez loin du bord pour que son monstre y tienne.
function Species.homeOf(field, lair: Lair): (number, number)
	local margin = Species.BY_ID[lair.species].radius + Balance.monsters.edge
	local reachX, reachZ = math.max(field.halfX - margin, 0), math.max(field.halfZ - margin, 0)
	return field.x + math.clamp(lair.x * field.halfX, -reachX, reachX),
		field.z + math.clamp(lair.z * field.halfZ, -reachZ, reachZ)
end

-- Cette méthode permet de connaître la vie d'un monstre selon son niveau.
function Species.health(species: Species, level: number): number
	return math.round(species.health * (1 + Balance.monsters.perLevel.health * (level - species.level)))
end

-- Cette méthode permet de connaître ce que valent les jetons d'un monstre selon son niveau : ses pièces, puis son encre.
function Species.loot(species: Species, level: number): (number, number)
	local rate = 1 + Balance.monsters.perLevel.loot * (level - species.level)
	return math.round(species.coins * rate), math.round(species.ink * rate)
end

return table.freeze(Species)
