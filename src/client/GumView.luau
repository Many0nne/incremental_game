-- La gomme à l'écran : un autocollant debout, face à la caméra, qui grossit avec son ventre et se remplit de couleur par le bas. Son
-- état arrive avec les dessins (DrawingView.gum), ses gestes par l'événement "gum" (server/Gum). Ce module ne décide de rien.
-- Chaque page peut avoir la sienne ; seule se montre celle de la page où est le joueur, les autres l'attendent.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Balance = require(Shared:WaitForChild("Balance"))
local Drawings = require(Shared:WaitForChild("Drawings"))
local Framing = require(Shared:WaitForChild("Framing"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local DrawingView = require(script.Parent:WaitForChild("DrawingView"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local GumPoses = require(script.Parent:WaitForChild("GumPoses"))
local MarkView = require(script.Parent:WaitForChild("MarkView"))
local TroopView = require(script.Parent:WaitForChild("TroopView"))

local GumView = {}

local settings = Balance.gum
local WHITE = Color3.new(1, 1, 1)
local PINK = Color3.fromRGB(255, 94, 174)
local SWEAT = Color3.fromRGB(150, 214, 255)
-- Teinte quand elle clignote : multiplie celles de l'image. Plus rouge, on ne lisait plus son ventre
local ALARM = Color3.fromRGB(255, 150, 150)
-- Ventre à partir duquel elle change de corps : maigre, puis ballon
local PLUMP = 0.22
-- Au-delà de cette part de couleur, elle panique
local PANIC = 0.65
-- Une fois finie, repartie ou emportée, elle reste affichée ce temps-là en attendant l'événement qui dit comment
local GRACE = 0.4
-- Distance à la caméra (studs) sous laquelle elle rapetisse, et au-delà de laquelle elle grandit, un peu : on la repère de l'autre bout
-- de la page
local CLOSE, FAR, MOST = 40, 55, 1.4
-- Première rencontre, joueur qui ne la touche pas : secondes avant qu'un anneau d'or la montre, tous les combien, puis avant la consigne
local SHOW_AFTER, SHOW_EVERY, TELL_AFTER = 6, 2.5, 12
-- Quand le joueur passe derrière elle, elle se laisse voir au travers
local VEIL = 0.35

local folder = Instance.new("Folder")
folder.Name = "Gum"
folder.Parent = workspace

local clock = 0
local sticker: any = nil
local gum = {
	x = 0,
	z = 0,
	-- Taille affichée, qui rattrape celle de son ventre, et part de couleur affichée
	tall = 0,
	level = 0,
	facing = 1,
	turn = 1,
	veil = 0,
	act = nil :: any,
	state = "none",
	stateAt = 0,
	seconds = 0,
	sweatAt = 0,
	walkedAt = -1,
	hitAt = -1,
	-- Il l'a déjà peinte : il sait ; et depuis quand celle-ci est là
	isKnown = false,
	landedAt = 0,
	showAt = 0,
	isFat = false,
	goalLevel = 0,
	-- Dernière nouvelle lue (voir DrawingView, noteGum)
	told = 0,
}

-- Cette méthode permet de fabriquer un corps (maigre ou gonflé) : son trait, et par-dessus sa couleur, dévoilée depuis les pieds.
local function newBody(canvas: SurfaceGui, name: string)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.Parent = canvas
	local line = Paper.image(frame, `gommes/{name}_trait`, 1)
	local tank = Instance.new("Frame")
	tank.Name = "Tank"
	tank.AnchorPoint = Vector2.new(0, 1)
	tank.Position = UDim2.fromScale(0, 1)
	tank.BackgroundTransparency = 1
	tank.ClipsDescendants = true
	tank.ZIndex = 2
	tank.Parent = frame
	local fill = Paper.image(tank, `gommes/{name}_rempli`, 1)
	fill.AnchorPoint = Vector2.new(0, 1)
	fill.Position = UDim2.fromScale(0, 1)
	return { frame = frame, line = line, tank = tank, fill = fill, box = Art.box(`gommes/{name}_rempli`) }
end

-- Cette méthode permet de fabriquer la gomme la première fois qu'elle vient ; elle ressert ensuite.
local function build()
	local part = Paper.part("Sticker", Vector3.new(1, 1, 0.05))
	local canvas = Paper.canvas(part, Enum.NormalId.Front, 512 / 24, 512 / 24)
	local shadow = ModelKit.blob(4)
	return {
		part = part,
		shadow = shadow,
		thin = newBody(canvas, "gomme_maigre"),
		fat = newBody(canvas, "gomme_gonflee"),
	}
end

-- Cette méthode permet de lancer un de ses gestes.
local function act(name: string, onEnd: ((Vector3) -> ())?)
	gum.act = { name = name, from = clock, seconds = GumPoses.SECONDS[name], onEnd = onEnd, cue = 0 }
end

-- Cette méthode permet de situer le milieu de son corps, d'où partent gouttes et mots.
local function middle(): Vector3
	return Vector3.new(gum.x, Layout.groundAt(gum.x, gum.z) + gum.tall * 0.5, gum.z)
end

-- Cette méthode permet de situer un mot à côté d'elle : au-dessus, les jauges le cachaient dès qu'elle était loin.
local function beside(): Vector3
	return middle() + workspace.CurrentCamera.CFrame.RightVector * gum.tall * 1.4 - Vector3.new(0, gum.tall * 0.2, 0)
end

-- Cette méthode permet de situer ses pieds.
local function feet(): Vector3
	return Vector3.new(gum.x, Layout.groundAt(gum.x, gum.z), gum.z)
end

-- Cette méthode permet de la tourner vers un point de la page.
local function face(x: number)
	local across = (x - gum.x) * workspace.CurrentCamera.CFrame.RightVector.X
	if math.abs(across) > 0.3 then
		gum.facing = if across > 0 then 1 else -1
	end
end

-- Cette méthode permet de montrer une bouchée : elle claque des dents, le dessin sursaute, sa peinture lui file dans la gueule.
local function onBite(index: number)
	act("bite")
	local prey = DrawingView.drawings[index]
	if not prey then
		return
	end
	local from, color = DrawingView.heart(index), DrawingView.color(index)
	face(from.X)
	DrawingView.jolt(index)
	MarkView.put(index, "bite", ModelKit.PAGE, 0.12)
	Audio.play("bass", 1.7 + math.random() * 0.3)
	for order = 1, 5 do
		local spread = Vector3.new(math.random() * 5 - 2.5, 0.3, math.random() * 5 - 2.5)
		Effects.drop(from + spread, middle, color, 0.22 + 0.05 * order, 1.5 + math.random() * 2, 0.8)
	end
end

-- Cette méthode permet de réagir à ce que le serveur annonce d'elle (voir server/Gum) ; `playerId` : notre joueur.
function GumView.onEvent(event, playerId: number)
	if event.act == "land" then
		gum.x, gum.z = event.x, event.z
		gum.tall, gum.level, gum.isFat, gum.state = GumPoses.height(0), 0, false, "fall"
		act("fall")
		Audio.play("rise", 0.7)
		gum.act.playerId = playerId
	elseif event.act == "bite" then
		onBite(event.index)
	elseif event.act == "poke" then
		-- Son pinceau l'a frôlée : il a compris. La troupe, elle, peut s'y mettre sans lui
		gum.isKnown = true
		act("startle")
		Audio.play("rise", 1.9)
		Effects.burst(middle(), { SWEAT, WHITE }, 6, 5)
	elseif event.act == "dash" then
		act("dash")
		Audio.play("rise", 1.5)
	elseif event.act == "left" then
		act("left")
	end
end

-- Cette méthode permet de la faire éclater lorsque son dernier coup de pinceau tombe ; `onBurst(where)` : à l'instant où ça gicle.
function GumView.burst(onBurst: (Vector3) -> ())
	Audio.play("rise", 0.9)
	act("burst", function(at: Vector3)
		Effects.burst(at, { ModelKit.PAINTS[1], ModelKit.PAINTS[2], ModelKit.PAINTS[3], PINK, WHITE }, 34, 15)
		Effects.ring(feet(), PINK, 16)
		Audio.play("splash", 0.8)
		Audio.play("cheer", 0.9)
		onBurst(at)
	end)
end

-- Cette méthode permet de jouer, au bon moment d'un geste, ce qui l'accompagne : l'onde de sa chute, son rot.
local function cue(t: number)
	local playing = gum.act
	if playing.cue > 0 then
		return
	end
	if playing.name == "fall" and t >= GumPoses.LANDS then
		playing.cue = 1
		Audio.play("bass", 0.8)
		Audio.play("pop", 0.7)
		Effects.word(beside(), "POP!", PINK)
		Effects.ring(feet(), PINK, 13)
		Effects.burst(feet(), { PINK, WHITE }, 10, 7)
		TroopView.startle(playing.playerId, feet())
	elseif playing.name == "left" and t >= GumPoses.BURPS then
		playing.cue = 1
		Audio.play("bass", 0.55)
		Audio.play("deny", 0.5)
		Effects.word(beside(), "BUUURP!", PINK)
		Effects.burst(middle(), ModelKit.PAINTS, 8, 7)
	end
end

-- Cette méthode permet de suivre son état : ce qui change sans événement (elle s'est posée, on la colorie, la page l'emporte).
local function follow(drawing)
	if drawing.state ~= gum.state then
		gum.state, gum.stateAt = drawing.state, clock
		if drawing.state == "alive" then
			gum.landedAt, gum.showAt = clock, clock + SHOW_AFTER
		end
		if drawing.state == "gone" then
			act("gone")
		end
	end
	if drawing.told ~= gum.told then
		gum.told, gum.seconds = drawing.told, drawing.seconds
	end
	if drawing.level > gum.goalLevel and drawing.state == "alive" then
		gum.hitAt = clock
	end
	gum.goalLevel = drawing.level
end

-- Cette méthode permet de choisir ce qu'elle fait entre deux gestes.
local function mood(drawing): string
	if drawing.fresh then
		return if drawing.level >= PANIC then "panic" else "cower"
	elseif clock - gum.walkedAt < 0.15 then
		return "walk"
	end
	return if (drawing.belly or 0) >= 1 then "digest" else "wait"
end

-- Cette méthode permet de la déplacer vers sa vraie place, et de faire rattraper sa taille et sa couleur à celles du serveur.
local function advance(drawing, dt: number)
	local dx, dz = drawing.x - gum.x, drawing.z - gum.z
	local rate = math.min(dt * 9, 1)
	gum.x += dx * rate
	gum.z += dz * rate
	if dx * dx + dz * dz > 0.3 then
		gum.walkedAt = clock
		face(drawing.x)
	end
	local belly = drawing.belly or 0
	local goal = GumPoses.height(belly)
	-- Elle dépasse un peu avant de se caler : ça gonfle d'un coup à chaque gorgée
	gum.tall += (goal - gum.tall) * math.min(dt * 6, 1)
	gum.level += (drawing.level - gum.level) * math.min(dt * 10, 1)
	if (belly >= PLUMP) ~= gum.isFat then
		gum.isFat = belly >= PLUMP
		if gum.isFat then
			Audio.play("pop", 0.55)
			Effects.burst(middle(), ModelKit.PAINTS, 8, 5)
		end
	end
	gum.seconds = math.max(gum.seconds - dt, 0)
end

-- Cette méthode permet d'habiller l'autocollant : le bon corps, sa couleur qui monte, son trait qui clignote, son voile.
local function dress(drawing)
	local body, other = sticker.thin, sticker.fat
	if gum.isFat then
		body, other = other, body
	end
	body.frame.Visible, other.frame.Visible = true, false
	-- Le premier coup se voit toujours, et le dernier manque jusqu'au bout
	local level = if gum.level <= 0.001 then 0 elseif drawing.state == "alive" then 0.08 + 0.82 * gum.level else 1
	local top, bottom = body.box.y, body.box.y + body.box.height
	local share = if level > 0 then 1 - (bottom + (top - bottom) * level) else 0
	body.tank.Visible = share > 0
	if share > 0 then
		body.tank.Size = UDim2.fromScale(1, share)
		body.fill.Size = UDim2.fromScale(1, 1 / share)
	end
	local isOff = drawing.state == "alive" and GumPoses.isBlinking(gum.seconds, settings.warn)
	local color = if isOff then ALARM else WHITE
	for _, image in { body.line, body.fill } do
		image.ImageColor3 = color
		image.ImageTransparency = gum.veil
	end
end

-- Cette méthode permet de cacher la gomme lorsqu'elle n'est plus là.
local function hide()
	if sticker and sticker.part.Parent then
		sticker.part.Parent, sticker.shadow.Parent = nil, nil
	end
	gum.act, gum.state, gum.goalLevel = nil, "none", 0
end

-- Cette méthode permet d'oublier la gomme de la page lorsqu'elle est finie, repartie ou emportée.
local function forget()
	local _, key = DrawingView.gum()
	DrawingView.drawings[key] = nil
end

-- Cette méthode permet de passer à la gomme de la page où le joueur vient d'entrer : l'autre disparaît, celle-ci reprend là où il l'avait
-- laissée. `left` : la page qu'il quitte.
function GumView.enter(left)
	local ending = gum.act and gum.act.onEnd
	hide()
	if ending then
		-- Elle éclatait : ce qu'elle rend ne se perd pas
		ending(middle())
	end
	local old = DrawingView.key(left.field.id, Drawings.GUM)
	local over = DrawingView.drawings[old]
	if over and over.state ~= "alive" and over.state ~= "fall" then
		DrawingView.drawings[old] = nil
	end
	local drawing = DrawingView.gum()
	if drawing then
		gum.x, gum.z, gum.state, gum.stateAt = drawing.x, drawing.z, drawing.state, clock
		gum.tall, gum.isFat = GumPoses.height(drawing.belly or 0), (drawing.belly or 0) >= PLUMP
		gum.level, gum.goalLevel = drawing.level, drawing.level
		gum.told, gum.seconds = drawing.told, drawing.seconds
		gum.landedAt, gum.showAt = clock, clock + SHOW_AFTER
	end
end

-- Cette méthode permet de poser l'autocollant selon son geste ; `view` : la caméra et le joueur (voir Framing).
local function pose(drawing, view, dt: number)
	local playing, move = gum.act, nil
	if playing then
		local t = (clock - playing.from) / playing.seconds
		if t >= 1 then
			gum.act = nil
			if playing.onEnd then
				playing.onEnd(middle())
			end
			if playing.name == "burst" or playing.name == "left" or playing.name == "gone" then
				hide()
				forget()
				return
			end
		else
			cue(t)
			move = GumPoses.ACTS[playing.name](t)
		end
	end
	move = move or GumPoses.MOODS[mood(drawing)](clock)
	local jolt = math.max(1 - (clock - gum.hitAt) / 0.22, 0)
	local squash = (move.squash or 0) + 0.14 * jolt
	local ground = Layout.groundAt(gum.x, gum.z)
	local facingCamera, right = Framing.standing(workspace.CurrentCamera.CFrame)

	gum.turn += (gum.facing - gum.turn) * math.min(dt * 14, 1)
	local flatness = math.max(math.abs(gum.turn), 0.12)
	local body = if gum.isFat then sticker.fat else sticker.thin
	-- Sa hauteur est celle du dessin, pas du carré de l'image
	-- Tout près de la caméra, elle ne paraît jamais plus grosse qu'à `CLOSE` studs : tombée là, elle bouchait la moitié de l'écran
	local camera = workspace.CurrentCamera.CFrame
	local depth = (Vector3.new(gum.x, ground, gum.z) - camera.Position):Dot(camera.LookVector)
	local side = gum.tall / body.box.height * (move.scale or 1) * math.clamp(depth / CLOSE, 0.4, 1)
	side *= math.clamp(depth / FAR, 1, MOST)
	local wide, tall = side * (1 + squash * 0.6) * flatness, side * (1 - squash)
	sticker.part.Size = Vector3.new(wide, tall, 0.05)
	local foot = Vector3.new(gum.x, ground + (move.hop or 0), gum.z) + right * ((move.slide or 0) * gum.facing)
	-- La marge sous ses pieds passe sous terre
	local margin = 1 - body.box.y - body.box.height
	sticker.part.CFrame = CFrame.new(foot)
		* facingCamera
		* CFrame.Angles(0, 0, -(move.roll or 0) * gum.facing)
		* CFrame.new(0, tall * (0.5 - margin), 0)
	-- En tombant, son ombre grandit au sol : on sait où regarder avant de la voir
	local round = math.clamp(gum.tall * 0.8 * (move.scale or 1) * (1 - (move.hop or 0) / 45), 1, 16)
	sticker.shadow.Size = Vector3.new(0.05, round, round)
	sticker.shadow.CFrame = CFrame.new(gum.x, ground + 0.12, gum.z) * ModelKit.UPRIGHT

	-- Elle passe devant le joueur : on doit toujours voir où l'on marche. Sauf pour éclater : c'est le moment de la voir toute coloriée
	local isVeiled = drawing.state == "alive" and Framing.hides(view, foot, gum.tall * 0.4, gum.tall)
	gum.veil += ((if isVeiled then VEIL else 0) - gum.veil) * math.min(dt * 12, 1)
	dress(drawing)
end

-- Cette méthode permet de faire suer la gomme quand on la colorie : de plus en plus à mesure qu'elle se remplit.
local function sweat(drawing)
	if not drawing.fresh or drawing.state ~= "alive" or clock < gum.sweatAt then
		return
	end
	gum.sweatAt = clock + 0.34 - 0.22 * drawing.level
	local from = feet() + Vector3.new(0, gum.tall * 0.9, 0)
	local out = Vector3.new(math.random() * 10 - 5, 0, math.random() * 6 - 3)
	Effects.drop(from, function()
		return feet() + out
	end, SWEAT, 0.5, 2.5, 0.5)
end

-- Cette méthode permet d'ajouter à `boxes` la place de la gomme à l'écran, en pixels : la bulle d'un personnage ne la couvre pas. Sans
-- effet si elle n'est pas là, ou derrière la caméra.
function GumView.avoid(boxes: { any }): { any }
	local part = sticker and sticker.part
	if not part or not part.Parent then
		return boxes
	end
	local camera, half = workspace.CurrentCamera, part.Size / 2
	local low = camera:WorldToViewportPoint(part.CFrame * Vector3.new(-half.X, -half.Y, 0))
	local high = camera:WorldToViewportPoint(part.CFrame * Vector3.new(half.X, half.Y, 0))
	if low.Z <= 0 or high.Z <= 0 then
		return boxes
	end
	local list = table.clone(boxes)
	table.insert(list, {
		left = math.min(low.X, high.X),
		right = math.max(low.X, high.X),
		top = math.min(low.Y, high.Y),
		bottom = math.max(low.Y, high.Y),
		weight = 3,
		isWhole = true,
	})
	return list
end

-- Cette méthode permet de savoir si le joueur regarde la gomme manger sans jamais avoir essayé de la peindre : il est temps de le dire.
function GumView.isIgnored(): boolean
	return gum.state == "alive" and not gum.isKnown and clock - gum.landedAt > TELL_AFTER
end

-- Cette méthode permet de montrer sans un mot qu'on peut la toucher : le même anneau d'or que le premier dessin d'un nouveau joueur.
local function point(drawing)
	if drawing.state == "alive" and not gum.isKnown and clock >= gum.showAt then
		gum.showAt = clock + SHOW_EVERY
		Effects.ring(feet(), ModelKit.GOLD, 10)
	end
end

-- Cette méthode permet d'animer la gomme à chaque image.
function GumView.step(dt: number, view)
	clock += dt
	local drawing = DrawingView.gum()
	if not drawing then
		if gum.state ~= "none" then
			hide()
		end
		return
	end
	follow(drawing)
	local isOver = drawing.state ~= "alive" and drawing.state ~= "fall"
	if isOver and not gum.act and clock - gum.stateAt > GRACE then
		hide()
		forget()
		return
	end
	if not sticker then
		sticker = build()
	end
	sticker.part.Parent, sticker.shadow.Parent = folder, folder
	advance(drawing, dt)
	-- Là où les coups la visent (DrawingView.heart)
	drawing.tall = gum.tall
	sweat(drawing)
	point(drawing)
	pose(drawing, view, dt)
end

return GumView
