-- Dessins du joueur sur la page : trait au crayon, taches de peinture qui s'étalent, halo de la peinture fraîche, tache
-- laissée au sol. L'état vient du serveur (canal Drawings) ; ce module ne décide de rien.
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
	return ModelKit.PAINTS[source.ink]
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
	canvas.CanvasSize = Vector2.new(size.x, size.z) * 12
	local sheet = { part = part, y = Layout.PAGE_Y + 0.03, line = Paper.image(canvas, "", 2), zones = {} }
	for zone = 1, Drawings.BIG_ZONES do
		local glow = Paper.disc(canvas, "Glow", ModelKit.GOLD, 1)
		local fill = Paper.image(canvas, "", 3)
		sheet.zones[zone] = { fill = fill, gradient = Paper.gradient(fill, "blot"), glow = glow }
	end
	part.Parent = DrawingView.folder
	return sheet
end

-- Cette méthode permet de mettre un autre grand dessin sur sa feuille lorsqu'une page arrive.
local function dressBig(id: string)
	local art, size = Drawings.BIG_ART[id], Drawings.BIG_SIZE
	big.id = id
	Paper.setImage(big.line, art.line)
	for zone, spot in art.zones do
		local sheet = big.zones[zone]
		sheet.glow.Position = UDim2.fromScale(0.5 + spot.x / size.x, 0.5 + spot.z / size.z)
		sheet.glow.Size = UDim2.fromOffset(spot.radius * 2.9 * 12, spot.radius * 2.9 * 12)
		Paper.setImage(sheet.fill, spot.image)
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
			if index <= SLOTS then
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
			if big.id ~= drawing.kind then
				dressBig(drawing.kind)
			end
			if drawing.level < oldLevel or oldKind ~= drawing.kind then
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
			drawing.sheet.stain.BackgroundColor3 = DrawingView.color(index)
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
	return drawing.fresh or drawing.shown ~= goal
end

-- Cette méthode permet d'animer un petit dessin (tracé, peinture, halo, tache) ; renvoie vrai tant qu'il bouge.
local function stepDrawing(drawing, dt: number): boolean
	local sheet = drawing.sheet
	local busy = false
	local goal = if drawing.state == "alive" then Coverage.visible(drawing.level) else drawing.shown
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
