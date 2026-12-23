-- Le silo de Mamie Bombe, gris dès le début, avec ses repères : il ne se colorie pas au pinceau, c'est elle qui le peint. Une fois son bras
-- retrouvé, elle y trace son esquisse sous les yeux du joueur, à grands jets de bombe ; plus tard, elle la peint. Vu par son seul joueur.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local SiloModel = require(Shared:WaitForChild("Models"):WaitForChild("SiloModel"))
local Story = require(Shared:WaitForChild("Story"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))

local WOOD = Color3.fromRGB(235, 178, 112)
local SPOT = Layout.SILO
local BASE = CFrame.new(SPOT.x, Layout.GROUND_Y, SPOT.z) * CFrame.Angles(0, math.rad(SPOT.turn), 0)
-- Quêtes rendues à Mamie qu'il faut pour que l'esquisse soit là, puis la fresque
local SKETCH_AFTER, MURAL_AFTER = 2, 3
-- Elle fête d'abord son bras, puis trace ; une giclée tous les `SPRAY_EVERY`
local WAIT_SECONDS, TRACE_SECONDS, SPRAY_EVERY = 2.3, 3, 0.07
-- Bords de la fresque, en pixels du dessin
local LEFT, TOP, RIGHT, BOTTOM = 211, 321, 815, 900
-- La fresque : sa récompense s'envole d'abord, puis un jet tous les `JET_EVERY` ; une tache met `GROW_SECONDS` à s'étaler, sa coulure
-- `RUN_SECONDS` à descendre de `RUN_TALL` pixels. Pour la dernière, Mamie lance sa bombe : elle s'élance, puis la bombe vole
local HOLD_SECONDS, JET_EVERY, GROW_SECONDS = 1.1, 0.29, 0.4
local RUN_SECONDS, RUN_TALL = 1.1, 170
local WINDUP_SECONDS, FLY_SECONDS, DRIP_SECONDS, SHAKE_SECONDS = 0.33, 0.45, 0.7, 0.55
-- Part du dégradé qui se voit (Paper, BLOT)
local EDGE = 0.955
-- Le joueur assez près pour regarder Mamie peindre
local WATCHED = 85

local SiloView = {}
local sketch: UIGradient, pixelAt: (number, number) -> Vector3
-- Âge du tracé (nil : rien en cours), et de la prochaine giclée
local age: number?, nextSpray, isDone = nil, 0, false
-- Même chose pour la fresque ; `jet` : dernière tache lancée ; `hitAt` : âge auquel la bombe s'écrase, nil avant
local mural: any
local muralAge: number?, jet, hitAt, isPainted = nil, 0, nil :: number?, false
local silo, thrown
local thrownFrom: Vector3?

-- Cette méthode permet de dévoiler l'esquisse, de 0 à 1 : le dégradé court sur toute la façade, plus large que la fresque.
local function show(amount: number)
	local from, to = (LEFT - 100) / 860, (RIGHT - 100) / 860
	Paper.wipe(sketch, if amount <= 0 then 0 elseif amount >= 1 then 1 else from + (to - from) * amount)
end

-- Cette méthode permet de poser le coin de Mamie : la caisse où elle se perche, et ses bombes vides autour.
local function buildCorner()
	local home = Layout.CHARACTERS.mamie
	local base = CFrame.new(home.x, Layout.GROUND_Y, home.z) * CFrame.Angles(0, math.rad(8), 0)
	local kit = ModelKit.new("MamieCorner")
	-- Un peu en arrière : elle se tient au bord, et ses chaussures passent devant
	kit:add({
		shape = "box",
		size = Vector3.new(7.4, 2.3, 4.4),
		at = base * CFrame.new(0, 1.15, -1.4),
		color = WOOD,
		outline = 0.24,
		name = "Crate",
	})
	for _, y in { 0.62, 1.68 } do
		kit:add({
			shape = "box",
			size = Vector3.new(7.5, 0.16, 4.5),
			at = base * CFrame.new(0, y, -1.4),
			color = ModelKit.INK,
			name = "Slat",
		})
	end
	-- Debout, debout, et une qui a roulé
	for index, can in
		{
			{ at = CFrame.new(5, 1.1, 0.4) * ModelKit.UPRIGHT },
			{ at = CFrame.new(6.6, 1.1, -0.8) * ModelKit.UPRIGHT },
			{ at = CFrame.new(-5.4, 0.7, 1) * CFrame.Angles(0, 0.5, 0) },
		}
	do
		kit:add({
			shape = "tube",
			size = Vector3.new(2.2, 1.4, 1.4),
			at = base * can.at,
			color = ModelKit.PAINTS[index],
			outline = 0.18,
			name = "Can",
		})
		kit:add({
			shape = "tube",
			size = Vector3.new(0.7, 0.8, 0.8),
			at = base * can.at * CFrame.new(1.4, 0, 0),
			color = Color3.new(1, 1, 1),
			outline = 0.14,
			name = "Nozzle",
		})
	end
	kit.model.Parent = workspace
end

