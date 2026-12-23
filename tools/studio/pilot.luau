-- Pilote de vérification dans une partie Studio, à exécuter côté Client (MCP `execute_luau`). Le pinceau est allumé dès
-- l'arrivée : ne pas appuyer sur F, cela l'éteindrait. Il joue comme un débutant appliqué : peint, avance le grand dessin, verse, achète, colorie le décor.
-- Attribut `Pilot` de workspace : "play" (par défaut), "farm" (sans décor ni achats), "wander" (erre
-- sur le grand dessin, 1,2 s à chaque arrêt : le cas le plus sévère pour « rien à peindre »), "stop", ou "x,z" pour aller quelque part.
-- Il écrit dans l'attribut `PilotDoing` ce qu'il fait ("page" ou "trajet"), pour tools/studio/blank.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Balance = require(Shared.Balance)
local Drawings = require(Shared.Drawings)
local Layout = require(Shared.Layout)
local Upgrades = require(Shared.Upgrades)

local player = game:GetService("Players").LocalPlayer
local tierOf = Upgrades.reader(player)
workspace:SetAttribute("Pilot", "play")

-- Cette méthode permet de lire un nombre publié par le serveur.
local function read(name: string): number
	return player:GetAttribute(name) or 0
end

-- Cette méthode permet de marcher jusqu'à un point et d'y rester tourné vers le nord ; abandonne après `limit` secondes.
local function walk(x: number, z: number, limit: number): boolean
	local character = player.Character
	local humanoid, root = character:FindFirstChildOfClass("Humanoid"), character.PrimaryPart
	local start = os.clock()
	while os.clock() - start < limit and workspace:GetAttribute("Pilot") ~= "stop" do
		if (root.Position.X - x) ^ 2 + (root.Position.Z - z) ^ 2 < 4 then
			humanoid:MoveTo(root.Position + Vector3.new(0, 0, -0.5))
			return true
		end
		humanoid:MoveTo(Vector3.new(x, root.Position.Y, z))
		task.wait(0.1)
	end
	return false
end

-- Cette méthode permet de situer un griffonnage affiché sur la toile du grand dessin.
local function doodleAt(frame: Frame): Vector3
	local size, at = Drawings.BIG_SIZE, frame.Position
	return Vector3.new(Layout.BIG.x + (at.X.Scale - 0.5) * size.x, 0, Layout.BIG.z + (at.Y.Scale - 0.5) * size.z)
end

-- Cette méthode permet de trouver le petit dessin à peindre le plus proche, griffonnages compris, d'après ce qui est affiché.
local function nearestDrawing(): Vector3?
	local best, bestDistance = nil, math.huge
	for _, part in workspace.Drawings:GetChildren() do
		if part.Name ~= "BigDrawing" then
			for _, image in part:FindFirstChildOfClass("SurfaceGui"):GetChildren() do
				if image:IsA("ImageLabel") and image.Visible and string.find(image.Name, "_trait") then
					local distance = (part.Position - player.Character.PrimaryPart.Position).Magnitude
					if distance < bestDistance then
						best, bestDistance = part.Position, distance
					end
				end
			end
		end
	end
	for _, frame in workspace.Drawings.BigDrawing:FindFirstChildOfClass("SurfaceGui"):GetChildren() do
		if string.find(frame.Name, "^Doodle") and frame.Visible then
			local at = doodleAt(frame)
			local offset = at - player.Character.PrimaryPart.Position
			local distance = Vector3.new(offset.X, 0, offset.Z).Magnitude
			if distance < bestDistance then
				best, bestDistance = at, distance
			end
		end
	end
	return best
end

-- Cette méthode permet de connaître les zones du grand dessin affiché, d'après l'image de son trait.
local function bigZones()
	local canvas = workspace.Drawings.BigDrawing:FindFirstChildOfClass("SurfaceGui")
	for _, art in Drawings.BIG_ART do
		if canvas:FindFirstChild(art.line) then
			return art.zones
		end
	end
	return {}
end

-- Cette méthode permet de savoir si une zone du grand dessin reste à peindre : son image garde un dégradé tant qu'elle
-- n'est pas finie.
local function openZone(): number?
	local canvas = workspace.Drawings.BigDrawing:FindFirstChildOfClass("SurfaceGui")
	for zone, spot in bigZones() do
		local image = canvas:FindFirstChild(spot.image)
		if not image.Visible or image:FindFirstChildOfClass("UIGradient").Enabled then
			return zone
		end
	end
	return nil
end

