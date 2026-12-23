-- Le vieux bus colorié devient une cuve : un entonnoir sur son toit, une zone au sol où verser, et l'encre qui monte derrière ses
-- vitres à mesure qu'on verse. Les règles sont celles de l'atelier (Sim:stepPour) ; ici, on ne fait que le montrer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local SceneryView = require(script.Parent:WaitForChild("SceneryView"))

local SPOT = Layout.SCENERY[Layout.SCENERY_INDEX.bus]
local BASE = CFrame.new(SPOT.x, Layout.floorAt(SPOT.x, SPOT.z), SPOT.z) * CFrame.Angles(0, math.rad(SPOT.turn), 0)
local LIGHT, PALE = Color3.fromRGB(150, 216, 255), Color3.fromRGB(196, 234, 255)
-- Les vitres du bus (SceneryModel) : leur milieu, leur bas, leur taille et leur façade ; la cinquième est bouchée par une planche
local PANES, PANE_LOW, PANE_WIDE, PANE_TALL, PANE_Z = { -9.25, -5.55, -1.85, 1.85, 9.25 }, 7.65, 2.5, 2.5, 4.46
-- L'entonnoir : sa place sur le toit, et le haut de son bord
local FUNNEL = Vector3.new(3, 11.5, 0)
local TOP = 15.2
-- Il garde toujours un fond d'encre : on voit de loin que c'est une cuve
local REST = 0.25
local HOLD_SECONDS, DRAIN_SECONDS = 0.7, 1.3

local BusView = {}
local kit
local inks = {}
local clock, scale = 0, 0
-- Niveau derrière les vitres ; encre des pots au début du versement ; instant du dernier rot
local level, poured, burpAt = REST, nil :: number?, -10

-- Cette méthode permet d'ajouter une pièce au bus, à sa place par rapport à son pied.
local function add(spec)
	kit:add(spec)
end

-- Cette méthode permet de poser au sol la zone où verser, comme celle de l'atelier.
local function buildZone(folder: Instance)
	local zone = ModelKit.new("BusPour")
	local pour = Layout.BUS_POUR
	local floor = Layout.floorAt(pour.x, pour.z)
	for _, disc in
		{
			{ radius = pour.radius + 0.4, y = 0.14, color = ModelKit.INK },
			{ radius = pour.radius, y = 0.2, color = LIGHT },
			{ radius = pour.radius - 1.4, y = 0.28, color = PALE },
		}
	do
		zone:add({
			shape = "tube",
			size = Vector3.new(0.12, disc.radius * 2, disc.radius * 2),
			at = CFrame.new(pour.x, floor + disc.y, pour.z) * ModelKit.UPRIGHT,
			color = disc.color,
			name = "Zone",
		})
	end
	local sign = zone:add({
		shape = "box",
		size = Vector3.new(3, 0.06, 9),
		-- Il se lit en arrivant de la page, vers le nord ; celui de l'atelier, vers le sud
		at = CFrame.new(pour.x, floor + 0.38, pour.z) * CFrame.Angles(0, -math.pi / 2, 0),
		color = PALE,
		transparency = 1,
		name = "Text",
	})
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(30, 92, 180)
	label.Text = "POUR INK"
	label.Parent = gui
	gui.Parent = sign
	zone.model.Parent = folder
end

