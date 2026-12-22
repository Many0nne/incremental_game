-- Le grand crayon : il plane au-dessus de la page, file vers le prochain dessin et le trace en zigzaguant.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Drawings = require(Shared:WaitForChild("Drawings"))
local Layout = require(Shared:WaitForChild("Layout"))
local PencilModel = require(Shared:WaitForChild("Models"):WaitForChild("PencilModel"))

local DrawingView = require(script.Parent:WaitForChild("DrawingView"))

local LENGTH = 17
-- Là où il attend quand tout est dessiné : au-dessus du coin nord-est, visible sans gêner
local REST = Vector3.new(Layout.PAGE.halfX - 12, Layout.PAGE_Y + 9, -Layout.PAGE.halfZ + 10)

local PencilView = {}
local kit
local tip, lean = REST, 0
local clock = 0

-- Cette méthode permet de fabriquer le crayon lorsque le client démarre.
function PencilView.start()
	kit = PencilModel.build(LENGTH, Color3.fromRGB(47, 157, 244))
	kit.model.Name = "GiantPencil"
	kit.model.Parent = workspace
end

-- Cette méthode permet de déplacer le crayon à chaque image : sa mine suit le trait qui avance de gauche à droite.
function PencilView.step(dt: number)
	clock += dt
	local drawing, progress = DrawingView.drawingNow()
	local goal, tilt
	if drawing then
		local size = Drawings.CLASS_SIZE[Drawings.KINDS[drawing.kind].class] * 0.42
		local local_ = Vector3.new((progress * 2 - 1) * size, 0, math.sin(progress * 34) * size * 0.75)
		goal = CFrame.new(drawing.x, Layout.PAGE_Y, drawing.z)
			* CFrame.Angles(0, math.rad(drawing.angle), 0)
			* CFrame.new(local_)
		goal = goal.Position
		tilt = math.sin(progress * 34) * 0.12
	else
		goal = REST + Vector3.new(math.sin(clock * 0.8) * 2, math.sin(clock * 1.7) * 0.8, 0)
		tilt = math.sin(clock * 1.2) * 0.05
	end
	-- Vite d'un dessin à l'autre, collé au trait une fois arrivé
	local far = (goal - tip).Magnitude
	tip = tip:Lerp(goal, math.min(dt * (if far > 6 then 9 else 22), 1))
	lean += (tilt - lean) * math.min(dt * 14, 1)
	-- Le modèle pointe sa mine vers +X : on la tourne vers le bas, corps penché vers le nord-est
	local pose = CFrame.new(tip) * CFrame.Angles(0, math.rad(35), 0) * CFrame.Angles(0, 0, math.rad(-128) + lean)
	for _, piece in kit.pieces do
		piece.part.CFrame = pose * piece.offset
	end
end

return PencilView
