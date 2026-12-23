-- Les dessins que la quête demande (QuestList, `needs`), entourés au feutre vert sur la page, comme un prof qui corrige : un trait fixe,
-- sans flèche ni chemin. Rien ici ne connaît la page : seulement les dessins que DrawingView affiche.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Paper = require(Shared:WaitForChild("Paper"))

local DrawingView = require(script.Parent:WaitForChild("DrawingView"))

local QuestMarks = {}

-- Aucun dessin n'a de vert : il ne se confond ni avec leur trait, ni avec l'or de la peinture fraîche
local GREEN = Color3.fromRGB(28, 176, 82)
-- Côté du rond, en part de celui du dessin ; épaisseur du trait en part du rond ; temps pour le tracer
local AROUND, THICK, DRAW_SECONDS = 1.3, 0.038, 0.3
-- Sous les feuilles des dessins (DrawingView), au-dessus du papier
local LIFT = 0.036
local STUD_PIXELS = 24

local rings = {}
local clock = 0

-- Cette méthode permet de tracer un tour de feutre dans la toile : un peu écrasé et penché, il ne se referme pas tout à fait.
local function addLoop(parent: Instance, wide: number, tall: number, turn: number, from: number?): UIStroke
	local loop = Instance.new("Frame")
	loop.AnchorPoint = Vector2.new(0.5, 0.5)
	loop.Position = UDim2.fromScale(0.5, 0.5)
	loop.Size = UDim2.fromScale(wide, tall)
	loop.Rotation = turn
	loop.BackgroundTransparency = 1
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = loop
	local stroke = Instance.new("UIStroke")
	stroke.Color = GREEN
	stroke.Parent = loop
	if from then
		-- Le deuxième tour s'arrête en route
		local gradient = Instance.new("UIGradient")
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(from, 0),
			NumberSequenceKeypoint.new(math.min(from + 0.05, 0.99), 1),
			NumberSequenceKeypoint.new(1, 1),
		})
		gradient.Parent = stroke
	end
	loop.Parent = parent
	return stroke
end

-- Cette méthode permet de fabriquer le rond d'un dessin de `side` studs.
local function newRing(index: number)
	local part = Paper.part(`QuestMark{index}`, Vector3.new(1, 0.05, 1))
	local canvas = Paper.canvas(part, Enum.NormalId.Top, 1, 1)
	local strokes = { addLoop(canvas, 0.9, 0.84, 0), addLoop(canvas, 0.86, 0.9, 24, 0.55) }
	return { part = part, canvas = canvas, strokes = strokes, side = 0, since = 0 }
end

-- Cette méthode permet de savoir si un dessin est à entourer : un genre demandé, sur la page et pas fini.
local function isWanted(drawing, needs): boolean
	-- Ni zone du grand dessin, ni griffonnage : la quête n'en demande pas. Sur toutes les pages, même loin : on voit d'ici où aller
	return drawing.sheet ~= nil
		and drawing.sheet.root ~= nil
		and (drawing.state == "alive" or drawing.state == "draw")
		and table.find(needs, drawing.kind) ~= nil
end

-- Cette méthode permet d'entourer les dessins demandés à chaque image ; `needs` : leurs genres, nil quand la quête n'en attend pas ou plus.
function QuestMarks.step(dt: number, needs: { string }?)
	clock += dt
	for index, drawing in DrawingView.drawings do
		local ring = rings[index]
		if not needs or not isWanted(drawing, needs) then
			if ring and ring.part.Parent then
				ring.part.Parent = nil
			end
			continue
		end
		if not ring then
			ring = newRing(index)
			rings[index] = ring
		end
		if not ring.part.Parent then
			ring.since = clock
			ring.part.Parent = DrawingView.folder
		end
		local side = DrawingView.sizeOf(drawing) * AROUND
		if ring.side ~= side then
			ring.side = side
			ring.part.Size = Vector3.new(side, 0.05, side)
			ring.canvas.CanvasSize = Vector2.new(side, side) * STUD_PIXELS
			for _, stroke in ring.strokes do
				stroke.Thickness = side * STUD_PIXELS * THICK
			end
		end
		-- Chacun penche à sa façon ; il s'ouvre d'un coup sec, puis ne bouge plus
		local at = DrawingView.position(index)
		local open = math.min((clock - ring.since) / DRAW_SECONDS, 1)
		ring.part.CFrame = Paper.flat(at.X, at.Y + LIFT, at.Z, index * 47 % 360)
		for _, stroke in ring.strokes do
			stroke.Transparency = 1 - open
		end
	end
end

return QuestMarks
