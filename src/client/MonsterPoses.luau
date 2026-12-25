-- Comment un monstre marche, frappe et meurt, et comment un gribouillis se bat. Calcul pur, testé hors Roblox ; MonsterView et TroopView l'affichent.
-- Une pose a les champs d'un tic (Tics), `slide` allant vers là où il regarde, et de plus : `scale` ; `sink`, la part de son corps passée sous le
-- papier ; `spin`, tourné autour de son milieu (`roll` : autour de ses pieds) ; `flat`, la part de sa largeur qu'on voit ; `lunge`, de 0 à 1 vers
-- le joueur.
local MonsterPoses = {}

-- Cette méthode permet de monter puis redescendre en douceur entre deux instants d'un geste.
local function swell(t: number, from: number, to: number): number
	return math.sin(math.clamp((t - from) / (to - from), 0, 1) * math.pi)
end

-- Cette méthode permet de passer de 0 à 1 entre deux instants, sans à-coup.
local function ease(t: number, from: number, to: number): number
	local own = math.clamp((t - from) / (to - from), 0, 1)
	return own * own * (3 - 2 * own)
end

-- Hauteur où vole un cerf-volant (`soar`), et jusqu'où il monte avant son piqué
local SOAR, PEAK = 2, 7.5

-- Façons de marcher : `stride` avance avec la distance, un pas tous les pi ; `pace` : 0 à l'arrêt, 1 à pleine vitesse ; `clock` en secondes
MonsterPoses.GAITS = {
	-- De grands bonds, écrasée à chaque retombée
	bound = function(stride: number, pace: number, clock: number)
		local air = math.abs(math.sin(stride))
		return {
			hop = 1.9 * air * pace,
			squash = pace * (0.2 * (1 - air) - 0.14 * air) + (1 - pace) * 0.035 * math.sin(clock * 3.2),
			roll = pace * (0.07 * math.sin(stride) - 0.08) + (1 - pace) * 0.05 * math.sin(clock * 2),
		}
	end,
	-- De travers : le corps reste au ras du sol, zigzague, et tremble sur ses pattes
	scuttle = function(stride: number, pace: number, clock: number)
		local patter = math.sin(stride * 2.4)
		return {
			slide = 1.2 * pace * math.sin(stride * 0.5),
			hop = 0.22 * math.abs(patter) * pace,
			roll = 0.06 * patter * pace,
			squash = 0.04 * pace * math.abs(patter) + (1 - pace) * 0.05 * math.sin(clock * 4),
		}
	end,
	-- Il flotte, toujours, et se penche vers là où il va
	float = function(_, pace: number, clock: number)
		return {
			hop = 1.2 + 0.45 * math.sin(clock * 2.2),
			roll = 0.09 * math.sin(clock * 1.5) - 0.14 * pace,
			squash = 0.03 * math.sin(clock * 2.2 + 1),
		}
	end,
	-- Il pèse : à peine décollé, il se tasse à chaque pas
	stomp = function(stride: number, pace: number, clock: number)
		local air = math.abs(math.sin(stride))
		return {
			hop = 0.6 * air * pace,
			roll = 0.09 * math.sin(stride) * pace,
			squash = 0.13 * (1 - air) ^ 2 * pace + (1 - pace) * 0.03 * math.sin(clock * 2.4),
		}
	end,
	-- Un cerf-volant sans maître : il tire des bords au vent, haut perché, et pique du nez en avançant
	soar = function(_, pace: number, clock: number)
		return {
			hop = SOAR + 0.7 * math.sin(clock * 2.6),
			slide = 0.7 * math.sin(clock * 1.3),
			roll = 0.17 * math.sin(clock * 1.3 + 0.8) - 0.2 * pace,
			squash = 0.04 * math.sin(clock * 5.2),
		}
	end,
	-- Un nuage d'orage posé sur deux éclairs : il se gonfle et se dégonfle, et ne se presse pas
	brood = function(stride: number, pace: number, clock: number)
		return {
			hop = 0.35 * math.abs(math.sin(stride)) * pace,
			roll = 0.07 * math.sin(stride) * pace + 0.012 * math.sin(clock * 1.1),
			squash = 0.035 * math.sin(clock * 1.7) + 0.08 * (1 - math.abs(math.sin(stride))) * pace,
		}
	end,
	-- Un poisson hors de l'eau : il bascule d'une patte sur l'autre, et à l'arrêt il bâille, à court d'air
	waddle = function(stride: number, pace: number, clock: number)
		local gasp = math.max(math.sin(clock * 2.6), 0) ^ 3
		return {
			roll = 0.2 * math.sin(stride) * pace + (1 - pace) * 0.03 * math.sin(clock * 1.7),
			hop = 0.45 * math.abs(math.sin(stride)) * pace,
			slide = 0.35 * math.sin(stride) * pace,
			squash = 0.05 * math.cos(stride * 2) * pace - (1 - pace) * 0.08 * gasp,
		}
	end,
} :: { [string]: (number, number, number) -> any }

