-- Le mur des grands dessins, au nord de la page : une affiche par grand dessin déjà fini. La nouvelle s'arrache de la page,
-- vole jusqu'au mur et s'y colle. Les cadres vides disent qu'il y en a d'autres.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Drawings = require(Shared:WaitForChild("Drawings"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Zones = require(Shared:WaitForChild("Zones"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))

-- Ce que les affiches se partagent, entre l'arbre du parc et Pigeon : plus large, le mur passerait derrière l'un ou l'autre. À quatre, elles font 11 studs
-- de large ; à cinq, 8,6 ; à six, avec la cité du ciel, 7,1. `RATIO` : leur hauteur pour cette largeur ; `TALL` : celle du panneau
local SPAN, GAP, RATIO, TALL = 47.2, 0.8, 5.84 / 11, 7.84
-- Hauteur de leur milieu
local MIDDLE = 6.52
local BOARD = Color3.fromRGB(255, 226, 170)
local TAPE = Color3.fromRGB(255, 214, 51)
local FLY_SECONDS, SLAP_SECONDS = 1.1, 0.35
local TILTS = { -2.5, 1.5, -1, 2, -1.5, 1 }

-- `origin` : d'où s'arrache une affiche, le grand dessin de la dernière page tournée
local WallView = { origin = Vector3.zero }
local frames, flights = {}, {}
-- Largeur et hauteur d'une affiche, selon leur nombre
local width, height = 0, 0
local known: { [string]: boolean }? = nil
local folder = Instance.new("Folder")
folder.Name = "Wall"

-- Cette méthode permet de lister les grands dessins qui ont leur cadre : tous, sauf celui d'une zone que le joueur n'a pas encore ouverte (`late`).
local function listed(): { string }
	local open = Zones.read(Players.LocalPlayer:GetAttribute("Zones"))
	local list = {}
	for _, id in Drawings.BIGS do
		local zone = (Layout.WALL.late :: any)[id]
		if (not zone or open[zone]) and #list < Layout.WALL.slots then
			table.insert(list, id)
		end
	end
	return list
end

-- Cette méthode permet de situer le n-ième cadre du mur, face au sud.
local function frameAt(index: number): CFrame
	local x = Layout.WALL.x + (index - (#frames + 1) / 2) * (width + GAP)
	return CFrame.new(x, MIDDLE, Layout.WALL.z + 0.6) * CFrame.Angles(0, 0, math.rad(TILTS[index] or 0))
end

-- Cette méthode permet de fabriquer une affiche : feuille jaunie, dessin en couleur, deux bouts de ruban adhésif.
local function newPoster(id: string): BasePart
	local part = Paper.part("Poster_" .. id, Vector3.new(width, height, 0.05))
	-- Les deux faces : elle tourne en volant
	for _, face in { Enum.NormalId.Back, Enum.NormalId.Front } do
		local canvas = Paper.canvas(part, face, width, height)
		local sheet = Instance.new("Frame")
		sheet.Size = UDim2.new(1, -8, 1, -8)
		sheet.Position = UDim2.fromOffset(4, 4)
		sheet.BackgroundColor3 = ModelKit.PAGE
		sheet.Parent = canvas
		local edge = Instance.new("UIStroke")
		edge.Thickness = 4
		edge.Color = ModelKit.INK
		edge.Parent = sheet
		-- Même règle de nom pour tous les grands dessins de assets/art
		local image = Paper.image(sheet, `{id}/{id}_rempli`, 2)
		image.ScaleType = Enum.ScaleType.Fit
		for side = 0, 1 do
			local tape = Instance.new("Frame")
			tape.AnchorPoint = Vector2.new(0.5, 0.5)
			tape.Position = UDim2.fromScale(0.07 + side * 0.86, 0.03)
			tape.Size = UDim2.fromScale(0.13, 0.1)
			tape.Rotation = if side == 0 then -32 else 32
			tape.BackgroundColor3 = TAPE
			tape.BorderSizePixel = 0
			tape.ZIndex = 3
			tape.Parent = sheet
		end
	end
	return part
end

-- Cette méthode permet de connaître la taille et la place d'un cadre vide, un peu plus petit qu'une affiche.
local function emptyAt(index: number): (Vector3, CFrame)
	return Vector3.new(width - 0.8, height - 0.6, 0.05), frameAt(index) * CFrame.new(0, 0, -0.1)
end

-- Cette méthode permet de fabriquer un cadre vide : un rectangle au crayon et un gros point d'interrogation.
local function newFrame(index: number)
	local size, at = emptyAt(index)
	local part = Paper.part("Empty", size)
	part.CFrame = at
	local canvas = Paper.canvas(part, Enum.NormalId.Back, width - 0.8, height - 0.6)
	local text = Instance.new("TextLabel")
	text.Size = UDim2.new(1, -12, 1, -12)
	text.Position = UDim2.fromOffset(6, 6)
	text.BackgroundColor3 = ModelKit.PAPER
	text.BackgroundTransparency = 0.35
	text.Font = Enum.Font.LuckiestGuy
	text.Text = "?"
	text.TextSize = 110
	text.TextColor3 = Color3.fromRGB(180, 160, 130)
	text.Parent = canvas
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Thickness = 5
	edge.Color = Color3.fromRGB(180, 160, 130)
	edge.Parent = text
	part.Parent = folder
	return part
end

-- Cette méthode permet de répartir les cadres sur le mur lorsque leur nombre change : au départ, puis à l'ouverture de la zone d'un de plus. Les
-- affiches déjà collées rapetissent et se serrent.
local function hang(list: { string })
	width = SPAN / #list - GAP
	height = width * RATIO
	for index, id in list do
		frames[index] = frames[index] or { id = id }
	end
	for index, frame in frames do
		if frame.empty then
			-- Déplacé, jamais refait : une toile neuve met une image à s'afficher, le cadre clignoterait
			frame.empty.Size, frame.empty.CFrame = emptyAt(index)
		else
			frame.empty = newFrame(index)
		end
		if frame.poster then
			frame.poster.Size, frame.poster.CFrame = Vector3.new(width, height, 0.05), frameAt(index)
		end
	end
end

-- Cette méthode permet de dresser le mur, ses poteaux et ses cadres vides lorsque le client démarre.
function WallView.start()
	local wall = Layout.WALL
	local wide, post = SPAN + 1.4, MIDDLE + TALL / 2 + 1.2
	local kit = ModelKit.new("WallBoard")
	kit:add({
		shape = "box",
		size = Vector3.new(wide, TALL, 0.8),
		at = CFrame.new(wall.x, MIDDLE, wall.z),
		color = BOARD,
		outline = 0.3,
		name = "Board",
		collide = true,
	})
	for _, side in { -1, 0, 1 } do
		kit:add({
			shape = "tube",
			size = Vector3.new(post, 1, 1),
			at = CFrame.new(wall.x + side * (wide / 2 - 1.5), post / 2, wall.z - 0.9) * ModelKit.UPRIGHT,
			color = ModelKit.PAINTS[if side == 0 then 3 else (side + 3) // 2],
			outline = 0.24,
			name = "WallPost",
		})
	end
	kit.model.Parent = folder
	hang(listed())
	folder.Parent = workspace
	Players.LocalPlayer:GetAttributeChangedSignal("Zones"):Connect(WallView.refresh)
end

-- Cette méthode permet de poser les affiches que le serveur annonce (attribut Posters) : tout de suite au chargement, en vol
-- pour une nouvelle ; et d'ajouter le cadre d'une zone qui vient de s'ouvrir. Une affiche dont le mur n'a pas la place est ignorée.
function WallView.refresh()
	local due = listed()
	if #due > #frames then
		hang(due)
	end
	local list = Players.LocalPlayer:GetAttribute("Posters")
	if not list then
		return
	end
	local isFirst = known == nil
	local posters: { [string]: boolean } = known or {}
	known = posters
	for index, frame in frames do
		local id = frame.id
		if not posters[id] and table.find(string.split(list, ","), id) then
			posters[id] = true
			frame.poster = newPoster(id)
			if isFirst then
				frame.poster.CFrame = frameAt(index)
				frame.poster.Parent = folder
				frame.empty.Parent = nil
			else
				-- Il part quand le grand dessin éclate et que la feuille s'en va
				table.insert(flights, { index = index, frame = frame, age = -Balance.page.riseSeconds - 0.35 })
			end
		end
	end
end

-- Cette méthode permet de faire voler puis coller les nouvelles affiches à chaque image.
function WallView.step(dt: number)
	for at = #flights, 1, -1 do
		local flight = flights[at]
		flight.age += dt
		local poster, goal = flight.frame.poster, frameAt(flight.index)
		if flight.age >= 0 then
			local t = math.min(flight.age / FLY_SECONDS, 1)
			local eased = t * t * (3 - 2 * t)
			if t < 1 then
				local from = WallView.origin + Vector3.new(0, 6, 0)
				-- Une cloche basse : plus haut, elle passerait derrière la jauge
				local path = from:Lerp(goal.Position, eased) + Vector3.new(0, 4 * math.sin(t * math.pi), 0)
				local spin = CFrame.Angles((1 - eased) * 1.1, 0, (1 - eased) * math.pi * 4)
				poster.CFrame = CFrame.new(path) * spin
				local size = 0.75 + 0.75 * math.sin(math.min(t * 1.2, 1) * math.pi) + 0.25 * eased
				poster.Size = Vector3.new(width * size, height * size, 0.05)
			else
				if not flight.isStuck then
					flight.isStuck = true
					flight.frame.empty.Parent = nil
					Audio.play("splash", 1.3)
					Audio.play("double", 0.8)
					local front = goal.Position + Vector3.new(0, 0, 2)
					Effects.burst(front, { ModelKit.GOLD, ModelKit.PAINTS[1], ModelKit.PAINTS[2] }, 30, 11)
					Effects.label(front - Vector3.new(0, 6, 0), "ON THE WALL!", ModelKit.GOLD, true)
				end
				-- Elle s'écrase contre le mur, puis reprend sa forme
				local slap = math.min((flight.age - FLY_SECONDS) / SLAP_SECONDS, 1)
				local size = 1 + 0.22 * math.sin(slap * math.pi * 2) * (1 - slap)
				poster.Size = Vector3.new(width * size, height / size, 0.05)
				poster.CFrame = goal
				if slap >= 1 then
					table.remove(flights, at)
				end
			end
			poster.Parent = folder
		end
	end
end

return WallView
