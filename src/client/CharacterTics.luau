-- Les tics des personnages de quête (champ `tic` de Cast), joués seulement devant le joueur, jamais pour l'appeler de loin : Zaza se trompe
-- de carte, Rocky perd son dentier, Loopy regarde en bas. Calcul pur ; CharacterView les affiche.
--
-- `move(t)`, `t` de 0 à 1 : `lean` (radians, vers la droite de l'écran), `squash` (tassé), `hop` (studs), `slide` (studs, vers la droite de l'écran, absent : aucun), `pose` : l'image qu'il prend pendant ce temps (Cast,
-- `images`), et `prop` : l'objet qui l'accompagne, ou nil. `prop` : `x`, `y` (son centre, en pixels de l'image du personnage), `turn` (degrés),
-- `wide`, `tall` (1 = sa taille), `face` (rang de son image dans `images`).
local CharacterTics = {}

-- Cette méthode permet de monter puis redescendre en douceur entre deux instants d'un tic : 0, 1, puis 0.
local function swell(t: number, from: number, to: number): number
	return math.sin(math.clamp((t - from) / (to - from), 0, 1) * math.pi)
end

-- Cette méthode permet de passer de 0 à 1 en douceur entre deux instants d'un tic, et d'y rester.
local function ease(t: number, from: number, to: number): number
	local own = math.clamp((t - from) / (to - from), 0, 1)
	return own * own * (3 - 2 * own)
end

-- Zaza : la carte sort de sa manche ; ce n'est pas la bonne ; elle la retourne, encore raté ; elle la jette par-dessus son épaule
local FLIPS, FLIP_HALF, TOSS = { 0.34, 0.58 }, 0.035, 0.82
local CARD = { x = 392, y = 392 }

-- Cette méthode permet de jouer Zaza qui se trompe de carte.
local function wrongCard(t: number)
	local out, toss = ease(t, 0, 0.1), math.clamp((t - TOSS) / (1 - TOSS), 0, 1)
	local face, wide = 1, 1
	for _, at in FLIPS do
		face += if t >= at then 1 else 0
		wide = math.min(wide, math.abs(t - at) / FLIP_HALF)
	end
	-- Elle montre, elle regarde, elle fait non
	local no = swell(t, 0.4, 0.56) + swell(t, 0.64, 0.8)
	return {
		lean = 0.07 * swell(t, 0.1, 0.36) + 0.06 * no * math.sin(t * 95) - 0.1 * swell(t, TOSS, 1),
		squash = 0.05 * swell(t, 0, 0.12) - 0.07 * swell(t, TOSS, 1),
		hop = 0,
		pose = nil,
		prop = {
			x = CARD.x + 20 * toss,
			-- Un petit lancer : elle monte, puis retombe derrière elle en rapetissant
			y = CARD.y + 90 * (1 - out) - 620 * toss * (1 - toss) - 60 * toss,
			turn = 8 + 5 * math.sin(t * 14) + 400 * toss,
			wide = out * wide * (1 - toss * toss),
			tall = out * (1 - toss * toss),
			face = face,
		},
	}
end

-- Rocky : un hoquet, le dentier tombe, rebondit deux fois, claque tout seul par terre, puis lui saute dans la bouche
local DROP, LAND, BACK, HOME = 0.1, 0.24, 0.74, 0.9
local MOUTH, FLOOR = { x = 264, y = 319 }, { x = 262, y = 584 }
-- Rebonds : début, fin, hauteur en pixels
local BOUNCES = { { LAND, 0.36, 96 }, { 0.36, 0.44, 34 } }

-- Cette méthode permet de jouer Rocky qui perd son dentier.
local function lostTeeth(t: number)
	if t < DROP or t >= HOME then
		return {
			lean = 0,
			-- Il se tasse avant le hoquet, et encaisse le retour du dentier
			squash = 0.12 * swell(t, 0, DROP) + 0.16 * swell(t, HOME, 1),
			hop = 0,
			pose = nil,
			prop = nil,
		}
	end
	local x, y, turn, tall = FLOOR.x, FLOOR.y, 0, 1
	if t < LAND then
		local fall = (t - DROP) / (LAND - DROP)
		x, y = MOUTH.x, MOUTH.y + (FLOOR.y - MOUTH.y) * fall * fall
		turn = -4 + 24 * fall
	elseif t < BACK then
		for _, bounce in BOUNCES do
			local lift = swell(t, bounce[1], bounce[2])
			y -= bounce[3] * lift
			turn += 14 * lift
		end
		-- Clac, clac, clac
		tall = 1 - 0.34 * math.abs(math.sin((t - 0.48) * math.pi * 14)) * (if t > 0.48 and t < 0.7 then 1 else 0)
	else
		local up = (t - BACK) / (HOME - BACK)
		x = FLOOR.x + (MOUTH.x - FLOOR.x) * up
		y = FLOOR.y + (MOUTH.y - FLOOR.y) * up - 40 * math.sin(up * math.pi)
		turn = 356 * up
	end
	return {
		-- Il se penche dessus, incrédule
		lean = 0.1 * swell(t, 0.3, 0.74) * math.sin(t * 24),
		squash = -0.1 * swell(t, DROP, 0.2) + 0.08 * swell(t, 0.3, 0.74),
		hop = 0.7 * swell(t, DROP, 0.2),
		pose = "toothless",
		prop = { x = x, y = y, turn = turn, wide = 1, tall = tall, face = 1 },
	}
end

-- Loopy : elle avance d'un tour de roue pour voir en bas, se fige, tremble de partout, et recule d'un bond
local PEEK, FREEZE, PANIC, CALM = 0.24, 0.4, 0.72, 0.84

-- Cette méthode permet de jouer Loopy qui a le vertige.
local function vertigo(t: number)
	local peek = ease(t, 0, PEEK) * (1 - ease(t, PANIC, CALM))
	local fear = ease(t, FREEZE, 0.46) * (1 - ease(t, PANIC, CALM))
	local shake = math.sin(t * 260)
	return {
		-- Le nez de son avion est à gauche
		slide = -1.9 * peek + 0.12 * fear * shake,
		lean = -0.13 * peek + 0.05 * fear * shake,
		squash = 0.13 * fear - 0.12 * swell(t, PANIC, CALM) + 0.1 * swell(t, CALM, 0.96),
		hop = 1.5 * swell(t, PANIC, CALM),
		pose = nil,
		prop = nil,
	}
end

-- `lasts` : durée, `every` : secondes entre deux débuts ; `images` : celles de l'objet, `width`, `height` : sa taille en pixels de l'image du
-- personnage ; `isCard` : posé sur une carte blanche
CharacterTics.LIST = {
	wrongCard = {
		move = wrongCard,
		lasts = 4.2,
		every = 13,
		images = { "page/banane_rempli", "page/skate_rempli", "page/oeil_rempli" },
		width = 128,
		height = 172,
		isCard = true,
	},
	lostTeeth = {
		move = lostTeeth,
		lasts = 3.6,
		every = 12,
		images = { "personnages/rocky_dentier" },
		width = 272,
		height = 128,
	},
	-- Sans objet : tout est dans son corps
	vertigo = { move = vertigo, lasts = 3.8, every = 10, images = {} :: { string }, width = 1, height = 1 },
}

-- Le joueur vient d'arriver devant lui : il le laisse regarder un instant avant de commencer
local WAIT = 1.5

-- Cette méthode permet de savoir où en est le tic d'un personnage devant qui le joueur est depuis `since` secondes ; nil entre deux.
function CharacterTics.at(name: string, since: number): number?
	local tic = CharacterTics.LIST[name]
	local own = (since - WAIT) % tic.every
	return if since >= WAIT and own < tic.lasts then own / tic.lasts else nil
end

return table.freeze(CharacterTics)
