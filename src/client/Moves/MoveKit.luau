-- Boîte à outils des coups : ce qui vole, les traits au feutre, les taches au sol, et le passage entre l'écran et le monde. Les modèles
-- sont construits une fois puis repris. Aucun coup en particulier n'est connu ici (voir les familles, à côté).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))

local Client = script.Parent.Parent
local DrawingView = require(Client:WaitForChild("DrawingView"))
local MoveModels = require(script.Parent:WaitForChild("MoveModels"))

local MoveKit = {}

local folder = Instance.new("Folder")
folder.Name = "Moves"
folder.Parent = workspace

-- Distance à la caméra (studs) sous laquelle ce qui vole rapetisse
local CLOSE = 42
local FAR = CFrame.new(0, -500, 0)
-- Taches au sol gardées à la fois, trait d'encre qui les borde (studs), et temps qu'elles mettent à s'effacer
local STAMPS, STAMP_RIM, STAMP_FADE = 64, 0.5, 0.35

local clock = 0
local flights, pool, later, runs, stamps = {}, {}, {}, {}, {}
local stampCursor = 0

-- Cette méthode permet de faire quelque chose dans `delay` secondes.
function MoveKit.after(delay: number, action: () -> ())
	table.insert(later, { at = clock + delay, action = action })
end

-- Cette méthode permet de faire vivre un effet à chaque image, tant que `step(age, dt, isCut)` renvoie vrai ; `isCut` : la page se
-- tourne, il doit finir tout de suite.
function MoveKit.run(step: (number, number, boolean) -> boolean)
	table.insert(runs, { step = step, age = 0, isCut = false })
end

-- Cette méthode permet d'arrêter ce qui dure lorsque la page se tourne.
function MoveKit.cut()
	for _, run in runs do
		run.isCut = true
	end
end

-- Cette méthode permet de réduire ce qui passe tout près de la caméra : il n'y paraît jamais plus gros qu'à `CLOSE` studs, sinon il
-- boucherait la vue. Renvoie une échelle, 1 au plus.
function MoveKit.slim(at: Vector3): number
	local camera = workspace.CurrentCamera.CFrame
	return math.clamp((at - camera.Position):Dot(camera.LookVector) / CLOSE, 0.3, 1)
end

-- Cette méthode permet de prendre un modèle dans la réserve (MoveModels), ou de le construire.
function MoveKit.take(name: string, color: Color3)
	local key = name .. color:ToHex()
	pool[key] = pool[key] or {}
	local kit = table.remove(pool[key]) or MoveModels[name](color)
	kit.key = key
	kit.model.Parent = folder
	return kit
end

-- Cette méthode permet de rendre un modèle lorsqu'il a fini de servir.
function MoveKit.give(kit)
	kit.model.Parent = nil
	table.insert(pool[kit.key], kit)
end

-- Cette méthode permet de poser un modèle entier ; `scale` : sa taille, `stretch` : étiré le long de sa course (1 : normal), `joints` :
-- déplacement de chaque groupe de pièces (la mâchoire de Krok).
function MoveKit.place(kit, frame: CFrame, scale: number, stretch: number?, joints: { [string]: CFrame }?)
	local long = stretch or 1
	local thin = 1 / math.sqrt(long)
	for _, piece in kit.pieces do
		if kit.scale ~= scale or kit.long ~= long then
			ModelKit.resize(piece, piece.size * Vector3.new(thin, thin, long) * scale)
		end
		local joint = joints and joints[piece.group]
		local offset = if joint then joint * piece.offset else piece.offset
		piece.part.CFrame = frame * CFrame.new(offset.Position * scale) * offset.Rotation
	end
	kit.scale, kit.long = scale, long
end

