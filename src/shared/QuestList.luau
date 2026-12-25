-- Quêtes du monde à colorier, rien que des données : le serveur les fait avancer (server/Quests), le client les raconte (Dialogue) et les suit
-- (QuestBook, QuestPanel). Chaque personnage a sa suite, dans l'ordre de cette liste ; les suites sont indépendantes, on en mène autant qu'on veut à la fois.
-- Être arrivé jusqu'à lui suffit pour qu'il propose la sienne. Ajouter une quête, c'est ajouter une entrée ici et sa récompense dans Balance.
--
-- `id` : nom enregistré dans la sauvegarde, à ne jamais changer ni réutiliser.
-- `npc` : personnage qui demande et à qui on la rend (sa place est dans Layout.CHARACTERS).
-- `goal`, au choix (`count` : nombre de cases à cocher, 1 par défaut) :
--   { scenery = "ramp1" }             un élément du décor colorié ;
--   { city = "mill", count = 1 }      des étages finis d'un bâtiment de la cité du ciel (shared/City) ;
--   { stat = "pagesTurned" }          une valeur du joueur dans la simulation, déjà atteinte ou non ;
--   { on = "pop", where = { ... } }   des événements de la partie (Sim:emit) dont tous les champs cités correspondent, comptés
--                                     depuis que le joueur a accepté ; `samePage` : repart de zéro à chaque page.
-- `needs` : genres de dessins que la page doit toujours contenir tant qu'il en manque ; ils y sont entourés au feutre vert (QuestMarks).
-- `zone` : zone (shared/Zones) où se fait ce qu'elle demande, si ce n'est pas la ville. Tant que sa porte est fermée, la quête ne se propose pas : le
-- personnage dit `wait`, une phrase, sans « ! ». Obligatoire dès que le but est ailleurs qu'en ville (test Quests).
-- `crew` : couleur de gribouillis (numéro de ModelKit.PAINTS) sans laquelle rien ne se coche ; la carte montre son signe.
-- `icon` : ce qu'elle demande, en image, à gauche de sa phrase dans l'onglet (QuestLog.icon) : le nom d'un dessin sans `_trait` ni `_rempli`
-- (« page/skate »), ou deux images { à faire, faite } pour ce qui n'est pas un dessin à peindre (monstre debout puis assommé, boulette fermée puis ouverte).
-- `badge` : mot collé sur ce dessin (« x2 »).
-- `pose` : allure du personnage une fois la quête rendue, pour toujours ; `early` : il la prend dès que la demande est remplie, sans
-- attendre qu'on la lui rende.
--
-- `clips`, `sheets` : trombones et papiers calques reçus en plus (#77, ExploreQuests : la suite de chacun et les quêtes de Smudge, ajoutées ici à la fin).
--
-- Ses mots, pour quelqu'un qui découvre le jeu à 9 ans (les nombres entre accolades viennent de Balance : Dialogue.fill) :
-- `offer` : 2 à 4 répliques, qui il est et ce qu'il veut, où et comment faire, ce qu'on y gagne ; `deal` : le bouton pour accepter ;
-- `task` : la phrase d'action de la carte ; `remind` : ce qu'il répète tant que ce n'est pas fait ; `thanks` : quand on la lui rend,
-- la dernière réplique dit où aller ensuite s'il n'a plus rien à demander.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local QuestList: { any } = {
	{
		id = "sketRamp",
		npc = "sket",
		goal = { scenery = "ramp1" },
		icon = "decor/rampe",
		pose = "legs",
		offer = {
			"Yo! I'm Sket, best skater in town. No legs? No problem.",
			"See my ramp, right here? All white. Ugly! Get {ink} ink on the big page, then come paint it.",
			"Once it's in color, run at it: you'll FLY! And I'll give you {coins} coins.",
		},
		deal = "Deal!",
		task = "Paint Sket's ramp\nfor {ink} ink",
		remind = "My ramp is still white! Paint drawings on the page to get {ink} ink, then brush my ramp.",
		thanks = { "WOOO! Color! And look: I've got LEGS! Now run at that ramp. Go on, fly!" },
	},
	{
		id = "sketSkates",
		npc = "sket",
		goal = { on = "pop", where = { kind = "skate" }, count = 3 },
		needs = { "skate" },
		icon = "page/skate",
		pose = "skating",
		offer = {
			"Legs, check. Now I need a skateboard. I break three a day.",
			"They're drawn on the big page! I circled them in green. Paint one and it's mine.",
			"Paint me {count} and you get {coins} coins.",
		},
		deal = "Easy!",
		task = "Paint {count} skateboards on the page",
		remind = "Skateboards! They're drawings on the big page, circled in green. Paint {count}!",
		thanks = { "Sweet boards! Watch and learn, slowpoke!" },
	},
	{
		id = "sketPages",
		npc = "sket",
		goal = { stat = "pagesTurned", count = 2 },
		icon = "dragon/dragon",
		offer = {
			"See that wall over there? It needs posters. YOUR posters.",
			"There's one giant drawing on the page. Paint ALL of it: it stands up, and the page flips!",
			"Flip {count} pages in total and I'll give you a paper ball. There's a new friend inside!",
		},
		deal = "I'm no poser!",
		task = "Finish {count} giant drawings",
		remind = "Paint every bit of the giant drawing on the page. {count} pages, or you're a poser!",
		thanks = {
			"Two posters! OK, you're not a poser. Here's your paper ball: open it!",
		},
	},
	{
		id = "pigeonThree",
		npc = "pigeon",
		-- Le chiffre de la porte des quais (Zones)
		goal = { stat = "found", count = 4 },
		icon = { "boulettes/boulette_froissee", "boulettes/boulette_ouverte" },
		pose = "aside",
		offer = {
			"I'm Pigeon. I guard the docks. I can't see you. It's still a no.",
			"See the {count} on that gate? Nobody walks in with less than {count} different scribbles.",
			"Find {count} and you may cross. Plus {coins} coins. Don't smile.",
		},
		deal = "Yes, boss!",
		task = "Find {count} different scribbles",
		remind = "{count} different scribbles. The kiosk in town sells crew slots and paper balls. Shoo.",
		thanks = { "Hm. {count} of them. Fine. You may cross." },
	},
	{
		id = "pigeonGum",
		npc = "pigeon",
		goal = { on = "pop", where = { monster = "eraser" } },
		icon = { "monstres/gomme_repos", "monstres/gomme_touche" },
		pose = "head",
		early = true,
		offer = {
			"Notice anything? MY HEAD. A pink eraser ate it!",
			"They live on the big page, on both sides. Go paint there: one will come for you.",
			"Your crew will fight it, and your brush hurts it too. I get my head, you get {coins} coins.",
		},
		deal = "Let's get it!",
		task = "Beat a pink eraser on the page",
		remind = "Erasers live on both sides of the big page. Get close, and let your crew fight!",
		thanks = {
			"I see you now. Still no.",
			"Mamie Bombe lives on the docks, by the old bus. Say hi. She bites.",
		},
	},
	{
		id = "mamieBus",
		npc = "mamie",
		goal = { scenery = "bus" },
		zone = "docks",
		icon = "decor/bus",
		offer = {
			"I'm Mamie Bombe, queen of graffiti! Those pink erasers ate my arm!",
			"So YOU will paint my old bus, right here. It drinks {ink} ink: fill your jars first!",
			"Then you can pour your ink in it, no need to walk home. And I'll give you a paper ball!",
		},
		deal = "Yes, ma'am!",
		task = "Paint Mamie's bus\nfor {ink} ink",
		remind = "My bus is still naked! Bring {ink} ink and brush it. You can do it in several trips.",
		thanks = { "Ha! Now THAT's a bus! Pour your ink in it whenever you like. Here, a paper ball!" },
	},
	{
		id = "mamieReds",
		npc = "mamie",
		-- Un dessin rouge fini par un gribouillis rouge ; ni zone du grand dessin (sans `color`), ni violet
		goal = { on = "pop", where = { color = 1, by = 1 }, count = 3 },
		-- Tous les rouges, où qu'on aille ; aux docks, à deux pas d'elle : ancres et poulpes
		needs = { "anchor", "octopus", "skull", "skate", "rat", "popcorn", "bone" },
		icon = "page/ancre",
		crew = 1,
		pose = "armed",
		offer = {
			"Now, my arm! I need red. Erasers HATE red.",
			"Red drawings are anchors and octopuses, right here on the docks. I circled them in green.",
			"Start one, then step back: a RED member of your crew must finish it. If YOU finish it, it doesn't count!",
			"{count} of those and my arm grows back. {coins} coins for you!",
		},
		deal = "Go reds!",
		task = "Let your reds finish {count} red drawings",
		remind = "Start a circled drawing, then let a RED crew member finish it. No red one? Look in your notebook!",
		thanks = { "MY ARM! And my spray can! Oh, erasers are going to cry." },
	},
	{
		id = "mamieDoubles",
		npc = "mamie",
		goal = { on = "pop", where = { double = true }, count = 15, samePage = true },
		icon = "page/poulpe",
		badge = "x2",
		offer = {
			"See my silo? I'll spray my face on it. HUGE. But first, impress me!",
			"Start a drawing, then move on. If your crew finishes it while it glows, it pays x2.",
			"I want {count} x2 on ONE page. New page? Back to zero! Win, and you get {coins} coins.",
		},
		deal = "Watch me!",
		task = "Get {count} x2 on one page",
		remind = "Start lots of drawings and keep moving: your crew finishes them for x2. {count} on ONE page!",
		thanks = {
			"Not bad, for a baby! Now look at my silo. LOOK AT IT!",
			"And take these coins. You earned them, baby.",
		},
	},
	{
		id = "sketBoombox",
		npc = "sket",
		-- Une valeur mesurée : les cases se décochent quand les boombox se taisent, la règle s'explique toute seule
		goal = { stat = "beatStacks", count = 3 },
		needs = { "boombox" },
		icon = "page/boombox",
		offer = {
			"I want a MEGA ramp! It'll jump the whole river. But I skate to music, and I've got no ears.",
			"So make it LOUD! Paint the boomboxes circled in green. The first one starts a {seconds}-second party!",
			"Get {count} playing before it ends! You win my mega ramp and {coins} coins.",
		},
		deal = "Pump it up!",
		task = "Play {count} boomboxes at the same time",
		remind = "Louder! Start all {count}, then finish them quick, before the party ends! Missed? They come back.",
		thanks = { "I CAN FEEL IT IN MY BONES! The mega ramp is yours. Run at it and cross the river!" },
	},
	-- Zaza, la voyante fantôme de la fête : elle voit l'avenir, et se trompe toujours
	{
		id = "zazaClowns",
		npc = "zaza",
		goal = { on = "pop", where = { monster = "clown" }, count = 5 },
		zone = "fair",
		icon = { "monstres/clown_repos", "monstres/clown_touche" },
		offer = {
			"I am Zaza! I see the future. My cards say balloon clowns are very friendly!",
			"They chased me up a tree this morning. My cards must be upside down.",
			"Pop {count} of them on the pages over there! I see {coins} coins in your future.",
		},
		deal = "I'll pop them!",
		task = "Pop {count} balloon clowns",
		remind = "The clowns wait on the pages of the fair. Get close, let your crew fight. Pop {count}!",
		thanks = { "You won? I saw you lose. Twice! I need new cards." },
	},
	{
		id = "zazaGhosts",
		npc = "zaza",
		goal = { on = "pop", where = { field = "ghosts" }, count = 40 },
		zone = "fair",
		icon = "page/fantome",
		offer = {
			"I see a long page, right behind me. Nobody will EVER paint it. It is written.",
			"Go finish {count} drawings on it, so I can be right! Or wrong. I mix them up.",
			"You get {coins} coins either way. They are made of chocolate. I see it clearly.",
		},
		deal = "Challenge on!",
		task = "Finish {count} drawings on Ghost Alley",
		remind = "Ghost Alley is the long page between the stands. Finish {count} drawings on it!",
		thanks = { "You did it! Just like I said! I said the opposite? Same thing." },
	},
	{
		id = "zazaFriends",
		npc = "zaza",
		-- Le chiffre de la porte de la colline (Zones)
		goal = { stat = "found", count = 11 },
		icon = { "boulettes/boulette_froissee", "boulettes/boulette_ouverte" },
		offer = {
			"My cards are clear: you will never, ever have {count} different scribbles.",
			"If you do, the gate up the big ramp opens. But you won't. So sad.",
			"Prove me wrong and I give you {coins} coins. I am always right, so I keep them.",
		},
		deal = "Watch me!",
		task = "Find {count} different scribbles",
		remind = "{count} different scribbles? Paper balls come from the kiosk in town. But I see no hope.",
		thanks = { "{count}! I was about to say {count}! Take these coins. Buy a horse. I see it." },
	},
	-- Rocky, tout petit dinosaure très vieux : il radote sur le bon vieux temps
	{
		id = "rockyNest",
		npc = "rocky",
		goal = { on = "pop", where = { field = "nest" }, count = 40 },
		zone = "hill",
		icon = "page/oeuf",
		offer = {
			"I'm Rocky. 65 million years old, and still got all my teeth. Both of them.",
			"In my day, the nest up there was FULL of colors. We painted before breakfast!",
			"Climb the walkway and finish {count} drawings in the nest. {coins} coins, young one.",
		},
		deal = "Yes, grandpa!",
		task = "Finish {count} drawings in the nest",
		remind = "The nest is up the walkway, next to me. {count} drawings! In my day, we did a hundred.",
		thanks = { "Ahh, just like the good old days. Only smaller. And with less lava." },
	},
	{
		id = "rockySharp",
		npc = "rocky",
		goal = { on = "pop", where = { monster = "sharpener" }, count = 4 },
		zone = "hill",
		icon = { "monstres/crayosaure_repos", "monstres/crayosaure_touche" },
		offer = {
			"Sharpenosaurs! In my day, they said good morning before they bit you.",
			"No manners left! Two live on the big prairie, one in the nest. They hit HARD.",
			"Teach {count} of them a lesson with your crew. {coins} coins, like in the old days.",
		},
		deal = "Lesson time!",
		task = "Beat {count} Sharpenosaurs",
		remind = "Sharpenosaurs live on the prairie and in the nest. Dodge, and let your crew fight!",
		thanks = { "Ha! I beat one once. 65 million years ago. It was a baby. So was I." },
	},
	{
		id = "rockyPage",
		npc = "rocky",
		goal = { on = "turn", where = { field = "hill" }, count = 3 },
		zone = "hill",
		icon = "tyranno/tyranno",
		offer = {
			"See the giant drawing on the prairie? The biggest page in the world!",
			"In my day, nobody ever finished it. We had tiny arms, you know.",
			"Finish {count} of them: you get {coins} coins. I kept them 65 million years.",
		},
		deal = "I've got arms!",
		task = "Finish {count} giant drawings on the hill",
		remind = "Every bit of the giant drawing on the prairie, {count} times! In my day, we only did the toes.",
		thanks = { "You did it! I'm not crying, it's the volcano. Here: my oldest coins." },
	},
	-- Captain Bob, canard de bain et pirate : c'est le joueur qui a vidé sa mer
	{
		id = "bobSneeze",
		npc = "bob",
		goal = { on = "sneeze" },
		zone = "deep",
		icon = { "abysses/baleine_repos", "abysses/baleine_tchoum" },
		clips = 3,
		offer = {
			"I'm Captain Bob. I bob. That's my whole job. And YOU drained my SEA!",
			"See that whale? Moby Sick. Worst cold in the ocean.",
			"Paint on the tongue until it sneezes! Maybe the sea comes back out. {coins} coins!",
		},
		deal = "Bless you!",
		task = "Make Moby Sick sneeze",
		remind = "Keep painting on the tongue! It tickles. You'll see.",
		thanks = { "No sea. Just snot. Best day of my life." },
	},
	{
		id = "bobPunch",
		npc = "bob",
		goal = { on = "pop", where = { monster = "punch" }, count = 4 },
		zone = "deep",
		icon = { "monstres/perfo_repos", "monstres/perfo_touche" },
		clips = 3,
		offer = {
			"Punch Fish! They punch holes in everything. My sails. My maps. My hat!",
			"Two live on the reef, one on the tongue. Beat {count} for {coins} coins!",
		},
		deal = "Aye aye!",
		task = "Beat {count} Punch Fish",
		remind = "Punch Fish! Reef or tongue. Dodge the jaws, let your crew fight!",
		thanks = { "Ha! Who's full of holes NOW? Still me." },
	},
	{
		id = "bobPearls",
		npc = "bob",
		goal = { on = "pop", where = { kind = "oyster" }, count = 20 },
		needs = { "oyster" },
		zone = "deep",
		icon = "page/huitre",
		clips = 3,
		offer = {
			"A captain needs treasure. Mine sank. Everything sank. Thanks to you.",
			"Oysters! I circled them in green. Paint {count}, and I'll share: one paper ball for you.",
		},
		deal = "Treasure!",
		task = "Paint {count} oysters",
		remind = "Oysters, circled in green, on the reef and the tongue. {count}!",
		thanks = { "They're all empty. Don't tell my crew. I have no crew." },
	},
	{
		id = "bobReef",
		npc = "bob",
		goal = { on = "turn", where = { field = "reef" }, count = 3 },
		zone = "deep",
		icon = "leviathan/leviathan",
		clips = 4,
		offer = {
			"There's a sea monster on the reef. It can't swim. Don't laugh.",
			"Finish {count} giant drawings there, and it can stay on my ship. {coins} coins!",
		},
		deal = "Poor monster!",
		task = "Finish {count} giant drawings on the reef",
		remind = "Every bit of the giant drawing on the reef. {count} times!",
		thanks = { "It sat on my ship. I have no ship now. We're friends." },
	},
	{
		id = "bobFly",
		npc = "bob",
		goal = { on = "sneeze", where = { flies = true }, count = 5 },
		zone = "deep",
		icon = { "abysses/baleine_repos", "abysses/baleine_tchoum" },
		pose = "floats",
		clips = 4,
		offer = {
			"Want to feel like a cannonball? I do. My wings are plastic.",
			"Stay on the tongue when it sneezes! Fly {count} times, and tell me ALL about it.",
		},
		deal = "Launch me!",
		task = "Fly out of the whale {count} times",
		remind = 'Stay ON the tongue when it goes "aaah"! Don\'t run away!',
		thanks = { "Wind in the face? Beautiful. Look, a puddle! MY SEA IS BACK!" },
	},
}

for _, quest in require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ExploreQuests")) do
	table.insert(QuestList, quest)
end

-- Ouverte à la suite : celles de Loopy y entrent avec la cité du ciel, avant qu'on ne la lise (SkyFolk.install)
return QuestList
