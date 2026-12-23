-- Le distributeur de boulettes, au kiosque : l'image de assets/art posée sur de vrais volumes, vue de son seul joueur. C'est un article comme un autre :
-- son prix et son bouton sont dans la fiche (ShopView).
-- Ses chances viennent de Balance ; ses douze pastilles montrent où en est la boulette garantie.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Balance = require(Shared:WaitForChild("Balance"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Rarity = require(Shared:WaitForChild("Rarity"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local DispenserView = {}

local IMAGE = "decor/distributeur_rempli"
local RED, YELLOW = Color3.fromRGB(255, 51, 85), Color3.fromRGB(255, 214, 10)
local GLASS, STEEL = Color3.fromRGB(181, 228, 255), Color3.fromRGB(142, 151, 173)
-- Largeur en studs ; repères de l'image, en pixels (manifest.json, `reperes`) : panneau des chances, pastilles, pied
local WIDTH = 11
local PANEL = { x = 165, y = 476, width = 189, height = 121 }
local DOTS = { from = 160, to = 480, y = 413, side = 26 }
local FOOT = 768
-- Caméra derrière la façade, à moins de tant de studs : la machine s'efface
local CLOSE = 24
local SURE = Rarity.BY_ID[Balance.boulettes.sure]
local TOTAL = Balance.boulettes.sureAfter

local spot = Layout.DISPENSER
local pixels = Art.size(IMAGE)
local STUD = WIDTH / pixels.X
local front: BasePart
local body: Model
local home: CFrame
local dots = {}
local clock, shakeUntil, shownPity, popAt = 0, 0, -1, -10
local isGhost = false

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

-- Cette méthode permet de construire la machine lorsque le client démarre.
function DispenserView.start()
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

-- Cette méthode permet de rafraîchir la machine à chaque image ; `album` : le carnet affiché, `from` : position du joueur.
function DispenserView.step(dt: number, album, from: Vector3?)
	clock += dt
	if not front then
		return
	end
	local camera = workspace.CurrentCamera.CFrame.Position
	setGhost(isInTheWay(camera, from))
	if (camera - home.Position).Magnitude > 130 then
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
	-- Elle tremble quand on s'en sert ; le reste du temps, elle ne bouge pas, même quand on peut se l'offrir
	local lean = if clock < shakeUntil then math.sin(clock * 70) * 0.03 else 0
	if isGhost then
		return
	end
	local pivot = CFrame.new(home.X, 0, home.Z)
	front.CFrame = pivot * CFrame.Angles(0, 0, lean) * pivot:ToObjectSpace(home)
end

return DispenserView
