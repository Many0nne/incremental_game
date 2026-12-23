-- Ouverture d'une boulette, au milieu de l'écran : le joueur la frappe trois fois de son pinceau, le bord trahit la rareté, elle
-- se déplie, le gribouillis saute dehors et fait son tic. Un appui donne le coup suivant (voir OpeningTimes). Puis une étiquette
-- rappelle quelques secondes ce qu'on a gagné, sans gêner le jeu. Tout est déjà enregistré par le serveur.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Album = require(Shared:WaitForChild("Album"))
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Rarity = require(Shared:WaitForChild("Rarity"))
local BrushModel = require(Shared:WaitForChild("Models"):WaitForChild("BrushModel"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local OpeningTimes = require(script.Parent:WaitForChild("OpeningTimes"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local OpeningView = {}

local WHITE = Color3.new(1, 1, 1)
local GOLD = ModelKit.GOLD
-- Hauteur de l'écran dessiné, comme l'interface, puis mise à l'échelle
local HEIGHT = 720
-- Sol où repose la boulette, côté de son image et de celle du gribouillis
local FLOOR, BALL, STICKER = 100, 560, 380
-- Pinceau : axe de rotation, distance de cet axe au milieu de sa vue, côté de la vue et taille d'un stud dedans
local PIVOT_X, PIVOT_Y, ARM, VIEW, STUD = 330, 250, 190, 540, 66
-- Par rang de rareté : confettis, rayons derrière le gribouillis, note du 2e coup
local PARTY = { 18, 30, 46, 60 }
local RAYS = { 0, 8, 12, 16 }
local NOTES = { 0.75, 1, 1.3, 1.65 }
local CONFETTI = 64
-- Une image cachée n'est pas prête : la première fois, elle arrive en retard. Celles qui vont servir sont donc affichées dès le
-- début, presque transparentes
local UNSEEN = 0.99
-- Temps que l'étiquette reste après l'ouverture
local NOTE_SECONDS = 3

local gui, scale, stage, veil, glow, rays, brushView, brushPaint, flash
-- [forme] = { image, borders = { [rareté] } } : toutes prêtes d'avance, une image demandée au moment du coup arriverait trop tard
local balls = {}
local sticker, title, pill, line, ribbon
local stars, confetti = {}, {}
local note = {}
local queue = {}
local current = nil :: any
local brushTier
local clock, noteUntil = 0, 0
-- Prévenus quand le gribouillis se montre ; posé par `OpeningView.start`
local onReveal: any = nil

-- Cette méthode permet de construire le pinceau du joueur, vu de dessus, dans une vue que l'on fait tourner à plat.
local function buildBrush(tier: number)
	if brushTier == tier then
		return
	end
	brushTier = tier
	brushView:ClearAllChildren()
	local kit = BrushModel.build(tier)
	for _, piece in kit.pieces do
		if piece.part.Name == "Paint" then
			brushPaint = piece.part
		end
	end
	kit.model.Parent = brushView
	local camera = Instance.new("Camera")
	camera.FieldOfView = 10
	-- Poils vers le haut de la vue ; le milieu du modèle est à 1,6 stud devant la main
	local far = VIEW / STUD / 2 / math.tan(math.rad(5))
	camera.CFrame = CFrame.lookAt(Vector3.new(0, far, -1.6), Vector3.new(0, 0, -1.6), Vector3.new(0, 0, -1))
	camera.Parent = brushView
	brushView.CurrentCamera = camera
end

-- Cette méthode permet de construire l'étiquette qui reste après l'ouverture, sous les jauges.
local function buildNote(root: Instance)
	note.frame = Ui.new("Frame", {
		Name = "Note",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 170),
		Size = UDim2.fromOffset(400, 84),
		BackgroundColor3 = ModelKit.PAPER,
		Visible = false,
	}, root)
	note.edge = Ui.felt(note.frame, 20, 5)
	note.scale = Ui.new("UIScale", {}, note.frame)
	note.sticker = Ui.sticker(note.frame, true, 2)
	note.sticker.frame.Position = UDim2.fromOffset(48, 40)
	note.sticker.frame.Size = UDim2.fromOffset(84, 84)
	local left = Enum.TextXAlignment.Left
	note.name = Ui.text({
		Position = UDim2.fromOffset(100, 10),
		Size = UDim2.new(1, -112, 0, 34),
		TextSize = 31,
		TextXAlignment = left,
	}, note.frame)
	note.line = Ui.text({
		Position = UDim2.fromOffset(100, 45),
		Size = UDim2.new(1, -112, 0, 26),
		TextSize = 22,
		TextXAlignment = left,
		TextColor3 = Color3.fromRGB(110, 100, 145),
	}, note.frame)
end

-- Cette méthode permet de construire l'écran d'ouverture, caché, lorsque le client démarre ; `reveal` est appelée quand le
-- gribouillis se montre.
function OpeningView.start(reveal: (event: any) -> ())
	onReveal = reveal
	gui = Ui.new("ScreenGui", {
		Name = "Opening",
		ResetOnSpawn = false,
		DisplayOrder = 20,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.None,
	})
	local root = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1,
	}, gui)
	scale = Ui.new("UIScale", {}, root)
	buildNote(root)
	-- Un bouton : il prend l'appui de la souris ou du doigt, que le jeu dessous ne doit pas recevoir
	veil = Ui.new("TextButton", {
		Name = "Skip",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = ModelKit.INK,
		AutoButtonColor = false,
		Text = "",
		Selectable = false,
		Visible = false,
	}, root)
	-- Dès que le doigt ou le bouton s'enfonce : attendre qu'il se relève donnerait un coup en retard
	veil.MouseButton1Down:Connect(OpeningView.press)
	stage = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, veil)
	local middle = UDim2.fromScale(0.5, 0.5)

	rays = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, -60),
		BackgroundTransparency = 1,
	}, stage)
	for index = 1, RAYS[#RAYS] do
		Ui.new("Frame", {
			Name = tostring(index),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = middle,
			Size = UDim2.fromOffset(46, 1500),
			BorderSizePixel = 0,
			BackgroundTransparency = 0.72,
		}, rays)
	end
	glow = Paper.disc(stage, "Glow", WHITE, 2)
	glow.Position = UDim2.new(0.5, 0, 0.5, -20)

	for _, shape in { "froissee", "scotchee", "ouverte" } do
		local set = { image = Paper.image(stage, `boulettes/boulette_{shape}`, 4), borders = {} }
		set.image.AnchorPoint, set.image.Visible = Vector2.new(0.5, 0.5), false
		for _, rarity in Rarity.LIST do
			local border = Paper.image(stage, `bords/boulette_{shape}_bord_{rarity.id}`, 3)
			border.AnchorPoint, border.Visible = Vector2.new(0.5, 0.5), false
			set.borders[rarity.id] = border
		end
		balls[shape] = set
	end
	sticker = Ui.sticker(stage, true, 5)
	brushView = Ui.new("ViewportFrame", {
		Name = "Brush",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(VIEW, VIEW),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(226, 221, 214),
		LightColor = Color3.fromRGB(120, 118, 112),
		LightDirection = Vector3.new(-0.4, -1, -0.3),
		ZIndex = 7,
	}, stage)
	for index = 1, CONFETTI do
		local piece = Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 6,
		}, stage)
		-- Une goutte sur deux est ronde, l'autre est un bout de papier
		Ui.new("UICorner", { CornerRadius = UDim.new(if index % 2 == 0 then 0.5 else 0.1, 0) }, piece)
		confetti[index] = { frame = piece, life = 0 }
	end

	title = Ui.text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 148),
		Size = UDim2.fromOffset(700, 80),
		TextSize = 72,
		ZIndex = 8,
	}, stage, true)
	pill = Ui.text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 210),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 40),
		BackgroundTransparency = 0,
		TextColor3 = WHITE,
		TextSize = 28,
		ZIndex = 8,
	}, stage)
	Ui.felt(pill, 20, 4)
	Ui.new("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) }, pill)
	line = Ui.text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 308),
		Size = UDim2.fromOffset(800, 36),
		TextSize = 30,
		ZIndex = 8,
	}, stage, true)
	ribbon = Ui.text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(170, 58),
		BackgroundTransparency = 0,
		BackgroundColor3 = GOLD,
		Text = "NEW!",
		TextSize = 42,
		Rotation = 12,
		ZIndex = 9,
	}, stage)
	Ui.felt(ribbon, 14, 5)
	for index = 1, #Balance.stars.at do
		stars[index] = Paper.image(stage, "interface/etoile_vide", 8)
		stars[index].AnchorPoint = Vector2.new(0.5, 0.5)
	end
	flash = Ui.new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 10,
	}, stage)

	-- Cette méthode permet de garder l'écran dessiné à la même hauteur sur tous les appareils.
	local function relayout()
		local size = gui.AbsoluteSize
		scale.Scale = math.max(math.min(size.Y / HEIGHT, size.X / 820), 0.3)
		root.Size = UDim2.fromOffset(size.X / scale.Scale, size.Y / scale.Scale)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	relayout()
