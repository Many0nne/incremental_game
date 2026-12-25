-- Le moment de chaque grand dessin quand il se lève : le dragon s'ébroue, le Roi Rat brandit sa ventouse, le Gorille lève le
-- poing et ses enceintes battent, le tyrannosaure pousse sur sa planche, glisse et rugit, le léviathan voit une vague et panique, le dragon-cerf-volant s'envole, regarde en bas et regrette. Ses zones, déjà découpées dans son image, servent de membres. Calcul pur ; PuffView
-- l'affiche. Un grand dessin sans entrée ici se lève et bondit comme les autres.
--
-- `pieces[zone]` : point autour duquel elle tourne, en pixels de l'image. Une pièce qui porte un nom est la copie d'une zone (`zone`), en ombre,
-- glissée derrière les autres : elle bouche le vide que laissent en s'écartant deux zones découpées au pixel près. `pose(t)` : `t` en secondes depuis qu'il est debout ;
-- renvoie l'inclinaison du corps (radians, sens horaire), son saut (studs), au besoin sa glissade (`slide`, studs vers la gauche) et, par zone, { turn (degrés, sens horaire), x, y (pixels), scale }.
-- `cues` : instants où un son, des gouttes (`burst`) ou une onde au sol (`ring`) l'accompagnent.
local BigMoves = {}

-- Il est debout à cet instant ; tout doit être fini avant qu'il éclate (Balance.page.riseSeconds)
BigMoves.START = 0.36

-- Cette méthode permet de faire monter puis redescendre un geste, de 0 à 1 puis 0, entre deux instants.
local function pulse(t: number, from: number, to: number): number
	local own = (t - from) / (to - from)
	return if own > 0 and own < 1 then math.sin(own * math.pi) else 0
end

-- Cette méthode permet de monter un geste de 0 à 1 et de l'y garder, avec un léger dépassement.
local function raise(t: number, from: number, seconds: number): number
	local own = math.clamp((t - from) / seconds, 0, 1)
	return own * own * (3 - 2 * own) + 0.18 * math.sin(own * math.pi)
end

local BEATS = { 0.12, 0.44, 0.76 }
-- Le léviathan : la base de son cou, dans la bouée, et la jointure de sa tête, que le cou emmène en se penchant
local NECK, JAW = { x = 325, y = 385 }, { x = 330, y = 212 }

