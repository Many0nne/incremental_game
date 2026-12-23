-- Les gestes de la gomme, mêmes champs qu'un tic (Tics) plus `scale` : `slide` (vers là où elle regarde), `hop`, `roll` (penche en
-- avant si négatif), `squash` (tassée ; étirée si négatif). Calcul pur ; GumView l'affiche.
-- `ACTS` : gestes d'un seul élan, `t` de 0 à 1 pendant `SECONDS` ; `MOODS` : ce qu'elle fait en boucle, `t` en secondes.
local GumPoses = {}

-- Cette méthode permet de monter puis redescendre en douceur entre deux instants d'un geste.
local function swell(t: number, from: number, to: number): number
	return math.sin(math.clamp((t - from) / (to - from), 0, 1) * math.pi)
end

-- Cette méthode permet de passer de 0 à 1 entre deux instants, sans à-coup.
local function ease(t: number, from: number, to: number): number
	local own = math.clamp((t - from) / (to - from), 0, 1)
	return own * own * (3 - 2 * own)
end

-- Instant où elle touche le sol, puis où elle rote, puis s'envole (parts du geste)
GumPoses.LANDS, GumPoses.BURPS, GumPoses.LEAPS = 0.36, 0.34, 0.72
GumPoses.SECONDS = { fall = 1.5, bite = 0.55, startle = 0.45, dash = 0.5, burst = 0.95, left = 1.7, gone = 0.7 }

GumPoses.ACTS = {
	-- Elle tombe du ciel en tournoyant, énorme, s'écrase comme une crêpe, puis se redresse d'un bond et se fait admirer, avant de
	-- reprendre sa taille
	fall = function(t: number)
		local drop = math.clamp(t / GumPoses.LANDS, 0, 1)
		if drop < 1 then
			return { hop = 30 * (1 - drop * drop), roll = (1 - drop) * math.pi * 2, squash = -0.2, scale = 1.7 }
		end
		local flat, bounce = swell(t, GumPoses.LANDS - 0.06, 0.52), swell(t, 0.46, 0.68)
		local show = swell(t, 0.62, 0.96)
		return {
			squash = 0.66 * flat - 0.28 * bounce - 0.12 * show,
			hop = 5 * bounce,
			roll = 0.2 * show * math.sin(t * 44),
			scale = 1.7 - 0.7 * ease(t, 0.84, 1),
		}
	end,
	-- Elle se penche, ouvre grand, claque des dents, puis avale : la bouchée fait une bosse
	bite = function(t: number)
		local lean, open = swell(t, 0, 0.7), swell(t, 0, 0.3)
		local shut, gulp = swell(t, 0.26, 0.5), swell(t, 0.55, 1)
		return {
			slide = 1.5 * lean,
			roll = -0.34 * lean,
			squash = 0.34 * shut - 0.24 * open - 0.12 * gulp,
			scale = 1 + 0.1 * gulp,
		}
	end,
	-- Le premier coup la fait bondir sur place, toute raide, les yeux ronds
	startle = function(t: number)
		local jump = swell(t, 0, 0.45)
		return {
			hop = 2.6 * jump,
			squash = -0.32 * jump + 0.22 * swell(t, 0.42, 0.62),
			slide = 0.12 * math.sin(t * 110) * (1 - t),
		}
	end,
	-- Elle détale à petits bonds, penchée en avant
	dash = function(t: number)
		local step = math.abs(math.sin(t * math.pi * 3))
		return { hop = 1.5 * step, roll = -0.38 * swell(t, -0.2, 1.1), squash = 0.16 - 0.3 * step }
	end,
	-- Toute coloriée, elle enfle par saccades, de plus en plus tendue, retient son souffle, puis ça éclate
	burst = function(t: number)
		local grow, tense = ease(t, 0.1, 0.8), ease(t, 0.25, 1)
		return {
			scale = 1 + 0.5 * grow + 0.1 * math.abs(math.sin(t * 16)) * (1 - tense),
			roll = 0.13 * tense * math.sin(t * 95),
			slide = 0.35 * tense * math.sin(t * 130),
			hop = 1.6 * grow,
			squash = 0.16 * math.sin(t * 24) * (1 - tense) - 0.1 * tense,
		}
	end,
	-- Elle prend une grande inspiration, rote en se tassant, s'essuie la bouche, puis s'envole d'un bond
	left = function(t: number)
		local breath, burp = swell(t, 0, 0.36), swell(t, GumPoses.BURPS, 0.66)
		local crouch = swell(t, 0.6, GumPoses.LEAPS + 0.04)
		local away = math.clamp((t - GumPoses.LEAPS) / (1 - GumPoses.LEAPS), 0, 1)
		return {
			squash = 0.3 * burp + 0.4 * crouch - 0.2 * breath - 0.3 * math.min(away * 4, 1),
			roll = 0.22 * breath - 0.3 * burp + 0.03 * burp * math.sin(t * 150),
			hop = 46 * away * away,
			scale = 1 + 0.12 * breath,
		}
	end,
	-- La page l'emporte : elle décolle en tournoyant
	gone = function(t: number)
		return { hop = 34 * t * t, roll = t * t * math.pi * 3, scale = 1 - 0.5 * t }
	end,
}

GumPoses.MOODS = {
	-- Elle trottine en se dandinant
	walk = function(t: number)
		local step = math.sin(t * 13)
		return { hop = 0.7 * math.abs(step), roll = 0.16 * step - 0.06, squash = 0.1 - 0.2 * math.abs(step) }
	end,
	-- Elle cherche des yeux, en se balançant
	wait = function(t: number)
		return { roll = 0.09 * math.sin(t * 2.4), squash = 0.04 * math.sin(t * 4.8) }
	end,
	-- Repue, elle respire du ventre, et un hoquet la secoue toutes les deux secondes
	digest = function(t: number)
		local hiccup = swell(t % 2.1, 1.7, 1.95)
		return { squash = 0.07 * math.sin(t * 3) - 0.22 * hiccup, hop = 0.8 * hiccup, roll = 0.05 * math.sin(t * 1.5) }
	end,
	-- On la colorie : elle se tasse et grelotte
	cower = function(t: number)
		return { squash = 0.14 + 0.03 * math.sin(t * 40), slide = 0.13 * math.sin(t * 55) }
	end,
	-- Presque pleine de couleur : elle panique, enfle, et ne tient plus en place
	panic = function(t: number)
		return {
			scale = 1.1 + 0.07 * math.sin(t * 22),
			roll = 0.2 * math.sin(t * 27),
			hop = 0.8 * math.abs(math.sin(t * 19)),
			slide = 0.2 * math.sin(t * 61),
		}
	end,
}

-- Cette méthode permet de connaître sa hauteur visible, en studs, selon son ventre (0 à 1) : à jeun un peu plus grande que
-- le joueur, repue près de deux fois plus grande qu'à son arrivée.
function GumPoses.height(belly: number): number
	return 8 + 5.5 * belly
end

-- Cette méthode permet de savoir si son trait est éteint à cet instant : elle clignote de plus en plus vite avant de partir.
-- `left` : secondes qui lui restent ; `warn` : depuis quand elle clignote.
function GumPoses.isBlinking(left: number, warn: number): boolean
	if left <= 0 or left > warn then
		return false
	end
	-- Phase accumulée : 1,5 battement par seconde au début, 5 à la fin
	local spent = warn - left
	return (1.5 * spent + 1.75 * spent * spent / warn) % 1 < 0.42
end

return table.freeze(GumPoses)