-- Cette méthode permet de lancer un objet. Options : `model`, `color`, `from` et `to()` (la cible peut bouger), ou `path(t)` ; `delay`,
-- `seconds`, `height` de la cloche, `stretch`, `scale(t)`, `up(at)` : ce qu'il montre à la caméra, `turn` : son orientation si elle ne
-- suit pas sa course, `spin` (tours dans le plan de l'écran), `flip` (tours sur lui-même, comme une pièce), `stay` : secondes planté là
-- où il est tombé, `joints(t, late)`, `onLand`.
function MoveKit.launch(options)
	table.insert(flights, { options = options, age = -(options.delay or 0), last = options.from })
end

-- Cette méthode permet de faire avancer un objet lancé ; renvoie faux quand il a fini.
local function stepFlight(flight, dt: number): boolean
	local options = flight.options
	flight.age += dt
	if flight.age < 0 then
		return true
	end
	flight.kit = flight.kit or MoveKit.take(options.model, options.color)
	local t = math.min(flight.age / options.seconds, 1)
	local late = math.max(flight.age - options.seconds, 0)
	if t < 1 or not flight.hasLanded then
		local at = if options.path
			then options.path(t)
			else options.from:Lerp(options.to(), t) + Vector3.new(0, options.height * 4 * t * (1 - t), 0)
		local way = at - (flight.last or at)
		if way.Magnitude > 0.05 then
			local up = if options.up then options.up(at) else Vector3.yAxis
			flight.turn = CFrame.lookAt(Vector3.zero, way, up)
		end
		flight.last = at
	end
	local turn = options.turn or flight.turn or CFrame.new()
	if options.spin or options.flip then
		turn *= CFrame.Angles(0, (options.flip or 0) * t * math.pi * 2, (options.spin or 0) * t * math.pi * 2)
	elseif late > 0 then
		-- Planté, il vibre
		turn *= CFrame.Angles(0.25 * math.sin(late * 45) * math.max(1 - late * 4, 0), 0, 0)
	end
	local scale = if options.scale then options.scale(t) else 1
	if not options.path then
		scale *= MoveKit.slim(flight.last)
	end
	local joints = if options.joints then options.joints(t, late) else nil
	MoveKit.place(flight.kit, CFrame.new(flight.last) * turn, scale, options.stretch, joints)
	if t < 1 then
		return true
	end
	if not flight.hasLanded then
		flight.hasLanded = true
		if options.onLand then
			options.onLand()
		end
	end
	if late < (options.stay or 0) then
		return true
	end
	MoveKit.give(flight.kit)
	return false
end

-- Cette méthode permet de prendre `count` segments de feutre, cernés d'encre, à placer un par un avec `MoveKit.segment`.
function MoveKit.takeLine(count: number)
	local key = `line{count}`
	pool[key] = pool[key] or {}
	local kit = table.remove(pool[key])
	if not kit then
		kit = ModelKit.new("Line")
		for _ = 1, count do
			kit:add({ shape = "tube", size = Vector3.one, color = Color3.new(1, 1, 1), outline = 0.14 })
		end
		kit.key, kit.count = key, count
	end
	for _, piece in kit.pieces do
		piece.part.CFrame = FAR
	end
	kit.model.Parent = folder
	return kit
end

-- Cette méthode permet de tendre un segment entre deux points ; sans `to`, il se cache ; `isLit` : il brille (l'éclair).
function MoveKit.segment(
	kit,
	index: number,
	from: Vector3?,
	to: Vector3?,
	thick: number?,
	color: Color3?,
	isLit: boolean?
)
	local fill, line = kit.pieces[index * 2 - 1], kit.pieces[index * 2]
	if not from or not to or (to - from).Magnitude < 0.02 then
		fill.part.CFrame, line.part.CFrame = FAR, FAR
		return
	end
	-- Comme ce qui vole, un trait ne grossit pas tout près de la caméra : les bras de Tako barraient l'écran
	local wide = (thick or 0.5) * MoveKit.slim((from + to) / 2)
	-- Il mord un peu sur le suivant : pas de jour dans les coudes
	local size = Vector3.new((to - from).Magnitude + wide * 0.7, wide, wide)
	local way = to - from
	local up = if math.abs(way.Unit.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
	local frame = CFrame.lookAt((from + to) / 2, to, up) * ModelKit.FORWARD
	ModelKit.resize(fill, size)
	ModelKit.resize(line, size + Vector3.one * math.min(0.3, wide * 0.4))
	fill.part.CFrame, line.part.CFrame = frame * fill.offset, frame * line.offset
	fill.part.Material = if isLit then Enum.Material.Neon else Enum.Material.SmoothPlastic
	if color then
		fill.part.Color = color
	end
end

-- Cette méthode permet de fabriquer un disque posé à plat, inerte.
local function flatDisc(color: Color3): Part
	local part = ModelKit.blob(1)
	part.Name = "Stamp"
	part.Transparency = 0
	part.Color = color
	return part
end

-- Cette méthode permet de laisser une tache de peinture au sol, sous les dessins, cernée d'encre : les bords de deux taches qui se
-- touchent se fondent en un seul trait. Elle s'efface en rétrécissant après `seconds`.
function MoveKit.stamp(x: number, z: number, diameter: number, color: Color3, seconds: number)
	stampCursor = stampCursor % STAMPS + 1
	local stamp = stamps[stampCursor]
	if not stamp then
		stamp = { fill = flatDisc(color), rim = flatDisc(ModelKit.INK) }
		stamps[stampCursor] = stamp
	end
	stamp.x, stamp.z, stamp.diameter, stamp.age, stamp.seconds = x, z, diameter, 0, seconds
	stamp.fill.Color = color
	stamp.fill.Parent, stamp.rim.Parent = folder, folder
end

-- Cette méthode permet d'animer une tache au sol : elle claque, tient, puis s'efface.
local function stepStamp(stamp, dt: number)
	if not stamp.age then
		return
	end
	stamp.age += dt
	local open = math.min(stamp.age / 0.1, 1)
	local left = math.clamp((stamp.seconds - stamp.age) / STAMP_FADE, 0, 1)
	if left <= 0 then
		stamp.age = nil
		stamp.fill.Parent, stamp.rim.Parent = nil, nil
		return
	elseif open == 1 and left == 1 and stamp.isStill then
		return
	end
	stamp.isStill = open == 1 and left == 1
	local wide = stamp.diameter * open * left
	stamp.fill.Size = Vector3.new(0.02, wide, wide)
	stamp.rim.Size = Vector3.new(0.02, wide + STAMP_RIM * 2 * left, wide + STAMP_RIM * 2 * left)
	local ground = Layout.groundAt(stamp.x, stamp.z)
	-- Au-dessus du papier, sous la feuille du grand dessin et celles des petits (DrawingView)
	stamp.fill.CFrame = CFrame.new(stamp.x, ground + 0.035, stamp.z) * ModelKit.UPRIGHT
	stamp.rim.CFrame = CFrame.new(stamp.x, ground + 0.015, stamp.z) * ModelKit.UPRIGHT
end

-- Cette méthode permet de situer le milieu d'un dessin touché, un peu au-dessus de la page.
function MoveKit.target(index: number): Vector3
	return DrawingView.heart(index) + Vector3.new(0, 0.8, 0)
end

-- Cette méthode permet de connaître la droite de la caméra, à plat.
function MoveKit.right(): Vector3
	local right = workspace.CurrentCamera.CFrame.RightVector
	return Vector3.new(right.X, 0, right.Z).Unit
end

-- Cette méthode permet de montrer un modèle de profil à la caméra : son axe X va vers la droite de l'écran, ou vers la gauche si
-- `side` est négatif.
function MoveKit.profile(side: number?): CFrame
	local turned = workspace.CurrentCamera.CFrame.Rotation
	return if (side or 1) < 0 then turned * CFrame.Angles(0, math.pi, 0) else turned
end

-- Cette méthode permet de tourner une image plate (face avant) vers la caméra, son axe X le long de `way` vu à l'écran.
function MoveKit.card(at: Vector3, way: Vector3): CFrame
	local camera = workspace.CurrentCamera.CFrame
	local angle = math.atan2(way:Dot(camera.UpVector), way:Dot(camera.RightVector))
	return CFrame.new(at) * camera.Rotation * CFrame.Angles(0, 0, angle) * CFrame.Angles(0, math.pi, 0)
end

-- Cette méthode permet de trouver le point du monde vu à un endroit de l'écran (pixels), à `depth` studs de la caméra.
function MoveKit.behind(pixel: Vector2, depth: number): Vector3
	local camera = workspace.CurrentCamera
	local ray = camera:ViewportPointToRay(pixel.X, pixel.Y)
	return ray.Origin + ray.Direction * (depth / ray.Direction:Dot(camera.CFrame.LookVector))
end

-- Cette méthode permet de relier deux points par l'écran : aux instants `t` de 0 à 1, entre `from` et `to` (chacun { pixel, depth }). La
-- caméra peut bouger, le trajet reste sous les yeux du joueur.
function MoveKit.across(from, to, t: number, bend: number): Vector3
	local pixel = from.pixel:Lerp(to.pixel, t)
	pixel += Vector2.new(bend * 4 * t * (1 - t) * workspace.CurrentCamera.ViewportSize.Y, 0)
	return MoveKit.behind(pixel, from.depth + (to.depth - from.depth) * t)
end

-- Cette méthode permet de connaître la place à l'écran d'un point du monde : { pixel, depth }.
function MoveKit.seen(at: Vector3)
	local point = workspace.CurrentCamera:WorldToViewportPoint(at)
	return { pixel = Vector2.new(point.X, point.Y), depth = math.max(point.Z, 1) }
end

-- Cette méthode permet d'avancer tout ce qui bouge à chaque image.
function MoveKit.step(dt: number)
	clock += dt
	for at = #later, 1, -1 do
		local due = later[at]
		if clock >= due.at then
			table.remove(later, at)
			due.action()
		end
	end
	for at = #flights, 1, -1 do
		if not stepFlight(flights[at], dt) then
			table.remove(flights, at)
		end
	end
	for at = #runs, 1, -1 do
		local run = runs[at]
		run.age += dt
		if not run.step(run.age, dt, run.isCut) then
			table.remove(runs, at)
		end
	end
	for _, stamp in stamps do
		stepStamp(stamp, dt)
	end
end

return MoveKit
