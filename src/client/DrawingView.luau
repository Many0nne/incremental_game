-- Dessins du joueur sur la page : trait au crayon, taches de peinture qui s'étalent, halo de la peinture fraîche, tache
-- laissée au sol. Les griffonnages, sur leur autocollant, vivent sur la toile du grand dessin. L'état vient du serveur (canal Drawings) ; ce module ne décide de rien.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Coverage = require(Shared:WaitForChild("Coverage"))
local Drawings = require(Shared:WaitForChild("Drawings"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))

local DrawingView = { drawings = {}, zones = {}, folder = Instance.new("Folder") }

DrawingView.folder.Name = "Drawings"
DrawingView.folder.Parent = workspace

local random = Random.new()
-- Les zones du grand dessin sont numérotées à la suite des petits dessins
local SLOTS = Balance.page.small + Balance.page.medium
-- Puis viennent les griffonnages, sur les zones déjà peintes
local FIRST_DOODLE = SLOTS + Drawings.BIG_ZONES + 1
-- La gomme : son état arrive avec les dessins, mais GumView l'affiche
local GUM = Drawings.GUM
local PINK = Color3.fromRGB(255, 94, 174)
-- Pixels par stud de la toile du grand dessin
local BIG_DENSITY = 12
-- Secondes que met une vignette à se poser, puis à s'envoler quand le grand dessin se lève
local DOODLE_LAND, DOODLE_LEAVE = 0.22, 0.2
-- Durée d'une éclaboussure, quand un coup touche un dessin ; d'un sursaut, et son angle au plus (degrés)
local SPLASH_SECONDS = 0.55
local JOLT_SECONDS, JOLT_DEGREES = 0.5, 13
local clock = 0
-- Dessins dont l'image change en ce moment : les seuls recalculés à chaque image
local active = {}
local big

-- Trois taches se partagent un dessin : chacune apparaît à son tour, puis toutes grandissent jusqu'à le couvrir
local BLOTS = 3

-- Cette méthode permet de connaître la couleur de l'encre d'un dessin lorsque ses gouttes partent dans les bocaux.
function DrawingView.color(index: number): Color3
	local drawing = DrawingView.drawings[index]
	local source = if drawing.zone
		then Drawings.BIG_ART[drawing.kind].zones[drawing.zone]
		else Drawings.KINDS[drawing.kind]
	-- La gomme n'a pas d'encre à elle
	return ModelKit.PAINTS[source.ink] or PINK
end

-- Cette méthode permet de connaître le côté d'un dessin, en studs, lorsqu'on le pose, le trace ou le fait se lever.
function DrawingView.sizeOf(drawing): number
	return Drawings.CLASS_SIZE[if drawing.index >= FIRST_DOODLE then "doodle" else Drawings.KINDS[drawing.kind].class]
end

-- Cette méthode permet de connaître le centre d'un dessin au sol lorsqu'un effet doit partir de là.
function DrawingView.position(index: number): Vector3
	local drawing = DrawingView.drawings[index]
	return Vector3.new(drawing.x, Layout.PAGE_Y, drawing.z)
end

-- Cette méthode permet de connaître le point d'un dessin, ou d'une zone, où sa peinture se voit : là où un coup arrive.
function DrawingView.heart(index: number): Vector3
	local drawing = DrawingView.drawings[index]
	if index == GUM then
		return DrawingView.position(index) + Vector3.new(0, (drawing.tall or 0) * 0.4, 0)
	elseif drawing.zone then
		local touch = Drawings.BIG_ART[drawing.kind].zones[drawing.zone].touch[1]
		return Vector3.new(Layout.BIG.x + touch.x, Layout.PAGE_Y, Layout.BIG.z + touch.z)
	end
	return DrawingView.position(index)
end

