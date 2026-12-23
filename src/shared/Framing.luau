-- Garder le joueur visible : ce qui se dresse sur la page (dessins levés, grand crayon) s'adapte à sa caméra, jamais
-- l'inverse. Calcul pur, testé hors Roblox. Une `view` décrit la caméra du moment et le joueur qu'elle suit.
local Framing = {}

-- Une découpe de carton (Framing.swivel) garde sa façade au repos à cet écart près, et son retard sur la caméra est borné
local SLACK, LAG = math.rad(12), math.rad(35)

-- Part de l'écran visée par un dessin levé. Le rebond, la tranche et l'étirement au bord de l'image la doublent presque
local SHARE = 0.055
-- Un écran plus large que celui-ci montre plus de décor, pas des dessins plus gros
local WIDEST = 16 / 9
-- Demi-largeur gardée libre autour du joueur : lui, son pinceau et ses bocaux
local PLAYER_HALF = 2.6
-- Inclinaison du crayon : assez couché pour rester à côté du joueur, assez droit pour se voir de loin
local LEAN = math.rad(50)
-- Le crayon au repos garde cette distance avec la caméra et le joueur
local REST_ROOM = 50
-- Distance à la caméra sous laquelle le crayon rapetisse
local CLOSE = 28
-- Places d'une bulle, la préférée d'abord : au-dessus (`shift` : décalée de tant de sa largeur), puis à côté, à hauteur de la tête ou
-- relevée (`lift`, en part de sa hauteur), enfin dessous, quand tout le reste cache quelque chose. `cost` : part d'elle-même qu'elle accepte de cacher pour éviter cette place
local PLACES = {
	{ side = "above", shift = 0, lift = 1, cost = 0 },
	{ side = "above", shift = -0.36, lift = 1, cost = 0.02 },
	{ side = "above", shift = 0.36, lift = 1, cost = 0.02 },
	{ side = "left", shift = 0, lift = 0, cost = 0.05 },
	{ side = "right", shift = 0, lift = 0, cost = 0.05 },
	{ side = "left", shift = 0, lift = 0.5, cost = 0.08 },
	{ side = "right", shift = 0, lift = 0.5, cost = 0.08 },
	{ side = "left", shift = 0, lift = 1, cost = 0.12 },
	{ side = "right", shift = 0, lift = 1, cost = 0.12 },
	{ side = "below", shift = 0, lift = 0, cost = 0.15 },
	{ side = "below", shift = -0.36, lift = 0, cost = 0.16 },
	{ side = "below", shift = 0.36, lift = 0, cost = 0.16 },
}

-- Cette méthode permet de décrire la caméra lorsqu'une image commence ; `fov` vertical en degrés, `aspect` largeur sur
-- hauteur de l'écran, `player` position du joueur (absente s'il n'est pas apparu).
function Framing.view(camera: CFrame, fov: number, aspect: number, player: Vector3?)
	local look = camera.LookVector
	local right = camera.RightVector
	return {
		at = camera.Position,
		look = look,
		right = Vector3.new(right.X, 0, right.Z).Unit,
		-- De combien le haut d'un objet debout est plus près de la caméra que son pied
		pitch = math.max(-look.Y, 0),
		tangent = math.tan(math.rad(fov) / 2),
		aspect = aspect,
		player = player,
	}
end

-- Cette méthode permet de réduire un dessin levé lorsqu'il est près de la caméra : renvoie l'échelle (1 au plus) qui le
-- garde sous la part d'écran voulue. `foot` : son pied ; `area` : sa surface dessinée ; `height` : sa hauteur.
function Framing.fit(view, foot: Vector3, area: number, height: number): number
	local depth = math.max((foot - view.at):Dot(view.look), 0.5)
	-- Côté du carré qui remplirait cette part d'écran à une unité de profondeur
	local side = math.sqrt(SHARE * math.min(view.aspect, WIDEST)) * 2 * view.tangent
	-- Plus il est haut, plus son milieu est près : la profondeur utile dépend de l'échelle cherchée
	return math.min(1, side * depth / (math.sqrt(area) + side * view.pitch * height * 0.7))
end

