-- La vanne géante du quai, le grand but des deux premières heures : au trait, elle prend sa couleur par le bas à chaque gribouillis différent trouvé.
-- Un nouveau : une grosse goutte part du joueur, remplit une case, et le volant tourne d'un cran. Pleine, elle frémit ; puis sa porte se lève quand
-- il s'approche (SeaView donne le déroulé). Tant que The Deep End est en chantier, elle reste fermée, et un petit panneau le dit.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local PlaceModel = require(Shared:WaitForChild("Models"):WaitForChild("PlaceModel"))
local Sluice = require(Shared:WaitForChild("Sluice"))
local Zones = require(Shared:WaitForChild("Zones"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))

local LINE, FILL = "decor/vanne_trait", "decor/vanne_rempli"
local SPOT = Layout.SLUICE
local frame = PlaceModel.frame(FILL, SPOT.width)
-- Elle se dresse devant le barrage, de tant de studs
local AHEAD = 2.4

local BLUE, YELLOW, RED = Color3.fromRGB(33, 146, 255), Color3.fromRGB(255, 212, 13), Color3.fromRGB(255, 51, 85)
local STEEL, STONE = Color3.fromRGB(145, 152, 176), Color3.fromRGB(196, 202, 218)
-- L'encre des cases : jamais bleue, la porte l'est
local INKS = { ModelKit.PAINTS[1], ModelKit.GOLD, Color3.fromRGB(64, 200, 120) }
local OUTLINE = 0.24

-- Volumes calés sur le dessin : rectangle { gauche, haut, droite, bas } en pixels, façade avant, épaisseur, couleur une fois pleine
local BLOCKS = {
	{ rect = { 62, 196, 250, 684 }, front = 3.6, depth = 7, color = STONE },
	{ rect = { 788, 190, 960, 684 }, front = 3.6, depth = 7, color = STONE },
	{ rect = { 240, 270, 788, 684 }, front = 3, depth = 4.6, color = BLUE, isDoor = true },
	{ rect = { 122, 106, 896, 198 }, front = 3.6, depth = 5, color = YELLOW },
	{ rect = { 46, 152, 970, 188 }, front = 1.6, depth = 2, color = STEEL },
}
-- Morceaux du dessin collés sur leurs façades. Le volant, à part, laisse un trou dans la porte et dans la poutre
local PANELS = {
	{ rect = { 40, 204, 256, 694 }, front = 3.6 },
	{ rect = { 784, 204, 985, 718 }, front = 3.6 },
	{ rect = { 232, 262, 386, 345 }, front = 3, isDoor = true },
	{ rect = { 640, 262, 786, 345 }, front = 3, isDoor = true },
	{ rect = { 232, 345, 786, 692 }, front = 3, isDoor = true, hasCells = true },
	{ rect = { 40, 96, 392, 204 }, front = 3.6 },
	{ rect = { 632, 90, 985, 204 }, front = 3.6 },
}
-- Le dos de la porte, qu'on voit du fond de la mer une fois levée : sa façade arrière
local DOOR_BACK = 3 - 4.6
-- Une goutte part un peu après l'ouverture de la boulette, qui a toute l'attention
local DROP_AFTER = 0.8
local FLY_SECONDS, FILL_SECONDS, SPIN_SECONDS = 1.25, 0.6, 1.1
-- Pleine, elle frémit : durée d'un frisson, et tous les combien
local SHIVER, SHIVER_EVERY = 0.7, 2.8
local DRIP_EVERY, SEEN_FROM = 1.4, 130

