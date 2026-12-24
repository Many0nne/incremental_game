-- Dessins du joueur sur toutes les pages (shared/Fields) : trait au crayon, taches de peinture qui s'étalent, halo de la peinture fraîche, tache
-- laissée au sol. Les griffonnages, sur leur autocollant, vivent sur la toile du grand dessin. L'état vient du serveur (canal Drawings) ; ce module ne décide de rien.
-- Page proche : une feuille par dessin. Page lointaine : les mêmes images, au même endroit, sur une seule toile ; elles passent de l'une à
-- l'autre telles quelles, rien ne change donc à l'écran quand on arrive.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Coverage = require(Shared:WaitForChild("Coverage"))
local Drawings = require(Shared:WaitForChild("Drawings"))
local Fields = require(Shared:WaitForChild("Fields"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))

local DrawingView = {
	-- [clé] = dessin, toutes pages confondues : le numéro que donne le serveur ne vaut que sur sa page (voir `key`)
	drawings = {},
	-- [id de Fields] = ce qu'on affiche d'une page ; `here` : celle où est le joueur, ou la dernière quittée
	pages = {},
	here = nil :: any,
	folder = Instance.new("Folder"),
}

DrawingView.folder.Name = "Drawings"
DrawingView.folder.Parent = workspace

local random = Random.new()
-- Écart entre les clés de deux pages : bien plus que de dessins sur l'une d'elles
local KEYS = 1000
-- Distance au bord d'une page (studs) où ses dessins prennent chacun leur feuille, puis où ils la rendent ; et combien en changent par image
local NEAR, LEAVE, MOVED = 40, 60, 4
-- Pixels par stud de la toile d'une page lointaine
local FAR_DENSITY = 8
-- Très loin : distance au bord où toute la page est aplatie en une seule image, puis où elle retrouve ses dessins ; pixels par stud de cette image.
-- Pas plus fine : réduite à l'écran, elle hacherait les traits
local FLAT, UNFLAT, FLAT_DENSITY = 100, 90, 2.5
-- Chaque feuille est un rien plus haute que la précédente, sinon deux images au même niveau scintilleraient : ce pas, et la hauteur de toutes
local STEP, STACK = 0.006, 0.132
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
-- Dessins qui doivent changer de toile, et feuilles qui ne servent plus
local moving, spare = {}, {}

-- Le numéro d'un dessin suit son rang sur la page : les petits et moyens, les zones du grand dessin, puis les griffonnages
for order, field in Fields.LIST do
	local slots = field.small + field.medium
	DrawingView.pages[field.id] = {
		field = field,
		base = (order - 1) * KEYS,
		slots = slots,
		firstDoodle = slots + (if field.big then Drawings.BIG_ZONES else 0) + 1,
		step = math.min(STEP, STACK / math.max(slots, 1)),
		isNear = order == 1,
		isFlat = false,
		-- Sa feuille se tourne : elle reste en détail jusqu'à ce que ses dessins soient partis avec
		isTurning = false,
		big = nil :: any,
		far = nil :: any,
	}
end
DrawingView.here = DrawingView.pages[Fields.LIST[1].id]

-- Trois taches se partagent un dessin : chacune apparaît à son tour, puis toutes grandissent jusqu'à le couvrir
local BLOTS = 3

-- Cette méthode permet de retrouver un dessin dans `drawings` d'après sa page et le numéro que lui donne le serveur.
function DrawingView.key(id: string, index: number): number
	return DrawingView.pages[id].base + index
end

-- Cette méthode permet de savoir si un point est sur la page où est le joueur, à une marge près.
function DrawingView.covers(x: number, z: number, margin: number): boolean
	return Fields.covers(DrawingView.here.field, x, z, margin)
end

-- Cette méthode permet de situer le milieu du grand dessin d'une page ; celui de la page s'il n'y en a pas.
function DrawingView.center(id: string): Vector3
	local field = DrawingView.pages[id].field
	local big = field.big or { x = 0, z = 0 }
	return Vector3.new(field.x + big.x, field.y, field.z + big.z)
end

-- Cette méthode permet de connaître la couleur de l'encre d'un dessin lorsque ses gouttes partent dans les bocaux.
function DrawingView.color(index: number): Color3
	local drawing = DrawingView.drawings[index]
	local source = if drawing.zone
		then Drawings.BIG_ART[drawing.kind].zones[drawing.zone]
		else Drawings.KINDS[drawing.kind]
	return ModelKit.PAINTS[source.ink]
end

