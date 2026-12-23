-- Démarche des gribouillis : comment ils rejoignent leur place, sautillent, s'arrêtent, franchissent une marche et se retournent sans à-coup.
-- Calcul pur, testé hors Roblox : le résultat dépend du temps écoulé, pas du nombre d'images par seconde.
local Gait = {}

-- Le temps d'une image se découpe en pas de cette durée au plus (s)
local STEP = 1 / 120
-- `pull` : vitesse voulue par stud de retard ; `lag` : temps qu'il met à la prendre (s). Derrière son joueur, il traîne un peu et se pose en
-- douceur ; vers un dessin, il freine tard, car le serveur l'y attend
Gait.FOLLOW = { pull = 5.5, lag = 0.06 }
Gait.ERRAND = { pull = 8, lag = 0.04 }
-- Il se met à sautiller au-dessus de `START` studs par seconde, et ne repart pas d'un bond au-dessous de `STOP`
local START, STOP = 1.5, 1
-- Radians de sautillement par stud, et par seconde au moins : un bond commencé se finit, même à l'arrêt
local PER_STUD, LEAST = 0.62, 8
-- Un bond prend toute sa hauteur à cette vitesse (studs/s) ; au moins cette part, sinon il glisserait
local FULL, LOWEST = 12, 0.35
-- Vitesse à laquelle il rattrape la hauteur d'une marche, et celle à laquelle il se retourne (par seconde)
local CLIMB, TURN = 14, 21
-- Ce qui reste d'un geste coupé s'efface à cette vitesse (par seconde)
local SETTLE = 14
-- Il ne se retourne que si sa route va nettement de ce côté de l'écran (part de sa vitesse)
local ACROSS = 0.3

-- Ce qui déforme un autocollant : `slide`, `hop`, `roll`, `squash`, `poke` (voir Tics), `x` et `z` son écart au sol
local FIELDS = { "slide", "hop", "roll", "squash", "poke", "x", "z" }

-- Cette méthode permet de poser un gribouillis immobile en (x, z), à son arrivée ou lorsqu'il est téléporté.
function Gait.place(body, x: number, z: number, groundAt: (number, number) -> number)
	body.x, body.z = x, z
	body.vx, body.vz = 0, 0
	body.seenX, body.seenZ = x, z
	body.ground, body.lift = groundAt(x, z), 0
	body.y = body.ground
	body.stride, body.arc = body.stride or 0, nil
end

-- Cette méthode permet d'avancer son sautillement pendant `dt` secondes ; renvoie vrai s'il vient de retomber.
local function bounce(body, speed: number, size: number, dt: number): boolean
	if not body.arc then
		if speed < START then
			return false
		end
		body.arc = math.clamp(speed / FULL, LOWEST, 1)
	end
	local before = body.stride // math.pi
	-- Géant, il fait de plus grands pas ; `tempo` : son rythme à lui
	body.stride += math.max(speed * PER_STUD / size ^ 0.8, LEAST) * (body.tempo or 1) * dt
	if body.stride // math.pi == before then
		return false
	end
	if speed > STOP then
		body.arc = math.clamp(speed / FULL, LOWEST, 1)
	else
		-- Il retombe pile sur ses pieds, et y reste
		body.stride, body.arc = (before + 1) * math.pi, nil
	end
	return true
end

-- Cette méthode permet de le garder au niveau du sol : une pente se suit, une marche se rattrape en douceur.
local function land(body, speed: number, groundAt: (number, number) -> number, dt: number)
	local ground = groundAt(body.x, body.z)
	local jump = ground - body.ground
	if math.abs(jump) > 0.05 + speed * dt then
		body.lift -= jump
	end
	body.ground = ground
	body.lift *= math.exp(-dt * CLIMB)
	body.y = ground + body.lift
end

