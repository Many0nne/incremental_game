-- Les lance-pierres (Layout.SLINGS) : où l'on retombe, et par où l'on passe. Calcul pur, le même pour le serveur, qui autorise le vol, pour le client
-- de son joueur, qui le fait voler, et pour les autres, qui voient sa troupe le suivre.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))

local Sling = {
	-- L'élastique se tend, puis le vol, en secondes : le même quelle que soit la distance
	PULL = 0.3,
	FLIGHT = 2.4,
	-- Le serveur voit le joueur en retard : il l'accepte d'autant plus loin du disque
	LAG = 6,
}

-- Hauteur de la cloche au-dessus de la ligne droite : elle passe par-dessus les arches, même tout près de l'arrivée
local RISE = 100

-- Cette méthode permet de retrouver un lance-pierres par son nom ; nil s'il n'existe pas.
function Sling.find(id: any)
	for _, sling in Layout.SLINGS do
		if sling.id == id then
			return sling
		end
	end
	return nil
end

-- Cette méthode permet de situer, au sol, le point d'arrivée d'un lance-pierres : le sien, ou devant l'atelier `workshop` du joueur.
function Sling.landing(sling, workshop: number?): Vector3
	local land = (sling :: any).land
	local x, z
	if land then
		x, z = land.x, land.z
	else
		local shop = Layout.workshop(workshop)
		x, z = shop.x, shop.spawn
	end
	return Vector3.new(x, Layout.groundAt(x, z), z)
end

-- Cette méthode permet de situer un vol à l'instant `t`, de 0 (départ) à 1 (arrivée exacte) : une cloche raide aux deux bouts.
function Sling.at(from: Vector3, to: Vector3, t: number): Vector3
	local part = math.clamp(t, 0, 1)
	local bell = 1 - math.abs(2 * part - 1) ^ 3
	return from:Lerp(to, part) + Vector3.new(0, RISE * bell, 0)
end

return table.freeze(Sling)
