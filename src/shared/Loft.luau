-- La cité vue de la ville (docs/design/ciel.md, partie 5) : un nuage au-dessus du parc, où entre la tige du haricot, et le château posé dessus, en petit.
-- Les lieux, eux, ne bougent pas : la vraie cité est bien plus au nord (shared/Sky), et l'on ne voit jamais les deux à la fois. Calcul pur, testé hors
-- Roblox : client/LoftView en tire ce qu'on voit.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Layout = require(Shared:WaitForChild("Layout"))
local Sky = require(Shared:WaitForChild("Sky"))

-- Une touffe : une image toujours parallèle à l'écran ; `size` : la place qu'elle prend, vue de n'importe où
export type Puff = {
	at: Vector3,
	size: Vector3,
	image: string,
	width: number,
	height: number,
	isFlipped: boolean,
	isInner: boolean,
}
export type Tier = { at: Vector3, size: Vector3 }

local Loft = {
	-- Haut de la tige finie, au-dessus du sol : dans le nuage
	TOP = 34,
	-- Le château : le milieu de son pied, le tour de sa façade en degrés (vers les ateliers), et sa taille. À droite de la tige vue des ateliers, il laisse voir
	-- le volcan et ne passe ni sous la barre d'encre ni sous les pièces, sur ordinateur comme sur petit téléphone (Loft.spec)
	CASTLE = { x = 145, y = 31, z = 20, turn = -50, wide = 26, deep = 19, tall = 23 },
	COUNT = 6,
	-- Les tours : { étage dont elles ont la couleur, de côté et en profondeur en parts de la façade, hauteur du fût } ; leur rayon, et la largeur de leur toit
	TOWERS = { { 1, -1, 1, 9.4 }, { 1, 1, 1, 9.4 }, { 4, -0.72, -0.8, 14.6 }, { 4, 0.72, -0.8, 14.6 } },
	RADIUS = 2,
	ROOF = 5.6,
	-- Hauteur du seuil de la porte : le bas du mur se noie dans les touffes, jamais la porte ni le visage
	SILL = 1.6,
	-- La caméra est dans le nuage à moins de tant de studs d'une de ses touffes : tout s'efface
	NEAR = 5,
}

-- Hauteur du premier étage, avec la porte et le visage, puis des autres ; et ce que perd chacun en largeur : d'en dessous, on les voit ainsi tous les six
local FIRST, NEXT, LESS = 6, 2.1, 0.11
-- Le bonnet : sa hauteur, sur le dernier étage
Loft.HAT = Loft.CASTLE.tall - FIRST - NEXT * (Loft.COUNT - 1)

-- Les touffes du nuage : { vers la tige, de côté (au nord), au-dessus du pied du château, largeur, image, retournée, au milieu des autres }. De tailles et de hauteurs inégales, les
-- grandes panses sous le château, les petites au bord. Deux touffes entourent le bout de la tige : d'où qu'on la regarde, il est dedans
local PUFFS: { any } = {
	{ -6, -5, -4, 36, "panse", false, true },
	{ 9, 4, -4, 38, "panse", true },
	{ 29, 1, -6, 31, "panse" },
	{ 2, 0, -7, 27, "panse", false, true },
	{ 43, 5, -4.2, 30, "touffe_b", true },
	{ 52.5, -1, -2.4, 20, "touffe_a" },
	{ 66.5, -4.5, 2.8, 16.5, "touffe_b" },
	{ 67.5, 3.5, 3.4, 15, "touffe_a", true },
	{ 11, -12, -4.8, 21, "touffe_b", true },
	{ -6, -15, -4.6, 24, "touffe_a" },
	{ -18, -5, -3, 19, "touffe_b" },
	{ -15, 12, -3, 23, "touffe_a", true },
	{ 9, 15, -3.4, 26, "touffe_b" },
	{ 35, -7, -6.8, 22, "touffe_a", true },
}
-- Le dessin s'arrête un peu avant le bord de son image
local DRAWN = 0.93