-- Cette méthode permet de mener un gribouillis vers son but pendant une image ; `manner` : Gait.FOLLOW ou Gait.ERRAND, `top` : sa vitesse
-- la plus grande, `size` : sa taille. Renvoie vrai s'il est retombé d'un bond ; `body.arc` dit ensuite s'il sautille encore.
function Gait.walk(
	body,
	goalX: number,
	goalZ: number,
	manner,
	top: number,
	size: number,
	groundAt: (number, number) -> number,
	dt: number
): boolean
	local count = math.max(math.ceil(dt / STEP - 1e-6), 1)
	local part = dt / count
	local keep = math.exp(-part / manner.lag)
	local fromX, fromZ = body.seenX, body.seenZ
	local hasLanded = false
	for index = 1, count do
		-- Son but a bougé pendant l'image : il le suit au fil des pas
		local t = index / count
		local wantX = (fromX + (goalX - fromX) * t - body.x) * manner.pull
		local wantZ = (fromZ + (goalZ - fromZ) * t - body.z) * manner.pull
		local want = math.sqrt(wantX * wantX + wantZ * wantZ)
		if want > top then
			wantX, wantZ = wantX / want * top, wantZ / want * top
		end
		body.vx = wantX + (body.vx - wantX) * keep
		body.vz = wantZ + (body.vz - wantZ) * keep
		body.x += body.vx * part
		body.z += body.vz * part
		local speed = math.sqrt(body.vx * body.vx + body.vz * body.vz)
		hasLanded = bounce(body, speed, size, part) or hasLanded
		land(body, speed, groundAt, part)
	end
	body.seenX, body.seenZ = goalX, goalZ
	return hasLanded
end

-- Cette méthode permet de le laisser sur place pendant son coup : il repartira de zéro, sans élan oublié.
function Gait.stay(body)
	body.vx, body.vz = 0, 0
	body.stride, body.arc = math.ceil(body.stride / math.pi) * math.pi, nil
end

-- Cette méthode permet de connaître la pose de sa marche : `hop`, `roll` et `squash`.
function Gait.stridePose(body): (number, number, number)
	local arc = body.arc or 0
	local wave = math.sin(body.stride)
	local hop = math.abs(wave) * 0.75 * arc
	return hop, (wave * 0.13 - 0.1) * arc, 0.1 * arc - hop * 0.2
end

-- Cette méthode permet de le tourner du côté où il marche ; `rightX`, `rightZ` : la droite de l'écran. Droit vers la caméra ou droit devant
-- elle, il garde son côté au lieu d'hésiter.
function Gait.faceRoad(body, rightX: number, rightZ: number)
	local speed = math.sqrt(body.vx * body.vx + body.vz * body.vz)
	local across = body.vx * rightX + body.vz * rightZ
	if speed > START and math.abs(across) > ACROSS * speed then
		body.facing = if across > 0 then 1 else -1
	end
end

-- Cette méthode permet d'avancer son demi-tour : `body.turn` glisse d'un côté (-1) à l'autre (1).
function Gait.turn(body, dt: number)
	body.turn += (body.facing - body.turn) * (1 - math.exp(-dt * TURN))
end

-- Cette méthode permet de passer d'une activité à l'autre sans saut : ce qui sépare la pose montrée de la nouvelle s'efface peu à peu. `pose`
-- est modifiée ; `activity` : ce qu'il fait.
function Gait.blend(body, pose, activity: string, dt: number)
	local rest = body.rest
	if not rest then
		rest = {}
		for _, field in FIELDS do
			rest[field] = 0
		end
		body.rest, body.activity = rest, activity
	end
	local shown = body.shown
	if body.activity ~= activity and shown then
		body.activity = activity
		for _, field in FIELDS do
			rest[field] = shown[field] - pose[field]
		end
		-- Un tour complet ne se défait pas à l'envers
		rest.roll = (rest.roll + math.pi) % (2 * math.pi) - math.pi
	end
	local keep = math.exp(-dt * SETTLE)
	for _, field in FIELDS do
		rest[field] *= keep
		pose[field] += rest[field]
	end
	pose.hop = math.max(pose.hop, 0)
	body.shown = pose
end

return table.freeze(Gait)
