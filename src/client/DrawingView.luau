-- Dessins du joueur sur la page : trait au crayon, taches de peinture qui s'étalent, halo de la peinture fraîche, tache
-- laissée au sol. L'état vient du serveur (canal Drawings) ; ce module ne décide de rien.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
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
local clock = 0
-- Dessins dont l'image change en ce moment : les seuls recalculés à chaque image
local active = {}
local big

-- Trois taches se partagent un dessin : chacune apparaît à son tour, puis toutes grandissent jusqu'à le couvrir
local BLOT_STARTS = { 0, 0.22, 0.5 }

-- Cette méthode permet de connaître la couleur de l'encre d'un dessin lorsque ses gouttes partent dans les bocaux.
function DrawingView.color(index: number): Color3
	local drawing = DrawingView.drawings[index]
	local kind = drawing and Drawings.KINDS[drawing.kind]
	return ModelKit.PAINTS[if kind then kind.ink else (index % #ModelKit.PAINTS) + 1]
end

-- Cette méthode permet de connaître le centre d'un dessin au sol lorsqu'un effet doit partir de là.
function DrawingView.position(index: number): Vector3
	local drawing = DrawingView.drawings[index]
	return Vector3.new(drawing.x, Layout.PAGE_Y, drawing.z)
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
	for at in BLOT_STARTS do
		local fill = Paper.image(canvas, "", 3 + at)
		sheet.blots[at] = { fill = fill, gradient = Paper.gradient(fill, "blot") }
	end
	part.Parent = DrawingView.folder
	return sheet
end

-- Cette méthode permet de fabriquer la grande feuille du grand dessin : un trait, et une image par zone.
local function newBig()
	local size = Drawings.BIG_SIZE
	local part = Paper.part("BigDrawing", Vector3.new(size.z, 0.05, size.x))
	part.CFrame = Paper.flat(Layout.BIG.x, Layout.PAGE_Y + 0.03, Layout.BIG.z, 0)
	local canvas = Paper.canvas(part, Enum.NormalId.Top, size.x, size.z)
	canvas.CanvasSize = Vector2.new(size.x, size.z) * 12
	local sheet =
		{ part = part, y = Layout.PAGE_Y + 0.03, line = Paper.image(canvas, Drawings.BIG_LINE, 2), zones = {} }
	for zone, spot in Drawings.ZONES do
		local glow = Paper.disc(canvas, "Glow", ModelKit.GOLD, 1)
		glow.Position = UDim2.fromScale(0.5 + spot.x / size.x, 0.5 + spot.z / size.z)
		glow.Size = UDim2.fromOffset(spot.radius * 2.9 * 12, spot.radius * 2.9 * 12)
		local fill = Paper.image(canvas, spot.image, 3)
		local gradient = Paper.gradient(fill, "blot")
		gradient.Offset = Vector2.new(spot.x / size.x, spot.z / size.z)
		sheet.zones[zone] = { fill = fill, gradient = gradient, glow = glow }
	end
	part.Parent = DrawingView.folder
	return sheet
end

-- Cette méthode permet d'étaler la peinture d'un dessin jusqu'à `level` (0 à 1) lorsqu'elle avance.
local function spread(drawing, level: number)
	for at, blot in drawing.sheet.blots do
		local start = BLOT_STARTS[at]
		local own = (level - start) / (1 - start)
		blot.fill.Visible = level > 0 and own > 0
		if own > 0 then
			-- Une tache naît déjà large (un coup de pinceau se voit), et à 1 elle couvre le carré entier ;
			-- avant, il reste toujours du trait nu à voir : le dessin ne doit pas paraître fini trop tôt
			blot.gradient.Scale = if level >= 1 then 2.4 else 0.32 + own * 0.72
		end
	end
end

-- Cette méthode permet d'étaler la peinture d'une zone du grand dessin lorsqu'elle avance.
local function spreadZone(drawing, level: number)
	local zone = big.zones[drawing.zone]
	local spot = Drawings.ZONES[drawing.zone]
	zone.fill.Visible = level > 0
	zone.gradient.Enabled = level < 1
	if level > 0 and level < 1 then
		zone.gradient.Scale = (0.3 + level * 0.75) * spot.spread * 2 / Drawings.BIG_SIZE.x
	end
end

-- Cette méthode permet de tirer la place des taches lorsqu'un dessin est touché pour la première fois ; la première part
-- du côté où se tient le joueur.
local function aimBlots(drawing, from: Vector3?)
	local side = if from
		then CFrame.Angles(0, -math.rad(drawing.angle), 0) * (from - DrawingView.position(drawing.index))
		else Vector3.zero
	local length = math.max(side.Magnitude, 1)
	for at, blot in drawing.sheet.blots do
		if at == 1 then
			blot.gradient.Offset = Vector2.new(side.X, side.Z) / length * 0.26
		else
			local angle = random:NextNumber(0, math.pi * 2)
			blot.gradient.Offset = Vector2.new(math.cos(angle), math.sin(angle)) * 0.3
		end
	end
end

-- Cette méthode permet de poser un petit dessin à sa place, avec ses images, lorsqu'il va être tracé.
local function dress(drawing)
	local sheet = drawing.sheet
	local size = Drawings.CLASS_SIZE[Drawings.KINDS[drawing.kind].class]
	sheet.part.Size = Vector3.new(size, 0.05, size)
	sheet.part.CFrame = Paper.flat(drawing.x, sheet.y, drawing.z, drawing.angle)
	Paper.setImage(sheet.line, Drawings.KINDS[drawing.kind].line)
	for _, blot in sheet.blots do
		Paper.setImage(blot.fill, Drawings.KINDS[drawing.kind].fill)
	end
	sheet.stain.BackgroundColor3 = DrawingView.color(drawing.index)
end

-- Cette méthode permet d'appliquer les dessins reçus du serveur (voir Page:describe) ; `from` : position du joueur.
function DrawingView.apply(list, from: Vector3?)
	big = big or newBig()
	for _, data in list do
		local index = data[1]
		local drawing = DrawingView.drawings[index]
		if not drawing then
			drawing = { index = index, shown = 0, level = 0, drawnAt = -10, bumpAt = -10 }
			DrawingView.drawings[index] = drawing
			if data[3] ~= "zone" then
				drawing.sheet = newSheet(index)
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
			if drawing.level < oldLevel then
				drawing.shown = 0
			end
			big.line.Visible = true
		elseif drawing.state == "draw" or (previous == nil and drawing.state ~= "gone") then
			dress(drawing)
			drawing.shown = 0
			drawing.drawnAt = clock
			if drawing.state ~= "draw" then
				drawing.seconds = 0.01
			end
			spread(drawing, 0)
			drawing.sheet.line.Visible = true
		elseif drawing.state == "alive" and oldLevel == 0 and drawing.level > 0 then
			aimBlots(drawing, from)
		elseif drawing.state == "rest" and previous ~= "rest" then
			drawing.poppedAt = clock
			drawing.sheet.stain.BackgroundColor3 = DrawingView.color(index)
		end
		if oldKind == drawing.kind and drawing.level > oldLevel then
			drawing.bumpAt = clock
		end
		active[index] = true
	end
end

-- Cette méthode permet d'animer une zone du grand dessin ; renvoie vrai tant qu'elle bouge.
local function stepZone(drawing, dt: number): boolean
	local zone = big.zones[drawing.zone]
	local goal = if drawing.state == "done" then 1 else drawing.level
	drawing.shown += (goal - drawing.shown) * math.min(dt * 9, 1)
	if math.abs(goal - drawing.shown) < 0.004 then
		drawing.shown = goal
	end
	spreadZone(drawing, drawing.shown)
	zone.glow.Visible = drawing.fresh
	if drawing.fresh then
		zone.glow.BackgroundTransparency = 0.25 + 0.25 * math.sin(clock * 8 + drawing.index)
	end
	return drawing.fresh or drawing.shown ~= goal
end

-- Cette méthode permet d'animer un petit dessin (tracé, peinture, halo, tache) ; renvoie vrai tant qu'il bouge.
local function stepDrawing(drawing, dt: number): boolean
	local sheet = drawing.sheet
	local busy = false
	local goal = if drawing.state == "alive" then drawing.level else drawing.shown
	if drawing.state == "draw" or drawing.state == "alive" then
		local drawn = math.clamp((clock - drawing.drawnAt) / math.max(drawing.seconds, 0.01), 0, 1)
		sheet.pen.Enabled = drawn < 1
		if drawn < 1 then
			Paper.wipe(sheet.pen, drawn)
			busy = true
		end
		-- La tache du dessin d'avant s'efface à mesure que le crayon passe
		sheet.stain.Visible = drawing.poppedAt ~= nil and drawn < 1
		sheet.stain.BackgroundTransparency = 0.35 + 0.65 * drawn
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
		sheet.stain.Visible = drawing.state == "rest"
		sheet.stain.BackgroundTransparency = 0.35
	end
	if goal ~= drawing.shown then
		drawing.shown += (goal - drawing.shown) * math.min(dt * 9, 1)
		if math.abs(goal - drawing.shown) < 0.004 then
			drawing.shown = goal
		end
		spread(drawing, drawing.shown)
		busy = true
	end
	-- Coup reçu : le papier sursaute
	local bump = (clock - drawing.bumpAt) / 0.22
	if bump < 1 then
		local lift = math.sin(math.max(bump, 0) * math.pi)
		local scale = 1 + 0.07 * lift
		local size = Drawings.CLASS_SIZE[Drawings.KINDS[drawing.kind].class] * scale
		sheet.part.Size = Vector3.new(size, 0.05, size)
		busy = true
	elseif drawing.bumpAt > 0 then
		local size = Drawings.CLASS_SIZE[Drawings.KINDS[drawing.kind].class]
		sheet.part.Size = Vector3.new(size, 0.05, size)
		drawing.bumpAt = -10
	end
	sheet.glow.Visible = drawing.fresh
	if drawing.fresh then
		sheet.glow.BackgroundTransparency = 0.2 + 0.25 * math.sin(clock * 8 + drawing.index)
		busy = true
	end
	return busy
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
		if drawing.sheet and drawing.sheet.line.Visible then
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
			drawing.sheet.stain.Visible = false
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
