-- Le distributeur de boulettes, à droite de la cuve : l'image de assets/art posée sur de vrais volumes, vue de son seul joueur.
-- Ses chances viennent de Balance ; ses douze pastilles montrent où en est la boulette garantie.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Balance = require(Shared:WaitForChild("Balance"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Rarity = require(Shared:WaitForChild("Rarity"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Format = require(script.Parent:WaitForChild("Format"))
local NearTag = require(script.Parent:WaitForChild("NearTag"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local DispenserView = {}

local IMAGE = "decor/distributeur_rempli"
local RED, YELLOW = Color3.fromRGB(255, 51, 85), Color3.fromRGB(255, 214, 10)
local GLASS, STEEL = Color3.fromRGB(181, 228, 255), Color3.fromRGB(142, 151, 173)
local GREEN, GREY = Color3.fromRGB(86, 214, 110), Color3.fromRGB(214, 214, 224)
-- Largeur en studs ; repères de l'image, en pixels (manifest.json, `reperes`) : panneau des chances, pastilles, pied
local WIDTH = 11
local PANEL = { x = 165, y = 476, width = 189, height = 121 }
local DOTS = { from = 160, to = 480, y = 413, side = 26 }
local FOOT = 768
-- Caméra derrière la façade, à moins de tant de studs : la machine s'efface
local CLOSE = 24
-- Son étiquette se lit en entier à cette distance, celle de son bouton (studs), et plus du tout à celle-ci
local TAG_NEAR, TAG_FAR = 11, 17
local SURE = Rarity.BY_ID[Balance.boulettes.sure]
local TOTAL = Balance.boulettes.sureAfter

local spot = Layout.DISPENSER
local pixels = Art.size(IMAGE)
local STUD = WIDTH / pixels.X
local front: BasePart, prompt: ProximityPrompt
local body: Model
local home: CFrame
local tag = {}
local dots, tagDots = {}, {}
local clock, shakeUntil, shownPity, popAt = 0, 0, -1, -10
local isBusy, isGhost, isRoofless = false, false, false
-- L'auvent de l'atelier (World), juste derrière : la caméra y entre quand le joueur se sert de la machine
local roof = {}
local ROOF_NAMES =
	{ Awning = true, AwningLine = true, ShopSign = true, ShopSignLine = true, Post = true, PostLine = true }

-- Cette méthode permet de situer un point de l'image dans le monde, à `depth` studs derrière sa façade, tournée vers le nord.
local function place(x: number, y: number, depth: number): CFrame
	-- Face au nord, la gauche de l'image est à l'est
	return CFrame.new(spot.x - (x - pixels.X / 2) * STUD, (FOOT - y) * STUD, spot.z + depth)
end

-- Cette méthode permet de construire les volumes derrière la façade : caisse, bandeau, globe, plateau.
local function buildBody()
	local kit = ModelKit.new("Dispenser")
	local function box(name: string, x1: number, y1: number, x2: number, y2: number, deep: number, color: Color3)
		kit:add({
			shape = "box",
			size = Vector3.new((x2 - x1) * STUD, (y2 - y1) * STUD, deep),
			at = place((x1 + x2) / 2, (y1 + y2) / 2, 3),
			color = color,
			outline = 0.14,
			name = name,
		})
	end
	box("Body", 138, 448, 506, 690, 5, RED)
	box("Band", 142, 388, 498, 444, 5.3, YELLOW)
	box("Tray", 100, 696, 540, 764, 5.7, STEEL)
	kit:add({
		shape = "ball",
		size = Vector3.new(336 * STUD, 330 * STUD, 5.4),
		at = place(320, 245, 3.1),
		color = GLASS,
		outline = 0.14,
		name = "Globe",
	})
	kit:add({
		shape = "tube",
		size = Vector3.new(0.12, 11.4, 11.4),
		at = CFrame.new(spot.x, 0.16, spot.z + 1) * ModelKit.UPRIGHT,
		color = Color3.fromRGB(255, 226, 150),
		name = "Zone",
	})
	-- La caméra de Roblox bondit devant un volume visible et solide : celui qui arrête le joueur est invisible
	local wall = Paper.part("Wall", Vector3.new(440 * STUD, 12, 5.6))
	wall.CFrame = place(320, FOOT, 3) + Vector3.new(0, 6, 0)
	wall.CanCollide = true
	wall.Parent = kit.model
	kit.model.Parent = workspace
	body = kit.model
end

-- Cette méthode permet de savoir si la machine gêne la vue : le joueur rentre et verse souvent à reculons, caméra vers la page.
-- La machine est alors entre elle et lui, ou collée au bord de l'écran.
local function isInTheWay(camera: Vector3, from: Vector3?): boolean
	local back = spot.z + 7
	if camera.Z < spot.z - 2 then
		return false
	elseif Vector3.new(camera.X - spot.x, 0, camera.Z - spot.z).Magnitude < CLOSE then
		return true
	elseif not from or from.Z > back then
		return false
	end
	-- Largeur de la vue à la profondeur de la machine
	local part = math.clamp((spot.z + 3 - from.Z) / math.max(camera.Z - from.Z, 0.1), 0, 1)
	return math.abs(from.X + (camera.X - from.X) * part - spot.x) < WIDTH / 2 + 3
end

-- Cette méthode permet d'effacer la machine tant qu'elle cache le joueur, ou de la remontrer.
local function setGhost(ghost: boolean)
	if isGhost == ghost then
		return
	end
	isGhost = ghost
	-- Sous terre plutôt qu'éteinte : une toile rallumée met un instant à retrouver son image
	front.CFrame = home - Vector3.new(0, if ghost then 60 else 0, 0)
	for _, part in body:GetChildren() do
		if part:IsA("BasePart") and part.Name ~= "Zone" then
			part.Transparency = if ghost or part.Name == "Wall" then 1 else 0
		end
	end
end

-- Cette méthode permet d'effacer l'auvent tant que la caméra est dedans ou juste derrière.
local function clearRoof(camera: Vector3)
	local at = Layout.VAT
	local inside = math.abs(camera.X - at.x) < 18 and camera.Z > at.z + 5 and camera.Z < at.z + 26 and camera.Y < 24
	if isRoofless ~= inside then
		isRoofless = inside
		for _, part in roof do
			part.Transparency = if inside then 1 else 0
		end
	end
end

-- Cette méthode permet d'écrire les quatre chances dans le panneau blanc de la machine.
local function buildOdds(face: SurfaceGui)
	local rows = #Rarity.LIST
	for index, rarity in Rarity.LIST do
		local row = Ui.new("Frame", {
			Position = UDim2.fromOffset(PANEL.x + 12, PANEL.y + 8 + (index - 1) * (PANEL.height - 18) / rows),
			Size = UDim2.fromOffset(PANEL.width - 24, (PANEL.height - 18) / rows),
			BackgroundTransparency = 1,
			ZIndex = 3,
		}, face)
		local mark = Ui.new("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.fromOffset(18, 18),
			BackgroundColor3 = rarity.color,
		}, row)
		Ui.felt(mark, 9, 2)
		for _, side in { Enum.TextXAlignment.Left, Enum.TextXAlignment.Right } do
			Ui.text({
				Position = UDim2.fromOffset(26, 0),
				Size = UDim2.new(1, -26, 1, 0),
				Text = if side == Enum.TextXAlignment.Left then rarity.name else rarity.chance,
				TextSize = 21,
				TextXAlignment = side,
			}, row)
		end
	end
end

-- Cette méthode permet de poser les douze pastilles d'un compteur dans un cadre, en pixels ; la dernière est dorée.
local function buildDots(parent: Instance, list, from: number, to: number, y: number, side: number)
	for index = 1, TOTAL do
		local dot = Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(from + (index - 1) * (to - from) / (TOTAL - 1), y),
			Size = UDim2.fromOffset(side, side),
			ZIndex = 4,
		}, parent)
		Ui.felt(dot, side, if side > 20 then 4 else 3)
		list[index] = { frame = dot, side = side }
	end
end

-- Cette méthode permet de construire l'étiquette au-dessus de la machine : les mêmes chances, en plus gros, le compteur, le prix.
local function buildTag()
	local anchor = Paper.part("DispenserTag", Vector3.new(0.2, 0.2, 0.2))
	anchor.Position = Vector3.new(spot.x, (FOOT - 60) * STUD + 1.6, spot.z)
	anchor.Parent = workspace
	tag.anchor = anchor
	tag.gui = Ui.new("BillboardGui", {
		Name = "DispenserTag",
		Size = UDim2.fromScale(10, 5.4),
		LightInfluence = 0,
		Adornee = anchor,
		ResetOnSpawn = false,
	})
	local card = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.97, 0.95),
		BackgroundColor3 = ModelKit.PAPER,
	}, tag.gui)
	Ui.new("UICorner", { CornerRadius = UDim.new(0.12, 0) }, card)
	Ui.new("UIStroke", { Thickness = 3, Color = ModelKit.INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
	-- Cette méthode permet d'ajouter un texte à l'étiquette, à une place donnée en part de sa taille.
	local function write(x: number, y: number, wide: number, tall: number, message: string): TextLabel
		return Ui.text({
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromScale(wide, tall),
			Text = message,
			TextScaled = true,
		}, card)
	end
	write(0.05, 0.04, 0.9, 0.2, "Paper Ball")
	for index, rarity in Rarity.LIST do
		local x = 0.04 + (index - 1) * 0.232
		local chip = write(x, 0.27, 0.222, 0.2, rarity.chance)
		chip.BackgroundTransparency, chip.BackgroundColor3 = 0, rarity.color
		chip.TextColor3 = Color3.new(1, 1, 1)
		Ui.new("UICorner", { CornerRadius = UDim.new(0.3, 0) }, chip)
	end
	for index = 1, TOTAL do
		local dot = Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.075 + (index - 1) * 0.85 / (TOTAL - 1), 0.575),
			Size = UDim2.fromScale(0.055, 0.055),
			SizeConstraint = Enum.SizeConstraint.RelativeXX,
		}, card)
		Ui.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, dot)
		Ui.new("UIStroke", { Thickness = 2, Color = ModelKit.INK }, dot)
		tagDots[index] = { frame = dot }
	end
	tag.price = write(0.17, 0.7, 0.66, 0.24, "")
	tag.price.BackgroundTransparency = 0
	Ui.new("UICorner", { CornerRadius = UDim.new(0.35, 0) }, tag.price)
	Ui.new("UIStroke", {
		Thickness = 2,
		Color = ModelKit.INK,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, tag.price)
	tag.gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	tag.near = NearTag.new(tag.gui, TAG_NEAR, TAG_FAR)
end

-- Cette méthode permet de construire la machine lorsque le client démarre ; `onBuy` est appelée quand le joueur s'en sert.
function DispenserView.start(onBuy: () -> ())
	buildBody()
	front = Paper.part("DispenserFront", Vector3.new(WIDTH, pixels.Y * STUD, 0.05))
	home = place(pixels.X / 2, pixels.Y / 2, 0)
	front.CFrame = home
	local canvas = Paper.canvas(front, Enum.NormalId.Front, 1, 1)
	canvas.CanvasSize = pixels
	Paper.image(canvas, IMAGE, 1)
	buildOdds(canvas)
	buildDots(canvas, dots, DOTS.from, DOTS.to, DOTS.y, DOTS.side)
	front.Parent = workspace
	buildTag()
	for _, part in workspace:WaitForChild("World"):WaitForChild("Map"):GetChildren() do
		if ROOF_NAMES[part.Name] then
			table.insert(roof, part)
		end
	end

	local handle = Paper.part("DispenserPrompt", Vector3.new(1, 1, 1))
	handle.CFrame = place(430, 540, -1)
	handle.Parent = workspace
	prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "Paper Ball"
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.Parent = handle
	prompt.Triggered:Connect(onBuy)
end

-- Cette méthode permet de situer ce que dit la machine lorsqu'un achat est refusé.
function DispenserView.position(): Vector3
	return Vector3.new(spot.x, 6, spot.z - 2)
end

-- Cette méthode permet de secouer la machine : elle avale les pièces, ou refuse.
function DispenserView.shake()
	shakeUntil = clock + 0.45
end

-- Cette méthode permet de remplir les pastilles d'un compteur ; la suivante est teintée, la douzième est la garantie.
local function fillDots(list, pity: number)
	for index, dot in list do
		local isFull, isNext = index <= pity, index == pity + 1
		local color = if isFull then SURE.color elseif index == TOTAL then ModelKit.GOLD else Color3.new(1, 1, 1)
		if isNext then
			color = color:Lerp(SURE.color, 0.25)
		end
		dot.frame.BackgroundColor3 = color
		if dot.side then
			local pop = if index == pity then 1 + 0.9 * math.max(1 - (clock - popAt) / 0.5, 0) else 1
			dot.frame.Size = UDim2.fromOffset(dot.side * pop, dot.side * pop)
		end
	end
end

-- Cette méthode permet de rafraîchir la machine à chaque image ; `album` : le carnet affiché, `coins` : les pièces du joueur,
-- `busy` : une boulette s'ouvre ou une demande est en route ; `from` : position du joueur.
function DispenserView.step(dt: number, album, coins: number, busy: boolean, from: Vector3?)
	clock += dt
	if not prompt then
		return
	end
	local camera = workspace.CurrentCamera.CFrame.Position
	local distance = (camera - home.Position).Magnitude
	setGhost(isInTheWay(camera, from))
	clearRoof(camera)
	local isHidden = distance <= 12 or isGhost
	NearTag.step(tag.near, dt, from, home.Position, if isHidden then false else nil)
	if distance > 130 then
		return
	end
	if album.pity ~= shownPity then
		if shownPity >= 0 then
			popAt = clock
			Audio.play("coin", 0.8)
		end
		shownPity = album.pity
	end
	fillDots(dots, album.pity)
	fillDots(tagDots, album.pity)
	local canPay = coins >= album.price
	tag.price.Text = `{Format.number(album.price)} coins`
	tag.price.BackgroundColor3 = if canPay then GREEN else GREY
	prompt.ActionText = if canPay then "Open one!" else `Need {Format.number(album.price - coins)} more`
	if isBusy ~= busy then
		isBusy = busy
		prompt.Enabled = not busy
	end
	-- Elle tremble quand on s'en sert ; le reste du temps, elle ne bouge pas, même quand on peut se l'offrir
	local lean = if clock < shakeUntil then math.sin(clock * 70) * 0.03 else 0
	if isGhost then
		return
	end
	local pivot = CFrame.new(home.X, 0, home.Z)
	front.CFrame = pivot * CFrame.Angles(0, 0, lean) * pivot:ToObjectSpace(home)
end

return DispenserView
