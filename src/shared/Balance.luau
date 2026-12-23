-- Toutes les valeurs d'équilibrage du prototype : c'est le seul fichier à modifier pour changer le rythme du jeu.
-- Distances en studs, durées en secondes. Le rythme obtenu se mesure avec `lune run tools/pace.luau`.
local Balance = {
	-- MULTIPLICATEUR DE TEST : pièces reçues par pièce normale. Les prix restent ceux du vrai jeu ; ce seul nombre
	-- accélère le jeu le temps d'un essai. Vrai jeu : 1.
	testCoinMultiplier = 1,

	page = {
		-- Dessins posés en vrac sur la page, en plus du grand dessin : petits et moyens
		small = 14,
		medium = 8,
		-- Boombox et bombe : un quart des dessins posés. Plus ce poids est petit, plus elles reviennent ; à recaler quand on ajoute
		-- un dessin sans effet (le test « Banane et chat » le dit)
		effectWeight = 0.65,
		-- Travail d'un dessin, en couches ; chaque couche vaut `inkPerWork` d'encre
		-- `doodle` : un griffonnage ; ils retiennent un peu le joueur, d'où une zone à 40 et non 42 : une page dure autant qu'avant
		work = { small = 10, medium = 18, doodle = 10, zone = 40 },
		inkPerWork = 1,
		-- Chaque page est plus riche que la précédente : ses dessins demandent plus de couches et rapportent autant de plus.
		-- Sans cela, un joueur bien équipé vide la page plus vite que le crayon ne la remplit
		growth = { drawing = 0.1, zone = 0.75, max = 8 },
		-- Peinture fraîche : durée de brillance, et gain si un gribouillis finit le dessin pendant ce temps
		freshSeconds = 6,
		freshMultiplier = 2,

		-- Grand crayon : pause après l'éclatement, puis durée du tracé. Il trace plus vite quand la troupe grandit et
		-- quand plusieurs dessins l'attendent
		restSeconds = 1,
		drawSeconds = 0.95,
		drawPerScribble = 0.35,
		-- Il préfère tracer près du joueur : une seconde d'attente vaut ce nombre de studs
		drawPatience = 8,
		-- Griffonnages : petits dessins ajoutés sur les zones déjà peintes du grand dessin, dont le milieu serait vide sinon.
		-- `perZone` : combien par zone finie, jusqu'à `most` ; `gap` : pas à moins de ces studs d'un autre dessin à peindre ;
		-- `lean` : inclinaison au plus, en degrés
		doodle = { perZone = 0.5, most = 5, gap = 4, lean = 8 },

		-- Page tournée : le grand dessin se lève, la feuille passe, puis les nouveaux dessins se tracent en cascade
		riseSeconds = 1.3,
		turnSeconds = 1.2,
		introSeconds = 1.2,
		-- Récompense de la page, en S (travail d'un petit dessin de cette page) : elle suit sa richesse
		turnCoins = 6,

		-- « À portée » : bord du dessin à moins d'une demi-seconde de marche. Sert à mesurer les temps morts
		handyDistance = 10,
	},

	-- Effets déclenchés par un dessin terminé
	-- La boombox accélère la troupe ; la bombe de peinture arrose les dessins autour d'elle
	beat = { seconds = 15, speedPerStack = 0.6, maxStacks = 3 },
	-- `rain.work` : encre d'une goutte, en S, pour peser autant à la page 40 qu'à la première
	-- `lead` : le temps que la bombe se lève
	rain = { seconds = 5, radius = 30, interval = 0.25, work = 0.3, lead = 0.6 },

	-- `nearest` : les `count` dessins les plus proches de la pointe ; `band` : tout ce que touche une bande devant le joueur
	brushes = {
		{
			name = "Small Brush",
			perk = "Paints 1 drawing",
			price = 0,
			shape = "nearest",
			count = 1,
			reach = 2.5,
			work = 2,
		},
		{
			name = "Wide Brush",
			perk = "Paints 2 drawings, faster",
			price = 1500,
			shape = "nearest",
			count = 2,
			reach = 5,
			work = 3,
		},
		{
			name = "Paint Roller",
			perk = "Paints a whole band",
			price = 7500,
			shape = "band",
			width = 26,
			depth = 9,
			work = 5,
		},
	},
	-- Crans : entre deux pinceaux, on accélère celui qu'on tient. Prix en progression régulière du prix du pinceau tenu
	-- (`first` pour le petit) à celui du suivant (`after` au-delà du dernier : le prix du futur Aérographe). Ils repartent de
	-- zéro au pinceau suivant
	notches = { count = 4, gain = 0.12, first = 200, after = 60000 },
	stroke = {
		interval = 0.45,
		-- Distance entre le joueur et la pointe du pinceau
		offset = 4.5,
		-- Tolérances du serveur face à la latence du client
		earlyTolerance = 0.1,
		maxDrift = 16,
	},

	-- Au-delà du cinquième palier, les bocaux gardent l'apparence du cinquième (PotModel)
	pots = {
		{ name = "Jam Jar", perk = "Holds 150 ink", price = 0, capacity = 150 },
		{ name = "Big Jar", perk = "Holds 400 ink", price = 150, capacity = 400 },
		{ name = "Twin Jars", perk = "Holds 1,000 ink", price = 450, capacity = 1000 },
		{ name = "Triple Jars", perk = "Holds 2,500 ink", price = 1300, capacity = 2500 },
		{ name = "Triple Tanks", perk = "Holds 5,000 ink", price = 4000, capacity = 5000 },
		{ name = "Mega Tanks", perk = "Holds 10,000 ink", price = 10000, capacity = 10000 },
		{ name = "Giga Tanks", perk = "Holds 18,000 ink", price = 50000, capacity = 18000 },
		{ name = "Monster Tanks", perk = "Holds 30,000 ink", price = 200000, capacity = 30000 },
	},

	-- COLLECTION (premiere-heure.md, section 3) ; les gribouillis eux-mêmes sont dans Characters

	-- Une case : un gribouillis de plus sur le terrain. Prix de la n-ième, puis `ratio` à chaque case au-delà de la liste.
	-- `starters` : qui arrive toujours avec les premières (`id` de Characters) ; les suivantes sont vides à l'achat.
	-- `onStand` : le présentoir de l'atelier s'arrête à cette case, tant que le carnet ne permet pas de remplir les suivantes
	slots = {
		prices = { 0, 400, 620, 960, 2400, 6000, 15000, 45000 },
		ratio = 1.5,
		max = 28,
		starters = { "blot", "zippy", "grumpf", "plume" },
		onStand = 4,
	},
	-- Boulette : un gribouillis au hasard. Prix multiplié par `ratio` à chaque achat, au plus `cap` fois le premier.
	-- `rarities` : de la plus courante à la plus rare, et leurs chances. La `sureAfter`-ième de suite sous la rareté `sure` la donne
	boulettes = {
		price = 500,
		ratio = 1.5,
		cap = 200,
		rarities = {
			{ id = "crayon", odds = 0.6 },
			{ id = "feutre", odds = 0.3 },
			{ id = "aquarelle", odds = 0.09 },
			{ id = "neon", odds = 0.01 },
		},
		sure = "aquarelle",
		sureAfter = 12,
	},
	-- Doublons qu'il faut pour chaque étoile, et vitesse de peinture gagnée par étoile
	stars = { at = { 1, 3, 7, 15 }, gain = 0.1 },
	scribble = {
		speed = 24,
		-- Une couche toutes les `paintSeconds`
		paintSeconds = 0.5,
		-- Distance au joueur au-delà de laquelle il abandonne son dessin
		leash = 48,
		-- Sans peinture fraîche, il s'occupe seul, lentement, tout près du joueur
		idleRadius = 18,
		idleDelay = 1.6,
		idlePace = 0.55,
		-- Détour accepté pour ne pas peindre le même dessin qu'un autre
		crowdPenalty = 16,
		-- Détour accepté pour courir à un dessin frais de sa couleur plutôt qu'au plus proche (0 : la couleur ne compte pas)
		colorPenalty = 20,
	},

	-- COUPS (server/Moves), par `id` de gribouillis. `work` en S (travail d'un petit dessin de la page) : ils pèsent autant à la page 40
	-- qu'à la première. `seconds` : durée du geste, pendant laquelle le gribouillis ne fait rien d'autre ; `lands` : instant où ses
	-- effets touchent les dessins
	moves = {
		seconds = 0.6,
		lands = 0.4,
		blot = { count = 2, work = 1.1 },
		zippy = { seconds = 5, pace = 0.85 },
		grumpf = { work = 3 },
		-- `gain` : pièces par encre envoyée (1 : autant qu'à la cuve). À 1, son coup ne valait plus rien à 3 h de jeu
		plume = { gain = 1.2 },
		mine = { work = 1.8 },
		krok = { count = 4 },
		skwiz = { work = 2, width = 4 },
		-- `extra` : 1 = x3 au lieu de x2
		radin = { extra = 1 },
		boucan = { count = 5, work = 0.7 },
		tako = { count = 7, seconds = 12, work = 0.3 },
		buvard = { share = 0.5, gain = 1.03 },
		piko = { radius = 20, work = 1.2 },
		volt = { count = 6 },
		megalo = { seconds = 5, radius = 6, speed = 30, work = 0.8 },
	},

	-- GOMME (server/Gum ; premiere-heure.md, section 5). Les travaux sont en S, comme les coups
	gum = {
		-- Première page où elle vient, secondes avant la première, puis entre deux arrivées (à `jitter` près)
		fromPage = 5,
		first = 20,
		every = 170,
		jitter = 0.1,
		-- Joueur qui n'a rien peint depuis `idle` secondes : elle ne vient pas, et ne mange plus. Sans personne pour choisir, elle ne serait
		-- qu'une perte
		idle = 20,
		-- Quand une quête en demande une : la première arrive au bout de `hunt` secondes, quelle que soit la page ; ratée, la suivante
		-- vient autant de secondes après son départ
		hunt = 12,
		-- Elle ne vient pas s'il reste ce nombre de zones ou moins à peindre au grand dessin
		zonesLeft = 2,
		-- Elle reste `stay` secondes et clignote les `warn` dernières ; joueur hors de la page, elle l'attend
		stay = 40,
		warn = 10,
		-- Sa chute et son petit numéro d'entrée (client/GumPoses) : intouchable, on la regarde
		fall = 1.5,
		-- Elle vient pour un dessin commencé à moins de `sight` studs du joueur, et tombe à `landing` studs de lui, bien en vue
		sight = 45,
		landing = 15,
		speed = 14,
		-- Une bouchée de `bite` toutes les `biteEvery` secondes, jusqu'à `appetite` : trois petits dessins
		bite = 0.15,
		biteEvery = 0.8,
		appetite = 3,
		-- Travail pour la colorier : `work` à jeun, plus `workPerEaten` par S avalé
		work = 1,
		workPerEaten = 0.6,
		-- Elle encaisse au plus `gulp` de son travail d'un coup, puis de quoi la finir en `lean` secondes à jeun, `full` le ventre plein. Sept
		-- gribouillis rares l'achevaient en une ou deux secondes : on ne la voyait pas paniquer
		gulp = 0.1,
		lean = 1.5,
		full = 5,
		-- Gribouillis qui accourent, Bagarreurs en plus : davantage n'irait pas plus vite, les autres continuent la page
		crowd = 4,
		-- Coloriée, elle paie son travail comme tout dessin, et rend `payback` fois ce qu'elle a mangé, au prix de la peinture fraîche
		payback = 3,
		-- Rayon où le pinceau la touche, à jeun et le ventre plein : plus petit que son image, et elle mange à `elbow` studs du bord du
		-- dessin. Sinon le pinceau large l'attaque sans que le joueur l'ait voulu, et il ne choisit plus son moment
		thin = 1.2,
		fat = 3.5,
		elbow = 3,
		-- Frôlée, elle bondit de surprise `startle` secondes et s'écarte. Un coup de pinceau au moins `poke` secondes plus tard, avant
		-- `pokeMemory` secondes, engage le combat : la troupe accourt et elle détale, un bond de `dash` studs toutes les `dashEvery`
		-- secondes, réduit de la part `weight` le ventre plein : maigre, elle est vive ; repue, elle peut à peine courir
		startle = 0.4,
		poke = 0.7,
		pokeMemory = 3,
		dash = 9,
		weight = 0.85,
		dashEvery = 3,
		dashSpeed = 20,
	},

	-- Décor à colorier pour toujours : `ink` versée par les coups de pinceau, ou `pages` à avoir tournées ; `quest` : il ne se peint pas, il
	-- prend sa couleur quand cette quête est rendue
	scenery = {
		ramp1 = { name = "Half-pipe", ink = 50 },
		ramp2 = { name = "Half-pipe", ink = 140 },
		ramp3 = { name = "Mega pipe", quest = "sketBoombox" },
		bus = { name = "Old bus", ink = 600 },
		bridge = { name = "Scrap bridge", pages = 4 },
		truck = { name = "Pizza truck", ink = 1800 },
		hoop = { name = "Hungry hoop", ink = 2200 },
		speakers = { name = "Wall of sound", ink = 2600 },
		tower = { name = "Water tower", ink = 3500 },
		ramp4 = { name = "Dock pipe", ink = 400 },
	},
	-- La vanne du quai : une case par page tournée
	sluice = { pages = 12 },
	-- Ce que rend un grand décor une fois colorié (server/Perks). Le panier emploie `boost`
	perks = {
		-- La troupe peint `pace` fois plus vite à moins de `radius` studs du mur d'enceintes
		speakers = { radius = 74, pace = 2.5 },
		-- Une part par page tournée, `most` au plus sur le comptoir ; passer à `radius` studs suffit pour les prendre. Chacune vaut
		-- une boombox
		truck = { radius = 16, most = 3 },
		-- Averse sur chaque nouvelle page, celle d'une bombe de peinture, le temps que la goutte arrive et que la page se trace
		tower = { delay = 1.6 },
	},
	-- Coups de pinceau pour colorier un élément du décor, si l'encre suit
	sceneryStrokes = 8,
	-- Distance à laquelle la peinture atteint une silhouette depuis la pointe du pinceau : large, elle est projetée
	sceneryReach = 9,

	workshop = {
		coinsPerInk = 1,
		-- Verser des pots pleins prend toujours ce temps, quelle que soit leur taille
		pourSeconds = 2.5,
	},

	-- ACCUEIL, QUÊTES, ÉLAN (premiere-heure.md, lot 1)

	-- Premier dessin tracé devant un nouveau joueur, puis aides s'il ne peint toujours pas : le crayon repasse, Blot montre le
	-- dessin, une phrase s'affiche (secondes depuis son arrivée)
	welcome = { drawSeconds = 1.2, helpAt = { 5, 10, 15 } },

	quests = {
		-- Récompenses en pièces normales (multipliées comme les autres), par `id` de QuestList
		coins = {
			sketRamp = 100,
			sketSkates = 250,
			pigeonBridge = 500,
			pigeonGum = 600,
			mamieReds = 1000,
			sketBoombox = 1500,
		},
		-- Boulettes offertes, par `id` de QuestList : la rareté promise, ou "any"
		boulettes = { sketPages = "feutre", mamieBus = "any", mamieDoubles = "any" },
		-- Entre deux quêtes rendues d'affilée : le temps de voir la récompense, puis la demande suivante
		pauseSeconds = 2.5,
	},

	-- Saut d'une rampe coloriée : hauteur et longueur en studs. `gravity` est celle de Roblox (Workspace.Gravity)
	boost = {
		height = 16,
		distance = 44,
		gravity = 196.2,
		-- Demi-largeur du passage entre les tours d'une rampe de taille 1, et distance gardée avec les bords et la rivière
		halfWidth = 6,
		margin = 4,
		longestStep = 12,
		-- La gueule du panier de taille 1 : son centre par rapport au pied du décor (`x` à droite, `z` vers la façade), et son rayon
		mouth = { x = -3.4, z = 3.4, radius = 3 },
		-- Vitesse de la troupe pendant le saut (1 = normale) : elle vole avec le joueur
		troopPace = 2.4,
		-- Ce que le joueur peut ajouter à sa trajectoire en se dirigeant, en studs par seconde
		steer = 6,
		-- Pendant le vol et juste après, le serveur voit le joueur en retard : on accepte ses coups de pinceau d'autant plus
		-- loin qu'il va vite (retard toléré, en secondes)
		lagSeconds = 0.35,
		graceSeconds = 0.5,
	},
}

return table.freeze(Balance)
