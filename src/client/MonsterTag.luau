-- Ce qui s'écrit autour d'un monstre, dans le style de l'interface peinte : son nom, son niveau et sa vie (une traînée de peinture qui se vide)
-- pendant le combat seulement ; et, tout près du repaire d'un monstre battu, le temps avant son retour. Rien ne se voit de loin (NearTag).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local NearTag = require(script.Parent:WaitForChild("NearTag"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local MonsterTag = {}

-- Dessinée pour un écran de 720 px de haut, puis mise à l'échelle : lisible sur un téléphone, jamais géante sur un grand écran
local DESIGN, LEAST, MOST = 720, 0.72, 1.35
-- Largeur et hauteur de l'étiquette, puis de sa barre de vie (images de 880 x 180)
local WIDE, TALL = 230, 84
local BAR_WIDE, BAR_TALL = 210, 43
-- Où commence et finit la peinture dans l'image de la barre, en parts de sa largeur (assets/art/src/hud.mjs)
local FROM, SPAN = 0.05, 0.855
-- Elle se voit entière jusqu'à `NEAR` studs du joueur, plus du tout à `FAR` ; le temps de retour, juste au bord du repaire
local NEAR, FAR = 26, 34
local SIGN_NEAR, SIGN_FAR = 7, 10
-- Vitesse à laquelle la barre rattrape la vie
local CATCH_UP = 9

-- Cette méthode permet de créer une étiquette accrochée à un point du monde, et son cadre à l'échelle.
local function billboard(name: string, wide: number, tall: number)
	local anchor = Paper.part(name, Vector3.new(0.2, 0.2, 0.2))
	local gui = Ui.new("BillboardGui", {
		Name = name,
		Adornee = anchor,
		LightInfluence = 0,
		ResetOnSpawn = false,
		-- Plus près de la caméra que ce qu'elle nomme : un gribouillis qui saute devant ne la cache pas. Pas `AlwaysOnTop` : elle ne se voyait plus
		-- dans Studio
		StudsOffset = Vector3.new(0, 0, 6),
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, nil)
	local frame = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(wide, tall),
		BackgroundTransparency = 1,
	}, gui)
	local scale = Ui.new("UIScale", {}, frame)
	return { anchor = anchor, gui = gui, frame = frame, scale = scale, wide = wide, tall = tall, shown = 0 }
end

-- Cette méthode permet de mettre une étiquette à l'échelle de l'écran, seulement s'il a changé.
local function fit(board)
	local scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / DESIGN, LEAST, MOST)
	if math.abs(scale - board.shown) > 0.01 then
		board.shown = scale
		board.scale.Scale = scale
		board.gui.Size = UDim2.fromOffset(board.wide * scale, board.tall * scale)
	end
end

-- Cette méthode permet de montrer une étiquette finie dans le monde ; elle commence cachée.
local function hang(board, parent: Instance, near: number, far: number)
	fit(board)
	board.anchor.Parent = parent
	board.gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	board.near = NearTag.new(board.gui, near, far)
	return board
end

-- Cette méthode permet de construire l'étiquette d'un monstre : son nom, son niveau dans une pastille, et sa barre pleine.
function MonsterTag.new(name: string, level: number, parent: Instance)
	local board: any = billboard("MonsterTag", WIDE, TALL)
	Ui.text({
		Position = UDim2.fromOffset(20, 0),
		Size = UDim2.new(1, -20, 0, 36),
		Text = name,
		TextSize = 27,
		ZIndex = 4,
	}, board.frame, true)
	local bar = Ui.new("Frame", {
		Name = "Bar",
		Position = UDim2.fromOffset(WIDE - BAR_WIDE, 36),
		Size = UDim2.fromOffset(BAR_WIDE, BAR_TALL),
		BackgroundTransparency = 1,
	}, board.frame)
	Paper.image(bar, "interface/jauge_papier", 1)
	board.clip = Ui.new("Frame", {
		Name = "Paint",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 2,
	}, bar)
	for order, image in { "interface/jauge_peinture", "interface/jauge_reflets" } do
		local layer = Paper.image(board.clip, image, order)
		layer.Size = UDim2.fromOffset(BAR_WIDE, BAR_TALL)
		if order == 1 then
			layer.ImageColor3 = ModelKit.PAINTS[1]
		end
	end
	local badge = Ui.text({
		Name = "Level",
		Position = UDim2.fromOffset(0, 34),
		Size = UDim2.fromOffset(42, 42),
		BackgroundTransparency = 0,
		BackgroundColor3 = ModelKit.GOLD,
		Text = tostring(level),
		TextSize = 27,
		Rotation = -6,
		ZIndex = 5,
	}, board.frame)
	Ui.felt(badge, 21, 4)
	board.level, board.badge = 1, badge
	return hang(board, parent, NEAR, FAR)
end

-- Cette méthode permet d'animer l'étiquette d'un monstre : `at` : le dessus de sa tête, `part` : sa vie de 0 à 1, `isFighting` : on se bat.
function MonsterTag.step(tag, dt: number, from: Vector3?, at: Vector3, part: number, isFighting: boolean)
	tag.level += (part - tag.level) * (1 - math.exp(-dt * CATCH_UP))
	tag.anchor.CFrame = CFrame.new(at)
	if NearTag.step(tag.near, dt, from, at, if isFighting then nil else false) then
		fit(tag)
		tag.clip.Size = UDim2.fromScale(if tag.level > 0.995 then 1 else FROM + SPAN * tag.level, 1)
	end
end

-- Cette méthode permet de poser, au repaire d'un monstre battu, le temps avant son retour.
function MonsterTag.sign(name: string, at: Vector3, parent: Instance)
	local board: any = billboard("MonsterSign", 200, 64)
	Ui.text({ Size = UDim2.new(1, 0, 0, 30), Text = name, TextSize = 22 }, board.frame, true)
	board.time =
		Ui.text({ Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 34), TextSize = 28 }, board.frame, true)
	board.at = at
	board.anchor.CFrame = CFrame.new(at)
	return hang(board, parent, SIGN_NEAR, SIGN_FAR)
end

-- Cette méthode permet de tenir à jour le temps écrit au repaire ; `left` en secondes.
function MonsterTag.stepSign(sign, dt: number, from: Vector3?, left: number)
	if NearTag.step(sign.near, dt, from, sign.at) then
		fit(sign)
		local seconds = math.max(math.ceil(left), 0)
		sign.time.Text = string.format("%d:%02d", seconds // 60, seconds % 60)
	end
end

-- Cette méthode permet de retirer une étiquette du monde.
function MonsterTag.remove(tag)
	tag.gui:Destroy()
	tag.anchor:Destroy()
end

return table.freeze(MonsterTag)
