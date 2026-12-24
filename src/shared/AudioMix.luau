-- Les sons du jeu et leur dosage : quel fichier, à quel niveau, et combien par seconde. Calcul pur, testé hors Roblox ; Audio les joue.
-- Sons du compte officiel Roblox ; musique : lui, ou APMOfficial, son catalogue sous licence (docs/design/sons.md : titres, mesures, raisons).
local AudioMix = {
	-- Volume général : 0 = muet, 1 = normal
	MASTER = 1,
	-- Un son étiré de trop sonne faux : les hauteurs demandées restent dans ces bornes
	LOWEST = 0.75,
	HIGHEST = 1.5,
	-- Sons fréquents : autant d'affilée, puis autant par seconde ; les suivants se taisent
	CROWD = 4,
	CROWD_PER_SECOND = 3,
}

-- `loud` : niveau du fichier (RMS de ses 0,1 s les plus fortes, d'après son onde) ; `level` : celui qu'on veut entendre. Le volume s'en déduit, donc
-- deux sons de même `level` paraissent aussi forts. `often` : peut revenir plusieurs fois par seconde ; `gap` : temps entre deux
AudioMix.SOUNDS = {
	-- Un dessin fini : une bulle ; fini par la troupe (x2) : on ramasse
	pop = { id = 17208204604, loud = 0.083, level = 0.022, gap = 0.12, often = true },
	double = { id = 17208319162, loud = 0.097, level = 0.028, gap = 0.18, often = true },
	-- Un dessin se lève, un gribouillis s'élance : un souffle
	rise = { id = 15675024286, loud = 0.172, level = 0.014, gap = 0.2, often = true },
	coin = { id = 127645268874265, loud = 0.083, level = 0.022, gap = 0.1, often = true },
	-- Peinture qui gicle : le plus discret, c'est lui qui gênait
	splash = { id = 103840356233584, loud = 0.448, level = 0.018, gap = 0.25, often = true },
	-- Bombe de peinture, taille-crayon ; coup de pinceau sur une boulette
	spray = { id = 17208402198, loud = 0.092, level = 0.014, gap = 0.12, often = true },
	swish = { id = 17208405682, loud = 0.045, level = 0.022, gap = 0.1 },
	bass = { id = 16480567638, loud = 0.262, level = 0.03, gap = 0.12, often = true },
	-- Un coup de la troupe sur un monstre : le même choc, presque un murmure, car il revient pendant tout le combat
	thump = { id = 16480567638, loud = 0.262, level = 0.012, gap = 0.4, often = true },
	-- Les moments rares
	cheer = { id = 15675043410, loud = 0.244, level = 0.036, gap = 0.4 },
	page = { id = 15675037413, loud = 0.087, level = 0.034, gap = 0.2 },
	buy = { id = 17208380755, loud = 0.108, level = 0.04, gap = 0.2 },
	-- L'encre versée est payée
	cash = { id = 99366249808641, loud = 0.244, level = 0.036, gap = 0.2 },
	deny = { id = 17208353912, loud = 0.131, level = 0.03, gap = 0.2 },
}

-- L'encre qui coule, en boucle tant qu'on verse ; `rise`, `fall` : secondes pour s'installer et se taire
AudioMix.POUR = { id = 75232856473344, loud = 0.189, level = 0.03, rise = 0.12, fall = 0.2 }

-- La musique, une ambiance par zone (MusicBox). `level` : niveau moyen voulu, sous celui de tous les sons ; `mean` : niveau moyen du fichier (RMS sur toute
-- sa durée). `fade` : secondes d'un fondu, `hush` : quand on la coupe ; `settle` : temps passé dans une zone avant d'en changer ; `rest` : silence entre deux
-- morceaux. `busy` : part du temps passée à peindre, sur les `habit` dernières secondes environ, qui appelle un morceau entraînant ; `ease` : secondes de
-- calme à entendre avant lui (MusicBox).
-- Changer un morceau : sa ligne dans TRACKS, avec son `mean` (remplaçants prêts : docs/design/sons.md)
AudioMix.MUSIC = {
	level = 0.007,
	fade = 2,
	hush = 0.4,
	settle = 2.5,
	rest = 20,
	habit = 30,
	busy = 0.35,
	ease = 60,
	TRACKS = {
		-- Lakefront Days (ukulélé) ; Roblox_UI_Loop_Calm_Music (marimba, glockenspiel)
		lakefront = { id = 9038622066, mean = 0.1049 },
		calm = { id = 15675069601, mean = 0.0629 },
		-- Lonely Cruiser (sifflement, ukulélé) ; Paris Accordion
		cruiser = { id = 1843278556, mean = 0.1787 },
		accordion = { id = 1835965718, mean = 0.115 },
		-- The Toy Maker ; Sneaky Schemes (cordes pincées)
		toymaker = { id = 9044773664, mean = 0.0665 },
		schemes = { id = 9045117617, mean = 0.1437 },
		-- Exploration (cordes pincées, clochettes) ; Calm Marimba
		exploration = { id = 9043326195, mean = 0.0845 },
		marimba = { id = 111140654260285, mean = 0.1330 },
		-- Les entraînants, électroniques. Painting With Pixels (piano électrique, orgue) ; Pocketful of Peanuts (chiptune, clochettes)
		pixels = { id = 1842912176, mean = 0.212 },
		peanuts = { id = 1837768536, mean = 0.1634 },
		-- Bossa Me (chiptune, piano électrique) ; On Or Around (synthés, guitare, shakers)
		bossa = { id = 1837768517, mean = 0.1802 },
		around = { id = 9042628782, mean = 0.1426 },
		-- Gnomes (chiptune, orgue) ; Halloween Funk (clochettes, boîte à rythmes)
		gnomes = { id = 1837768390, mean = 0.1715 },
		halloween = { id = 1841274055, mean = 0.2203 },
		-- Mongoose (synthés, glockenspiel) ; Jolly Adventure (chiptune)
		mongoose = { id = 1838784945, mean = 0.1514 },
		jolly = { id = 1837768333, mean = 0.1767 },
		-- Le fond de la mer. School Of Fish (synthé, sonar) ; Gliding Scene (orgue électronique)
		shoal = { id = 1847704115, mean = 0.1759 },
		gliding = { id = 1844553880, mean = 0.1439 },
		-- Byte Sized Bouncer (percussions 8 bits, synthés farceurs) ; Coin Bonus (chiptune)
		bouncer = { id = 9041961753, mean = 0.1121 },
		coins = { id = 1837768652, mean = 0.1409 },
	},
	-- Zones de Layout.ZONES -> leurs morceaux calmes et leurs entraînants, à tour de rôle
	ZONES = {
		downtown = { calm = { "lakefront", "calm" }, lively = { "pixels", "peanuts" } },
		docks = { calm = { "cruiser", "accordion" }, lively = { "bossa", "around" } },
		fair = { calm = { "toymaker", "schemes" }, lively = { "gnomes", "halloween" } },
		hill = { calm = { "exploration", "marimba" }, lively = { "mongoose", "jolly" } },
		deep = { calm = { "shoal", "gliding" }, lively = { "bouncer", "coins" } },
	},
}

-- Cette méthode permet de connaître le volume à donner au lecteur d'un son.
function AudioMix.volume(sound): number
	return sound.level / sound.loud
end

-- Cette méthode permet de préparer la mémoire des sons joués lorsque le client démarre.
function AudioMix.memory()
	return { playedAt = {}, crowd = 0, crowdAt = 0 }
end

-- Cette méthode permet de savoir si un son passe, et avec quelle force (0 à 1) ; nil s'il doit se taire. Plus les sons fréquents
-- s'enchaînent, plus ils baissent ; un moment rare passe toujours.
function AudioMix.admit(memory, name: string, now: number): number?
	local sound = AudioMix.SOUNDS[name]
	if not sound or now - (memory.playedAt[name] or -math.huge) < sound.gap then
		return nil
	end
	local gain = 1
	if sound.often then
		memory.crowd = math.max(memory.crowd - (now - memory.crowdAt) * AudioMix.CROWD_PER_SECOND, 0)
		memory.crowdAt = now
		if memory.crowd > AudioMix.CROWD - 1 then
			return nil
		end
		gain = 1 - 0.5 * memory.crowd / AudioMix.CROWD
		memory.crowd += 1
	end
	memory.playedAt[name] = now
	return gain
end

-- Cette méthode permet de borner la hauteur demandée pour un son.
function AudioMix.pitch(pitch: number?): number
	return math.clamp(pitch or 1, AudioMix.LOWEST, AudioMix.HIGHEST)
end

return table.freeze(AudioMix)
