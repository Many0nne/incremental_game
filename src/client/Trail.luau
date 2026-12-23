-- Flèche au sol devant le joueur, puis chemin de points qui défilent, du joueur vers sa prochaine étape (cuve, présentoir, décor).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Story = require(Shared:WaitForChild("Story"))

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

-- Cette méthode permet de trouver le point visé lorsqu'une consigne a une destination.
local function goalOf(name: string, questId: string)
	if name == "pour" then
		return Layout.POUR
	elseif name == "big" then
		return Layout.BIG
	elseif name == "skull" then
		return Layout.WELCOME
	elseif name == "dispenser" then
		return Layout.DISPENSER
	elseif name == "quay" then
		return { x = Layout.JETTY.x, z = Layout.QUAY.north }
	elseif Layout.CHARACTERS[name] then
		return Story.place(name, questId)
	elseif Layout.STANDS[name] then
		return Layout.STANDS[name]
	end
	for _, spot in Layout.SCENERY do
		if spot.id == name then
			-- Devant la silhouette, du côté d'où vient le joueur
			return { x = spot.x, z = spot.z + spot.radius }
		end
	end
	return nil
end

-- Cette méthode permet de dérouler les points vers la destination (nil : aucun chemin) à chaque image ; `questId` : la quête en
-- cours, dont dépend la place des personnages.
function Trail.step(dt: number, from: Vector3?, goalName: string?, questId: string)
	clock += dt
	local goal = goalName and goalOf(goalName, questId)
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
