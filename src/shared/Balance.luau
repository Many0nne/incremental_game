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
		-- Réglé pour tant de genres sans effet par taille, ceux du Parc ; une page qui en a moins ne montre pas plus de bombes pour autant
		effectPlain = 4,
		-- Sur une page qui a son propre grand dessin (Fields, `star`), chance qu'un autre passe une fois le sien fini
		guestBig = 0.34,
		-- Travail d'un dessin, en couches ; chaque couche vaut `inkPerWork` d'encre
		-- `doodle` : un griffonnage ; ils retiennent un peu le joueur, d'où une zone à 40 et non 42 : une page dure autant qu'avant
		work = { small = 10, medium = 18, doodle = 10, zone = 40 },
		inkPerWork = 1,
		-- Chaque page est plus riche que la précédente : ses dessins demandent plus de couches et rapportent autant de plus.
		-- Sans cela, un joueur bien équipé vide la page plus vite que le crayon ne la remplit
		-- `pays` : au-delà de cette page, un dessin demande toujours plus de couches mais ne rapporte plus davantage. Sans cela, rester en ville avec un
		-- gros équipement payait autant que d'aller derrière une nouvelle porte
		growth = { drawing = 0.1, zone = 0.75, max = 8, pays = 8 },
		-- Peinture fraîche : durée de brillance, et gain si un gribouillis finit le dessin pendant ce temps
		freshSeconds = 6,
		freshMultiplier = 2,
		-- La main du joueur : un coup, une boombox ou une bombe ne partent que s'il a touché ce dessin, et s'il a peint, où que ce soit, depuis moins de
		-- tant de secondes. Sans cela, la troupe au repos en déclenchait encore une minute après son dernier geste. Compter depuis sa touche sur ce
		-- dessin-là rendait les rares fades : sur une page avancée, la troupe met plus longtemps à le finir
		handSeconds = 9,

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
	-- La boombox accélère la troupe : la première lance une fête de `seconds`, les suivantes ajoutent un cran sans la rallonger ; puis
	-- un calme sans boombox sur les pages : `rest` secondes, selon les crans atteints (le plus court tant qu'une quête en demande). La bombe de peinture arrose les dessins autour d'elle
	beat = { seconds = 15, rest = { 20, 30, 45 }, speedPerStack = 0.6, maxStacks = 3 },
	-- `rain.work` : encre d'une goutte, en S, pour peser autant à la page 40 qu'à la première
	-- `lead` : le temps que la bombe se lève ; `bigless` : part des gouttes sur une page sans grand dessin
	rain = { seconds = 5, radius = 30, interval = 0.25, work = 0.3, lead = 0.6, bigless = 0.3 },

	-- `nearest` : les `count` dessins les plus proches de la pointe ; `band` : tout ce que touche une bande devant le joueur
	brushes = {
		{
			name = "Small Brush",
			shop = "art",
			perk = "Paints 1 drawing",
			price = 0,
			shape = "nearest",
			count = 1,
			reach = 2.5,
			work = 2,
		},
		{
			name = "Wide Brush",
			shop = "art",
			perk = "Paints 2 drawings, faster",
			price = 1500,
			shape = "nearest",
			count = 2,
			reach = 5,
			work = 3,
		},
		{
			name = "Paint Roller",
			shop = "prize",
			perk = "Paints a whole band",
			price = 7500,
			shape = "band",
			width = 26,
			depth = 9,
			work = 5,
		},
		-- Étroite et très longue : on peint loin devant soi
		{
			name = "Airbrush",
			shop = "wreck",
			perk = "Paints far ahead of you",
			price = 45000,
			shape = "band",
			width = 14,
			depth = 34,
			work = 7,
		},
	},
	-- Crans : entre deux pinceaux, on accélère celui qu'on tient. Prix en progression régulière du prix du pinceau tenu
	-- (`first` pour le petit) à celui du suivant (`after` au-delà du dernier). Ils repartent de
	-- zéro au pinceau suivant. `shops` : où ils se vendent, selon le pinceau tenu
	notches = { count = 4, gain = 0.12, first = 200, after = 250000, shops = { "art", "art", "prize", "wreck" } },
	-- Chaussures : elles font marcher plus vite que `walk` (studs/s, celle de default.project.json), de la part `gain`
	walk = 20,
	shoes = {
		{ name = "Sneakers", perk = "Walk 12% faster", price = 700, gain = 0.12, shop = "art" },
		{ name = "Roller Skates", perk = "Walk 25% faster", price = 9000, gain = 0.25, shop = "prize" },
		{ name = "Rocket Boots", perk = "Walk 40% faster", price = 50000, gain = 0.4, shop = "fossil" },
	},
	-- LE FOSSIL SHOP (docs/design/fossil.md) : un seul exemplaire de chacun
	gliders = {
		{ name = "Paper Glider", perk = "Glide home from the hill", price = 15000, shop = "fossil" },
	},
	-- `sells` : ce que l'encre versée rapporte en plus (Wallet.sellBonus)
	tails = {
		{ name = "Dino Tail", perk = "Ink sells for 12% more", price = 40000, shop = "fossil", sells = 0.12 },
	},
	-- Le vol du planeur : studs par seconde à l'horizontale et de chute ; `height` : il s'ouvre à plus de tant de studs du sol ; `turn` : radians par
	-- seconde quand on le dirige ; `launch` : secondes pour prendre sa vitesse
	glide = { speed = 45, sink = 5, height = 10, turn = 1.9, launch = 0.35 },
	stroke = {
		interval = 0.45,
		-- Distance entre le joueur et la pointe du pinceau
		offset = 4.5,
		-- Tolérances du serveur face à la latence du client
		earlyTolerance = 0.1,
		maxDrift = 16,
	},

	-- `shop` : la boutique qui le vend (Layout.SHOPS). Chaque palier a son modèle (PotModel). `pour` : secondes pour verser ces pots pleins avec un
	-- seul gribouillis ; les autres aident (`workshop.pourHelp`)
	pots = {
		{ name = "Jam Jar", perk = "Holds 150 ink", price = 0, capacity = 150, pour = 2.5, shop = "art" },
		{ name = "Big Jar", perk = "Holds 400 ink", price = 150, capacity = 400, pour = 2.5, shop = "art" },
		{ name = "Twin Jars", perk = "Holds 1,000 ink", price = 450, capacity = 1000, pour = 3.5, shop = "art" },
		{ name = "Triple Jars", perk = "Holds 2,500 ink", price = 1300, capacity = 2500, pour = 5, shop = "art" },
		{ name = "Triple Tanks", perk = "Holds 5,000 ink", price = 5000, capacity = 5000, pour = 8, shop = "art" },
		{ name = "Mega Tanks", perk = "Holds 10,000 ink", price = 12000, capacity = 10000, pour = 11, shop = "prize" },
		{ name = "Giga Tanks", perk = "Holds 18,000 ink", price = 32000, capacity = 18000, pour = 15, shop = "fossil" },
		{
			name = "Monster Tanks",
			perk = "Holds 30,000 ink",
			price = 120000,
			capacity = 30000,
			pour = 18,
			shop = "wreck",
		},
		{ name = "Bathtub", perk = "Holds 50,000 ink", price = 250000, capacity = 50000, pour = 22, shop = "wreck" },
	},

	-- COLLECTION (premiere-heure.md, section 3) ; les gribouillis eux-mêmes sont dans Characters

	-- Une case : un gribouillis de plus sur le terrain. Prix de la n-ième, puis `ratio` à chaque case au-delà de la liste.
	-- `starters` : qui arrive toujours avec les premières (`id` de Characters) ; les suivantes sont vides à l'achat.
	-- `onStand` : le présentoir de l'atelier s'arrête à cette case, tant que le carnet ne permet pas de remplir les suivantes
	slots = {
		prices = { 0, 320, 440, 960, 2400, 4000, 6500, 12000, 14000, 17000, 24000, 32000, 42000, 55000 },
		ratio = 1.5,
		max = 28,
		starters = { "blot", "zippy", "grumpf", "plume" },
		onStand = 4,
	},
	-- Boulette : un gribouillis au hasard. `prices` : son prix quand on en a trouvé 1, 2, 3… différents, puis toujours
	-- le dernier. Ni un doublon ni une boulette achetée ne le font monter : au nombre d'achats, qui ignorait les quêtes payait sept boulettes de plus en plus
	-- chères là où un autre en payait trois.
	-- `rarities` : de la plus courante à la plus rare, et leurs chances. La `sureAfter`-ième de suite sous la rareté `sure` la donne
	boulettes = {
		prices = { 1500, 1500, 1500, 1500, 2200, 3500, 5500, 9000, 15000, 25000, 45000, 60000, 80000 },
		rarities = {
			{ id = "crayon", odds = 0.6 },
			{ id = "feutre", odds = 0.3 },
			{ id = "aquarelle", odds = 0.09 },
			{ id = "neon", odds = 0.01 },
		},
		sure = "aquarelle",
		sureAfter = 12,
		-- Contre la malchance : après tant de doublons de suite, la boulette suivante donne un nouveau, tant qu'il en manque un jusqu'à la
		-- rareté `sure`. Jamais un néon promis : son 1 % resterait écrit, et serait faux
		newAfter = 1,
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
		blot = { count = 2, work = 0.8 },
		-- `rest` : souffle entre deux cris ; une grande troupe les enchaînait sans fin
		zippy = { seconds = 6, pace = 1, rest = 6 },
		grumpf = { work = 3 },
		-- Un seul avion ne valait rien à 40 min de jeu : la troupe finissait le dessin sans lui
		-- `lands` : ses avions volent plus loin que les autres effets, il faut le temps de les voir arriver
		plume = { count = 2, lands = 1.1 },
		-- Un jumeau que le joueur n'a pas touché reste à finir (Moves.land), mouillé pendant `seconds` ; un jumeau touché peut être fini ;
		-- `alone` : sur une zone ou un monstre, faute de jumeau
		mine = { work = 1.8, seconds = 12, alone = 3 },
		krok = { count = 6 },
		-- `waits` : sa course part dans les secondes qui suivent, sinon elle est perdue ; sans cela, elle peignait bien après le joueur
		skwiz = { work = 2.5, width = 5.5, waits = 6 },
		-- `extra` : 5 = x7 au lieu de x2 ; une zone du grand dessin ne gagne que la mesure d'un dessin moyen
		radin = { extra = 5 },
		boucan = { count = 5, work = 1.2 },
		-- Sous 1 : un petit dessin reste à finir, la troupe y court
		tako = { count = 7, seconds = 12, work = 0.9 },
		-- `share` : ce que boit une feuille, en part de la contenance des pots ; `most` : feuilles au plus, jusqu'au prochain versement
		buvard = { share = 0.12, most = 6 },
		piko = { radius = 22, work = 1.2 },
		volt = { count = 10 },
		megalo = { seconds = 7, radius = 7, speed = 30, work = 1.4 },
		-- `drops` : taches d'encre au sol, qui valent `work` en tout ; `lasts` : le temps de les ramasser
		kado = { drops = 2, work = 6, lasts = 15 },
		-- `stun` : un monstre touché reste étourdi ; puis, `rest` secondes, il tient bon : une grande troupe l'empêcherait sinon de jamais frapper
		plouf = { radius = 16, work = 2, stun = 2.5, rest = 5 },
		-- Le pinceau du joueur pendant `seconds` : `wide` fois plus large, `layers` fois plus de couches ; puis `rest` de souffle
		meduz = { seconds = 10, wide = 2.2, layers = 3, rest = 10 },
		-- Une bande de `width` studs sur toute la largeur de la page
		splaf = { count = 12, width = 14, work = 5 },
		-- Un couloir droit de `long` studs sur `width`, dans le sens où il croise le plus de dessins, `most` au plus
		-- `lands` : il est emporté d'un dessin à l'autre, ils se peignent quand il y passe (Bizou et Flash aussi)
		vrill = { most = 5, long = 44, width = 3, work = 1.95, lands = 0.55 },
		-- Pendant `seconds`, la peinture du joueur met `dries` secondes à sécher (page.freshSeconds sinon) ; ses dessins commencés, et les `near` plus
		-- proches, sont mouillés d'autant, avec un soupçon de couleur (`work`). Puis `rest` de souffle. Mouiller seulement ne valait rien (1 %) : la
		-- troupe finit presque tout avant 6 s
		ouate = { seconds = 10, dries = 14, near = 10, work = 0.35, rest = 10 },
		bizou = { count = 5, work = 1.6, lands = 0.55 },
		-- Comme Vrill, mais un large couloir où il va d'un dessin à l'autre en zigzag
		flash = { most = 8, long = 70, width = 26, work = 2.2, lands = 0.55 },
	},

	-- L'ÉTERNUEMENT de la baleine (docs/design/abysses.md), sur la page `field`. Seuls comptent les dessins que le joueur a touchés, tant qu'il peint
	-- (Page.isInHand). `drawings` : combien il en faut ; `faces` : à combien elle louche, gonfle les joues, puis inspire
	sneeze = {
		field = "tongue",
		drawings = 84,
		faces = { 28, 56, 84 },
		-- Le premier de chaque partie en demande bien moins : le moment le plus drôle de la zone vient vite. Visages et butin à proportion (Sneeze.goal)
		first = 28,
		-- Secondes d'annonce (« AAAH… »), pour sortir de la langue ; de vol, pour qui y est resté ; puis de calme, où rien ne la chatouille
		warn = 3,
		flight = 2.4,
		calm = 20,
		-- Ce que valent ses jetons, en tout, et combien il en tombe autour du joueur ; leur cercle et leur durée : ceux d'un monstre (`monsters`)
		coins = 5200,
		ink = 2600,
		tokens = { coins = 4, ink = 2 },
	},

	-- MONSTRES : les règles communes (server/Monsters, server/Drops). Leur vie, leur vitesse, leur butin et leurs pages : shared/Species
	monsters = {
		-- Aucun avant le premier achat d'un nouveau joueur ; qui n'achète rien les rencontre après tant de pages tournées : la quête 5 en demande un
		pages = 2,
		-- Il surgit quand le joueur passe à moins de `sight` studs de son repaire, jamais à moins de `away` de lui ; `appear` : le temps de
		-- le voir venir, intouchable et immobile. Il garde `edge` studs avec les bords de la page
		sight = 34,
		away = 16,
		appear = 0.8,
		edge = 2,
		-- Ce qu'un niveau de plus ajoute à sa vie et à son butin
		perLevel = { health = 0.35, loot = 0.3 },
		-- Il arme son coup à moins de `reach` studs du joueur ; à la fin de son annonce, il touche jusqu'à `slack` studs de plus : deux pas
		-- suffisent pour l'esquiver. Il ne touche que qui est encore là `grace` secondes plus tard : le temps que sa sortie arrive au serveur,
		-- sinon un joueur sorti à l'écran était touché quand même. Touché, le joueur ne peut plus l'être pendant `safe` secondes
		reach = 3,
		slack = 1.5,
		grace = 0.35,
		safe = 1.5,
		-- Joueur à plus de `margin` studs de la page, ou qui n'a ni bougé ni peint depuis `idle` secondes : il rentre au repaire et disparaît au
		-- bout de `forget` secondes ; il peut revenir, guéri, `rest` secondes plus tard
		margin = 6,
		idle = 20,
		forget = 4,
		rest = 5,
		-- La troupe : cette part accourt, `crowd` au plus, les Bagarreurs d'abord ; les autres peignent. Un combattant touche au rythme où il
		-- peindrait, et fait son coup tous les `blows` coups
		share = 0.5,
		crowd = 4,
		blows = 12,
		-- Dégâts : du pinceau, par couche qu'il pose (`brush`) ; d'un coup, par S (`move`) ; il touche les monstres à `near` studs du dessin
		-- fini. `whole` : ce que vaut, en S, un coup qui finirait un dessin
		brush = 0.4,
		move = 3,
		near = 16,
		whole = 1.5,
		-- Butin : nombre de jetons, rayon de leur cercle, durée, et distance à laquelle on ramasse jetons et flaques
		tokens = { coins = 4, ink = 2 },
		ring = 6,
		lootSeconds = 15,
		take = 4,
		-- Sa place et sa vie sont envoyées au client à ce rythme
		tellEvery = 0.25,
	},

	-- LA ROUTE DU CIEL (shared/Road), à l'essai. `width` : sa largeur, qui descend à `narrow` quand les pots passent sous la part `low` ; `reach` : jusqu'où
	-- le pinceau la pose devant soi ; `gap` : une pastille tous les tant de studs ; `share` : ce que coûte un stud, en part de la contenance des pots ; `dries` : secondes avant qu'elle tombe, les `cracks` dernières elle craque ; `rush` : studs posés par seconde au
	-- plus ; `again` : en marche, on repasse sur ce à quoi il reste moins que cette part de sa vie
	road = {
		width = 10,
		narrow = 5,
		low = 0.2,
		reach = 16,
		gap = 3.5,
		share = 0.0016,
		dries = 6,
		cracks = 1.6,
		rush = 60,
		again = 0.4,
		-- Tombé de `drop` studs, ou en l'air depuis `hover` secondes, un nuage ramène au départ en `ride` secondes ; la chute renverse la même part de
		-- l'encre qu'un KO (`health.spill`), perdue
		drop = 9,
		hover = 1.6,
		ride = 1.7,
		-- Le nuage d'orage : sous lui, à `radius` studs, elle vieillit `pace` fois plus vite ; il fait son tour en `lap` secondes (chemin : Sky.STORM)
		storm = { radius = 28, pace = 3.5, lap = 45 },
	},

	-- LA CITÉ DU CIEL (shared/City, docs/design/ciel.md). Une seule règle pour tous ses bâtiments : chaque étage demande `ink`, versée en plusieurs voyages au
	-- débit de la cuve, et ce qu'il donne s'ajoute à ce que le joueur a déjà :
	--   crew  vitesse de la troupe (avec les étoiles ; à + 30 % en tout, trop de boombox à x3 sur le quai : tests/lib/Combo)
	--   gold  chance qu'un dessin paie `goldTimes` fois plus ; avec le x7 de Radin, le plus grand des deux compte
	--   neon  chance d'un néon dans une boulette, prise sur la rareté la plus courante
	--   sell  pièces de plus pour l'encre vendue (Wallet.sellBonus)
	-- Plafond décidé : revenu total x1,5 au plus, articles du Fossil Shop compris
	city = {
		goldTimes = 5,
		buildings = {
			-- En ville : trois poussées, et il mène à la cité
			bean = { name = "Beanstalk", floors = { { ink = 20000 }, { ink = 30000 }, { ink = 40000 } } },
			mill = { name = "Windmill", floors = { { ink = 30000, crew = 0.15 }, { ink = 60000, crew = 0.1 } } },
			light = { name = "Lighthouse", floors = { { ink = 50000, gold = 0.08 }, { ink = 120000, gold = 0.06 } } },
			bell = { name = "Bell Tower", floors = { { ink = 150000, neon = 0.005 }, { ink = 400000, neon = 0.005 } } },
			-- Chaque étage est un gradin où l'on monte
			castle = {
				name = "Castle",
				floors = {
					{ ink = 60000 },
					{ ink = 150000, sell = 0.1 },
					{ ink = 300000 },
					{ ink = 500000 },
					{ ink = 900000, sell = 0.1 },
					{ ink = 1500000 },
				},
			},
		} :: { [string]: { name: string, floors: { any } } },
	},

	-- BIG GRUMBLE, le mini-boss de la cité (server/Grumble) ; sa vie, ses coups et son butin : shared/SkyFolk
	grumble = {
		-- Il vient toutes les `every` secondes passées à jouer dans la cité, s'annonce `warn` secondes avant de se poser, et repart au bout de `stays`
		every = 720,
		warn = 20,
		stays = 180,
		-- Il ne perd jamais toute sa vie en moins de `least` secondes, quelle que soit l'équipe : le surplus de dégâts est perdu
		least = 25,
		-- Ce qu'il laisse reste au sol tant de secondes : le temps de finir son dessin
		lootSeconds = 45,
		-- Battu, les autres monstres de la page attendent tant de secondes : le temps de ramasser
		calm = 10,
	},
	-- L'avion de Loopy (server/City.lift) : en papier, il ne porte pas l'encre. Pots remplis à plus de cette part, il refuse ; sinon, la route ne servirait plus
	plane = { most = 0.1 },
	-- La quête des pots pleins (server/Haul) : pleins au départ à cette part au moins, et encore à celle-là à l'arrivée
	haul = { full = 0.9, left = 0.5 },

	-- La vie du joueur (server/Health) ; ce qu'un coup enlève : `hit` de shared/Species
	health = {
		most = 100,
		-- Après `calm` secondes sans coup, elle remonte de `perSecond` points par seconde
		calm = 5,
		perSecond = 25,
		-- KO : secondes à terre, puis secondes de repos de la troupe, à l'atelier
		fall = 1.7,
		rest = 8,
		-- Part de l'encre des pots qui reste en flaque là où il est tombé, et le temps de venir la reprendre
		spill = 0.5,
		spillSeconds = 60,
	},

	-- Décor à colorier pour toujours : `ink` versée par les coups de pinceau ; `quest` : il ne se peint pas, il
	-- prend sa couleur quand cette quête est rendue ; `does` : à quoi il sert une fois fini, en deux lignes de 24 signes au plus, écrit à côté de lui
	-- avant comme après (SceneryView)
	scenery = {
		ramp1 = { name = "Half-pipe", ink = 50 },
		ramp2 = { name = "Half-pipe", ink = 140 },
		ramp3 = { name = "Mega pipe", quest = "sketBoombox" },
		bus = { name = "Old bus", ink = 600, does = { "Pour your ink here too,", "no need to go home" } },
		truck = { name = "Pizza truck", ink = 1800, does = { "Each new page: a slice", "that speeds up your crew" } },
		hoop = { name = "Hungry hoop", ink = 2200, does = { "Jump in: it spits you", "onto the page" } },
		speakers = { name = "Wall of sound", ink = 2600, does = { "Your crew paints", "much faster near it" } },
		tower = { name = "Water tower", ink = 3500, does = { "Rains paint", "on every new page" } },
		ramp4 = { name = "Dock pipe", ink = 400 },
		planks = { name = "Plank walk", ink = 700 },
		ladder = { name = "Cliff ladder", ink = 1200 },
	},
	-- La vanne du quai : une case par gribouillis différent trouvé ; pleine, c'est la porte de The Deep End (Zones, `need`)
	sluice = { found = 14 },
	-- Ce que rend un grand décor une fois colorié (server/Perks). Le panier emploie `boost`
	perks = {
		-- La troupe peint `pace` fois plus vite à moins de `radius` studs du mur d'enceintes
		speakers = { radius = 74, pace = 2.5 },
		-- Une part par page tournée, `most` au plus sur le comptoir ; passer à `radius` studs suffit pour les prendre. Chacune vaut
		-- une boombox. `first` : la toute première attend que le camion ait surgi, pour qu'on la voie sur le comptoir
		truck = { radius = 16, most = 3, first = 2.2 },
		-- Averse sur chaque nouvelle page, celle d'une bombe de peinture, le temps que la goutte arrive et que la page se trace. `first` : celle qu'il
		-- crache dès qu'il est fini, le temps en plus qu'il surgisse
		tower = { delay = 1.6, first = 3 },
	},
	-- Coups de pinceau pour colorier un élément du décor, si l'encre suit
	sceneryStrokes = 8,
	-- Distance à laquelle la peinture atteint une silhouette depuis la pointe du pinceau : large, elle est projetée
	sceneryReach = 9,

	workshop = {
		coinsPerInk = 1,
		-- La troupe verse avec son joueur : chaque gribouillis après le premier ajoute cette part au débit (le temps de base : `pour` de chaque pot)
		pourHelp = 0.1,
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
			pigeonThree = 500,
			pigeonGum = 600,
			mamieReds = 3000,
			mamieDoubles = 4000,
			sketBoombox = 5000,
			zazaClowns = 12000,
			zazaGhosts = 20000,
			zazaFriends = 35000,
			rockyNest = 40000,
			rockySharp = 50000,
			rockyPage = 80000,
			bobSneeze = 60000,
			bobPunch = 80000,
			bobReef = 100000,
		},
		-- Boulettes offertes, par `id` de QuestList : la rareté promise, ou "any"
		boulettes = {
			sketPages = "feutre",
			mamieBus = "any",
			bobPearls = "any",
			bobFly = "aquarelle",
		},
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
