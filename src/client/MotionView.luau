-- Les mouvements discrets du décor (shared/Motion) : la grande roue, le bateau, la fumée. Le serveur les pose, Roblox les charge selon la distance :
-- on suit leur étiquette.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Motion = require(Shared:WaitForChild("Motion"))

-- Au-delà, un mouvement aussi lent ne se voit plus ; la grande roue se voit encore depuis les ateliers
local FAR = 520

local MotionView = {}
local movers: { [BasePart]: any } = {}
local parts, frames = {}, {}
local clock = 0

-- Cette méthode permet de prendre en charge une pièce qui arrive chez ce joueur.
local function add(part: Instance)
	if part:IsA("BasePart") then
		movers[part] = {
			home = part.CFrame,
			kind = part:GetAttribute(Motion.KIND),
			pivot = part:GetAttribute(Motion.PIVOT),
			phase = part:GetAttribute(Motion.PHASE) or 0,
		}
	end
end

-- Cette méthode permet de suivre les pièces mobiles lorsque le client démarre.
function MotionView.start()
	CollectionService:GetInstanceAddedSignal(Motion.TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Motion.TAG):Connect(function(part)
		movers[part :: BasePart] = nil
	end)
	for _, part in CollectionService:GetTagged(Motion.TAG) do
		add(part)
	end
end

-- Cette méthode permet de faire avancer, à chaque image, tout ce qui bouge à portée de vue.
function MotionView.step(dt: number)
	clock += dt
	local eye = workspace.CurrentCamera.CFrame.Position
	table.clear(parts)
	table.clear(frames)
	for part, mover in movers do
		if (mover.pivot.Position - eye).Magnitude < FAR then
			table.insert(parts, part)
			table.insert(frames, Motion.pose(mover.kind, mover.pivot, mover.home, clock, mover.phase))
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return MotionView
