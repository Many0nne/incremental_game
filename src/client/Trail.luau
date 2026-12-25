-- Flèche au sol devant le joueur, puis chemin de points qui défilent. Trois fois dans la vie d'un joueur : premier dessin, premier versement,
-- premier achat (Objective.pick). Au quotidien, il se débrouille : le bêta-testeur s'est senti « trop assisté ».
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Sky = require(Shared:WaitForChild("Sky"))

local DOTS, SPACING = 26, 3.6

local Trail = {}
local dots = {}
local clock = 0

for index = 1, DOTS do
	local dot = Instance.new("Part")
	dot.Name = "TrailDot"
	dot.Shape = Enum.PartType.Cylinder
	dot.Material = Enum.Material.Neon
	dot.Color = ModelKit.PAINTS[1]
	dot.Anchored = true
	dot.CanCollide = false
	dot.CanTouch = false
	dot.CanQuery = false
	dot.CastShadow = false
	dots[index] = dot
end

-- La flèche : deux branches en V, pointées vers -Z
local arrow = {}
for _, side in { -1, 1 } do
	local bar = Instance.new("Part")
	bar.Name = "TrailArrow"
	bar.Size = Vector3.new(0.55, 0.12, 2.6)
	bar.Material = Enum.Material.Neon
	bar.Color = ModelKit.PAINTS[1]
	bar.Anchored = true
	bar.CanCollide = false
	bar.CanTouch = false
	bar.CanQuery = false
	bar.CastShadow = false
	table.insert(arrow, { part = bar, offset = CFrame.Angles(0, side * 0.75, 0) * CFrame.new(0, 0, 1.2) })
end

-- Cette méthode permet de trouver le point visé lorsqu'une consigne a une destination : "skull", "pour" (son atelier), "skyVat" (la cuve du ciel, quand
-- l'avion de Loopy vient de refuser des pots pleins) ou une boutique.
local function goalOf(name: string)
	local workshop = Players.LocalPlayer:GetAttribute("Workshop")
	if name == "pour" then
		return Layout.workshop(workshop)
	elseif name == "skull" then
		return Layout.welcomeAt(workshop)
	elseif name == "skyVat" then
		return Sky.VAT
	end
	local shop = Layout.SHOPS[name]
	return shop and shop.counter
end

-- Cette méthode permet de dérouler les points vers la destination (nil : aucun chemin) à chaque image.
function Trail.step(dt: number, from: Vector3?, goalName: string?)
	clock += dt
	local goal = goalName and goalOf(goalName)
	local length, dirX, dirZ = 0, 0, 0
	if goal and from then
		local dx, dz = goal.x - from.X, goal.z - from.Z
		length = math.sqrt(dx * dx + dz * dz)
		dirX, dirZ = dx / math.max(length, 0.01), dz / math.max(length, 0.01)
	end
	for _, bar in arrow do
		if from and length > 7 then
			local reach = 4 + math.sin(clock * 6) * 0.4
			local x, z = from.X + dirX * reach, from.Z + dirZ * reach
			local ground = Layout.groundAt(x, z) + 0.45
			local tip = Vector3.new(x, ground, z)
			bar.part.CFrame = CFrame.lookAt(tip, tip + Vector3.new(dirX, 0, dirZ)) * bar.offset
			bar.part.Parent = workspace
		else
			bar.part.Parent = nil
		end
	end
	for index, dot in dots do
		local along = (index - 1) * SPACING + (clock * 7) % SPACING + 6
		if from and along < length - 1 then
			local x, z = from.X + dirX * along, from.Z + dirZ * along
			local ground = Layout.groundAt(x, z) + 0.35
			local size = 1.3 * math.clamp((along - 5) / 4, 0.2, 1)
			dot.Size = Vector3.new(0.1, size, size)
			dot.CFrame = CFrame.new(x, ground, z) * ModelKit.UPRIGHT
			dot.Parent = workspace
		else
			dot.Parent = nil
		end
	end
end

return Trail
