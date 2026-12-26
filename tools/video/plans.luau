-- Le découpage de la vidéo de présentation (docs/design/video.md), plan par plan, dans l'ordre du montage. Rien que des données.
--   id, name : son numéro, ce qu'il montre ; seconds : sa durée dans la vidéo ; speed : 0.5 = ralenti de moitié (filmé à 60 images/s, monté à 30), 1 sinon ;
--   punch : resserrement au montage (1.3 = l'image recadrée de 30 %), pour un dessin levé, que le jeu garde petit devant toute caméra (Framing.fit) ;
--   fov : focale (champ vertical, degrés) ; camera : { t, eye, look, fov } en studs, `t` en secondes de jeu ; on : l'acteur que suit le cadre ("player",
--   "blot", "monster"), les coordonnées sont alors relatives à lui ; lag : le retard de ce suivi ;
--   home : tout le plan est donné pour l'atelier 3 (x = 15) ; au tournage, il glisse jusqu'à celui du joueur ;
--   only : le signal ne compte que pour un dessin dont une image porte ce mot ; face : ce que le joueur regarde à sa marque, { x, z } ;
--   tail : secondes filmées après la fin du plan, pour choisir le moment (0,8 sinon) ; lair : là où surgit la gomme, { x, z } ;
--   walk : trajet du joueur { t, x, z } ; paint : il tient son pinceau ; cue : l'image commence quand le jeu fait ceci ("pencil" le crayon arrive, "monster" surgit, "windup" arme son coup, "dead" éclate, "rise" un dessin se
--   lève, "page" une feuille se tourne), sinon tout de suite ; before : secondes de jeu gardées avant ce signal ;
--   bench : ordres au banc d'essai (tools/studio/bench.luau) pour préparer la partie ; prep : ce qu'il reste à faire à la main ; hud : l'interface reste.
-- Huit : la moitié seulement court au combat (Balance.monsters.share)
local CREW = {
	slots = 8,
	copies = { blot = 1, zippy = 1, grumpf = 1, plume = 1, krok = 1, mine = 1, tako = 1, skwiz = 1 },
	team = "blot,zippy,grumpf,plume,krok,mine,tako,skwiz",
}
-- Ceux qui chargent au plan 10, et Blot : deux se battent (Balance.monsters.share), Blot reste à gauche du joueur, à la deuxième place
local TRIO = { slots = 3, copies = CREW.copies, team = "grumpf,blot,krok" }
local ALONE = { slots = 1, copies = { blot = 1 }, team = "blot" }

