-- Décor commun à tous, posé d'après Layout : le sol, les terrasses et leurs rampes, les pages, les ateliers en rang, les boutiques, la rivière et
-- son pont. Volontairement nu : le constructeur de la carte l'habillera. Les silhouettes à colorier, propres à chaque joueur, et les vitres des
-- zones fermées sont affichées par le client (SceneryView, ZoneView).
-- Tout est construit au lancement ; rien n'est enregistré dans la place.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Fields = require(Shared:WaitForChild("Fields"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local PencilModel = require(Shared:WaitForChild("Models"):WaitForChild("PencilModel"))
local SceneryModel = require(Shared:WaitForChild("Models"):WaitForChild("SceneryModel"))
local Zones = require(Shared:WaitForChild("Zones"))

local World = {}

local GROUND = Color3.fromRGB(253, 251, 245)
local PENCIL_GREY = Color3.fromRGB(196, 194, 206)
local WOOD = Color3.fromRGB(235, 178, 112)
local LINE = 0.3
-- Couleur du sol de chaque terrasse, selon sa zone
local GROUNDS = {
	docks = Color3.fromRGB(150, 190, 214),
	fair = Color3.fromRGB(196, 172, 226),
	hill = Color3.fromRGB(176, 214, 150),
}
-- Les murs invisibles montent plus haut que le plus haut des sauts, du nid compris
local WALL_TOP = 110
local RAMP = Color3.fromRGB(255, 226, 150)
-- Pixels par stud des fenêtres d'immeuble : des rectangles vus à plus de 100 studs
local PANE_DENSITY = 5

-- Cette méthode permet de retirer le sol et le point d'apparition par défaut d'une place neuve lorsque le jeu démarre.
local function clearTemplate()
	for _, name in { "Baseplate", "SpawnLocation" } do
		local leftover = workspace:FindFirstChild(name)
		if leftover then
			leftover:Destroy()
		end
	end
end

-- Cette méthode permet de régler une lumière franche et douce lorsque le jeu démarre : les aplats doivent rester lisibles.
local function setLight()
	Lighting.ClockTime = 13.2
	Lighting.GeographicLatitude = 28
	-- Lumière chaude : sans elle, le papier blanc vire au gris bleu
	Lighting.Brightness = 0.85
	Lighting.Ambient = Color3.fromRGB(226, 221, 214)
	Lighting.OutdoorAmbient = Color3.fromRGB(226, 221, 214)
	Lighting.EnvironmentDiffuseScale = 0
	Lighting.EnvironmentSpecularScale = 0
	-- Pastilles sous les personnages à la place (ModelKit.blob)
	Lighting.GlobalShadows = false
	Lighting.ShadowSoftness = 0.6
	Lighting.ExposureCompensation = 0
	Lighting.FogEnd = 100000
	-- La brume par défaut d'une place neuve délave les aplats de couleur
	local haze = Lighting:FindFirstChildOfClass("Atmosphere")
	if haze then
		haze.Density = 0.12
		haze.Haze = 0
		haze.Glare = 0
	end
end

-- Cette méthode permet d'écrire à plat sur une face d'une pièce lorsqu'un lieu doit être nommé ; renvoie le texte, pour le changer.
local function write(part: BasePart, face: Enum.NormalId, text: string, color: Color3, font: Enum.Font?): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = font or Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.Text = text
	label.Parent = gui
	gui.Parent = part
	return label
end

-- Cette méthode permet de tracer un trait de crayon au sol, d'un point à un autre.
local function groundLine(kit, x1: number, z1: number, x2: number, z2: number, width: number, color: Color3)
	local from, to = Vector3.new(x1, 0, z1), Vector3.new(x2, 0, z2)
	kit:add({
		shape = "box",
		size = Vector3.new(width, 0.05, (to - from).Magnitude),
		at = CFrame.lookAt(from:Lerp(to, 0.5), to) + Vector3.new(0, 0.05, 0),
		color = color,
		name = "PencilMark",
	})
end

