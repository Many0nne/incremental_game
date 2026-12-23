-- L'entrée de Pigeon : un cordon de boîte de nuit devant le pont, et un tapis rouge. Le tapis attend roulé, puis se déroule jusqu'au bord
-- de la page quand le pont est mérité : on le voit de loin, sans rien lire. Le cordon s'ouvre une fois le pont colorié.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))

local X = Layout.SCENERY[Layout.SCENERY_INDEX.bridge].x
-- Le tapis : ses deux bouts (celui du pont d'abord), sa largeur, le rouleau
local FROM_Z, TO_Z, WIDTH, ROLL = -83.4, -58, 7.4, 2.3
local UNROLL_SECONDS, OPEN_SECONDS = 1.5, 0.6
-- Le cordon : place des poteaux de part et d'autre du passage, hauteur d'accroche, creux, nombre de morceaux
local ROPE_Z, ROPE_HALF, ROPE_Y, SAG, LINKS = -82.4, 6.2, 3.5, 1.2, 6
local RED, DEEP = ModelKit.PAINTS[1], Color3.fromRGB(196, 38, 62)

local PigeonCorner = {}
local kit
local under, carpet, trims, roll, rollLine, links = nil, nil, {}, nil, nil, {}
-- Où en sont le tapis (0 roulé, 1 déroulé) et le cordon (0 fermé, 1 ouvert), et où ils vont
local laid, laidGoal, opened, openGoal = 0, 0, 0, 0
local isKnown, isStill = false, false

-- Cette méthode permet de retrouver la dernière pièce ajoutée, pour l'animer.
local function last()
	return kit.pieces[#kit.pieces]
end

-- Cette méthode permet d'ajouter une bande plate posée au sol, qui s'allonge avec le tapis.
local function addStrip(width: number, x: number, y: number, color: Color3)
	kit:add({
		shape = "box",
		size = Vector3.new(width, 0.05, 1),
		at = CFrame.new(x, y, FROM_Z),
		color = color,
		name = "Carpet",
	})
	return last()
end

-- Cette méthode permet de poser le tapis roulé, les poteaux et le cordon lorsque le client démarre.
function PigeonCorner.start()
	kit = ModelKit.new("PigeonCorner")
	under = addStrip(WIDTH + 0.7, X, 0.08, ModelKit.INK)
	carpet = addStrip(WIDTH, X, 0.12, RED)
	for _, side in { -1, 1 } do
		table.insert(trims, addStrip(0.5, X + side * (WIDTH / 2 - 0.8), 0.15, ModelKit.GOLD))
	end
	kit:add({
		shape = "tube",
		size = Vector3.new(WIDTH, ROLL, ROLL),
		at = CFrame.new(X, ROLL / 2, FROM_Z),
		color = ModelKit.PAPER,
		outline = 0.2,
		name = "CarpetRoll",
	})
	rollLine, roll = kit.pieces[#kit.pieces], kit.pieces[#kit.pieces - 1]
	for _, side in { -1, 1 } do
		local at = CFrame.new(X + side * ROPE_HALF, 0, ROPE_Z)
		for _, spec in
			{
				{
					shape = "tube",
					size = Vector3.new(0.5, 2.6, 2.6),
					at = at * CFrame.new(0, 0.25, 0) * ModelKit.UPRIGHT,
				},
				{ shape = "tube", size = Vector3.new(3.8, 0.7, 0.7), at = at * CFrame.new(0, 2, 0) * ModelKit.UPRIGHT },
				{ shape = "ball", size = Vector3.one * 1.4, at = at * CFrame.new(0, 4.2, 0) },
			}
		do
			(spec :: any).color, (spec :: any).outline, (spec :: any).name = ModelKit.GOLD, 0.18, "RopePost"
			kit:add(spec)
		end
	end
	for index = 1, LINKS do
		kit:add({
			shape = "tube",
			size = Vector3.one * 0.6,
			at = CFrame.new(X, ROPE_Y, ROPE_Z),
			color = if index % 2 == 0 then RED else DEEP,
			name = "Rope",
		})
		links[index] = last()
	end
	kit.model.Parent = workspace
end

-- Cette méthode permet d'allonger une bande du tapis jusqu'à `length` studs.
local function stretch(piece, length: number)
	piece.part.Parent = if length > 0.05 then kit.model else nil
	piece.part.Size = Vector3.new(piece.size.X, piece.size.Y, math.max(length, 0.05))
	piece.part.CFrame = CFrame.new(piece.offset.X, piece.offset.Y, FROM_Z + length / 2)
end

-- Cette méthode permet de poser le tapis tel qu'il est déroulé : ce qui reste du rouleau roule à son bout.
local function drawCarpet()
	local length = (TO_Z - FROM_Z) * laid
	stretch(under, length + (if laid > 0 then 0.35 else 0))
	stretch(carpet, length)
	for _, trim in trims do
		stretch(trim, length)
	end
	local thick = ROLL * math.sqrt(1 - 0.94 * laid)
	local isRolled = laid < 1
	local at = CFrame.new(X, thick / 2 + 0.1, FROM_Z + length) * CFrame.Angles(length / math.max(thick / 2, 0.3), 0, 0)
	for _, piece in { roll, rollLine } do
		piece.part.Parent = if isRolled then kit.model else nil
	end
	ModelKit.resize(roll, Vector3.new(WIDTH, thick, thick))
	ModelKit.resize(rollLine, Vector3.new(WIDTH + 0.4, thick + 0.4, thick + 0.4))
	roll.part.CFrame = at
	rollLine.part.CFrame = at * CFrame.Angles(0, 0, math.pi / 2)
	roll.part.Color = ModelKit.PAPER:Lerp(RED, math.min(laid * 8, 1))
end

-- Cette méthode permet de tendre le cordon entre ses poteaux, ou de le laisser pendre au poteau de gauche une fois ouvert.
local function drawRope()
	local eased = opened * opened * (3 - 2 * opened)
	local from = Vector3.new(X - ROPE_HALF, ROPE_Y, ROPE_Z)
	local to = Vector3.new(X + ROPE_HALF, ROPE_Y, ROPE_Z):Lerp(Vector3.new(from.X + 0.7, 0.5, ROPE_Z + 0.5), eased)
	-- Cette méthode permet de situer un point du cordon, d'un bout (0) à l'autre (1).
	local function along(t: number): Vector3
		return from:Lerp(to, t) - Vector3.new(0, 4 * SAG * t * (1 - t) * (1 - eased), 0)
	end
	for index, link in links do
		local a, b = along((index - 1) / LINKS), along(index / LINKS)
		link.part.Size = Vector3.new((b - a).Magnitude + 0.15, 0.6, 0.6)
		link.part.CFrame = CFrame.lookAt(a:Lerp(b, 0.5), b, Vector3.zAxis) * ModelKit.FORWARD
	end
end

-- Cette méthode permet d'annoncer le pont : `isReady` mérité, `isOpen` colorié. La première fois, tout est déjà en place.
function PigeonCorner.set(isReady: boolean, isOpen: boolean)
	local nextLaid, nextOpen = if isReady or isOpen then 1 else 0, if isOpen then 1 else 0
	if not isKnown then
		isKnown = true
		laid, opened = nextLaid, nextOpen
	elseif nextLaid > laidGoal then
		Audio.play("cheer", 0.8)
		Audio.play("page", 0.8)
		Effects.burst(Vector3.new(X, 2, FROM_Z), { RED, ModelKit.GOLD, Color3.new(1, 1, 1) }, 24, 10)
	elseif nextOpen > openGoal then
		Audio.play("coin", 0.5)
	end
	if nextLaid ~= laidGoal or nextOpen ~= openGoal then
		isStill = false
	end
	laidGoal, openGoal = nextLaid, nextOpen
end

-- Cette méthode permet de dérouler le tapis et d'ouvrir le cordon à chaque image ; rien à faire une fois en place.
function PigeonCorner.step(dt: number)
	if isStill then
		return
	end
	laid = math.min(laid + dt / UNROLL_SECONDS, laidGoal)
	opened = math.min(opened + dt / OPEN_SECONDS, openGoal)
	drawCarpet()
	drawRope()
	isStill = laid == laidGoal and opened == openGoal
end

return PigeonCorner