-- Cette méthode permet de fabriquer la feuille d'un petit dessin lorsque sa place apparaît : tache, halo, trait, peinture.
local function newSheet(index: number)
	-- Chaque feuille est un rien plus haute que la précédente : deux images au même niveau scintilleraient
	local part = Paper.part(`Drawing{index}`, Vector3.new(1, 0.05, 1))
	local canvas = Paper.canvas(part, Enum.NormalId.Top, 16, 16)
	local sheet = {
		part = part,
		y = Layout.PAGE_Y + 0.04 + index * 0.006,
		stain = Paper.disc(canvas, "Stain", ModelKit.GOLD, 1),
		glow = Paper.disc(canvas, "Glow", ModelKit.GOLD, 2),
		line = Paper.image(canvas, "", 3),
		blots = {},
	}
	sheet.pen = Paper.gradient(sheet.line, "wipe")
	for at = 1, BLOTS do
		local fill = Paper.image(canvas, "", 3 + at)
		sheet.blots[at] = { fill = fill, gradient = Paper.gradient(fill, "blot") }
	end
	part.Parent = DrawingView.folder
	return sheet
end

-- Cette méthode permet de fabriquer la grande feuille des grands dessins : un trait, et une image par zone, que `dressBig`
-- remplit.
local function newBig()
	local size = Drawings.BIG_SIZE
	local part = Paper.part("BigDrawing", Vector3.new(size.z, 0.05, size.x))
	part.CFrame = Paper.flat(Layout.BIG.x, Layout.PAGE_Y + 0.03, Layout.BIG.z, 0)
	local canvas = Paper.canvas(part, Enum.NormalId.Top, size.x, size.z)
	canvas.CanvasSize = Vector2.new(size.x, size.z) * BIG_DENSITY
	local sheet =
		{ part = part, canvas = canvas, y = Layout.PAGE_Y + 0.03, line = Paper.image(canvas, "", 2), zones = {} }
	for zone = 1, Drawings.BIG_ZONES do
		local glow = Paper.disc(canvas, "Glow", ModelKit.GOLD, 1)
		local fill = Paper.image(canvas, "", 3)
		sheet.zones[zone] = { fill = fill, gradient = Paper.gradient(fill, "blot"), glow = glow }
	end
	part.Parent = DrawingView.folder
	return sheet
end

-- Cette méthode permet d'ajouter un rond uni à une vignette : son autocollant, puis son ombre.
local function addRound(parent: Instance, name: string, color: Color3, zIndex: number): Frame
	local round = Instance.new("Frame")
	round.Name = name
	round.Size = UDim2.fromScale(1, 1)
	round.BackgroundColor3 = color
	round.BorderSizePixel = 0
	round.ZIndex = zIndex
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = round
	round.Parent = parent
	return round
end

-- Cette méthode permet de fabriquer la vignette d'un griffonnage lorsque sa place apparaît : un autocollant rond, plus blanc que
-- la page pour ne pas ressembler à un trou, son trait et sa peinture. Sur la toile du grand dessin, et non sur sa propre
-- pièce : deux images transparentes superposées se trient selon leur distance à la caméra, et le grand dessin la couvrirait.
local function newDoodle(index: number)
	local frame = Instance.new("Frame")
	frame.Name = `Doodle{index}`
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BackgroundTransparency = 1
	frame.ZIndex = 4
	local glow = Paper.disc(frame, "Glow", ModelKit.GOLD, 1)
	-- Le halo déborde de l'autocollant, sinon on ne verrait pas que la peinture est fraîche
	glow.Size = UDim2.fromScale(1.8, 1.8)
	local shadow = addRound(frame, "Shadow", ModelKit.INK, 2)
	shadow.BackgroundTransparency = 0.6
	shadow.Position = UDim2.fromScale(0.05, 0.07)
	local edge = Instance.new("UIStroke")
	edge.Color = ModelKit.INK
	edge.Thickness = 3
	edge.Parent = addRound(frame, "Sticker", Color3.new(1, 1, 1), 3)
	-- Un dessin remplit son carré : il rentre dans le rond un peu réduit
	local art = Instance.new("Frame")
	art.Name = "Art"
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	art.Size = UDim2.fromScale(0.84, 0.84)
	art.BackgroundTransparency = 1
	art.ZIndex = 4
	art.Parent = frame
	local sheet = { frame = frame, glow = glow, line = Paper.image(art, "", 1), blots = {} }
	sheet.pen = Paper.gradient(sheet.line, "wipe")
	for at = 1, BLOTS do
		local fill = Paper.image(art, "", 1 + at)
		sheet.blots[at] = { fill = fill, gradient = Paper.gradient(fill, "blot") }
	end
	frame.Parent = big.canvas
	return sheet
