-- Les pages à farmer du monde : où elles sont, leur taille, ce qu'on y dessine et ce qu'elles rapportent. En ajouter une, c'est ajouter
-- une entrée à LIST ; la simulation (server/Page, server/Sim) n'en connaît aucune en particulier. Alignées sur les axes, sans se chevaucher.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Layout = require(Shared:WaitForChild("Layout"))

export type Field = {
	-- Son nom dans la sauvegarde : ne jamais le changer, ni en réutiliser un
	id: string,
	-- Sa zone (shared/Zones) ; absente : ouverte à tous
	zone: string?,
	-- Centre, demi-dimensions, et hauteur du dessus de la feuille
	x: number,
	z: number,
	halfX: number,
	halfZ: number,
	y: number,
	-- Dessins posés en vrac : petits et moyens
	small: number,
	medium: number,
	-- Place du grand dessin par rapport au centre ; sans lui, la page ne se tourne pas et ses dessins reviennent sans fin
	big: { x: number, z: number }?,
	-- Seuls grands dessins qu'on y trouve (noms de Drawings.BIGS) ; absent : tous. `star` : celui de cette page, qui y revient presque toujours
	-- (Page.pickBig) ; les autres n'y passent qu'à l'occasion
	bigs: { string }?,
	star: string?,
	-- Seuls genres qu'on y trace (noms de Drawings.KINDS) ; absent : tous. Ceux du lieu dominent, deux ou trois de la ville apportent les effets
	-- et l'équilibre des trois couleurs
	kinds: { string }?,
	-- Difficulté et gain, par rapport à la première page : couches à passer, et encre par couche
	work: number,
	gain: number,
	-- Pièces en plus pour le grand dessin fini : une zone plus haute paie mieux sans remplir les pots plus vite (docs/design/equilibrage.md)
	prize: number?,
	-- Un carnet : sa spirale est au nord. Absent : une simple feuille
	hasSpiral: boolean?,
}

-- Un joueur garde sa page jusqu'à cette distance de son bord : au ras de deux pages voisines, elle ne change pas à chaque pas
local HOLD = 4
-- On peint les dessins du bord en se tenant juste dehors : à cette distance, une page devient la sienne sans y poser le pied, si elle est
-- plus près d'au moins `CLOSER` studs que celle qu'on a quittée
local REACH, CLOSER = 7, 2
-- Une page perchée à plus de tant de studs au-dessus des pieds du joueur est hors d'atteinte : du pied d'un mur, on n'en peint pas le bord
local STEP_UP = 5

-- Les grands dessins de la ville et de la fête : le tyrannosaure ne quitte pas sa colline
local TOWN_BIGS = { "dragon", "roirat", "gorille" }

-- Les dessins de la fête, puis ceux de la colline et du fond de la mer, avec leurs trois invités de la ville
local FAIR = { "ghost", "popcorn", "ticket", "train", "rat", "boombox", "spray" }
local HILL = { "egg", "bone", "flint", "ptero", "mammoth", "rat", "boombox", "spray" }
local DEEP = { "oyster", "jelly", "puffer", "diver", "sub", "shark", "boombox", "spray" }

local Fields = {}

