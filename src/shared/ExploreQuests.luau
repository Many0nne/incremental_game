-- Les quêtes d'après deux heures (#77, docs/design/explorer.md) : à la suite de celles de chaque personnage, et toutes loin de chez lui ; plus celles de
-- Smudge. Même forme que QuestList, qui les reprend. En plus : `clips` et `sheets`, les trombones et papiers calques reçus (server/Clips les donne) ;
-- `coins` ou `gift`, ses pièces ou sa boulette, rangés dans Balance.quests avec les autres.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local ClipArt = require(Shared:WaitForChild("ClipArt"))
local Layout = require(Shared:WaitForChild("Layout"))

local CLIP = { ClipArt.clip, ClipArt.clip }

local ExploreQuests: { any } = {
	{
		id = "sketTrains",
		npc = "sket",
		goal = { on = "pop", where = { kind = "train" }, count = 12 },
		zone = "fair",
		wait = "I have a BIG idea. It's behind the purple gate, and the gate is shut. Come see me when it opens!",
		icon = "page/train",
		coins = 10000,
		clips = 3,
		offer = {
			"Ramps are slow. You know what's fast? TRAINS. Ghost trains!",
			"They're drawn all over the pages of the fair, behind the purple gate.",
			"Paint me {count} and I'll ride them all. {coins} coins and some paper clips!",
		},
		deal = "All aboard!",
		task = "Paint {count} ghost trains at the fair",
		remind = "Ghost trains! Blue, on the pages of the fair. Paint {count}, I'm already late!",
		thanks = { "CHOO CHOO! I rode one. Then I rode under one. Worth it!" },
	},
	{
		id = "sketPipe",
		npc = "sket",
		goal = { on = "boost", where = { index = Layout.SCENERY_INDEX.ramp4 }, count = 3 },
		zone = "docks",
		wait = "I have a dare for you! It's across the river. Get over there first, then we talk!",
		icon = "decor/rampe",
		coins = 12000,
		clips = 3,
		offer = {
			"There's a pipe on the docks, by the water. It jumps the page AND the river.",
			"I bet my left foot that nobody would dare. Please win. I like that foot.",
			"Paint it if it's still white, then fly off it {count} times. {coins} coins!",
		},
		deal = "I dare!",
		task = "Fly off the dock pipe {count} times",
		remind = "The pipe by the water, on the docks. Paint it, run at it, fly! {count} times!",
		thanks = { "You flew over EVERYTHING! My foot says thank you. It can talk now." },
	},
	{
		id = "pigeonCrabs",
		npc = "pigeon",
		goal = { on = "pop", where = { monster = "crab" }, count = 8 },
		zone = "docks",
		wait = "I have a job by the water. The gate is shut. Come back when it isn't.",
		icon = { "monstres/crabe_repos", "monstres/crabe_touche" },
		coins = 12000,
		clips = 3,
		offer = {
			"The crabs on the docks stapled my tie.",
			"I don't wear a tie. That's how bad it is.",
			"Beat {count} of them. {coins} coins. And no, it's not personal. It is.",
		},
		deal = "Consider it done",
		task = "Beat {count} Stapler Crabs",
		remind = "Stapler Crabs. The long page on the docks, and the containers. {count} of them.",
		thanks = { "Good. I feel nothing. That's how I smile." },
	},
	{
		id = "pigeonNest",
		npc = "pigeon",
		goal = { on = "pop", where = { field = "nest" }, count = 200 },
		zone = "hill",
		wait = "I have a job up on Dino Hill. The gate says no. I respect that. Come back when it says yes.",
		icon = "page/oeuf",
		coins = 25000,
		clips = 4,
		offer = {
			"I'm a bird. Up on Dino Hill there is a nest. It isn't mine.",
			"Think about how that feels. No, don't. Just go paint it.",
			"{count} drawings in the nest, so they know I sent you. {coins} coins.",
		},
		deal = "For the nest!",
		task = "Finish {count} drawings in the nest",
		remind = "The nest, at the top of Dino Hill. {count} drawings. I'll wait. I always wait.",
		thanks = { "They moved out? No? Then I'm moving in. One day. Dismissed." },
	},
	{
		id = "mamieSkatepark",
		npc = "mamie",
		goal = { on = "pop", where = { field = "skatepark" }, count = 120 },
		icon = "page/bombe",
		-- Une boulette ici, pas plus loin : elle tombe vers 40 min, avant la porte de la colline
		gift = "any",
		clips = 3,
		offer = {
			"I went to the skatepark. Do you know what I saw? CLEAN WALLS. I almost fainted.",
			"Go there and finish {count} drawings. Make it loud! Make it messy!",
			"I'll give you a paper ball. And tell that skeleton to eat something!",
		},
		deal = "Right away!",
		task = "Finish {count} drawings in the skatepark",
		remind = "The skatepark, back in town, east of the big page. {count} drawings. Chop chop!",
		thanks = { "NOW it's a skatepark! I can smell the paint from here. Take this paper ball, baby!" },
	},
	{
		id = "mamieTent",
		npc = "mamie",
		goal = { on = "turn", where = { field = "bigtop" }, count = 3 },
		zone = "fair",
		wait = "The fair is still shut? WHAT? Then shoo! Come back when the music starts!",
		icon = "gorille/gorille",
		coins = 12000,
		clips = 3,
		offer = {
			"I'm banned from the fair. For LIFE. I tagged the lion. He loved it!",
			"So you'll sign the big tent for me. From the inside!",
			"Finish {count} giant drawings in there. {coins} coins, and don't get caught!",
		},
		deal = "For Mamie!",
		task = "Finish {count} giant drawings at the fair",
		remind = "The page under the big tent, at the fair. {count} giant drawings! Sign them all!",
		thanks = { "Ha! Banned, my foot! Next year, we do the wheel." },
	},
	{
		id = "zazaOctopus",
		npc = "zaza",
		goal = { on = "pop", where = { kind = "octopus" }, count = 25 },
		zone = "docks",
		icon = "page/poulpe",
		coins = 15000,
		clips = 3,
		offer = {
			"I had a vision! {count} octopuses. Or {count} socks. It was foggy.",
			"The docks are full of octopuses. Paint {count}, so I know which it was.",
			"If it was socks, I'll be very embarrassed. {coins} coins!",
		},
		deal = "Not socks!",
		task = "Paint {count} octopuses on the docks",
		remind = "Red octopuses, on both pages of the docks. {count}! I still say socks.",
		thanks = { "Octopuses! I knew it! I also knew it was socks. I was half right!" },
	},
	{
		id = "zazaClips",
		npc = "zaza",
		goal = { on = "clip", count = 4 },
		icon = CLIP,
		coins = 15000,
		clips = 4,
		offer = {
			"My cards flew away! The future is all over the floor, in no order.",
			"I need paper clips. They hide in quiet corners, behind things, all over the world.",
			"Find {count}, keep them, just show me! {coins} coins. I see you looking behind a tree.",
		},
		deal = "I'll look!",
		task = "Find {count} paper clips",
		remind = "Paper clips hide behind things, where nobody goes. {count}! I see them. Not where, though.",
		thanks = { "Perfect! Now the future is in order. Oh no. It's Tuesday. Forever." },
	},
	{
		id = "rockyPark",
		npc = "rocky",
		goal = { on = "turn", where = { field = "first" }, count = 5 },
		icon = "dragon/dragon",
		coins = 30000,
		clips = 4,
		offer = {
			"See the town, way down there? In my day, that park was a puddle. A GOOD puddle.",
			"I want to see giant drawings on it from up here. My eyes are 65 million years old.",
			"Finish {count} of them in the park. {coins} coins, young one.",
		},
		deal = "For the puddle!",
		task = "Finish {count} giant drawings in the park",
		remind = "The big page in town, where you started. {count} giant drawings. I'm watching from here!",
		thanks = { "Beautiful! I saw every one. Well, I saw colors. Well, I heard cheering." },
	},
	{
		id = "rockyMustache",
		npc = "rocky",
		goal = { on = "pop", where = { angry = true }, count = 3 },
		icon = { ClipArt.mustache, ClipArt.mustache },
		coins = 40000,
		sheets = 1,
		offer = {
			"In my day, monsters had style. They had MUSTACHES.",
			"The stain in the alley sells fake ones. Stick them on monsters, and watch out: they get angry!",
			"Beat {count} monsters with mustaches. {coins} coins, and something for your notebook.",
		},
		deal = "So elegant!",
		task = "Beat {count} monsters with mustaches",
		remind = "Mustaches! Smudge sells them, in the alley. Get close to a monster and stick one on. {count} times!",
		thanks = { "What a face! What a fight! I shed a tear. It was a rock. I'm very old." },
	},
	{
		id = "smudgeClips",
		npc = "smudge",
		-- Trouvés depuis toujours : ceux ramassés avant de le connaître comptent
		goal = { stat = "clipsFound", count = 3 },
		icon = CLIP,
		sheets = 1,
		offer = {
			"You didn't see me. I'm a stain. Stains don't talk.",
			"My coat is held by paper clips. No clips, no coat. Nobody wants that.",
			"They fall off everywhere. Look behind things. Find {count}, they're yours: I sell stuff for clips.",
		},
		deal = "Saw nothing!",
		task = "Find {count} paper clips",
		remind = "Paper clips! Behind the couch, the bus stop, that bin over there. {count} of them. Shh.",
		thanks = { "Clips! You're one of us now. Take this tracing paper. Is it stolen? It's... pre-found." },
	},
	{
		id = "smudgeCopy",
		npc = "smudge",
		goal = { on = "traced", count = 1 },
		icon = { ClipArt.sheet, ClipArt.sheet },
		clips = 5,
		offer = {
			"Tracing paper. Best thing in my coat. Stick it on a scribble, in your crew book, at home.",
			"Then start drawings, and let that scribble finish them. It traces itself. One more copy!",
			"Try it once and tell me if it works. I never tested it. {count} copy, and you get clips.",
		},
		deal = "I'll test it",
		task = "Trace {count} scribble",
		remind = "Tracing paper goes on a scribble, in your crew book, at your workshop. Then it must finish drawings.",
		thanks = { "It WORKS? I mean, of course it works. Two of them now. Creepy. I love it." },
	},
	{
		id = "smudgeCoat",
		npc = "smudge",
		goal = { on = "clip", count = 6 },
		icon = CLIP,
		gift = "any",
		offer = {
			"I need a new coat. Same coat. Just less holes, more clips.",
			"Find {count} more clips out there. Keep them! I only need to know where they hide.",
			"I'll give you a paper ball. Somebody left it in my pocket. Yes, MY pocket.",
		},
		deal = "For the coat!",
		task = "Find {count} more paper clips",
		remind = "{count} more clips. They never hide twice in a row in the same place. Clever little things.",
		thanks = { "Look at this coat! No, don't look. Here's your paper ball. Now I have to vanish. Any second." },
	},
}

for _, quest in ExploreQuests do
	-- Le joueur simulé ne les fait que si on le lui demande (tests/lib/Bot, `explores`)
	quest.isExtra = true
	Balance.quests.coins[quest.id] = quest.coins
	Balance.quests.boulettes[quest.id] = quest.gift
end

return table.freeze(ExploreQuests)