end

-- Cette méthode permet de fabriquer une éclaboussure : une tache franche et ses gouttes, sous le trait, dans la feuille du dessin
-- qui la reçoit ; elle ne peut donc ni en dépasser, ni le cacher.
local function newSplash(parent: Instance)
	local splash = Instance.new("Frame")
	splash.Name = "Splash"
	splash.AnchorPoint = Vector2.new(0.5, 0.5)
	splash.Position = UDim2.fromScale(0.5, 0.5)
	splash.BackgroundTransparency = 1
	splash.ZIndex = 1
	local rounds = { addRound(splash, "Heart", ModelKit.GOLD, 1) }
	rounds[1].AnchorPoint = Vector2.new(0.5, 0.5)
	rounds[1].Position = UDim2.fromScale(0.5, 0.5)
	rounds[1].Size = UDim2.fromScale(0.74, 0.74)
	for at = 1, 7 do
		local angle, size = at * math.pi * 2 / 7 + 0.3, if at % 2 == 0 then 0.24 else 0.15
		local round = addRound(splash, "Drop", ModelKit.GOLD, 1)
		round.AnchorPoint = Vector2.new(0.5, 0.5)
		round.Position = UDim2.fromScale(0.5 + 0.41 * math.cos(angle), 0.5 + 0.41 * math.sin(angle))
		round.Size = UDim2.fromScale(size, size)
		table.insert(rounds, round)
	end
	splash.Parent = parent
	return { frame = splash, rounds = rounds }
end

-- Cette méthode permet de poser la feuille d'un petit dessin, ou la vignette d'un griffonnage, à sa place ; `scale` : 1 à sa
-- taille normale.
local function place(drawing, scale: number)
	local sheet, size = drawing.sheet, DrawingView.sizeOf(drawing) * scale
	if sheet.frame then
		local bigSize = Drawings.BIG_SIZE
		sheet.frame.Visible = scale > 0
		sheet.frame.Size = UDim2.fromOffset(size * BIG_DENSITY, size * BIG_DENSITY)
		sheet.frame.Position =
			UDim2.fromScale(0.5 + (drawing.x - Layout.BIG.x) / bigSize.x, 0.5 + (drawing.z - Layout.BIG.z) / bigSize.z)
		sheet.frame.Rotation = -drawing.angle - (drawing.tilt or 0)
	else
		sheet.part.Size = Vector3.new(size, 0.05, size)
		sheet.part.CFrame = Paper.flat(drawing.x, sheet.y, drawing.z, drawing.angle + (drawing.tilt or 0))
	end
end

-- Cette méthode permet de mettre un autre grand dessin sur sa feuille lorsqu'une page arrive.
local function dressBig(id: string)
	local art, size = Drawings.BIG_ART[id], Drawings.BIG_SIZE
	big.id = id
	Paper.setImage(big.line, art.line)
	for zone, spot in art.zones do
		local sheet = big.zones[zone]
		sheet.glow.Position = UDim2.fromScale(0.5 + spot.x / size.x, 0.5 + spot.z / size.z)
		sheet.glow.Size = UDim2.fromOffset(spot.radius * 2.9 * BIG_DENSITY, spot.radius * 2.9 * BIG_DENSITY)
		Paper.setImage(sheet.fill, spot.image)
		-- L'image occupe toute la feuille : ancrée au milieu de sa zone, elle grossit sur place quand on la cogne
		local touch = spot.touch[1]
		sheet.fill.AnchorPoint = Vector2.new(0.5 + touch.x / size.x, 0.5 + touch.z / size.z)
		sheet.fill.Position = UDim2.fromScale(0.5 + touch.x / size.x, 0.5 + touch.z / size.z)
	end
end

-- Cette méthode permet de connaître le nom du grand dessin de la page lorsque la consigne en parle ; nil avant la première.
function DrawingView.bigName(): string?
	return big and big.id and Drawings.BIG_ART[big.id].name
end

