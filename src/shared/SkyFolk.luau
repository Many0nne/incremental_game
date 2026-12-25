-- Qui vit dans la cité du ciel (docs/design/ciel.md, partie 6), et rien que des données : Kite Bully, Big Grumble, Loopy et ses cinq quêtes. Elles
-- n'entrent dans les listes du jeu (Species, Layout.CHARACTERS, QuestList) que si la cité est là : `install`, appelée par Sky.install. Les règles :
-- server/Monsters pour les deux monstres, server/Grumble pour les visites du second, server/Quests et server/Haul pour les quêtes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Layout = require(Shared:WaitForChild("Layout"))
local QuestList = require(Shared:WaitForChild("QuestList"))
local Species = require(Shared:WaitForChild("Species"))

local SkyFolk = {
	KITE = "kite",
	GRUMBLE = "grumble",
}

SkyFolk.SPECIES = {
	-- Le cerf-volant à dents des pages du ciel : le plus rapide de tous, toujours moins qu'un joueur
	{
		id = SkyFolk.KITE,
		name = "Kite Bully",
		level = 12,
		health = 170,
		speed = 13,
		radius = 3,
		windup = 0.8,
		every = 2.4,
		hit = 33,
		back = 240,
		coins = 3400,
		ink = 1700,
		boulette = 0.04,
	},
	-- L'orage en personne. Lent, énorme, et il prévient longtemps. Ni pièces ni encre : des trombones, et parfois une boulette
	{
		id = SkyFolk.GRUMBLE,
		name = "Big Grumble",
		level = 15,
		health = 800,
		speed = 9,
		radius = 5,
		windup = 1.2,
		every = 3.2,
		hit = 20,
		back = Balance.grumble.every,
		coins = 0,
		ink = 0,
		boulette = 0.25,
		clips = 3,
		isBoss = true,
	},
} :: { Species.Species }

-- Repaires des pages du ciel
SkyFolk.PAGES = {
	kites = { { species = "kite", level = 12, x = -0.5, z = 0.4 }, { species = "kite", level = 12, x = 0.6, z = 0 } },
	court = { { species = "kite", level = 13, x = -0.5, z = 0.4 }, { species = "kite", level = 13, x = 0.6, z = -0.2 } },
	roof = { { species = "kite", level = 13, x = 0.5, z = -0.2 } },
} :: { [string]: { Species.Lair } }

-- Big Grumble n'a pas de repaire : il se pose au milieu de l'une de ces deux pages (server/Grumble)
SkyFolk.GUESTS = {
	court = { species = "grumble", level = 15, x = 0, z = 0 },
	roof = { species = "grumble", level = 15, x = 0, z = 0 },
} :: { [string]: Species.Lair }

-- Loopy : à l'arrivée, entre la cuve et le moulin, puis dans son hangar (`upstairs`) une fois peint l'étage `floor` du château (Story.place)
SkyFolk.LOOPY = {
	name = "Loopy",
	x = -14,
	z = -512,
	radius = 9,
	upstairs = { floor = 1, x = -18, z = -833, radius = 9 },
}

