-- L'encre qui reste à verser dans un étage de la cité du ciel, sur une pancarte plantée dessus : toujours face à la caméra, elle se lit aussi de biais, et sur
-- un petit téléphone. Fond d'encre et chiffres clairs : ils tranchent sur toutes les couleurs des étages.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Format = require(Shared:WaitForChild("Format"))

local InkSign = {}

-- Taille : en studs, et tant de pixels de plus, pour rester lisible de loin sur un téléphone ; au-delà de `FAR` studs, elle disparaît
local TALL, MORE = 4.4, 14
local SIZE, FAR = UDim2.new(11, 34, TALL, MORE), 130
-- Elle descend d'autant de studs au plus pour rester sous la barre du haut de l'écran ; au-delà, elle s'efface
local DROP = 3.6
-- Part du chemin faite par seconde vers sa nouvelle place
local PACE = 6

-- Cette méthode permet de planter une pancarte, cachée d'abord ; `name` : le lieu.
function InkSign.new(parent: Instance, name: string)
	local anchor = Instance.new("Part")
	anchor.Name = "InkSign"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored, anchor.CanCollide, anchor.CanTouch, anchor.CanQuery, anchor.CastShadow =
		true, false, false, false, false
	local gui = Instance.new("BillboardGui")
	gui.Size = SIZE
	gui.LightInfluence = 0
	gui.MaxDistance = FAR
	gui.Enabled = false
	local board = Instance.new("Frame")
	board.AnchorPoint, board.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	board.Size = UDim2.fromScale(0.94, 0.9)
	board.BackgroundColor3 = ModelKit.INK
	board.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.18, 0)
	corner.Parent = board
	local edge = Instance.new("UIStroke")
	edge.Color, edge.Thickness = ModelKit.PAPER, 2
	edge.Parent = board
	local labels = {}
	for index, place in { { 0.05, 0.3 }, { 0.36, 0.6 } } do
		local label = Instance.new("TextLabel")
		label.Position, label.Size = UDim2.fromScale(0.05, place[1]), UDim2.fromScale(0.9, place[2])
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.LuckiestGuy
		label.TextScaled = true
		label.TextColor3 = if index == 1 then ModelKit.PAPER else ModelKit.GOLD
		label.Text = ""
		label.Parent = board
		labels[index] = label
	end
	labels[1].Text = string.upper(name)
	board.Parent = gui
	gui.Parent = anchor
	anchor.Parent = parent
	return { anchor = anchor, gui = gui, name = labels[1], number = labels[2], at = nil :: Vector3?, left = -1 }
end

-- Cette méthode permet de trouver où la planter pour qu'elle reste sous `top`, le bas de la barre du haut, en pixels : en `at`, un peu plus bas, ou nulle
-- part (nil). `eye`, `fov`, `high` : la caméra, son champ vertical en degrés, et la hauteur de l'écran.
function InkSign.under(at: Vector3, eye: CFrame, fov: number, high: number, top: number): Vector3?
	local place = eye:PointToObjectSpace(at)
	if place.Z > -1 then
		return at
	end
	local perStud = high / (2 * -place.Z * math.tan(math.rad(fov) / 2))
	local edge = high / 2 - place.Y * perStud - (TALL * perStud + MORE) / 2
	-- Un stud de moins au monde fait un peu moins d'un stud à l'écran : la caméra plonge
	local down = (top - edge) / (perStud * math.max(eye.UpVector.Y, 0.2))
	if down <= 0 then
		return at
	end
	return if down <= DROP then at - Vector3.new(0, down, 0) else nil
end

-- Cette méthode permet de montrer la pancarte en `at` avec l'encre qui manque, ou de la cacher (`left` nil). Elle glisse vers sa place au lieu d'y sauter,
-- et ne passe jamais sur la barre du haut (`top`).
function InkSign.set(sign, dt: number, at: Vector3, left: number?, name: string?, top: number)
	if left then
		local camera = workspace.CurrentCamera
		local place = InkSign.under(at, camera.CFrame, camera.FieldOfView, camera.ViewportSize.Y, top)
		if place then
			at = place
		else
			left = nil
		end
	end
	local isOn = left ~= nil
	if sign.gui.Enabled ~= isOn then
		sign.gui.Enabled = isOn
		sign.at = nil
	end
	if not left then
		return
	end
	if left ~= sign.left then
		sign.left = left
		sign.number.Text = `{Format.number(left)} INK`
	end
	if name and sign.name.Text ~= name then
		sign.name.Text = name
	end
	local place = if sign.at then sign.at:Lerp(at, 1 - math.exp(-dt * PACE)) else at
	if not sign.at or (place - sign.at).Magnitude > 0.005 then
		sign.at = place
		sign.anchor.CFrame = CFrame.new(place)
	end
end

return table.freeze(InkSign)