-- Cette méthode permet de donner sa taille à une tache lorsque la part `share` (0 à 1) du dessin doit être en couleur.
local function grow(drawing, blot, at: number, share: number)
	local scale = if share > 0 then Coverage.scale(drawing.plan, at, share) else 0
	blot.fill.Visible = scale > 0
	-- Fini, plus rien ne découpe l'image
	blot.gradient.Enabled = share < 1
	if scale > 0 then
		blot.gradient.Scale = scale
	end
end

-- Cette méthode permet d'étaler la peinture d'un dessin, petit ou zone du grand, jusqu'à la part `share` de sa surface.
local function spread(drawing, share: number)
	if drawing.zone then
		grow(drawing, big.zones[drawing.zone], 1, share)
	else
		for at, blot in drawing.sheet.blots do
			grow(drawing, blot, at, share)
		end
	end
end

-- Cette méthode permet de placer les taches lorsqu'un dessin est touché pour la première fois : elles partent du côté où
-- se tient le joueur, et ce qui reste au crayon est à l'opposé, bien en vue derrière lui.
local function aimBlots(drawing, from: Vector3?)
	local side = if from
		then CFrame.Angles(0, -math.rad(drawing.angle), 0) * (from - DrawingView.position(drawing.index))
		else Vector3.zAxis
	local angle = math.atan2(side.Z, side.X)
	local name, blots, aimed
	if drawing.zone then
		local spot, size = Drawings.BIG_ART[drawing.kind].zones[drawing.zone], Drawings.BIG_SIZE
		name = spot.image
		blots = { big.zones[drawing.zone] }
		aimed = {
			Coverage.aimZone(
				{ x = spot.x / size.x, y = spot.z / size.z },
				spot.width / size.x,
				spot.depth / size.z,
				angle
			),
		}
	else
		name = Drawings.KINDS[drawing.kind].fill
		blots = drawing.sheet.blots
		aimed = Coverage.aim(angle, function()
			return random:NextNumber()
		end)
	end
	for at, blot in blots do
		blot.gradient.Offset = Vector2.new(aimed[at].x, aimed[at].y)
	end
	drawing.plan = Coverage.plan(name, aimed)
end

-- Cette méthode permet de poser un petit dessin à sa place, avec ses images, lorsqu'il va être tracé.
local function dress(drawing)
	local sheet = drawing.sheet
	place(drawing, if sheet.frame then 0 else 1)
	Paper.setImage(sheet.line, Drawings.KINDS[drawing.kind].line)
	for _, blot in sheet.blots do
		Paper.setImage(blot.fill, Drawings.KINDS[drawing.kind].fill)
	end
	if sheet.stain then
		sheet.stain.BackgroundColor3 = DrawingView.color(drawing.index)
	end
end

-- Cette méthode permet de noter l'état de la gomme pour GumView ; `told` change à chaque nouvelle, même identique.
local function noteGum(data)
	local gum = DrawingView.drawings[GUM] or { index = GUM, told = 0 }
	gum.state, gum.kind, gum.x, gum.z = data[2], data[3], data[4], data[5]
	gum.level, gum.fresh, gum.seconds, gum.belly = data[8] / data[7], data[9], data[10], data[11]
	gum.told += 1
	DrawingView.drawings[GUM] = gum
end