-- Le grand dessin est couché en (0 ; -20), 62 studs de large (Drawings.BIG_SIZE) ; vu de la ville, le dragon a la tête à gauche. Le crâne de l'ouverture est en (15 ; 41)
return {
	{
		id = "01",
		name = "Le crayon géant trace un crâne",
		seconds = 1.5,
		speed = 1,
		home = true,
		fov = 20,
		-- De loin et serré : le crayon rapetisse à moins de 28 studs de l'œil (Framing.shrink)
		camera = {
			{ t = 0, eye = { 16, 25, 71 }, look = { 13.4, 1.6, 42.6 } },
			{ t = 1.5, eye = { 16, 24, 69 }, look = { 13.4, 1.6, 42.6 }, fov = 18.5 },
		},
		-- Le joueur à gauche, donc Blot devant le crâne, au bas de l'image (Layout.followOffset) ; le crayon penche à droite (Framing.lean)
		walk = { { 0, 8, 45 } },
		face = { 15, 41 },
		cue = "pencil",
		before = 0.1,
		bench = { ALONE, { first = true } },
		prep = "Le premier dessin de tout nouveau joueur : toujours un crâne, tracé en 1,2 s devant son atelier. Donner `first` après le clap.",
	},
	{
		id = "02",
		name = "Le pinceau passe, la couleur prend",
		seconds = 1,
		speed = 1,
		home = true,
		fov = 15,
		camera = {
			{ t = 0, eye = { 16, 27, 67 }, look = { 14, 1, 42 } },
			{ t = 3, eye = { 16, 26, 65 }, look = { 14, 1, 42 } },
		},
		walk = { { 0, 9.5, 44 } },
		face = { 15, 41 },
		paint = true,
		cue = "pencil",
		tail = 3,
		bench = { ALONE, { first = true } },
		prep = "Tenir F, puis donner `first` : même crâne que 01. Garder la seconde où la couleur prend, environ 1,3 s après le signal (`morceaux`).",
	},
	{
		id = "03",
		name = "Le crâne se lève et éclate en encre",
		-- Il éclate 0,7 s après s'être levé : il reste une demi-seconde pour voir l'encre. Les 0,3 s de plus sont prises au plan 04, la musique garde ses temps
		seconds = 1.3,
		speed = 1,
		punch = 1.35,
		-- Grand angle, tout près : un dessin levé garde sa part d'écran, les autres rapetissent
		home = true,
		fov = 60,
		camera = {
			{ t = 0, eye = { 14, 1.7, 51.5 }, look = { 16.2, 2.9, 41 } },
			{ t = 1.3, eye = { 14.2, 1.55, 50.8 }, look = { 16.2, 3.2, 41 } },
		},
		-- À gauche : Blot vient toujours finir le crâne par la droite, en (19 ; 42), et cachait le joueur
		walk = { { 0, 9.3, 36.4 } },
		cue = "rise",
		only = "crane",
		face = { 15, 41 },
		paint = true,
		before = 0.1,
		bench = { ALONE, { first = true } },
		prep = "Tenir F avant le clap, puis donner `first` : le crayon trace, le joueur peint de sa place, le crâne se lève.",
	},
	{
		id = "04",
		name = "Blot lèche son pinceau",
		-- Entre deux temps de la musique : voir 03
		seconds = 1.7,
		speed = 1,
		fov = 30,
		-- Il se tient à (4,6 ; 4,6) du joueur (Layout.followOffset)
		camera = {
			{ t = 0, eye = { 3.4, 2.5, 15.6 }, look = { 10.6, 2.2, 8.6 } },
			{ t = 1.7, eye = { 4.4, 2.3, 14.5 }, look = { 10.6, 2.2, 8.6 } },
		},
		walk = { { 0, 6, 4 } },
		tail = 5.5,
		bench = { ALONE, { rest = true } },
		prep = "Joueur immobile, hors champ à gauche de Blot. Au repos, il lèche (son tic) : filmer dix secondes, garder le meilleur coup de langue (`morceaux`).",
	},
	{
		id = "05",
		name = "La grue s'élève : un dragon immense, encore au crayon",
		seconds = 3,
		speed = 1,
		fov = 44,
		camera = {
			{ t = 0, eye = { 3, 3.4, 11 }, look = { 3, 2, -4 }, fov = 34 },
			{ t = 1.1, eye = { 1.6, 12, 13 }, look = { 1, 1, -12 }, fov = 41 },
			{ t = 3, eye = { -0.6, 31, 16 }, look = { -0.8, 0, -16.6 }, fov = 42 },
		},
		-- Blot se tient à (4,6 ; 4,6) de lui : au milieu de l'image
		walk = { { 0, -1, -5 } },
		bench = { ALONE, { big = "dragon", rest = true } },
		prep = "Page neuve au dragon, aucune zone peinte ; attendre 3 s que le crayon ait fini.",
	},
	{
		id = "06",
		name = "Ils s'y mettent : travelling le long de la tête",
		seconds = 2.5,
		speed = 1,
		fov = 40,
		on = "player",
		lag = 0.35,
		camera = {
			{ t = 0, eye = { 3, 11.5, 16 }, look = { -0.4, 1, -2.5 } },
			{ t = 2.5, eye = { 0, 10, 14.5 }, look = { -0.6, 1, -2.5 } },
		},
		walk = { { 0, -15, -12.5 }, { 1.1, -12, -13 }, { 2.5, -9, -12.5 } },
		paint = true,
		hud = true,
		-- Le premier pinceau : au deuxième, la gomme vient, et l'image tombe à 24 par seconde
		bench = { ALONE, { big = "dragon", brush = 1, ink = 0, coins = 0, monster = false } },
		prep = "Tenir F. Attendre 3 s en (-22 ; -4), où rien n'est à peindre : Blot est libre, et le rejoint aussitôt. Sans pièces : la flèche d'achat ne vient pas.",
	},
	{
		id = "07",
		name = "Vu du ciel : deux points sur un géant",
		seconds = 1.5,
		speed = 1,
		fov = 54,
		-- Pas tout à fait d'aplomb : un autocollant ne se renverse que de 28° (Framing.standing), on ne verrait que sa tranche
		camera = {
			{ t = 0, eye = { 0, 35, 3 }, look = { 0, 0, -18.4 } },
			{ t = 1.5, eye = { 0, 40, 5 }, look = { 0, 0, -18.4 } },
		},
		walk = { { 0, -6, -13.5 }, { 1.5, -4, -13.5 } },
		paint = true,
		bench = { ALONE, { big = "dragon", brush = 1, monster = false }, { zones = 1 } },
		prep = "Une seule zone finie : la tête.",
	},
	{
		id = "08",
		name = "Une gomme sort du papier",
		seconds = 1.5,
		speed = 1,
		fov = 40,
		cue = "monster",
		before = 0.25,
		lair = { 9.5, -8 },
		camera = {
			{ t = 0, eye = { 3, 1.3, 6 }, look = { 3, 2.4, -8 } },
			{ t = 1.5, eye = { 3.2, 1.1, 5.2 }, look = { 3.8, 3, -8 } },
		},
		-- Elle ne surgit jamais à moins de 16 studs du joueur (Balance.monsters.away) : il est au bord du cadre, Blot entre eux deux
		walk = { { 0, -6.6, -9 } },
		bench = { ALONE, { rest = true, monsterFree = true, monster = false }, { monster = true, lair = { 9.5, -8 } } },
		prep = "Le dernier ordre après le clap.",
	},
	{
		id = "09",
		name = "Le disque rouge grandit, un pas de côté, elle frappe dans le vide",
		seconds = 1.5,
		speed = 1,
		fov = 40,
		camera = {
			{ t = 0, eye = { -4, 19, 14 }, look = { 4.4, 1.5, -8 } },
			{ t = 1.5, eye = { -3, 17.5, 12.5 }, look = { 4, 1.5, -8 } },
		},
		-- Le coup part 0,9 s après l'annonce (Species, `windup`) ; à 4,5 studs du bord de la gomme, il est sauf
		cue = "windup",
		walk = { { 0, 1.2, -8.6 }, { 0.45, 1.2, -8.6 }, { 0.85, -5.5, -5.5 } },
		lair = { 18, -8 },
		bench = {
			ALONE,
			{ rest = true, monsterFree = true, monster = false },
			{ health = 100, monster = true, lair = { 18, -8 } },
		},
		prep = "Le dernier ordre après le clap : elle surgit à droite, vient à lui, et arme son coup.",
	},
	{
		id = "10",
		name = "La troupe accourt",
		seconds = 2,
		-- Leur course dure une seconde : au ralenti de moitié, on a le temps de les reconnaître
		speed = 0.5,
		fov = 32,
		camera = {
			{ t = 0, eye = { 4, 1.7, 6 }, look = { -0.6, 2.8, 30 } },
			{ t = 1, eye = { 4.4, 1.5, 4.8 }, look = { -0.6, 3, 30 } },
		},
		-- La gomme est derrière la caméra, la troupe autour du joueur, au fond : elle court vers nous
		cue = "monster",
		tail = 3,
		lair = { -8, -4 },
		walk = { { 0, 0, 28 } },
		bench = { CREW, { rest = true, monsterFree = true, monster = false }, { monster = true, lair = { -8, -4 } } },
		prep = "Contrechamp. Le dernier ordre après le clap ; ils partent 0,8 s après qu'elle a surgi : c'est là que commence l'image (`morceaux`). Sans tenir F : ils peindraient.",
	},
	{
		id = "11",
		name = "La mêlée",
		seconds = 1.5,
		speed = 1,
		fov = 30,
		on = "monster",
		lag = 0.4,
		camera = {
			{ t = 0, eye = { -5, 4.8, 23 }, look = { -1.8, 3.2, 0 } },
			{ t = 1.5, eye = { -1.5, 4.2, 22 }, look = { -1.8, 3.2, 0 } },
		},
		walk = { { 0, -4.5, -6 } },
		paint = true,
		hud = true,
		tail = 2.5,
		lair = { 12, -8 },
		bench = {
			TRIO,
			{ zones = 1, rest = true, monster = true, lair = { 12, -8 } },
			{ monsterHealth = 400, health = 100 },
		},
		prep = "Filmer 2,5 s après qu'elle a surgi, garder un moment sans le voile rouge des coups reçus (`morceaux`).",
	},
	{
		id = "12",
		name = "Elle éclate en pièces et en encre",
		seconds = 1,
		speed = 1,
		fov = 27,
		on = "monster",
		lag = 0.3,
		cue = "dead",
		before = 0.25,
		camera = {
			{ t = 0, eye = { 3, 4.8, 25 }, look = { -1.4, 3.4, 0 } },
			{ t = 1, eye = { 3.4, 5.2, 26.5 }, look = { -1.4, 3.6, 0 } },
		},
		-- Le joueur reste où il est, à gauche : déplacé, il cachait la gomme
		walk = { { 0, -4.5, -6 } },
		tail = 1.2,
		paint = true,
		bench = { { monsterHealth = 5 } },
		-- De loin et serré : les pièces sautent vers nous, de près elles cachaient tout
		prep = "Même départ que 11, joueur en (-4,5 ; -6). L'ordre après le clap : le pinceau et la troupe font le reste.",
	},
	{
		id = "13",
		name = "Même vue du ciel : la troupe remplit le dragon",
		-- Le temps qu'une patte se colore, en accéléré au montage : une seconde entière paraissait immobile
		seconds = 0.5,
		speed = 1,
		fov = 54,
		-- Le cadre exact de la fin de 07 : c'est lui qui dit le temps passé
		camera = {
			{ t = 0, eye = { 0, 40, 5 }, look = { 0, 0, -18.4 } },
			{ t = 1, eye = { 0, 39, 4.6 }, look = { 0, 0, -18.4 } },
		},
		walk = { { 0, -10, -16 }, { 1, 0, -14 } },
		paint = true,
		tail = 6,
		bench = {
			CREW,
			{ big = "dragon", bare = true, moves = false, monster = false },
			{ zones = 3 },
			{ zones = 6 },
			{ zones = 9 },
		},
		prep = "F tenue. `zones = 3` avant le clap, 6 puis 9 pendant la prise, toutes les 2 s : la troupe seule met plus de 25 s. 13c continue la même prise.",
	},
	{
		id = "13b",
		name = "Grumpf peint, le nez sur l'aile",
		seconds = 0.5,
		speed = 1,
		fov = 38,
		on = "grumpf",
		lag = 0.3,
		camera = {
			{ t = 0, eye = { -4, 6.6, 8.4 }, look = { -0.6, 1.2, -0.6 } },
			{ t = 0.5, eye = { -3.7, 6.3, 7.8 }, look = { -0.6, 1.2, -0.6 } },
		},
		face = { 6, -26 },
		walk = { { 0, 0.5, -22.5 } },
		paint = true,
		tail = 5,
		bench = {
			{ slots = 2, copies = CREW.copies, team = "grumpf,mine" },
			{ big = "dragon", bare = true, moves = false },
			{ zones = 4 },
			{ post = { grumpf = 5, mine = 5 } },
		},
		prep = "`post` l'envoie sur l'aile, zone 5 ; le joueur la peint aussi, hors champ. Garder le moment où le jaune arrive sous lui, 3,5 s après le clap.",
	},
	{
		id = "13c",
		name = "Retour au cadre : le dragon est presque fini",
		seconds = 1,
		speed = 1,
		fov = 54,
		-- Repart d'où 13 s'est arrêté
		camera = {
			{ t = 0, eye = { 0, 39, 4.6 }, look = { 0, 0, -18.4 } },
			{ t = 1.5, eye = { 0, 35, 3 }, look = { 0, 0, -18.4 } },
		},
		walk = { { 0, 6, -17 }, { 0.75, 10, -18 }, { 1.5, 14, -15 } },
		paint = true,
		bench = { CREW, { brush = 2, notch = 4 } },
		prep = "Dans la prise du 13 : l'aile et le dos se remplissent, un temps accéléré, puis les piles. Le dragon se lève avant que sa cuisse et sa queue se colorent à l'écran : jamais complet, couché.",
	},
	{
		id = "14",
		name = "Le dragon se lève et s'ébroue",
		-- Il éclate 1,55 s après s'être levé (riseSeconds + 0,25, client/init), et la page qui se tourne couvre tout 0,1 s plus tard : coupé juste avant
		seconds = 3,
		speed = 0.5,
		punch = 1.4,
		fov = 62,
		cue = "rise",
		only = "_zone_",
		face = { 0, -20 },
		paint = true,
		before = 0.05,
		-- Le jeu pose le dragon à 15 studs à droite du joueur, 5 plus loin (Framing.stage) ; Blot se tient à (4,6 ; 4,6) de lui, entre les deux et plus près de
		-- nous. De loin, les trois tiennent dans l'image resserrée ; la taille du dragon à l'écran n'en dépend pas
		camera = {
			{ t = 0, eye = { 2.4, 3, 10.4 }, look = { 2.6, 4.4, -14 } },
			{ t = 1.5, eye = { 2.8, 2.6, 8.6 }, look = { 3, 5, -14 } },
		},
		walk = { { 0, -6, -9 } },
		-- Trois, pas huit : il y en avait toujours un contre l'objectif. La deuxième place est hors champ, la troisième derrière le joueur
		bench = {
			{ slots = 3, copies = CREW.copies, team = "blot,zippy,grumpf" },
			{ big = "dragon" },
			{ zones = 9 },
			{ zones = 10 },
		},
		prep = "Donner `big`, attendre 2 s, lancer la prise, `zones = 9`, attendre 2 s que la troupe s'y mette, puis `zones = 10`.",
	},
	{
		id = "15",
		name = "La page se tourne",
		seconds = 1.5,
		speed = 1,
		fov = 62,
		cue = "page",
		before = 0.15,
		camera = {
			{ t = 0, eye = { -8, 9, 64 }, look = { 0, 9, 0 } },
			{ t = 1.5, eye = { -8, 8.5, 61 }, look = { 0, 14, -20 } },
		},
		walk = { { 0, -6, -9 } },
		bench = { CREW, { zones = 9 }, { zones = 10 } },
	},
	{
		id = "15b",
		name = "L'encre file dans la cuve, les pièces jaillissent",
		seconds = 1.5,
		speed = 1,
		home = true,
		fov = 46,
		camera = {
			-- La cuve est à gauche de l'atelier, le joueur à droite : l'encre traverse l'image
			{ t = 0, eye = { 26, 6, 82.5 }, look = { 19.4, 4, 108 } },
			{ t = 1.5, eye = { 25.4, 5.2, 85.5 }, look = { 20, 4.4, 109 } },
		},
		-- Il entre dans le rond en courant : le versement part tout seul, comme en jeu
		walk = { { 0, 15, 94.6 }, { 0.35, 15, 101.4 } },
		hud = true,
		tail = 1.5,
		-- Trois : à huit, Plume cachait le joueur. 200 encres dans des pots de 400 : 1,2 s (Wallet.pourSeconds), puis la cuve gonfle et crache de l'or
		bench = { { slots = 3, copies = CREW.copies, team = "blot,krok,grumpf" }, { pot = 2, ink = 200 } },
		prep = "Hors du rond quand on donne l'encre. La troupe arrive avec lui.",
	},
	{
		id = "16",
		name = "La couleur monte sur la rampe",
		-- Du dessin au trait au dessin plein : trois secondes de coups de pinceau, accélérées près de trois fois au montage (`morceaux`)
		seconds = 1.5,
		speed = 1,
		fov = 46,
		camera = {
			{ t = 0, eye = { 90, 4.6, -43 }, look = { 102, 6.6, -69 } },
			{ t = 6, eye = { 91.5, 4.4, -45.5 }, look = { 102, 7, -69 } },
		},
		walk = { { 0, 100, -58 } },
		face = { 100, -69 },
		paint = true,
		tail = 5,
		bench = { ALONE, { pot = 5, ink = 5000 } },
		prep = "Un décor boit en 8 coups de pinceau, 3,6 s au moins : le montage les montre tous en accéléré, puis le dessin qui saute en l'air. Blot seul : à huit, la troupe cachait le décor. De même en 17 et 18.",
	},
	{
		id = "17",
		name = "Puis sur le camion à pizzas",
		seconds = 1.5,
		speed = 1,
		fov = 40,
		camera = {
			{ t = 0, eye = { -47, 5.4, 107 }, look = { -58, 7, 74 } },
			{ t = 6, eye = { -49, 5.4, 103 }, look = { -58, 8, 74 } },
		},
		walk = { { 0, -48, 82 } },
		face = { -60, 74 },
		paint = true,
		tail = 5,
		bench = { ALONE, { pot = 2, ink = 5000 } },
	},
	{
		id = "18",
		name = "Puis sur le château d'eau",
		seconds = 1.5,
		speed = 1,
		-- Au nord du mur bas du skatepark, qui cacherait le pied
		fov = 64,
		camera = {
			{ t = 0, eye = { 133, 3.2, -48.6 }, look = { 151, 14, -64 } },
			{ t = 6, eye = { 135, 2.8, -49.8 }, look = { 151, 16, -64 } },
		},
		walk = { { 0, 147, -55 } },
		face = { 152, -64 },
		paint = true,
		tail = 5,
		bench = { ALONE, { pot = 2, ink = 5000 } },
	},
	{
		id = "19",
		name = "Il saute par-dessus la rampe, la ville en couleurs derrière lui",
		seconds = 1,
		speed = 1,
		fov = 46,
		-- Sur la page, face au saut : il vole vers nous
		camera = {
			{ t = 0, eye = { 23, 2.6, 13 }, look = { 60, 8.4, 2.5 } },
			{ t = 1.6, eye = { 21, 2.5, 13.6 }, look = { 56, 7, 2.5 } },
		},
		-- Il court, la rampe le lance : le trajet lui donne la direction, pas la vitesse
		walk = { { 0, 100, 2 }, { 1.9, 50, 2 } },
		tail = 3,
		bench = { { slots = 3, copies = CREW.copies, team = "blot,grumpf,zippy" }, { colored = true, shoes = 3 } },
		prep = "Tout le décor colorié. Il traverse la rampe entre le parc et le skatepark : elle le lance (Boost), la troupe vole avec lui et retombe devant nous.",
	},
	{
		id = "20",
		name = "Page neuve : un roi des rats géant. Blot se lèche déjà les babines",
		seconds = 4,
		speed = 1,
		fov = 44,
		-- Le même mouvement que 05 : on comprend que tout recommence
		camera = {
			{ t = 0, eye = { 3, 3.4, 11 }, look = { 3, 2, -4 }, fov = 34 },
			{ t = 1, eye = { 1.6, 12, 13 }, look = { 1, 1, -12 }, fov = 41 },
			{ t = 2.6, eye = { -0.6, 31, 16 }, look = { -0.8, 0, -16.6 }, fov = 46 },
			{ t = 4, eye = { -0.6, 32, 16.5 }, look = { -0.8, 0, -16.6 }, fov = 46 },
		},
		walk = { { 0, -1, -5 } },
		bench = {
			{ slots = 3, copies = CREW.copies, team = "blot,grumpf,zippy" },
			{ big = "roirat", rest = true, ink = 0 },
		},
		prep = "`big` impose le Roi Rat, sur une page neuve : attendre 3 s que le crayon ait fini. Le nom se pose sur les 2 dernières secondes.",
	},
	-- Seconde fin, pour le jour où la cité du ciel ouvre : après 19, à la place des 0,5 premières secondes de 20. Hors du montage tant que `later` est là
	{
		id = "21",
		name = "Là-haut, un château tout blanc dort sur son nuage",
		later = true,
		seconds = 2,
		speed = 1,
		fov = 50,
		camera = {
			{ t = 0, eye = { 3, 3.4, 30 }, look = { 3, 6, -4 } },
			{ t = 2, eye = { 3, 4, 33 }, look = { 30, 62, -60 } },
		},
		walk = { { 0, 6.5, 10 } },
		bench = { CREW },
		prep = "Plateau avec le ciel (`plateau.mjs on --ciel`).",
	},
	{
		id = "22",
		name = "Le dernier étage peint, il ouvre les yeux",
		later = true,
		seconds = 3,
		speed = 1,
		fov = 50,
		-- La scène du jeu conduit déjà sa caméra (client/WakeView) : on la filme telle quelle
		free = true,
		camera = { { t = 0, eye = { 0, 100, -690 }, look = { 0, 120, -800 } } },
		walk = {},
		paint = true,
		bench = { { city = { castle = { 5, 1499000 } }, ink = 5000 } },
		prep = "Sur la terrasse, verser la fin du sixième étage.",
	},
}
