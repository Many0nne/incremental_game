-- Décor : une feuille quadrillée (le champ) entourée de crayons géants, l'atelier au sud, et un paysage à peine esquissé.
-- Tout est construit au lancement ; rien n'est enregistré dans la place.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Grid = require(Shared:WaitForChild("Grid"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))

local World = {}

local DESK = Color3.fromRGB(246, 204, 140)
local SHEET = Color3.fromRGB(205, 213, 244)
local RULE = Color3.fromRGB(180, 191, 234)
local WOOD = Color3.fromRGB(235, 178, 112)
local LINE = 0.3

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
	Lighting.Brightness = 1.9
	Lighting.Ambient = Color3.fromRGB(138, 138, 156)
	Lighting.OutdoorAmbient = Color3.fromRGB(144, 144, 162)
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

-- Cette méthode permet de poser un crayon de couleur géant lorsqu'on borde un lieu ; `at` est son milieu, axe X, mine vers +X.
local function pencil(kit, at: CFrame, length: number, color: Color3)
	local pale = Color3.fromRGB(255, 226, 178)
	kit:add({
		shape = "tube",
		size = Vector3.new(length, 2.4, 2.4),
		at = at,
		color = color,
		outline = LINE,
		name = "Pencil",
		collide = true,
		shadow = true,
	})
	kit:add({
		shape = "tube",
		size = Vector3.new(0.9, 2.5, 2.5),
		at = at * CFrame.new(-length / 2 - 0.4, 0, 0),
		color = Color3.fromRGB(214, 220, 232),
		outline = LINE,
		name = "Ring",
	})
	kit:add({
		shape = "ball",
		size = Vector3.new(2.4, 2.4, 2.4),
		at = at * CFrame.new(-length / 2 - 1.1, 0, 0),
		color = Color3.fromRGB(255, 150, 160),
		outline = LINE,
		name = "End",
	})
	kit:add({
		shape = "ball",
		size = Vector3.new(5, 2.2, 2.2),
		at = at * CFrame.new(length / 2 + 0.2, 0, 0),
		color = pale,
		outline = LINE,
		name = "Wood",
	})
	kit:add({
		shape = "ball",
		size = Vector3.new(1.5, 1, 1),
		at = at * CFrame.new(length / 2 + 2.4, 0, 0),
		color = color,
		outline = LINE,
		name = "Lead",
	})
end

-- Cette méthode permet de construire la feuille du champ, ses lignes et sa barrière de crayons (ouverte côté atelier).
local function buildField(kit)
	local halfX, halfZ = Grid.halfSize(Balance.field)
	local width, depth = halfX * 2 + 6, halfZ * 2 + 6
	kit:add({
		shape = "box",
		size = Vector3.new(width, Layout.FIELD_Y, depth),
		at = CFrame.new(0, Layout.FIELD_Y / 2, 0),
		color = SHEET,
		name = "Sheet",
		collide = true,
	})
	kit:add({
		shape = "box",
		size = Vector3.new(width + 1, 0.3, depth + 1),
		at = CFrame.new(0, 0.15, 0),
		color = ModelKit.INK,
		name = "SheetLine",
	})
	for row = 0, Balance.field.rows do
		local z = row * Balance.field.cellSize - halfZ
		kit:add({
			shape = "box",
			size = Vector3.new(width, 0.04, 0.14),
			at = CFrame.new(0, Layout.FIELD_Y + 0.02, z),
			color = RULE,
			name = "Rule",
		})
	end
	for column = 0, Balance.field.columns do
		local x = column * Balance.field.cellSize - halfX
		kit:add({
			shape = "box",
			size = Vector3.new(0.14, 0.04, depth),
			at = CFrame.new(x, Layout.FIELD_Y + 0.02, 0),
			color = RULE,
			name = "Rule",
		})
	end

	local colors = {
		ModelKit.PAINTS[1],
		ModelKit.PAINTS[3],
		ModelKit.PAINTS[2],
		Color3.fromRGB(40, 184, 132),
		Color3.fromRGB(164, 112, 255),
	}
	local edge = halfX + 5.5
	for index = 0, 3 do
		local along = (index - 1.5) * 25
		pencil(kit, CFrame.new(along, 1.2, -edge), 19, colors[index % 5 + 1])
		pencil(kit, CFrame.new(-edge, 1.2, along) * CFrame.Angles(0, math.pi / 2, 0), 19, colors[(index + 2) % 5 + 1])
		pencil(kit, CFrame.new(edge, 1.2, along) * CFrame.Angles(0, -math.pi / 2, 0), 19, colors[(index + 4) % 5 + 1])
	end
end

