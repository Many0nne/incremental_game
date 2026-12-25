-- Catalogue des dessins à peindre, ville, docks, fête, colline, fond de la mer et cité du ciel (Fields dit lesquels vont sur chaque page) : taille, effet, couleur de l'encre, images, et zones des grands dessins.
-- Les noms d'images sont ceux de assets/art/ (voir Art.luau).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local ArtBigs = require(Shared:WaitForChild("ArtBigs"))
local ArtMasks = require(Shared:WaitForChild("ArtMasks"))
local Balance = require(Shared:WaitForChild("Balance"))

-- Nom des grands dessins dans les consignes ; sans entrée ici, un nouveau s'appelle « the big drawing »
local BIG_NAMES = {
	dragon = "the big dragon",
	roirat = "the Rat King",
	gorille = "DJ Gorilla",
	tyranno = "the skating T. rex",
	leviathan = "the sea monster",
	dragonvolant = "the dizzy dragon",
}
-- Les mêmes en un mot ou deux, pour le grand mot qui salue leur page finie : plus long, il se coupe mal
local BIG_TITLES = {
	dragon = "DRAGON",
	roirat = "RAT KING",
	gorille = "DJ GORILLA",
	tyranno = "T. REX",
	leviathan = "LEVIATHAN",
	dragonvolant = "SKY DRAGON",
}
-- Zone de leur visage : un griffonnage ne s'y pose que si le joueur n'a rien d'autre à portée ; sans entrée ici, partout
local BIG_FACES = { dragon = 1, roirat = 2, gorille = 1, tyranno = 1, leviathan = 1, dragonvolant = 1 }

local Drawings = {
	-- Côté du carré de papier qu'occupe un dessin, en studs
	-- `doodle` : un petit dessin griffonné sur une vignette, par-dessus le grand dessin déjà peint
	CLASS_SIZE = { small = 14, medium = 20, doodle = 9 },
	-- Rayon où le pinceau touche un dessin, en part de ce côté : un dessin ne remplit pas tout son carré
	TOUCH_RATIO = 0.4,

	-- `effect` : ce que déclenche le dessin une fois fini ; `ink` : couleur des gouttes, numéro de ModelKit.PAINTS
	KINDS = {
		boombox = {
			class = "medium",
			effect = "beat",
			ink = 2,
			line = "page/boombox_trait",
			fill = "page/boombox_rempli",
		},
		rat = { class = "medium", ink = 1, line = "page/rat_trait", fill = "page/rat_rempli" },
		shark = { class = "medium", ink = 2, line = "page/requin_trait", fill = "page/requin_rempli" },
		truck = { class = "medium", ink = 3, line = "page/truck_trait", fill = "page/truck_rempli" },
		cat = { class = "medium", ink = 3, line = "page/chat_trait", fill = "page/chat_rempli" },
		spray = { class = "small", effect = "rain", ink = 3, line = "page/bombe_trait", fill = "page/bombe_rempli" },
		skull = { class = "small", ink = 1, line = "page/crane_trait", fill = "page/crane_rempli" },
		eye = { class = "small", ink = 2, line = "page/oeil_trait", fill = "page/oeil_rempli" },
		skate = { class = "small", ink = 1, line = "page/skate_trait", fill = "page/skate_rempli" },
		banana = { class = "small", ink = 3, line = "page/banane_trait", fill = "page/banane_rempli" },
		-- Les docks
		anchor = { class = "small", ink = 1, line = "page/ancre_trait", fill = "page/ancre_rempli" },
		bottle = { class = "small", ink = 2, line = "page/bouteille_trait", fill = "page/bouteille_rempli" },
		gull = { class = "small", ink = 3, line = "page/mouette_trait", fill = "page/mouette_rempli" },
		octopus = { class = "medium", ink = 1, line = "page/poulpe_trait", fill = "page/poulpe_rempli" },
		-- La fête hantée
		ghost = { class = "small", ink = 2, line = "page/fantome_trait", fill = "page/fantome_rempli" },
		popcorn = { class = "small", ink = 1, line = "page/popcorn_trait", fill = "page/popcorn_rempli" },
		ticket = { class = "small", ink = 3, line = "page/ticket_trait", fill = "page/ticket_rempli" },
		train = { class = "medium", ink = 2, line = "page/train_trait", fill = "page/train_rempli" },
		-- La colline
		egg = { class = "small", ink = 3, line = "page/oeuf_trait", fill = "page/oeuf_rempli" },
		bone = { class = "small", ink = 1, line = "page/os_trait", fill = "page/os_rempli" },
		flint = { class = "small", ink = 2, line = "page/silex_trait", fill = "page/silex_rempli" },
		ptero = { class = "medium", ink = 3, line = "page/ptero_trait", fill = "page/ptero_rempli" },
		mammoth = { class = "medium", ink = 2, line = "page/mammouth_trait", fill = "page/mammouth_rempli" },
		-- Le fond de la mer
		oyster = { class = "small", ink = 1, line = "page/huitre_trait", fill = "page/huitre_rempli" },
		jelly = { class = "small", ink = 2, line = "page/meduse_trait", fill = "page/meduse_rempli" },
		puffer = { class = "small", ink = 3, line = "page/diodon_trait", fill = "page/diodon_rempli" },
		diver = { class = "medium", ink = 3, line = "page/scaphandre_trait", fill = "page/scaphandre_rempli" },
		sub = { class = "medium", ink = 1, line = "page/sousmarin_trait", fill = "page/sousmarin_rempli" },
		-- La cité du ciel (shared/Sky). `delta` : le cerf-volant à peindre, à ne pas confondre avec le monstre `kite`
		saucer = { class = "small", ink = 1, line = "page/soucoupe_trait", fill = "page/soucoupe_rempli" },
		paperplane = { class = "small", ink = 2, line = "page/avionpapier_trait", fill = "page/avionpapier_rempli" },
		bird = { class = "small", ink = 2, line = "page/oiseau_trait", fill = "page/oiseau_rempli" },
		delta = { class = "medium", ink = 3, line = "page/cerfvolant_trait", fill = "page/cerfvolant_rempli" },
		balloon = { class = "medium", ink = 1, line = "page/montgolfiere_trait", fill = "page/montgolfiere_rempli" },
	},

	-- Grands dessins : leurs noms dans la sauvegarde (affiches du mur), dans l'ordre du mur, et le premier qu'on rencontre
	BIGS = {},
	FIRST_BIG = "dragon",
	-- Encombrement et nombre de zones, les mêmes pour tous : même travail, même récompense
	BIG_SIZE = { x = 62, z = 31 },
	BIG_ZONES = 10,
	-- [nom] = { name, face, line, fill, zones } : nom dans les consignes, zone du visage, images, et pour chaque zone son centre par rapport à celui du
	-- dessin, son rayon, sa taille, son encre, son image et les disques où elle se touche (`touch`). Tout vient du manifeste (ArtBigs) : rien à écrire pour un de plus
	BIG_ART = {},
}

