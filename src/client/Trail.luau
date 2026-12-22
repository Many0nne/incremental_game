-- Chemin de points qui défilent au sol, du joueur vers sa prochaine étape (cuve ou présentoir).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Grid = require(Shared:WaitForChild("Grid"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))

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

-- Cette méthode permet de trouver le point visé lorsqu'une consigne a une destination.
local function goalOf(name: string)
	return if name == "pour" then Layout.POUR else Layout.STANDS[name]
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
	for index, dot in dots do
		local along = (index - 1) * SPACING + (clock * 7) % SPACING + 3
		if from and along < length - 1 then
			local x, z = from.X + dirX * along, from.Z + dirZ * along
			local ground = if Grid.contains(Balance.field, x, z, 3) then Layout.FIELD_Y + 0.35 else 0.35
			local size = 1.3 * math.clamp((along - 2) / 4, 0.2, 1)
			dot.Size = Vector3.new(0.1, size, size)
			dot.CFrame = CFrame.new(x, ground, z) * ModelKit.UPRIGHT
			dot.Parent = workspace
		else
			dot.Parent = nil
		end
	end
end

return Trail
