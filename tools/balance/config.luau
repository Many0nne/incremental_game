-- Hypothèses chiffrées de la simulation de Gribouillis (1 couche peinte sur la 1re page = 1 encre = 1 pièce).
-- Rien ici n'est mesuré en jeu : à remplacer par les valeurs du prototype. Voir docs/design/equilibrage.md.

local config = {}

config.troopMax = 40

-- Pages du monde. value : pièces par couche ; layers : couches par fleur ; walk : retour à pied (s) ;
-- glitter : paillettes par heure pour un joueur actif ; boulette : prix d'un tirage.
config.pages = {
	{ name = "Brouillon", need = 0, value = 1, layers = 2, walk = 12, glitter = 100, boulette = 500 },
	{ name = "Cahier à carreaux", need = 5, value = 2, layers = 3, walk = 18, glitter = 180, boulette = 4000 },
	{ name = "Carton", need = 10, value = 4, layers = 4, walk = 25, glitter = 350, boulette = 15000 },
	{ name = "Carte au trésor", need = 15, value = 8, layers = 5, walk = 40, glitter = 700, boulette = 100000 },
	{ name = "Papier noir", need = 25, value = 18, layers = 6, walk = 35, glitter = 1600, boulette = 500000 },
	{ name = "Grande affiche", need = 35, value = 40, layers = 8, walk = 45, glitter = 3500, boulette = 2000000 },
}

-- Pinceaux. cells : fleurs touchées par coup ; hit : couches par coup ; every : secondes entre deux coups.
config.brushes = {
	{ name = "Petit pinceau", cost = 0, cells = 2, hit = 1, every = 0.8 },
	{ name = "Pinceau large", cost = 1500, cells = 4, hit = 1, every = 0.7 },
	{ name = "Rouleau", cost = 40000, cells = 8, hit = 2, every = 0.7 },
	{ name = "Tampon", cost = 800000, cells = 14, hit = 2, every = 0.7 },
	{ name = "Bombe de peinture", cost = 9000000, cells = 22, hit = 3, every = 0.7 },
	{ name = "Seau magique", cost = 80000000, cells = 36, hit = 4, every = 0.8 },
}

-- Crans d'amélioration du pinceau tenu : chacun ajoute `gain` de cadence. Leurs prix montent régulièrement entre le prix
-- du pinceau tenu et celui du suivant (`after` : prix fictif après le dernier).
config.notches = { count = 4, gain = 0.12, first = 200, after = 300000000 }

-- Pots : capacité et prix de chaque palier.
config.pots = {
	{ cap = 150, cost = 0 },
	{ cap = 400, cost = 150 },
	{ cap = 1000, cost = 600 },
	{ cap = 2500, cost = 2500 },
	{ cap = 5000, cost = 8000 },
	{ cap = 10000, cost = 25000 },
	{ cap = 20000, cost = 70000 },
	{ cap = 40000, cost = 200000 },
	{ cap = 80000, cost = 500000 },
	{ cap = 150000, cost = 1200000 },
	{ cap = 300000, cost = 3000000 },
	{ cap = 500000, cost = 7000000 },
	{ cap = 900000, cost = 16000000 },
	{ cap = 1600000, cost = 35000000 },
	{ cap = 3000000, cost = 80000000 },
}

-- Prix d'une case de carnet (boulette comprise) : première case, puis multiplicateur selon le rang atteint.
config.slots = {
	first = 400,
	ratios = { { upTo = 15, ratio = 1.55 }, { upTo = 40, ratio = 1.27 } },
}

-- Gribouillis : base = couches par seconde au niveau 1, trajets compris.
config.troop = {
	base = 1,
	perLevel = 0.1,
	levelCost = 5,
	levelRatio = 1.6,
	-- crayon, feutre, aquarelle, néon ; un aquarelle est garanti tous les `pity` tirages
	odds = { 0.72, 0.22, 0.055, 0.005 },
	power = { 1, 1.25, 1.6, 2.2 },
	pity = 20,
	shiny = 1 / 100,
}

-- Part de l'encre emportée par les Porteurs : un quart de la troupe, 5 % chacun, la moitié au plus.
config.carriers = { from = 4, each = 0.05, max = 0.5 }

-- Part des pièces gardée pour ouvrir des boulettes pendant qu'on économise pour un gros achat.
config.treat = 0.1

-- Profils. aim : part des coups qui touchent une fleur utile ; bubble : gain des bulles (départ, par gribouillis, plafond) ;
-- quest : pièces de quêtes en plus ; stay : durée fixe au champ (nil = rentre quand c'est utile) ; glitter : part des
-- paillettes ramassées ; stop : versement, achat et marque-page (s).
config.profiles = {
	actif = { aim = 0.5, bubble = { 0.1, 0.02, 0.6 }, quest = 1.2, glitter = 1, stop = 12 },
	passif = { aim = 0, bubble = { 0, 0, 0 }, quest = 1, glitter = 0.3, stop = 12, stay = 300 },
}

-- Champ : nombre de fleurs, pour calculer la vitesse de repousse nécessaire.
config.fieldFlowers = 500

return config
