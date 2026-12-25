-- L'avion en papier de Loopy, posé sur son disque (client/LiftView) : il attend, nez vers le château, puis porte son joueur. Il est en papier : pots pleins,
-- il s'affaisse avant même qu'on demande, et un écriteau dit pourquoi et quoi faire. Refusé, il tremble, et une flèche au sol mène un instant à la cuve.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GliderModel = require(Shared:WaitForChild("Models"):WaitForChild("GliderModel"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local NearTag = require(script.Parent:WaitForChild("NearTag"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local PaperPlane = {}

local WARNING = Color3.fromRGB(255, 120, 90)
-- Hauteur de l'aile au-dessus du disque, et de combien il s'affaisse, nez en bas, quand les pots sont trop lourds
local HIGH, SAG, DROOP = -0.7, 0.7, math.rad(13)
-- Sous les pieds de son joueur, depuis le milieu de son corps
local UNDER = CFrame.new(0, -4.7, 0.6)
-- Il tremble tant de secondes quand il refuse ; la flèche vers la cuve reste tant de secondes
local SHIVER, GUIDE = 0.7, 7
-- L'écriteau : hauteur au-dessus du disque, taille en unités, et distances où il se voit
local BOARD_HIGH, BOARD_WIDE, BOARD_TALL, NEAR, FAR = 10.5, 250, 74, 13, 18
local DESIGN, LEAST, MOST = 720, 0.72, 1.35

local clock = 0

-- Cette méthode permet de planter l'écriteau du refus, caché d'abord.
local function newBoard(at: Vector3, parent: Instance)
	local anchor = Paper.part("PlaneSign", Vector3.new(0.2, 0.2, 0.2))
	anchor.CFrame = CFrame.new(at + Vector3.new(0, BOARD_HIGH, 0))
	local gui = Ui.new("BillboardGui", {
		Name = "PlaneSign",
		LightInfluence = 0,
		Adornee = anchor,
		-- Plus près de la caméra que son joueur, debout sur le disque : son pinceau ne le cache pas
		StudsOffset = Vector3.new(0, 0, 6),
	}, anchor)
	local frame = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(BOARD_WIDE, BOARD_TALL),
		BackgroundTransparency = 1,
	}, gui)
	local scale = Ui.new("UIScale", {}, frame)
	for index, words in { "Too heavy!", "Empty your jars first" } do
		Ui.text({
			Position = UDim2.fromOffset(0, if index == 1 then 0 else 38),
			Size = UDim2.new(1, 0, 0, if index == 1 then 38 else 32),
			Text = words,
			TextSize = if index == 1 then 32 else 24,
			TextColor3 = if index == 1 then WARNING else ModelKit.PAPER,
		}, frame, true)
	end
	anchor.Parent = parent
	return { gui = gui, scale = scale, anchor = anchor, tag = NearTag.new(gui, NEAR, FAR) }
end

-- Cette méthode permet de poser l'avion sur son disque, en `at` ; il ne se montre qu'une fois `step` appelée.
function PaperPlane.new(at: Vector3, parent: Instance)
	local kit = GliderModel.open(true, true)
	kit.model.Name = "LoopyPlane"
	kit.model.Parent = parent
	return {
		kit = kit,
		at = at,
		board = newBoard(at, parent),
		-- 0 : léger, 1 : affaissé
		sag = 0,
		shownAt = nil :: CFrame?,
		refusedAt = -math.huge,
	}
end

-- Cette méthode permet de poser toutes ses pièces d'un coup, seulement s'il a bougé.
local function move(plane, at: CFrame)
	local old = plane.shownAt
	if old and (old.Position - at.Position).Magnitude < 0.01 and old.LookVector:Dot(at.LookVector) > 0.99999 then
		return
	end
	plane.shownAt = at
	for _, piece in plane.kit.pieces do
		piece.part.CFrame = at * piece.offset
	end
end

-- Cette méthode permet de montrer qu'il refuse des pots trop pleins.
function PaperPlane.refuse(plane)
	plane.refusedAt = clock
	Audio.play("deny")
end

-- Cette méthode permet de savoir si la flèche au sol mène encore à la cuve.
function PaperPlane.isGuiding(plane): boolean
	return clock - plane.refusedAt < GUIDE
end

-- Cette méthode permet d'oublier un refus lorsque les pots sont vidés.
function PaperPlane.settle(plane)
	plane.refusedAt = -math.huge
end

-- Cette méthode permet de l'animer à chaque image. `isHeavy` : les pots de notre joueur sont trop pleins ; `from` : notre joueur ; `rider` : le milieu de
-- son corps s'il vole dessus, sinon nil.
function PaperPlane.step(plane, dt: number, isHeavy: boolean, from: Vector3?, rider: CFrame?)
	clock += dt
	local board = plane.board
	if NearTag.step(board.tag, dt, from, plane.at, if isHeavy and not rider then nil else false) then
		local scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / DESIGN, LEAST, MOST)
		board.scale.Scale = scale
		board.gui.Size = UDim2.fromOffset(BOARD_WIDE * scale, BOARD_TALL * scale)
	end
	if rider then
		move(plane, rider * UNDER * CFrame.Angles(0, 0, 0.12 * math.sin(clock * 5)))
		return
	end
	plane.sag += ((if isHeavy then 1 else 0) - plane.sag) * (1 - math.exp(-dt * 7))
	local shiver = math.max(1 - (clock - plane.refusedAt) / SHIVER, 0) * math.sin(clock * 60)
	move(
		plane,
		CFrame.new(plane.at + Vector3.new(0.3 * shiver, HIGH - SAG * plane.sag + 1.2, 0))
			* CFrame.Angles(-DROOP * plane.sag, 0, 0.08 * shiver)
	)
end

return table.freeze(PaperPlane)
