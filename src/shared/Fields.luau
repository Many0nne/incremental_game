-- Les pages à farmer du monde : où elles sont, leur taille, ce qu'on y dessine et ce qu'elles rapportent. En ajouter une, c'est ajouter
-- une entrée à LIST ; la simulation (server/Page, server/Sim) n'en connaît aucune en particulier. Alignées sur les axes, sans se chevaucher.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Layout = require(Shared:WaitForChild("Layout"))

export type Field = {
	-- Son nom dans la sauvegarde : ne jamais le changer, ni en réutiliser un
	id: string,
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
	-- Seuls genres qu'on y trace (noms de Drawings.KINDS) ; absent : tous
	kinds: { string }?,
	-- Difficulté et gain, par rapport à la première page : couches à passer, et encre par couche
	work: number,
	gain: number,
	-- Un carnet : sa spirale est au nord. Absent : une simple feuille
	hasSpiral: boolean?,
}

-- Un joueur garde sa page jusqu'à cette distance de son bord : au ras de deux pages voisines, elle ne change pas à chaque pas
local HOLD = 4
-- On peint les dessins du bord en se tenant juste dehors : à cette distance, une page devient la sienne sans y poser le pied, si elle est
-- plus près d'au moins `CLOSER` studs que celle qu'on a quittée
local REACH, CLOSER = 7, 2

local Fields = {}

-- La première est celle où arrive un nouveau joueur, et celle des sauvegardes d'avant les pages multiples
Fields.LIST = {
	{
		id = "first",
		x = 0,
		z = 0,
		halfX = Layout.PAGE.halfX,
		halfZ = Layout.PAGE.halfZ,
		y = Layout.PAGE_Y,
		small = Balance.page.small,
		medium = Balance.page.medium,
		big = Layout.BIG,
		work = 1,
		gain = 1,
		hasSpiral = true,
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
-- bord, sinon celle où il entre, ou dont il est à portée de pinceau ; entre deux pages, la dernière quittée.
function Fields.current(list: { Field }, current: Field, x: number, z: number): Field
	if Fields.covers(current, x, z, HOLD) then
		return current
	end
	for _, field in list do
		if Fields.covers(field, x, z) then
			return field
		end
	end
	local best, bestDistance = current, Fields.distance(current, x, z) - CLOSER
	for _, field in list do
		local distance = Fields.distance(field, x, z)
		if field ~= current and distance <= REACH and distance < bestDistance then
			best, bestDistance = field, distance
		end
	end
	return best
end

return table.freeze(Fields)
