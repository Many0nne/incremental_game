-- La feuille qui se tourne : une copie de la page, en bandes, se soulève par le bas, s'enroule vers la spirale et part
-- derrière elle, avec les dessins restés dessus. La page neuve est déjà dessous.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))

local STRIPS = 14
local WIDTH, DEPTH = Layout.PAGE.halfX * 2, Layout.PAGE.halfZ * 2
local LENGTH = DEPTH / STRIPS
local THICK = 0.12

local PageView = {}
local strips, papers, turn = {}, {}, nil
local folder = Instance.new("Folder")
folder.Name = "TurningPage"
folder.Parent = workspace

for index = 1, STRIPS do
	local part = Instance.new("Part")
	part.Name = "Strip"
	part.Size = Vector3.new(WIDTH, THICK, LENGTH + 0.3)
	part.Color = ModelKit.PAGE
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	-- Les lignes du cahier continuent d'une bande à l'autre
	local paper = Paper.tile(part, Enum.NormalId.Top, "page/carnet_fond_lignes", Layout.PAGE_TILE)
	paper.OffsetStudsV = (index - 1) * LENGTH
	papers[index] = paper
	strips[index] = part
end

-- Cette méthode permet de faire partir la feuille lorsque le grand dessin est fini ; elle attend `delay` secondes qu'il se
-- soit levé, puis passe en `seconds`. Au départ, elle emporte une copie des pièces que rend `riders`, puis `onLeave` retire
-- les originales.
function PageView.turn(delay: number, seconds: number, riders: () -> { BasePart }, onLeave: () -> ())
	turn = { age = -delay, seconds = seconds, riders = riders, onLeave = onLeave, held = {} }
end

-- Cette méthode permet de courber la feuille selon l'avancement `t` (0 à 1) : le bas part le premier, le haut suit.
local function bend(t: number)
	local at = Vector3.new(0, Layout.PAGE_Y + 0.1, -Layout.PAGE.halfZ)
	for index, part in strips do
		local along = index / STRIPS
		local own = math.clamp(t * 1.75 - (1 - along) * 0.75, 0, 1)
		local angle = math.rad(172) * (own * own * (3 - 2 * own))
		local direction = Vector3.new(0, math.sin(angle), math.cos(angle))
		local middle = at + direction * LENGTH / 2
		part.CFrame = CFrame.new(middle) * CFrame.Angles(-angle, 0, 0)
		local fade = math.clamp((t - 0.82) / 0.18, 0, 1)
		part.Transparency = fade
		papers[index].Transparency = fade
		at += direction * LENGTH
	end
end

-- Cette méthode permet d'accrocher à leur bande les dessins posés sur la feuille lorsqu'elle commence à se lever.
local function grab()
	bend(0)
	for _, rider in turn.riders() do
		local from = (rider.Position.Z + Layout.PAGE.halfZ) / LENGTH
		local strip = strips[math.clamp(math.floor(from) + 1, 1, STRIPS)]
		local copy = rider:Clone()
		copy.Parent = folder
		table.insert(turn.held, { part = copy, strip = strip, offset = strip.CFrame:ToObjectSpace(rider.CFrame) })
	end
	turn.onLeave()
	for _, part in strips do
		part.Parent = folder
	end
end

-- Cette méthode permet d'animer la feuille à chaque image, puis de la ranger.
function PageView.step(dt: number)
	if not turn then
		return
	end
	local before = turn.age
	turn.age += dt
	if turn.age < 0 then
		return
	end
	if before < 0 then
		grab()
	end
	local t = math.min(turn.age / turn.seconds, 1)
	bend(t)
	for _, held in turn.held do
		held.part.CFrame = held.strip.CFrame * held.offset
	end
	if t >= 1 then
		for _, held in turn.held do
			held.part:Destroy()
		end
		for _, part in strips do
			part.Parent = nil
		end
		turn = nil
	end
end

return PageView
