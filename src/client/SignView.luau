-- Le panneau « peinture fraîche » dans le monde, pour son joueur seul : le panneau debout là où il l'a posé, et au sol le cercle où tout compte
-- (shared/Pocket). Un trait fixe, qui se referme quand son temps est passé : rien ne bat.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClipArt = require(Shared:WaitForChild("ClipArt"))
local Framing = require(Shared:WaitForChild("Framing"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Pocket = require(Shared:WaitForChild("Pocket"))

local Audio = require(script.Parent:WaitForChild("Audio"))

local SignView = {}

-- Côté de l'image du panneau, en studs ; pixels et trait de la toile du cercle, sa hauteur au-dessus du sol ; temps pour s'ouvrir et se refermer
local SIDE = 4.6
local PIXELS, STROKE, LIFT = 1024, 9, 0.3
local FADE = 0.25

local parts: any = nil
local clock, bornAt, untilAt = 0, 0, -10
local at = Vector3.zero

-- Cette méthode permet de construire le panneau et son cercle, la première fois qu'on en pose un.
local function build()
	local board = Paper.part("WetPaintSign", Vector3.new(SIDE, SIDE, 0.05))
	Paper.image(Paper.canvas(board, Enum.NormalId.Front, 6, 6), ClipArt.sign, 1)
	local wide = Pocket.sign.radius * 2
	local ground = Paper.part("WetPaintRing", Vector3.new(wide, 0.05, wide))
	local canvas = Paper.canvas(ground, Enum.NormalId.Top, 1, 1)
	canvas.CanvasSize = Vector2.new(PIXELS, PIXELS)
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.BackgroundColor3 = ModelKit.GOLD
	ring.BackgroundTransparency = 0.9
	ring.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = ring
	local rim = Instance.new("UIStroke")
	rim.Thickness = STROKE
	rim.Color = ModelKit.GOLD
	rim.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	rim.Parent = ring
	ring.Parent = canvas
	return { board = board, ground = ground, ring = ring, shadow = ModelKit.blob(2.4) }
end

-- Cette méthode permet de planter le panneau là où le serveur l'a posé.
function SignView.place(event)
	parts = parts or build()
	at = Vector3.new(event.x, Layout.groundAt(event.x, event.z), event.z)
	bornAt, untilAt = clock, clock + event.seconds
	parts.ground.CFrame = CFrame.new(at + Vector3.new(0, LIFT, 0))
	parts.shadow.CFrame = CFrame.new(at + Vector3.new(0, 0.14, 0)) * ModelKit.UPRIGHT
	for _, part in { parts.board, parts.ground, parts.shadow } do
		part.Parent = workspace
	end
	Audio.play("thump", 1.2)
end

-- Cette méthode permet d'animer le panneau à chaque image, et de le retirer à la fin.
function SignView.step(dt: number)
	clock += dt
	if not parts or clock >= untilAt + FADE then
		if parts and parts.board.Parent then
			for _, part in { parts.board, parts.ground, parts.shadow } do
				part.Parent = nil
			end
		end
		return
	end
	local open = math.clamp(math.min((clock - bornAt) / FADE, (untilAt + FADE - clock) / FADE), 0, 1)
	parts.ring.Size = UDim2.fromScale(open, open)
	local side = SIDE * math.max(open, 0.02)
	parts.board.Size = Vector3.new(side, side, 0.05)
	parts.board.CFrame = CFrame.new(at + Vector3.new(0, side / 2, 0)) * Framing.standing(workspace.CurrentCamera.CFrame)
end

return SignView
