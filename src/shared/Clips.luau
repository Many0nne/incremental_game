-- Les trombones cachés (« paper clips ») et ce que Smudge en fait : places, délais et prix, rien que des données (docs/design/explorer.md). Les règles
-- sont dans server/Clips, l'affichage dans client/ClipView. Le client lit ce que publie le serveur par `Clips.read`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))

export type Spot = {
	-- Son nom dans la sauvegarde : ne jamais le changer, ni en réutiliser un
	id: string,
	x: number,
	z: number,
	-- Ce que Smudge en dit quand il la fait deviner : ce qui l'entoure, jamais la zone. Trois lignes de l'onglet au plus
	riddle: string,
	-- Déduits de Layout : sa zone, et la hauteur du sol
	zone: string,
	y: number,
	-- De combien de studs elle est au-dessus du sol : une étagère, qu'on atteint en rebondissant
	up: number?,
	-- L'étage du château qu'il faut avoir peint
	storey: number?,
}

local Clips = {
	-- Un trombone de plus se cache toutes les `every` secondes de jeu, tant qu'il y en a moins de `most` ; ensuite, au même rythme, le plus ancien change de
	-- coin : sinon, tous finissent là où le joueur ne va jamais. Une place vidée le reste `empty` secondes
	every = 120,
	most = 10,
	empty = 900,
	-- Jamais à moins de tant de studs du joueur : il ne le voit pas apparaître
	away = 60,
	-- On le prend en passant à tant de studs, pas depuis un sol plus haut ou plus bas de `step` studs
	take = 4,
	step = 6,
	-- Ceux qu'un nouveau joueur trouve en ville, et combien une zone en reçoit d'un coup en s'ouvrant
	first = { "busStop", "couch", "alleyBin", "kioskBack", "hoop" },
	welcome = 4,
	-- Chance qu'un monstre battu en laisse un
	loot = 0.04,
	-- Papier calque : son prix en trombones, et combien de dessins commencés par le joueur son gribouillis doit finir, selon sa rareté
	sheet = {
		price = 18,
		work = { crayon = 40, feutre = 50, aquarelle = 60, neon = 80 } :: { [string]: number },
	},
	-- Pièces d'un trombone caché, et d'une devinette rendue, selon la zone de la cachette : se balader ne doit pas appauvrir. Un nombre fixe, petit en ville
	-- pour ne pas bousculer les premiers achats : plus tard dans le jeu, peindre rapporte bien plus
	coins = { downtown = 60, docks = 200, fair = 500, hill = 1000, deep = 2000 } :: { [string]: number },
	SPOTS = {} :: { Spot },
	BY_ID = {} :: { [string]: Spot },
}