-- Cette méthode permet de connaître la place et la taille de la fresque lorsque rien ne doit la couvrir à l'écran.
function SiloView.box(): (CFrame, Vector3)
	local low, high = pixelAt(LEFT, BOTTOM), pixelAt(RIGHT, TOP)
	return BASE * CFrame.new(low:Lerp(high, 0.5)), Vector3.new(high.X - low.X, high.Y - low.Y, 0.1)
end

-- Cette méthode permet de poser le silo, penché de `lean` radians quand la bombe le secoue.
local function place(lean: number)
	for _, piece in silo.pieces do
		piece.part.CFrame = BASE * CFrame.Angles(0, 0, lean) * piece.offset
	end
end

-- Cette méthode permet de fabriquer la bombe que Mamie lancera.
local function buildCan()
	thrown = ModelKit.new("MamieCan")
	thrown:add({
		shape = "tube",
		size = Vector3.new(3.4, 2, 2),
		color = ModelKit.PAINTS[1],
		outline = 0.24,
		name = "Can",
	})
	thrown:add({
		shape = "tube",
		size = Vector3.new(0.9, 1.1, 1.1),
		at = CFrame.new(2.1, 0, 0),
		color = Color3.new(1, 1, 1),
		outline = 0.18,
		name = "Nozzle",
	})
end

-- Cette méthode permet de montrer la fresque finie.
local function finishMural()
	mural.whole.Visible = true
	for index, blob in mural.blobs do
		blob.image:Destroy()
		mural.runs[index].frame:Destroy()
	end
	table.clear(mural.blobs)
	table.clear(mural.runs)
	-- Ses traits couvrent ceux de l'esquisse, qui dépasserait
	show(0)
end

-- Cette méthode permet de faire couler les trois coulures du bas, de 0 (rien) à 1.
local function drip(amount: number)
	local low = mural.dripsTop + (mural.dripsLow - mural.dripsTop) * amount
	for _, part in mural.drips do
		local tall = math.clamp(low - part.top, 0, part.bottom - part.top)
		local image = part.image
		image.Visible = tall > 0
		image.Size = UDim2.fromOffset(image.Size.X.Offset, tall)
		image.ImageRectSize = Vector2.new(image.ImageRectSize.X, math.max(tall, 0.01))
	end
end

-- Cette méthode permet de dresser le silo lorsque le client démarre.
function SiloView.start()
	buildCorner()
	silo, sketch, pixelAt, mural = SiloModel.build(SPOT.width)
	place(0)
	buildCan()
	-- Un seul mur invisible : la caméra bondirait sur le joueur derrière une pièce visible et solide
	local wall = Instance.new("Part")
	wall.Name = "Collider"
	wall.Size = Vector3.new(SPOT.width * 0.8, 30, 11)
	wall.CFrame = BASE * CFrame.new(0, 15, 0)
	wall.Transparency = 1
	wall.Anchored = true
	wall.CanTouch = false
	wall.CanQuery = false
	wall.CastShadow = false
	wall.Parent = silo.model
	show(0)
	silo.model.Parent = workspace
end

-- Cette méthode permet de mettre le silo au point où en est Mamie. `silent` : déjà gagné au chargement ; sinon, elle trace devant nous.
function SiloView.setQuest(id: string, silent: boolean)
	local done = Story.progress("mamie", id)
	if done >= MURAL_AFTER and not isPainted then
		isPainted, isDone, age = true, true, nil
		if silent then
			finishMural()
			drip(1)
		else
			show(1)
			muralAge, jet, nextSpray = -HOLD_SECONDS, 0, 0
		end
		return
	end
	if done < SKETCH_AFTER or isDone then
		return
	end
	isDone = true
	if silent then
		show(1)
	else
		age, nextSpray = -WAIT_SECONDS, 0
	end
end

-- Cette méthode permet de savoir si Mamie est en train de tracer ou de peindre : rien ne doit couvrir le silo.
function SiloView.isBusy(): boolean
	return age ~= nil or muralAge ~= nil
end

-- Cette méthode permet de savoir si le joueur, en `from`, regarde Mamie à l'œuvre : ce qui se dresse sur la page la cacherait.
function SiloView.isWatched(from: Vector3?): boolean
	return SiloView.isBusy() and from ~= nil and (from - BASE.Position).Magnitude < WATCHED
end

-- Cette méthode permet de situer dans le monde le milieu d'une tache.
local function blobAt(index: number): Vector3
	local blob = mural.blobs[index]
	return BASE * pixelAt(blob.x, blob.y)
end

-- Cette méthode permet d'étaler une tache et sa coulure fraîche, `t` secondes après le jet.
local function spread(index: number, t: number)
	local blob, run = mural.blobs[index], mural.runs[index]
	blob.image.Visible = t > 0
	if t <= 0 then
		return
	end
	local grown = math.min(t / GROW_SECONDS, 1)
	-- Elle dépasse un peu, puis se reprend, comme une éclaboussure
	local radius = blob.radius * (1 - (1 - grown) ^ 3 + 0.12 * math.sin(grown * math.pi))
	blob.gradient.Scale = radius * 2 / EDGE
	local flow = math.clamp((t - 0.12) / RUN_SECONDS, 0, 1)
	local fade = math.clamp((flow - 0.7) / 0.3, 0, 1)
	-- Rien ne coule sur le visage : c'est lui qu'on regarde
	run.frame.Visible = flow > 0 and flow < 1 and index < #mural.blobs
	run.frame.Size = UDim2.fromOffset(run.frame.Size.X.Offset, RUN_TALL * (1 - (1 - flow) ^ 2))
	run.frame.BackgroundTransparency, run.edge.Transparency = fade, fade
