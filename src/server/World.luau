-- Décor commun à tous : un terrain vague de papier blanc, la page de carnet géante et sa spirale, l'atelier au sud, la rivière
-- au nord. Les silhouettes à colorier, propres à chaque joueur, sont affichées par le client (SceneryView).
-- Tout est construit au lancement ; rien n'est enregistré dans la place.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local PencilModel = require(Shared:WaitForChild("Models"):WaitForChild("PencilModel"))

local World = {}

local GROUND = Color3.fromRGB(253, 251, 245)
local PENCIL_GREY = Color3.fromRGB(196, 194, 206)
local WOOD = Color3.fromRGB(235, 178, 112)
local LINE = 0.3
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

-- Cette méthode permet d'écrire à plat sur une face d'une pièce lorsqu'un lieu doit être nommé.
local function write(part: BasePart, face: Enum.NormalId, text: string, color: Color3, font: Enum.Font?)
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

-- Cette méthode permet de construire la page de carnet : la feuille du dessus, la pile dessous, et la spirale au nord.
local function buildPage(kit)
	local width, depth = Layout.PAGE.halfX * 2, Layout.PAGE.halfZ * 2
	local page = kit:add({
		shape = "box",
		size = Vector3.new(width, Layout.PAGE_Y, depth),
		at = CFrame.new(0, Layout.PAGE_Y / 2, 0),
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
			at = CFrame.new(layer * 0.5, Layout.PAGE_Y - 0.13 * layer, layer * 0.6),
			color = if layer == 1 then ModelKit.INK else Color3.fromRGB(228, 208, 158),
			name = "PageStack",
		})
	end
	local north = -Layout.PAGE.halfZ
	for ring = 0, 17 do
		local x = (ring - 8.5) * (width - 10) / 17
		-- Un anneau : un arc de boudins qui sort du papier et repasse derrière
		for step = 0, 7 do
			local angle = math.rad(-20 + step * 32)
			kit:add({
				shape = "tube",
				size = Vector3.new(1.35, 0.62, 0.62),
				at = CFrame.new(x, Layout.PAGE_Y + math.sin(angle) * 2 + 0.3, north - 0.4 + math.cos(angle) * 1.8)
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
			at = CFrame.new(x, Layout.PAGE_Y + 0.02, north + 1.8) * ModelKit.UPRIGHT,
			color = ModelKit.INK,
			name = "Hole",
		})
	end
	-- Trois crayons oubliés autour, comme sur un bureau
	PencilModel.build(30, ModelKit.PAINTS[1], kit, CFrame.new(-104, 1.3, 58) * CFrame.Angles(0, 0.9, 0), true)
	PencilModel.build(26, Color3.fromRGB(40, 184, 132), kit, CFrame.new(128, 1.3, 56) * CFrame.Angles(0, 2.2, 0), true)
	PencilModel.build(28, ModelKit.PAINTS[3], kit, CFrame.new(94, 1.3, 78) * CFrame.Angles(0, -0.4, 0), true)
end

-- Cette méthode permet de creuser la rivière, de poser ses murs invisibles, et le portillon du pont que chaque client
-- ouvre pour lui-même une fois le pont colorié.
local function buildRiver(kit, folder: Folder)
	local z, half = Layout.RIVER.z, Layout.RIVER.halfWidth
	local span = Layout.EDGE.maxX - Layout.EDGE.minX + 120
	kit:add({
		shape = "box",
		size = Vector3.new(span, 0.06, half * 2),
		at = CFrame.new(0, 0.04, z),
		color = ModelKit.RIVER_PAPER,
		name = "River",
	})
	local random = Random.new(3)
	for _, bank in { -1, 1 } do
		-- Berges au trait, un peu tremblées
		local x, y = -span / 2, z + bank * half
		while x < span / 2 do
			local nextX, nextY = x + 9, z + bank * half + random:NextNumber(-0.6, 0.6)
			groundLine(kit, x, y, nextX, nextY, 0.45, Color3.fromRGB(47, 134, 221))
			x, y = nextX, nextY
		end
	end
	for _ = 1, 46 do
		local x, waveZ = random:NextNumber(-span / 2, span / 2), z + random:NextNumber(-half + 1.5, half - 1.5)
		groundLine(kit, x, waveZ, x + 2, waveZ + 0.5, 0.25, Color3.fromRGB(110, 180, 240))
		groundLine(kit, x + 2, waveZ + 0.5, x + 4, waveZ, 0.25, Color3.fromRGB(110, 180, 240))
	end

	local bridge = Layout.SCENERY[Layout.SCENERY_INDEX.bridge]
	-- Persistants : un mur déchargé puis rechargé refermerait le passage que le client vient d'ouvrir
	local walls = Instance.new("Model")
	walls.Name = "Walls"
	walls.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	-- Cette méthode permet de poser un mur invisible lorsqu'un passage est fermé.
	local function wall(name: string, x1: number, x2: number, z1: number, z2: number)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = Vector3.new(x2 - x1, 40, z2 - z1)
		part.Position = Vector3.new((x1 + x2) / 2, 20, (z1 + z2) / 2)
		part.Transparency = 1
		part.Anchored = true
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Parent = walls
	end
	local edge = Layout.EDGE
	wall("Bank", edge.minX - 5, bridge.x - 5, z - half, z + half)
	wall("Bank", bridge.x + 5, edge.maxX + 5, z - half, z + half)
	wall("BridgeGate", bridge.x - 5, bridge.x + 5, z - half, z + half)
	wall("Edge", edge.minX - 5, edge.minX, edge.minZ, edge.maxZ)
	wall("Edge", edge.maxX, edge.maxX + 5, edge.minZ, edge.maxZ)
	wall("Edge", edge.minX, edge.maxX, edge.minZ - 5, edge.minZ)
	wall("Edge", edge.minX, edge.maxX, edge.maxZ, edge.maxZ + 5)
	walls.Parent = folder

	-- De l'autre côté : le chemin continue vers la prochaine zone
	for dash = 0, 9 do
		if dash ~= 2 and dash ~= 3 then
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
	for _, side in { -1, 1 } do
		kit:add({
			shape = "tube",
			size = Vector3.new(9, 1, 1),
			at = CFrame.new(bridge.x + side * 6, 4.5, -150) * ModelKit.UPRIGHT,
			color = WOOD,
			outline = LINE,
			name = "SignPost",
			collide = true,
		})
	end
	local board = kit:add({
		shape = "box",
		size = Vector3.new(20, 7, 0.6),
		at = CFrame.new(bridge.x, 10, -149.4),
		color = ModelKit.PAPER,
		outline = LINE,
		lineColor = Color3.fromRGB(47, 134, 221),
		name = "NextSign",
	})
	write(board, Enum.NormalId.Back, "NEXT SPOT\ncoming soon", Color3.fromRGB(47, 134, 221), Enum.Font.LuckiestGuy)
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

