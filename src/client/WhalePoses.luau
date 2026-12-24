-- Comment bouge la baleine de The Deep End, selon son humeur (attribut `WhaleMood`, server/Sneeze) : son visage, son corps, ses joues, son mouchoir.
-- Calcul pur, testé hors Roblox ; WhaleView l'affiche.
local WhalePoses = {
	-- Elle garde sa tête d'éternuement tant de secondes, puis se mouche : quand elle sort son mouchoir, le range, et chaque coup de trompette
	SNEEZE = 1.5,
	TISSUE = { from = 2.2, to = 8.6, honks = { 3.2, 5, 6.8 }, lasts = 0.6 },
	-- L'annonce : trois inspirations, chacune plus forte, à ces parts de sa durée
	BREATHS = { 0, 0.32, 0.64 },
}

export type Pose = {
	-- Étirée en largeur et en hauteur, ses pieds au sol ; décalée à droite et en avant (studs), jamais en arrière : son corps bombé percerait l'image
	wide: number,
	tall: number,
	side: number,
	push: number,
	-- Taille de ses joues (1 : celles de l'image)
	cheeks: number,
}

-- Cette méthode permet de choisir l'image de son visage ; `sneezed` : secondes depuis son éternuement, nil si elle n'a pas éternué.
function WhalePoses.face(mood: string, sneezed: number?): string
	if sneezed and sneezed < WhalePoses.SNEEZE then
		return "tchoum"
	elseif mood == "puff" or mood == "warn" then
		return "gonfle"
	end
	return if mood == "squint" then "louche" else "repos"
end

-- Cette méthode permet de connaître le visage qui viendra ensuite : son image se tient prête, sans quoi elle clignoterait.
function WhalePoses.nextFace(face: string): string
	return if face == "repos"
		then "louche"
		elseif face == "louche" then "gonfle"
		elseif face == "gonfle" then "tchoum"
		else "repos"
end

-- Cette méthode permet de compter les inspirations déjà prises, `age` secondes après le début d'une annonce de `seconds` : 1 à 3.
function WhalePoses.breath(age: number, seconds: number): number
	local count = 1
	for index, from in WhalePoses.BREATHS do
		if age >= from * seconds then
			count = index
		end
	end
	return count
end

-- Cette méthode permet de savoir à quel point elle est gonflée d'air, de 0 à 1 : par à-coups, une inspiration après l'autre. Passé `seconds`, elle se retient.
function WhalePoses.air(age: number, seconds: number): number
	local count = WhalePoses.breath(age, seconds)
	local part = math.clamp((age - WhalePoses.BREATHS[count] * seconds) / 0.45, 0, 1)
	return (count - 1 + 1 - (1 - part) ^ 3) / #WhalePoses.BREATHS
end

-- Cette méthode permet de faire sursauter quelque chose un court instant toutes les `every` secondes : 0 au repos, jusqu'à 1.
local function twitch(clock: number, every: number, lasts: number): number
	local since = clock % every
	return if since < lasts then math.sin(since / lasts * math.pi) else 0
end

-- Cette méthode permet de connaître sa pose. `clock` : l'heure ; `warned` : secondes depuis le début de l'annonce, `seconds` sa durée ; `sneezed` : comme pour
-- `face` ; `calmed` : secondes depuis qu'elle se calme ; `full` : part des dessins qu'il lui faut (0 à 1).
function WhalePoses.pose(
	mood: string,
	clock: number,
	warned: number?,
	seconds: number,
	sneezed: number?,
	calmed: number?,
	full: number
): Pose
	-- Au repos, elle respire, à peine
	local pose = { wide = 1, tall = 1 + 0.005 * math.sin(clock * 1.2), side = 0, push = 0, cheeks = 1 }
	if sneezed and sneezed < WhalePoses.SNEEZE then
		-- Elle part en avant, tassée, puis se balance avant de s'arrêter
		local kick = math.min(sneezed / 0.07, 1)
		local fade = math.exp(-3.2 * sneezed)
		pose.tall = 1 - 0.15 * kick * fade * math.cos(sneezed * 11)
		pose.wide = 1 + 0.05 * kick * fade * math.cos(sneezed * 11)
		pose.push = 5 * kick * fade
	elseif mood == "warn" and warned then
		local air = WhalePoses.air(warned, seconds)
		pose.tall = 1 + 0.07 * air
		pose.wide = 1 - 0.012 * air
		pose.side = 0.45 * air * air * math.sin(warned * 41)
		pose.cheeks = 1 + 0.3 * air + 0.03 * air * math.sin(warned * 33)
	elseif mood == "puff" then
		-- Ses joues tremblent par petits accès, de plus en plus rapprochés
		local shiver = twitch(clock, 2.6 - 1.4 * math.clamp(full, 0, 1), 0.55)
		pose.cheeks = 1.02 + 0.07 * shiver + 0.035 * shiver * math.sin(clock * 45)
		pose.tall += 0.008 * shiver
	elseif mood == "squint" then
		-- Ça la chatouille : un petit frisson, de temps en temps
		pose.side = 0.3 * twitch(clock, 3.4, 0.4) * math.sin(clock * 40)
	elseif calmed then
		pose.tall -= 0.035 * WhalePoses.honk(calmed)
	end
	return pose
end

-- Cette méthode permet de savoir si elle souffle dans son mouchoir, de 0 à 1 ; `calmed` : secondes depuis qu'elle se calme.
function WhalePoses.honk(calmed: number): number
	for _, at in WhalePoses.TISSUE.honks do
		local t = (calmed - at) / WhalePoses.TISSUE.lasts
		if t > 0 and t < 1 then
			return math.sin(t * math.pi) * (0.8 + 0.2 * math.sin(calmed * 60))
		end
	end
	return 0
end

-- Cette méthode permet de connaître la taille de son mouchoir : 0, rangé ; il gonfle à chaque coup de trompette.
function WhalePoses.tissue(calmed: number): number
	local tissue = WhalePoses.TISSUE
	local open = math.clamp(math.min((calmed - tissue.from) / 0.25, (tissue.to - calmed) / 0.25), 0, 1)
	return open * (1 + 0.3 * WhalePoses.honk(calmed))
end

-- Cette méthode permet de placer une pupille dans son œil : elle regarde vers (`x`, `y`), donné depuis le milieu de l'œil, sans sortir d'un rond de rayon
-- `reach`. Un point tout proche ne la tire pas jusqu'au bord.
function WhalePoses.look(x: number, y: number, reach: number): (number, number)
	local away = math.sqrt(x * x + y * y)
	if away < 0.001 then
		return 0, 0
	end
	local pull = reach * math.min(away / 14, 1)
	return x / away * pull, y / away * pull
end

return table.freeze(WhalePoses)