-- La première est celle où arrive un nouveau joueur, et celle des sauvegardes d'avant les pages multiples
Fields.LIST = {
	{
		id = "first",
		zone = "downtown",
		x = 0,
		z = 0,
		halfX = Layout.PAGE.halfX,
		halfZ = Layout.PAGE.halfZ,
		y = Layout.PAGE_Y,
		small = Balance.page.small,
		medium = Balance.page.medium,
		big = Layout.BIG,
		bigs = TOWN_BIGS,
		kinds = { "banana", "boombox", "cat", "eye", "rat", "shark", "skate", "skull", "spray", "truck" },
		work = 1,
		gain = 1,
		hasSpiral = true,
	},
	-- Une ruelle, tout près de la page : on n'y fait que des petits dessins, vite
	{
		id = "alley",
		zone = "downtown",
		x = -118,
		z = 10,
		halfX = 24,
		halfZ = 18,
		y = 0.4,
		small = 6,
		medium = 0,
		kinds = { "banana", "eye", "skate", "skull" },
		work = 0.8,
		gain = 1.4,
	},
	{
		id = "skatepark",
		zone = "downtown",
		x = 135,
		z = -10,
		halfX = 42,
		halfZ = 30,
		y = 0.4,
		small = 9,
		medium = 3,
		kinds = { "skate", "skull", "eye", "spray", "boombox", "rat", "truck" },
		work = 1.1,
		gain = 0.9,
	},
	-- Un long couloir au bord de l'eau
	{
		id = "quay",
		zone = "docks",
		x = -20,
		z = -132,
		halfX = 80,
		halfZ = 22,
		y = 0.9,
		small = 11,
		medium = 6,
		kinds = { "anchor", "bottle", "gull", "octopus", "shark", "boombox", "spray" },
		work = 1.5,
		gain = 1.2,
	},
	-- Sur le toit des conteneurs : de gros dessins
	{
		id = "deck",
		zone = "docks",
		x = 110,
		z = -140,
		halfX = 36,
		halfZ = 30,
		y = 12,
		small = 4,
		medium = 5,
		kinds = { "anchor", "bottle", "gull", "octopus", "truck", "boombox", "spray" },
		work = 1.7,
		gain = 1.25,
	},
	-- Sous le chapiteau, carrée
	{
		id = "bigtop",
		zone = "fair",
		x = 320,
		z = 0,
		halfX = 50,
		halfZ = 50,
		y = 16.4,
		small = 11,
		medium = 5,
		big = { x = 0, z = -12 },
		bigs = TOWN_BIGS,
		kinds = FAIR,
		work = 2.2,
		gain = 1.1,
		prize = 2000,
	},
	-- Un couloir entre les stands
	{
		id = "ghosts",
		zone = "fair",
		x = 340,
		z = 95,
		halfX = 65,
		halfZ = 20,
		y = 16.4,
		small = 9,
		medium = 4,
		kinds = FAIR,
		work = 2.2,
		gain = 1.2,
	},
	-- La plus grande de toutes
	{
		id = "hill",
		zone = "hill",
		x = 330,
		z = -235,
		halfX = 90,
		halfZ = 70,
		y = 36.4,
		small = 24,
		medium = 13,
		big = { x = 0, z = -26 },
		bigs = { "tyranno", "dragon", "roirat", "gorille" },
		star = "tyranno",
		kinds = HILL,
		work = 3.2,
		gain = 1.3,
		prize = 10000,
	},
	-- Perchée, avec vue sur toute la ville
	{
		id = "nest",
		zone = "hill",
		x = 205,
		z = -190,
		halfX = 28,
		halfZ = 22,
		y = 44,
		small = 5,
		medium = 2,
		kinds = HILL,
		work = 3.2,
		gain = 1.25,
	},
	-- Au fond de la mer vidée
	{
		id = "reef",
		zone = "deep",
		x = -58,
		z = -282,
		halfX = 56,
		halfZ = 40,
		y = -11.6,
		small = 12,
		medium = 6,
		-- Tout au nord : plus bas, les dessins posés n'auraient pas la place de s'écarter
		big = { x = 0, z = -22 },
		bigs = { "leviathan", "dragon", "roirat", "gorille" },
		star = "leviathan",
		kinds = DEEP,
		work = 4,
		gain = 1.05,
		prize = 6000,
	},
	-- Sur la langue de la baleine : on la chatouille en y peignant (Balance.sneeze)
	{
		id = "tongue",
		zone = "deep",
		x = 92,
		z = -272,
		halfX = 40,
		halfZ = 26,
		y = -11.6,
		small = 9,
		medium = 4,
		-- Ceux du récif, sans la boombox : sur une page si ramassée, une troupe forte y passait 42 % du temps en fête, pour 38 permis (tests/lib/Combo).
		-- Ici, la fête, c'est l'éternuement
		kinds = { "oyster", "jelly", "puffer", "diver", "sub", "shark", "spray" },
		work = 4,
		gain = 0.8,
	},
} :: { Field }
Layout.setSheets(Fields.LIST)

-- Cette méthode permet de retrouver une page par son nom ; nil si elle n'existe pas.
function Fields.find(id: string): Field?
	for _, field in Fields.LIST do
		if field.id == id then
			return field
		end
	end
	return nil
end

-- Cette méthode permet de savoir si un point est sur une page, à une marge près.
function Fields.covers(field: Field, x: number, z: number, margin: number?): boolean
	local extra = margin or 0
	return math.abs(x - field.x) <= field.halfX + extra and math.abs(z - field.z) <= field.halfZ + extra
end

-- Cette méthode permet de mesurer la distance d'un point au bord d'une page : 0 dessus.
function Fields.distance(field: Field, x: number, z: number): number
	local dx = math.max(math.abs(x - field.x) - field.halfX, 0)
	local dz = math.max(math.abs(z - field.z) - field.halfZ, 0)
	return math.sqrt(dx * dx + dz * dz)
end

-- Cette méthode permet de savoir si un point est sur l'une des pages, à une marge près : celles du jeu, ou `list`.
function Fields.onAny(x: number, z: number, margin: number?, list: { Field }?): boolean
	for _, field in list or Fields.LIST do
		if Fields.covers(field, x, z, margin) then
			return true
		end
	end
	return false
end

-- Cette méthode permet de connaître la page courante d'un joueur en (x, z) : la sienne (`current`) tant qu'il est dessus ou tout au
-- bord, sinon celle où il entre, ou dont il est à portée de pinceau ; entre deux pages, la dernière quittée. `feet` : hauteur de ses pieds ;
-- `canUse` : dit si une page lui est ouverte. Celles qu'il n'atteint pas, ou pas encore, ne deviennent jamais la sienne.
function Fields.current(
	list: { Field },
	current: Field,
	x: number,
	z: number,
	feet: number?,
	canUse: ((Field) -> boolean)?
): Field
	-- Cette méthode permet de savoir si une page est à sa hauteur et ouverte pour lui.
	local function isFree(field: Field): boolean
		return Fields.isInReach(field, feet) and (canUse == nil or canUse(field))
	end
	if Fields.covers(current, x, z, HOLD) and isFree(current) then
		return current
	end
	for _, field in list do
		if Fields.covers(field, x, z) and isFree(field) then
			return field
		end
	end
	local best, bestDistance = current, Fields.distance(current, x, z) - CLOSER
	if not isFree(current) then
		bestDistance = math.huge
	end
	for _, field in list do
		local distance = Fields.distance(field, x, z)
		if field ~= current and distance <= REACH and distance < bestDistance and isFree(field) then
			best, bestDistance = field, distance
		end
	end
	return best
end

-- Cette méthode permet de savoir si un joueur dont les pieds sont à la hauteur `feet` peut toucher une page : elle n'est pas perchée
-- au-dessus de lui. Hauteur inconnue : oui.
function Fields.isInReach(field: Field, feet: number?): boolean
	return feet == nil or feet >= field.y - STEP_UP
end

return table.freeze(Fields)