BigMoves.MOVES = {
	dragon = {
		pieces = {
			[1] = { x = 300, y = 345 },
			[5] = { x = 480, y = 250 },
			[6] = { x = 828, y = 372 },
			[7] = { x = 828, y = 372 },
		},
		cues = {
			{ at = 0.16, sound = "splash", pitch = 1.5, burst = 16 },
			{ at = 0.42, sound = "splash", pitch = 1.7, burst = 16 },
			{ at = 0.68, sound = "splash", pitch = 1.9, burst = 12 },
		},
		-- Comme un chien mouillé : la secousse part de la tête, le corps et la queue suivent en retard
		pose = function(t: number)
			local force = pulse(t, 0, 1.05)
			local function shake(delay: number): number
				return math.sin((t - delay) * math.pi * 2 * 6) * force
			end
			local tail = { turn = shake(0.09) * 15, x = 0, y = 0, scale = 1 }
			return {
				roll = shake(0.04) * 0.1,
				lift = 0.5 * force,
				zones = {
					[1] = { turn = shake(0) * 13, x = 0, y = -6 * force, scale = 1 },
					[5] = { turn = shake(0.05) * 16 - 8 * force, x = 0, y = 0, scale = 1 },
					[6] = tail,
					[7] = tail,
				},
			}
		end,
	},
	roirat = {
		pieces = {
			[1] = { x = 500, y = 140 },
			[5] = { x = 420, y = 300 },
			[6] = { x = 640, y = 300 },
		},
		cues = {
			{ at = 0.2, sound = "rise", pitch = 0.75 },
			{ at = 0.66, sound = "cheer", pitch = 0.8, burst = 14 },
		},
		-- Il brandit sa ventouse, la secoue ; sa couronne saute et retombe de travers
		pose = function(t: number)
			local up = raise(t, 0, 0.26)
			local shake = math.sin((t - 0.3) * math.pi * 2 * 4) * pulse(t, 0.3, 1.05)
			local crown = pulse(t, 0.12, 0.6)
			return {
				roll = -0.05 * up + 0.03 * shake,
				lift = 1.6 * pulse(t, 0, 0.36) + 0.8 * pulse(t, 0.5, 0.8),
				zones = {
					[1] = { turn = 24 * crown + 7 * raise(t, 0.4, 0.2), x = 0, y = -62 * crown, scale = 1 },
					[5] = { turn = 15 * up + 9 * shake, x = -14 * up, y = -58 * up, scale = 1 },
					[6] = { turn = -10 * up - 5 * shake, x = 0, y = 0, scale = 1 },
				},
			}
		end,
	},
	gorille = {
		pieces = {
			[1] = { x = 512, y = 225 },
			[2] = { x = 512, y = 225 },
			[4] = { x = 392, y = 218 },
			[9] = { x = 120, y = 500 },
			[10] = { x = 904, y = 500 },
		},
		cues = {
			{ at = BEATS[1], sound = "bass", ring = 12 },
			{ at = BEATS[2], sound = "bass", ring = 15 },
			{ at = BEATS[3], sound = "bass", pitch = 1.15, ring = 20 },
		},
		-- Trois temps : le poing part vers le haut, la tête marque la mesure, les enceintes gonflent
		pose = function(t: number)
			local punch, bump = 0, 0
			for _, beat in BEATS do
				-- Frappe sèche, retour souple
				local own = t - beat
				if own > 0 then
					bump = math.max(bump, math.exp(-own * 9) * math.min(own / 0.03, 1))
				end
				punch = math.max(punch, pulse(t, beat - 0.08, beat + 0.22))
			end
			local head = { turn = -4 * punch, x = 0, y = 12 * bump, scale = 1 }
			local speaker = { turn = 0, x = 0, y = 0, scale = 1 + 0.16 * bump }
			return {
				roll = 0,
				lift = 0.9 * punch,
				zones = {
					[1] = head,
					[2] = head,
					[4] = { turn = 10 * punch - 6, x = 0, y = -44 * punch, scale = 1 },
					[9] = speaker,
					[10] = speaker,
				},
			}
		end,
	},
	tyranno = {
		pieces = {
			[1] = { x = 336, y = 150 },
			[2] = { x = 318, y = 182 },
			[3] = { x = 336, y = 150 },
			[6] = { x = 400, y = 252 },
			[8] = { x = 706, y = 316 },
			[9] = { x = 738, y = 288 },
			-- Le fond de sa gueule, qui suit la tête quand la mâchoire descend
			throat = { zone = 2, x = 318, y = 182 },
		},
		cues = {
			{ at = 0.12, sound = "swish", pitch = 0.8 },
			{ at = 0.3, sound = "rise", pitch = 0.8, burst = 12 },
			{ at = 0.56, sound = "bass", pitch = 0.75, ring = 13 },
			{ at = 0.76, sound = "bass", pitch = 0.8, ring = 20, burst = 16 },
		},
		-- Un coup de jambe en arrière, il file sur ses roues arrière, puis rugit, la gueule grande ouverte ; ses petits bras s'affolent
		pose = function(t: number)
			local wind, kick = pulse(t, 0, 0.16), pulse(t, 0.1, 0.42)
			local glide = raise(t, 0.16, 0.6)
			local roar = raise(t, 0.46, 0.16) * (1 - math.clamp((t - 1.05) / 0.2, 0, 1))
			local shake = math.sin(t * math.pi * 2 * 13) * roar
			local head = { turn = 9 * roar + 1.4 * shake, x = 0, y = -4 * roar, scale = 1 }
			return {
				roll = -0.05 * wind + 0.12 * kick + 0.09 * roar + 0.008 * shake,
				lift = 0.5 * kick,
				-- Il recule d'un rien pour prendre son élan
				slide = 7 * glide - 1.6 * wind - 2,
				zones = {
					[1] = head,
					[3] = head,
					[2] = { turn = -13 * roar - 1.4 * shake, x = 0, y = 0, scale = 1 + 0.06 * roar },
					throat = { turn = 14 * roar + 1.4 * shake, x = 0, y = 0, scale = 1 },
					[6] = { turn = 10 * kick + 16 * roar * math.sin(t * math.pi * 2 * 5), x = 0, y = 0, scale = 1 },
					[8] = { turn = 6 * wind - 13 * kick, x = 0, y = 0, scale = 1 },
					[9] = { turn = 6 * kick - 9 * roar + 2 * shake, x = 0, y = 0, scale = 1 },
				},
			}
		end,
	},
	leviathan = {
		pieces = {
			[1] = JAW,
			[2] = JAW,
			[3] = JAW,
			[4] = NECK,
			[5] = NECK,
			[6] = { x = 595, y = 446 },
			[7] = { x = 810, y = 445 },
			[8] = NECK,
			[9] = { x = 915, y = 444 },
			[10] = { x = 531, y = 505 },
			-- L'eau derrière lui, un peu plus haute : elle bouche ce que la vague découvre au pied des boucles
			deep = { zone = 10, x = 531, y = 505 },
			-- Sa tête et son tuba, restés sur le cou : ils bouchent le jour sous son menton et sur sa main, coupée derrière le tuba
			chin = { zone = 1, x = JAW.x, y = JAW.y },
			tube = { zone = 3, x = JAW.x, y = JAW.y },
			mane = { zone = 2, x = JAW.x, y = JAW.y },
			-- La bouée et les boucles, telles qu'au repos, derrière celles qui bougent
			float = { zone = 5, x = NECK.x, y = NECK.y },
			front = { zone = 6, x = 595, y = 446 },
			back = { zone = 7, x = 810, y = 445 },
		},
		cues = {
			{ at = 0.08, sound = "splash", pitch = 0.85, burst = 10 },
			{ at = 0.3, sound = "rise", pitch = 1.35 },
			{ at = 0.56, sound = "splash", pitch = 1.15, burst = 18 },
		},
		-- Une vague court sous lui, de la queue à la bouée ; il la regarde venir, puis se redresse et tremble de partout, les bras en l'air. Les zones
		-- sont coupées bord à bord : les voisines bougent ensemble, ou se recouvrent, sinon on verrait le jour entre elles
		pose = function(t: number)
			local swell, second = pulse(t, 0, 0.46), pulse(t, 0.44, 0.94)
			local look = pulse(t, 0, 0.3)
			local panic = raise(t, 0.24, 0.16)
			local shake = math.sin(t * math.pi * 2 * 10) * panic
			local sea = -18 * swell - 30 * second
			local neck = -1.5 * look + 3 * panic + 1.1 * shake
			local nod = -1.6 * look + 3 * panic + 1.4 * shake
			-- Ce que le cou, en se penchant, fait parcourir à la tête
			local angle, reach = math.rad(neck), NECK.y - JAW.y
			local headX, headY = reach * math.sin(angle), reach * (1 - math.cos(angle)) + sea
			local head = { turn = neck + nod, x = headX, y = headY, scale = 1 }
			-- L'ombre baisse la tête avec elle, mais ne la suit pas quand elle se relève
			local shade = { turn = neck + 0.5 * math.min(nod, 0), x = headX, y = headY, scale = 1 }
			local body = { turn = neck, x = 0, y = sea, scale = 1 }
			local still = { turn = 0, x = 0, y = sea, scale = 1 }
			-- Cette méthode permet de gonfler une boucle au passage de la vague, posée sur l'eau.
			local function hump(from: number)
				local up = pulse(t, from, from + 0.34)
				return { turn = 0, x = 0, y = sea, scale = 1 + 0.11 * up + 0.05 * second + 0.015 * math.abs(shake) }
			end
			return {
				roll = 0.03 * panic + 0.012 * shake,
				lift = 0.5 * swell + 0.9 * second,
				zones = {
					[1] = head,
					[2] = head,
					[3] = head,
					[4] = body,
					[5] = body,
					[6] = hump(0.16),
					[7] = hump(0.08),
					[8] = body,
					-- Toujours vers la boucle, jamais à l'écart
					[9] = { turn = -4 * pulse(t, 0.08, 0.34) - 4 * panic + 2.5 * shake, x = 0, y = sea, scale = 1 },
					[10] = still,
					deep = { turn = 0, x = 0, y = sea - 18 * math.max(swell, second, panic * 0.6), scale = 1 },
					chin = shade,
					tube = shade,
					mane = shade,
					float = { turn = 0.4 * neck, x = 0, y = sea, scale = 1 },
					front = still,
					back = still,
				},
			}
		end,
	},
	dragonvolant = {
		pieces = {
			[8] = { x = 905, y = 190 },
			[9] = { x = 502, y = 142 },
			[10] = { x = 528, y = 498 },
			-- La queue, l'aile et le nuage, restés à leur place : ils bouchent le jour qu'ils laissent en bougeant
			tail = { zone = 8, x = 905, y = 190 },
			wing = { zone = 9, x = 502, y = 142 },
			cloud = { zone = 10, x = 528, y = 498 },
		},
		cues = {
			{ at = 0.06, sound = "rise", pitch = 1.1 },
			{ at = 0.44, sound = "swish", pitch = 0.8 },
			{ at = 0.72, sound = "bass", pitch = 0.9, burst = 14, ring = 14 },
		},
		-- Un coup de vent l'emporte ; il regarde en bas, bat de l'aile à toute vitesse, puis retombe et tremble, cramponné à son nuage, qui rit
		pose = function(t: number)
			local up = raise(t, 0, 0.34) * (1 - math.clamp((t - 0.58) / 0.14, 0, 1))
			local panic = pulse(t, 0.3, 0.76)
			local fear = math.clamp((t - 0.72) / 0.08, 0, 1) * (1 - math.clamp((t - 1.1) / 0.2, 0, 1))
			local shake = math.sin(t * math.pi * 2 * 11)
			local still = { turn = 0, x = 0, y = 0, scale = 1 }
			local laugh = math.abs(math.sin(t * math.pi * 2 * 3)) * math.min(t * 4, 1)
			return {
				-- Le nez en l'air, puis vers le vide
				roll = 0.1 * pulse(t, 0, 0.36) - 0.12 * panic + 0.016 * shake * fear,
				lift = 3 * math.clamp(up, 0, 1.2) + 0.25 * panic * math.abs(shake),
				zones = {
					[8] = { turn = 15 * math.sin(t * math.pi * 2 * 2.4) * math.min(t * 5, 1), x = 0, y = 0, scale = 1 },
					[9] = { turn = 11 * up + 13 * panic * shake + 5 * fear * shake, x = 0, y = 0, scale = 1 },
					[10] = { turn = 0, x = 0, y = -5 * laugh, scale = 1 + 0.05 * laugh },
					tail = still,
					wing = still,
					cloud = still,
				},
			}
		end,
	},
}

-- Cette méthode permet de placer une image autour de son pivot lorsqu'elle bouge : renvoie son centre, en pixels, à partir de
-- son centre au repos.
function BigMoves.place(center: { x: number, y: number }, pivot: { x: number, y: number }, move): (number, number)
	local angle = math.rad(move.turn)
	local dx, dy = (center.x - pivot.x) * move.scale, (center.y - pivot.y) * move.scale
	return pivot.x + dx * math.cos(angle) - dy * math.sin(angle) + move.x,
		pivot.y + dx * math.sin(angle) + dy * math.cos(angle) + move.y
end

return table.freeze(BigMoves)
