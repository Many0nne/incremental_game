-- Les petits décors d'ambiance (Layout.PROPS) : des découpes de carton en couleur, sans collision, posées par petites scènes. Une
-- découpe vue par la tranche ne ressemble à rien : chacune pivote pour toujours montrer sa face (Framing.swivel).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Framing = require(Shared:WaitForChild("Framing"))
local Layout = require(Shared:WaitForChild("Layout"))
local Paper = require(Shared:WaitForChild("Paper"))

-- Vitesse à laquelle elle rattrape son retard, et angle trop petit pour la bouger
local TURN_SPEED = 7
local STILL = math.rad(0.5)
-- Au-delà de tant de studs, un si petit décor ne se dessine plus : chaque découpe coûte huit toiles
local SEEN = 170

local PropView = {}
local props = {}
local parts, frames = {}, {}

-- Cette méthode permet de poser toutes les découpes lorsque le client démarre.
function PropView.start()
	local folder = Instance.new("Folder")
	folder.Name = "Props"
	for _, spot in Layout.PROPS do
		local layers = Paper.cutout("ambiance/" .. spot.image, spot.scale)
		for _, layer in layers do
			for _, canvas in layer.part:GetChildren() do
				if canvas:IsA("SurfaceGui") then
					canvas.MaxDistance = SEEN
				end
			end
			layer.part.Parent = folder
		end
		table.insert(props, { spot = spot, layers = layers, home = math.rad(spot.turn), turn = nil })
	end
	folder.Parent = workspace
end

-- Cette méthode permet de tourner vers la caméra, à chaque image, les découpes qui se montreraient de biais.
function PropView.step(dt: number)
	local camera = workspace.CurrentCamera.CFrame
	table.clear(parts)
	table.clear(frames)
	for _, prop in props do
		local spot = prop.spot
		local foot = Vector3.new(spot.x, spot.y or Layout.floorAt(spot.x, spot.z), spot.z)
		local turn = Framing.swivel(camera, foot, prop.home, prop.turn, math.min(dt * TURN_SPEED, 1))
		if not prop.turn or math.cos(turn - prop.shown) < math.cos(STILL) then
			prop.shown = turn
			local base = CFrame.new(foot) * CFrame.Angles(0, turn, 0)
			for _, layer in prop.layers do
				table.insert(parts, layer.part)
				table.insert(frames, base * layer.offset)
			end
		end
		prop.turn = turn
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return PropView