-- Cette méthode permet de connaître le côté d'un dessin, en studs, lorsqu'on le pose, le trace ou le fait se lever.
function DrawingView.sizeOf(drawing): number
	return Drawings.CLASS_SIZE[if drawing.isDoodle then "doodle" else Drawings.KINDS[drawing.kind].class]
end

-- Cette méthode permet de connaître le centre d'un dessin au sol lorsqu'un effet doit partir de là.
function DrawingView.position(index: number): Vector3
	local drawing = DrawingView.drawings[index]
	return Vector3.new(drawing.x, drawing.page.field.y, drawing.z)
end

-- Cette méthode permet de connaître le point d'un dessin, ou d'une zone, où sa peinture se voit : là où un coup arrive.
function DrawingView.heart(index: number): Vector3
	local drawing = DrawingView.drawings[index]
	if drawing.zone then
		local touch = Drawings.BIG_ART[drawing.kind].zones[drawing.zone].touch[1]
		return DrawingView.center(drawing.page.field.id) + Vector3.new(touch.x, 0, touch.z)
	end
	return DrawingView.position(index)
end

-- Cette méthode permet de fabriquer un petit dessin lorsque sa place apparaît : son cadre et son trait. Le reste attend `complete` : une page
-- qu'on ne voit que de loin n'en a pas besoin.
local function newSheet(page, slot: number)
	local root = Instance.new("Frame")
	root.Name = "Art"
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.BackgroundTransparency = 1
	local sheet: any = {
		root = root,
		slot = slot,
		-- Sa feuille, seulement de près
		part = nil,
		y = page.field.y + 0.04 + slot * page.step,
		line = Paper.image(root, "", 3),
		blots = {},
	}
	sheet.pen = Paper.gradient(sheet.line, "wipe")
	return sheet
end

-- Cette méthode permet d'ajouter à un petit dessin sa tache, son halo et sa peinture, la première fois qu'il en a besoin.
local function complete(drawing)
	local sheet = drawing.sheet
	if sheet.frame or sheet.stain then
		return
	end
	sheet.stain = Paper.disc(sheet.root, "Stain", DrawingView.color(drawing.index), 1)
	sheet.glow = Paper.disc(sheet.root, "Glow", ModelKit.GOLD, 2)
	for at = 1, BLOTS do
		local fill = Paper.image(sheet.root, Drawings.KINDS[drawing.kind].fill, 3 + at)
		fill.Visible = false
		sheet.blots[at] = { fill = fill, gradient = Paper.gradient(fill, "blot") }
	end
end

-- Cette méthode permet d'aplatir une toile en une seule image (`isFlat`), un appel de rendu au lieu d'un par dessin, ou de lui rendre sa finesse ;
-- `size` : sa taille en studs, `density` : ses pixels par stud de près.
local function flatten(canvas: SurfaceGui, isFlat: boolean, size: Vector2, density: number)
	local group = canvas:FindFirstChild("Flat") :: CanvasGroup?
	if not group then
		if not isFlat then
			return
		end
		local new = Instance.new("CanvasGroup")
		new.Name = "Flat"
		new.Size = UDim2.fromScale(1, 1)
		new.BackgroundTransparency = 1
		new.Parent = canvas
		group = new
	end
	for _, item in (if isFlat then canvas else group :: Instance):GetChildren() do
		if item:IsA("GuiObject") and item ~= group then
			item.Parent = if isFlat then group else canvas
		end
	end
	canvas.CanvasSize = size * (if isFlat then FLAT_DENSITY else density)
end

-- Cette méthode permet d'aplatir une page lointaine et son grand dessin, ou de leur rendre leur finesse.
local function flattenPage(page, isFlat: boolean)
	page.isFlat = isFlat
	if page.far then
		flatten(page.far, isFlat, Vector2.new(page.field.halfX, page.field.halfZ) * 2, FAR_DENSITY)
	end
	if page.big then
		flatten(page.big.canvas, isFlat, Vector2.new(Drawings.BIG_SIZE.x, Drawings.BIG_SIZE.z), BIG_DENSITY)
	end
end