-- Cette méthode permet de situer un point au sol à côté du joueur (`beside` studs) et un peu devant (`ahead`), lorsqu'un grand
-- dessin vient jouer son moment sous ses yeux : du côté d'où il vient. Sans joueur, il reste à sa place `foot`.
function Framing.stage(view, foot: Vector3, beside: number, ahead: number): Vector3
	if not view.player then
		return foot
	end
	local forward = Vector3.new(view.right.Z, 0, -view.right.X)
	local side = if (foot - view.player):Dot(view.right) >= 0 then 1 else -1
	return Vector3.new(view.player.X, foot.Y, view.player.Z) + view.right * (side * beside) + forward * ahead
end

-- Cette méthode permet d'écarter un dessin levé lorsqu'il passe entre la caméra et le joueur : renvoie le déplacement et
-- le côté choisi, à redonner à l'image suivante (il n'en change pas pour un rien).
function Framing.aside(view, foot: Vector3, halfWidth: number, side: number?): (Vector3, number)
	if not view.player then
		return Vector3.zero, side or 1
	end
	local target = view.player - view.at
	local far = math.max(target:Dot(view.look), 1)
	local depth = math.max((foot - view.at):Dot(view.look), 0.5)
	-- Écart avec la ligne caméra-joueur, à la profondeur du dessin
	local gap = (foot - view.at):Dot(view.right) - target:Dot(view.right) * depth / far
	local own = side or (if gap >= 0 then 1 else -1)
	if gap * own < -halfWidth then
		own = -own
	end
	local missing = halfWidth + PLAYER_HALF * math.min(depth / far, 1) - gap * own
	-- Il s'écarte dès que le joueur est contre lui ou derrière ; plus loin, il reste à sa place
	local front = math.clamp((far - depth) / 3 + 2, 0, 1)
	return view.right * (own * math.max(missing, 0) * front), own
end

-- Cette méthode permet de savoir si un grand autocollant debout en `foot` cache le joueur : il est entre la caméra et lui, sur la même
-- ligne, et assez haut pour le couvrir. Contre lui mais derrière ou à côté, il ne cache rien.
function Framing.hides(view, foot: Vector3, halfWidth: number, height: number): boolean
	if not view.player then
		return false
	end
	local before = (view.player - foot):Dot(Vector3.new(view.right.Z, 0, -view.right.X))
	-- La caméra plonge : ce qui est assez loin devant le joueur passe sous lui à l'écran
	local slope = view.pitch / math.sqrt(math.max(1 - view.pitch * view.pitch, 0.01))
	if before < 1 or before * slope > height then
		return false
	end
	local target = view.player - view.at
	local far = math.max(target:Dot(view.look), 1)
	local depth = math.max((foot - view.at):Dot(view.look), 0.5)
	local gap = (foot - view.at):Dot(view.right) - target:Dot(view.right) * depth / far
	return math.abs(gap) < halfWidth + PLAYER_HALF * math.min(depth / far, 1)
end

-- Cette méthode permet de pencher le crayon du côté de l'écran où se trouve sa mine : son corps s'éloigne de la ligne
-- caméra-joueur au lieu de la croiser. Renvoie la direction de son corps et le côté choisi.
function Framing.lean(view, tip: Vector3, side: number?): (Vector3, number)
	local gap = (tip - view.at):Dot(view.right)
	local slack = 1.5
	if view.player then
		local target = view.player - view.at
		local depth, far = math.max((tip - view.at):Dot(view.look), 0.5), math.max(target:Dot(view.look), 1)
		gap -= target:Dot(view.right) * depth / far
		if depth > far + 8 then
			-- Plus loin que le joueur, un dessin droit devant se trace couché à gauche : à droite, le crayon cachait Sket à l'arrivée
			slack = if side == 1 then -4 else 7
		end
	end
	local own = side or (if gap >= 0 then 1 else -1)
	if gap * own < -slack then
		own = -own
	end
	-- Il fuit aussi un peu vers le fond : vu en raccourci, il prend moins de place près de la caméra
	local ahead = Vector3.new(view.right.Z, 0, -view.right.X)
	return (view.right * (own * 0.8) + ahead * 0.6) * math.cos(LEAN) + Vector3.new(0, math.sin(LEAN), 0), own
end

