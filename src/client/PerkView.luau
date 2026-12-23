-- Montre d'où vient l'aide des grands décors coloriés : les ondes du mur d'enceintes sur la page, les parts de pizza qui attendent au
-- comptoir du camion, la goutte que crache le château d'eau. Les effets eux-mêmes sont comptés par le serveur (server/Perks).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Boost = require(Shared:WaitForChild("Boost"))
local Fields = require(Shared:WaitForChild("Fields"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local PlaceModel = require(Shared:WaitForChild("Models"):WaitForChild("PlaceModel"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local SceneryView = require(script.Parent:WaitForChild("SceneryView"))

local settings = Balance.perks
local SPEAKERS = Layout.SCENERY[Layout.SCENERY_INDEX.speakers]
local TRUCK = Layout.SCENERY[Layout.SCENERY_INDEX.truck]
local TOWER = Layout.SCENERY[Layout.SCENERY_INDEX.tower]
local HOOP = Layout.SCENERY[Layout.SCENERY_INDEX.hoop]
-- Un décor fini met ce temps à surgir : sa démonstration attend
local SHOW_AFTER = 1
local VIOLET = Color3.fromRGB(145, 92, 255)
-- Ondes : combien à la fois, leur vitesse (studs/s), pixels de toile par stud ; un battement du mur tous les `BEAT`
local WAVES, WAVE_SPEED, WAVE_DENSITY, BEAT = 4, 17, 8, 0.9
-- Au-delà, ni battement ni anneau : personne ne les verrait
local FAR = 130
-- La part de pizza dans l'image du camion, sa largeur en studs, et où elle flotte au-dessus du comptoir (pixels de l'image)
local SLICE = { x = 242, y = 40, width = 346, height = 200 }
local SLICE_WIDTH, SLICE_AT, SLICE_Y, SLICE_Z = 4.4, { 374, 250, 498 }, 372, 5.7
local FLY_SECONDS = 0.5
local DROP_SIZE = 4.5

local PerkView = {}
local player = Players.LocalPlayer
local clock, nextBeat = 0, 0
-- Une zone sonore par page que le mur d'enceintes atteint : { part, waves, first }
local sounds = {}
local slices, flying, landings = {}, {}, {}
local folder = Instance.new("Folder")
folder.Name = "Perks"

-- Cette méthode permet de tracer un cercle centré sur le mur d'enceintes, sur la toile posée à plat sur la page.
local function newCircle(canvas: SurfaceGui, center: Vector2, zIndex: number)
	local circle = Instance.new("Frame")
	circle.AnchorPoint = Vector2.new(0.5, 0.5)
	circle.Position = UDim2.fromOffset(center.X, center.Y)
	circle.BackgroundColor3 = VIOLET
	circle.BackgroundTransparency = 1
	circle.BorderSizePixel = 0
	circle.ZIndex = zIndex
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = circle
	local edge = Instance.new("UIStroke")
	edge.Color = VIOLET
	edge.Thickness = 5
	edge.Parent = circle
	circle.Parent = canvas
	return { frame = circle, edge = edge }
end

-- Cette méthode permet de poser sur une page la zone où la troupe peint plus vite, et les ondes qui la parcourent ; rien si le son n'y
-- arrive pas.
local function buildSound(field: Fields.Field)
	local radius = settings.speakers.radius
	local first = Fields.distance(field, SPEAKERS.x, SPEAKERS.z)
	if first >= radius then
		return
	end
	local west = math.max(SPEAKERS.x - radius, field.x - field.halfX)
	local east = math.min(SPEAKERS.x + radius, field.x + field.halfX)
	local north = math.max(SPEAKERS.z - radius, field.z - field.halfZ)
	local south = math.min(SPEAKERS.z + radius, field.z + field.halfZ)
	local width, depth = east - west, south - north
	local part = Paper.part("Sound", Vector3.new(depth, 0.05, width))
	-- Sous tous les dessins, qui restent plus vifs qu'elle
	part.CFrame = Paper.flat((west + east) / 2, field.y + 0.005, (north + south) / 2, 0)
	local canvas = Paper.canvas(part, Enum.NormalId.Top, width, depth)
	canvas.CanvasSize = Vector2.new(width, depth) * WAVE_DENSITY
	canvas.ClipsDescendants = true
	local center = Vector2.new(SPEAKERS.x - west, SPEAKERS.z - north) * WAVE_DENSITY
	local zone = newCircle(canvas, center, 1)
	zone.frame.Size = UDim2.fromOffset(radius * 2 * WAVE_DENSITY, radius * 2 * WAVE_DENSITY)
	zone.frame.BackgroundTransparency = 0.86
	zone.edge.Transparency = 0.45
	local waves = {}
	for index = 1, WAVES do
		waves[index] = newCircle(canvas, center, 2)
	end
	-- Elles entrent sur la page par son bord le plus proche : rien à dessiner avant
	table.insert(sounds, { part = part, waves = waves, first = first })
end

-- Cette méthode permet de fabriquer une part de pizza qui se voit des deux côtés.
local function newSlice(): BasePart
	local width = SLICE_WIDTH * TRUCK.scale
	local part = Paper.part("Slice", Vector3.new(width, width * SLICE.height / SLICE.width, 0.05))
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local canvas = Paper.canvas(part, face, 1, 1)
		canvas.CanvasSize = Vector2.new(SLICE.width, SLICE.height)
		local image = Paper.image(canvas, PlaceModel.ART.truck.fill, 1)
		image.ImageRectOffset = Vector2.new(SLICE.x, SLICE.y)
		image.ImageRectSize = Vector2.new(SLICE.width, SLICE.height)
	end
	return part
end

-- Cette méthode permet de tout préparer, caché, lorsque le client démarre.
function PerkView.start()
	for _, field in Fields.LIST do
		buildSound(field)
	end
	local art = PlaceModel.ART.truck
	local frame = PlaceModel.frame(art.fill, art.width)
	local base = CFrame.new(TRUCK.x, Layout.floorAt(TRUCK.x, TRUCK.z), TRUCK.z)
		* CFrame.Angles(0, math.rad(TRUCK.turn), 0)
	for index, px in SLICE_AT do
		slices[index] = {}
		-- Une sur chaque comptoir : on les voit de l'atelier comme de la page
		for _, side in { -1, 1 } do
			local at = base * (Vector3.new(frame.x(px), frame.y(SLICE_Y), side * SLICE_Z) * TRUCK.scale)
			table.insert(slices[index], { part = newSlice(), at = at, turn = TRUCK.turn })
		end
	end
	folder.Parent = workspace
end

-- Cette méthode permet de savoir si un gribouillis en (x, z) peint au rythme du mur d'enceintes, pour le faire danser.
function PerkView.isLoud(x: number, z: number): boolean
	local isNear = (x - SPEAKERS.x) ^ 2 + (z - SPEAKERS.z) ^ 2 <= settings.speakers.radius ^ 2
	return isNear and SceneryView.isColored(Layout.SCENERY_INDEX.speakers)
end

-- Cette méthode permet de faire voler vers le joueur les parts qu'il vient de prendre.
function PerkView.takeSlices(target: () -> Vector3?)
	for _, pair in slices do
		if pair[1].isShown then
			local part = newSlice()
			part.Parent = folder
			local from = target()
			-- Du comptoir où il se tient
			local near = if from and (pair[1].at - from).Magnitude < (pair[2].at - from).Magnitude
				then pair[1]
				else pair[2]
			table.insert(flying, { part = part, from = near.at, target = target, age = 0 })
		end
	end
	SceneryView.bounce("truck", 0.1)
end

-- Cette méthode permet de lancer la goutte du château d'eau vers le point `goal`, où elle éclate en averse après `delay` secondes.
function PerkView.spit(goal: Vector3, delay: number)
	local art = PlaceModel.ART.tower
	local frame = PlaceModel.frame(art.fill, art.width)
	local base = CFrame.new(TOWER.x, Layout.floorAt(TOWER.x, TOWER.z), TOWER.z)
		* CFrame.Angles(0, math.rad(TOWER.turn), 0)
	-- De sa bouche
	local from = base * (Vector3.new(frame.x(400), frame.y(480), 6) * TOWER.scale)
	SceneryView.bounce("tower", 0.14)
	Audio.play("bass", 1.4)
	Effects.burst(from, { ModelKit.PAINTS[2], Color3.new(1, 1, 1) }, 12, 7)
	Effects.drop(from, function()
		return goal
	end, ModelKit.PAINTS[2], delay, 16, DROP_SIZE)
	for tail = 1, 6 do
		task.delay(tail * 0.05, function()
			Effects.drop(from, function()
				return goal
			end, ModelKit.PAINTS[2], delay, 16, DROP_SIZE * (0.6 - tail * 0.07))
		end)
	end
	table.insert(landings, { at = goal, left = delay })
end

-- Cette méthode permet de montrer à quoi sert un décor à l'instant où il vient d'être fini : le panier recrache de la peinture là où il enverra le
-- joueur, le mur d'enceintes lance une grande onde. Le camion et le château d'eau servent pour de vrai (server/Perks), le bus se transforme (BusView).
function PerkView.demo(id: string)
	if id == "hoop" then
		task.delay(SHOW_AFTER, function()
			local x, z = Boost.origin(HOOP)
			local launch = Boost.launch(HOOP, 1)
			local from = Vector3.new(x, Layout.groundAt(x, z) + 3, z)
			local goal = Vector3.new(launch.landX, Layout.groundAt(launch.landX, launch.landZ) + 0.2, launch.landZ)
			SceneryView.bounce("hoop", 0.16)
			Audio.play("bass", 1.8)
			for index = 1, 9 do
				local landing = goal + Vector3.new(math.random() * 8 - 4, 0, math.random() * 8 - 4)
				Effects.drop(from, function()
					return landing
				end, ModelKit.PAINTS[index % 3 + 1], launch.seconds + index * 0.03, Balance.boost.height, 1.2)
			end
			table.insert(landings, { at = goal, left = launch.seconds })
		end)
	elseif id == "speakers" then
		task.delay(SHOW_AFTER, function()
			local ground = Vector3.new(SPEAKERS.x, Layout.floorAt(SPEAKERS.x, SPEAKERS.z), SPEAKERS.z)
			SceneryView.bounce("speakers", 0.14)
			Audio.play("bass", 0.9)
			Effects.ring(ground, VIOLET, settings.speakers.radius, 0.6)
		end)
	end
end

-- Cette méthode permet de faire courir les ondes sur les pages et battre le mur d'enceintes.
local function stepSound(from: Vector3?)
	local isOn = SceneryView.isColored(Layout.SCENERY_INDEX.speakers)
	for _, sound in sounds do
		if (sound.part.Parent ~= nil) ~= isOn then
			sound.part.Parent = if isOn then folder else nil
		end
	end
	if not isOn then
		return
	end
	local radius = settings.speakers.radius
	for _, sound in sounds do
		local first = sound.first
		for index, wave in sound.waves do
			local reach = first + (clock * WAVE_SPEED + (index - 1) * (radius - first) / WAVES) % (radius - first)
			wave.frame.Size = UDim2.fromOffset(reach * 2 * WAVE_DENSITY, reach * 2 * WAVE_DENSITY)
			wave.edge.Transparency = 0.25 + 0.6 * (reach - first) / (radius - first)
		end
	end
	if clock >= nextBeat and from and (from.X - SPEAKERS.x) ^ 2 + (from.Z - SPEAKERS.z) ^ 2 < FAR ^ 2 then
		nextBeat = clock + BEAT
		SceneryView.bounce("speakers", 0.045)
	end
end

-- Cette méthode permet de faire tourner et flotter les parts qui attendent.
local function stepSlices()
	local isOn = SceneryView.isColored(Layout.SCENERY_INDEX.truck)
	local count = if isOn then player:GetAttribute("Slices") or 0 else 0
	for index, pair in slices do
		for _, slice in pair do
			local isShown = index <= count
			if slice.isShown ~= isShown then
				slice.isShown = isShown
				slice.part.Parent = if isShown then folder else nil
				if isShown then
					Effects.burst(slice.at, { ModelKit.GOLD, Color3.new(1, 1, 1) }, 6, 3)
				end
			end
			if isShown then
				local float = math.sin(clock * 3 + index) * 0.25
				-- Elle se balance sans jamais se montrer par la tranche
				slice.part.CFrame = CFrame.new(slice.at + Vector3.new(0, float, 0))
					* CFrame.Angles(
						0,
						math.rad(slice.turn) + math.sin(clock * 2 + index) * 0.6,
						math.sin(clock * 2.6 + index) * 0.12
					)
			end
		end
	end
end

-- Cette méthode permet d'avancer les parts en vol, puis la goutte qui arrive au-dessus de la page.
local function stepFlights(dt: number)
	for index = #flying, 1, -1 do
		local slice = flying[index]
		slice.age += dt
		local goal = slice.target()
		local t = slice.age / FLY_SECONDS
		if t >= 1 or not goal then
			slice.part:Destroy()
			table.remove(flying, index)
			if goal then
				Effects.burst(goal, { ModelKit.GOLD, ModelKit.PAINTS[1] }, 8, 5)
				Audio.play("double", 0.9)
			end
		else
			local at = slice.from:Lerp(goal + Vector3.new(0, 2, 0), t * t) + Vector3.new(0, 14 * t * (1 - t), 0)
			slice.part.CFrame = CFrame.new(at) * CFrame.Angles(0, t * 9, 0)
		end
	end
	for index = #landings, 1, -1 do
		local landing = landings[index]
		landing.left -= dt
		if landing.left <= 0 then
			table.remove(landings, index)
			Audio.play("splash", 0.8)
			Effects.burst(landing.at, ModelKit.PAINTS, 26, 15)
		end
	end
end

-- Cette méthode permet d'animer l'aide des décors à chaque image ; `from` : position du joueur.
function PerkView.step(dt: number, from: Vector3?)
	clock += dt
	stepSound(from)
	stepSlices()
	stepFlights(dt)
end

return PerkView