-- Cette méthode permet d'ouvrir la toile unique où une page montre tous ses dessins de loin ; renvoie où les ranger.
local function farCanvas(page): Instance
	if not page.far then
		local field = page.field
		local width, depth = field.halfX * 2, field.halfZ * 2
		local part = Paper.part("FarDrawings", Vector3.new(depth, 0.05, width))
		part.CFrame = Paper.flat(field.x, field.y + 0.04, field.z, 0)
		page.far = Paper.canvas(part, Enum.NormalId.Top, width, depth)
		page.far.CanvasSize = Vector2.new(width, depth) * FAR_DENSITY
		part.Parent = DrawingView.folder
		if page.isFlat then
			flattenPage(page, true)
		end
	end
	return if page.isFlat then page.far:FindFirstChild("Flat") else page.far
end

-- Cette méthode permet de fabriquer la grande feuille des grands dessins d'une page : un trait, et une image par zone, que `dressBig`
-- remplit.
local function newBig(page)
	local size, center = Drawings.BIG_SIZE, DrawingView.center(page.field.id)
	local part = Paper.part("BigDrawing", Vector3.new(size.z, 0.05, size.x))
	part.CFrame = Paper.flat(center.X, center.Y + 0.03, center.Z, 0)
	local canvas = Paper.canvas(part, Enum.NormalId.Top, size.x, size.z)
	canvas.CanvasSize = Vector2.new(size.x, size.z) * BIG_DENSITY
	local sheet: any = { part = part, canvas = canvas, center = center, line = Paper.image(canvas, "", 2), zones = {} }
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
local function newDoodle(page, slot: number)
	local frame = Instance.new("Frame")
	frame.Name = `Doodle{slot}`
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
	frame.Parent = page.big.canvas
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
	if sheet.part then
		sheet.part.Size = Vector3.new(size, 0.05, size)
		sheet.part.CFrame = Paper.flat(drawing.x, sheet.y, drawing.z, drawing.angle + (drawing.tilt or 0))
		return
	end
	-- À plat sur une toile plus grande que lui : celle du grand dessin, ou celle de toute la page vue de loin
	local field, frame = drawing.page.field, sheet.frame or sheet.root
	local x, z, wide, deep = field.x, field.z, field.halfX * 2, field.halfZ * 2
	if sheet.frame then
		local center = drawing.page.big.center
		x, z, wide, deep = center.X, center.Z, Drawings.BIG_SIZE.x, Drawings.BIG_SIZE.z
		frame.Visible = scale > 0
	end
	-- En parts de la toile : elle change de finesse avec la distance, pas ses dessins
	frame.Size = UDim2.fromScale(size / wide, size / deep)
	frame.Position = UDim2.fromScale(0.5 + (drawing.x - x) / wide, 0.5 + (drawing.z - z) / deep)
	frame.Rotation = -drawing.angle - (drawing.tilt or 0)
end

-- Cette méthode permet de donner sa propre feuille à un petit dessin dont la page est proche (`isNear`), ou de le remettre sur la toile
-- commune ; ses images, elles, ne changent pas.
local function mount(drawing, isNear: boolean)
	local sheet = drawing.sheet
	drawing.isMounted = true
	if isNear then
		complete(drawing)
		local held = table.remove(spare)
		if not held then
			local part = Paper.part("Drawing", Vector3.new(1, 0.05, 1))
			held = { part = part, canvas = Paper.canvas(part, Enum.NormalId.Top, 16, 16) }
		end
		held.part.Name = `Drawing{sheet.slot}`
		sheet.part, sheet.canvas = held.part, held.canvas
		sheet.root.Position, sheet.root.Size, sheet.root.Rotation = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), 0
		place(drawing, 1)
		sheet.root.Parent = held.canvas
		held.part.Parent = DrawingView.folder
		return
	end
	local part, canvas = sheet.part, sheet.canvas
	sheet.part, sheet.canvas = nil, nil
	place(drawing, 1)
	sheet.root.Parent = farCanvas(drawing.page)
	if part then
		part.Parent = nil
		table.insert(spare, { part = part, canvas = canvas })
	end
end

-- Cette méthode permet de mettre un autre grand dessin sur sa feuille lorsqu'une page arrive.
local function dressBig(big, id: string)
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
		grow(drawing, drawing.page.big.zones[drawing.zone], 1, share)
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
		blots = { drawing.page.big.zones[drawing.zone] }
		aimed = {
			Coverage.aimZone(
				{ x = spot.x / size.x, y = spot.z / size.z },
				spot.width / size.x,
				spot.depth / size.z,
				angle
			),
		}
	else
		complete(drawing)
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

-- Cette méthode permet de savoir si un dessin doit se tracer sous les yeux du joueur : le crayon y est, ou il a changé pendant que le joueur
-- était ailleurs.
local function isRedrawn(drawing, previous: string?, oldKind: string?): boolean
	return drawing.state == "draw"
		or previous == nil and drawing.state ~= "gone"
		or drawing.state == "alive" and (previous == "rest" or previous == "gone" or oldKind ~= drawing.kind)
