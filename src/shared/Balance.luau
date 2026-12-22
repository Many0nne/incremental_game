-- Toutes les valeurs d'équilibrage du prototype : c'est le seul fichier à modifier pour changer le rythme du jeu.
-- Prix et tailles viennent de docs/design/equilibrage.md. Distances en studs, durées en secondes. Le rythme obtenu se mesure avec `lune run tools/pace.luau`.
local Balance = {
	-- MULTIPLICATEUR DE TEST : pièces reçues par pièce normale. Les prix restent ceux du vrai jeu ; ce seul nombre
	-- accélère le prototype pour voir les 3 pinceaux et les 3 gribouillis en une quinzaine de minutes. Vrai jeu : 1.
	testCoinMultiplier = 9,

	field = {
		columns = 18,
		rows = 18,
		cellSize = 5,
		-- Une fleur a toujours plus de couches que le pinceau n'en enlève (sinon la peinture fraîche ne sert à rien) :
		-- part des fleurs qui en ont 1 de plus, puis 2 de plus. Soit 2 ou 3 couches, puis 3 ou 4 avec le rouleau
		extraLayers = { 0.55, 0.45 },
		inkPerLayer = 1,
		regrowSeconds = 13,
		regrowJitter = 4,
		-- Peinture fraîche : durée de brillance, et gain si un gribouillis finit la fleur pendant ce temps
		freshSeconds = 6,
		freshMultiplier = 2,
	},

	-- `nearest` : les `cells` fleurs les plus proches de la pointe ; `band` : toute une bande devant le joueur
	brushes = {
		{
			name = "Small Brush",
			perk = "Paints 2 flowers",
			price = 0,
			shape = "nearest",
			cells = 2,
			reach = 5.5,
			coats = 1,
		},
		{
			name = "Wide Brush",
			perk = "Paints 4 flowers",
			price = 1500,
			shape = "nearest",
			cells = 4,
			reach = 7.5,
			coats = 1,
		},
		{
			name = "Paint Roller",
			perk = "A wide band, 2 coats",
			price = 40000,
			shape = "band",
			width = 24,
			depth = 6,
			coats = 2,
		},
	},
	-- Crans : entre deux pinceaux, on accélère celui qu'on tient. Prix en progression régulière du prix du pinceau tenu
	-- (`first` pour le petit) à celui du suivant (`after` au-delà du dernier). Ils repartent de zéro au pinceau suivant
	notches = { count = 4, gain = 0.12, first = 200, after = 800000 },
	stroke = {
		interval = 0.45,
		-- Distance entre le joueur et la pointe du pinceau
		offset = 4.5,
		-- Tolérances du serveur face à la latence du client
		earlyTolerance = 0.1,
		maxDrift = 16,
	},

	pots = {
		{ name = "Jam Jar", perk = "Holds 150 ink", price = 0, capacity = 150 },
		{ name = "Big Jar", perk = "Holds 400 ink", price = 150, capacity = 400 },
		{ name = "Twin Jars", perk = "Holds 1,000 ink", price = 600, capacity = 1000 },
		{ name = "Triple Jars", perk = "Holds 2,500 ink", price = 2500, capacity = 2500 },
		{ name = "Triple Tanks", perk = "Holds 5,000 ink", price = 8000, capacity = 5000 },
	},

	-- Le gribouillis n°i est possédé quand le joueur en a au moins i. `bubbles` : bulles lâchées, à tour de rôle
	scribbles = {
		{ name = "Blot", perk = "Drops splash bubbles", price = 0, bubbles = { "splash" } },
		{ name = "Zippy", perk = "Drops hooray bubbles", price = 400, bubbles = { "cheer" } },
		{ name = "Smudge", perk = "Drops both bubbles", price = 620, bubbles = { "splash", "cheer" } },
	},
	scribble = {
		speed = 24,
		paintSeconds = 0.9,
		-- Distance au joueur au-delà de laquelle il abandonne sa fleur
		leash = 42,
		-- Sans peinture fraîche, il s'occupe seul, lentement, tout près du joueur
		idleRadius = 13,
		idleDelay = 1.6,
	},

	bubble = {
		-- Fleurs fraîches finies par un gribouillis avant qu'il lâche une bulle
		finishesPerDrop = 4,
		cooldown = 7,
		lifetime = 8,
		maxPerPlayer = 6,
		pickupRadius = 6.5,
		splashRadius = 12,
		cheerSeconds = 20,
		cheerSpeedPerStack = 0.35,
		cheerMaxStacks = 5,
	},

	workshop = {
		coinsPerInk = 1,
		-- Verser des pots pleins prend toujours ce temps, quelle que soit leur taille
		pourSeconds = 2.5,
	},
}

return table.freeze(Balance)