local SluiceView = {}
local player = Players.LocalPlayer
local kit
local blocks, panels, cells, wheel, sign = {}, {}, {}, {}, nil
-- Cases pleines d'après le serveur (nil : pas encore su), cases dont la goutte est arrivée, couleur et volant affichés
local known: number? = nil
local landed, level, wheelFrom, spinAt = 0, 0, 0, -10
local flying = {}
local clock, nextDrip, wasNear, isShivering = 0, 0, false, false
-- Taille et place du moment (Sluice.pose) : tout est construit autour de l'origine, puis posé par `arrange`
local scale, home = 0, CFrame.identity
-- La porte, de 0 (fermée) à 1 (levée) ; tours que l'ouverture ajoute au volant ; le joueur, d'où partent les gouttes
local lift, spun, origin = 0, 0, Vector3.zero
-- Le panneau du chiffre reste à mettre à sa hauteur
local isNumberLate = false
-- Le panneau du chiffre (World/Docks) : il descend de tant de studs dans le barrage pendant que la porte se lève. { pièce, sa place }
local NUMBER_SINK = 17.6
local number: { { part: BasePart, home: CFrame } }? = nil
-- Ouverte, elle s'efface pour qui passe dessous : de 0 (pleine) à 1 (effacée), en tant de secondes
local FADE_SECONDS = 0.2
local faded = 0

-- Cette méthode permet de noter une pièce posée à la main, pour qu'elle frémisse avec les autres.
local function remember(part: Part, offset: CFrame, isDoor: boolean?)
	table.insert(
		kit.pieces,
		{ part = part, offset = offset, size = part.Size, group = if isDoor then "door" else "body" }
	)
end

-- Cette méthode permet de poser un morceau du dessin sur une façade, au trait et en couleur ; `isBack` : à l'arrière, retourné pour tomber sur les mêmes
-- volumes. Renvoie sa toile, en pixels du dessin.
local function addPanel(rect: { number }, z: number, isDoor: boolean?, isBack: boolean?)
	local width, height = rect[3] - rect[1], rect[4] - rect[2]
	local size = Vector3.new(width * frame.unit, height * frame.unit, 0.05)
	local part = Paper.part("SluicePanel", size)
	local canvas = Paper.canvas(part, if isBack then Enum.NormalId.Front else Enum.NormalId.Back, 1, 1)
	canvas.CanvasSize = Vector2.new(width, height)
	local images = {}
	for index, name in { LINE, FILL } do
		local image = Paper.image(canvas, name, index)
		image.ImageRectOffset = Vector2.new(if isBack then rect[3] else rect[1], rect[2])
		image.ImageRectSize = Vector2.new(if isBack then -width else width, height)
		images[index] = image
	end
	part.Parent = kit.model
	remember(part, CFrame.new(frame.x((rect[1] + rect[3]) / 2), frame.y((rect[2] + rect[4]) / 2), z), isDoor)
	local gradient = Paper.gradient(images[2], "wipe")
	gradient.Rotation = -90
	return canvas, images[2], gradient
end

