-- Réglages du simulateur de Gribouillis. Les mesures à remplacer sont en tête ; le reste est ce que l'on propose au jeu.
-- 1 couche peinte = 1 encre. « S » = travail d'un petit dessin de la page en cours. Voir docs/design/equilibrage.md.
local config = {}

-- « En jeu » = partie Studio menée par tools/studio/pilot.luau (commit 509657e), pas un humain.
-- Après avoir changé une valeur : `lune run tools/balance/run.luau calage`.
config.mesures = {
	-- Encre par minute, trajets compris (pots de 1 000), et durée d'une page : petit pinceau, 4 gribouillis. MESURÉ en jeu : le joueur moyen est calé dessus
	encreParMinute = 740,
	dureePage = 120,
	-- Part du temps de peinture perdue par chaque joueur (marche ratée, coup dans le vide, hésitation). Seule valeur à
	-- retoucher pour retrouver les deux mesures ci-dessus : 0,70 pour le moyen. Débutant et adroit : HYPOTHÈSE
	tempsPerdu = { robot = 0, debutant = 0.88, moyen = 0.7, adroit = 0.45, immobile = 0 },
	-- Studs par seconde. Valeur par défaut de Roblox, que src/ ne change pas ; le robot de tests/lib/Bot.luau marche à 20
	walkSpeed = 16,
	-- Secondes devant un présentoir, par achat, et secondes ajoutées à chaque aller-retour (HYPOTHÈSES : non mesuré en jeu ;
	-- simulé, un aller-retour avec achats prend 9,4 s sans hésitation)
	shopSeconds = 2,
	tripExtra = 0,
}

-- Pas de temps de la simulation, en secondes
config.dt = 0.1

-- Joueurs. hesitation : secondes par trajet ou achat ; fatten : part de la gomme laissée grossir ; plans : choisit où
-- allumer dans le noir
config.profiles = {
	robot = { hesitation = 0, fatten = 0.8, plans = true },
	debutant = { hesitation = 6, fatten = 0.2, plans = false },
	moyen = { hesitation = 3, fatten = 0.5, plans = true },
	adroit = { hesitation = 1, fatten = 1, plans = true },
	immobile = { hesitation = 3, fatten = 1, plans = false, idle = true },
}
for name, profile in config.profiles do
	profile.lost = config.mesures.tempsPerdu[name]
end

config.page = {
	small = 14,
	medium = 8,
	work = { small = 10, medium = 18, zone = 42 },
	growth = { drawing = 0.1, zone = 0.75, max = 8 },
	freshSeconds = 6,
	freshMultiplier = 2,
	restSeconds = 1,
	drawSeconds = 0.95,
	drawPerScribble = 0.35,
	drawPatience = 8,
	riseSeconds = 1.3,
	turnSeconds = 1.2,
	introSeconds = 1.2,
	-- Pièces d'une page tournée, en S
	turnReward = 6,
	-- Force de la couleur dominante dans le choix des dessins (1 = un exemplaire de plus)
	dominance = 0.8,
}

config.beat = { seconds = 15, speedPerStack = 0.6, maxStacks = 3 }
-- `work` en S : un nombre fixe de couches ne pèserait plus rien après la dixième page
config.rain = { seconds = 5, radius = 30, interval = 0.25, work = 0.3 }

-- Dessins par zone ; `keep` : exemplaires que la page garde toujours
config.kinds = {
	terrain = {
		{ name = "boombox", class = "medium", color = 2, effect = "beat" },
		{ name = "rat", class = "medium", color = 1 },
		{ name = "requin", class = "medium", color = 2 },
		{ name = "truck", class = "medium", color = 3 },
		{ name = "chat", class = "medium", color = 3 },
		{ name = "bombe", class = "small", color = 3, effect = "rain" },
		{ name = "crane", class = "small", color = 1 },
		{ name = "oeil", class = "small", color = 2 },
		{ name = "skate", class = "small", color = 1 },
		{ name = "banane", class = "small", color = 3 },
	},
	abysses = {
		{ name = "lanterne", class = "medium", color = 3, effect = "light", keep = 2 },
		{ name = "meduse", class = "medium", color = 2, effect = "rain" },
		{ name = "piranha", class = "medium", color = 1 },
		{ name = "crabe", class = "medium", color = 1 },
		{ name = "ancre", class = "small", color = 2 },
		{ name = "casque", class = "small", color = 2 },
		{ name = "bouteille", class = "small", color = 3 },
		{ name = "oursin", class = "small", color = 1 },
	},
}