-- Cette méthode permet d'appliquer les dessins reçus du serveur (voir Page:describe) ; `from` : position du joueur.
function DrawingView.apply(list, from: Vector3?)
	big = big or newBig()
	for _, data in list do
		local index = data[1]
		if index == GUM then
			noteGum(data)
			continue
		end
		local drawing = DrawingView.drawings[index]
		if not drawing then
			drawing = { index = index, shown = 0, level = 0, drawnAt = -10, bumpAt = -10 }
			DrawingView.drawings[index] = drawing
			if index <= SLOTS then
				drawing.sheet = newSheet(index)
			elseif index >= FIRST_DOODLE then
				drawing.sheet = newDoodle(index)
			else
				drawing.zone = index - SLOTS
			end
		end
		local previous, oldKind = drawing.state, drawing.kind
		local oldLevel = drawing.level
		drawing.state, drawing.kind, drawing.x, drawing.z, drawing.angle = data[2], data[3], data[4], data[5], data[6]
		drawing.level = data[8] / data[7]
		drawing.fresh, drawing.seconds = data[9], data[10]

		if drawing.zone then
			if big.id ~= drawing.kind then
				dressBig(drawing.kind)
			end
			-- Page neuve, ou zone entièrement effacée par la gomme ; à moitié effacée, sa peinture recule sans repartir de zéro
			if drawing.level == 0 and oldLevel > 0 or oldKind ~= drawing.kind then
				drawing.shown = 0
				drawing.plan = nil
			end
			big.line.Visible = true
		elseif drawing.state == "draw" or (previous == nil and drawing.state ~= "gone") then
			dress(drawing)
			drawing.shown = 0
			drawing.plan = nil
			drawing.drawnAt = clock
			if drawing.state ~= "draw" then
				drawing.seconds = 0.01
			end
			spread(drawing, 0)
			drawing.sheet.line.Visible = true
		elseif drawing.state == "rest" and previous ~= "rest" then
			drawing.poppedAt = clock
			if drawing.sheet.stain then
				drawing.sheet.stain.BackgroundColor3 = DrawingView.color(index)
			end
		end
		if drawing.state == "gone" and previous ~= "gone" then
			drawing.goneAt = clock
		end
		if drawing.level > 0 and not drawing.plan then
			aimBlots(drawing, from)
		end
		if oldKind == drawing.kind and drawing.level > oldLevel then
			drawing.bumpAt = clock
		end
		active[index] = true
	end
end

-- Cette méthode permet de savoir où dessiner une marque sur un dessin, ou une zone : sa toile, son milieu dessus, son côté en studs et,
-- sur la toile du grand dessin, en pixels. Rien s'il a quitté la page.
function DrawingView.host(index: number): (Instance?, UDim2, number?, number?)
	local drawing, middle = DrawingView.drawings[index], UDim2.fromScale(0.5, 0.5)
	if not drawing or drawing.state == "gone" or index == GUM then
		return nil, middle, nil, nil
	elseif drawing.zone then
		local touch, size = Drawings.BIG_ART[drawing.kind].zones[drawing.zone].touch[1], Drawings.BIG_SIZE
		local side = touch.radius * 2.4
		return big.canvas, UDim2.fromScale(0.5 + touch.x / size.x, 0.5 + touch.z / size.z), side, side * BIG_DENSITY
	end
	return drawing.sheet.frame or drawing.sheet.line.Parent, middle, DrawingView.sizeOf(drawing), nil
end

-- Cette méthode permet de faire sursauter un petit dessin sur sa feuille lorsqu'un coup le secoue.
function DrawingView.jolt(index: number)
	local drawing = DrawingView.drawings[index]
	if drawing and drawing.sheet and drawing.state == "alive" then
		drawing.joltAt = clock
		active[index] = true
	end
end

-- Cette méthode permet d'éclabousser un dessin, ou une zone, lorsqu'un coup le touche ; la zone sursaute aussi.
function DrawingView.splash(index: number, color: Color3)
	local drawing = DrawingView.drawings[index]
	-- La gomme encaisse à sa façon (GumView)
	if not drawing or drawing.state == "gone" or index == GUM then
		return
	end
	local host = if drawing.zone then big.zones[drawing.zone] else drawing.sheet
	if not host.splash then
		host.splash = newSplash(if drawing.zone then big.canvas elseif host.frame then host.frame else host.line.Parent)
	end
	if drawing.zone then
		local touch, size = Drawings.BIG_ART[drawing.kind].zones[drawing.zone].touch[1], Drawings.BIG_SIZE
		host.splash.frame.Position = UDim2.fromScale(0.5 + touch.x / size.x, 0.5 + touch.z / size.z)
		drawing.splashSide = touch.radius * 3 * BIG_DENSITY
	end
	for _, round in host.splash.rounds do
		round.BackgroundColor3 = color
	end
	drawing.splashAt = clock
	active[index] = true
end

