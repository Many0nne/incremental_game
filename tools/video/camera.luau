-- La caméra de la vidéo de présentation : où elle est, ce qu'elle regarde et sa focale, à chaque instant d'un plan. Calcul pur, sans rien de Roblox que
-- Vector3 : la prévisualisation (previs.luau) et le tournage dans Studio (tournage.luau) emploient le même, pour que ce qu'on a jugé soit ce qu'on filme.
local Camera = {}

-- Cette méthode permet d'adoucir un trajet : départ et arrivée sans à-coup.
function Camera.ease(x: number): number
	local t = math.clamp(x, 0, 1)
	return t * t * t * (t * (t * 6 - 15) + 10)
end

-- Cette méthode permet de lire une valeur (nombre ou Vector3) entre des clés { t, valeur }, par une courbe sans angle : à une clé du milieu, elle garde
-- son élan ; aux deux bouts, elle est à l'arrêt. `isLinear` : tout droit d'une clé à l'autre, pour un marcheur.
function Camera.curve(keys: { any }, time: number, isLinear: boolean?): any
	local count = #keys
	if count == 1 or time <= keys[1][1] then
		return keys[1][2]
	elseif time >= keys[count][1] then
		return keys[count][2]
	end
	local index = 1
	while keys[index + 1][1] < time do
		index += 1
	end
	local a, b = keys[index], keys[index + 1]
	local span = b[1] - a[1]
	local x = (time - a[1]) / span
	if isLinear then
		return a[2] + (b[2] - a[2]) * x
	elseif count == 2 then
		return a[2] + (b[2] - a[2]) * Camera.ease(x)
	end
	-- Cette méthode permet de connaître l'élan à une clé : celui qui mène de sa voisine d'avant à celle d'après.
	local function speed(at: number): any
		if at == 1 or at == count then
			return keys[1][2] * 0
		end
		return (keys[at + 1][2] - keys[at - 1][2]) * (1 / (keys[at + 1][1] - keys[at - 1][1]))
	end
	local x2, x3 = x * x, x * x * x
	return a[2] * (2 * x3 - 3 * x2 + 1)
		+ speed(index) * ((x3 - 2 * x2 + x) * span)
		+ b[2] * (3 * x2 - 2 * x3)
		+ speed(index + 1) * ((x3 - x2) * span)
end

-- Cette méthode permet de suivre un acteur en douceur, sans jamais le dépasser (ressort amorti juste ce qu'il faut) ; même résultat à 30 ou à 144 images
-- par seconde. `state` : { at, speed }, vide au premier appel ; `seconds` : le retard qu'elle prend.
function Camera.follow(state: any, goal: Vector3, dt: number, seconds: number): Vector3
	if not state.at then
		state.at, state.speed = goal, goal * 0
		return goal
	end
	local rate = 2 / math.max(seconds, 1e-3)
	local gap = state.at - goal
	local push = (state.speed + gap * rate) * dt
	local fade = math.exp(-rate * dt)
	state.at = goal + (gap + push) * fade
	state.speed = (state.speed - push * rate) * fade
	return state.at
end

-- Cette méthode permet de cadrer un plan (plans.luau) à l'instant `time` ; `anchor` : là où est l'acteur qu'il suit (`on`), déjà adouci, ou nil. Renvoie
-- l'œil, le point visé et la focale (champ vertical, en degrés).
function Camera.frame(plan: any, time: number, anchor: Vector3?): (Vector3, Vector3, number)
	local eyes, looks, fovs = {}, {}, {}
	for index, key in plan.camera do
		eyes[index] = { key.t, Vector3.new(key.eye[1], key.eye[2], key.eye[3]) }
		looks[index] = { key.t, Vector3.new(key.look[1], key.look[2], key.look[3]) }
		fovs[index] = { key.t, key.fov or plan.fov }
	end
	-- Un acteur suivi emmène tout le cadre, à plat : ses sauts ne font pas sauter l'image
	local base = if plan.on and anchor then Vector3.new(anchor.X, 0, anchor.Z) else Vector3.new(0, 0, 0)
	return Camera.curve(eyes, time) + base, Camera.curve(looks, time) + base, Camera.curve(fovs, time)
end

-- Cette méthode permet de donner la durée d'un plan en secondes de jeu : un ralenti en filme moins qu'il n'en montre.
function Camera.length(plan: any): number
	return plan.seconds * (plan.speed or 1)
end

-- Cette méthode permet de donner l'heure du plan `since` secondes après son signal. L'image commence un peu avant lui (`before`), mais la caméra l'attend, immobile :
-- elle va ensuite un peu plus vite, pour finir à l'heure.
function Camera.clock(plan: any, since: number): number
	local length = Camera.length(plan)
	return math.max(since, 0) * length / (length - (plan.before or 0))
end

-- Cette méthode permet de savoir où le joueur doit être à l'instant `time`, d'après son trajet `walk` { t, x, z }.
function Camera.walk(walk: { any }, time: number): (number, number)
	local xs, zs = {}, {}
	for index, key in walk do
		xs[index], zs[index] = { key[1], key[2] }, { key[1], key[3] }
	end
	return Camera.curve(xs, time, true), Camera.curve(zs, time, true)
end

return Camera