-- Gestes d'un seul élan : `t` de 0 à 1 pendant `seconds` (absent : le serveur le dit) ; `look(t)` : l'image à montrer ; `isLast` : il n'est plus
-- là ensuite
MonsterPoses.ACTS = {
	-- Ses yeux sortent du papier et regardent, puis il bondit dehors
	appear = {
		look = function(t: number): string
			return if t < 0.45 then "repos" else "attaque"
		end,
		move = function(t: number)
			local peek, out = ease(t, 0, 0.22), ease(t, 0.46, 0.62)
			return {
				sink = 1 - 0.42 * peek - 0.58 * out,
				hop = 3.4 * swell(t, 0.5, 0.86),
				squash = 0.3 * swell(t, 0.84, 1) - 0.26 * swell(t, 0.46, 0.84),
				roll = 0.12 * math.sin(t * 40) * peek * (1 - out),
			}
		end,
	},
	-- Il se ramasse, puis se dresse, de plus en plus grand et tendu : son coup va partir
	windup = {
		look = function(t: number): string
			return if t < 0.12 then "repos" else "attaque"
		end,
		move = function(t: number)
			local crouch, rear = swell(t, 0, 0.4), ease(t, 0.22, 0.7)
			return {
				squash = 0.3 * crouch - 0.16 * rear,
				roll = 0.24 * rear,
				slide = -0.9 * rear + 0.14 * rear * math.sin(t * 62),
				scale = 1 + 0.2 * rear,
			}
		end,
	},
	-- Il s'abat sur le joueur, puis se redresse, fier de lui
	hit = {
		seconds = 0.8,
		look = function(): string
			return "attaque"
		end,
		move = function(t: number)
			local smash = swell(t, 0.02, 0.62)
			return {
				lunge = smash,
				scale = 1 + 0.2 * (1 - ease(t, 0.3, 1)),
				roll = 0.24 * (1 - ease(t, 0, 0.12)) - 0.5 * smash,
				squash = 0.36 * swell(t, 0.14, 0.5) - 0.14 * swell(t, 0.5, 1),
			}
		end,
	},
	-- Il tape dans le vide, bascule, et voit des étoiles
	miss = {
		seconds = 1.15,
		look = function(t: number): string
			return if t < 0.24 then "attaque" else "touche"
		end,
		move = function(t: number)
			local smash, dizzy = swell(t, 0, 0.36), ease(t, 0.2, 0.34) * (1 - ease(t, 0.72, 1))
			return {
				lunge = smash,
				scale = 1 + 0.2 * (1 - ease(t, 0.1, 0.4)),
				roll = 0.24 * (1 - ease(t, 0, 0.06)) - 0.55 * smash + 0.3 * dizzy * math.sin(t * 17),
				squash = 0.4 * swell(t, 0.08, 0.3),
				slide = 0.8 * dizzy * math.sin(t * 17 + 1),
			}
		end,
	},
	-- Kite Bully : il file tout droit en l'air, gueule ouverte, et s'y tend. On voit d'où il va tomber
	climb = {
		look = function(t: number): string
			return if t < 0.1 then "repos" else "attaque"
		end,
		move = function(t: number)
			local up = ease(t, 0, 0.55)
			return {
				hop = SOAR + (PEAK - SOAR) * up,
				roll = 0.5 * ease(t, 0.3, 0.9),
				squash = 0.2 * swell(t, 0, 0.2) - 0.16 * swell(t, 0.1, 0.6),
				slide = 0.16 * ease(t, 0.5, 1) * math.sin(t * 60),
				scale = 1 + 0.16 * up,
			}
		end,
	},
	-- Il pique droit sur le joueur, puis le vent le reprend
	dive = {
		seconds = 0.8,
		look = function(): string
			return "attaque"
		end,
		move = function(t: number)
			local down, back = ease(t, 0, 0.16), ease(t, 0.5, 1)
			return {
				lunge = swell(t, 0, 0.7),
				hop = PEAK * (1 - down) + SOAR * back,
				roll = 0.5 * (1 - down) - 0.6 * swell(t, 0.06, 0.8),
				squash = 0.34 * swell(t, 0.14, 0.4),
				scale = 1 + 0.16 * (1 - ease(t, 0.3, 1)),
			}
		end,
	},
	-- Il pique dans le papier, s'y plante, et se débat dans sa propre queue
	tangle = {
		seconds = 1.15,
		look = function(t: number): string
			return if t < 0.2 then "attaque" else "touche"
		end,
		move = function(t: number)
			local down, back = ease(t, 0, 0.12), ease(t, 0.78, 1)
			local stuck = ease(t, 0.12, 0.2) * (1 - ease(t, 0.7, 0.9))
			return {
				lunge = swell(t, 0, 0.4),
				hop = PEAK * (1 - down) + SOAR * back,
				roll = 0.5 * (1 - down) + 0.34 * stuck * math.sin(t * 34),
				squash = 0.4 * swell(t, 0.1, 0.3) + 0.08 * stuck,
				scale = 1 + 0.16 * (1 - ease(t, 0.1, 0.4)),
			}
		end,
	},
	-- Son fil casse : le vent l'emporte en vrille, de plus en plus petit
	snap = {
		seconds = 1.3,
		isLast = true,
		look = function(): string
			return "touche"
		end,
		move = function(t: number)
			local away = ease(t, 0.16, 1)
			return {
				hop = SOAR + 1.4 * swell(t, 0, 0.2) + 12 * away,
				slide = -9 * away + 1.6 * math.sin(t * 22) * away,
				roll = 0.5 * math.sin(t * 26) * (1 - away),
				spin = away * away * math.pi * 5,
				squash = 0.22 * swell(t, 0, 0.18),
				scale = 1 - 0.92 * ease(t, 0.35, 1),
			}
		end,
	},
	-- Big Grumble : déjà posé quand le combat commence (client/GrumbleView), il se retourne vers le joueur d'un bond lourd
	square = {
		look = function(t: number): string
			return if t < 0.4 then "repos" else "attaque"
		end,
		move = function(t: number)
			return {
				hop = 2.4 * swell(t, 0.1, 0.6),
				squash = 0.16 * swell(t, 0, 0.2) - 0.12 * swell(t, 0.1, 0.55) + 0.26 * swell(t, 0.58, 0.95),
			}
		end,
	},
	-- Il se gonfle, un éclair dans chaque poing, tremble de colère, et se soulève : il va retomber
	thunder = {
		look = function(t: number): string
			return if t < 0.12 then "repos" else "attaque"
		end,
		move = function(t: number)
			local rear = ease(t, 0.1, 0.75)
			return {
				hop = 2.6 * ease(t, 0.6, 1),
				squash = 0.2 * swell(t, 0, 0.3) - 0.12 * rear,
				slide = 0.22 * rear * math.sin(t * 84),
				scale = 1 + 0.2 * rear,
			}
		end,
	},
	-- Il s'aplatit de tout son poids
	slam = {
		seconds = 0.8,
		look = function(): string
			return "attaque"
		end,
		move = function(t: number)
			return {
				lunge = swell(t, 0, 0.6),
				hop = 2.6 * (1 - ease(t, 0, 0.12)),
				squash = 0.44 * swell(t, 0.08, 0.46) - 0.12 * swell(t, 0.46, 1),
				scale = 1 + 0.2 * (1 - ease(t, 0.3, 1)),
			}
		end,
	},
	-- Il s'aplatit à côté, et en voit des étoiles
	slip = {
		seconds = 1.15,
		look = function(t: number): string
			return if t < 0.24 then "attaque" else "touche"
		end,
		move = function(t: number)
			local dizzy = ease(t, 0.2, 0.34) * (1 - ease(t, 0.72, 1))
			return {
				lunge = swell(t, 0, 0.36),
				hop = 2.6 * (1 - ease(t, 0, 0.1)),
				squash = 0.44 * swell(t, 0.06, 0.32),
				roll = 0.12 * dizzy * math.sin(t * 15),
				scale = 1 + 0.2 * (1 - ease(t, 0.1, 0.4)),
			}
		end,
	},
	-- Vidé de sa pluie, il gonfle, gonfle, et éclate : `popAt` de MonsterStyles
	rainburst = {
		seconds = 1.1,
		isLast = true,
		look = function(): string
			return "touche"
		end,
		move = function(t: number)
			local full = ease(t, 0, 0.6)
			return {
				hop = 1.6 * full,
				slide = 0.5 * full * math.sin(t * 90),
				squash = 0.1 * math.sin(t * 50) * full,
				scale = (1 + 0.34 * full) * (1 - ease(t, 0.62, 0.72)),
			}
		end,
	},
	-- Plus personne : il hausse les épaules, deux fois, et rentre dans le papier
	left = {
		seconds = 1.2,
		isLast = true,
		look = function(): string
			return "repos"
		end,
		move = function(t: number)
			return {
				squash = -0.13 * (swell(t, 0, 0.24) + swell(t, 0.26, 0.5)) + 0.25 * swell(t, 0.5, 0.68),
				roll = 0.1 * swell(t, 0, 0.24) - 0.1 * swell(t, 0.26, 0.5),
				sink = ease(t, 0.6, 1),
			}
		end,
	},
	-- La gomme frotte, frotte, et s'use jusqu'à disparaître
	rub = {
		seconds = 1,
		isLast = true,
		look = function(): string
			return "touche"
		end,
		move = function(t: number)
			local rub = math.sin(t * 34)
			return {
				slide = 1.5 * rub * swell(t, -0.1, 1.1),
				roll = -0.2 * rub,
				squash = 0.12 * math.abs(rub),
				sink = ease(t, 0.12, 0.98),
			}
		end,
	},
	-- Le crabe saute en l'air, retombe sur le dos, gigote, et éclate
	flip = {
		seconds = 1,
		isLast = true,
		look = function(): string
			return "touche"
		end,
		move = function(t: number)
			local over = ease(t, 0.04, 0.42)
			local wriggle = ease(t, 0.42, 0.5)
			return {
				hop = 5.5 * swell(t, 0, 0.46) + 0.9 * swell(t, 0.46, 0.62),
				spin = math.pi * over + 0.16 * wriggle * math.sin(t * 58),
				squash = 0.2 * swell(t, 0.42, 0.56),
				scale = (1 + 0.16 * ease(t, 0.7, 0.88)) * (1 - ease(t, 0.88, 1)),
			}
		end,
	},
	-- Le ballon gonfle trop, puis file en zigzag en se vidant
	deflate = {
		seconds = 1.25,
		isLast = true,
		look = function(): string
			return "touche"
		end,
		move = function(t: number)
			local away = math.clamp((t - 0.2) / 0.8, 0, 1)
			return {
				hop = 1.2 + 11 * away + 2.6 * away * math.sin(away * 19),
				slide = 7.5 * math.sin(away * 13) * away ^ 0.5,
				spin = away * math.pi * 7,
				scale = (1 + 0.3 * ease(t, 0, 0.2)) * (1 - 0.9 * away),
				squash = 0.14 * math.sin(t * 60) * (1 - away),
			}
		end,
	},
	-- Le dinosaure tourne sur lui-même dans son propre taille-crayon, jusqu'au dernier copeau
	grind = {
		seconds = 1.15,
		isLast = true,
		look = function(): string
			return "touche"
		end,
		move = function(t: number)
			return {
				flat = math.cos(t * t * math.pi * 10),
				slide = 0.3 * math.sin(t * 70),
				squash = -0.2 * swell(t, 0, 0.7),
				scale = 1 - 0.35 * ease(t, 0.3, 1),
				sink = ease(t, 0.2, 1),
			}
		end,
	},
	-- Punch Fish se mord : trois coups de perforatrice, trois trous (MonsterStyles, `holes`), et il ne reste que des confettis
	punch = {
		seconds = 1.25,
		isLast = true,
		look = function(t: number): string
			return if t < 0.13 then "attaque" else "touche"
		end,
		move = function(t: number)
			local bite = swell(t, 0.06, 0.24) + swell(t, 0.3, 0.48) + swell(t, 0.54, 0.72)
			local gone = ease(t, 0.8, 1)
			return {
				squash = 0.27 * bite - 0.18 * swell(t, 0.74, 0.92),
				hop = 1.1 * (swell(t, 0.18, 0.32) + swell(t, 0.42, 0.56)) + 1.8 * swell(t, 0.7, 1),
				roll = 0.16 * swell(t, 0.06, 0.3) - 0.2 * swell(t, 0.3, 0.54) + 0.1 * swell(t, 0.54, 0.76),
				spin = math.pi * 1.5 * gone,
				scale = (1 - 0.12 * ease(t, 0.14, 0.2) - 0.12 * ease(t, 0.38, 0.44)) * (1 - gone),
			}
		end,
	},
} :: {
	[string]: { seconds: number?, isLast: boolean?, look: (number) -> string, move: (number) -> any },
}

