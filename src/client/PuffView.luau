-- Volumes : un dessin fini se décolle de la page, prend de l'épaisseur, se lève sur ses petites jambes, puis éclate ou
-- s'envole. L'épaisseur est une pile de découpes de son image, sombres au milieu, comme un jouet en mousse. Un mesh gonflé
-- serait plus rond, mais EditableMesh demande un réglage de sécurité de l'expérience (voir docs/design/prototype.md).
-- Un grand dessin est découpé en zones, qui lui servent de membres pour son moment (voir BigMoves).
-- Un volume près de la caméra rapetisse, et s'écarte du joueur s'il passe devant lui (voir Framing).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Coverage = require(Shared:WaitForChild("Coverage"))
local Drawings = require(Shared:WaitForChild("Drawings"))
local Framing = require(Shared:WaitForChild("Framing"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))

local BigMoves = require(script.Parent:WaitForChild("BigMoves"))

local PuffView = {
	-- Taille d'un dessin qui se lève, en part de celle qu'il a au sol : fini par le joueur ou sa troupe, ou par un coup (ils sont plusieurs à la fois) ;
	-- `effect` : une boombox ou une bombe, encore réduite d'autant. Petite : on doit voir le sol à peindre et les monstres (#102)
	SIZE = 0.6,
	STRUCK_SIZE = 0.42,
	EFFECT_SIZE = 0.85,
	-- Temps qu'il passe debout avant d'éclater, dans les mêmes cas ; `BEAT` : celui où une boombox flotte
	STAND = 0.7,
	STRUCK_STAND = 0.45,
	BEAT = 3.5,
}

-- Découpes empilées : assez serrées pour ne pas voir le jour entre elles de trois quarts
local LAYERS = 11

local folder = Instance.new("Folder")
folder.Name = "Puffs"
folder.Parent = workspace

-- Marge autour d'un grand dessin qui bouge, en pixels de son image : une toile coupe ce qui en sort (poing, ventouse)
local MARGIN = 96

-- Un grand dessin vient jouer son moment à côté du joueur et un peu devant, réduit d'autant : au loin ou au milieu, les jauges
-- du haut de l'écran le cacheraient
local BESIDE, AHEAD, SMALLER = 15, 5, 0.85
-- Côté qu'un petit dessin prend au plus à l'écran, par rapport à un grand
local MODEST = 0.7

-- Couleur de la tranche : multiplie celle de l'image
local EDGE = Color3.fromRGB(112, 100, 140)

-- Une copie glissée derrière (BigMoves) n'est plus qu'une ombre d'encre : on y verrait une seconde langue
local SHADE = Color3.fromRGB(26, 20, 44)

local puffs = {}
-- Piles rendues, par image : { parts, limbs, grow }
local pool: { [string]: { any } } = {}
local clock = 0

-- Cette méthode permet de poser les zones d'un grand dessin sur une couche, chacune réduite à sa boîte. Renvoie celles qui
-- bougent, prêtes à être replacées par `moveLimbs`.
local function addZones(canvas: SurfaceGui, big, moves, color: Color3)
	local limbs = {}
	-- Cette méthode permet de poser une zone ; `key` : son nom dans la pose, `pivot` : nil si elle ne bouge pas.
	local function add(key: any, spot, pivot, zIndex: number)
		local pixels, box = Art.size(spot.image), Art.box(spot.image)
		-- Pixels de toile par pixel d'image
		local ratio = canvas.CanvasSize.X / (pixels.X + MARGIN * 2)
		local center = { x = (box.x + box.width / 2) * pixels.X, y = (box.y + box.height / 2) * pixels.Y }
		local size = Vector2.new(box.width * pixels.X, box.height * pixels.Y)
		local image = Paper.image(canvas, spot.image, zIndex)
		image.ImageRectOffset = Vector2.new(box.x * pixels.X, box.y * pixels.Y)
		image.ImageRectSize = size
		image.AnchorPoint = Vector2.new(0.5, 0.5)
		image.Position = UDim2.fromOffset((center.x + MARGIN) * ratio, (center.y + MARGIN) * ratio)
		image.Size = UDim2.fromOffset(size.X * ratio, size.Y * ratio)
		image.ImageColor3 = if pivot and pivot.zone then SHADE else color
		if pivot then
			table.insert(
				limbs,
				{ image = image, zone = key, pivot = pivot, center = center, size = size, ratio = ratio }
			)
		end
	end
	for zone, spot in big.zones do
		local pivot = moves.pieces[zone]
		add(zone, spot, pivot, if pivot then 3 else 2)
	end
	-- Les copies, derrière tout le reste
	for key, pivot in moves.pieces do
		if pivot.zone then
			add(key, big.zones[pivot.zone], pivot, 1)
		end
	end
	return limbs