-- Cette méthode permet de construire l'atelier : la cuve souriante, son auvent, les trois présentoirs et le marque-page.
local function buildWorkshop(kit, stands: Model)
	local shop, pour, vat = Layout.WORKSHOP, Layout.POUR, Layout.VAT
	floorDisc(kit, shop.x, shop.z, shop.radius, 0.14, Color3.fromRGB(255, 244, 214), "ShopFloor")
	floorDisc(kit, pour.x, pour.z, pour.radius - 1, 0.24, Color3.fromRGB(150, 216, 255), "PourZone")
	floorDisc(kit, pour.x, pour.z, pour.radius - 2.4, 0.32, Color3.fromRGB(196, 234, 255), "PourInner")
	local sign = kit:add({
		shape = "box",
		size = Vector3.new(3, 0.06, 9),
		at = CFrame.new(pour.x, 0.37, pour.z - 2) * CFrame.Angles(0, math.pi / 2, 0),
		color = Color3.fromRGB(196, 234, 255),
		transparency = 1,
		name = "PourText",
	})
	write(sign, Enum.NormalId.Top, "POUR INK", Color3.fromRGB(30, 92, 180))

	-- La cuve
	local base = CFrame.new(vat.x, 0, vat.z)
	kit:add({
		shape = "tube",
		size = Vector3.new(7.5, 11, 11),
		at = base * CFrame.new(0, 3.75, 0) * ModelKit.UPRIGHT,
		color = Color3.fromRGB(255, 255, 255),
		outline = LINE,
		name = "Vat",
		collide = true,
		shadow = true,
	})
	kit:add({
		shape = "tube",
		size = Vector3.new(1.4, 11.3, 11.3),
		at = base * CFrame.new(0, 1.4, 0) * ModelKit.UPRIGHT,
		color = ModelKit.PAINTS[1],
		outline = LINE,
		name = "VatBand",
	})
	kit:add({
		shape = "tube",
		size = Vector3.new(1, 11.9, 11.9),
		at = base * CFrame.new(0, 7.4, 0) * ModelKit.UPRIGHT,
		color = ModelKit.PAINTS[3],
		outline = LINE,
		name = "VatRim",
	})
	kit:add({
		shape = "tube",
		size = Vector3.new(0.3, 10.4, 10.4),
		at = base * CFrame.new(0, 7.85, 0) * ModelKit.UPRIGHT,
		color = ModelKit.PAINTS[2],
		name = "VatInk",
	})
	addFace(kit, base * CFrame.new(0, 4.6, -5.5), 1.15)

	-- L'auvent rayé, tenu par deux crayons : loin derrière la cuve, pour ne jamais passer entre la caméra et le joueur
	local back = vat.z + 13
	for _, side in { -1, 1 } do
		kit:add({
			shape = "tube",
			size = Vector3.new(15, 1.3, 1.3),
			at = CFrame.new(vat.x + side * 11, 7.5, back + 1) * ModelKit.UPRIGHT,
			color = if side < 0 then ModelKit.PAINTS[2] else Color3.fromRGB(40, 184, 132),
			outline = LINE,
			name = "Post",
			collide = true,
		})
	end
	for stripe = 0, 6 do
		local color = if stripe % 2 == 0 then ModelKit.PAINTS[1] else ModelKit.PAPER
		kit:add({
			shape = "box",
			size = Vector3.new(3.2, 0.5, 9),
			at = CFrame.new(vat.x + (stripe - 3) * 3.2, 14.6, back - 1) * CFrame.Angles(math.rad(-16), 0, 0),
			color = color,
			outline = LINE,
			name = "Awning",
			shadow = true,
		})
	end
	local board = kit:add({
		shape = "box",
		size = Vector3.new(16, 3.4, 0.5),
		at = CFrame.new(vat.x, 17.6, back - 3),
		color = WOOD,
		outline = LINE,
		name = "ShopSign",
	})
	write(board, Enum.NormalId.Front, "THE WORKSHOP", ModelKit.INK, Enum.Font.LuckiestGuy)

	-- Les présentoirs : le client y pose l'article suivant et son prix
	local tints = {
		notch = Color3.fromRGB(255, 190, 60),
		pot = Color3.fromRGB(96, 206, 160),
		brush = Color3.fromRGB(255, 120, 120),
		scribble = Color3.fromRGB(176, 134, 255),
	}
	for kind, spot in Layout.STANDS do
		floorDisc(kit, spot.x, spot.z, 5, 0.24, Color3.fromRGB(255, 226, 150), "StandZone")
		kit:add({
			shape = "tube",
			size = Vector3.new(2, 6, 6),
			at = CFrame.new(spot.x, 1, spot.z) * ModelKit.UPRIGHT,
			color = tints[kind],
			outline = LINE,
			name = "Stand",
			collide = true,
			shadow = true,
		})
		local top = kit:add({
			shape = "tube",
			size = Vector3.new(0.4, 6.6, 6.6),
			at = CFrame.new(spot.x, 2.1, spot.z) * ModelKit.UPRIGHT,
			color = ModelKit.PAPER,
			outline = LINE,
			name = kind,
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

	-- Le marque-page, un ruban géant planté dans le sol
	local mark = Layout.BOOKMARK
	floorDisc(kit, mark.x, mark.z, mark.radius, 0.24, Color3.fromRGB(255, 160, 170), "BookmarkZone")
	local ribbon = kit:add({
		shape = "box",
		size = Vector3.new(4.2, 10, 0.4),
		at = CFrame.new(mark.x + 3.6, 5, mark.z) * CFrame.Angles(0, math.pi / 2, 0),
		color = ModelKit.PAINTS[1],
		outline = LINE,
		name = "Bookmark",
		shadow = true,
	})
	write(ribbon, Enum.NormalId.Front, "BACK TO THE PAGE", Color3.new(1, 1, 1))
	kit:add({
		shape = "ball",
		size = Vector3.new(1.6, 1.6, 0.8),
		at = CFrame.new(mark.x + 3.6, 10.6, mark.z) * CFrame.Angles(0, math.pi / 2, 0),
		color = ModelKit.GOLD,
		outline = LINE,
		name = "Knot",
	})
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
		local distance = random:NextNumber(222, 262)
		local width, height = random:NextNumber(28, 46), random:NextNumber(26, 92)
		local at = Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance + center)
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
		local x = random:NextNumber(Layout.EDGE.minX, Layout.EDGE.maxX)
		local z = random:NextNumber(Layout.EDGE.minZ, Layout.EDGE.maxZ)
		local free = not Layout.onPage(x, z, 5)
			and not Layout.inside(Layout.WORKSHOP, x, z)
			and math.abs(z - Layout.RIVER.z) > Layout.RIVER.halfWidth + 3
		if free then
			for blade = -1, 1 do
				groundLine(kit, x, z, x + blade * 0.9, z - 1.6 + math.abs(blade) * 0.5, 0.2, PENCIL_GREY)
			end
		end
	end
end

-- Cette méthode permet de poser les petits décors d'ambiance, sans collision : on ne se coince nulle part.
local function buildProps(kit)
	for _, prop in Layout.PROPS do
		local foot = CFrame.new(prop.x, Layout.GROUND_Y, prop.z) * CFrame.Angles(0, math.rad(prop.turn), 0)
		for _, part in Paper.cutout("ambiance/" .. prop.image, foot, prop.scale) do
			part.Parent = kit.model
		end
	end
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
		size = Vector3.new(900, 4, 900),
		at = CFrame.new(0, -2, 0),
		color = GROUND,
		name = "Ground",
		collide = true,
	})
	buildPage(kit)
	buildRiver(kit, folder)
	buildWorkshop(kit, stands)
	buildScenery(kit)
	buildProps(kit)
	kit.model.Parent = folder

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "PageSpawn"
	spawn.Size = Vector3.new(6, 0.2, 6)
	spawn.CFrame = CFrame.new(Layout.SPAWN.x, Layout.PAGE_Y - 0.05, Layout.SPAWN.z)
	spawn.Transparency = 1
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = folder

	folder.Parent = workspace
	return stands
end

return World
