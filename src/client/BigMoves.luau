-- Le moment de chaque grand dessin quand il se lève : le dragon s'ébroue, le Roi Rat brandit sa ventouse, le Gorille lève le
-- poing et ses enceintes battent, le tyrannosaure pousse sur sa planche, glisse et rugit. Ses zones, déjà découpées dans son image, servent de membres. Calcul pur ; PuffView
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
