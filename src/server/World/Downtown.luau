-- Downtown, la petite ville au centre de la cuvette : le terrain, la rivière et son pont, le rang des ateliers, les boutiques.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local SceneryModel = require(Shared:WaitForChild("Models"):WaitForChild("SceneryModel"))
local Build = require(ServerScriptService:WaitForChild("Server"):WaitForChild("World"):WaitForChild("Build"))

local Downtown = {}

-- Palette de assets/art/vues/ambiance_downtown.png
local SOIL = Color3.fromRGB(241, 233, 214)
local PENCIL_GREY = Color3.fromRGB(196, 194, 206)
local WOOD = Color3.fromRGB(235, 178, 112)
local LINE = 0.3

-- Cette méthode permet de creuser la rivière et d'y jeter le pont.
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
			Build.groundLine(kit, x, y, nextX, nextY, 0.45, Color3.fromRGB(47, 134, 221))
			x, y = nextX, nextY
		end
	end
	for _ = 1, 46 do
		local x, waveZ = middle + random:NextNumber(-span / 2, span / 2), z + random:NextNumber(-half + 1.5, half - 1.5)
		Build.groundLine(kit, x, waveZ, x + 2, waveZ + 0.5, 0.25, Color3.fromRGB(110, 180, 240))
		Build.groundLine(kit, x + 2, waveZ + 0.5, x + 4, waveZ, 0.25, Color3.fromRGB(110, 180, 240))
	end

	local bridge = Layout.BRIDGE
	local model = SceneryModel.build("bridge")
	model.model.Name = "Bridge"
	for _, piece in model.pieces do
		piece.part.CFrame += Vector3.new(bridge.x, 0, bridge.z)
	end
	model.model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.model.Parent = folder
	-- Le chemin du pont ; l'autre rive est au client, qui la colorie (QuayView)
	for dash = 0, 1 do
		local from = -Layout.PAGE.halfZ - 14 - dash * 9
		Build.groundLine(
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

-- Cette méthode permet de construire l'atelier numéro `index` : le disque où l'on verse, la cuve souriante et la plaque au nom de son joueur,
-- que renvoie cette méthode. 0 : la place commune, un simple disque.
local function buildWorkshop(kit, index: number): TextLabel?
	local shop = Layout.workshop(index)
	Build.disc(kit, shop.x, shop.z, shop.radius - 1, ModelKit.PAINTS[2], "PourZone")
	local sign = kit:add({
		shape = "box",
		size = Vector3.new(3, 0.06, 9),
		at = CFrame.new(shop.x, 0.37, shop.z - 2) * CFrame.Angles(0, math.pi / 2, 0),
		color = Color3.fromRGB(196, 234, 255),
		transparency = 1,
		name = "PourText",
	})
	Build.write(sign, Enum.NormalId.Top, "POUR INK", Color3.fromRGB(30, 92, 180))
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
	return Build.write(plate, Enum.NormalId.Front, "", ModelKit.INK, Enum.Font.LuckiestGuy)
end

-- Cette méthode permet de poser les boutiques, un mur et une enseigne chacune, et les présentoirs d'aujourd'hui.
local function buildShops(kit, stands: Model)
	local names = { art = "ART SHOP", kiosk = "PAPER BALLS", prize = "PRIZE BOOTH", fossil = "FOSSIL SHOP" }
	for id, shop in Layout.SHOPS do
		-- Celles des zones hautes se bâtissent avec leur zone (Scenes.shop)
		if id == "prize" or id == "fossil" then
			continue
		end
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
		Build.write(wall, Enum.NormalId.Front, names[id], ModelKit.INK, Enum.Font.LuckiestGuy)
		Build.disc(kit, shop.counter.x, shop.counter.z, 6, ModelKit.GOLD, "Counter")
	end
	-- Les présentoirs : le client y pose l'article suivant et son prix
	local tints = {
		notch = Color3.fromRGB(255, 190, 60),
		pot = Color3.fromRGB(96, 206, 160),
		brush = Color3.fromRGB(255, 120, 120),
		scribble = Color3.fromRGB(176, 134, 255),
	}
	for kind, spot in Layout.STANDS do
		Build.disc(kit, spot.x, spot.z, 5, ModelKit.GOLD, "StandZone")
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
end

-- Plaque de chaque atelier
local plates: { [number]: TextLabel? } = {}

-- Cette méthode permet d'écrire le nom d'un joueur sur son atelier, ou de l'effacer (`name` vide) quand il part.
function Downtown.setOwner(index: number, name: string)
	local plate = plates[index]
	if plate and plate.Text ~= name then
		plate.Text = name
	end
end

-- Cette méthode permet de bâtir la ville lorsque le serveur démarre ; `stands` : le modèle où vont les présentoirs.
function Downtown.build(stage, stands: Model)
	local kit = stage.ground
	kit:add({
		shape = "box",
		size = Vector3.new(1300, 4, 1200),
		at = CFrame.new(135, -2, -90),
		color = SOIL,
		name = "Ground",
		collide = true,
	})
	buildRiver(kit, stage.ground.model)
	buildWorkshop(kit, 0)
	for index in Layout.WORKSHOPS do
		plates[index] = buildWorkshop(kit, index)
	end
	buildShops(kit, stands)
end

return Downtown
