-- Le geste de chaque gribouillis pendant son coup, joué dans le monde (MoveView) comme dans le carnet (MoveDemo). Mêmes champs qu'un
-- tic (Tics), plus `scale` ; `t` va de 0 à 1 pendant le geste. Calcul pur.
local Gestures = {}

-- Cette méthode permet de monter puis redescendre en douceur entre deux instants d'un geste.
local function swell(t: number, from: number, to: number): number
	return math.sin(math.clamp((t - from) / (to - from), 0, 1) * math.pi)
end

-- Cette méthode permet de monter vite, tenir, puis redescendre : 0, 1, puis 0.
local function hold(t: number): number
	return math.clamp(math.min(t / 0.15, (1 - t) / 0.2), 0, 1)
end

Gestures.swell, Gestures.hold = swell, hold

Gestures.MOVES = {
	-- Blot aspire, joues gonflées, puis crache
	blot = function(t: number)
		local breath, spit = swell(t, 0, 0.32), swell(t, 0.24, 0.8)
		return { squash = 0.34 * breath - 0.16 * spit, roll = 0.3 * breath - 0.42 * spit, slide = 0.7 * spit }
	end,
	-- Zippy s'étire et hurle dans son mégaphone, à trois reprises
	zippy = function(t: number)
		local shout = hold(t)
		local bark = math.abs(math.sin(t * math.pi * 3))
		return {
			squash = 0.25 * swell(t, 0, 0.2) - 0.24 * shout * bark,
			roll = (0.09 * math.sin(t * 70) - 0.16 * bark) * shout,
			hop = 0.9 * shout * bark,
		}
	end,
	-- Grumpf arme son poing, puis cogne
	grumpf = function(t: number)
		local wind, punch = swell(t, 0, 0.34), swell(t, 0.24, 0.9)
		return {
			roll = 0.45 * wind - 0.5 * punch,
			slide = 1.5 * punch - 0.8 * wind,
			squash = 0.16 * wind - 0.14 * punch,
			poke = 0.6 * punch,
		}
	end,
	-- Plume prend son élan, puis lance ses avions
	plume = function(t: number)
		local wind, throw = swell(t, 0, 0.6), swell(t, 0.52, 1)
		return { roll = 0.5 * wind - 0.75 * throw, hop = 1.6 * throw, squash = 0.14 * wind - 0.18 * throw }
	end,
	-- Mine se retaille la tête à toute vitesse, puis bondit, bras en l'air
	mine = function(t: number)
		local grind, up = swell(t, 0, 0.42), swell(t, 0.36, 1)
		return { roll = 0.2 * grind * math.sin(t * 120), squash = 0.3 * grind - 0.24 * up, hop = 1.7 * up }
	end,
	-- Krok recule la mâchoire, puis mord trois fois en avançant
	krok = function(t: number)
		local bite = math.abs(math.sin(t * math.pi * 3))
		return {
			slide = 1.5 * swell(t, 0.1, 1) - 0.5 * swell(t, 0, 0.2),
			squash = 0.34 * bite - 0.16,
			roll = 0.24 * swell(t, 0, 0.3) - 0.24 * bite,
			hop = 0.7 * (1 - bite) * hold(t),
		}
	end,
	-- Skwiz se retient, tassé, puis un énorme hoquet le décolle du sol
	skwiz = function(t: number)
		local shut, burst = swell(t, 0, 0.55), swell(t, 0.45, 1)
		return {
			squash = 0.44 * shut - 0.36 * burst,
			slide = 0.16 * shut * math.sin(t * 110),
			hop = 2.4 * burst,
			roll = -0.2 * burst,
		}
	end,
	-- Radin se secoue, puis encaisse trois pièces, une par une
	radin = function(t: number)
		local cash = 0
		for _, at in { 0.58, 0.78, 0.98 } do
			cash = math.max(cash, 1 - math.abs(t - at) / 0.09)
		end
		local shake = swell(t, 0, 0.5)
		return { slide = 0.4 * shake * math.sin(t * 90), squash = 0.3 * math.max(cash, 0) - 0.1, hop = 0.5 * shake }
	end,
	-- Boucan gonfle à chaque fausse note
	boucan = function(t: number)
		local note = math.abs(math.sin(t * math.pi * 3))
		return {
			squash = 0.14 - 0.36 * note,
			roll = 0.24 * math.sin(t * math.pi * 3) * hold(t),
			hop = 0.6 * note,
			poke = 0.5 * note,
		}
	end,
	-- Tako se dresse, bras grands ouverts, et se balance en artiste
	tako = function(t: number)
		local show = hold(t)
		return { squash = -0.18 * show + 0.2 * swell(t, 0, 0.18), roll = 0.22 * show * math.sin(t * math.pi * 3) }
	end,
	-- Buvard tire sur sa feuille, tassé, puis l'arrache d'un coup et la lance
	buvard = function(t: number)
		local pull, throw = swell(t, 0, 0.5), swell(t, 0.36, 1)
		return {
			roll = 0.35 * pull - 0.45 * throw,
			slide = 0.2 * pull * math.sin(t * 90),
			squash = 0.24 * pull - 0.2 * throw,
			hop = 1.2 * throw,
		}
	end,
	-- Piko se met en boule, puis tourne comme une toupie en lâchant ses piquants
	piko = function(t: number)
		local spin = math.clamp((t - 0.16) / 0.6, 0, 1)
		return {
			squash = 0.36 * swell(t, 0, 0.26) - 0.12 * swell(t, 0.7, 1),
			roll = spin * spin * (3 - 2 * spin) * math.pi * 2,
			hop = 1.8 * swell(t, 0.14, 0.84),
		}
	end,
	-- Volt grésille, puis se détend comme un ressort
	volt = function(t: number)
		local buzz = if t < 0.3 then t / 0.3 else math.max(1 - (t - 0.3) / 0.7, 0) * 0.5
		local jump = swell(t, 0.25, 1)
		return { slide = 0.4 * buzz * math.sin(t * 190), squash = 0.2 * buzz - 0.3 * jump, hop = 2.6 * jump }
	end,
	-- Mégalo inspire, puis rugit de toute sa taille ; il grandit à part (Fighters)
	megalo = function(t: number)
		local roar = swell(t, 0.25, 1) ^ 0.5
		return {
			squash = 0.24 * swell(t, 0, 0.28) - 0.2 * roar,
			roll = 0.3 * swell(t, 0, 0.3) - 0.2 * roar + 0.04 * roar * math.sin(t * 95),
			poke = 0.6 * roar,
		}
	end,
	-- Kado plonge dans son pot, puis tout en jaillit
	kado = function(t: number)
		local dig, burst = swell(t, 0, 0.5), swell(t, 0.42, 1)
		return { squash = 0.36 * dig - 0.22 * burst, roll = 0.22 * dig * math.sin(t * 60), hop = 1.4 * burst }
	end,
	-- Plouf saute haut, puis s'écrase à plat
	plouf = function(t: number)
		local jump, splat = swell(t, 0.05, 0.6), swell(t, 0.52, 1)
		return { hop = 2.8 * jump, squash = 0.54 * splat - 0.2 * jump, roll = -0.3 * jump }
	end,
	-- Méduz se charge en tremblant, mèches dressées, puis lâche tout
	meduz = function(t: number)
		local charge, zap = swell(t, 0, 0.6), swell(t, 0.5, 1)
		return { slide = 0.24 * charge * math.sin(t * 150), squash = -0.26 * charge, hop = 1.2 * zap, poke = 0.7 * zap }
	end,
	-- Splaf se penche sur sa planche et part d'un trait
	splaf = function(t: number)
		local ride = swell(t, 0.1, 1)
		return { slide = 2.2 * ride, roll = -0.4 * ride, hop = 0.8 * ride + 0.2 * ride * math.sin(t * 30) }
	end,
	-- Vrill s'arc-boute, puis perce : tout entier tendu vers l'avant, il vibre
	vrill = function(t: number)
		local wind, drill = swell(t, 0, 0.25), hold(math.clamp((t - 0.15) / 0.85, 0, 1))
		return {
			squash = 0.3 * wind - 0.2 * drill,
			roll = 0.35 * wind + 0.05 * drill * math.sin(t * 130),
			hop = 0.5 * drill + 0.12 * drill * math.sin(t * 95),
		}
	end,
	-- Ouate se gonfle d'eau, puis bêle à pleins poumons
	ouate = function(t: number)
		local fill, bleat = swell(t, 0, 0.45), swell(t, 0.35, 1)
		return {
			squash = -0.24 * fill + 0.26 * bleat,
			roll = 0.2 * fill - 0.24 * bleat + 0.05 * bleat * math.sin(t * 80),
			poke = 0.6 * bleat,
		}
	end,
	-- Bizou plante sa trompe cinq fois : tassé à chaque piqûre, étiré entre deux
	bizou = function(t: number)
		local sting = math.abs(math.cos(math.clamp((t - 0.17) / 0.8, 0, 1) * math.pi * 5))
		return { squash = (0.36 * sting - 0.18) * hold(t), roll = 0.08 * math.sin(t * 60) * hold(t) }
	end,
	-- Flash tremble sur sa ligne de départ, puis file, penché en avant
	flash = function(t: number)
		local shake, run = swell(t, 0, 0.3), swell(t, 0.15, 1)
		return {
			slide = 0.3 * shake * math.sin(t * 170),
			squash = 0.24 * shake - 0.16 * run,
			roll = -0.3 * run,
			hop = 0.5 * run * math.abs(math.sin(t * math.pi * 6)),
		}
	end,
} :: { [string]: (number) -> any }

return table.freeze(Gestures)