-- Cette méthode permet de construire la spirale d'un carnet, au nord de sa page ; `at` : le milieu de la feuille, à sa hauteur.
local function buildSpiral(kit, at: CFrame, width: number, north: number)
	for ring = 0, 17 do
		local x = (ring - 8.5) * (width - 10) / 17
		-- Un anneau : un arc de boudins qui sort du papier et repasse derrière
		for step = 0, 7 do
			local angle = math.rad(-20 + step * 32)
			kit:add({
				shape = "tube",
				size = Vector3.new(1.35, 0.62, 0.62),
				at = at
					* CFrame.new(x, math.sin(angle) * 2 + 0.3, north - 0.4 + math.cos(angle) * 1.8)
					* CFrame.Angles(-angle, 0, 0)
					* ModelKit.UPRIGHT,
				color = Color3.fromRGB(150, 158, 196),
				outline = 0.14,
				name = "Spiral",
			})
		end
		kit:add({
			shape = "tube",
			size = Vector3.new(0.05, 1.7, 1.7),
			at = at * CFrame.new(x, 0.02, north + 1.8) * ModelKit.UPRIGHT,
			color = ModelKit.INK,
			name = "Hole",
		})
	end
end

-- Cette méthode permet de construire une page de shared/Fields : la feuille du dessus, la pile dessous, et sa spirale si elle en a une. Ce qui
-- la porte, quand elle est en hauteur, revient au décor.
local function buildPage(kit, field: Fields.Field)
	local width, depth = field.halfX * 2, field.halfZ * 2
	local at = CFrame.new(field.x, field.y, field.z)
	local page = kit:add({
		shape = "box",
		size = Vector3.new(width, Layout.PAGE_Y, depth),
		at = at * CFrame.new(0, -Layout.PAGE_Y / 2, 0),
		color = ModelKit.PAGE,
		name = "Page",
		collide = true,
	})
	Paper.tile(page, Enum.NormalId.Top, "page/carnet_fond_lignes", Layout.PAGE_TILE)
	-- Les pages suivantes dépassent un peu : on voit que le carnet est épais
	for layer = 1, 2 do
		kit:add({
			shape = "box",
			size = Vector3.new(width + layer * 1.4, 0.12, depth + layer * 1.4),
			at = at * CFrame.new(layer * 0.5, -0.13 * layer, layer * 0.6),
			color = if layer == 1 then ModelKit.INK else Color3.fromRGB(228, 208, 158),
			name = "PageStack",
		})
	end
	if field.hasSpiral then
		buildSpiral(kit, at, width, -field.halfZ)
	end
end

-- Cette méthode permet de poser deux crayons oubliés autour de la première page, comme sur un bureau.
local function buildPencils(kit)
	PencilModel.build(30, ModelKit.PAINTS[1], kit, CFrame.new(-90, 1.3, 46) * CFrame.Angles(0, 0.9, 0), true)
	PencilModel.build(26, Color3.fromRGB(40, 184, 132), kit, CFrame.new(150, 1.3, 40) * CFrame.Angles(0, 2.2, 0), true)
end

-- Cette méthode permet de monter les terrasses et leurs rampes : un bloc plein du sol à leur dessus, ou une planche épaisse en pente.
local function buildTerraces(kit)
	for _, ground in Layout.TERRACES do
		local slope = math.atan2(ground.climbX or ground.climbZ or 0, 1)
		local isRamp = slope ~= 0
		local width, depth = ground.halfX * 2, ground.halfZ * 2
		local thick = if isRamp then 1.5 else ground.y + 0.5
		local at = CFrame.new(ground.x, ground.y, ground.z)
		if ground.climbX then
			at *= CFrame.Angles(0, 0, slope)
			width /= math.cos(slope)
		elseif ground.climbZ then
			at *= CFrame.Angles(-slope, 0, 0)
			depth /= math.cos(slope)
		end
		kit:add({
			shape = "box",
			size = Vector3.new(width, thick, depth),
			at = at * CFrame.new(0, -thick / 2, 0),
			color = if isRamp then RAMP else GROUNDS[ground.zone or ""] or GROUND,
			name = "Terrace",
			collide = true,
		})
	end
end