-- Cette méthode permet de savoir à quel point un objet long gêne la vue, de 0 (pas du tout) à 1 : il frôle la ligne
-- caméra-joueur, ou il est tout contre la caméra. `from`, `to` : ses bouts.
function Framing.blocks(view, from: Vector3, to: Vector3): number
	local worst = 0
	local target = view.player and view.player - view.at
	for step = 0, 8 do
		local point = from:Lerp(to, step / 8) - view.at
		local depth = point:Dot(view.look)
		if depth > 0 then
			worst = math.max(worst, math.clamp((22 - point.Magnitude) / 6, 0, 1))
			if target then
				local far = target.Magnitude
				-- Point de la ligne le plus proche, entre la caméra et le joueur
				local along = math.clamp(point:Dot(target) / far, 0, far)
				local gap = (point - target * (along / far)).Magnitude
				-- À mi-chemin de la caméra, le joueur n'occupe que la moitié de la largeur
				local reach = 1.2 + PLAYER_HALF * along / far
				if along < far then
					worst = math.max(worst, math.clamp((reach + 1 - gap) / 1, 0, 1))
				end
			end
		end
	end
	return worst
end

-- Cette méthode permet de réduire le crayon lorsqu'il gêne : comme les dessins levés, il rapetisse au lieu de devenir transparent (on verrait
-- ses pièces intérieures). `tip` sa mine, `to` l'autre bout à pleine taille ; renvoie son échelle, 0 tout contre la caméra.
function Framing.shrink(view, tip: Vector3, to: Vector3): number
	local near = math.huge
	for step = 0, 8 do
		near = math.min(near, (tip:Lerp(to, step / 8) - view.at).Magnitude)
	end
	-- Plus près que `CLOSE`, il ne paraît jamais plus gros que là-bas : c'est surtout son bout, vers la caméra, qui bouchait la vue
	return (1 - 0.72 * Framing.blocks(view, tip, to)) * math.min(near / CLOSE, 1) ^ 1.5
end

-- Cette méthode permet de choisir où le crayon attend parmi `spots` : le premier assez loin de la caméra et du joueur, sinon le plus
-- loin. Il garde sa place `current` (numéro) tant qu'on n'en approche pas.
function Framing.rest(view, spots: { Vector3 }, current: number?): number
	local best, bestRoom = 1, -1
	for index, spot in spots do
		local room = (spot - view.at).Magnitude
		if view.player then
			room = math.min(room, (spot - view.player).Magnitude)
		end
		if index == current and room >= REST_ROOM then
			return index
		end
		-- Au-delà d'un peu plus que la limite, toutes les places se valent : la première de la liste l'emporte
		room = math.min(room, REST_ROOM + 8)
		if room > bestRoom then
			best, bestRoom = index, room
		end
	end
	return best
end

-- Cette méthode permet de mesurer la surface commune de deux rectangles de l'écran { left, top, right, bottom }.
local function overlap(a, b): number
	local wide = math.min(a.right, b.right) - math.max(a.left, b.left)
	local tall = math.min(a.bottom, b.bottom) - math.max(a.top, b.top)
	return math.max(wide, 0) * math.max(tall, 0)
end