end

-- Cette méthode permet d'appliquer les dessins de la page `id` reçus du serveur (voir Page:describe) ; `from` : position du joueur.
function DrawingView.apply(list, id: string, from: Vector3?)
	local page = DrawingView.pages[id]
	if page.field.big and not page.big then
		page.big = newBig(page)
	end
	local big = page.big
	for _, data in list do
		local slot = data[1]
		local index = page.base + slot
		local drawing = DrawingView.drawings[index]
		if not drawing then
			drawing = { index = index, page = page, shown = 0, level = 0, drawnAt = -10, bumpAt = -10 }
			DrawingView.drawings[index] = drawing
			if slot <= page.slots then
				drawing.sheet = newSheet(page, slot)
			elseif slot >= page.firstDoodle then
				drawing.isDoodle = true
				drawing.sheet = newDoodle(page, slot)
			else
				drawing.zone = slot - page.slots
			end
		end
		local previous, oldKind = drawing.state, drawing.kind
		local oldLevel = drawing.level
		drawing.state, drawing.kind, drawing.x, drawing.z, drawing.angle = data[2], data[3], data[4], data[5], data[6]
		drawing.level = data[8] / data[7]
		drawing.fresh, drawing.seconds = data[9], data[10]

		if drawing.zone then
			if big.id ~= drawing.kind then
				dressBig(big, drawing.kind)
			end
			-- Page neuve
			if drawing.level == 0 and oldLevel > 0 or oldKind ~= drawing.kind then
				drawing.shown = 0
				drawing.plan = nil
			end
			big.line.Visible = true
		elseif isRedrawn(drawing, previous, oldKind) then
			if not drawing.isMounted and not drawing.isDoodle then
				mount(drawing, page.isNear)
			end
			dress(drawing)
			drawing.shown = 0
			drawing.plan = nil
			drawing.drawnAt = clock
			if previous == nil and drawing.state ~= "draw" then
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
	if not drawing or drawing.state == "gone" then
		return nil, middle, nil, nil
	elseif drawing.zone then
		local touch, size = Drawings.BIG_ART[drawing.kind].zones[drawing.zone].touch[1], Drawings.BIG_SIZE
		local side = touch.radius * 2.4
		return drawing.page.big.canvas,
			UDim2.fromScale(0.5 + touch.x / size.x, 0.5 + touch.z / size.z),
			side,
			side * BIG_DENSITY
	end
	return drawing.sheet.frame or drawing.sheet.root, middle, DrawingView.sizeOf(drawing), nil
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
	if not drawing or drawing.state == "gone" then
		return
	end
	local big = drawing.page.big
	local host = if drawing.zone then big.zones[drawing.zone] else drawing.sheet
	if not host.splash then
		host.splash = newSplash(if drawing.zone then big.canvas else host.frame or host.root)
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

-- Cette méthode permet de savoir si la peinture fraîche d'un dessin brille : sur une page quittée, le temps s'est arrêté, rien ne presse.
local function isShining(drawing): boolean
	return drawing.fresh == true and drawing.page == DrawingView.here
end

-- Cette méthode permet d'animer une zone du grand dessin ; renvoie vrai tant qu'elle bouge.
local function stepZone(drawing, dt: number): boolean
	local zone, isFresh = drawing.page.big.zones[drawing.zone], isShining(drawing)
	local goal = Coverage.visible(drawing.level)
	drawing.shown += (goal - drawing.shown) * math.min(dt * 9, 1)
	if math.abs(goal - drawing.shown) < 0.004 then
		drawing.shown = goal
	end
	spread(drawing, drawing.shown)
	zone.glow.Visible = isFresh
	if isFresh then
		zone.glow.BackgroundTransparency = 0.25 + 0.25 * math.sin(clock * 8 + drawing.index)
	end
	local isHit = stepSplash(drawing, zone.splash)
	local jolt = if isHit then math.max(1 - (clock - drawing.splashAt) / 0.3, 0) else 0
	local scale = 1 + 0.16 * jolt * math.cos((1 - jolt) * 9)
	zone.fill.Size = UDim2.fromScale(scale, scale)
	return isHit or isFresh or drawing.shown ~= goal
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
	local isFresh = isShining(drawing)
	if sheet.glow then
		sheet.glow.Visible = isFresh
	end
	if isFresh then
		sheet.glow.BackgroundTransparency = 0.2 + 0.25 * math.sin(clock * 8 + drawing.index)
		busy = true
	end
	return stepSplash(drawing, sheet.splash) or busy