-- Cette méthode permet de dessiner une case sur une face de la porte : un rond d'encre qui montera, son trait et son reflet ; `isBack` : au dos, à
-- l'envers.
local function addCell(canvas: SurfaceGui, rect: { number }, index: number, isBack: boolean?)
	local spot, side = Sluice.CELLS[index], Sluice.CELL_RADIUS * 2
	local cell = Instance.new("Frame")
	cell.Name = "Cell"
	cell.AnchorPoint = Vector2.new(0.5, 0.5)
	cell.Position = UDim2.fromOffset(if isBack then rect[3] - spot.x else spot.x - rect[1], spot.y - rect[2])
	cell.Size = UDim2.fromOffset(side, side)
	cell.BackgroundColor3 = INKS[(index - 1) % #INKS + 1]
	cell.BorderSizePixel = 0
	cell.ZIndex = 3
	cell.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = cell
	local gradient = Paper.gradient(cell, "wipe")
	gradient.Rotation = -90
	local edge = Instance.new("UIStroke")
	edge.Color = ModelKit.INK
	edge.Thickness = 7
	edge.Parent = cell
	local shine = Instance.new("Frame")
	shine.AnchorPoint = Vector2.new(0.5, 0.5)
	shine.Position = UDim2.fromScale(0.34, 0.28)
	shine.Size = UDim2.fromScale(0.3, 0.17)
	shine.Rotation = -28
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.BorderSizePixel = 0
	shine.ZIndex = 4
	corner:Clone().Parent = shine
	shine.Parent = cell
	cell.Parent = canvas
	local at = Vector3.new(frame.x(spot.x), frame.y(spot.y), 4)
	cells[index] = cells[index] or { faces = {}, color = cell.BackgroundColor3, side = side, at = at, fillAt = nil }
	table.insert(cells[index].faces, { frame = cell, gradient = gradient, shine = shine })
end

-- Cette méthode permet de monter le volant : un disque épais et son dessin découpé en rond. Toujours en couleur : c'est lui qu'on voit
-- de la page, seule tache rouge au-dessus de la rivière.
local function buildWheel()
	local spot = Sluice.WHEEL
	local center = CFrame.new(frame.x(spot.x), frame.y(spot.y), 5)
	local size = spot.radius * 2 * frame.unit
	kit:add({
		shape = "tube",
		size = Vector3.new(1, size - 0.3, size - 0.3),
		at = center * ModelKit.FORWARD,
		color = RED,
		outline = 0.16,
		name = "Wheel",
	})
	kit:add({
		shape = "tube",
		size = Vector3.new(3, 2.4, 2.4),
		at = center * CFrame.new(0, 0, -1.5) * ModelKit.FORWARD,
		color = STEEL,
		name = "Axle",
	})
	local part = Paper.part("WheelFace", Vector3.new(size, size, 0.05))
	local canvas = Paper.canvas(part, Enum.NormalId.Back, 1, 1)
	canvas.CanvasSize = Vector2.new(spot.radius * 2, spot.radius * 2)
	local image = Paper.image(canvas, FILL, 1)
	image.ImageRectOffset = Vector2.new(spot.x - spot.radius, spot.y - spot.radius)
	image.ImageRectSize = Vector2.new(spot.radius * 2, spot.radius * 2)
	-- Les coins du carré montrent la poutre et la porte
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = image
	part.Parent = kit.model
	local offset = center * CFrame.new(0, 0, 0.72)
	remember(part, offset)
	wheel = { part = part, offset = offset }
end

-- Cette méthode permet de préparer le petit panneau qui n'apparaît qu'une fois la vanne pleine, sur le barrage.
local function buildSign()
	-- À côté de la vanne : dans l'axe de la jetée, le joueur le cacherait
	local at = CFrame.new(SPOT.x - 21, 3, SPOT.z + 2.7)
	sign = ModelKit.new("SluiceSign")
	local board = sign:add({
		shape = "box",
		size = Vector3.new(11, 2.6, 0.4),
		at = at * CFrame.Angles(0, 0, math.rad(-2.5)),
		color = ModelKit.PAPER,
		outline = 0.2,
		name = "Board",
	})
	local canvas = Paper.canvas(board, Enum.NormalId.Back, 11, 2.6)
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(0.9, 0.8)
	text.Position = UDim2.fromScale(0.05, 0.1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.LuckiestGuy
	text.Text = "COMING SOON"
	text.TextScaled = true
	text.TextColor3 = ModelKit.PAINTS[2]
	text.Parent = canvas
end

-- Cette méthode permet de dresser la vanne au trait lorsque le client démarre.
function SluiceView.start()
	kit = ModelKit.new("Sluice")
	for _, block in BLOCKS do
		local rect = block.rect
		local left, top, right, bottom = frame.x(rect[1]), frame.y(rect[2]), frame.x(rect[3]), frame.y(rect[4])
		local part = kit:add({
			shape = "box",
			size = Vector3.new(right - left, top - bottom, block.depth),
			at = CFrame.new((left + right) / 2, (top + bottom) / 2, block.front - block.depth / 2),
			color = ModelKit.PAPER,
			outline = OUTLINE,
			name = "SluiceBlock",
			group = if block.isDoor then "door" else "body",
		})
		table.insert(blocks, { part = part, rect = rect, color = block.color })
	end
	for _, panel in PANELS do
		local canvas, fill, gradient = addPanel(panel.rect, panel.front + OUTLINE + 0.05, panel.isDoor)
		table.insert(panels, { rect = panel.rect, fill = fill, gradient = gradient })
		local back
		if panel.isDoor then
			local behind = DOOR_BACK - OUTLINE - 0.05
			local other, otherFill, otherGradient = addPanel(panel.rect, behind, true, true)
			back = other
			table.insert(panels, { rect = panel.rect, fill = otherFill, gradient = otherGradient })
		end
		if panel.hasCells then
			for index = 1, Balance.sluice.found do
				addCell(canvas, panel.rect, index)
				addCell(back, panel.rect, index, true)
			end
		end
	end
	buildWheel()
	buildSign()
	kit.model.Parent = workspace
end

-- Cette méthode permet de situer dans le monde un point du dessin, à la taille et à la place du moment ; `isDoor` : il monte avec la porte.
local function toWorld(at: Vector3, isDoor: boolean?): Vector3
	local up = if isDoor then Sluice.LIFT * lift else 0
	return home * ((at + Vector3.new(0, up, 0)) * scale)
end

-- Cette méthode permet de poser toutes les pièces, la porte à sa hauteur ; `shake` : le frisson du moment. `isNew` : la taille a changé.
local function arrange(shake: CFrame, isNew: boolean)
	local up = Vector3.new(0, Sluice.LIFT * lift, 0)
	for _, piece in kit.pieces do
		if isNew then
			ModelKit.resize(piece, piece.size * scale)
		end
		local at = if piece.group == "door" then piece.offset.Position + up else piece.offset.Position
		piece.part.CFrame = shake * home * CFrame.new(at * scale) * piece.offset.Rotation
	end
end

-- Cette méthode permet de suivre le joueur : la vanne prend la taille qui se lit d'où il est.
local function fit(from: Vector3?)
	local wanted, y = Sluice.pose(if from then from.Z else Layout.WORKSHOPS[1].spawn)
	if math.abs(wanted - scale) > 0.001 then
		scale, home = wanted, CFrame.new(SPOT.x, y, SPOT.z + AHEAD)
		arrange(CFrame.identity, true)
	end
end

-- Cette méthode permet de mettre le dessin et ses volumes à la couleur du niveau affiché.
local function drawLevel()
	for _, panel in panels do
		local amount = Sluice.wipe(level, panel.rect[2], panel.rect[4])
		panel.fill.Visible = amount > 0
		Paper.wipe(panel.gradient, amount)
	end
	for _, block in blocks do
		block.part.Color = ModelKit.PAPER:Lerp(block.color, Sluice.wipe(level, block.rect[2], block.rect[4]))
	end
end

-- Cette méthode permet d'envoyer une grosse goutte de la page vers la case `index`, `delay` secondes plus tard.
local function launch(index: number, delay: number)
	table.insert(flying, { index = index, left = delay + FLY_SECONDS, isThrown = false })
end

-- Cette méthode permet de faire arriver une goutte : la case se remplit, le volant tourne d'un cran.
local function land(index: number)
	local cell = cells[index]
	cell.fillAt = clock
	wheelFrom, spinAt = landed, clock
	landed = math.max(landed, index)
	Audio.play("splash", 0.75)
	Audio.play("bass", 1.2)
	Effects.burst(toWorld(cell.at, true), { cell.color, Color3.new(1, 1, 1) }, 18, 9)
	if landed >= Balance.sluice.found then
		sign.model.Parent = if Zones.isComing("deep") then workspace else nil
		Audio.play("cheer", 0.7)
		Effects.burst(toWorld(wheel.offset.Position), { ModelKit.GOLD, RED, BLUE, Color3.new(1, 1, 1) }, 40, 22)
	end
end

-- Cette méthode permet de suivre le nombre de gribouillis différents trouvés : d'un coup au chargement, goutte à goutte ensuite. `isBusy` : une
-- boulette s'ouvre, les gouttes l'attendent.
local function follow(isBusy: boolean)
	local found = player:GetAttribute("Found")
	if not found or isBusy then
		return
	end
	local count = Sluice.filled(found)
	-- Plusieurs d'un coup, jamais en jouant : le départ d'essai (server/TrialStart). Comme au chargement, seule la suivante se verra tomber
	if not known or count - known > 3 then
		landed, level, wheelFrom = count, count, count
		for index = 1, count do
			cells[index].fillAt = -10
		end
		sign.model.Parent = if Sluice.isFull(found) and Zones.isComing("deep") then workspace else nil
		drawLevel()
	else
		for index = known + 1, count do
			launch(index, DROP_AFTER + (index - known - 1) * 0.25)
		end
	end
	known = count
end

-- Cette méthode permet de lancer puis de suivre les gouttes en route vers la vanne.
local function stepDrops(dt: number)
	for at = #flying, 1, -1 do
		local drop = flying[at]
		drop.left -= dt
		if not drop.isThrown and drop.left <= FLY_SECONDS then
			drop.isThrown = true
			local cell = cells[drop.index]
			local from = origin + Vector3.new(0, 5, 0)
			for tail = 0, 5 do
				Effects.drop(from, function()
					return toWorld(cell.at, true)
				end, cell.color, FLY_SECONDS + tail * 0.05, 7, 5.5 - tail * 0.8)
			end
			Audio.play("rise", 0.7)
		end
		if drop.left <= 0 then
			table.remove(flying, at)
			land(drop.index)
		end
	end
end

-- Cette méthode permet de faire monter l'encre dans les cases qui viennent de se remplir, avec un rebond.
local function stepCells()
	for _, cell in cells do
		if cell.fillAt and not cell.isDone then
			local t = math.min((clock - cell.fillAt) / FILL_SECONDS, 1)
			local side = cell.side * (1 + 0.35 * math.sin(t * math.pi) * (1 - t * 0.4))
			for _, face in cell.faces do
				face.frame.Visible = true
				Paper.wipe(face.gradient, t)
				face.shine.Visible = t >= 1
				face.frame.Size = UDim2.fromOffset(side, side)
			end
			cell.isDone = t >= 1
		end
	end
end

-- Cette méthode permet de tourner le volant d'un cran, un peu trop loin puis en arrière, comme une vieille mécanique ; `shake` : le
-- frisson de la vanne.
local function drawWheel(shake: CFrame)
	local t = math.clamp((clock - spinAt) / SPIN_SECONDS, 0, 1)
	local turned = 1 - (1 - t) ^ 3 + 0.5 * math.sin(t * math.pi * 3) * (1 - t)
	local angle = Sluice.angle(wheelFrom + (landed - wheelFrom) * turned) - spun * math.pi * 2
	wheel.part.CFrame = shake * home * CFrame.new(wheel.offset.Position * scale) * CFrame.Angles(0, 0, angle)
end

-- Cette méthode permet de faire frémir toute la vanne lorsqu'elle est pleine et pas encore ouverte ; renvoie son décalage du moment.
local function shiver(): CFrame
	local since = clock % SHIVER_EVERY
	local isOn = landed >= Balance.sluice.found and lift == 0 and since < SHIVER
	local shake = CFrame.identity
	if isOn then
		local force = math.sin(since / SHIVER * math.pi)
		shake = CFrame.new(math.sin(clock * 55) * 0.16 * force, math.abs(math.sin(clock * 47)) * 0.14 * force, 0)
	end
	if isOn or isShivering then
		arrange(shake, false)
	end
	isShivering = isOn
	return shake
end

-- Cette méthode permet de laisser goutter la fuite dans le bassin, et de faire hoqueter le volant quand le joueur s'avance sur la jetée.
local function stepNear(from: Vector3?)
	local gap = if from then (Vector3.new(from.X, 0, from.Z) - Vector3.new(SPOT.x, 0, SPOT.z)).Magnitude else math.huge
	if gap < SEEN_FROM and clock >= nextDrip then
		nextDrip = clock + DRIP_EVERY
		local leak = toWorld(Vector3.new(frame.x(915), frame.y(700), 5.4))
		Effects.drop(leak, function()
			return Vector3.new(leak.X, 0.1, leak.Z + 1.5)
		end, ModelKit.INK, 0.5, 0.4, 1.1)
	end
	local isNear = gap < 26
	if isNear and not wasNear and lift == 0 and clock - spinAt > SPIN_SECONDS then
		wheelFrom, spinAt = landed + 0.6, clock
		Audio.play("bass", 1.6)
	end
	wasNear = isNear
end

-- Cette méthode permet de rendre la vanne transparente, pièces et dessins, de 0 à 1 ; ses traits partent plus vite : à demi effacés, ils saliraient la vue.
local function paint(amount: number)
	for _, item in kit.model:GetDescendants() do
		if item:IsA("BasePart") then
			local isLine = string.find(item.Name, "Line$") ~= nil
			item.LocalTransparencyModifier = if isLine then math.min(amount * 2.5, 1) else amount
		elseif item:IsA("ImageLabel") then
			item.ImageTransparency = amount
		elseif item:IsA("Frame") then
			item.BackgroundTransparency = amount
		elseif item:IsA("UIStroke") then
			item.Transparency = amount
		end
	end
end

-- Cette méthode permet d'effacer la vanne ouverte tant qu'elle est entre la caméra et le joueur : passé dessous, elle lui cacherait le fond de la mer.
local function clear(dt: number, from: Vector3?)
	local goal = 0
	if from and lift > 0 then
		local eye = workspace.CurrentCamera.CFrame.Position
		local near, far = from.Z - SPOT.z, eye.Z - SPOT.z
		-- Où le regard traverse son plan : par la passe, pas par-dessus le barrage au loin
		local x = from.X + (eye.X - from.X) * near / (near - far)
		if near * far < 0 and math.abs(x - SPOT.x) < SPOT.width / 2 then
			goal = 1
		end
	end
	if faded ~= goal then
		local step = dt / FADE_SECONDS
		faded = if goal == 1 then math.min(faded + step, 1) else math.max(faded - step, 0)
		paint(faded)
	end
end

-- Cette méthode permet de ranger le panneau du chiffre dans le barrage lorsque la porte se lève : passé la vanne, il ne ferait que cacher la vue. Faux
-- s'il n'est pas encore arrivé chez ce joueur.
local function sinkNumber(): boolean
	if not number then
		local world = workspace:FindFirstChild("World")
		local model = world and world:FindFirstChild("SluiceNumber", true)
		if not model then
			return false
		end
		local list = {}
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				table.insert(list, { part = part, home = part.CFrame })
			end
		end
		number = list
	end
	for _, item in number :: any do
		item.part.CFrame = item.home - Vector3.new(0, NUMBER_SINK * lift, 0)
	end
	return true
end

-- Cette méthode permet de savoir si tout ce qui est trouvé est arrivé dans sa case : la porte ne se lève pas sous une goutte en route.
function SluiceView.isSettled(): boolean
	return known ~= nil and #flying == 0 and known == Sluice.filled(player:GetAttribute("Found") or 0)
end

-- Cette méthode permet d'animer la vanne à chaque image ; `from` : position du joueur ; `show` : où en est l'ouverture (SeaView) ; `isBusy` : une
-- boulette s'ouvre.
function SluiceView.step(dt: number, from: Vector3?, show: { turn: number, lift: number }, isBusy: boolean)
	clock += dt
	origin = from or origin
	fit(from)
	spun = show.turn
	if show.lift ~= lift then
		lift = show.lift
		arrange(CFrame.identity, false)
		isNumberLate = true
	end
	if isNumberLate then
		isNumberLate = not sinkNumber()
	end
	clear(dt, from)
	follow(isBusy)
	if not known then
		return
	end
	stepDrops(dt)
	stepCells()
	if level ~= landed then
		level += (landed - level) * math.min(dt * 3, 1)
		level = if math.abs(landed - level) < 0.01 then landed else level
		drawLevel()
	end
	drawWheel(shiver())
	stepNear(from)
end

return SluiceView