-- Cette méthode permet de placer une bulle de `wide` sur `tall` pixels autour de celui qui parle (`body`, son rectangle à l'écran), là
-- où elle couvre le moins `avoid` (rectangles, `weight` : leur importance ; `isWhole` : quelqu'un, à voir en entier) sans sortir de `area`. `last` : la place (numéro) de l'image
-- d'avant, qu'elle ne quitte pas pour un rien. Renvoie son centre, son côté ("above", "left", "right" ou "below") et le numéro de sa place.
function Framing.bubble(body, wide: number, tall: number, area, avoid, last: number?): (number, number, string, number)
	local middle = (body.left + body.right) / 2
	-- Celui qui parle est hors de l'écran : sa bulle y reste avec lui
	local isSeen = middle > area.left and middle < area.right
	local bestX, bestY, best, bestCost = 0, 0, 1, math.huge
	for index, place in PLACES do
		local x = middle + place.shift * wide
		if place.side == "left" then
			x = body.left - wide / 2
		elseif place.side == "right" then
			x = body.right + wide / 2
		end
		local y = if place.side == "below" then body.bottom + tall * 0.6 else body.top + (0.5 - place.lift) * tall
		if isSeen then
			x = math.max(math.min(x, area.right - wide / 2), area.left + wide / 2)
		end
		y = math.max(math.min(y, area.bottom - tall / 2), area.top + tall / 2)
		local own = { left = x - wide / 2, top = y - tall / 2, right = x + wide / 2, bottom = y + tall / 2 }
		local cost = overlap(own, body) + (place.cost - if index == last then 0.03 else 0) * wide * tall
		for _, box in avoid do
			local hidden = overlap(own, box)
			if box.isWhole then
				-- Vu de loin, il ne fait que quelques pixels : c'est la part cachée de lui qui compte, pas leur nombre
				hidden *= wide * tall / math.max((box.right - box.left) * (box.bottom - box.top), 1)
			end
			cost += hidden * (box.weight or 1)
		end
		if cost < bestCost then
			bestX, bestY, best, bestCost = x, y, index, cost
		end
	end
	return bestX, bestY, PLACES[best].side, best
end

-- Cette méthode permet de savoir à quelle distance de la caméra accrocher une étiquette pour que rien ne la couvre :
-- devant sa silhouette (`foot` son pied, `middle` son centre) et devant le sol, à la hauteur `floor`. `through` et `low` :
-- directions du centre et du bord bas de l'étiquette à l'écran.
function Framing.reach(
	camera: CFrame,
	through: Vector3,
	low: Vector3,
	foot: Vector3,
	middle: Vector3,
	floor: number
): number
	local eye, look = camera.Position, camera.LookVector
	-- Roblox trie deux images transparentes par la profondeur de leur centre : vue de haut, celle du papier est plus près
	-- que son pied. L'étiquette passe devant les deux
	local depth = math.min((foot - eye):Dot(look), (middle - eye):Dot(look)) - 2.5
	local reach = depth / math.max(through:Dot(look), 0.1)
	if low.Y < -0.01 then
		reach = math.min(reach, (eye.Y - floor) / -low.Y * 0.97)
	end
	return math.max(reach, 1)
end

-- Cette méthode permet d'orienter un autocollant debout pour qu'on le voie toujours en entier : face à la caméra, un peu renversé vers
-- elle quand elle plonge. Renvoie son orientation et la droite de la caméra, à plat.
function Framing.standing(camera: CFrame): (CFrame, Vector3)
	local look = camera.LookVector
	local back = Vector3.new(look.X, 0, look.Z)
	local facing = CFrame.lookAt(Vector3.zero, if back.Magnitude > 0.01 then back else Vector3.zAxis)
		* CFrame.Angles(0, math.pi, 0)
		* CFrame.Angles(math.clamp(-look.Y, 0, 0.9) * 0.55, 0, 0)
	return facing, Vector3.new(camera.RightVector.X, 0, camera.RightVector.Z).Unit
end

-- Cette méthode permet de ramener un angle entre -180° et 180°, pour tourner par le plus court chemin.
local function wrap(angle: number): number
	return (angle + math.pi) % (math.pi * 2) - math.pi
end

-- Cette méthode permet d'orienter une découpe de carton posée en `foot` pour qu'elle montre sa couleur, jamais ses tranches
-- sombres : `home` sa façade au repos, `turn` son angle actuel (nil : pas encore posée), `step` la part du retard rattrapée.
-- La face qu'on voit dépend de la place de la caméra, l'ordre de ses épaisseurs du regard : elle vise le milieu des deux.
function Framing.swivel(camera: CFrame, foot: Vector3, home: number, turn: number?, step: number): number
	local look, eye = camera.LookVector, camera.Position
	local facing = math.atan2(-look.X, -look.Z)
	local middle = facing + wrap(math.atan2(eye.X - foot.X, eye.Z - foot.Z) - facing) / 2
	local gap = wrap(home - middle)
	local goal = middle + math.clamp(gap, -SLACK, SLACK)
	if not turn then
		return goal
	end
	local late = wrap(turn + wrap(goal - turn) * step - middle)
	-- Après un demi-tour, elle ne traverse pas sa tranche : elle repart tout de suite presque de face
	return middle + math.clamp(late, -LAG, LAG)
end

return table.freeze(Framing)
