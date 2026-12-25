-- Les vols de la cité du ciel : la feuille du haricot, qui monte ("up"), le toboggan de nuage, qui redescend ("down"), et l'avion de Loopy, qui emmène de
-- l'île d'arrivée au plus haut étage peint du château ("plane") ; et le toboggan géant, de la terrasse à la cuve ("top"). Trois secondes chacun, quelle que soit la distance. Calcul pur : le serveur autorise (server/City), le client du joueur le fait voler (client/LiftView).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local Sky = require(Shared:WaitForChild("Sky"))

local Lift = {
	SECONDS = 3,
	-- Le serveur voit le joueur en retard : il l'accepte d'autant plus loin du disque
	LAG = 6,
	-- Haut du haricot fini, au-dessus de la hauteur des îles : la feuille y lâche son joueur
	TOP = 114,
}

-- Part du vol passée le long de la tige, tours qu'il y fait, et à quelle distance d'elle ; puis hauteur de la cloche vers les îles
local STEM, TURNS, AWAY, BELL = 0.36, 1.25, 4.5, 26
-- Part du vol passée sur le toboggan, sa longueur, et la bosse d'où il jette dans le vide
local CHUTE, LONG, HUMP = 0.22, 30, 34

-- L'avion : de combien de studs sa cloche passe au-dessus de la ligne droite, et à combien du bord de la marche il se pose
local LOOP, EDGE = 46, 5

-- Le toboggan géant : il bondit d'abord par-dessus le mur de côté, puis longe le château. Part de sa longueur pour sortir de la salle, et sa bosse
local OUT, OVER, ASIDE = 0.17, 19, 62

-- Cette méthode permet de situer un point du toboggan géant, de 0 (la terrasse) à 1 (la cuve) : là où l'on voit sa rigole, et où glisse son joueur.
function Lift.slide(part: number): Vector3
	local top = Sky.TOP
	local out = math.clamp(part / OUT, 0, 1)
	local eased = out * out * (3 - 2 * out)
	local low = math.clamp((part - OUT) / (1 - OUT), 0, 1)
	local x = top.x + (ASIDE - top.x) * eased + (top.toX - ASIDE) * low * low
	local high = Sky.gradin(6).y
	-- Raide au milieu, à plat à l'arrivée
	local fall = part * part * (3 - 2 * part)
	local y = high + (Sky.Y - high) * fall + OVER * math.sin(math.pi * math.clamp(part / (OUT * 2.4), 0, 1))
	return Vector3.new(x, y, top.z + (top.toZ - top.z) * part)
end

-- Cette méthode permet de trouver le disque d'où part un vol ; nil : ce vol n'existe pas.
function Lift.spot(way: any): any
	return if way == "up"
		then Sky.LEAF
		elseif way == "down" then Sky.SLIDE
		elseif way == "plane" then Sky.PLANE
		elseif way == "top" then Sky.TOP
		else nil
end

-- Cette méthode permet de situer, au sol, l'arrivée d'un vol ; `workshop` : l'atelier de son joueur ; `floors` : les étages finis de son château.
function Lift.landing(way: string, workshop: number?, floors: number?): Vector3
	if way == "plane" then
		-- Au bord de la marche : l'escalier est au fond, et la page de la terrasse n'est pas dessous
		local step = Sky.gradin(floors or 1)
		return Vector3.new(step.x, step.y, step.z + step.halfZ - EDGE)
	end
	if way == "up" then
		return Vector3.new(Sky.START.x, Sky.Y, Sky.START.z)
	elseif way == "top" then
		return Vector3.new(Sky.TOP.toX, Sky.Y, Sky.TOP.toZ)
	end
	local home = Layout.workshop(workshop)
	return Vector3.new(home.x, Layout.groundAt(home.x, home.spawn), home.spawn)
end

-- Cette méthode permet de situer un vol à l'instant `t`, de 0 (départ) à 1 (arrivée exacte).
function Lift.at(way: string, from: Vector3, to: Vector3, t: number): Vector3
	t = math.clamp(t, 0, 1)
	if way == "up" then
		local bean = Sky.SITES.bean
		local start = math.atan2(from.Z - bean.z, from.X - bean.x)
		local top = start + TURNS * math.pi * 2
		if t < STEM then
			-- Il tourne autour de la tige, de plus en plus vite
			local part = t / STEM
			local angle = start + TURNS * math.pi * 2 * part
			local ring = Vector3.new(bean.x + math.cos(angle) * AWAY, from.Y, bean.z + math.sin(angle) * AWAY)
			local place = from:Lerp(ring, math.min(part * 4, 1))
			return Vector3.new(place.X, from.Y + (Lift.TOP - from.Y) * part * part, place.Z)
		end
		local part = (t - STEM) / (1 - STEM)
		local leave = Vector3.new(bean.x + math.cos(top) * AWAY, Lift.TOP, bean.z + math.sin(top) * AWAY)
		return leave:Lerp(to, part) + Vector3.new(0, BELL * 4 * part * (1 - part), 0)
	end
	if way == "plane" then
		return from:Lerp(to, t) + Vector3.new(0, LOOP * 4 * t * (1 - t), 0)
	elseif way == "top" then
		-- De là où il est jusqu'à la rigole, puis le long d'elle ; `from.Y` et `to.Y` sont à la même hauteur au-dessus du sol
		local part = t * t * (3 - 2 * t) * 0.35 + t * 0.65
		local sit = Vector3.new(0, to.Y - Sky.Y, 0)
		return from:Lerp(Lift.slide(part) + sit, math.min(t * 12, 1))
	end
	local edge = Vector3.new(Sky.SLIDE.x, from.Y + 2, Sky.SLIDE.z + LONG)
	if t < CHUTE then
		local part = t / CHUTE
		return from:Lerp(edge, part * part) - Vector3.new(0, 2.5 * math.sin(part * math.pi), 0)
	end
	local part = (t - CHUTE) / (1 - CHUTE)
	local flat = edge:Lerp(to, part)
	-- Il reste haut tant qu'il est au-dessus des nuages, puis plonge vers la ville
	local high = edge.Y + (to.Y - edge.Y) * part ^ 3 + HUMP * 4 * part * (1 - part)
	return Vector3.new(flat.X, high, flat.Z)
end

return table.freeze(Lift)
