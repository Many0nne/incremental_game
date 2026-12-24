-- Le grand crayon : il arrive du ciel, trace un dessin en zigzaguant, puis s'en va. Il n'attend jamais à l'écran : là en permanence, le
-- bêta-testeur croyait à une mission. Son corps se
-- couche du côté de l'écran où il travaille, loin du joueur, et rapetisse s'il gêne quand même (voir Framing).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Framing = require(Shared:WaitForChild("Framing"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local PencilModel = require(Shared:WaitForChild("Models"):WaitForChild("PencilModel"))

local DrawingView = require(script.Parent:WaitForChild("DrawingView"))
local MonsterView = require(script.Parent:WaitForChild("MonsterView"))

local LENGTH = 17
-- D'où il arrive et par où il repart, par rapport au dessin ; et le temps qu'il lui faut, en secondes
local AWAY = Vector3.new(5, 15, -9)
local COME_SECONDS, LEAVE_SECONDS = 0.16, 0.3
-- Un autre dessin suit souvent aussitôt : il patiente un instant sur place avant de repartir
local LINGER = 0.25

local PencilView = {}
local kit
local tip, lean = Vector3.zero, 0
-- Présence à l'écran, de 0 (absent) à 1 ; `idle` : temps depuis son dernier trait, `last` : là où il l'a fini
local presence, idle, last = 0, math.huge, Vector3.zero
-- Dessin sur lequel il repasse : { drawing, seconds, age }
local retraced
-- Page où il a tracé pour la dernière fois : d'une page à l'autre, il revient du ciel au lieu de traverser le monde
local lastPage
local body, side, scale = Vector3.new(0.64, 0.77, 0), nil, 0

-- Cette méthode permet de repasser sur un dessin déjà tracé, pour le montrer à un nouveau joueur qui ne peint pas.
function PencilView.retrace(drawing, seconds: number)
	retraced = { drawing = drawing, seconds = seconds, age = 0 }
end

-- Cette méthode permet de fabriquer le crayon lorsque le client démarre.
function PencilView.start()
	kit = PencilModel.build(LENGTH, Color3.fromRGB(47, 157, 244))
	kit.model.Name = "GiantPencil"
end

-- Cette méthode permet de réduire ou d'agrandir le crayon autour de sa mine lorsqu'il gêne la vue ou s'en écarte.
local function setScale(value: number)
	-- Rien à écrire tant que l'écart ne se voit pas
	if math.abs(value - scale) < 0.004 then
		return
	end
	scale = value
	for _, piece in kit.pieces do
		ModelKit.resize(piece, piece.size * math.max(scale, 0.01))
	end
	kit.model.Parent = if scale > 0.02 then workspace else nil
end

-- Cette méthode permet de déplacer le crayon à chaque image : sa mine suit le trait qui avance de gauche à droite.
-- `view` : la caméra et le joueur (voir Framing) ; `isAside` : il s'efface, autre chose est à regarder (la baleine inspire).
function PencilView.step(dt: number, view, isAside: boolean)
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
		local size = DrawingView.sizeOf(drawing) * 0.42
		local local_ = Vector3.new((progress * 2 - 1) * size, 0, math.sin(progress * 34) * size * 0.75)
		goal = CFrame.new(DrawingView.position(drawing.index))
			* CFrame.Angles(0, math.rad(drawing.angle), 0)
			* CFrame.new(local_)
		goal = goal.Position
		tilt = math.sin(progress * 34) * 0.12
		if presence == 0 or drawing.page ~= lastPage then
			presence, lastPage = 0, drawing.page
			tip = goal + AWAY
		end
		idle, last = 0, goal
		presence = math.min(presence + dt / COME_SECONDS, 1)
	else
		idle += dt
		if idle > LINGER then
			presence = math.max(presence - dt / LEAVE_SECONDS, 0)
		end
		if presence == 0 then
			setScale(0)
			return
		end
		goal = if idle > LINGER then last + AWAY else last
		tilt = 0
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
	-- Mesuré à pleine taille : sinon, réduit, il ne gênerait plus et regrandirait aussitôt
	local top = pose * Vector3.new(-LENGTH, 0, 0)
	local fitted = Framing.shrink(view, tip, top)
	-- Il ne passe pas non plus devant un monstre
	for _, heart in MonsterView.hearts() do
		local other = table.clone(view)
		other.player = heart
		fitted = math.min(fitted, Framing.shrink(other, tip, top))
	end
	if isAside then
		fitted = 0
	end
	-- Il s'efface plus vite qu'il ne revient : il file parfois d'un bout à l'autre de la page juste devant la caméra
	local speed = if fitted < scale then 30 else 8
	setScale(
		math.min(
			if math.abs(fitted - scale) < 0.01 then fitted else scale + (fitted - scale) * math.min(dt * speed, 1),
			presence
		)
	)
	for _, piece in kit.pieces do
		piece.part.CFrame = pose * CFrame.new(piece.offset.Position * scale) * piece.offset.Rotation
	end
end

return PencilView