-- Cette méthode permet d'animer une éclaboussure : elle claque d'un coup, puis s'efface. Renvoie vrai tant qu'elle se voit.
local function stepSplash(drawing, splash): boolean
	if not splash or not drawing.splashAt then
		return false
	end
	local t = (clock - drawing.splashAt) / SPLASH_SECONDS
	splash.frame.Visible = t < 1
	if t >= 1 then
		drawing.splashAt = nil
		return false
	end
	local open = math.min(t / 0.22, 1)
	local scale = open * (1 + 0.25 * math.sin(open * math.pi))
	splash.frame.Size = if drawing.splashSide
		then UDim2.fromOffset(drawing.splashSide * scale, drawing.splashSide * scale)
		else UDim2.fromScale(scale, scale)
	local fade = math.clamp((t - 0.35) / 0.65, 0, 1)
	for _, round in splash.rounds do
		round.BackgroundTransparency = fade
	end
	return true
end

-- Cette méthode permet d'animer une zone du grand dessin ; renvoie vrai tant qu'elle bouge.
local function stepZone(drawing, dt: number): boolean
	local zone = big.zones[drawing.zone]
	local goal = Coverage.visible(drawing.level)
	drawing.shown += (goal - drawing.shown) * math.min(dt * 9, 1)
	if math.abs(goal - drawing.shown) < 0.004 then
		drawing.shown = goal
	end
	spread(drawing, drawing.shown)
	zone.glow.Visible = drawing.fresh
	if drawing.fresh then
		zone.glow.BackgroundTransparency = 0.25 + 0.25 * math.sin(clock * 8 + drawing.index)
	end
	local isHit = stepSplash(drawing, zone.splash)
	local jolt = if isHit then math.max(1 - (clock - drawing.splashAt) / 0.3, 0) else 0
	local scale = 1 + 0.16 * jolt * math.cos((1 - jolt) * 9)
	zone.fill.Size = UDim2.fromScale(scale, scale)
	return isHit or drawing.fresh or drawing.shown ~= goal
end

-- Cette méthode permet de montrer la tache que laisse un dessin fini ; un griffonnage n'en laisse pas : il change de place.
local function stainWith(sheet, isVisible: boolean, transparency: number)
	if sheet.stain then
		sheet.stain.Visible = isVisible
		sheet.stain.BackgroundTransparency = transparency
	end
end

-- Cette méthode permet d'animer la vignette d'un griffonnage : elle se pose d'un coup sec, puis s'envole dès que le grand
-- dessin se lève, sans quoi elle flotterait sur la page nue. Renvoie vrai tant qu'elle bouge.
local function stepDoodle(drawing): boolean
	if drawing.state == "gone" then
		local left = 1 - (clock - (drawing.goneAt or 0)) / DOODLE_LEAVE
		place(drawing, math.max(left, 0))
		return left > 0
	elseif drawing.state == "rest" then
		place(drawing, 0)
		return false
	end
	local landed = math.clamp((clock - drawing.drawnAt) / DOODLE_LAND, 0, 1)
	place(drawing, landed + 0.25 * math.sin(landed * math.pi))
	return landed < 1
end