end

-- Cette méthode permet de bouger les membres d'un grand dessin, sur toutes ses couches, selon la pose du moment.
local function moveLimbs(limbs, zones)
	for _, limb in limbs do
		local move = zones[limb.zone]
		local x, y = BigMoves.place(limb.center, limb.pivot, move)
		limb.image.Position = UDim2.fromOffset((x + MARGIN) * limb.ratio, (y + MARGIN) * limb.ratio)
		limb.image.Size = UDim2.fromOffset(limb.size.X * limb.ratio * move.scale, limb.size.Y * limb.ratio * move.scale)
		limb.image.Rotation = move.turn
	end
end

-- Cette méthode permet de découper les couches d'un dessin : l'image nette devant, la tranche assombrie derrière. Une pile
-- rendue par un dessin précédent ressert. Seule la face avant existe : un volume regarde toujours la caméra. `big` : ses zones,
-- s'il a un moment à jouer (`moves`).
local function takeLayers(name: string, big, moves)
	local free = pool[name]
	if free and #free > 0 then
		local stack = table.remove(free)
		for _, layer in stack.parts do
			layer.Parent = folder
		end
		return stack
	end
	local stack: any = { parts = {}, limbs = {} }
	local pixels = Art.size(name)
	local canvasSize = if moves then pixels + Vector2.new(MARGIN, MARGIN) * 2 else pixels
	-- Ce que la marge ajoute à la taille d'une couche
	stack.grow = Vector2.new(canvasSize.X / pixels.X, canvasSize.Y / pixels.Y)
	for index = 1, LAYERS do
		local part = Paper.part("Layer", Vector3.new(1, 1, 0.05))
		local canvas = Paper.canvas(part, Enum.NormalId.Front, canvasSize.X / 50, canvasSize.Y / 50)
		local color = if index > 1 then EDGE else Color3.new(1, 1, 1)
		if moves then
			local limbs = addZones(canvas, big, moves, color)
			table.move(limbs, 1, #limbs, #stack.limbs + 1, stack.limbs)
		else
			Paper.image(canvas, name, 1).ImageColor3 = color
		end
		part.Parent = folder
		stack.parts[index] = part
	end
	return stack
end

-- Cette méthode permet d'ajouter jambes et bras au feutre lorsqu'un dessin se lève ; `width`, `height` : sa taille.
local function addLimbs(width: number, height: number)
	local limbs = {}
	local thick = math.clamp(height * 0.045, 0.35, 0.9)
	for _, side in { -1, 1 } do
		local leg = ModelKit.new("Limb")
		leg:add({ shape = "tube", size = Vector3.new(height * 0.28, thick, thick), color = ModelKit.INK, name = "Leg" })
		leg:add({
			shape = "ball",
			size = Vector3.new(thick * 2, thick * 1.2, thick * 3),
			color = ModelKit.INK,
			name = "Shoe",
		})
		table.insert(limbs, { kit = leg, side = side, x = side * width * 0.13 })
	end
	return limbs
end

-- Cette méthode permet de faire se lever un dessin fini. Options : `at` (sol), `width`, `height`, `hold` (secondes debout),
-- `flyTo` (altitude où il reste flotter pendant `hold`), `noLegs` (sans jambes), `onBurst` (appelée quand il éclate) ; pour un
-- grand dessin, `big` (son nom) et `onCue` (appelée à chaque temps fort de son moment, avec son centre et son pied).
function PuffView.rise(name: string, options)
	local limbs = if options.flyTo or options.noLegs then {} else addLimbs(options.width, options.height)
	for _, limb in limbs do
		limb.kit.model.Parent = folder
	end
	local moves = options.big and BigMoves.MOVES[options.big]
	local stack = takeLayers(name, options.big and Drawings.BIG_ART[options.big], moves)
	table.insert(puffs, {
		name = name,
		stack = stack,
		layers = stack.parts,
		moves = moves,
		cue = 1,
		limbs = limbs,
		options = options,
		age = 0,
		-- Plus mince pour un grand dessin : ses petits détails détachés (notes, vapeur) deviendraient des blocs noirs
		depth = math.min(options.width, options.height) * (if moves then 0.09 else 0.2),
		-- Surface vraiment dessinée : c'est elle qui cache l'écran, pas le carré de l'image
		area = options.width * options.height * Coverage.solid(name),
	})
end

-- Cette méthode permet de placer un volume selon son âge : couché et plat, puis debout et gonflé, avec un rebond.
local function pose(puff, view)
	local options, camera = puff.options, view.at
	local rise = math.clamp(puff.age / 0.38, 0, 1)
	local eased = 1 - (1 - rise) ^ 3
	local bounce = 1 + 0.28 * math.sin(math.min(puff.age / 0.38, 1.6) * math.pi) * math.max(1 - puff.age * 0.9, 0)
	local joy = math.sin(puff.age * 13) * math.min(puff.age, 0.4) * 0.35

	local lift, slide = math.abs(math.sin(puff.age * 6.5)) * 1.1 * eased, 0
	if puff.moves then
		local act = puff.moves.pose(math.max(puff.age - BigMoves.START, 0))
		joy, lift, slide = act.roll, act.lift, act.slide or 0
		moveLimbs(puff.stack.limbs, act.zones)
	end
	if options.flyTo then
		local climb = math.clamp((puff.age - 0.2) / 0.9, 0, 1)
		lift = options.flyTo * climb * climb * (3 - 2 * climb) + math.sin(clock * 2) * 0.5
	end
	-- À sa taille sur la page, il prend en se levant celle que permet la caméra
	local settled = math.min(puff.age / 0.15, 1)
	local ground = options.at
	if puff.moves then
		local leap = math.clamp((puff.age - 0.06) / (BigMoves.START - 0.06), 0, 1)
		-- Il atterrit près du joueur, puis n'en bouge plus, même si celui-ci s'en va
		if leap < 1 then
			puff.stage = Framing.stage(view, ground, BESIDE, AHEAD)
		end
		ground = ground:Lerp(puff.stage, leap * leap * (3 - 2 * leap))
		lift += math.sin(leap * math.pi) * 5
	end
	puff.ground = ground
	local foot = ground + Vector3.new(0, lift, 0)
	local most = Framing.fit(view, foot, puff.area, options.height, if puff.moves then 1 else MODEST)
	local fit = 1 + (most - 1) * settled
	if puff.moves then
		fit *= 1 + (SMALLER - 1) * settled
	end
	local height, width = options.height * fit, options.width * fit
	-- Sa danse le fait pencher : la marge en tient compte
	local aside, side = Framing.aside(view, foot, width * 0.5 + height * 0.14, puff.side)
	puff.side = side
	local legs = if options.flyTo then 0 elseif options.noLegs then 1.5 * eased else height * 0.2 * eased
	-- Tourné vers la caméra depuis là où il est vraiment : de biais, sa tranche sombre le ferait paraître énorme
	local at = foot + aside * settled + Vector3.new(0, legs, 0)
	local look = Vector3.new(camera.X - at.X, 0, camera.Z - at.Z)
	local yaw = if look.Magnitude > 0.1 then CFrame.lookAt(Vector3.zero, look) else CFrame.new()
	-- Il glisse vers sa gauche à l'écran : la face avant regarde la caméra, donc vers son +X
	local base = CFrame.new(at) * yaw * CFrame.new(slide * fit * eased, 0, 0)
	-- Couché : dos au sol, tête au nord ; debout : face à la caméra
	local tilt = CFrame.Angles(math.rad(90) * (1 - eased), 0, joy)
	local tall, wide = height * bounce, width / math.sqrt(bounce)
	local middle = base * tilt * CFrame.new(0, tall * 0.5 * eased, 0)
	puff.center = middle.Position
	for index, layer in puff.layers do
		local along = (index - 1) / (LAYERS - 1) - 0.5
		-- Le milieu est un peu plus large que les faces : la silhouette s'arrondit
		local swell = 1 + 0.035 * (1 - (along * 2) ^ 2)
		layer.Size = Vector3.new(wide * swell * puff.stack.grow.X, tall * swell * puff.stack.grow.Y, 0.05)
		layer.CFrame = middle * CFrame.new(0, 0, along * puff.depth * fit * eased)
	end

	for _, limb in puff.limbs do
		local swing = math.sin(puff.age * 13 + limb.side) * 0.25
		local hip = base * CFrame.new(limb.x * fit, height * 0.12 * eased, 0) * CFrame.Angles(swing, 0, 0)
		local length = height * 0.28
		local leg, shoe = limb.kit.pieces[1], limb.kit.pieces[2]
		ModelKit.resize(leg, leg.size * fit)
		ModelKit.resize(shoe, shoe.size * fit)
		leg.part.CFrame = hip * CFrame.new(0, -length * 0.5 + 0.2 * fit, 0) * ModelKit.UPRIGHT
		shoe.part.CFrame = hip * CFrame.new(0, -length + 0.4 * fit, -0.3 * fit)
	end
end

-- Cette méthode permet de retirer un volume lorsqu'il éclate ou que la page tourne.
local function destroy(puff)
	pool[puff.name] = pool[puff.name] or {}
	table.insert(pool[puff.name], puff.stack)
	for _, layer in puff.layers do
		layer.Parent = nil
	end
	for _, limb in puff.limbs do
		limb.kit.model:Destroy()
	end
end

-- Cette méthode permet d'annoncer les temps forts du moment d'un grand dessin lorsque leur heure est passée.
local function announce(puff)
	local cue = puff.moves and puff.moves.cues[puff.cue]
	if cue and puff.age >= BigMoves.START + cue.at then
		puff.cue += 1
		if puff.options.onCue then
			puff.options.onCue(cue, puff.center, puff.ground)
		end
	end
end

-- Cette méthode permet d'animer tous les volumes à chaque image ; `view` : la caméra et le joueur (voir Framing). `isInWay(pied, demi-largeur,
-- hauteur)` : un dessin levé cache quelqu'un qu'on doit voir ; il éclate aussitôt.
function PuffView.step(dt: number, view, isInWay: ((Vector3, number, number) -> boolean)?)
	clock += dt
	for index = #puffs, 1, -1 do
		local puff = puffs[index]
		puff.age += dt
		local options = puff.options
		local isBothering = isInWay ~= nil
			and not puff.moves
			and not options.flyTo
			and isInWay(options.at, options.width * 0.5, options.height * 1.2)
		if puff.age >= options.hold or isBothering then
			local at = puff.center or puff.options.at
			destroy(puff)
			table.remove(puffs, index)
			if puff.options.onBurst then
				puff.options.onBurst(at)
			end
		else
			pose(puff, view)
			announce(puff)
		end
	end
end

return PuffView
