-- La cité vue de la ville (docs/design/ciel.md, partie 5) : un nuage au-dessus du parc, où entre la tige du haricot, et le château posé dessus, en petit.
-- Les lieux, eux, ne bougent pas : la vraie cité est bien plus au nord (shared/Sky), et l'on ne voit jamais les deux à la fois. Calcul pur, testé hors
-- Roblox : client/LoftView en tire ce qu'on voit.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sky = require(Shared:WaitForChild("Sky"))

export type Puff = { at: Vector3, size: Vector3 }
export type Tier = { at: Vector3, size: Vector3 }

local Loft = {
	-- Haut de la tige finie, au-dessus du sol : dans le nuage
	TOP = 30,
	-- Le château : le milieu de son pied, le tour de sa façade en degrés (vers les ateliers), et sa taille. À droite de la tige vue des ateliers, il laisse voir
	-- le volcan et ne passe ni sous la barre d'encre ni sous les pièces, sur ordinateur comme sur petit téléphone (Loft.spec)
	CASTLE = { x = 145, y = 31, z = 20, turn = -45, wide = 26, deep = 19, tall = 22 },
	COUNT = 6,
	-- Les tours : { étage dont elles ont la couleur, de côté et en profondeur en parts de la façade, hauteur du fût } ; leur rayon, et la largeur de leur toit
	TOWERS = { { 1, -1, 1, 9.4 }, { 1, 1, 1, 9.4 }, { 4, -0.72, -0.8, 14.6 }, { 4, 0.72, -0.8, 14.6 } },
	RADIUS = 2,
	ROOF = 5.6,
	-- La caméra est dans le nuage à moins de tant de studs d'une de ses boules : tout s'efface
	NEAR = 5,
}

-- Hauteur du premier étage, avec la porte et le visage, puis des autres ; et ce que perd chacun en largeur : d'en dessous, on les voit ainsi tous les six
local FIRST, NEXT, LESS = 5, 2.5, 0.11
-- Le bonnet : sa hauteur, sur le dernier étage
Loft.HAT = Loft.CASTLE.tall - FIRST - NEXT * (Loft.COUNT - 1)

-- Les boules du nuage : { vers la tige, de côté, au-dessus du pied du château, largeurs, hauteur }. De tailles et de hauteurs inégales : alignées, on verrait des ronds.
-- Le bout de la tige est plus bas que la façade : des ateliers, il est devant elle
local BALLS = {
	{ 0, 0, -4.6, 34, 29, 11 },
	{ 12, 8, -2.8, 18, 17, 9 },
	{ 13, -8, -3.4, 19, 16, 10 },
	{ -12, 10, -3.2, 18, 16, 10 },
	{ -15, -3, -3, 16, 19, 9 },
	{ -6, -13, -2.6, 20, 14, 9 },
	{ 3, 14, -3.6, 19, 13, 8 },
	{ -2, -3, -7.2, 22, 20, 8 },
	{ -19, 5, -2.6, 9, 9, 6 },
	{ 9, -14, -2.2, 10, 9, 6 },
	{ 19, 11, -2.4, 10, 9, 7 },
	{ 24, 2, -4.4, 22, 19, 11 },
	{ 31, -7, -3.6, 17, 15, 10 },
	{ 36, 6, -3, 19, 16, 11 },
	{ 44, -3, -4.4, 20, 18, 11 },
	{ 32, 1, -7.4, 17, 15, 7 },
	{ 29, 9, -2, 10, 9, 7 },
	{ 53, 6, -2.8, 17, 16, 11 },
	{ 56, -6, -3.8, 18, 15, 10 },
	{ 65, 1, -2.2, 19, 17, 12 },
	{ 72, -4, -4.4, 13, 13, 8 },
	{ 70, 7, -3.4, 11, 10, 8 },
	{ 59, 1, -7.2, 16, 14, 7 },
	{ 74, 3, -1.6, 8, 8, 6 },
}

-- Cette méthode permet de situer un point du petit château ou de son nuage, donné depuis le milieu de son pied, façade vers +Z.
function Loft.frame(): CFrame
	local own = Loft.CASTLE
	return CFrame.new(own.x, own.y, own.z) * CFrame.Angles(0, math.rad(own.turn), 0)
end

-- Cette méthode permet de lister les boules du nuage : de sous le château jusqu'à la tige.
function Loft.puffs(): { Puff }
	local own, bean = Loft.CASTLE, Sky.SITES.bean
	local foot = Vector3.new(own.x, own.y, own.z)
	local way = Vector3.new(bean.x - own.x, 0, bean.z - own.z).Unit
	local aside = Vector3.new(-way.Z, 0, way.X)
	local list = {}
	for _, ball in BALLS do
		-- Une boule reste droite sur les axes du monde : ses deux largeurs sont presque égales, son tour ne se voit pas
		table.insert(list, {
			at = foot + way * ball[1] + aside * ball[2] + Vector3.new(0, ball[3], 0),
			size = Vector3.new(ball[4], ball[6], ball[5]),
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

-- Cette méthode permet de savoir si une caméra est là-haut, dans la vraie cité ; sinon elle voit la ville, son nuage et son petit château. Au bord nord de la
-- ville, caméra tournée vers le sud, elle est encore en ville ; au bord sud des îles, dans l'autre sens, elle est encore là-haut.
function Loft.isAloft(eye: Vector3): boolean
	return eye.Z < -415 or eye.Z < -366 and eye.Y > 82
end

-- Cette méthode permet de savoir si une caméra touche le nuage, ou s'il passe entre elle et son joueur `body` ; `wasAway` : il est déjà effacé, et attend
-- qu'elle s'éloigne un peu plus.
function Loft.isInside(puffs: { Puff }, eye: Vector3, body: Vector3, wasAway: boolean): boolean
	local grow = Loft.NEAR + (if wasAway then 2 else 0)
	for _, puff in puffs do
		local half = puff.size / 2 + Vector3.one * grow
		-- Dans un monde étiré à la taille de la boule, elle est ronde, de rayon 1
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
