-- Décor commun à tous, construit au lancement d'après Layout ; rien n'est enregistré dans la place. Ce fichier n'est que le sommaire : la lumière, les
-- pages, les murs invisibles et les points d'apparition ; chaque zone a son module (Downtown, Docks, Fair, Hill, Deep) et tous se servent dans Build (Scenes en plus,
-- hors de la ville).
-- Les silhouettes à colorier, les vitres des portes et les lance-pierres sont au client (SceneryView, ZoneView, SlingView).
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Fields = require(Shared:WaitForChild("Fields"))
local Glide = require(Shared:WaitForChild("Glide"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Sky = require(Shared:WaitForChild("Sky"))
local Zones = require(Shared:WaitForChild("Zones"))
local Here = ServerScriptService:WaitForChild("Server"):WaitForChild("World")
local Build = require(Here:WaitForChild("Build"))
local Deep = require(Here:WaitForChild("Deep"))
local Docks = require(Here:WaitForChild("Docks"))
local Downtown = require(Here:WaitForChild("Downtown"))
local Fair = require(Here:WaitForChild("Fair"))
local Hill = require(Here:WaitForChild("Hill"))
local Islands = require(Here:WaitForChild("Islands"))

local World = {}

-- Les murs invisibles montent plus haut que le plus haut des sauts, du nid compris
local WALL_TOP = 110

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

-- Cette méthode permet de construire la spirale d'un carnet, au nord de sa page ; `at` : le milieu de la feuille, à sa hauteur.
local function buildSpiral(kit, at: CFrame, width: number, north: number)
	for ring = 0, 17 do
		local x = (ring - 8.5) * (width - 10) / 17
		-- Un anneau : un arc qui sort du papier et repasse derrière. En bâtonnets carrés : ronds, avec leur contour, les 144 pesaient à eux seuls
		-- les trois quarts des triangles du décor vu de l'arrivée
		for step = 0, 6 do
			local angle = math.rad(-18 + step * 36)
			kit:add({
				shape = "box",
				size = Vector3.new(1.5, 0.56, 0.56),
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
			shape = "box",
			size = Vector3.new(1.4, 0.05, 1.4),
			at = at * CFrame.new(x, 0.02, north + 1.8),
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

-- Cette méthode permet de dresser les murs invisibles du monde (Layout.WALLS).
local function buildWalls(folder: Folder)
	-- Persistants : un mur déchargé puis rechargé se refermerait en plein saut (BoostView)
	local walls = Instance.new("Model")
	walls.Name = "Walls"
	walls.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	-- Du fond de la mer jusqu'au ciel : partis de 0, on passerait dessous
	local tall = WALL_TOP - Layout.WALL_LOW
	for _, wall in Zones.walls() do
		local part = Instance.new("Part")
		part.Name = wall.name
		part.Size = Vector3.new(wall.maxX - wall.minX, tall, wall.maxZ - wall.minZ)
		part.Position =
			Vector3.new((wall.minX + wall.maxX) / 2, Layout.WALL_LOW + tall / 2, (wall.minZ + wall.maxZ) / 2)
		part.Transparency = 1
		part.Anchored = true
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		if (wall :: any).glide then
			CollectionService:AddTag(part, Glide.TAG)
		end
		part.Parent = walls
	end
	walls.Parent = folder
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

-- Cette méthode permet de construire toute la carte lorsque le serveur démarre.
function World.build()
	clearTemplate()
	setLight()
	local folder = Instance.new("Folder")
	folder.Name = "World"

	-- Les pages, toujours là : on les voit de partout
	local pages = Build.stage(folder, "pages").ground
	for _, field in Fields.LIST do
		if not Zones.isComing(field.zone) or field.zone == Sky.ID then
			buildPage(pages, field)
		end
	end
	local terraces = {}
	for _, ground in Layout.TERRACES do
		terraces[ground.id or ""] = ground
	end
	Downtown.build(Build.stage(folder, "downtown"))
	Docks.build(Build.stage(folder, "docks"), terraces)
	Fair.build(Build.stage(folder, "fair"), terraces)
	Hill.build(Build.stage(folder, "hill"), terraces)
	if not Zones.isComing("deep") then
		Deep.build(Build.stage(folder, "deep"), terraces)
	end
	if Sky.isOn() then
		Islands.build(Build.stage(folder, Sky.ID))
	end
	buildWalls(folder)
	addSpawn(0, folder)
	for index in Layout.WORKSHOPS do
		addSpawn(index, folder)
	end

	folder.Parent = workspace
end

return World