-- Zones. pages : pages à tourner dans la précédente pour l'ouvrir ; value : pièces par encre ; work : travail des dessins ;
-- boulette : prix d'un tirage. Seules les deux premières sont conçues : les suivantes servent à prolonger la courbe
config.zones = {
	{ name = "Terrain vague", pages = 0, value = 1, work = 1, boulette = 500, kinds = "terrain" },
	{
		name = "Les Abysses",
		pages = 12,
		value = 2,
		work = 2,
		boulette = 3000,
		kinds = "abysses",
		dark = { halo = 18, radius = 40, seconds = 20 },
	},
	{ name = "Fête hantée", pages = 30, value = 4, work = 4, boulette = 15000, kinds = "terrain" },
	{ name = "Préhistoire", pages = 40, value = 8, work = 7, boulette = 60000, kinds = "terrain" },
	{ name = "Ville néon", pages = 50, value = 16, work = 12, boulette = 250000, kinds = "terrain" },
	{ name = "Espace", pages = 60, value = 32, work = 20, boulette = 1000000, kinds = "terrain" },
}

config.stroke = { interval = 0.45 }
config.brushes = {
	{ name = "Petit pinceau", cost = 0, shape = "nearest", count = 1, reach = 2.5, work = 2 },
	{ name = "Pinceau large", cost = 1500, shape = "nearest", count = 2, reach = 5, work = 3 },
	{ name = "Rouleau", cost = 7500, shape = "band", width = 26, depth = 9, work = 5 },
	{ name = "Aérographe", cost = 60000, shape = "band", width = 14, depth = 34, work = 7 },
	{ name = "Tampon", cost = 350000, shape = "round", reach = 11, work = 10 },
	{ name = "Bombe de peinture", cost = 4000000, shape = "round", reach = 15, work = 20 },
	{ name = "Seau magique", cost = 35000000, shape = "round", reach = 20, work = 40 },
}
-- Crans : quatre accélérations entre deux pinceaux, à prix régulier de l'un à l'autre
config.notches = { count = 4, gain = 0.12, first = 200, after = 150000000 }

config.pots = {
	{ cap = 150, cost = 0 },
	{ cap = 400, cost = 150 },
	{ cap = 1000, cost = 450 },
	{ cap = 2500, cost = 1300 },
	{ cap = 5000, cost = 4000 },
	{ cap = 10000, cost = 10000 },
	{ cap = 18000, cost = 50000 },
	{ cap = 30000, cost = 200000 },
	{ cap = 50000, cost = 600000 },
	{ cap = 80000, cost = 2000000 },
	{ cap = 120000, cost = 6000000 },
	{ cap = 180000, cost = 20000000 },
	{ cap = 260000, cost = 60000000 },
}

-- Cases : prix de la 2e, puis multiplicateur jusqu'à chaque rang. Les quatre premières ont un occupant imposé
config.cases = {
	first = 400,
	ratios = {
		{ upTo = 4, ratio = 1.55 },
		{ upTo = 7, ratio = 2.5 },
		{ upTo = 8, ratio = 3 },
		{ upTo = 28, ratio = 1.5 },
	},
	max = 28,
}

config.scribble = {
	speed = 24,
	paintSeconds = 0.5,
	leash = 48,
	idleRadius = 18,
	idleDelay = 1.6,
	idlePace = 0.55,
	crowdPenalty = 16,
	-- Détour accepté pour rester sur sa couleur, en studs
	colorPenalty = 20,
}

-- Coups : `work` en S. Table à reporter dans Balance.luau. Aucun ne change l'encre en pièces : elle passe toujours par les pots (#101)
config.coups = {
	blot = { kind = "splash", count = 2, work = 1.4 },
	zippy = { kind = "haste", seconds = 5, pace = 0.7 },
	grumpf = { kind = "zone", work = 2.6 },
	plume = { kind = "far", count = 2 },
	mine = { kind = "twins", work = 1.8, double = true },
	krok = { kind = "finish", count = 4 },
	skwiz = { kind = "trail", work = 1.4, width = 3 },
	radin = { kind = "rich", extra = 1 },
	boucan = { kind = "relight", count = 5, work = 0.3 },
	tako = { kind = "wet", count = 7, seconds = 12 },
	buvard = { kind = "sheet", share = 0.12, most = 6 },
	piko = { kind = "ring", radius = 20, work = 0.9 },
	volt = { kind = "started", count = 5, any = true },
	megalo = { kind = "giant", seconds = 5, radius = 6, speed = 30, work = 0.8 },
}

-- Replis si un coup s'avère trop fort ou inutile en jeu : { personnage, sens, réglage }
config.replis = {
	{ "mine", "trop fort", { kind = "twins", work = 1.8 } },
	{ "mine", "trop faible", { kind = "splash", count = 2, work = 1.4 } },
	{ "volt", "trop fort", { kind = "started", count = 3, any = true } },
	{ "volt", "trop faible", { kind = "started", count = 8, any = true } },
	{ "radin", "trop fort", { kind = "rich", extra = 0.5 } },
	{ "radin", "trop faible", { kind = "rich", extra = 2 } },
}

