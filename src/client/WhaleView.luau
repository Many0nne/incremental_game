-- La baleine enrhumée, vue de son seul joueur (règles : server/Sneeze). Elle louche vers lui quand il la chatouille, ses joues gonflent, elle inspire
-- (« AAAH… »), éternue (« ACHOO! »), puis se mouche. Le serveur a posé sa carte, la même pour tous (World/Deep) : on n'en change le visage qu'ici.
-- Pendant l'annonce, le bord de la langue ondule : c'est lui qui montre d'où l'on s'envole. Tout s'arrête dès que `WhaleMood` dit autre chose.
-- Le vol est dans SlingView, les jetons dans DropView.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Balance = require(Shared:WaitForChild("Balance"))
local Fields = require(Shared:WaitForChild("Fields"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Zones = require(Shared:WaitForChild("Zones"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local WhalePoses = require(script.Parent:WaitForChild("WhalePoses"))
local MoveKit = require(script.Parent:WaitForChild("Moves"):WaitForChild("MoveKit"))

local WhaleView = {}

local ZONE = "deep"
local INK, WHITE = ModelKit.INK, Color3.new(1, 1, 1)
local PINK, TONGUE = Color3.fromRGB(255, 104, 180), Color3.fromRGB(255, 94, 174)
local SNOT, WATER = Color3.fromRGB(75, 224, 75), Color3.fromRGB(170, 224, 255)
local FACES = { "repos", "louche", "gonfle", "tchoum" }
-- Relevé sur ses images (assets/art/png/abysses), en pixels : yeux { x, y, rayon du blanc }, joues { x, y, rayon }, nez. Le blanc recouvre la pupille dessinée
local PIXELS = Vector2.new(1024, 576)
local EYES = { { 381.5, 253, 57 }, { 638, 245, 52 } }
local CHEEKS = { { 130, 384, 97 }, { 893.5, 382, 97 } }
local NOSE = { 512, 330 }
-- Rayon des pupilles, en pixels : grandes quand elle louche, petites quand elle se retient
local PUPIL = { louche = 17, gonfle = 12 }
-- De combien chaque œil vise à côté du joueur, vers le nez (studs)
local CROSSED = 12
-- De combien ces ronds passent devant son image, et l'un devant l'autre (studs) : Roblox dessine une toile un peu en avant de sa pièce, à moins d'un demi-stud
-- la pupille dessinée ressortait
local FRONT, STEP = 0.8, 0.2
-- Une image presque transparente reste chargée : celle du visage suivant attend ainsi
local READY = 0.99
-- Traits de vent pendant l'annonce : combien à chaque inspiration, et secondes d'un trait
local WINDS, WIND_SECONDS = { 3, 5, 8 }, 0.75
-- Bosses du bord de la langue : combien par côté, combien au bout
local SIDES, ENDS = 7, 7
local PUFFS = 7
-- Les deux seuls mots : leurs lettres { texte, largeur en part de leur hauteur }, et cette hauteur en part de l'écran
local WORDS = {
	warn = {
		letters = {
			{ "A", 0.64 },
			{ "A", 0.64 },
			{ "A", 0.64 },
			{ "H", 0.68 },
			{ ".", 0.27 },
			{ ".", 0.27 },
			{ ".", 0.27 },
		},
		tall = 0.11,
		color = WHITE,
	},
	sneeze = {
		letters = { { "A", 0.64 }, { "C", 0.6 }, { "H", 0.68 }, { "O", 0.72 }, { "O", 0.72 }, { "!", 0.32 } },
		tall = 0.16,
		color = ModelKit.GOLD,
	},
}
-- Lettres déjà dites à chaque inspiration ; durée d'« ACHOO! »
local SAID, SHOUT = { 2, 3, 7 }, 1.3
-- Un mot s'écrit à cette taille, puis son cadre le met à celle de l'écran : au-delà de 100, Roblox ne grossit plus un texte
local EM = 80
-- Largeur laissée libre au bord, en part de l'écran et au moins en pixels (les boutons du carnet et des quêtes), et part de chaque côté du milieu
local EDGE, BUTTONS, MIDDLE = 0.1, 135, 0.07

local player = Players.LocalPlayer
local isBuilt = false
local spot = { x = 0, z = 0, wide = 1, tall = 1 }
local floor = 0
local clock, lookAgain = 0, 0
-- Sa carte, une fois trouvée : { part, home, size, print (l'image posée par le serveur), faces (les nôtres) } ; le visage qu'on voit
local card: any = nil
local shownFace: string? = nil
-- Ce qui bouge avec elle : disques de ses yeux et de ses joues, mouchoir
local eyes: any, cheeks: any, tissue: any = {}, {}, nil
local lips, puffs, winds = {}, {}, {}
local extras: Folder
local lipFolder: Folder
-- Annonce en cours : { age, seconds, breath }, éternuement et calme : secondes écoulées ; nil sinon
local warn: any, sneezed: number?, calmed: number? = nil, nil, nil
local screen: ScreenGui
local words: { [string]: any } = {}
local parts, frames = {}, {}

-- Cette méthode permet de poser une pièce à la fin de l'image, avec toutes les autres.
local function move(part: BasePart, frame: CFrame)
	table.insert(parts, part)
	table.insert(frames, frame)
end

-- Cette méthode permet de fabriquer un rond plat, face au sud.
local function newDisc(kit, name: string, color: Color3): Part
	return kit:add({ shape = "tube", size = Vector3.new(0.1, 1, 1), color = color, name = name })
end

-- Cette méthode permet de préparer ses yeux et ses joues : des ronds posés juste devant son image.
local function buildFace()
	local kit = ModelKit.new("WhaleFace")
	for index in EYES do
		eyes[index] = {
			white = newDisc(kit, "EyeWhite", WHITE),
			pupil = newDisc(kit, "Pupil", INK),
			shine = newDisc(kit, "Shine", WHITE),
		}
	end
	for index in CHEEKS do
		cheeks[index] = {
			rim = newDisc(kit, "CheekLine", INK),
			fill = newDisc(kit, "Cheek", PINK),
			shine = newDisc(kit, "Shine", Color3.fromRGB(255, 222, 238)),
		}
	end
	for _, piece in kit.pieces do
		piece.part.Parent = nil
	end
end

-- Cette méthode permet de coudre son mouchoir : un chiffon blanc à pois, chiffonné sur son nez.
local function buildTissue()
	tissue = ModelKit.new("WhaleTissue")
	for _, blob in
		{ { 0, -1, 19, 12 }, { -8.5, 1.5, 11, 9 }, { 8.5, 1.5, 11, 9 }, { -4, -6.5, 10, 8 }, { 5, -6, 10, 8 } }
	do
		tissue:add({
			shape = "ball",
			size = Vector3.new(blob[3], blob[4], 3),
			at = CFrame.new(blob[1], blob[2], 0),
			color = ModelKit.PAPER,
			outline = 0.55,
			name = "Cloth",
		})
	end
	for _, dot in { { -7, 2 }, { 0, 1.4 }, { 7, 2.6 }, { -3.6, -5 }, { 4.6, -5.6 } } do
		tissue:add({
			shape = "ball",
			size = Vector3.new(2.2, 2.2, 1),
			at = CFrame.new(dot[1], dot[2], 1.6),
			color = ModelKit.PAINTS[1],
			name = "Dot",
		})
	end
end

-- Cette méthode permet de cacher sous le sol les bosses qui feront onduler le bord de la langue ; `far` : leur distance à sa gueule.
local function buildLips(page)
	local west, east = page.x - page.halfX - 2.7, page.x + page.halfX + 2.7
	local south, north = page.z + page.halfZ + 3.6, page.z - page.halfZ
	-- Cette méthode permet d'ajouter une bosse.
	local function add(x: number, z: number, size: Vector3)
		local kit = ModelKit.new("TongueLip")
		kit:add({ shape = "ball", size = size, color = TONGUE, outline = 0.3 })
		kit.model.Parent = lipFolder
		table.insert(lips, { kit = kit, x = x, z = z, tall = size.Y, far = z - north })
	end
	local step = (page.halfZ * 2) / SIDES
	for index = 1, SIDES do
		for _, x in { west, east } do
			add(x, north + (index - 0.5) * step, Vector3.new(6, 3.4, step + 1.6))
		end
	end
	local wide = (page.halfX * 2 - 6) / ENDS
	for index = 1, ENDS do
		add(page.x + (index - 0.5 - ENDS / 2) * wide, south, Vector3.new(wide + 1.6, 3.4, 6))
	end
end

-- Cette méthode permet de préparer les traits de vent de l'annonce, effilés aux deux bouts, et les nuages que souffle l'éternuement.
local function buildAir()
	for index = 1, WINDS[#WINDS] do
		local kit = ModelKit.new("Wind")
		kit:add({ shape = "ball", size = Vector3.new(0.75, 0.75, 8), color = WHITE, outline = 0.16 })
		winds[index] = kit
	end
	for index = 1, PUFFS do
		local kit = ModelKit.new("SneezePuff")
		-- Son trait grossit avec lui
		kit:add({ shape = "ball", size = Vector3.one, color = WHITE, outline = 0.035 })
		puffs[index] = { kit = kit, side = (index - (PUFFS + 1) / 2) / (PUFFS / 2), late = 0.05 * (index % 3) }
	end
end

-- Cette méthode permet d'écrire un mot, lettre par lettre : chacune aura sa place et son inclinaison.
local function buildWord(name: string)
	local word = WORDS[name]
	local frame = Ui.new("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
	}, screen)
	local made, width = {}, 0
	for index, letter in word.letters do
		local label = Ui.text({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Text = letter[1],
			TextColor3 = word.color,
			-- Elles grossissent vers la fin du mot
			TextSize = EM * (0.86 + 0.05 * math.min(index, 5)),
			Size = UDim2.fromOffset(EM * 1.4, EM * 1.4),
			ZIndex = index,
		}, frame, true)
		label:FindFirstChildOfClass("UIStroke").Thickness = 6
		local wide = letter[2] :: number
		made[index] = { label = label, at = width + wide / 2 }
		width += wide
	end
	words[name] = {
		frame = frame,
		scale = Ui.new("UIScale", {}, frame),
		letters = made,
		width = width,
		tall = word.tall,
		side = nil,
	}
end

-- Cette méthode permet de préparer la baleine lorsque le client démarre ; rien tant que la zone est en chantier.
function WhaleView.start()
	isBuilt = not Zones.isComing(ZONE)
	if not isBuilt then
		return
	end
	for _, mark in Layout.LANDMARKS do
		if mark.id == "whale" then
			spot = { x = mark.x, z = mark.z, wide = mark.wide, tall = mark.tall }
		end
	end
	local page = Fields.find(Balance.sneeze.field) :: Fields.Field
	floor = Layout.groundAt(page.x, page.z)
	extras = Instance.new("Folder")
	extras.Name = "Whale"
	extras.Parent = workspace
	lipFolder = Instance.new("Folder")
	lipFolder.Name = "Tongue"
	buildFace()
	buildTissue()
	buildLips(page)
	buildAir()
	screen = Ui.new("ScreenGui", {
		Name = "WhaleWords",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = -1,
	}, player:WaitForChild("PlayerGui"))
	buildWord("warn")
	buildWord("sneeze")
	-- Avant les autres images du jeu : le premier éternuement ne doit pas en attendre une
	task.spawn(function()
		local labels = {}
		for index, face in FACES do
			local label = Instance.new("ImageLabel")
			label.Image = Art.id("abysses/baleine_" .. face)
			labels[index] = label
		end
		ContentProvider:PreloadAsync(labels)
	end)
end

-- Cette méthode permet de situer sa gueule, d'où sort ce qu'elle souffle.
function WhaleView.mouth(): Vector3
	return Vector3.new(spot.x, floor + 10, spot.z + 3)
end

-- Cette méthode permet de trouver la carte posée par le serveur, et d'y superposer les quatre visages ; elle peut arriver après nous.
local function findCard()
	if card and card.part.Parent then
		return
	end
	card, shownFace = nil, nil
	if clock < lookAgain then
		return
	end
	lookAgain = clock + 1
	local world = workspace:FindFirstChild("World")
	local model = world and world:FindFirstChild("Whale", true)
	local part = model and model:FindFirstChild("Card") :: BasePart?
	if not part then
		return
	end
	local print
	for _, item in part:GetChildren() do
		if item:IsA("Decal") and item.Face == Enum.NormalId.Back then
			print = item
		end
	end
	if not print then
		return
	end
	-- Des ImageLabel, et non d'autres Decal : eux seuls disent s'ils sont chargés
	local canvas = Paper.canvas(part, Enum.NormalId.Back, 1, 1)
	canvas.Name, canvas.CanvasSize, canvas.LightInfluence = "Faces", PIXELS, 1
	local faces = {}
	for order, face in FACES do
		faces[face] = Paper.image(canvas, "abysses/baleine_" .. face, order)
		faces[face].Visible = false
	end
	card = { part = part, home = part.CFrame, size = part.Size, print = print, faces = faces }
end

-- Cette méthode permet de lui donner un visage, et de tenir le suivant prêt si le joueur est là ; renvoie celui qu'on voit : l'ancien, tant que l'image
-- du nouveau n'est pas arrivée. Sans lui, on verrait son corps nu.
local function setFace(wanted: string, isNear: boolean): string
	local faces = card.faces
	if shownFace ~= wanted and faces[wanted].IsLoaded ~= false then
		shownFace = wanted
		-- La nôtre est là : celle du serveur se cache dessous
		card.print.Transparency = 1
	end
	local ready = if isNear then WhalePoses.nextFace(wanted) else nil
	for name, label in faces do
		local isShown = name == shownFace
		local isVisible = isShown or name == wanted or name == ready
		if label.Visible ~= isVisible then
			label.Visible = isVisible
		end
		local veil = if isShown then 0 else READY
		if label.ImageTransparency ~= veil then
			label.ImageTransparency = veil
		end
	end
	return shownFace or "repos"
end

-- Cette méthode permet de poser un rond de son visage : (`x`, `y`) son milieu et `radius` son rayon, en pixels de l'image ; `layer` : son rang devant elle.
local function placeDisc(disc: Part, frame: CFrame, size: Vector3, x: number, y: number, radius: number, layer: number)
	local wide = radius * 2 / PIXELS.X * card.size.X
	if math.abs(disc.Size.Y - wide) > 0.01 then
		disc.Size = Vector3.new(0.1, wide, wide)
	end
	local at = Vector3.new((x / PIXELS.X - 0.5) * size.X, (0.5 - y / PIXELS.Y) * size.Y, FRONT + layer * STEP)
	move(disc, frame * CFrame.new(at) * ModelKit.FORWARD)
	disc.Parent = extras
end

-- Cette méthode permet de ranger des ronds qui ne servent plus.
local function hide(discs)
	for _, group in discs do
		for _, disc in group do
			disc.Parent = nil
		end
	end
end

-- Cette méthode permet de tourner ses yeux vers `at`, ce qui la chatouille : tout près de son nez, elle louche pour de vrai.
local function drawEyes(face: string, frame: CFrame, size: Vector3, at: Vector3?)
	local radius = PUPIL[face]
	if not radius then
		hide(eyes)
		return
	end
	for index, eye in EYES do
		local x, y, white = eye[1], eye[2], eye[3]
		local dx, dy = 0, 0
		if at then
			local middle = frame * Vector3.new((x / PIXELS.X - 0.5) * size.X, (0.5 - y / PIXELS.Y) * size.Y, 0)
			-- Un peu vers son nez, en plus : elle louche même quand il est loin
			local inward = if index == 1 then CROSSED else -CROSSED
			dx, dy = WhalePoses.look(at.X - middle.X + inward, middle.Y - at.Y, white - radius - 5)
		end
		local made = eyes[index]
		placeDisc(made.white, frame, size, x, y, white, 0)
		placeDisc(made.pupil, frame, size, x + dx, y + dy, radius, 1)
		placeDisc(made.shine, frame, size, x + dx - radius * 0.35, y + dy - radius * 0.35, radius * 0.32, 2)
	end
end

-- Cette méthode permet de gonfler ses joues, à la taille `scale`.
local function drawCheeks(face: string, frame: CFrame, size: Vector3, scale: number)
	if face ~= "gonfle" then
		hide(cheeks)
		return
	end
	for index, cheek in CHEEKS do
		local x, y, radius = cheek[1], cheek[2], cheek[3] * scale
		local made = cheeks[index]
		placeDisc(made.rim, frame, size, x, y, radius + 13, 3)
		placeDisc(made.fill, frame, size, x, y, radius, 4)
		placeDisc(made.shine, frame, size, x - radius * 0.42, y - radius * 0.44, radius * 0.17, 5)
	end
end

-- Cette méthode permet de lui faire tenir son mouchoir devant le nez, à la taille `scale` ; 0 : rangé.
local function drawTissue(frame: CFrame, size: Vector3, scale: number)
	if scale <= 0.01 then
		tissue.model.Parent = nil
		return
	end
	local at = frame
		* CFrame.new((NOSE[1] / PIXELS.X - 0.5) * size.X, (0.5 - NOSE[2] / PIXELS.Y) * size.Y - 1.5, 2.4)
		* CFrame.Angles(0, 0, 0.05 * math.sin(clock * 5))
	MoveKit.place(tissue, at, scale)
	tissue.model.Parent = extras
end

-- Cette méthode permet de faire onduler le bord de la langue, vers la gueule ; `air` : de 0 (à plat, tout est rangé) à 1.
local function drawLips(air: number)
	if air <= 0 then
		lipFolder.Parent = nil
		return
	end
	lipFolder.Parent = workspace
	for _, lip in lips do
		local wave = math.max(math.sin(lip.far * 0.36 + clock * 9), 0)
		local y = floor - lip.tall / 2 + (0.5 + 1.9 * air) * wave
		for _, piece in lip.kit.pieces do
			move(piece.part, CFrame.new(lip.x, y, lip.z))
		end
	end
end

-- Cette méthode permet de tirer des traits de vent vers sa gueule pendant l'annonce ; `count` : combien, 0 pour les ranger.
local function drawWind(count: number, age: number)
	local mouth = WhaleView.mouth() - Vector3.new(0, 4, 0)
	for index, kit in winds do
		local phase = age / WIND_SECONDS + index * 0.618
		local turn, t = math.floor(phase), phase % 1
		if index > count or t > 0.94 then
			kit.model.Parent = nil
			continue
		end
		-- Chaque passage part d'ailleurs, de part et d'autre de la page
		local seed = (index * 0.618 + turn * 0.377) % 1
		local side = if (index + turn) % 2 == 0 then 1 else -1
		local from =
			Vector3.new(mouth.X + side * (8 + 34 * seed), floor + 3 + 9 * ((seed * 7) % 1), mouth.Z + 34 + 26 * seed)
		-- Il se courbe vers la gueule, aspiré de plus en plus vite
		local bend = from:Lerp(mouth, 0.55) + Vector3.new(side * 7, 3, 0)
		local u = t ^ 1.7
		local at = from:Lerp(bend, u):Lerp(bend:Lerp(mouth, u), u)
		local way = (bend - from):Lerp(mouth - bend, u)
		-- Il naît fin, s'étire, et disparaît dans la gueule
		local size = math.min(t * 6, (1 - t) * 4, 1) * MoveKit.slim(at)
		MoveKit.place(kit, CFrame.lookAt(at, at + way), math.max(size, 0.05), 1 + u)
		kit.model.Parent = extras
	end
end

-- Cette méthode permet de souffler les nuages de l'éternuement, bas et de part et d'autre : le joueur reste visible.
local function drawPuffs()
	local mouth = WhaleView.mouth()
	for _, puff in puffs do
		local t = if sneezed then (sneezed - puff.late) / 0.75 else 1
		if t <= 0 or t >= 1 then
			puff.kit.model.Parent = nil
			continue
		end
		local out = 1 - (1 - t) ^ 3
		local at = mouth + Vector3.new(puff.side * 40 * out, -8 + 5 * out, 20 * out * (1 - 0.4 * math.abs(puff.side)))
		MoveKit.place(puff.kit, CFrame.new(at), math.max((5 + 8 * out) * math.min((1 - t) * 2.5, 1), 0.05))
		puff.kit.model.Parent = extras
	end
end

-- Cette méthode permet de poser un mot à côté d'elle, jamais au milieu de l'écran : hors de vue, il tient au bord, de son côté. `count` : lettres dites,
-- `top` : bas des jauges (pixels), `size` : sa taille, `shake` : son tremblement.
local function placeWord(word, count: number, top: number, size: number, shake: number)
	local camera = workspace.CurrentCamera
	local view = camera.ViewportSize
	-- Entre les boutons et le milieu : sur un petit écran, il rapetisse pour y tenir
	local edge, middle = math.max(view.X * EDGE, BUTTONS), view.X * (0.5 - MIDDLE)
	local tall = math.min(math.clamp(view.Y * word.tall, 34, 150), (middle - edge) / word.width) * size
	local half = Vector2.new(word.width * tall / 2, tall * 0.6)
	local spots = {}
	for index, side in { -1, 1 } do
		local at = Vector3.new(spot.x + side * spot.wide * 0.54, floor + spot.tall * 0.62, spot.z)
		local point = camera:WorldToViewportPoint(at)
		if point.Z > 0 then
			spots[index] = Vector2.new(point.X, point.Y)
		else
			local isRight = (at - camera.CFrame.Position):Dot(camera.CFrame.RightVector) > 0
			spots[index] = Vector2.new(if isRight then view.X * 2 else -view.X, view.Y * 0.3)
		end
	end
	-- Il garde son côté tant qu'il se lit
	if not word.side then
		local left = spots[1].X
		word.side = if left > 0 and left < view.X * 0.62 then 1 else 2
		if spots[2].X < 0 then
			word.side = 1
		end
	end
	-- Chacun sa moitié d'écran : le joueur est au milieu, en vol comme au sol
	local out, inner = edge + half.X, middle - half.X
	local x = math.clamp(spots[1].X, math.min(out, inner), inner)
	if word.side == 2 then
		x = math.clamp(spots[2].X, view.X - inner, math.max(view.X - out, view.X - inner))
	end
	local y = math.clamp(spots[word.side].Y, top + half.Y, math.max(view.Y * 0.4, top + half.Y))
	word.frame.Position = UDim2.fromOffset(x, y)
	word.scale.Scale = tall / EM
	word.frame.Visible = true
	for index, letter in word.letters do
		local label = letter.label
		label.Visible = index <= count
		if index <= count then
			local beat = math.sin(clock * 34 + index * 1.9) * shake
			-- Les lettres dansent, chacune un peu de travers
			label.Position = UDim2.fromOffset(
				(letter.at - word.width / 2) * EM,
				((if index % 2 == 0 then -0.06 else 0.05) + beat * 0.05) * EM
			)
			label.Rotation = (if index % 2 == 0 then 6 else -5) + beat * 4
		end
	end
end

-- Cette méthode permet d'effacer un mot.
local function hideWord(word)
	word.frame.Visible, word.side = false, nil
end

-- Cette méthode permet de commencer l'annonce lorsque le serveur la lance.
function WhaleView.onWarn(event)
	if isBuilt then
		warn = { age = 0, seconds = event.seconds, breath = 0, isTold = false }
		sneezed, calmed = nil, nil
	end
end

-- Cette méthode permet de savoir si elle inspire : le reste lui laisse la vedette.
function WhaleView.isWarning(): boolean
	return warn ~= nil
end

-- Cette méthode permet de la faire éternuer, que le joueur s'envole ou non ; `isNear` : il est dans la zone, il la voit et l'entend.
function WhaleView.onSneeze(isNear: boolean)
	if not isBuilt then
		return
	end
	warn, sneezed, calmed = nil, 0, 0
	if not isNear then
		return
	end
	Audio.play("bass", 0.75)
	Audio.play("splash")
	local mouth = WhaleView.mouth()
	for index = 1, 10 do
		local side = (index - 5.5) / 5
		local goal = Vector3.new(mouth.X + side * 38, floor + 0.6, mouth.Z + 16 + 9 * (index % 3))
		Effects.drop(mouth, function()
			return goal
		end, if index % 3 == 0 then SNOT else WATER, 0.6 + 0.04 * (index % 4), 6 + index % 3 * 2, 1.5)
	end
end

-- Cette méthode permet de suivre l'annonce : elle s'arrête d'elle-même dès que l'humeur de la baleine n'en est plus une (KO, zone quittée).
local function followWarn(dt: number, mood: string, isNear: boolean)
	if not warn then
		return
	end
	warn.age += dt
	warn.isTold = warn.isTold or mood == "warn"
	-- L'attribut suit l'événement d'un rien
	if mood ~= "warn" and (warn.isTold or warn.age > 0.5) then
		warn = nil
		return
	end
	local breath = WhalePoses.breath(warn.age, warn.seconds)
	if breath > warn.breath then
		warn.breath = breath
		if isNear then
			Audio.play("rise", ({ 0.75, 0.95, 1.2 })[breath])
		end
	end
end

-- Cette méthode permet d'écrire ce qu'elle dit ; rien si un écran est ouvert par-dessus le jeu.
local function drawWords(top: number, canSpeak: boolean)
	if warn and canSpeak then
		local breath = warn.breath
		local fresh = math.clamp((warn.age - WhalePoses.BREATHS[math.max(breath, 1)] * warn.seconds) / 0.18, 0, 1)
		local pop = 0.86 + 0.09 * breath + 0.18 * math.sin(fresh * math.pi)
		placeWord(words.warn, SAID[math.max(breath, 1)], top, pop, WhalePoses.air(warn.age, warn.seconds) ^ 2)
	else
		hideWord(words.warn)
	end
	if sneezed and sneezed < SHOUT and canSpeak then
		local grow = math.min(sneezed / 0.1, 1)
		local left = math.clamp((SHOUT - sneezed) / 0.16, 0, 1)
		local size = math.max((grow + 0.3 * math.sin(grow * math.pi)) * left, 0.05)
		placeWord(words.sneeze, #WORDS.sneeze.letters, top, size, math.max(1 - sneezed * 2, 0))
	else
		hideWord(words.sneeze)
	end
end

-- Cette méthode permet de la faire vivre à chaque image. `mood`, `tickle` et `need` : les attributs `WhaleMood`, `Tickle` et `TickleNeed` ; `from` : le joueur ; `top` : bas des jauges, en
-- pixels ; `isBusy` : un écran est ouvert.
function WhaleView.step(
	dt: number,
	mood: string?,
	tickle: number?,
	need: number?,
	from: Vector3?,
	top: number,
	isBusy: boolean
)
	if not isBuilt then
		return
	end
	clock += dt
	local now = mood or "rest"
	local isNear = from ~= nil and Layout.zoneAt(from.X, from.Z) == ZONE
	followWarn(dt, now, isNear)
	if sneezed then
		sneezed += dt
	end
	-- Sans éternuement vu (il arrive en plein calme), elle est déjà mouchée
	calmed = if calmed and (now == "calm" or calmed < WhalePoses.SNEEZE) then calmed + dt else nil
	if sneezed and not calmed and sneezed > WhalePoses.SNEEZE then
		sneezed = nil
	end
	-- L'événement précède l'attribut : elle prend tout de suite sa tête d'annonce
	local shown = if warn then "warn" elseif now == "warn" then "puff" else now
	findCard()
	if card then
		local face = setFace(WhalePoses.face(shown, sneezed), isNear)
		local pose = WhalePoses.pose(
			shown,
			clock,
			warn and warn.age,
			if warn then warn.seconds else 1,
			sneezed,
			calmed,
			(tickle or 0) / (need or Balance.sneeze.drawings)
		)
		if isNear or warn or sneezed then
			local size = Vector3.new(card.size.X * pose.wide, card.size.Y * pose.tall, card.size.Z)
			local home = card.home.Position
			local at = CFrame.new(home.X + pose.side, floor + (home.Y - floor) * pose.tall, home.Z + pose.push)
			if (card.part.Size - size).Magnitude > 0.01 then
				card.part.Size = size
			end
			move(card.part, at)
			drawEyes(face, at, size, from)
			drawCheeks(face, at, size, pose.cheeks)
			drawTissue(at, size, if calmed then WhalePoses.tissue(calmed) else 0)
			card.isStill = false
		elseif not card.isStill then
			-- De loin, seul son visage change
			card.isStill = true
			card.part.Size, card.part.CFrame = card.size, card.home
			hide(eyes)
			hide(cheeks)
			drawTissue(card.home, card.size, 0)
		end
	end
	local air = if warn and isNear then WhalePoses.air(warn.age, warn.seconds) else 0
	drawLips(air)
	drawWind(if air > 0 then WINDS[math.max(warn.breath, 1)] else 0, if warn then warn.age else 0)
	drawPuffs()
	drawWords(top, isNear and not isBusy)
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(parts)
		table.clear(frames)
	end
end

return WhaleView
