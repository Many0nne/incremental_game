-- Les vols de la cité du ciel : la feuille du haricot, qui monte ("up"), le toboggan de nuage, qui redescend ("down"), et l'avion de Loopy, qui emmène de
-- l'île d'arrivée au plus haut étage peint du château ("plane") ; et le toboggan géant, de la terrasse à la cuve ("top"). Trois secondes chacun, quelle que soit
-- la distance. Calcul pur : le serveur autorise (server/City), le client du joueur le fait voler (client/LiftView).
--
-- Entre la ville et la cité, on ne traverse pas le ciel : on entre dans un nuage et l'on sort d'un autre (Lift.CUT). De la ville, le château est juste
-- au-dessus (shared/Loft) ; la vraie cité est 500 studs plus au nord, et cela ne doit jamais se voir.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local Loft = require(Shared:WaitForChild("Loft"))
local Sky = require(Shared:WaitForChild("Sky"))

local Lift = {
	SECONDS = 3,
	-- Le serveur voit le joueur en retard : il l'accepte d'autant plus loin du disque
	LAG = 6,
	-- Part du vol où, dans le nuage, on passe de la ville à la cité, ou l'inverse
	CUT = 0.5,
	-- Autour de ce moment, l'écran est tout blanc pendant `white` secondes ; il se ferme en `fade`, et se rouvre en `open`
	VEIL = { white = 0.4, fade = 0.3, open = 0.4 },
}

-- Tours faits autour de la tige, à quelle distance d'elle en bas puis en haut, et à combien sous son bout il finit, au cœur du nuage
local TURNS, AWAY, CLOSE, UNDER = 1.25, 4.5, 2, 1
-- Il sort des nuages de l'île à tant de studs du bout de la tige, vers l'est et vers le sud, et retombe par une cloche haute de tant
local SPROUT_X, SPROUT_Z, BELL = 6, 3, 14
-- Part de la première moitié passée sur le toboggan, sa longueur ; puis la longueur et la hauteur du saut dans le vide
local CHUTE, LONG, LEAP, HUMP = 0.52, 30, 20, 7
-- Il ressort au bord du nuage de la ville, entre la tige et le château, et sa chute s'arrondit d'autant
local EXIT, ROUND = Vector3.new(104, 23, 40), 5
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

-- Cette méthode permet de savoir si un vol passe par le nuage, entre la ville et la cité.
function Lift.isCut(way: string): boolean
	return way == "up" or way == "down"
end

-- Cette méthode permet de savoir combien le nuage couvre l'écran à l'instant `t` d'un vol : 0, rien ; 1, tout.
function Lift.veil(way: string, t: number): number
	if not Lift.isCut(way) then
		return 0
	end
	local veil = Lift.VEIL
	local gap = (t - Lift.CUT) * Lift.SECONDS
	local part = 1 - math.clamp((math.abs(gap) - veil.white / 2) / (if gap < 0 then veil.fade else veil.open), 0, 1)
	return part * part * (3 - 2 * part)
end

-- Cette méthode permet de savoir si un joueur vu par un autre est entre la ville et la cité : son corps y glisse un instant chez les autres, qui ne doivent
-- pas le voir. `at` : là où on le voit, en retard sur lui.
function Lift.isCrossing(way: string, at: Vector3): boolean
	if way == "up" then
		local bean = Sky.SITES.bean
		-- Dans le nuage de la ville, il a déjà disparu
		return at.Z > Sky.TIP.z + 8 and (at.Z < bean.z - AWAY * 2 or at.Y > Loft.TOP + 2)
	elseif way == "down" then
		return at.Z > Sky.SLIDE.z + LONG + LEAP + 2 and at.Z < EXIT.Z - 4
	end
	return false
end

-- Cette méthode permet de situer un vol à l'instant `t`, de 0 (départ) à 1 (arrivée exacte). Une fois dans la cité, ou tant qu'on y est, jamais plus bas que ses
-- îles : le nuage de secours croirait à une chute.
function Lift.at(way: string, from: Vector3, to: Vector3, t: number): Vector3
	t = math.clamp(t, 0, 1)
	if way == "up" then
		if t < Lift.CUT then
			-- Il tourne autour de la tige, de plus en plus vite ; quand l'écran est tout blanc, il est déjà dans le nuage
			local bean, part = Sky.SITES.bean, t / Lift.CUT
			local angle = math.atan2(from.Z - bean.z, from.X - bean.x) + TURNS * math.pi * 2 * part
			local away = AWAY + (CLOSE - AWAY) * part
			local ring = Vector3.new(bean.x + math.cos(angle) * away, from.Y, bean.z + math.sin(angle) * away)
			local place = from:Lerp(ring, math.min(part * 4, 1))
			return Vector3.new(place.X, from.Y + (Loft.TOP - UNDER) * part ^ 1.3, place.Z)
		end
		local part = (t - Lift.CUT) / (1 - Lift.CUT)
		local sprout = Vector3.new(Sky.TIP.x + SPROUT_X, to.Y, Sky.TIP.z + SPROUT_Z)
		return sprout:Lerp(to, part) + Vector3.new(0, BELL * 4 * part * (1 - part), 0)
	end
	if way == "plane" then
		return from:Lerp(to, t) + Vector3.new(0, LOOP * 4 * t * (1 - t), 0)
	elseif way == "top" then
		-- De là où il est jusqu'à la rigole, puis le long d'elle ; `from.Y` et `to.Y` sont à la même hauteur au-dessus du sol
		local part = t * t * (3 - 2 * t) * 0.35 + t * 0.65
		local sit = Vector3.new(0, to.Y - Sky.Y, 0)
		return from:Lerp(Lift.slide(part) + sit, math.min(t * 12, 1))
	end
	if t < Lift.CUT then
		local early = t / Lift.CUT
		local edge = Vector3.new(Sky.SLIDE.x, from.Y + 2, Sky.SLIDE.z + LONG)
		if early < CHUTE then
			local part = early / CHUTE
			return from:Lerp(edge, part * part) - Vector3.new(0, 2.5 * math.sin(part * math.pi), 0)
		end
		-- La bosse du bout le jette dans le vide, la ville sous lui
		local part = (early - CHUTE) / (1 - CHUTE)
		return edge + Vector3.new(0, HUMP * 4 * part * (1 - part) - 2 * part, LEAP * part)
	end
	local part = (t - Lift.CUT) / (1 - Lift.CUT)
	local flat = EXIT:Lerp(to, part)
	local high = EXIT.Y + (to.Y - EXIT.Y) * part * part + ROUND * 4 * part * (1 - part)
	return Vector3.new(flat.X, high, flat.Z)
end

return table.freeze(Lift)
