-- Le grand crayon : il plane au-dessus de la page, file vers le prochain dessin et le trace en zigzaguant. Son corps se
-- couche du côté de l'écran où il travaille, loin du joueur, et pâlit s'il gêne quand même (voir Framing).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Drawings = require(Shared:WaitForChild("Drawings"))
local Framing = require(Shared:WaitForChild("Framing"))
local Layout = require(Shared:WaitForChild("Layout"))
local PencilModel = require(Shared:WaitForChild("Models"):WaitForChild("PencilModel"))

local DrawingView = require(script.Parent:WaitForChild("DrawingView"))

local LENGTH = 17
-- Transparence quand il gêne : on le devine encore
local FADED = 0.8
-- Là où il attend quand tout est dessiné : au-dessus du coin nord-est, visible sans gêner
local REST = Vector3.new(Layout.PAGE.halfX - 12, Layout.PAGE_Y + 9, -Layout.PAGE.halfZ + 10)

local PencilView = {}
local kit
local tip, lean = REST, 0
local clock = 0
-- Dessin sur lequel il repasse : { drawing, seconds, age }
local retraced
local body, side, fade = Vector3.new(0.64, 0.77, 0), nil, 0

-- Cette méthode permet de repasser sur un dessin déjà tracé, pour le montrer à un nouveau joueur qui ne peint pas.
function PencilView.retrace(drawing, seconds: number)
	retraced = { drawing = drawing, seconds = seconds, age = 0 }
end

-- Cette méthode permet de fabriquer le crayon lorsque le client démarre.
function PencilView.start()
	kit = PencilModel.build(LENGTH, Color3.fromRGB(47, 157, 244))
	kit.model.Name = "GiantPencil"
	kit.model.Parent = workspace
end

-- Cette méthode permet de rendre le crayon plus ou moins transparent lorsqu'il gêne la vue.
local function setFade(value: number)
	-- Rien à écrire tant que l'écart ne se voit pas
	if math.abs(value - fade) < 0.02 and value ~= 0 or value == fade then
		return
	end
	fade = value
	for _, piece in kit.pieces do
		piece.part.Transparency = value
	end
end

-- Cette méthode permet de déplacer le crayon à chaque image : sa mine suit le trait qui avance de gauche à droite.
-- `view` : la caméra et le joueur (voir Framing).
function PencilView.step(dt: number, view)
	clock += dt
	local drawing, progress = DrawingView.drawingNow()
	if retraced then
		retraced.age += dt
		if drawing or retraced.age > retraced.seconds then
			retraced = nil
		else
			drawing, progress = retraced.drawing, retraced.age / retraced.seconds
		end
	end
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
	local goalBody
	goalBody, side = Framing.lean(view, tip, side)
	body = body:Lerp(goalBody, math.min(dt * 8, 1))
	-- Le modèle pointe sa mine vers +X, son corps vers -X
	local flat = Vector3.new(body.X, 0, body.Z)
	local heading = math.atan2(flat.Z, -flat.X)
	local rise = math.atan2(body.Y, flat.Magnitude)
	local pose = CFrame.new(tip) * CFrame.Angles(0, heading, 0) * CFrame.Angles(0, 0, -rise + lean)
	local blocking = Framing.blocks(view, tip, pose * Vector3.new(-LENGTH, 0, 0)) * FADED
	setFade(if math.abs(blocking - fade) < 0.02 then blocking else fade + (blocking - fade) * math.min(dt * 12, 1))
	for _, piece in kit.pieces do
		piece.part.CFrame = pose * piece.offset
	end
end

return PencilView
