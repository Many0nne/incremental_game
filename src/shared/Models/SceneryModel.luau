-- Le décor une fois colorié, en vrai volume : rampe de skate, bus tagué, pont en ferraille. Pied au sol à l'origine, façade
-- vers +Z (le sud, d'où vient le joueur). Mêmes couleurs que les images de assets/art/decor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ModelKit = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelKit"))

local SceneryModel = {}

local RED, YELLOW, BLUE = Color3.fromRGB(242, 73, 111), Color3.fromRGB(251, 203, 35), Color3.fromRGB(47, 157, 244)
local GREEN, VIOLET = Color3.fromRGB(64, 200, 120), Color3.fromRGB(140, 92, 240)
local PLY, PLY_DARK = Color3.fromRGB(236, 182, 116), Color3.fromRGB(190, 128, 72)
local STEEL, STEEL_DARK = Color3.fromRGB(150, 162, 190), Color3.fromRGB(96, 106, 138)
local RUST = Color3.fromRGB(232, 120, 56)
local GLASS, RUBBER = Color3.fromRGB(176, 226, 255), Color3.fromRGB(44, 38, 66)
local LINE = 0.26

-- Cette méthode permet de taguer une face d'une pièce au marqueur.
local function tag(part: BasePart, face: Enum.NormalId, text: string, color: Color3, tilt: number)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(0.92, 0.86)
	label.Rotation = tilt
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.PermanentMarker
	label.TextScaled = true
	label.TextColor3 = color
	label.Text = text
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 5
	stroke.Color = ModelKit.INK
	stroke.Parent = label
	gui.Parent = part
end

-- Cette méthode permet de construire une rampe de skate : une courbe que l'on peut monter, deux flancs, une plateforme.
local function ramp(kit)
	local width, reach, high, steps = 13, 9, 7, 8
	-- Cette méthode permet de situer un point de la courbe, de 0 (au sol, au sud) à 1 (en haut).
	local function curve(t: number): Vector3
		local angle = t * math.rad(78)
		return Vector3.new(
			0,
			high * (1 - math.cos(angle)) / (1 - math.cos(math.rad(78))),
			reach * (0.5 - math.sin(angle))
		)
	end
	for step = 1, steps do
		local from, to = curve((step - 1) / steps), curve(step / steps)
		local middle = from:Lerp(to, 0.5)
		kit:add({
			shape = "box",
			size = Vector3.new(width, 0.5, (to - from).Magnitude + 0.15),
			at = CFrame.lookAt(middle, to) * CFrame.new(0, -0.2, 0),
			color = if step % 2 == 0 then PLY else PLY:Lerp(Color3.new(1, 1, 1), 0.2),
			outline = 0.2,
			name = "Slope",
			collide = true,
		})
		-- Flanc : une colonne sous chaque tranche, peinte
		for _, side in { -1, 1 } do
			kit:add({
				shape = "box",
				size = Vector3.new(0.7, math.max(middle.Y, 0.3), math.abs(to.Z - from.Z) + 0.06),
				at = CFrame.new(side * (width / 2 - 0.2), math.max(middle.Y, 0.3) / 2, middle.Z),
				color = if side < 0 then BLUE else RED,
				name = "Flank",
			})
		end
	end
	local top = curve(1)
	kit:add({
		shape = "box",
		size = Vector3.new(width, 0.6, 5),
		at = CFrame.new(0, high - 0.2, top.Z - 2.4),
		color = PLY,
		outline = LINE,
		name = "Deck",
		collide = true,
	})
	local back = kit:add({
		shape = "box",
		size = Vector3.new(width, high - 0.6, 4.4),
		at = CFrame.new(0, (high - 0.6) / 2, top.Z - 2.5),
		color = VIOLET,
		outline = LINE,
		name = "Back",
		collide = true,
	})
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Left, Enum.NormalId.Right } do
		tag(back, face, "GRIB!", YELLOW, -6)
	end
	-- Le tube d'acier en haut de la courbe, et la rambarde
	kit:add({
		shape = "tube",
		size = Vector3.new(width + 0.6, 0.6, 0.6),
		at = CFrame.new(top + Vector3.new(0, 0.15, 0)),
		color = STEEL,
		outline = 0.16,
		name = "Coping",
	})
	for index = 0, 3 do
		kit:add({
			shape = "tube",
			size = Vector3.new(3.4, 0.45, 0.45),
			at = CFrame.new((index / 3 - 0.5) * (width - 1), high + 1.7, top.Z - 4.6) * ModelKit.UPRIGHT,
			color = STEEL,
			outline = 0.14,
			name = "Post",
		})
	end
	kit:add({
		shape = "tube",
		size = Vector3.new(width, 0.5, 0.5),
		at = CFrame.new(0, high + 3.4, top.Z - 4.6),
		color = RED,
		outline = 0.16,
		name = "Rail",
	})
end