-- Cette méthode permet de situer un point du petit château ou de son nuage, donné depuis le milieu de son pied, façade vers +Z.
function Loft.frame(): CFrame
	local own = Loft.CASTLE
	return CFrame.new(own.x, own.y, own.z) * CFrame.Angles(0, math.rad(own.turn), 0)
end

-- Cette méthode permet de lister les touffes du nuage : de sous le château jusqu'à la tige.
function Loft.puffs(): { Puff }
	local own, bean = Loft.CASTLE, Sky.SITES.bean
	local foot = Vector3.new(own.x, own.y, own.z)
	local way = Vector3.new(bean.x - own.x, 0, bean.z - own.z).Unit
	local aside = Vector3.new(-way.Z, 0, way.X)
	local list = {}
	for _, puff in PUFFS do
		local image, width = `cite/nuage_{puff[5]}`, puff[4]
		local pixels = Art.size(image)
		local height = width * pixels.Y / pixels.X
		table.insert(list, {
			at = foot + way * puff[1] + aside * puff[2] + Vector3.new(0, puff[3], 0),
			size = Vector3.new(width, height, width) * DRAWN,
			image = image,
			width = width,
			height = height,
			isFlipped = puff[6] == true,
			-- Elle ne touche presque jamais le bord du nuage : on ne cerne que les autres
			isInner = puff[7] == true,
		})
	end
	return list
end

-- Cette méthode permet de donner la place et la taille d'un étage du petit château, depuis le milieu de son pied.
function Loft.tier(storey: number): Tier
	local own, part = Loft.CASTLE, 1 - LESS * (storey - 1)
	local tall = if storey == 1 then FIRST else NEXT
	local low = if storey == 1 then 0 else FIRST + NEXT * (storey - 2)
	return {
		at = Vector3.new(0, low + tall / 2, 0),
		size = Vector3.new(own.wide * part, tall, own.deep * part),
	}
end

-- Le plus loin qu'une caméra s'écarte de son joueur, et le plus haut qu'il soit au bord nord de la ville (la colline, le planeur)
local ZOOM, HILL = 62, 55

-- Cette méthode permet de savoir si une caméra est là-haut, dans la vraie cité ; sinon elle voit la ville, son nuage et son petit château. Elle est en ville
-- tant qu'un joueur de la ville peut l'avoir là : ni sa hauteur seule ni sa place seule ne le disent, au bord nord de la colline ou en planeur.
function Loft.isAloft(eye: Vector3): boolean
	local north = Layout.EDGE.minZ - eye.Z
	local above = math.max(eye.Y - HILL, 0)
	return north > 0 and north * north + above * above > ZOOM * ZOOM
end

-- Cette méthode permet de savoir si ce qui est en `at` est dans la cité alors que la caméra est en ville : on ne doit pas le voir.
function Loft.isGone(eye: Vector3, at: Vector3): boolean
	return Sky.covers(at.X, at.Z) and not Loft.isAloft(eye)
end

-- Cette méthode permet de savoir si une caméra touche le nuage, ou s'il passe entre elle et son joueur `body` ; `wasAway` : il est déjà effacé, et attend
-- qu'elle s'éloigne un peu plus.
function Loft.isInside(puffs: { Puff }, eye: Vector3, body: Vector3, wasAway: boolean): boolean
	local grow = Loft.NEAR + (if wasAway then 2 else 0)
	for _, puff in puffs do
		local half = puff.size / 2 + Vector3.one * grow
		-- Dans un monde étiré à la taille de la touffe, elle est ronde, de rayon 1
		local from = (eye - puff.at) / half
		local to = (body - puff.at) / half
		local way = to - from
		local long = way:Dot(way)
		local part = if long > 0 then math.clamp(-from:Dot(way) / long, 0, 1) else 0
		if (from + way * part).Magnitude < 1 then
			return true
		end
	end
	return false
end

return table.freeze(Loft)