-- Cette méthode permet de rester sur un dessin tant qu'il reste à peindre, au plus `limit` secondes.
local function linger(isOpen: () -> boolean, limit: number)
	local start = os.clock()
	while os.clock() - start < limit and isOpen() do
		task.wait(0.05)
	end
end

-- Cette méthode permet de verser l'encre puis d'acheter tout ce qui est à portée de bourse, avant de revenir à la page.
local function shop()
	workspace:SetAttribute("PilotDoing", "trajet")
	walk(Layout.POUR.x, Layout.POUR.z, 20)
	while read("Ink") > 0 and workspace:GetAttribute("Pilot") == "play" do
		task.wait(0.2)
	end
	while workspace:GetAttribute("Pilot") == "play" do
		local kind, item = Upgrades.cheapest(tierOf)
		if not kind or read("Coins") < item.price then
			break
		end
		local spot = Layout.STANDS[kind]
		walk(spot.x + (if spot.x < 0 then 6 else -6), spot.z, 12)
		local prompt = workspace.World.Stands[kind].Buy
		prompt:InputHoldBegin()
		task.wait(0.15)
		prompt:InputHoldEnd()
		task.wait(0.5)
	end
	-- Le marque-page le renvoie sur la page avant qu'il n'en touche le milieu : y remarcher le ferait tourner en rond
	local start = os.clock()
	while os.clock() - start < 12 and workspace:GetAttribute("Pilot") ~= "stop" do
		local root = player.Character.PrimaryPart
		if Layout.onPage(root.Position.X, root.Position.Z) then
			break
		end
		player.Character
			:FindFirstChildOfClass("Humanoid")
			:MoveTo(Vector3.new(Layout.BOOKMARK.x, root.Position.Y, Layout.BOOKMARK.z))
		task.wait(0.05)
	end
	local root = player.Character.PrimaryPart
	player.Character:FindFirstChildOfClass("Humanoid"):MoveTo(root.Position)
end

-- Cette méthode permet de colorier le premier élément du décor que l'on peut s'offrir ; renvoie faux s'il n'y en a pas.
local function color(): boolean
	for _, spot in Layout.SCENERY do
		local cost = Balance.scenery[spot.id]
		local sheet = workspace.Scenery:FindFirstChild(spot.id)
		-- Ni encre ni pages : une quête le donne
		local enough = if cost.pages
			then read("PagesTurned") >= cost.pages
			else cost.ink ~= nil and read("Ink") >= cost.ink
		-- L'autre rive attend que le pont soit ouvert
		local canGo = spot.z > Layout.RIVER.z or not workspace.Scenery:FindFirstChild("bridge")
		if sheet and enough and canGo then
			workspace:SetAttribute("PilotDoing", "trajet")
			walk(spot.x, spot.z + spot.radius + Balance.stroke.offset, 14)
			local start = os.clock()
			while sheet.Parent and os.clock() - start < 8 do
				task.wait(0.2)
			end
			return true
		end
	end
	return false
end

task.spawn(function()
	local turn = 0
	while true do
		local mode = workspace:GetAttribute("Pilot")
		local x, z = string.match(mode, "([^,]+),([^,]+)")
		if not (player.Character and player.Character.PrimaryPart) or mode == "stop" then
			task.wait(0.2)
		elseif mode == "wander" then
			workspace:SetAttribute("PilotDoing", "page")
			walk(math.random(-28, 28), Layout.BIG.z + math.random(-12, 12) + Balance.stroke.offset, 5)
			task.wait(1.2)
		elseif x then
			walk(tonumber(x) :: number, tonumber(z) :: number, 20)
			task.wait(0.3)
		else
			turn += 1
			workspace:SetAttribute("PilotDoing", "page")
			if mode == "play" and color() then
				task.wait(0.5)
			elseif mode == "play" and read("Ink") >= read("Capacity") then
				shop()
			else
				local zone = if turn % 2 == 0 then openZone() else nil
				local spot = zone and bigZones()[zone]
				local goal = if spot
					then Vector3.new(Layout.BIG.x + spot.touch[1].x, 0, Layout.BIG.z + spot.touch[1].z)
					else nearestDrawing()
				if goal then
					walk(goal.X, goal.Z + Balance.stroke.offset, 8)
					linger(function()
						if spot then
							return openZone() == zone
						end
						local near = nearestDrawing()
						return near ~= nil and (near - goal).Magnitude < 1
					end, if spot then 5 else 1.8)
				else
					task.wait(0.2)
				end
			end
		end
	end
end)
return "pilote lancé"
