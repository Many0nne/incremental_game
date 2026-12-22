-- Le chronomètre exposé au présentoir des crans (vitesse du pinceau). Posé à l'origine, cadran vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ModelKit = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelKit"))

local WatchModel = {}

local LINE = 0.1

-- Cette méthode permet de construire le chronomètre lorsqu'un cran est à vendre.
function WatchModel.build()
	local kit = ModelKit.new("Watch")
	local forward = ModelKit.FORWARD
	-- Cette méthode permet d'ajouter une pièce cernée lorsqu'on assemble le chronomètre.
	local function add(shape: string, size: Vector3, at: CFrame, color: Color3, line: number?)
		kit:add({ shape = shape, size = size, at = at, color = color, outline = line })
	end
	add("tube", Vector3.new(0.8, 3, 3), forward, ModelKit.GOLD, LINE)
	add("tube", Vector3.new(0.9, 2.4, 2.4), forward, ModelKit.PAPER)
	add("box", Vector3.new(0.2, 1.1, 0.1), CFrame.new(0, 0.45, -0.5), ModelKit.INK)
	add("box", Vector3.new(0.2, 0.8, 0.1), CFrame.Angles(0, 0, -1.1) * CFrame.new(0, 0.3, -0.5), ModelKit.PAINTS[1])
	add("ball", Vector3.new(0.4, 0.4, 0.3), CFrame.new(0, 0, -0.5), ModelKit.INK)
	add("box", Vector3.new(0.5, 0.5, 0.5), CFrame.new(0, 1.75, 0), ModelKit.PAINTS[1], LINE)
	return kit
end

return table.freeze(WatchModel)