end

-- Cette méthode permet de faire jaillir la peinture de la bombe de Mamie vers la tache `index`.
local function spray(index: number, from: () -> Vector3)
	local goal = blobAt(index)
	for _ = 1, 3 do
		local spot = goal + Vector3.new(math.random() * 6 - 3, math.random() * 6 - 3, 0)
		Effects.drop(from(), function()
			return spot
		end, ModelKit.PAINTS[math.random(1, 3)], 0.22, 2, 1 + math.random() * 1.1)
	end
	Audio.play("stroke", 0.75 + math.random() * 0.4)
end

-- Cette méthode permet de faire voler la bombe de Mamie jusqu'au milieu de la fresque, `t` de 0 à 1.
local function throw(t: number, from: Vector3)
	local at = from:Lerp(blobAt(#mural.blobs), t) + Vector3.new(0, 4 * 5 * t * (1 - t), 0)
	local pose = CFrame.new(at) * CFrame.Angles(t * 5, 0, t * 17)
	for _, piece in thrown.pieces do
		piece.part.CFrame = pose * piece.offset
	end
	thrown.model.Parent = workspace
end

-- Cette méthode permet de peindre la fresque à chaque image : les jets, la bombe lancée, le visage qui apparaît, puis les coulures du bas. `act` :
-- fait jouer un geste à Mamie.
local function stepMural(dt: number, from: () -> Vector3, act: (string) -> ())
	local now = (muralAge :: number) + dt
	muralAge = now
	local jets = #mural.blobs - 1
	local throwAt = jets * JET_EVERY
	if now < 0 then
		return
	end
	if jet < jets and now >= jet * JET_EVERY then
		jet += 1
		act("spray")
		Audio.play("splash", 1 + jet * 0.07)
	end
	if now < throwAt and now >= nextSpray then
		nextSpray = now + 0.035
		spray(jet, from)
	end
	for index = 1, jets do
		-- La peinture met un instant à traverser
		spread(index, now - (index - 1) * JET_EVERY - 0.16)
	end
	if now >= throwAt and jet == jets then
		jet += 1
		act("throw")
		Audio.play("rise", 0.8)
	end
	local fly = (now - throwAt - WINDUP_SECONDS) / FLY_SECONDS
	if fly >= 0 and fly < 1 then
		local start = thrownFrom or from()
		thrownFrom = start
		throw(fly, start)
	elseif fly >= 1 and not hitAt then
		hitAt = now
		thrown.model:Destroy()
		local at = blobAt(jet)
		Audio.play("bass", 1.2)
		Audio.play("cheer")
		Effects.burst(at, { ModelKit.GOLD, ModelKit.PAINTS[1], ModelKit.PAINTS[2], Color3.new(1, 1, 1) }, 40, 15)
		-- Sous le visage qui apparaît, et devant le socle
		Effects.label(at + BASE.ZVector * 9 - BASE.XVector * 6 - Vector3.new(0, 11, 0), "SPLAT!", ModelKit.GOLD, true)
	end
	if not hitAt then
		return
	end
	local after = now - hitAt
	spread(jet, after + 0.01)
	place(0.035 * math.sin(after * 34) * math.max(1 - after / SHAKE_SECONDS, 0))
	drip(math.clamp((after - 0.15) / DRIP_SECONDS, 0, 1))
	if after >= math.max(GROW_SECONDS + RUN_SECONDS, DRIP_SECONDS + 0.15) then
		muralAge = nil
		place(0)
		finishMural()
	end
end

-- Cette méthode permet de tracer l'esquisse, puis de peindre la fresque, à chaque image ; `from` : la bombe de Mamie ; `act` : voir stepMural.
function SiloView.step(dt: number, from: () -> Vector3, act: (string) -> ())
	if muralAge then
		stepMural(dt, from, act)
		return
	end
	if not age then
		return
	end
	age += dt
	local t = math.clamp(age / TRACE_SECONDS, 0, 1)
	show(t)
	if age >= 0 and age >= nextSpray and t < 1 then
		nextSpray = age + SPRAY_EVERY
		-- La peinture monte et descend le long du bord qui avance
		local sweep = 0.5 + 0.5 * math.sin(age * 9)
		local goal = BASE * pixelAt(LEFT + (RIGHT - LEFT) * t, TOP + (BOTTOM - TOP) * sweep)
		Effects.drop(from(), function()
			return goal
		end, ModelKit.PAINTS[1], 0.25, 2, 1.1)
		if math.random() < 0.3 then
			Audio.play("stroke", 0.8 + math.random() * 0.5)
		end
	end
	if t >= 1 then
		age = nil
		Audio.play("cheer")
	end
end

return SiloView