-- Cette méthode permet de donner de grands yeux et un sourire à un objet lorsqu'il doit devenir un personnage.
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
	kit:add({
		shape = "ball",
		size = Vector3.new(1.5, 1.1, 0.5) * scale,
		at = at * CFrame.new(0, -1.2 * scale, -0.05 * scale),
		color = Color3.fromRGB(120, 24, 48),
		outline = 0.16,
		name = "Mouth",
	})
	kit:add({
		shape = "ball",
		size = Vector3.new(0.9, 0.5, 0.4) * scale,
		at = at * CFrame.new(0, -1.5 * scale, -0.18 * scale),
		color = Color3.fromRGB(255, 120, 140),
		name = "Tongue",
	})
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
	write(ribbon, Enum.NormalId.Front, "BACK TO THE FIELD", Color3.new(1, 1, 1))
	kit:add({
		shape = "ball",
		size = Vector3.new(1.6, 1.6, 0.8),
		at = CFrame.new(mark.x + 3.6, 10.6, mark.z) * CFrame.Angles(0, math.pi / 2, 0),
		color = ModelKit.GOLD,
		outline = LINE,
		name = "Knot",
	})
end

-- Cette méthode permet de semer le paysage autour du champ : arbres, collines et nuages en papier blanc, juste cernés de
-- couleur, comme si le reste du monde attendait d'être colorié.
local function buildScenery(kit)
	local random = Random.new(7)
	local lines = {
		Color3.fromRGB(40, 160, 110),
		Color3.fromRGB(48, 128, 255),
		Color3.fromRGB(255, 77, 94),
		Color3.fromRGB(150, 100, 240),
	}
	for index = 1, 22 do
		local angle = index / 22 * math.pi * 2 + random:NextNumber(-0.08, 0.08)
		local distance = random:NextNumber(78, 104)
		local x, z = math.cos(angle) * distance, math.sin(angle) * distance + 20
		if (x - Layout.WORKSHOP.x) ^ 2 + (z - Layout.WORKSHOP.z) ^ 2 > 40 ^ 2 then
			local scale = random:NextNumber(0.85, 1.35)
			local line = lines[index % #lines + 1]
			kit:add({
				shape = "tube",
				size = Vector3.new(6, 1.5, 1.5) * scale,
				at = CFrame.new(x, 3 * scale, z) * ModelKit.UPRIGHT,
				color = ModelKit.PAPER,
				outline = 0.35,
				lineColor = line,
				name = "Trunk",
			})
			kit:add({
				shape = "ball",
				size = Vector3.new(8, 7, 8) * scale,
				at = CFrame.new(x, 8.5 * scale, z),
				color = ModelKit.PAPER,
				outline = 0.45,
				lineColor = line,
				name = "Leaves",
			})
			kit:add({
				shape = "ball",
				size = Vector3.new(5, 4.5, 5) * scale,
				at = CFrame.new(x + 1.2 * scale, 12.4 * scale, z),
				color = ModelKit.PAPER,
				outline = 0.45,
				lineColor = line,
				name = "Leaves",
			})
		end
	end
	for index = 1, 12 do
		local angle = index / 12 * math.pi * 2
		local x, z = math.cos(angle) * 215, math.sin(angle) * 215 + 20
		local size = Vector3.new(random:NextNumber(90, 130), random:NextNumber(46, 80), 70)
		kit:add({
			shape = "ball",
			size = size,
			at = CFrame.lookAt(Vector3.new(x, -4, z), Vector3.new(0, -4, 20)),
			color = ModelKit.PAPER,
			outline = 1.1,
			lineColor = lines[index % #lines + 1],
			name = "Hill",
		})
	end
	for index = 1, 9 do
		local angle = index / 9 * math.pi * 2 + 0.3
		local center = Vector3.new(math.cos(angle) * 150, random:NextNumber(62, 84), math.sin(angle) * 150 + 20)
		for puff = -1, 1 do
			local size = if puff == 0 then Vector3.new(24, 15, 14) else Vector3.new(16, 10, 11)
			kit:add({
				shape = "ball",
				size = size,
				at = CFrame.lookAt(center, Vector3.new(0, center.Y, 20))
					* CFrame.new(puff * 11, -math.abs(puff) * 2.4, 0),
				color = Color3.new(1, 1, 1),
				outline = 0.6,
				lineColor = Color3.fromRGB(120, 150, 210),
				name = "Cloud",
			})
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
		size = Vector3.new(700, 4, 700),
		at = CFrame.new(0, -2, 0),
		color = DESK,
		name = "Desk",
		collide = true,
	})
	buildField(kit)
	buildWorkshop(kit, stands)
	buildScenery(kit)
	kit.model.Parent = folder

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "FieldSpawn"
	spawn.Size = Vector3.new(6, 0.2, 6)
	spawn.CFrame = CFrame.new(Layout.SPAWN.x, Layout.FIELD_Y - 0.05, Layout.SPAWN.z)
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