-- Cette méthode permet d'équiper le bus lorsqu'il vient d'être colorié, ou qu'il l'était déjà au chargement.
function BusView.open()
	if kit then
		return
	end
	kit = ModelKit.new("BusVat")
	for index, x in PANES do
		add({
			shape = "box",
			size = Vector3.new(PANE_WIDE, 1, 0.3),
			at = CFrame.new(x, PANE_LOW, PANE_Z),
			color = ModelKit.PAINTS[(index - 1) % 3 + 1],
			name = "Ink",
		})
		inks[index] = kit.pieces[#kit.pieces]
	end
	-- L'entonnoir a le bord jaune et l'encre bleue de la cuve de l'atelier : même usage, mêmes couleurs
	for step, wide in { 1.8, 3.2, 4.8 } do
		add({
			shape = "tube",
			size = Vector3.new(1, wide, wide),
			at = CFrame.new(FUNNEL + Vector3.new(0, step - 0.5, 0)) * ModelKit.UPRIGHT,
			color = ModelKit.PAINTS[1],
			outline = 0.2,
			name = "Funnel",
		})
	end
	add({
		shape = "tube",
		size = Vector3.new(0.7, 5.8, 5.8),
		at = CFrame.new(FUNNEL + Vector3.new(0, 3.2, 0)) * ModelKit.UPRIGHT,
		color = ModelKit.PAINTS[3],
		outline = 0.2,
		name = "FunnelRim",
	})
	add({
		shape = "tube",
		size = Vector3.new(0.2, 4.7, 4.7),
		at = CFrame.new(FUNNEL + Vector3.new(0, 3.55, 0)) * ModelKit.UPRIGHT,
		color = ModelKit.PAINTS[2],
		name = "FunnelInk",
	})
	buildZone(kit.model)
	kit.model.Parent = workspace
end

-- Cette méthode permet de connaître le haut de l'entonnoir lorsque l'encre des pots y vole.
function BusView.top(): Vector3
	return BASE * Vector3.new(FUNNEL.X, TOP, FUNNEL.Z)
end

-- Cette méthode permet de fêter un versement fini : le bus sursaute et rote.
function BusView.burp()
	burpAt = clock
	SceneryView.bounce("bus", 0.09)
	Audio.play("bass", 1.3)
	Effects.burst(BusView.top(), { ModelKit.GOLD, ModelKit.PAINTS[1], ModelKit.PAINTS[2], Color3.new(1, 1, 1) }, 22, 9)
	-- Juste au-dessus du toit, à côté de l'entonnoir : plus bas, le mur des affiches le coupe ; plus haut, les jauges
	Effects.word(BASE * Vector3.new(-4, 10.5, 5), "BURP!", Color3.new(1, 1, 1))
end

-- Cette méthode permet de poser les pièces à la taille du moment : le bus grandit en apparaissant, puis sursaute.
local function arrange()
	for _, piece in kit.pieces do
		ModelKit.resize(piece, piece.size * scale)
		piece.part.CFrame = BASE * CFrame.new(piece.offset.Position * scale) * piece.offset.Rotation
	end
end

-- Cette méthode permet de faire monter l'encre derrière les vitres pendant qu'on verse, puis de la laisser redescendre. `ink` : ce qui
-- reste dans les pots ; `isPouring` : le joueur est en train de verser ici.
function BusView.step(dt: number, ink: number, isPouring: boolean)
	clock += dt
	if not kit then
		return
	end
	local goal = REST
	if isPouring then
		local from = math.max(poured or ink, ink, 1)
		poured = from
		goal = REST + (1 - REST) * (1 - ink / from)
		level += (goal - level) * math.min(dt * 10, 1)
	else
		poured = nil
		if clock - burpAt < HOLD_SECONDS then
			level = 1
		else
			level = math.max(REST, level - dt * (1 - REST) / DRAIN_SECONDS)
		end
	end
	local size = SceneryView.scale("bus")
	local isStill = level == REST and size == scale and not isPouring
	if isStill and kit.isRested then
		return
	end
	kit.isRested, scale = isStill, size
	for index, piece in inks do
		-- Des vagues, tant que ça bouge
		local wave = if isStill then 0 else 0.07 * math.sin(clock * 11 + index * 1.7)
		local tall = PANE_TALL * math.clamp(level + wave, 0.05, 1)
		piece.size = Vector3.new(PANE_WIDE, tall, 0.3)
		piece.offset = CFrame.new(PANES[index], PANE_LOW + tall / 2, PANE_Z)
	end
	arrange()
end

return BusView
