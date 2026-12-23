-- Gestes communs à tous les gribouillis : avancer, réserver un dessin, annoncer ce qu'ils font. Partagé par leurs décisions
-- ordinaires (Troop) et par leurs coups (Moves). Règles pures, sans service Roblox.
local Stride = {}

-- Un but qui s'est déplacé d'autant est annoncé de nouveau aux clients ; un monstre bouge sans cesse, et son joueur le voit déjà : bien
-- moins souvent
local DRIFT, FOE_DRIFT = 2.5, 6

-- Cette méthode permet d'avancer vers un point sans le dépasser ; renvoie la distance restante.
function Stride.moveTo(scribble, x: number, z: number, distance: number): number
	local dx, dz = x - scribble.x, z - scribble.z
	local length = math.sqrt(dx * dx + dz * dz)
	if length <= distance then
		scribble.x, scribble.z = x, z
		return 0
	end
	scribble.x += dx / length * distance
	scribble.z += dz / length * distance
	return length - distance
end

-- Cette méthode permet de libérer le dessin visé lorsqu'il est fini, trop loin, ou remplacé par un meilleur.
function Stride.release(scribble)
	if scribble.target then
		scribble.target.claims -= 1
		scribble.target = nil
	end
end

-- Cette méthode permet de réserver un dessin, ou un monstre, lorsqu'un gribouillis le choisit : la troupe se répartit d'elle-même.
function Stride.claim(scribble, item, fresh: boolean)
	Stride.release(scribble)
	item.claims += 1
	scribble.target = item
	scribble.targetFresh = fresh
	scribble.work = 0
	if scribble.mode == "paint" or scribble.mode == "fight" then
		scribble.mode = "done"
	end
end

-- Cette méthode permet de changer l'activité d'un gribouillis et de prévenir les clients lorsqu'elle change vraiment ;
-- `x`, `z` : là où il va, car chaque joueur a ses propres dessins ; `pace` : son allure (1 = normale). Le mode "fight"
-- dit aussi quel monstre (`monster`, son rang sur la page) : il court à lui, puis le frappe.
function Stride.setMode(sim, player, scribble, mode: string, pace: number, x: number?, z: number?)
	local foe = scribble.target and scribble.target.species and scribble.target.id
	local drift = if foe then FOE_DRIFT else DRIFT
	local isStill = not x
		or not scribble.sentX
		or (x - scribble.sentX) ^ 2 + ((z :: number) - scribble.sentZ) ^ 2 < drift * drift
	if scribble.mode == mode and scribble.sent == scribble.target and scribble.sentPace == pace and isStill then
		return
	end
	scribble.mode = mode
	scribble.sent = scribble.target
	scribble.sentPace = pace
	scribble.sentX, scribble.sentZ = x, z
	sim:emit({
		type = "scribble",
		playerId = player.id,
		id = scribble.id,
		mode = mode,
		x = x,
		z = z,
		faceX = scribble.target and scribble.target.x,
		pace = pace,
		monster = foe,
	})
end

return table.freeze(Stride)