-- Un disque au centre de sa boîte suffit à une zone ramassée. Une zone étalée derrière une autre (le trône du Roi Rat) ne
-- répondrait que là où on ne la voit pas : elle a des disques plus petits, là où elle est dessinée, jusqu'à en couvrir cette part
local TOUCH_SHARE, TOUCH_RADIUS, TOUCH_MOST = 0.85, 4, 5
-- Surface qu'atteint le plus petit pinceau autour d'un disque
local REACH = Balance.brushes[1].reach
-- Case d'ArtMasks (0 à 15) assez pleine pour dire qu'une zone y est dessinée
local SOLID = 8

-- Cette méthode permet de lister les cases dessinées d'une zone (relevé ArtMasks), en studs depuis le centre du grand dessin ;
-- renvoie aussi leur poids total. Vide si l'image n'est pas encore relevée : tools/art/masks.luau charge ce catalogue.
local function cellsOf(zone)
	local mask = ArtMasks[zone.image]
	local list, total = {}, 0
	local grid = if mask then math.round(math.sqrt(#mask.cells)) else 0
	for cell = 1, grid * grid do
		local weight = tonumber(string.sub(mask.cells, cell, cell), 16) :: number
		if weight > 0 then
			local x = zone.x + (((cell - 1) % grid + 0.5) / grid - 0.5) * zone.width
			local z = zone.z + (((cell - 1) // grid + 0.5) / grid - 0.5) * zone.depth
			table.insert(list, { x = x, z = z, weight = weight })
			total += weight
		end
	end
	return list, total
end

-- Cette méthode permet de mesurer ce qu'un disque atteint parmi des cases ; `take` les retire de la liste.
local function reached(cells, disk, take: boolean?): number
	local sum, limit = 0, (disk.radius + REACH) ^ 2
	for index = #cells, 1, -1 do
		local cell = cells[index]
		if (cell.x - disk.x) ^ 2 + (cell.z - disk.z) ^ 2 <= limit then
			sum += cell.weight
			if take then
				table.remove(cells, index)
			end
		end
	end
	return sum
end

-- Cette méthode permet de choisir les disques où une zone se touche, le principal d'abord : à chaque tour, celui qui rattrape
-- le plus de surface dessinée.
local function touchOf(zone)
	local whole = { x = zone.x, z = zone.z, radius = zone.radius }
	local cells, total = cellsOf(zone)
	if total == 0 then
		return { whole }
	elseif reached(cells, whole) >= total * TOUCH_SHARE then
		-- Son milieu peut tomber sur une voisine (entre les jambes du Roi Rat) : on le glisse sur son propre dessin
		local best, bestDistance = nil, math.huge
		for _, cell in cells do
			local distance = (cell.x - zone.x) ^ 2 + (cell.z - zone.z) ^ 2
			if cell.weight >= SOLID and distance < bestDistance then
				best, bestDistance = cell, distance
			end
		end
		local own = { x = best.x, z = best.z, radius = zone.radius }
		if reached(cells, own) >= total * TOUCH_SHARE then
			return { own }
		end
	end
	local touch, covered = {}, 0
	while covered < total * TOUCH_SHARE and #touch < TOUCH_MOST do
		local best, bestGain = nil, 0
		for _, center in cells do
			local disk = { x = center.x, z = center.z, radius = TOUCH_RADIUS }
			-- Son milieu doit lui appartenir : viser cette zone en peindrait une autre
			local gain = if center.weight >= SOLID then reached(cells, disk) else 0
			if gain > bestGain then
				best, bestGain = disk, gain
			end
		end
		if not best then
			break
		end
		table.insert(touch, best)
		covered += reached(cells, best, true)
	end
	return touch
end

-- Cette méthode permet de placer une zone d'après la boîte de son image, lorsque le catalogue se construit.
local function zoneOf(source)
	local size, box = Drawings.BIG_SIZE, Art.box(source.image)
	local width, depth = box.width * size.x, box.height * size.z
	local zone: any = {
		x = (box.x + box.width / 2 - 0.5) * size.x,
		z = (box.y + box.height / 2 - 0.5) * size.z,
		-- Une petite zone (la base de la queue du dragon) reste facile à toucher
		radius = math.max((width + depth) * 0.2, 4),
		width = width,
		depth = depth,
		ink = source.ink,
		image = source.image,
	}
	zone.touch = touchOf(zone)
	return zone
end

-- Cette méthode permet de décrire un grand dessin : ses mots, et ses images et ses zones.
local function describeBig(id: string, line: string, fill: string, zones)
	return {
		name = BIG_NAMES[id] or "the big drawing",
		title = BIG_TITLES[id] or "PAGE",
		face = BIG_FACES[id],
		line = line,
		fill = fill,
		zones = zones,
	}
end

for index, source in ArtBigs do
	local zones = {}
	for zone, entry in source.zones do
		zones[zone] = zoneOf(entry)
	end
	Drawings.BIGS[index] = source.id
	Drawings.BIG_ART[source.id] = describeBig(source.id, source.line, source.fill, zones)
end

-- Cette méthode permet de savoir quelle zone d'un grand dessin est dessinée en (x, z), en studs depuis son centre, lorsqu'un
-- pinceau s'y pose ; nil à côté du dessin.
function Drawings.zoneAt(id: string, x: number, z: number): number?
	local best, bestWeight = nil, SOLID - 1
	for index, zone in Drawings.BIG_ART[id].zones do
		local mask = ArtMasks[zone.image]
		local across, down = (x - zone.x) / zone.width + 0.5, (z - zone.z) / zone.depth + 0.5
		if mask and across >= 0 and across < 1 and down >= 0 and down < 1 then
			local grid = math.round(math.sqrt(#mask.cells))
			local cell = math.floor(down * grid) * grid + math.floor(across * grid) + 1
			local weight = tonumber(string.sub(mask.cells, cell, cell), 16) :: number
			if weight > bestWeight then
				best, bestWeight = index, weight
			end
		end
	end
	return best
end

-- Cette méthode permet de lister les dessins d'une taille, toujours dans le même ordre, lorsqu'un emplacement se dessine.
function Drawings.byClass(class: string): { string }
	local list = {}
	for kind, drawing in Drawings.KINDS do
		if drawing.class == class then
			table.insert(list, kind)
		end
	end
	table.sort(list)
	return list
end

return table.freeze(Drawings)