end

-- Cette méthode permet de réveiller les dessins d'une page, dont l'éclat dépend de la présence du joueur.
local function wake(page)
	for index, drawing in DrawingView.drawings do
		if drawing.page == page then
			active[index] = true
		end
	end
end

-- Cette méthode permet de suivre le joueur d'une page à l'autre lorsque le serveur annonce qu'il en a changé.
function DrawingView.enter(id: string)
	local left, page = DrawingView.here, DrawingView.pages[id]
	if left ~= page then
		DrawingView.here = page
		wake(left)
		wake(page)
	end
end

-- Cette méthode permet de décider quelles pages se montrent en détail lorsque le joueur est en `from`.
local function watch(from: Vector3)
	for _, page in DrawingView.pages do
		local gap = Fields.distance(page.field, from.X, from.Z)
		local isNear = page.isTurning or gap <= (if page.isNear then LEAVE else NEAR)
		local isFlat = not isNear and gap > (if page.isFlat then UNFLAT else FLAT)
		if isFlat ~= page.isFlat then
			flattenPage(page, isFlat)
		end
		if isNear ~= page.isNear then
			page.isNear = isNear
			for _, drawing in DrawingView.drawings do
				if drawing.page == page and drawing.sheet and drawing.sheet.root then
					moving[drawing] = true
				end
			end
		end
	end
end

-- Cette méthode permet de changer de toile les dessins qui l'attendent, quelques-uns par image : tous à la fois, l'image sauterait.
local function shift()
	local left = MOVED
	for drawing in moving do
		moving[drawing] = nil
		if (drawing.sheet.part ~= nil) ~= drawing.page.isNear then
			mount(drawing, drawing.page.isNear)
			left -= 1
			if left == 0 then
				return
			end
		end
	end
end

-- Cette méthode permet d'animer les dessins qui bougent à chaque image ; `from` : position du joueur.
function DrawingView.step(dt: number, from: Vector3?)
	clock += dt
	if from then
		watch(from)
	end
	shift()
	for index in active do
		local drawing = DrawingView.drawings[index]
		local busy = if drawing.zone then stepZone(drawing, dt) else stepDrawing(drawing, dt)
		if not busy then
			active[index] = nil
		end
	end
end

-- Cette méthode permet de retirer du sol le grand dessin d'une page lorsqu'il se lève pour de bon : elle va se tourner.
function DrawingView.hideBig(id: string)
	local page = DrawingView.pages[id]
	local big = page.big
	page.isTurning = true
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
			if drawing.zone and drawing.page == page then
				drawing.shown, drawing.level = 0, 0
				active[index] = nil
			end
		end
	end
end

-- Cette méthode permet de lister les feuilles encore visibles d'une page lorsque, en se tournant, elle doit les emporter.
function DrawingView.visibleSheets(id: string): { BasePart }
	local list, page = {}, DrawingView.pages[id]
	for _, drawing in DrawingView.drawings do
		if drawing.page == page and drawing.sheet and drawing.sheet.part and drawing.sheet.line.Visible then
			table.insert(list, drawing.sheet.part)
		end
	end
	return list
end

-- Cette méthode permet de vider une page lorsque la feuille est partie avec ses dessins.
function DrawingView.clear(id: string)
	local page = DrawingView.pages[id]
	page.isTurning = false
	for _, drawing in DrawingView.drawings do
		if drawing.page == page and drawing.sheet and drawing.state == "gone" then
			drawing.sheet.line.Visible = false
			stainWith(drawing.sheet, false, 1)
			drawing.shown = 0
			drawing.poppedAt = nil
			spread(drawing, 0)
		end
	end
end

-- Cette méthode permet de savoir ce que le grand crayon trace en ce moment sur la page du joueur : renvoie le dessin et l'avancement (0 à 1).
function DrawingView.drawingNow()
	local latest, progress = nil, 0
	for _, drawing in DrawingView.drawings do
		local isHere = drawing.state == "draw" and drawing.page == DrawingView.here
		if isHere and (not latest or drawing.drawnAt > latest.drawnAt) then
			latest = drawing
			progress = math.clamp((clock - drawing.drawnAt) / math.max(drawing.seconds, 0.01), 0, 1)
		end
	end
	return latest, progress
end

return DrawingView