-- Durée d'un coup reçu : il se tasse, et montre sa tête sonnée de temps en temps seulement
MonsterPoses.FLINCH, MonsterPoses.DAZED, MonsterPoses.DAZED_EVERY = 0.24, 0.3, 1.1

-- Cette méthode permet de tasser un monstre qui vient de prendre un coup, il y a `since` secondes.
function MonsterPoses.flinch(since: number): (number, number)
	local left = math.max(1 - since / MonsterPoses.FLINCH, 0)
	return 0.16 * left, 0.1 * left * math.sin(since * 70)
end

-- Un tour de chaque façon de se battre (s) : trois, pour que la mêlée ne batte pas d'un seul bloc
local ROUND = 0.8
local BRAWLS = {
	-- Il saute et lui retombe sur la tête
	function(t: number)
		local up, land = swell(t, 0.12, 0.72), swell(t, 0.66, 0.86)
		return {
			hop = 3.4 * up,
			slide = 1.8 * swell(t, 0.2, 1),
			roll = 0.3 * swell(t, 0, 0.3) - 0.55 * swell(t, 0.4, 0.95),
			squash = 0.24 * swell(t, 0, 0.18) - 0.16 * up + 0.34 * land,
		}
	end,
	-- Il recule, puis fonce tête baissée
	function(t: number)
		local back, charge = swell(t, 0, 0.5), swell(t, 0.42, 0.86)
		return {
			slide = 2.1 * charge - 1.3 * back,
			roll = 0.26 * back - 0.75 * charge,
			hop = 0.5 * back,
			squash = 0.12 * back + 0.2 * swell(t, 0.58, 0.8),
		}
	end,
	-- Une volée de claques, gauche, droite, gauche, droite
	function(t: number)
		local slap = math.sin(t * math.pi * 4)
		return {
			slide = 0.7 + 0.6 * math.abs(slap),
			roll = -0.44 * slap,
			hop = 0.5 * math.abs(math.cos(t * math.pi * 4)),
			squash = 0.1 * math.abs(slap),
		}
	end,
}

