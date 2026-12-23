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
	-- Plume prend son élan, puis lance son avion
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
	-- Buvard se penche en arrière, se gonfle à chaque gorgée, puis hoquette
	buvard = function(t: number)
		local drink, burp = swell(t, 0, 0.85), swell(t, 0.82, 1)
		return {
			roll = -0.2 * drink,
			squash = 0.16 * drink + 0.12 * drink * math.sin(t * 40) - 0.24 * burp,
			hop = 0.8 * burp,
			-- Il gonfle comme une outre
			scale = 1 + 0.45 * drink,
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
} :: { [string]: (number) -> any }

return table.freeze(Gestures)
