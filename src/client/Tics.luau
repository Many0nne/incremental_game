-- Les tics des gribouillis (champ `tic` de Characters), joués dans le monde (TroopView) comme à l'écran (FlatSticker).
-- Un tic déforme l'autocollant, en studs et en radians : `slide` (à droite), `hop`, `roll` (penche dans son plan), `squash`
-- (tasse), `poke` (vers la caméra). `t` va de 0 à 1 pendant le tic.
local Tics = {}

-- Cette méthode permet de monter puis redescendre en douceur entre deux instants d'un tic : 0, 1, puis 0.
local function swell(t: number, from: number, to: number): number
	return math.sin(math.clamp((t - from) / (to - from), 0, 1) * math.pi)
end

Tics.MOVES = {
	-- Blot se baisse et lèche la peinture à grands coups de langue
	lick = function(t: number)
		local dip = math.sin(math.clamp(t * 1.15, 0, 1) * math.pi)
		return { slide = 0.5 * dip, roll = -0.5 * dip, squash = 0.2 * dip + 0.07 * dip * math.sin(t * 34) }
	end,
	-- Zippy court en rond (le déplacement est fait par `Tics.orbit`)
	circle = function(t: number)
		return { hop = math.abs(math.sin(t * 40)) * 0.6, roll = math.sin(t * 40) * 0.14 }
	end,
	-- Grumpf boxe le vide : gauche, droite, gauche, puis un grand coup
	box = function(t: number)
		local jab = math.sin(t * math.pi * 7)
		local fade = math.sin(t * math.pi)
		return {
			slide = jab * 0.7 * fade,
			roll = -jab * 0.26 * fade,
			squash = -0.12 * math.abs(jab) * fade,
			poke = math.max(jab, 0) * 0.6,
		}
	end,
	-- Plume trébuche, reste le nez par terre, puis se relève d'un bond
	trip = function(t: number)
		if t < 0.2 then
			local fall = t / 0.2
			return { roll = -1.45 * fall * fall, slide = 0.8 * fall }
		elseif t < 0.72 then
			return { roll = -1.45 + 0.05 * math.sin(t * 60), slide = 0.8 }
		end
		local up = (t - 0.72) / 0.28
		return { roll = -1.45 * (1 - up), slide = 0.8 * (1 - up), hop = math.sin(up * math.pi) * 1.8 }
	end,
	-- Mine se retaille la tête : elle tremble de plus en plus vite, tassée, puis se redresse toute neuve
	sharpen = function(t: number)
		local grind = swell(t, 0, 0.75)
		local up = swell(t, 0.75, 1)
		return { roll = 0.11 * grind * math.sin(t * t * 90), squash = 0.22 * grind - 0.16 * up, hop = 0.9 * up }
	end,
	-- Krok claque des dents : trois bouchées en avançant
	snap = function(t: number)
		local bite = math.abs(math.sin(t * math.pi * 3))
		return { slide = 0.9 * swell(t, 0, 1), squash = 0.26 * bite - 0.1, roll = -0.16 * bite, poke = 0.3 * bite }
	end,
	-- Skwiz hoquette : tassé, puis étiré d'un coup, deux fois
	hiccup = function(t: number)
		local beat = (t * 2) % 1
		local jolt = swell(beat, 0.5, 0.8)
		return { squash = 0.2 * swell(beat, 0, 0.55) - 0.3 * jolt, hop = 1.1 * jolt }
	end,
	-- Radin se secoue pour entendre ses pièces, puis tend l'oreille
	rattle = function(t: number)
		local shake = swell(t, 0, 0.65)
		return { slide = 0.35 * shake * math.sin(t * 75), hop = 0.3 * shake, roll = 0.3 * swell(t, 0.62, 1) }
	end,
	-- Boucan chante en se balançant, et gonfle à chaque note
	sing = function(t: number)
		local fade = swell(t, 0, 1) ^ 0.4
		return {
			roll = 0.2 * fade * math.sin(t * math.pi * 4),
			hop = 0.5 * fade * math.abs(math.sin(t * math.pi * 4)),
			squash = -0.12 * fade * math.abs(math.sin(t * math.pi * 8)),
		}
	end,
	-- Tako juge : tête penchée d'un côté, longuement de l'autre, puis il se redresse, vexé
	judge = function(t: number)
		return {
			roll = 0.3 * swell(t, 0, 0.35) - 0.36 * swell(t, 0.3, 0.9),
			poke = 0.4 * swell(t, 0.3, 0.9),
			squash = -0.12 * swell(t, 0.85, 1),
		}
	end,
	-- Buvard se cache derrière sa feuille, jette un œil, se recache
	hide = function(t: number)
		local down = math.clamp(math.min(t / 0.12, (1 - t) / 0.12), 0, 1)
		return { squash = 0.5 * down - 0.22 * swell(t, 0.4, 0.62), slide = 0.07 * down * math.sin(t * 70) }
	end,
	-- Piko tend les bras, attend, puis s'affaisse : personne n'est venu
	hug = function(t: number)
		return {
			poke = 0.7 * swell(t, 0, 0.7),
			squash = -0.12 * swell(t, 0, 0.6) + 0.2 * swell(t, 0.62, 1),
			roll = 0.07 * swell(t, 0, 0.7) * math.sin(t * 40),
		}
	end,
	-- Volt fait sauter la lumière : il grésille, puis un grand bond
	zap = function(t: number)
		local buzz = if t < 0.6 then t / 0.6 else 0
		local jump = swell(t, 0.6, 1)
		return { slide = 0.22 * buzz * math.sin(t * 190), squash = 0.12 * buzz - 0.22 * jump, hop = 2.2 * jump }
	end,
	-- Mégalo inspire, puis rugit de toute sa petite taille
	roar = function(t: number)
		local roar = swell(t, 0.3, 1) ^ 0.5
		return {
			squash = 0.18 * swell(t, 0, 0.32) - 0.24 * roar,
			roll = 0.05 * roar * math.sin(t * 95),
			poke = 0.9 * roar,
		}
	end,
	-- Kado plonge dans son pot, fouille à droite et à gauche, puis tout retombe
	rummage = function(t: number)
		local dig = swell(t, 0, 0.8)
		return {
			squash = 0.24 * dig - 0.14 * swell(t, 0.8, 1),
			roll = 0.2 * dig * math.sin(t * 42),
			slide = 0.25 * dig * math.sin(t * 21),
		}
	end,
	-- Plouf saute, s'aplatit de tout son long, puis se regonfle
	flop = function(t: number)
		return { hop = 1.9 * swell(t, 0, 0.4), squash = 0.5 * swell(t, 0.36, 0.95) - 0.12 * swell(t, 0, 0.36) }
	end,
	-- Méduz se charge : elle grésille de plus en plus fort, et ses mèches se dressent
	buzz = function(t: number)
		local charge = swell(t, 0, 1)
		return { slide = 0.12 * charge * math.sin(t * 150), squash = -0.2 * charge, hop = 0.4 * charge }
	end,
	-- Splaf prend une toute petite vague, bras écartés
	surf = function(t: number)
		local ride = swell(t, 0, 1)
		return {
			slide = 0.8 * ride * math.sin(t * math.pi * 2),
			roll = -0.28 * ride * math.cos(t * math.pi * 2),
			hop = 0.5 * ride,
		}
	end,
	-- Vrill a le tournis : il tangue comme une toupie qui va tomber, se rattrape
	dizzy = function(t: number)
		local spin = swell(t, 0, 0.9)
		return {
			roll = 0.34 * spin * math.sin(t * math.pi * 5),
			slide = 0.5 * spin * math.cos(t * math.pi * 5),
			squash = 0.12 * swell(t, 0.84, 1),
		}
	end,
	-- Ouate s'essore : elle se tord d'un côté, de l'autre, puis s'ébroue
	wring = function(t: number)
		local twist, shake = swell(t, 0, 0.7), swell(t, 0.66, 1)
		return {
			squash = 0.2 * twist * math.abs(math.sin(t * math.pi * 3)),
			roll = 0.16 * twist * math.sin(t * math.pi * 3),
			slide = 0.22 * shake * math.sin(t * 80),
		}
	end,
	-- Bizou envoie un baiser du bout de la trompe : il prend son élan, se penche, puis volette, fier de lui
	kiss = function(t: number)
		local lean = swell(t, 0.2, 0.62)
		return {
			roll = 0.16 * swell(t, 0, 0.26) - 0.34 * lean,
			poke = 0.6 * lean,
			hop = 0.6 * swell(t, 0.58, 1) + 0.1 * math.sin(t * 60) * swell(t, 0, 1),
		}
	end,
	-- Flash est à vos marques : il tremble de plus en plus fort, bondit… et ses lacets le retiennent
	ready = function(t: number)
		local shake = if t < 0.62 then t / 0.62 else 0
		local trip = swell(t, 0.62, 1)
		return { slide = 0.18 * shake * math.sin(t * 170) + 0.7 * trip, squash = 0.14 * shake, roll = -0.5 * trip }
	end,
}

-- Cette méthode permet de courir en rond pendant un tic "circle" ; renvoie le décalage au sol (studs) et le sens du regard.
function Tics.orbit(t: number): (number, number, number)
	local angle = t * math.pi * 6
	local radius = 2.6 * math.sin(math.clamp(t * 1.4, 0, 1) * math.pi) ^ 0.5
	return math.cos(angle) * radius, math.sin(angle) * radius, if math.cos(angle + math.pi / 2) > 0 then 1 else -1
end

return table.freeze(Tics)