-- Cette méthode permet de construire le vieux bus : caisse jaune cabossée, vitres, roues, tags sur les flancs.
local function bus(kit)
	local body = kit:add({
		shape = "box",
		size = Vector3.new(25, 5.4, 9),
		at = CFrame.new(0, 4.3, 0),
		color = YELLOW,
		outline = LINE,
		name = "Body",
		collide = true,
	})
	tag(body, Enum.NormalId.Back, "NO RULES", RED, -4)
	tag(body, Enum.NormalId.Front, "BLOT WAS HERE", BLUE, 3)
	kit:add({
		shape = "box",
		size = Vector3.new(24, 4, 8.6),
		at = CFrame.new(0, 8.8, 0),
		color = Color3.fromRGB(255, 226, 130),
		outline = LINE,
		name = "Cabin",
		collide = true,
	})
	kit:add({
		shape = "box",
		size = Vector3.new(23, 0.8, 8),
		at = CFrame.new(0, 11.1, 0),
		color = RED,
		outline = LINE,
		name = "Roof",
		collide = true,
	})
	for _, side in { -1, 1 } do
		for index = 0, 5 do
			kit:add({
				shape = "box",
				size = Vector3.new(2.7, 2.6, 0.3),
				at = CFrame.new((index - 2.5) * 3.7, 8.9, side * 4.35),
				-- Une vitre cassée, bouchée par une planche
				color = if index == 4 and side > 0 then PLY_DARK else GLASS,
				outline = 0.2,
				name = "Window",
			})
		end
		for _, x in { -7.8, 7.8 } do
			kit:add({
				shape = "tube",
				size = Vector3.new(1.6, 4, 4),
				at = CFrame.new(x, 2, side * 4.1) * ModelKit.FORWARD,
				color = RUBBER,
				outline = 0.2,
				name = "Tyre",
			})
			kit:add({
				shape = "tube",
				size = Vector3.new(1.8, 1.9, 1.9),
				at = CFrame.new(x, 2, side * 4.1) * ModelKit.FORWARD,
				color = STEEL,
				name = "Hub",
			})
		end
		kit:add({
			shape = "ball",
			size = Vector3.new(0.6, 1.5, 1.5),
			at = CFrame.new(-12.6, 3.6, side * 2.9),
			color = Color3.new(1, 1, 1),
			outline = 0.18,
			name = "Light",
		})
	end
	kit:add({
		shape = "box",
		size = Vector3.new(0.3, 3, 7),
		at = CFrame.new(-12.1, 8.8, 0),
		color = GLASS,
		outline = 0.2,
		name = "Windshield",
	})
	kit:add({
		shape = "box",
		size = Vector3.new(0.9, 1, 9.4),
		at = CFrame.new(-12.8, 2, 0),
		color = STEEL_DARK,
		outline = 0.2,
		name = "Bumper",
	})
	-- Éclaboussures de bombe sur la tôle
	for index, spot in { { -9, 5.6, 1.5 }, { 10.4, 3.4, 1.8 }, { 8.6, 6, 1.1 }, { -4, 2.6, 1.2 } } do
		kit:add({
			shape = "ball",
			size = Vector3.new(spot[3], spot[3], 0.3),
			at = CFrame.new(spot[1], spot[2], 4.5),
			color = ({ GREEN, VIOLET, BLUE, RED })[index],
			name = "Splat",
		})
	end
end

-- Cette méthode permet de construire le pont en ferraille : des tôles dépareillées, et deux treillis boulonnés.
local function bridge(kit)
	local half, plates, wide = 11, 9, 10
	local colors = { STEEL, RUST, STEEL_DARK, STEEL, YELLOW, STEEL_DARK, STEEL, RUST, STEEL }
	for index = 1, plates do
		local z = ((index - 0.5) / plates * 2 - 1) * half
		-- Posées un peu de travers ; assez basses pour y monter en marchant
		kit:add({
			shape = "box",
			size = Vector3.new(wide, 0.7, half * 2 / plates + 0.5),
			at = CFrame.new(0, 0.55 + (index % 2) * 0.08, z) * CFrame.Angles(0, math.rad((index * 37) % 7 - 3), 0),
			color = colors[index],
			outline = 0.18,
			name = "Plate",
			collide = true,
		})
	end
	-- Cette méthode permet de boulonner une poutrelle entre deux points.
	local function beam(from: Vector3, to: Vector3, thick: number, color: Color3)
		kit:add({
			shape = "box",
			size = Vector3.new(thick, thick, (to - from).Magnitude),
			at = CFrame.lookAt(from:Lerp(to, 0.5), to),
			color = color,
			outline = 0.18,
			name = "Beam",
			collide = true,
		})
	end
	local bays, high = 4, 6
	for _, side in { -1, 1 } do
		local x = side * (wide / 2 + 0.2)
		beam(Vector3.new(x, 0.8, -half), Vector3.new(x, 0.8, half), 0.9, STEEL_DARK)
		beam(Vector3.new(x, high, -half * 0.75), Vector3.new(x, high, half * 0.75), 0.9, RUST)
		beam(Vector3.new(x, 0.8, half), Vector3.new(x, high, half * 0.75), 0.8, RUST)
		beam(Vector3.new(x, 0.8, -half), Vector3.new(x, high, -half * 0.75), 0.8, RUST)
		for bay = 1, bays do
			local z1 = ((bay - 1) / bays * 2 - 1) * half * 0.75
			local z2 = (bay / bays * 2 - 1) * half * 0.75
			local low, top = if bay % 2 == 0 then 0.8 else high, if bay % 2 == 0 then high else 0.8
			beam(Vector3.new(x, low, z1), Vector3.new(x, top, z2), 0.55, if side < 0 then BLUE else RED)
			beam(Vector3.new(x, 0.8, z2), Vector3.new(x, high, z2), 0.5, STEEL)
			kit:add({
				shape = "ball",
				size = Vector3.new(1.1, 1.1, 1.1),
				at = CFrame.new(x, high, z2),
				color = YELLOW,
				outline = 0.14,
				name = "Bolt",
			})
		end
	end
end

local BUILDERS = { ramp = ramp, bus = bus, bridge = bridge }

-- Cette méthode permet de construire un élément du décor en volume lorsque le joueur a fini de le colorier.
function SceneryModel.build(kind: string)
	local kit = ModelKit.new(kind)
	BUILDERS[kind](kit)
	return kit
end

return table.freeze(SceneryModel)
