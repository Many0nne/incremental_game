-- Les petits décors d'ambiance (Layout.PROPS) : des découpes de carton en couleur, sans collision, posées par petites scènes. Une
-- découpe vue par la tranche ne ressemble à rien : chacune pivote juste assez pour toujours montrer sa face. Elle suit la direction du
-- regard, pas la place de la caméra : c'est selon cet axe que Roblox trie ses épaisseurs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local Paper = require(Shared:WaitForChild("Paper"))

-- Écart toléré entre sa face et la caméra avant qu'elle pivote, et vitesse à laquelle elle rattrape son retard
local SLACK, TURN_SPEED = math.rad(12), 7
local STILL = math.rad(0.5)

local PropView = {}
local props = {}
local parts, frames = {}, {}

-- Cette méthode permet de ramener un angle entre -180° et 180°, pour tourner par le plus court chemin.
local function wrap(angle: number): number
	return (angle + math.pi) % (math.pi * 2) - math.pi
end

-- Cette méthode permet de poser toutes les découpes lorsque le client démarre.
function PropView.start()
	local folder = Instance.new("Folder")
	folder.Name = "Props"
	for _, spot in Layout.PROPS do
		local layers = Paper.cutout("ambiance/" .. spot.image, spot.scale)
		for _, layer in layers do
			layer.part.Parent = folder
		end
		table.insert(props, { spot = spot, layers = layers, home = math.rad(spot.turn), turn = nil })
	end
	folder.Parent = workspace
end

-- Cette méthode permet de tourner vers la caméra, à chaque image, les découpes qui se montreraient de biais.
function PropView.step(dt: number)
	local look = workspace.CurrentCamera.CFrame.LookVector
	local facing = math.atan2(-look.X, -look.Z)
	table.clear(parts)
	table.clear(frames)
	for _, prop in props do
		local spot = prop.spot
		local gap = wrap(facing - prop.home)
		local excess = math.max(math.abs(gap) - SLACK, 0)
		local goal = prop.home + (if gap < 0 then -excess else excess)
		local missing = if prop.turn then wrap(goal - prop.turn) else math.huge
		if math.abs(missing) > STILL then
			prop.turn = if prop.turn then prop.turn + missing * math.min(dt * TURN_SPEED, 1) else goal
			local foot = CFrame.new(spot.x, Layout.GROUND_Y, spot.z) * CFrame.Angles(0, prop.turn, 0)
			for _, layer in prop.layers do
				table.insert(parts, layer.part)
				table.insert(frames, foot * layer.offset)
			end
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return PropView