-- Cette méthode permet de connaître le geste d'un gribouillis qui se bat ; `index` : sa case, qui choisit sa façon et son rythme.
function MonsterPoses.brawl(clock: number, index: number)
	local own = clock / (ROUND * (0.92 + 0.06 * (index % 4))) + index * 0.37
	return BRAWLS[(index - 1) % #BRAWLS + 1](own % 1)
end

-- Places des combattants autour d'un monstre, dans l'ordre où on les prend : angle depuis la caméra (0 : entre elle et lui). À ses côtés, puis
-- derrière : jamais devant, son visage et l'annonce de son coup restent visibles
MonsterPoses.SPOTS = { math.rad(92), math.rad(-92), math.rad(128), math.rad(-128), math.rad(160), math.rad(-160) }

-- Cette méthode permet de situer le `rank`-ième combattant : son écart au monstre, à `reach` studs, la caméra étant vers `front`.
function MonsterPoses.spot(rank: number, front: number, reach: number): (number, number)
	local angle = front + MonsterPoses.SPOTS[(rank - 1) % #MonsterPoses.SPOTS + 1]
	return math.sin(angle) * reach, math.cos(angle) * reach
end

-- La troupe garde ses places tant que la caméra tourne de moins de `HOLD` ; au-delà, elle suit à `FOLLOW` par seconde
local HOLD, FOLLOW = math.rad(22), 5

-- Cette méthode permet de suivre la direction de la caméra sans faire courir la troupe au moindre mouvement ; `front` : la dernière suivie.
function MonsterPoses.front(front: number?, toward: number, dt: number): number
	if not front then
		return toward
	end
	local gap = (toward - front + math.pi) % (math.pi * 2) - math.pi
	if math.abs(gap) <= HOLD then
		return front
	end
	return front + (gap - math.sign(gap) * HOLD) * (1 - math.exp(-dt * FOLLOW))
end

-- Le serveur donne la place d'un monstre quatre fois par seconde au plus : il glisse vers elle à vitesse égale pendant un peu plus que cela, sans
-- s'arrêter entre deux nouvelles
MonsterPoses.NEWS = 0.34

-- Cette méthode permet de viser une place, à atteindre dans `seconds` secondes.
function MonsterPoses.aim(body, x: number, z: number, seconds: number)
	body.vx, body.vz = (x - body.x) / seconds, (z - body.z) / seconds
	body.glide = seconds
end

-- Cette méthode permet d'avancer sa glisse et sa marche pendant `dt` secondes ; `top` : sa vitesse au serveur, `perStud` : voir MonsterStyles.
-- Renvoie vrai s'il vient de reposer le pied.
function MonsterPoses.glide(body, dt: number, top: number, perStud: number): boolean
	local part = math.min(dt, body.glide)
	body.x += body.vx * part
	body.z += body.vz * part
	body.glide -= part
	local speed = if part > 0 then math.sqrt(body.vx * body.vx + body.vz * body.vz) else 0
	local pace = math.min(speed / top, 1)
	-- Sous un dixième de sa vitesse, il ne marche pas : il se replace
	pace = if pace < 0.1 then 0 else pace
	body.pace += (pace - body.pace) * (1 - math.exp(-dt * 10))
	local before = body.stride // math.pi
	body.stride += math.max(speed, top * 0.5 * body.pace) * perStud * dt
	return body.stride // math.pi > before and body.pace > 0.3
end

return table.freeze(MonsterPoses)