-- { id, x, z, devinette } : on y va à pied, on en revient, et la caméra du joueur la voit de deux côtés au moins (Clips.spec)
local PLACES: { { any } } = {
	-- La ville
	{ "busStop", 67, 66, "Behind the stop where no bus ever stops." },
	{ "couch", -123, 54, "Behind the couch that nobody wants to buy." },
	{ "alleyBin", -145, -8, "Behind the bin that stares at you." },
	{ "kioskBack", -125, 90, "Behind the back of the one who sells paper balls." },
	{ "artBack", 131, 100, "Behind the shop with all the brushes, by the tree." },
	{ "hoop", -103, -42, "Right under the hungriest basket in town." },
	{ "tower", 161, -72, "At the feet of the big tank full of rain." },
	{ "riverCorner", -145, -78, "Where the sidewalk ends and the water begins." },
	{ "cliffTrees", 243, 20, "Two trees hide a wall of rock. Look between." },
	{ "ladderFoot", 245, -34, "At the bottom of the cliff, past the ladder." },
	-- Les quais
	{ "jettyEnd", 9, -182, "Walk the planks until there are no more planks." },
	{ "fishing", -57, -166, "Next to the couch that goes fishing." },
	{ "crates", -125, -164, "Behind the tallest pile of wooden boxes." },
	{ "silo", -163, -164, "Behind Mamie's giant tin can." },
	{ "quayWest", -163, -112, "Past the old bus, where everything stops." },
	{ "quayEast", 59, -164, "Right where the red boat is parked." },
	-- La fête
	{ "overlook", 257, -44, "A dead tree, with the best view of the town." },
	{ "prizeBack", 263, 144, "A dead tree, right beside the prizes." },
	{ "standsSouth", 357, 136, "Behind the games where nobody wins." },
	{ "speakers", 403, 58, "Behind the loudest wall in the world." },
	{ "wheelBack", 433, 4, "Go around the wheel that never stops." },
	{ "fairNorth", 435, -54, "Past the big wheel, in the loneliest corner of all." },
	{ "palisade", 435, 112, "At the very end of the alley where ghosts live." },
	-- La colline
	{ "hillEdge", 247, -134, "By the fence, with a giant bone behind you." },
	{ "fossilBack", 421, -142, "Behind the shop of very, very old things." },
	{ "nestBack", 177, -152, "Behind the biggest nest you ever saw." },
	{ "ferns", 435, -214, "Under ferns taller than a house." },
	{ "bigRock", 435, -304, "Behind a rock too big to kick." },
	{ "skeleton", 331, -332, "Under the ribs of someone very, very dead." },
	{ "volcano", 185, -310, "Behind the mountain that smokes." },
	-- Le fond de la mer
	{ "wreckBack", -113, -204, "Deep down, past the shop that forgot how to float." },
	{ "reefEnd", -112, -329, "The far corner of a sea with no water." },
	{ "bathPlug", 24, -330, "Behind the plug somebody pulled." },
	{ "bigAnchor", 143, -206, "Behind an anchor that holds nothing." },
	{ "whaleCheek", 143, -238, "Next to a whale. Bring a tissue." },
}

-- Cette méthode permet d'ajouter une cachette ; la cité du ciel ajoute les siennes en s'ouvrant (shared/SkyFolk).
function Clips.add(id: string, x: number, z: number, riddle: string, up: number?, storey: number?)
	local spot: Spot = {
		id = id,
		x = x,
		z = z,
		riddle = riddle,
		zone = Layout.zoneAt(x, z) :: string,
		y = Layout.floorAt(x, z) + (up or 0),
		up = up,
		storey = storey,
	}
	table.insert(Clips.SPOTS, spot)
	Clips.BY_ID[id] = spot
end

for _, place in PLACES do
	Clips.add(place[1], place[2], place[3], place[4])
end

-- Cette méthode permet de lire la fiche d'un gribouillis, nil s'il n'existe pas. Chargée ici seulement : la cité ajoute ses cachettes (Sky.install) avant
-- que la liste des gribouillis ne se fasse.
local function character(id: string): any
	return require(Shared:WaitForChild("Characters")).BY_ID[id]
end

-- Cette méthode permet de connaître le nombre de dessins qu'un gribouillis doit finir pour se recopier sur le papier calque.
function Clips.workOf(id: string): number
	return Clips.sheet.work[character(id).rarity]
end

-- Cette méthode permet de lire chez le client ce que publie le serveur ; `get` renvoie un attribut du joueur. `count` : ses trombones ; `found` : trouvés
-- depuis toujours ; `spots` : les places garnies ; `sheets` : ses papiers calques ; `trace` : { id, count, target } de celui qui se recopie, ou nil.
function Clips.read(get: (name: string) -> any)
	local spots = {}
	for id in string.gmatch(get("ClipSpots") or "", "[^,]+") do
		spots[id] = Clips.BY_ID[id]
	end
	local id, count, target = string.match(get("Trace") or "", "^(%w+):(%d+):(%d+)$")
	return {
		count = get("Clips") or 0,
		found = get("ClipsFound") or 0,
		spots = spots,
		sheets = get("Sheets") or 0,
		trace = if id and character(id)
			then { id = id, count = tonumber(count) or 0, target = tonumber(target) or 1 }
			else nil,
	}
end

return table.freeze(Clips)