-- Cette méthode permet de marquer d'un chiffre au sol la porte de chaque zone ; la vitre, propre à chaque joueur, est au client (ZoneView).
local function buildGates(kit)
	for id, area in Layout.ZONES do
		local gate = (area :: any).gate
		if gate then
			local out = CFrame.new(gate.x, Layout.floorAt(gate.x, gate.z), gate.z)
				* CFrame.Angles(0, math.rad(gate.turn), 0)
			for _, side in { -1, 1 } do
				kit:add({
					shape = "tube",
					size = Vector3.new(14, 1.6, 1.6),
					at = out * CFrame.new(side * (gate.width / 2 + 0.8), 7, 0) * ModelKit.UPRIGHT,
					color = ModelKit.PAINTS[2],
					outline = LINE,
					name = "GatePost",
					collide = true,
				})
			end
			local board = kit:add({
				shape = "box",
				size = Vector3.new(gate.width + 3, 5, 0.6),
				at = out * CFrame.new(0, 14, 0) * CFrame.Angles(0, math.pi, 0),
				color = ModelKit.PAPER,
				outline = LINE,
				name = "GateSign",
			})
			write(board, Enum.NormalId.Front, tostring(Zones.BY_ID[id].need), ModelKit.INK, Enum.Font.LuckiestGuy)
		end
	end
end

-- Cette méthode permet de creuser la rivière, d'y jeter le pont et de poser les murs invisibles du monde.
local function buildRiver(kit, folder: Folder)
	local z, half = Layout.RIVER.z, Layout.RIVER.halfWidth
	local land = Layout.ZONES.downtown
	local span, middle = land.maxX - land.minX + 60, (land.minX + land.maxX) / 2
	kit:add({
		shape = "box",
		size = Vector3.new(span, 0.06, half * 2),
		at = CFrame.new(middle, 0.04, z),
		color = ModelKit.RIVER_PAPER,
		name = "River",
	})
	local random = Random.new(3)
	for _, bank in { -1, 1 } do
		-- Berges au trait, un peu tremblées
		local x, y = middle - span / 2, z + bank * half
		while x < middle + span / 2 do
			local nextX, nextY = x + 9, z + bank * half + random:NextNumber(-0.6, 0.6)
			groundLine(kit, x, y, nextX, nextY, 0.45, Color3.fromRGB(47, 134, 221))
			x, y = nextX, nextY
		end
	end
	for _ = 1, 46 do
		local x, waveZ = middle + random:NextNumber(-span / 2, span / 2), z + random:NextNumber(-half + 1.5, half - 1.5)
		groundLine(kit, x, waveZ, x + 2, waveZ + 0.5, 0.25, Color3.fromRGB(110, 180, 240))
		groundLine(kit, x + 2, waveZ + 0.5, x + 4, waveZ, 0.25, Color3.fromRGB(110, 180, 240))
	end

	local bridge = Layout.BRIDGE
	local model = SceneryModel.build("bridge")
	model.model.Name = "Bridge"
	for _, piece in model.pieces do
		piece.part.CFrame += Vector3.new(bridge.x, 0, bridge.z)
	end
	model.model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.model.Parent = folder
	-- Persistants : un mur déchargé puis rechargé se refermerait en plein saut (BoostView)
	local walls = Instance.new("Model")
	walls.Name = "Walls"
	walls.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	for _, wall in Layout.WALLS do
		local part = Instance.new("Part")
		part.Name = wall.name
		part.Size = Vector3.new(wall.maxX - wall.minX, WALL_TOP, wall.maxZ - wall.minZ)
		part.Position = Vector3.new((wall.minX + wall.maxX) / 2, WALL_TOP / 2, (wall.minZ + wall.maxZ) / 2)
		part.Transparency = 1
		part.Anchored = true
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Parent = walls
	end
	walls.Parent = folder

	-- Le chemin du pont ; l'autre rive est au client, qui la colorie (QuayView)
	for dash = 0, 1 do
		local from = -Layout.PAGE.halfZ - 14 - dash * 9
		groundLine(
			kit,
			bridge.x + math.sin(dash) * 2,
			from,
			bridge.x + math.sin(dash + 0.6) * 2,
			from - 5,
			0.8,
			PENCIL_GREY
		)
	end
end

