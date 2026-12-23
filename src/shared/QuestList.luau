-- Quêtes du monde à colorier, dans l'ordre où on les vit, et rien que des données : le serveur les fait avancer
-- (server/Quests), le client les raconte (Dialogue) et les suit (QuestCard). Ajouter une quête, c'est ajouter une entrée ici et sa
-- récompense dans Balance.
--
-- `id` : nom enregistré dans la sauvegarde, à ne jamais changer ni réutiliser.
-- `npc` : personnage qui demande et à qui on la rend (sa place est dans Layout.CHARACTERS).
-- `goal`, au choix (`count` : nombre de cases à cocher, 1 par défaut) :
--   { scenery = "ramp1" }             un élément du décor colorié ;
--   { stat = "pagesTurned" }          une valeur du joueur dans la simulation, déjà atteinte ou non ;
--   { on = "pop", where = { ... } }   des événements de la partie (Sim:emit) dont tous les champs cités correspondent, comptés
--                                     depuis que le joueur a accepté ; `samePage` : repart de zéro à chaque page.
-- `opensAt` : pages à avoir tournées pour qu'il la propose ; avant, il dit `wait`, et la carte montre sa tête et la page où il appellera.
-- `needs` : genres de dessins que la page doit toujours contenir tant qu'il en manque ; ils y sont entourés au feutre vert (QuestMarks).
-- `crew` : couleur de gribouillis (numéro de ModelKit.PAINTS) sans laquelle rien ne se coche ; la carte montre son signe.
-- `icon` : dessin montré sur la carte, au trait (comme sur la page) puis en couleur une fois la demande remplie.
-- `badge` : mot collé sur ce dessin (« x2 »).
-- `posters`, à la place d'`icon` : une petite affiche par grand dessin à finir, un « ? » tant qu'il ne l'est pas, comme sur le mur.
-- `wish` : la consigne en bas de l'écran quand le joueur a l'encre qu'il faut.
-- `pose` : allure du personnage une fois la quête rendue, pour toujours ; `early` : il la prend dès que la demande est remplie, sans
-- attendre qu'on la lui rende.
--
-- Ses mots, pour quelqu'un qui découvre le jeu à 9 ans (les nombres entre accolades viennent de Balance : Dialogue.fill) :
-- `offer` : 2 à 4 répliques, qui il est et ce qu'il veut, où et comment faire, ce qu'on y gagne ; `deal` : le bouton pour accepter ;
-- `task` : la phrase d'action de la carte ; `remind` : ce qu'il répète tant que ce n'est pas fait ; `thanks` : quand on la lui rend,
-- la dernière réplique dit où aller ensuite s'il n'a plus rien à demander.
local QuestList = {
	{
		id = "sketRamp",
		npc = "sket",
		goal = { scenery = "ramp1" },
		icon = "decor/rampe",
		wish = "Sket wants his ramp in color!",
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
		posters = true,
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
			"Now go bug Pigeon, the big guy at the bridge. He looooves visitors.",
		},
	},
	{
		id = "pigeonBridge",
		npc = "pigeon",
		goal = { scenery = "bridge" },
		icon = "decor/pont",
		pose = "aside",
		offer = {
			"I'm Pigeon. I guard this bridge. I can't see you. It's still a no.",
			"The bridge is only a sketch: you'd fall right in. Flip {pages} pages in total, then come paint it. It's free.",
			"Do that and you can cross the river. Plus {coins} coins. Don't smile.",
		},
		deal = "Yes, boss!",
		task = "Flip {pages} pages, then paint the bridge",
		remind = "No bridge, no crossing. Finish giant drawings to flip {pages} pages, then paint it.",
		thanks = { "Hm. A real bridge. Fine. You may cross." },
	},
	{
		id = "pigeonGum",
		npc = "pigeon",
		goal = { on = "pop", where = { kind = "gum" } },
		icon = "gommes/gomme_maigre",
		pose = "head",
		early = true,
		offer = {
			"Notice anything? MY HEAD. A pink eraser ate it!",
			"It crawls on your page and eats your paint. Go paint there: it will come.",
			"Then stay on it and paint IT until it pops. I get my head, you get {coins} coins.",
		},
		deal = "Let's get it!",
		task = "Paint the pink eraser on the page",
		remind = "The eraser comes when you paint on the page. See pink? Paint it till it pops!",
		thanks = {
			"I see you now. Still no.",
			"Go say hi to Mamie Bombe, by the old bus. She bites.",
		},
	},
	{
		id = "mamieBus",
		npc = "mamie",
		opensAt = 6,
		goal = { scenery = "bus" },
		icon = "decor/bus",
		wish = "Mamie Bombe wants her bus in color!",
		wait = "Not now, kid! Finish giant drawings. On page {page}, I'll have a job for you.",
		offer = {
			"I'm Mamie Bombe, queen of graffiti! Those pink erasers ate my arm!",
			"So YOU will paint my old bus, right here. It drinks {ink} ink: fill your jars first!",
			"Then you can pour your ink in it, right next to the page. And I'll give you a paper ball!",
		},
		deal = "Yes, ma'am!",
		task = "Paint Mamie's bus\nfor {ink} ink",
		remind = "My bus is still naked! Bring {ink} ink and brush it. You can do it in several trips.",
		thanks = { "Ha! Now THAT's a bus! Pour your ink in it whenever you like. Here, a paper ball!" },
	},
	{
		id = "mamieReds",
		npc = "mamie",
		opensAt = 7,
		-- Un dessin rouge fini par un gribouillis rouge ; ni zone du grand dessin (sans `color`), ni violet
		goal = { on = "pop", where = { color = 1, by = 1 }, count = 3 },
		needs = { "skull", "skate", "rat" },
		icon = "page/crane",
		crew = 1,
		pose = "armed",
		wait = "Go flip the page, kid! On page {page}, I'll tell you how to get my arm back.",
		offer = {
			"Now, my arm! I need red. Erasers HATE red.",
			"Red drawings are skulls, rats and skateboards. I circled them in green on the page.",
			"Start one, then step back: a RED member of your crew must finish it. If YOU finish it, it doesn't count!",
			"{count} of those and my arm grows back. {coins} coins for you!",
		},
		deal = "Go reds!",
		task = "Let your reds finish {count} red drawings",
		remind = "Start a circled drawing, then let a RED crew member finish it. Hands off!",
		thanks = { "MY ARM! And my spray can! Oh, erasers are going to cry." },
	},
	{
		id = "mamieDoubles",
		npc = "mamie",
		opensAt = 8,
		goal = { on = "pop", where = { double = true }, count = 15, samePage = true },
		icon = "page/oeil",
		badge = "x2",
		wait = "My paint is drying. Come back on page {page}: I'm planning something HUGE.",
		offer = {
			"See my silo? I'll spray my face on it. HUGE. But first, impress me!",
			"Start a drawing, then move on. If your crew finishes it while it glows, it pays x2.",
			"I want {count} x2 on ONE page. New page? Back to zero! Win, and you get a paper ball.",
		},
		deal = "Watch me!",
		task = "Get {count} x2 on one page",
		remind = "Start lots of drawings and keep moving: your crew finishes them for x2. {count} on ONE page!",
		thanks = {
			"Not bad, for a baby! Now look at my silo. LOOK AT IT!",
			"And take this paper ball. Sket has a crazy idea, go see him.",
		},
	},
	{
		id = "sketBoombox",
		npc = "sket",
		opensAt = 10,
		-- Une valeur mesurée : les cases se décochent quand les boombox se taisent, la règle s'explique toute seule
		goal = { stat = "beatStacks", count = 3 },
		needs = { "boombox" },
		icon = "page/boombox",
		wait = "I'm cooking up something insane. Come back on page {page}!",
		offer = {
			"I want a MEGA ramp! It'll jump the whole river. But I skate to music, and I've got no ears.",
			"So make it LOUD! Paint the boomboxes on the page, circled in green. Each one plays for {seconds} seconds.",
			"Get {count} playing at the same time! You win my mega ramp and {coins} coins.",
		},
		deal = "Pump it up!",
		task = "Play {count} boomboxes at the same time",
		remind = "Louder! Paint {count} boomboxes, quick, before the first one stops!",
		thanks = { "I CAN FEEL IT IN MY BONES! The mega ramp is yours. Run at it and cross the river!" },
	},
}

return table.freeze(QuestList)