-- Cette méthode permet d'animer un petit dessin (tracé, peinture, halo, tache) ; renvoie vrai tant qu'il bouge.
local function stepDrawing(drawing, dt: number): boolean
	local sheet = drawing.sheet
	local busy = sheet.frame ~= nil and stepDoodle(drawing)
	local goal = if drawing.state == "alive" then Coverage.visible(drawing.level) else drawing.shown
	if drawing.state == "draw" or drawing.state == "alive" then
		local drawn = math.clamp((clock - drawing.drawnAt) / math.max(drawing.seconds, 0.01), 0, 1)
		sheet.pen.Enabled = drawn < 1
		if drawn < 1 then
			Paper.wipe(sheet.pen, drawn)
			busy = true
		end
		-- La tache du dessin d'avant s'efface à mesure que le crayon passe
		stainWith(sheet, drawing.poppedAt ~= nil and drawn < 1, 0.35 + 0.65 * drawn)
		if drawn >= 1 then
			drawing.poppedAt = nil
		end
	elseif drawing.state == "gone" then
		-- La page va tourner : le dessin l'attend tel quel, elle l'emportera (voir DrawingView.clear)
		drawing.fresh = false
		goal = drawing.shown
	else
		-- Fini : le dessin a quitté la page, il ne reste que sa tache
		sheet.line.Visible = false
		spread(drawing, 0)
		drawing.shown = 0
		goal = 0
		stainWith(sheet, drawing.state == "rest", 0.35)
	end
	if goal ~= drawing.shown then
		drawing.shown += (goal - drawing.shown) * math.min(dt * 9, 1)
		if math.abs(goal - drawing.shown) < 0.004 then
			drawing.shown = goal
		end
		spread(drawing, drawing.shown)
		busy = true
	end
	-- Secoué par un coup : il se trémousse de moins en moins
	if drawing.joltAt then
		local t = (clock - drawing.joltAt) / JOLT_SECONDS
		drawing.tilt = if t < 1 then JOLT_DEGREES * (1 - t) * math.sin(t * 26) else nil
		drawing.joltAt = if t < 1 then drawing.joltAt else nil
		if drawing.state == "alive" then
			place(drawing, 1 + 0.1 * math.max(1 - t, 0))
		end
		busy = true
	end
	-- Coup reçu : le papier sursaute
	local bump = (clock - drawing.bumpAt) / 0.22
	if bump < 1 then
		local lift = math.sin(math.max(bump, 0) * math.pi)
		if drawing.state == "alive" or not sheet.frame then
			place(drawing, 1 + 0.07 * lift)
		end
		busy = true
	elseif drawing.bumpAt > 0 then
		if drawing.state == "alive" or not sheet.frame then
			place(drawing, 1)
		end
		drawing.bumpAt = -10
	end
	sheet.glow.Visible = drawing.fresh
	if drawing.fresh then
		sheet.glow.BackgroundTransparency = 0.2 + 0.25 * math.sin(clock * 8 + drawing.index)
		busy = true
	end
	return stepSplash(drawing, sheet.splash) or busy
end

-- Cette méthode permet d'animer les dessins qui bougent à chaque image.
function DrawingView.step(dt: number)
	clock += dt
	for index in active do
		local drawing = DrawingView.drawings[index]
		local busy = if drawing.zone then stepZone(drawing, dt) else stepDrawing(drawing, dt)
		if not busy then
			active[index] = nil
		end
	end
end

-- Cette méthode permet de retirer le grand dessin du sol lorsqu'il se lève pour de bon.
function DrawingView.hideBig()
	if big then
		big.line.Visible = false
		for _, zone in big.zones do
			zone.fill.Visible = false
			zone.glow.Visible = false
			if zone.splash then
				zone.splash.frame.Visible = false
			end
		end
		for index, drawing in DrawingView.drawings do
			if drawing.zone then
				drawing.shown, drawing.level = 0, 0
				active[index] = nil
			end
		end
	end
end

-- Cette méthode permet de lister les feuilles encore visibles lorsque la page qui tourne doit les emporter.
function DrawingView.visibleSheets(): { BasePart }
	local list = {}
	for _, drawing in DrawingView.drawings do
		if drawing.sheet and drawing.sheet.part and drawing.sheet.line.Visible then
			table.insert(list, drawing.sheet.part)
		end
	end
	return list
end

-- Cette méthode permet de vider la page lorsque la feuille est partie avec ses dessins.
function DrawingView.clear()
	for _, drawing in DrawingView.drawings do
		if drawing.sheet and drawing.state == "gone" then
			drawing.sheet.line.Visible = false
			stainWith(drawing.sheet, false, 1)
			drawing.shown = 0
			drawing.poppedAt = nil
			spread(drawing, 0)
		end
	end
end

-- Cette méthode permet de savoir ce que le grand crayon trace en ce moment : renvoie le dessin et l'avancement (0 à 1).
function DrawingView.drawingNow()
	local latest, progress = nil, 0
	for _, drawing in DrawingView.drawings do
		if drawing.state == "draw" and (not latest or drawing.drawnAt > latest.drawnAt) then
			latest = drawing
			progress = math.clamp((clock - drawing.drawnAt) / math.max(drawing.seconds, 0.01), 0, 1)
		end
	end
	return latest, progress
end

return DrawingView