-- Cette méthode permet de donner un visage à un objet lorsqu'il doit devenir un personnage : regard en coin, sourcils
-- froncés, sourire de travers.
local function addFace(kit, at: CFrame, scale: number)
	for _, side in { -1, 1 } do
		local eye = at * CFrame.new(side * 1.25 * scale, 0.5 * scale, 0)
		kit:add({
			shape = "ball",
			size = Vector3.new(1.7, 2.1, 0.8) * scale,
			at = eye,
			color = Color3.new(1, 1, 1),
			outline = 0.16,
			name = "Eye",
		})
		kit:add({
			shape = "ball",
			size = Vector3.new(0.95, 1.25, 0.4) * scale,
			at = eye * CFrame.new(-side * 0.12 * scale, -0.1 * scale, -0.32 * scale),
			color = ModelKit.INK,
			name = "Pupil",
		})
		kit:add({
			shape = "ball",
			size = Vector3.new(0.4, 0.46, 0.2) * scale,
			at = eye * CFrame.new((-side * 0.12 + 0.18) * scale, 0.22 * scale, -0.5 * scale),
			color = Color3.new(1, 1, 1),
			name = "Shine",
		})
	end
	for _, side in { -1, 1 } do
		kit:add({
			shape = "box",
			size = Vector3.new(2, 0.5, 0.6) * scale,
			at = at * CFrame.new(side * 1.25 * scale, 1.55 * scale, -0.35 * scale) * CFrame.Angles(0, 0, side * 0.32),
			color = ModelKit.INK,
			name = "Brow",
		})
	end
	kit:add({
		shape = "box",
		size = Vector3.new(2.6, 0.75, 0.5) * scale,
		at = at * CFrame.new(-0.2 * scale, -1.25 * scale, -0.1 * scale) * CFrame.Angles(0, 0, -0.14),
		color = Color3.new(1, 1, 1),
		outline = 0.16,
		name = "Grin",
	})
	for tooth = -1, 1 do
		kit:add({
			shape = "box",
			size = Vector3.new(0.12, 0.75, 0.56) * scale,
			at = at
				* CFrame.new(-0.2 * scale, -1.25 * scale, -0.12 * scale)
				* CFrame.Angles(0, 0, -0.14)
				* CFrame.new(tooth * 0.65 * scale, 0, 0),
			color = ModelKit.INK,
			name = "Tooth",
		})
	end
end

-- Cette méthode permet de poser un disque au sol, avec son trait, lorsqu'une zone doit se voir.
local function floorDisc(kit, x: number, z: number, radius: number, top: number, color: Color3, name: string)
	kit:add({
		shape = "tube",
		size = Vector3.new(0.12, radius * 2 + 0.8, radius * 2 + 0.8),
		at = CFrame.new(x, top - 0.1, z) * ModelKit.UPRIGHT,
		color = ModelKit.INK,
		name = name .. "Line",
	})
	kit:add({
		shape = "tube",
		size = Vector3.new(0.12, radius * 2, radius * 2),
		at = CFrame.new(x, top - 0.04, z) * ModelKit.UPRIGHT,
		color = color,
		name = name,
	})
end