config.rarities = { "crayon", "feutre", "aquarelle", "neon" }
-- Couleur : 1 rouge, 2 bleu, 3 jaune, nil violet (va partout)
config.characters = {
	{ id = "blot", rarity = 1, color = 2, coup = "blot", zone = 1 },
	{ id = "zippy", rarity = 1, color = 3, coup = "zippy", zone = 1 },
	{ id = "grumpf", rarity = 1, color = 1, coup = "grumpf", zone = 1 },
	{ id = "plume", rarity = 1, coup = "plume", zone = 1 },
	{ id = "mine", rarity = 1, color = 3, coup = "mine", zone = 1 },
	{ id = "krok", rarity = 2, color = 1, coup = "krok", zone = 1 },
	{ id = "skwiz", rarity = 2, color = 2, coup = "skwiz", zone = 1 },
	{ id = "radin", rarity = 2, color = 3, coup = "radin", zone = 1 },
	{ id = "boucan", rarity = 2, color = 2, coup = "boucan", zone = 1 },
	{ id = "tako", rarity = 3, color = 2, coup = "tako", zone = 1 },
	{ id = "buvard", rarity = 3, coup = "buvard", zone = 1 },
	{ id = "piko", rarity = 3, color = 1, coup = "piko", zone = 1 },
	{ id = "volt", rarity = 4, color = 3, coup = "volt", zone = 1 },
	{ id = "megalo", rarity = 4, color = 1, coup = "megalo", zone = 1 },
}
-- Nouveaux venus des zones 2 à 6 (HYPOTHÈSE : cinq par zone), avec des coups empruntés à la même rareté
local LATER = { { 1, "blot" }, { 1, "grumpf" }, { 2, "skwiz" }, { 3, "piko" }, { 4, "megalo" } }
for zone = 2, #config.zones do
	for index, model in LATER do
		table.insert(config.characters, {
			id = `z{zone}-{index}`,
			rarity = model[1],
			color = (zone + index) % 3 + 1,
			coup = model[2],
			zone = zone,
		})
	end
end

config.collection = {
	odds = { 0.60, 0.30, 0.09, 0.01 },
	pity = 12,
	-- Prix : `boulette` de la zone, multiplié par `ratio` à chaque achat, au plus `cap` fois le prix de départ
	price = { ratio = 1.5, cap = 200 },
	-- Étoile : +10 % de vitesse, au 1er, 3e, 7e et 15e doublon
	stars = { 1, 3, 7, 15 },
	perStar = 0.1,
	-- Doublon d'un gribouillis à quatre étoiles : part du prix rendue
	refund = 0.5,
	-- Part des pièces que le joueur garde pour tirer des boulettes
	treat = 0.25,
	-- Secondes pour déplier et regarder
	openSeconds = 4,
}

-- Gomme, en S : appétit par seconde, ventre plein, travail pour la colorier ; elle rend `payback` fois son ventre
config.eraser = { fromPage = 4, every = 180, stay = 40, bite = 0.12, cap = 3, work = 2, payback = 3 }
-- Grosse Gomme : pages d'arrivée, durée du combat, gain en S
config.bigEraser = { first = 9, every = 4, seconds = 20, reward = 30 }

-- Quêtes du Terrain vague (premiere-heure.md). from : pages tournées avant qu'elle commence ; away : secondes hors de la
-- page, trajet et mise en scène compris
config.quests = {
	{ name = "Q1 rampe", from = 1, ink = 50, away = 14, coins = 100 },
	{ name = "Q2 skates", from = 1, kind = "skate", count = 3, away = 12, coins = 250 },
	{ name = "Q3 affiche", pages = 2, away = 12, gift = "feutre", coins = 0 },
	{ name = "Q4 pont", pages = 4, away = 22, coins = 500 },
	{ name = "Q5 gomme", from = 4, erasers = 1, away = 14, coins = 600 },
	{ name = "Q6 bus", from = 5, ink = 600, away = 14, coins = 0, gift = "nouveau", unlock = "bus" },
	{ name = "Q7 rouges", from = 6, matched = 3, away = 12, coins = 1000 },
	{ name = "Q8 doubles", from = 7, doubles = 10, away = 12, coins = 0, gift = "nouveau" },
	{ name = "Q9 boombox", from = 10, stacks = 3, away = 14, coins = 1500 },
	{ name = "Q10 vanne", pages = 12, away = 20, coins = 0, unlock = "zone" },
}
-- Quêtes des zones suivantes (HYPOTHÈSE) : la première après `first` pages, puis
-- une toutes les `every`, payée en S ; une sur trois demande de l'encre
-- (décor), une sur deux offre une boulette tant qu'il reste des nouveaux
config.laterQuests = { first = 2, every = 5, away = 14, reward = 40, ink = 60 }

-- Lieux, en studs (Layout.luau)
config.places = { workshop = { x = 0, z = 95 }, bus = { x = -54, z = -62 }, spawn = { x = 0, z = 46 } }
config.pourSeconds = 2.5
-- Revenir à pied de la cuve à la page
config.returnSeconds = 3.1

return config
