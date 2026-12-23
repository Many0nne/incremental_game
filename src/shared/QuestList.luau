-- Quêtes du monde à colorier, dans l'ordre où on les vit, et rien que des données : le serveur les fait avancer
-- (server/Quests), le client dessine la bulle. Ajouter une quête, c'est ajouter une entrée ici et sa récompense dans Balance.
--
-- `id` : nom enregistré dans la sauvegarde, à ne jamais changer ni réutiliser.
-- `npc` : personnage qui demande et à qui on la rend (sa place est dans Layout.CHARACTERS).
-- `goal`, au choix (`count` : nombre de cases à cocher, 1 par défaut) :
--   { scenery = "ramp1" }             un élément du décor colorié ;
--   { stat = "pagesTurned" }          une valeur du joueur dans la simulation, déjà atteinte ou non ;
--   { on = "pop", where = { ... } }   des événements de la partie (Sim:emit) dont tous les champs cités correspondent, comptés
--                                     depuis le début de la quête ; `samePage` : repart de zéro à chaque page.
-- `opensAt` : pages à avoir tournées pour qu'il demande ; avant, rien ne se compte, et la carte montre sa tête et la page où il appellera.
-- `needs` : genres de dessins que la page doit toujours contenir tant qu'il en manque.
-- `crew` : couleur de gribouillis (numéro de ModelKit.PAINTS) sans laquelle rien ne se coche ; la bulle montre son signe.
-- `icon` : dessin montré dans la bulle, au trait (comme sur la page) puis en couleur une fois la demande remplie.
-- `badge` : mot collé sur ce dessin (« x2 »).
-- `posters`, à la place d'`icon` : une petite affiche par grand dessin à finir, un « ? » tant qu'il ne l'est pas, comme sur le mur.
-- `line` : réplique facultative du personnage ; `wish` : la consigne en bas de l'écran quand le joueur a l'encre qu'il faut.
-- `pose` : allure du personnage une fois la quête rendue, pour toujours ; `early` : il la prend dès que la demande est remplie, sans
-- attendre qu'on la lui rende. `thanks` : ce qu'il dit une fois la quête rendue.
local QuestList = {
	{
		id = "sketRamp",
		npc = "sket",
		goal = { scenery = "ramp1" },
		icon = "decor/rampe",
		line = "No legs, still the best. Color my ramp!",
		wish = "Sket wants his ramp in color!",
		pose = "legs",
	},
	{
		id = "sketSkates",
		npc = "sket",
		goal = { on = "pop", where = { kind = "skate" }, count = 3 },
		needs = { "skate" },
		icon = "page/skate",
		line = "I break three boards a day. Bring me more!",
		pose = "skating",
	},
	{
		id = "sketPages",
		npc = "sket",
		goal = { stat = "pagesTurned", count = 2 },
		posters = true,
		line = "Two big ones on the wall, or you're a poser!",
	},
	{
		id = "pigeonBridge",
		npc = "pigeon",
		goal = { scenery = "bridge" },
		icon = "decor/pont",
		line = "Can't see you. Still a no. Color my bridge!",
		pose = "aside",
	},
	{
		id = "pigeonGum",
		npc = "pigeon",
		goal = { on = "pop", where = { kind = "gum" } },
		icon = "gommes/gomme_maigre",
		line = "My head? An eraser ate it. Go paint that thief!",
		thanks = "I see you now. Still no.",
		pose = "head",
		early = true,
	},
	{
		id = "mamieBus",
		npc = "mamie",
		opensAt = 6,
		goal = { scenery = "bus" },
		icon = "decor/bus",
		line = "Pink blockheads ate my arm! Color my bus!",
		wish = "Mamie Bombe wants her bus in color!",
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
		line = "Erasers are pink wimps! Let reds finish reds!",
		pose = "armed",
	},
	{
		id = "mamieDoubles",
		npc = "mamie",
		opensAt = 8,
		goal = { on = "pop", where = { double = true }, count = 15, samePage = true },
		icon = "page/oeil",
		badge = "x2",
		line = "Fifteen doubles on one page! Erasers can't count!",
	},
	{
		id = "sketBoombox",
		npc = "sket",
		opensAt = 10,
		-- Une valeur mesurée : les cases se décochent quand les boombox se taisent, la règle s'explique toute seule
		goal = { stat = "beatStacks", count = 3 },
		needs = { "boombox" },
		icon = "page/boombox",
		line = "I've got no ears. Three boomboxes at once!",
	},
}

return table.freeze(QuestList)