-- Cette méthode permet de construire l'atelier numéro `index` : le disque où l'on verse, la cuve souriante et la plaque au nom de son joueur,
-- que renvoie cette méthode. 0 : la place commune, un simple disque.
local function buildWorkshop(kit, index: number): TextLabel?
	local shop = Layout.workshop(index)
	floorDisc(kit, shop.x, shop.z, shop.radius - 1, 0.24, Color3.fromRGB(150, 216, 255), "PourZone")
	floorDisc(kit, shop.x, shop.z, shop.radius - 2.4, 0.32, Color3.fromRGB(196, 234, 255), "PourInner")
	local sign = kit:add({
		shape = "box",
		size = Vector3.new(3, 0.06, 9),
		at = CFrame.new(shop.x, 0.37, shop.z - 2) * CFrame.Angles(0, math.pi / 2, 0),
		color = Color3.fromRGB(196, 234, 255),
		transparency = 1,
		name = "PourText",
	})
	write(sign, Enum.NormalId.Top, "POUR INK", Color3.fromRGB(30, 92, 180))
	if index == 0 then
		return nil
	end

	-- La cuve
	local tint = ModelKit.PAINTS[index % #ModelKit.PAINTS + 1]
	local base = CFrame.new(shop.x, 0, shop.door)
	for _, ring in
		{
			{ name = "Vat", tall = 7.5, wide = 9, y = 3.75, color = Color3.new(1, 1, 1) },
			{ name = "VatBand", tall = 1.4, wide = 9.3, y = 1.4, color = tint },
			{ name = "VatRim", tall = 1, wide = 9.9, y = 7.4, color = tint },
			{ name = "VatInk", tall = 0.3, wide = 8.4, y = 7.85, color = ModelKit.PAINTS[2] },
		}
	do
		kit:add({
			shape = "tube",
			size = Vector3.new(ring.tall, ring.wide, ring.wide),
			at = base * CFrame.new(0, ring.y, 0) * ModelKit.UPRIGHT,
			color = ring.color,
			outline = if ring.name ~= "VatInk" then LINE else nil,
			name = ring.name,
			collide = ring.name == "Vat",
		})
	end
	addFace(kit, base * CFrame.new(0, 4.6, -4.5), 0.95)
	local plate = kit:add({
		shape = "box",
		size = Vector3.new(14, 3, 0.5),
		at = base * CFrame.new(0, 13, 5),
		color = WOOD,
		outline = LINE,
		name = "NamePlate",
	})
	return write(plate, Enum.NormalId.Front, "", ModelKit.INK, Enum.Font.LuckiestGuy)
end

-- Cette méthode permet de poser les boutiques, un mur et une enseigne chacune, et les présentoirs d'aujourd'hui.
local function buildShops(kit, stands: Model)
	local names = { art = "ART SHOP", kiosk = "PAPER BALLS", prize = "PRIZE BOOTH", fossil = "FOSSIL SHOP" }
	for id, shop in Layout.SHOPS do
		local floor = Layout.floorAt(shop.x, shop.z)
		local at = CFrame.new(shop.x, floor, shop.z) * CFrame.Angles(0, math.rad(shop.turn) + math.pi, 0)
		local wall = kit:add({
			shape = "box",
			size = Vector3.new(26, 14, 1),
			at = at * CFrame.new(0, 7, 4),
			color = WOOD,
			outline = LINE,
			name = "Shop",
			collide = true,
		})
		write(wall, Enum.NormalId.Front, names[id], ModelKit.INK, Enum.Font.LuckiestGuy)
		floorDisc(kit, shop.counter.x, shop.counter.z, 6, floor + 0.2, ModelKit.PAPER, "Counter")
	end
	-- Les présentoirs : le client y pose l'article suivant et son prix
	local tints = {
		notch = Color3.fromRGB(255, 190, 60),
		pot = Color3.fromRGB(96, 206, 160),
		brush = Color3.fromRGB(255, 120, 120),
		scribble = Color3.fromRGB(176, 134, 255),
		shoes = Color3.fromRGB(120, 190, 255),
	}
	-- Cette méthode permet de poser le présentoir d'une famille d'achats dans une boutique ; son nom dit laquelle : « prize_pot ».
	local function addStand(shop: string, kind: string, spot)
		local floor = Layout.floorAt(spot.x, spot.z)
		floorDisc(kit, spot.x, spot.z, 5, floor + 0.24, Color3.fromRGB(255, 226, 150), "StandZone")
		kit:add({
			shape = "tube",
			size = Vector3.new(2, 6, 6),
			at = CFrame.new(spot.x, floor + 1, spot.z) * ModelKit.UPRIGHT,
			color = tints[kind],
			outline = LINE,
			name = "Stand",
			collide = true,
			shadow = true,
		})
		local top = kit:add({
			shape = "tube",
			size = Vector3.new(0.4, 6.6, 6.6),
			at = CFrame.new(spot.x, floor + 2.1, spot.z) * ModelKit.UPRIGHT,
			color = ModelKit.PAPER,
			outline = LINE,
			name = `{shop}_{kind}`,
			collide = true,
		})

		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "Buy"
		prompt.ActionText = "Buy"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 11
		prompt.RequiresLineOfSight = false
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
		prompt:SetAttribute("Kind", kind)
		prompt.Parent = top
		top.Parent = stands
	end
	for kind, spot in Layout.STANDS do
		addStand(if kind == "scribble" then "kiosk" else "art", kind, spot)
	end
	for shop, list in Layout.STANDS_AWAY do
		for kind, spot in list do
			addStand(shop, kind, spot)
		end
	end
end

-- Cette méthode permet de poser les lance-pierres : un disque, un pieu, et l'invite « E » ; le chiffre de la zone où il mène, s'il en a un.
local function buildSlings(kit, stands: Model)
	for _, sling in Layout.SLINGS do
		local floor = Layout.floorAt(sling.x, sling.z)
		floorDisc(kit, sling.x, sling.z, sling.radius, floor + 0.24, ModelKit.PAPER, "Sling")
		local need = Zones.BY_ID[sling.to].need
		local board = kit:add({
			shape = "box",
			size = Vector3.new(6, 4, 0.5),
			at = CFrame.new(sling.x, floor + 8, sling.z - 4),
			color = WOOD,
			outline = LINE,
			name = "SlingSign_" .. sling.id,
		})
		-- Lisible en arrivant du sud comme du nord
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			write(board, face, if need > 0 then tostring(need) else "HOME", ModelKit.INK, Enum.Font.LuckiestGuy)
		end
		local pad = kit:add({
			shape = "tube",
			size = Vector3.new(1, 4, 4),
			at = CFrame.new(sling.x, floor + 0.6, sling.z) * ModelKit.UPRIGHT,
			color = ModelKit.PAINTS[1],
			outline = LINE,
			name = "SlingPad",
		})
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "Launch"
		prompt.ObjectText = Zones.BY_ID[sling.to].name
		prompt.ActionText = "Launch!"
		prompt.MaxActivationDistance = 9
		prompt.RequiresLineOfSight = false
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
		prompt:SetAttribute("Sling", sling.id)
		prompt.Parent = pad
		pad.Parent = stands
	end
end

-- Cette méthode permet de dresser la ville au-delà des bords : des immeubles de papier blanc, juste cernés de couleur, avec
-- leurs fenêtres et leurs antennes ; puis des nuages, et des mauvaises herbes au crayon dans le terrain vague.
local function buildScenery(kit)
	local random = Random.new(7)
	local lines = {
		Color3.fromRGB(48, 128, 255),
		Color3.fromRGB(255, 77, 94),
		Color3.fromRGB(150, 100, 240),
		Color3.fromRGB(40, 160, 110),
	}
	local center = -10
	for index = 1, 34 do
		local angle = index / 34 * math.pi * 2 + random:NextNumber(-0.04, 0.04)
		-- Autour de la ville seulement : à l'est et au nord-est, les terrasses ferment déjà l'horizon
		local distance = random:NextNumber(232, 272)
		local width, height = random:NextNumber(28, 46), random:NextNumber(26, 92)
		local at = Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance + center)
		if at.X > 60 and at.Z < 190 or at.X > 170 then
			continue
		end
		-- La face avant (-Z) regarde le terrain
		local base = CFrame.lookAt(at, Vector3.new(0, 0, center))
		local line = lines[index % #lines + 1]
		local building = kit:add({
			shape = "box",
			size = Vector3.new(width, height, 24),
			at = base * CFrame.new(0, height / 2, 0),
			color = ModelKit.PAPER,
			outline = 0.8,
			lineColor = line,
			name = "Building",
		})
		-- Les fenêtres sont peintes sur la façade : une pièce chacune, il y en aurait plus de deux cents
		local front = Paper.canvas(building, Enum.NormalId.Front, width, height)
		front.CanvasSize = Vector2.new(width, height) * PANE_DENSITY
		front.LightInfluence = 1
		local columns = math.floor(width / 10)
		for row = 1, math.floor(height / 15) do
			for column = 1, columns do
				if random:NextNumber() > 0.25 then
					local pane = Instance.new("Frame")
					pane.Name = "Pane"
					pane.AnchorPoint = Vector2.new(0.5, 0.5)
					-- Vue de face, la droite de la façade est à gauche
					pane.Position =
						UDim2.fromScale(0.5 - (column - (columns + 1) / 2) * 9.4 / width, 1 - (row * 14 - 4) / height)
					pane.Size = UDim2.fromScale(4.4 / width, 5.4 / height)
					pane.BackgroundColor3 = line:Lerp(ModelKit.PAPER, 0.72)
					pane.BorderSizePixel = 0
					pane.Parent = front
				end
			end
		end
		if index % 3 == 0 then
			kit:add({
				shape = "tube",
				size = Vector3.new(14, 0.9, 0.9),
				at = base * CFrame.new(width * 0.2, height + 7, 0) * ModelKit.UPRIGHT,
				color = line,
				name = "Antenna",
			})
		end
	end
	for index = 1, 9 do
		local angle = index / 9 * math.pi * 2 + 0.3
		local middle = Vector3.new(math.cos(angle) * 210, random:NextNumber(84, 112), math.sin(angle) * 210 + center)
		for puff = -1, 1 do
			local size = if puff == 0 then Vector3.new(34, 21, 18) else Vector3.new(22, 14, 15)
			kit:add({
				shape = "ball",
				size = size,
				at = CFrame.lookAt(middle, Vector3.new(0, middle.Y, center))
					* CFrame.new(puff * 15, -math.abs(puff) * 3.2, 0),
				color = Color3.new(1, 1, 1),
				outline = 0.8,
				lineColor = Color3.fromRGB(120, 150, 210),
				name = "Cloud",
			})
		end
	end
	for _ = 1, 60 do
		local land = Layout.ZONES.downtown
		local x, z = random:NextNumber(land.minX, land.maxX), random:NextNumber(land.minZ, 84)
		if not Fields.onAny(x, z, 5) then
			for blade = -1, 1 do
				groundLine(kit, x, z, x + blade * 0.9, z - 1.6 + math.abs(blade) * 0.5, 0.2, PENCIL_GREY)
			end
		end
	end
end

-- Plaque de chaque atelier
local plates: { [number]: TextLabel? } = {}

-- Cette méthode permet d'écrire le nom d'un joueur sur son atelier, ou de l'effacer (`name` vide) quand il part.
function World.setOwner(index: number, name: string)
	local plate = plates[index]
	if plate and plate.Text ~= name then
		plate.Text = name
	end
end

-- Cette méthode permet de poser le point d'apparition d'un atelier (0 : la place commune), face au parc.
local function addSpawn(index: number, folder: Folder)
	local shop = Layout.workshop(index)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn" .. index
	spawn.Size = Vector3.new(6, 0.2, 6)
	spawn.CFrame = CFrame.new(shop.x, Layout.groundAt(shop.x, shop.spawn) - 0.05, shop.spawn)
	spawn.Transparency = 1
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = folder
end

-- Cette méthode permet de construire toute la carte lorsque le serveur démarre ; renvoie le modèle des présentoirs.
function World.build(): Model
	clearTemplate()
	setLight()
	local folder = Instance.new("Folder")
	folder.Name = "World"
	-- Persistants : la carte est petite, et le client attend les présentoirs dès son chargement
	local stands = Instance.new("Model")
	stands.Name = "Stands"
	stands.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	stands.Parent = folder

	local kit = ModelKit.new("Map")
	kit.model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	kit:add({
		shape = "box",
		size = Vector3.new(1300, 4, 1200),
		at = CFrame.new(135, -2, -90),
		color = GROUND,
		name = "Ground",
		collide = true,
	})
	for _, field in Fields.LIST do
		buildPage(kit, field)
	end
	buildTerraces(kit)
	buildGates(kit)
	buildPencils(kit)
	buildRiver(kit, folder)
	buildWorkshop(kit, 0)
	addSpawn(0, folder)
	for index in Layout.WORKSHOPS do
		plates[index] = buildWorkshop(kit, index)
		addSpawn(index, folder)
	end
	buildShops(kit, stands)
	buildSlings(kit, stands)
	buildScenery(kit)
	kit.model.Parent = folder

	folder.Parent = workspace
	return stands
end

return World