end

-- Cette méthode permet de lister les images de cet écran, à charger avant toutes les autres.
function OpeningView.images(): { Instance }
	local list = {}
	for _, set in balls do
		table.insert(list, set.image)
		for _, border in set.borders do
			table.insert(list, border)
		end
	end
	return list
end

-- Cette méthode permet de savoir si une ouverture occupe l'écran, ou va le faire à l'image suivante.
function OpeningView.isBusy(): boolean
	return current ~= nil or #queue > 0
end

-- Cette méthode permet de connaître le nouveau gribouillis encore caché dans une boulette, que rien d'autre ne doit montrer.
function OpeningView.hidden(): string?
	for _, event in { current or false, table.unpack(queue) } :: { any } do
		if event and event.isNew and not event.isShown then
			return event.id
		end
	end
	return nil
end

-- Cette méthode permet de lancer des confettis depuis un point de l'écran ; ceux qui ne servent pas restent cachés.
local function throw(count: number, x: number, y: number, colors: { Color3 }, power: number)
	for _, piece in confetti do
		if count <= 0 then
			return
		elseif piece.life <= 0 then
			count -= 1
			local angle, speed = math.random() * math.pi * 2, power * (0.45 + math.random() * 0.55)
			piece.life = 0.7 + math.random() * 0.5
			piece.x, piece.y = x, y
			piece.goX, piece.goY = math.cos(angle) * speed, math.sin(angle) * speed - power * 0.45
			piece.spin = math.random(-500, 500)
			local side = math.random(12, 26)
			piece.frame.Size = UDim2.fromOffset(side, side * (0.6 + math.random() * 0.4))
			piece.frame.BackgroundColor3 = colors[math.random(#colors)]
			piece.frame.Visible = true
		end
	end
end

-- Cette méthode permet de faire voler puis retomber les confettis à chaque image.
local function stepConfetti(dt: number)
	for _, piece in confetti do
		if piece.life > 0 then
			piece.life -= dt
			piece.goY += 1500 * dt
			piece.x += piece.goX * dt
			piece.y += piece.goY * dt
			piece.frame.Position = UDim2.new(0.5, piece.x, 0.5, piece.y)
			piece.frame.Rotation += piece.spin * dt
			piece.frame.Visible = piece.life > 0
		end
	end
end

-- Cette méthode permet d'écrire ce que le joueur a gagné : une nouvelle recrue, une étoile, ou ce qu'il manque pour elle.
local function describe(event): string
	if event.isNew then
		return if event.hasSlot then "Joined your crew!" else "Waiting in your notebook"
	elseif event.hasStar then
		return `New star! Paints {math.round(Balance.stars.gain * 100)}% faster`
	end
	local _, have, need = Album.progress(event.copies)
	if not need then
		return "All stars already!"
	end
	local left = need - have
	return if left == 1 then "1 more for the next star" else `{left} more for the next star`
end

-- Cette méthode permet de préparer l'écran pour une boulette lorsque son tour vient.
local function begin(event)
	current = event
	event.t, event.hits = 0, 0
	local rarity = Rarity.BY_ID[event.rarity]
	event.close = OpeningTimes.close(OpeningTimes.matters(event.isNew, event.hasStar, rarity.rank))
	event.shape = if event.isGift then "scotchee" else "froissee"
	buildBrush(event.brush or 1)
	if brushPaint and event.paint then
		brushPaint.Color = event.paint
	end
	Ui.showSticker(sticker, event.id)
	sticker.image.ImageTransparency, sticker.border.ImageTransparency = UNSEEN, UNSEEN
	for _, ray in rays:GetChildren() do
		local index = tonumber(ray.Name) :: number
		ray.Visible = index <= RAYS[rarity.rank]
		ray.Rotation = index * 180 / math.max(RAYS[rarity.rank], 1)
		ray.BackgroundColor3 = if index % 2 == 0 then WHITE else rarity.color
	end
	title.Text = Characters.BY_ID[event.id].name
	pill.Text = if event.isSure then `{rarity.name}, guaranteed!` else rarity.name
	pill.BackgroundColor3 = rarity.color
	line.Text = describe(event)
	for index, star in stars do
		-- La nouvelle étoile s'allume sous les yeux du joueur
		local isLit = index < event.stars or (index == event.stars and not event.hasStar)
		Paper.setImage(star, if isLit then "interface/etoile" else "interface/etoile_vide")
	end
	veil.Visible = true
	note.frame.Visible = false
	Audio.play("rise", 0.9)
end

-- Cette méthode permet de mettre une boulette ouverte par le serveur dans la file ; `brush`, `paint` : le pinceau du joueur et
-- sa couleur, `hasSlot` : le nouveau a déjà sa place dans l'équipe.
function OpeningView.play(event, brush: number, paint: Color3?, hasSlot: boolean)
	event.brush, event.paint, event.hasSlot = brush, paint, hasSlot
	table.insert(queue, event)
end

-- Cette méthode permet de donner le coup suivant à l'instant où le joueur appuie ; puis de voir le résultat, puis de fermer.
function OpeningView.press()
	if current then
		current.t = OpeningTimes.press(current.t, current.close)
	end
end

-- Cette méthode permet d'interpoler entre des repères { instant, valeur }, en douceur.
local function follow(keys: { { number } }, t: number): number
	for index = 2, #keys do
		local from, to = keys[index - 1], keys[index]
		if t <= to[1] then
			local part = math.clamp((t - from[1]) / (to[1] - from[1]), 0, 1)
			return from[2] + (to[2] - from[2]) * part * part * (3 - 2 * part)
		end
	end
	return keys[#keys][2]
end

-- Le pinceau s'arme en arrière, s'abat à l'heure du coup, dépasse, revient ; après le dernier, il s'en va
local SWING = { { 0, 60 }, { 0.2, 10 } }
for index, at in OpeningTimes.HITS do
	table.insert(SWING, { at - 0.12, 16 })
	table.insert(SWING, { at, -52 })
	table.insert(SWING, { at + 0.07, -72 })
	table.insert(SWING, { at + 0.24, if index == #OpeningTimes.HITS then 100 else 6 })
end

-- Cette méthode permet de jouer un coup de pinceau lorsque son heure est venue : son, éclats, couleur au deuxième.
local function strike(event, count: number)
	local rarity = Rarity.BY_ID[event.rarity]
	Audio.play("stroke", 0.7 + count * 0.15)
	if count == 1 then
		Audio.play("pop", 0.8)
		throw(10, 40, 0, ModelKit.PAINTS, 520)
	elseif count == 2 then
		Audio.play("double", NOTES[rarity.rank])
		throw(12 + rarity.rank * 4, 0, 0, { rarity.color, WHITE }, 620)
	else
		Audio.play("page")
		throw(12, 0, -40, { ModelKit.PAPER, rarity.color }, 640)
	end
end

-- Cette méthode permet de montrer le gribouillis : c'est à cet instant qu'il existe pour le reste du jeu.
local function reveal(event)
	local rarity = Rarity.BY_ID[event.rarity]
	event.isShown = true
	Ui.showSticker(sticker, event.id)
	Audio.play("rise", 1.2)
	Audio.play("cheer", 0.8 + rarity.rank * 0.12)
	if rarity.rank >= 3 then
		Audio.play("double", 2)
		Audio.play("splash")
	end
	throw(PARTY[rarity.rank], 0, -60, { rarity.color, GOLD, WHITE, table.unpack(ModelKit.PAINTS) }, 900)
	onReveal(event)
end

-- Cette méthode permet de placer la boulette : elle tombe, encaisse les coups, tremble de plus en plus, puis se déplie.
local function poseBall(event, t: number)
	local shape = if event.hits >= 3 then "ouverte" else event.shape
	local fall = math.clamp(t / 0.22, 0, 1)
	local y = -520 * (1 - fall * fall)
	local since = if event.hits > 0 then t - OpeningTimes.HITS[event.hits] else t - 0.22
	local kick = if since >= 0 then math.exp(-since * 9) else 0
	local squash = 0.24 * kick * math.cos(since * 28)
	local tremble = if event.hits == 2 then math.sin(t * 70) * 5 * math.clamp(since * 3, 0, 1) else 0
	local roll = (if event.hits % 2 == 1 then -22 else 16) * kick * (if event.hits > 0 then 1 else 0) + tremble
	-- Le gribouillis parti, le papier s'affaisse et s'efface
	local gone = math.clamp((t - OpeningTimes.LEAP - 0.12) / 0.3, 0, 1)
	local wide, tall = BALL * (1 + squash * 0.7), BALL * (1 - squash) * (1 - 0.35 * gone)
	-- Le bas de l'image est au sol
	local at = UDim2.new(0.5, -14 * kick * event.hits, 0.5, FLOOR + 40 + y - tall / 2)
	local grow = if event.hits >= 2 then 1 + 0.07 * math.exp(-(t - OpeningTimes.HITS[2]) * 6) else 1
	for name, set in balls do
		-- Celle du moment, et celle qui prendra sa place, invisible jusque-là
		local isUsed = (name == shape or name == "ouverte") and gone < 1
		set.image.Visible = isUsed
		set.image.Position, set.image.Size, set.image.Rotation = at, UDim2.fromOffset(wide, tall), roll
		set.image.ImageTransparency = if name == shape then gone else UNSEEN
		for rarity, border in set.borders do
			border.Visible = isUsed and rarity == event.rarity
			border.Position, border.Rotation = at, roll
			border.Size = UDim2.fromOffset(wide * 1.25 * grow, tall * 1.25 * grow)
			border.ImageTransparency = if name == shape and event.hits >= 2 then gone else UNSEEN
		end
	end
end

-- Cette méthode permet de placer le gribouillis : il jaillit en vrille, retombe, puis fait son tic.
local function poseSticker(event, t: number)
	if t < OpeningTimes.LAND then
		local part = math.clamp((t - OpeningTimes.LEAP) / (OpeningTimes.LAND - OpeningTimes.LEAP), 0, 1)
		local size = STICKER * (0.35 + 0.65 * part)
		local move = { hop = 4 * part * (1 - part) * 3.4, roll = (1 - part) * -2.4, squash = -0.15 * (1 - part) }
		Ui.poseSticker(sticker, 0, FLOOR, size, move)
		return
	end
	local style = Characters.BY_ID[event.id]
	local since = t - OpeningTimes.LAND
	local landing = math.exp(-since * 9)
	local part = math.clamp((since - 0.14) / math.min(style.lasts, event.close - OpeningTimes.LAND - 0.2), 0, 1)
	local move: any = if part > 0 and part < 1 then Ui.tic(event.id, part) else {}
	-- L'écran est plus bas que le ciel
	move.hop = (move.hop or 0) * 0.35
	move.squash = (move.squash or 0) + 0.3 * landing * math.cos(since * 24)
	Ui.poseSticker(sticker, 0, FLOOR, STICKER, move)
end

-- Cette méthode permet d'afficher le nom, la rareté, et l'étoile gagnée ou à venir, dès que le gribouillis retombe.
local function showResult(event, t: number)
	local since = t - OpeningTimes.LAND + 0.12
	local isShown = since > 0
	title.Visible, pill.Visible, line.Visible = isShown, isShown, isShown
	ribbon.Visible = isShown and event.isNew
	for _, star in stars do
		star.Visible = isShown
	end
	if not isShown then
		return
	end
	local pop = math.min(since / 0.14, 1)
	local bounce = pop + 0.3 * math.sin(pop * math.pi)
	title.TextSize = math.round(72 * bounce)
	ribbon.Position = UDim2.new(0.5, 190, 0.5, -170)
	ribbon.TextSize = math.round(42 * bounce)
	ribbon.Rotation = 12 + 4 * math.sin(t * 9)
	for index, star in stars do
		local side = 48
		if event.hasStar and index == event.stars then
			local late = since - 0.3
			if late > 0 and not event.isStarred then
				event.isStarred = true
				Paper.setImage(star, "interface/etoile")
				Audio.play("double", 1.6)
				throw(14, (index - (#stars + 1) / 2) * 56, 262, { GOLD, WHITE }, 420)
			end
			side = if late > 0 then 58 + 90 * math.exp(-late * 8) else 48
		end
		star.Size = UDim2.fromOffset(side, side)
		star.Position = UDim2.new(0.5, (index - (#stars + 1) / 2) * 56, 0.5, 262)
	end
end

-- Cette méthode permet de laisser l'étiquette du gain lorsque l'écran d'ouverture se libère.
local function leaveNote(event)
	local rarity = Rarity.BY_ID[event.rarity]
	Ui.showSticker(note.sticker, event.id)
	note.name.Text = Characters.BY_ID[event.id].name .. (if event.isNew then "  NEW!" else "")
	note.line.Text = describe(event)
	note.edge.Color = rarity.color
	note.frame.Visible = true
	noteUntil = clock + NOTE_SECONDS
end

-- Cette méthode permet d'avancer l'ouverture à chaque image. Rien ne l'arrête en route : ni la mort du personnage (l'écran lui
-- survit), ni un autre écran ; au pire, elle finit d'elle-même.
function OpeningView.step(dt: number)
	clock += dt
	if note.frame.Visible then
		local left = noteUntil - clock
		note.scale.Scale = math.clamp(left / 0.15, 0.01, 1)
		note.frame.Visible = left > 0
	end
	if not current then
		local event = table.remove(queue, 1)
		if not event then
			return
		end
		begin(event)
	end
	local event = current
	-- Une image très longue (chargement) ne saute pas la surprise
	event.t += math.min(dt, 0.1)
	local t = event.t
	local rarity = Rarity.BY_ID[event.rarity]
	local hits = OpeningTimes.hits(t)
	if hits > event.hits then
		event.hits = hits
		strike(event, hits)
	end
	if t >= OpeningTimes.LEAP and not event.isShown then
		reveal(event)
	end

	local entry, exit = math.clamp(t / 0.15, 0, 1), math.clamp((event.close - t) / 0.12, 0, 1)
	veil.BackgroundTransparency = 1 - 0.72 * entry * exit
	poseBall(event, t)
	poseSticker(event, t)
	showResult(event, t)
	stepConfetti(dt)

	-- L'invite : entre deux coups, le pinceau tressaille d'impatience, surtout avant le premier
	local last = if event.hits > 0 then OpeningTimes.HITS[event.hits] + 0.22 else 0.06
	local eager = if event.hits < 3 and t > last then (if event.hits == 0 then 1 else 0.55) else 0
	local angle = math.rad(follow(SWING, t) + 7 * eager * math.sin(t * 60))
	local side = VIEW * (1 + 0.07 * eager * math.abs(math.sin(t * 22)))
	brushView.Size = UDim2.fromOffset(side, side)
	brushView.Visible = t < OpeningTimes.HITS[3] + 0.24
	brushView.Rotation = math.deg(angle)
	brushView.Position = UDim2.new(0.5, PIVOT_X + ARM * math.sin(angle), 0.5, PIVOT_Y - ARM * math.cos(angle))

	-- Halo : il s'allume au 2e coup, à la couleur de la rareté, et enfle jusqu'à la fin
	local heat = math.clamp((t - OpeningTimes.HITS[2]) / 0.3, 0, 1)
	glow.Visible = heat > 0
	glow.BackgroundColor3 = rarity.color
	local size = (380 + rarity.rank * 90) * heat * (1 + 0.05 * math.sin(t * 14))
	glow.Size = UDim2.fromOffset(size, size)
	rays.Visible = event.isShown == true and rarity.rank >= 2
	rays.Rotation = t * 40
	-- Éclair blanc à la sortie, plus fort pour les raretés
	local spark = if event.isShown then math.exp(-(t - OpeningTimes.LEAP) * 9) * (0.15 + 0.17 * rarity.rank) else 0
	flash.BackgroundColor3 = if rarity.rank >= 4 then rarity.color:Lerp(WHITE, 0.5) else WHITE
	flash.BackgroundTransparency = 1 - math.clamp(spark, 0, 0.85)

	if t >= event.close then
		current = nil
		veil.Visible = false
		for _, piece in confetti do
			piece.life, piece.frame.Visible = 0, false
		end
		leaveNote(event)
	end
end

return OpeningView
