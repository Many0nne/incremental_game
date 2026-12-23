-- Décor commun à tous, construit au lancement d'après Layout ; rien n'est enregistré dans la place. Ce fichier n'est que le sommaire : la lumière, les
-- pages, les murs invisibles et les points d'apparition ; chaque zone a son module (Downtown, Docks, Fair, Hill) et tous se servent dans Build (Scenes en plus, pour
-- les trois zones hautes).
-- Les silhouettes à colorier, les vitres des portes et les lance-pierres sont au client (SceneryView, ZoneView, SlingView).
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Fields = require(Shared:WaitForChild("Fields"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Here = ServerScriptService:WaitForChild("Server"):WaitForChild("World")
local Build = require(Here:WaitForChild("Build"))
local Docks = require(Here:WaitForChild("Docks"))
local Downtown = require(Here:WaitForChild("Downtown"))
local Fair = require(Here:WaitForChild("Fair"))
local Hill = require(Here:WaitForChild("Hill"))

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

-- Cette méthode permet de poser les présentoirs de toutes les boutiques (Layout.STANDS en ville, STANDS_AWAY dans les zones hautes).
local function buildStands(folder: Folder, stands: Model)
	local kit = Build.stage(folder, "stands").ground
	for kind, spot in Layout.STANDS do
		Build.stand(kit, stands, if kind == "scribble" then "kiosk" else "art", kind, spot)
	end
	for shop, list in Layout.STANDS_AWAY do
		for kind, spot in list do
			Build.stand(kit, stands, shop, kind, spot)
		end
	end
end

-- Cette méthode permet de construire toute la carte lorsque le serveur démarre ; renvoie le modèle des présentoirs.
function World.build(): Model
	clearTemplate()
	setLight()
	local folder = Instance.new("Folder")
	folder.Name = "World"
	-- Persistants : le client les attend dès son chargement
	local stands = Instance.new("Model")
	stands.Name = "Stands"
	stands.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	stands.Parent = folder

	-- Les pages, toujours là : on les voit de partout
	local pages = Build.stage(folder, "pages").ground
	for _, field in Fields.LIST do
		buildPage(pages, field)
	end
	local terraces = {}
	for _, ground in Layout.TERRACES do
		terraces[ground.id or ""] = ground
	end
	Downtown.build(Build.stage(folder, "downtown"))
	Docks.build(Build.stage(folder, "docks"), terraces)
	Fair.build(Build.stage(folder, "fair"), terraces)
	Hill.build(Build.stage(folder, "hill"), terraces)
	buildStands(folder, stands)
	buildWalls(folder)
	addSpawn(0, folder)
	for index in Layout.WORKSHOPS do
		addSpawn(index, folder)
	end

	folder.Parent = workspace
	return stands
end

return World