-- Même forme que QuestList ; `coins` va rejoindre Balance.quests avec les autres. Images : celles d'autres choses, en attendant les leurs
SkyFolk.QUESTS = {
	{
		id = "loopyMill",
		npc = "loopy",
		-- Un étage déjà peint compte : il se mesure
		goal = { city = "mill", count = 1 },
		zone = "sky",
		icon = "page/bombe",
		coins = 80000,
		clips = 3,
		offer = {
			"I'm Loopy, the best pilot in the sky! I'm also scared of heights. Don't look down. I never do.",
			"See that white windmill? No wind, no flying! Paint its first floor. It drinks {ink} ink.",
			"Hold your brush on it with full jars. You get {coins} coins, and I get a breeze!",
		},
		deal = "Wind, please!",
		task = "Paint {count} floor of the windmill",
		remind = "The windmill, on the first island! Bring your ink and hold your brush on it. Several trips are fine.",
		thanks = { "WIND! My plane moved! I screamed. Did you hear me scream? Good scream." },
	},
	{
		id = "loopyCourt",
		npc = "loopy",
		-- Déjà atteinte, elle compte (server/Haul)
		goal = { stat = "courtSeen" },
		zone = "sky",
		icon = "page/mouette",
		coins = 90000,
		clips = 3,
		offer = {
			"There's a castle across the gap. A pilot should go and look. So YOU go.",
			"Hold your brush at the edge: you paint your own road! Keep walking, it falls behind you.",
			"Touch the castle yard, then come and tell me. {coins} coins! Is it high? Don't tell me.",
		},
		deal = "I'll walk!",
		task = "Reach the castle yard",
		remind = "Go to the edge, hold your brush, and walk to the castle. I'll watch. With my eyes closed.",
		thanks = { "You walked on PAINT? Over NOTHING? I need to sit down. I am sitting down." },
	},
	{
		id = "loopyJars",
		npc = "loopy",
		-- Parti de l'île d'arrivée pots pleins, arrivé au château sans tomber (server/Haul)
		goal = { on = "haul", count = 3 },
		zone = "sky",
		icon = { "butin/goutte_encre", "butin/goutte_encre" },
		coins = 110000,
		clips = 3,
		offer = {
			"Pilots deliver things! I would, but my plane is paper. Ink makes it soggy.",
			"Fill your jars on the first island, then carry them to the castle on your road. No falling!",
			"Do it {count} times for {coins} coins. If you fall, half your ink says bye-bye.",
		},
		deal = "I'll deliver!",
		task = "Carry full jars to the castle {count} times",
		remind = "FULL jars, from the first island to the castle. No falling! {count} times. Walk around the storm!",
		thanks = { "Not one drop on my wings! You're hired. The pay is zero. Here's your pay." },
	},
	{
		id = "loopyKites",
		npc = "loopy",
		goal = { on = "pop", where = { monster = SkyFolk.KITE }, count = 4 },
		zone = "sky",
		icon = { "monstres/clown_repos", "monstres/clown_touche" },
		coins = 120000,
		clips = 4,
		offer = {
			"Kite Bullies! They have teeth. Who gives TEETH to a kite?",
			"They dive at my plane and laugh. They live on the pages up here.",
			"Beat {count} of them with your crew. {coins} coins! Then I'll laugh. From far away.",
		},
		deal = "Cut the string!",
		task = "Beat {count} Kite Bullies",
		remind = "Kite Bullies live on the pages up here. When one dives, step aside! Beat {count}.",
		thanks = { "HA HA! I laughed at them! They're gone, right? Check again. HA!" },
	},
	{
		id = "loopyGrumble",
		npc = "loopy",
		goal = { on = "pop", where = { monster = SkyFolk.GRUMBLE } },
		zone = "sky",
		icon = { "monstres/crayosaure_repos", "monstres/crayosaure_touche" },
		gift = "aquarelle",
		clips = 5,
		offer = {
			"That storm out there? He has a name: Big Grumble. He lands on the castle to sulk.",
			"He comes when you spend time up here. You'll hear him grumble first. So rude!",
			"Beat him once, you AND your crew: he only fears people who paint. I'll give you a paper ball!",
		},
		deal = "No more storm!",
		task = "Beat Big Grumble",
		remind = "Stay up here and he'll land on the castle. Keep painting while your crew fights him!",
		thanks = {
			"You beat the WEATHER? I flew a little today. This high! Fine, it was a hop.",
			"Here, a paper ball. Don't throw it. I tried. It flies better than me.",
		},
	},
} :: { any }

-- Trois trombones se cachent dans la chambre du château, à l'étage 4 : un sur l'étagère du lit, qu'on n'atteint qu'en rebondissant, un derrière lui, un dans le
-- coin d'en face. Même prix que ceux du fond de la mer
SkyFolk.CLIP_COINS, SkyFolk.CLIP_STOREY = 2000, 4
SkyFolk.CLIPS = {
	{ id = "bedShelf", x = -39, z = -906.75, up = 14.2, riddle = "On a shelf only a sleepyhead can reach. Bounce!" },
	{ id = "bedFoot", x = -23, z = -903, riddle = "At the foot of the biggest bed in the sky." },
	{ id = "bedroomCorner", x = 38, z = -904, riddle = "Where sheep get counted, in the emptiest corner." },
} :: { any }

-- Cette méthode permet de faire entrer tout ce monde dans les listes du jeu, avec la cité (Sky.install, qui ne l'appelle qu'une fois).
function SkyFolk.install()
	-- Ici seulement : Clips lit la carte, cité comprise
	local Clips = require(Shared:WaitForChild("Clips"));
	(Clips.coins :: any).sky = SkyFolk.CLIP_COINS
	for _, clip in SkyFolk.CLIPS do
		Clips.add(clip.id, clip.x, clip.z, clip.riddle, clip.up, SkyFolk.CLIP_STOREY)
	end
	for _, species in SkyFolk.SPECIES do
		table.insert(Species.LIST, species)
		Species.BY_ID[species.id] = species
	end
	for id, lairs in SkyFolk.PAGES do
		Species.PAGES[id] = lairs
	end
	for id, lair in SkyFolk.GUESTS do
		Species.GUESTS[id] = lair
	end
	(Layout.CHARACTERS :: any).loopy = SkyFolk.LOOPY
	for _, quest in SkyFolk.QUESTS do
		-- Le joueur simulé ne les fait pas : il n'y a pas de cité dans ses parties (tests/lib/Bot)
		quest.isExtra = true
		Balance.quests.coins[quest.id] = quest.coins
		Balance.quests.boulettes[quest.id] = quest.gift
		table.insert(QuestList, quest)
	end
end

return SkyFolk
