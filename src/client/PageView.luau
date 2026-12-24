-- La feuille qui se tourne : une copie de sa page (shared/Fields), en bandes, se soulève par le bas, s'enroule vers la spirale et part
-- derrière elle, avec les dessins restés dessus. La page neuve est déjà dessous.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Fields = require(Shared:WaitForChild("Fields"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))

local STRIPS = 14
local THICK = 0.12

local PageView = {}
-- [id de page] = ses bandes, gardées d'une fois sur l'autre ; et les feuilles qui se tournent en ce moment
local sheets, turns = {}, {}
local folder = Instance.new("Folder")
folder.Name = "TurningPage"
folder.Parent = workspace

-- Cette méthode permet de découper en bandes une feuille aux dimensions d'une page.
local function newSheet(field: Fields.Field)
	local length = field.halfZ * 2 / STRIPS
	local sheet = { field = field, length = length, strips = {}, papers = {} }
	for index = 1, STRIPS do
		local part = Instance.new("Part")
		part.Name = "Strip"
		part.Size = Vector3.new(field.halfX * 2, THICK, length + 0.3)
		part.Color = ModelKit.PAGE
		part.Material = Enum.Material.SmoothPlastic
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		-- Les lignes du cahier continuent d'une bande à l'autre
		local paper = Paper.tile(part, Enum.NormalId.Top, "page/carnet_fond_lignes", Layout.PAGE_TILE)
		paper.OffsetStudsV = (index - 1) * length
		sheet.papers[index] = paper
		sheet.strips[index] = part
	end
	return sheet
end

-- Cette méthode permet de faire partir la feuille de la page `id` lorsque son grand dessin est fini ; elle attend `delay` secondes qu'il se
-- soit levé, puis passe en `seconds`. Au départ, elle emporte une copie des pièces que rend `riders`, puis `onLeave` retire
-- les originales.
function PageView.turn(
	id: string,
	delay: number,
	seconds: number,
	riders: (string) -> { BasePart },
	onLeave: (string) -> ()
)
	sheets[id] = sheets[id] or newSheet(Fields.find(id) :: Fields.Field)
	turns[id] =
		{ id = id, sheet = sheets[id], age = -delay, seconds = seconds, riders = riders, onLeave = onLeave, held = {} }
end

-- Cette méthode permet de courber une feuille selon l'avancement `t` (0 à 1) : le bas part le premier, le haut suit.
local function bend(sheet, t: number)
	local field, length = sheet.field, sheet.length
	local at = Vector3.new(field.x, field.y + 0.1, field.z - field.halfZ)
	for index, part in sheet.strips do
		local along = index / STRIPS
		local own = math.clamp(t * 1.75 - (1 - along) * 0.75, 0, 1)
		local angle = math.rad(172) * (own * own * (3 - 2 * own))
		local direction = Vector3.new(0, math.sin(angle), math.cos(angle))
		local middle = at + direction * length / 2
		part.CFrame = CFrame.new(middle) * CFrame.Angles(-angle, 0, 0)
		local fade = math.clamp((t - 0.82) / 0.18, 0, 1)
		part.Transparency = fade
		sheet.papers[index].Transparency = fade
		at += direction * length
	end
end

-- Cette méthode permet d'accrocher à leur bande les dessins posés sur la feuille lorsqu'elle commence à se lever.
local function grab(turn)
	local sheet = turn.sheet
	local strips, north = sheet.strips, sheet.field.z - sheet.field.halfZ
	bend(sheet, 0)
	for _, rider in turn.riders(turn.id) do
		local from = (rider.Position.Z - north) / sheet.length
		local strip = strips[math.clamp(math.floor(from) + 1, 1, STRIPS)]
		local copy = rider:Clone()
		copy.Parent = folder
		table.insert(turn.held, { part = copy, strip = strip, offset = strip.CFrame:ToObjectSpace(rider.CFrame) })
	end
	turn.onLeave(turn.id)
	for _, part in strips do
		part.Parent = folder
	end
end

-- Cette méthode permet d'animer une feuille à chaque image, puis de la ranger.
local function stepTurn(turn, dt: number)
	local before = turn.age
	turn.age += dt
	if turn.age < 0 then
		return
	end
	if before < 0 then
		grab(turn)
	end
	local t = math.min(turn.age / turn.seconds, 1)
	bend(turn.sheet, t)
	for _, held in turn.held do
		held.part.CFrame = held.strip.CFrame * held.offset
	end
	if t >= 1 then
		for _, held in turn.held do
			held.part:Destroy()
		end
		for _, part in turn.sheet.strips do
			part.Parent = nil
		end
		turns[turn.id] = nil
	end
end

-- Cette méthode permet d'animer les feuilles qui se tournent, une par page au plus.
function PageView.step(dt: number)
	for _, turn in turns do
		stepTurn(turn, dt)
	end
end

return PageView
