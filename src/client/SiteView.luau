-- Les bâtiments de la cité du ciel qu'on peint du dehors (docs/design/ciel.md, parties 3 et 5) : le haricot, au milieu de la ville, puis le moulin, le
-- phare et le beffroi, des images dressées face à la caméra. La couleur monte de bas en haut avec l'encre versée ; la troupe y grimpe ; un étage plein se
-- fête. Le haricot pousse à chaque poussée finie, jusque dans les nuages. Fini, un bâtiment s'anime : les ailes tournent, le phare éclaire l'orage, la
-- cloche balance. Tant que la cité est fermée, des barricades gardent la plante, avec le nombre de gribouillis à trouver.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Balance = require(Shared:WaitForChild("Balance"))
local Castle = require(Shared:WaitForChild("Castle"))
local City = require(Shared:WaitForChild("City"))
local Framing = require(Shared:WaitForChild("Framing"))
local Layout = require(Shared:WaitForChild("Layout"))
local Loft = require(Shared:WaitForChild("Loft"))
local CardModel = require(Shared:WaitForChild("Models"):WaitForChild("CardModel"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Sky = require(Shared:WaitForChild("Sky"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local GearView = require(script.Parent:WaitForChild("GearView"))
local InkSign = require(script.Parent:WaitForChild("InkSign"))
local PaintCard = require(script.Parent:WaitForChild("PaintCard"))
local RoofView = require(script.Parent:WaitForChild("RoofView"))
local StormView = require(script.Parent:WaitForChild("StormView"))
local WakeView = require(script.Parent:WaitForChild("WakeView"))
local TroopView = require(script.Parent:WaitForChild("TroopView"))
local ZoneView = require(script.Parent:WaitForChild("ZoneView"))

local SiteView = {}
local player = Players.LocalPlayer

local WHITE, INK, GOLD = Color3.fromRGB(250, 250, 252), ModelKit.INK, ModelKit.GOLD
local GREEN, SOIL = Color3.fromRGB(75, 200, 75), Color3.fromRGB(150, 98, 60)
-- Hauteur de la plante : le petit plant, puis après chaque poussée ; elle grandit en tant de secondes. Avant la dernière, il s'en faut d'un bon tiers pour
-- qu'elle atteigne le nuage (shared/Loft) : on voit qu'il manque de la tige
local TALL = { 5, 11, 17, Loft.TOP }
local GROW = 1.1
-- La tige : longueur d'un morceau, rayon en bas et en haut, et son ondulation
local PIECE, THICK, THIN, SWAY = 6, 1.7, 0.9, 1.2
-- Une feuille : son image, sa largeur, et son milieu à tant de studs de la tige ; la jeune plante, avant sa première poussée ; une barricade
local LEAF = { image = "cite/haricot_feuille", width = 7, out = 3.8 }
local PLANT, PLANT_WIDTH = "cite/haricot_plant", 5
local FENCE, FENCE_WIDTH = "cite/haricot_barricade", 12
-- Les bâtiments : image, largeur, couleur de leurs éclats ; `rider` : ce qui bouge dessus une fois fini, accroché au pixel `at` ; `lamp` : d'où part le
-- faisceau du phare
local STYLES = {
	mill = {
		image = "cite/moulin",
		width = 16,
		tint = Color3.fromRGB(255, 94, 94),
		rider = { image = "cite/moulin_ailes", width = 22, at = { 256, 192 }, ahead = 1.2 },
	},
	light = { image = "cite/phare", width = 16.4, tint = Color3.fromRGB(255, 184, 0), lamp = { 216, 251 } },
	bell = {
		image = "cite/beffroi",
		width = 16.4,
		tint = Color3.fromRGB(143, 91, 255),
		-- Pendue par le haut : tant de studs de son accroche à son milieu
		rider = { image = "cite/beffroi_cloche", width = 7.9, at = { 216, 202 }, ahead = 0.8, hang = 3.6 },
	},
}
-- La marge sous un bâtiment passe sous terre ; ses pièces reculent d'autant derrière l'image, pour que ce qui bouge reste devant
local SINK, DEEP = 0.6, 12
-- Tours d'ailes par seconde ; balancement de la cloche : battements par seconde, et angle ; tout s'arrête de bouger au-delà de tant de studs
local SPIN, SWING, SWAY_ANGLE, SEEN = 0.16, 0.36, 0.3, 420
-- Vitesse à laquelle un bâtiment se tourne vers la caméra
local TURN_SPEED = 7
-- Les collines et les plaines du lointain plus au nord que `HILLS` se verraient de la cité ; elle commence plus au nord que `CITY`
local HILLS, CITY = -338, -400
-- Là-haut, le bout de la tige commence à tant de studs sous le sol de l'île
local TIP_LOW = 9
-- Une image qui va servir est déjà là, presque invisible : sans cela, les ailes finies arrivaient floues
local READY = 0.985
-- Les petites maisons : leur largeur ; en prenant leurs couleurs, elles sautent, l'une après l'autre, d'autant de studs ; au-delà de `SEEN`, elles ne se
-- tournent plus vers la caméra
local HOUSE_WIDE, HOUSE_HOP, HOUSE_GAP, HOUSE_HIGH = 9, 0.5, 0.12, 5
-- Une maison ne peut cacher son joueur que s'il est à moins de tant de studs d'elle : la caméra recule de 60 au plus
local SCREENS = 60
-- Du milieu du corps à la tête, ou aux pieds
local TALL_BODY = 3
-- Le faisceau du phare : de combien il entre dans le nuage, sa largeur au bout, son épaisseur, sa couleur
local BEAM_IN, BEAM_WIDE, BEAM_THICK, BEAM_COLOR = 6, 10, 0.4, Color3.fromRGB(255, 236, 150)
-- Part du chemin que fait la couleur montrée vers la vraie, par seconde ; sans coup de pinceau, la troupe redescend au bout de tant de secondes
local PACE, IDLE, CHEER = 7, 0.9, 1.6
-- La pancarte se lit à moins de tant de studs du bâtiment, et se tient à tant de studs de son flanc : plus près, il la cacherait à moitié sur un téléphone
local NEAR, SIDE = 46, 2.5

local folder = Instance.new("Folder")
folder.Name = "Sites"
-- Ce qu'on ne voit que de la ville, et ce qu'on ne voit que de la cité (Loft.isAloft)
local town, city = Instance.new("Folder"), Instance.new("Folder")
town.Name, city.Name = "Town", "City"
local isAloft: boolean? = nil
local clock, nextDrop = 0, 0
-- [bâtiment] = { site, floor (hauteur du sol), shown : part montrée, floors, sign, paintedAt, cheerUntil }
local sites: { [string]: any } = {}
local bean = {
	pieces = {},
	tip = nil :: Model?,
	plant = nil :: any,
	tall = 0,
	goal = 0,
	from = 0,
	age = math.huge,
	fence = nil :: Model?,
}
local beam: Part? = nil
-- Les petites maisons : { spot, part, prints, at, turn, isPainted, hopAt } ; angle trop petit pour en tourner une
local houses: { any } = {}
local STILL = math.rad(0.5)
-- Ce qui s'efface en ville ou au ciel ; le monde arrive morceau par morceau : pendant les premières secondes, on repasse dessus
local worlds: { any } = {}
local LOADING, nextLook = 30, 0
local state: City.State = City.new()
local known: string? = nil
local isKnown = false
-- Après un départ d'essai, tout se pose sans fête jusqu'à cet instant : l'annonce arrive avant la nouvelle cité, ou après, selon les fois
local quietUntil = 0
local QUIET = 2

-- Cette méthode permet de donner à une image qui n'a que deux états sa version au trait ou en couleur.
local function paintPrint(print: Decal, image: string, isPainted: boolean)
	print.Texture = Art.id(image .. (if isPainted then "_rempli" else "_trait"))
end

-- Cette méthode permet de donner sa couleur à un morceau de tige et à sa feuille.
local function paintStalk(piece, isGreen: boolean)
	piece.isGreen = isGreen
	piece.kit.pieces[1].part.Color = if isGreen then GREEN else WHITE
	for _, print in piece.prints do
		paintPrint(print, LEAF.image, isGreen)
	end
end

-- Cette méthode permet de bâtir un morceau de tige et sa feuille, à la hauteur `index` d'une tige haute de `tall`, au trait.
local function newStalk(index: number, x: number, floor: number, z: number, tall: number)
	local part = math.min((index - 1) * PIECE / tall, 1)
	local radius = THICK + (THIN - THICK) * part
	local at = Vector3.new(
		x + math.sin(index * 0.7) * SWAY,
		floor + (index - 0.5) * PIECE,
		z + math.cos(index * 0.9) * SWAY - SWAY
	)
	local kit = ModelKit.new("Stalk")
	kit:add({
		shape = "tube",
		size = Vector3.new(PIECE + 0.6, radius * 2, radius * 2),
		at = CFrame.new(at) * ModelKit.UPRIGHT,
		color = WHITE,
		outline = 0.25,
		name = "Stem",
	})
	-- Une fois à droite, une fois à gauche, et jamais toutes dans le même plan : d'où qu'on regarde, on en voit
	local side = if index % 2 == 0 then -1 else 1
	local name = LEAF.image .. "_trait"
	local leafTall = CardModel.measure(name, LEAF.width)
	local leaf = Paper.part("Leaf", Vector3.new(LEAF.width, leafTall, 0.05))
	leaf.CFrame = CFrame.new(at + Vector3.new(0, 1.2, 0))
		* CFrame.Angles(0, (index % 3 - 1) * 0.6, 0)
		* CFrame.new(side * LEAF.out, 0, 0)
	local prints = {}
	-- Le dernier morceau finit dans le nuage : sa feuille en dépasserait
	local isLeafy = index * PIECE <= tall
	local faces: { Enum.NormalId } = if isLeafy then { Enum.NormalId.Back, Enum.NormalId.Front } else {}
	for _, face in faces do
		local print = CardModel.print(leaf, face, name)
		-- Elle tient à la tige par le bout gauche de son image ; à gauche de la tige, ou vue de dos, l'image se retourne
		if (side < 0) == (face == Enum.NormalId.Back) then
			local size = Art.size(name)
			Paper.crop(print, name, { 0, 0, size.X, size.Y }, true)
		end
		table.insert(prints, print)
	end
	leaf.Parent = if isLeafy then kit.model else nil
	return { kit = kit, prints = prints, low = (index - 1) * PIECE, isGreen = false, isSeen = false }
end

-- Cette méthode permet de dresser, là-haut, le bout de la tige : il monte de tout en bas, le long du bord de l'île, et dépasse des nuages.
local function buildTip(): Model
	local tip, floor = Sky.TIP, Sky.Y - TIP_LOW
	local model = Instance.new("Model")
	model.Name = "Tip"
	local kit = ModelKit.new("Stem")
	kit:add({
		shape = "tube",
		size = Vector3.new(floor, THICK * 2, THICK * 2),
		at = CFrame.new(tip.x, floor / 2, tip.z - SWAY) * ModelKit.UPRIGHT,
		color = GREEN,
		outline = 0.25,
		name = "Stem",
	})
	kit.model.Parent = model
	for index = 1, math.ceil((TIP_LOW + tip.tall) / PIECE) do
		local piece = newStalk(index, tip.x, floor, tip.z, TIP_LOW + tip.tall)
		paintStalk(piece, true)
		piece.kit.model.Parent = model
	end
	-- Son bout est rond
	local last = math.ceil((TIP_LOW + tip.tall) / PIECE)
	kit:add({
		shape = "ball",
		size = Vector3.one * THIN * 2,
		at = CFrame.new(
			tip.x + math.sin(last * 0.7) * SWAY,
			floor + last * PIECE + 0.3,
			tip.z + math.cos(last * 0.9) * SWAY - SWAY
		),
		color = GREEN,
		outline = 0.25,
		name = "Bud",
	})
	return model
end

-- Cette méthode permet de planter le haricot : son carré de terre, la jeune plante, et tous les morceaux de sa tige, qu'elle n'a pas encore.
local function buildBean()
	local site = Sky.SITES.bean
	local floor = Layout.floorAt(site.x, site.z)
	local kit = ModelKit.new("BeanBed")
	kit:add({
		shape = "box",
		size = Vector3.new(site.halfX * 2, 0.5, site.halfZ * 2),
		at = CFrame.new(site.x, floor + 0.2, site.z),
		color = SOIL,
		outline = 0.25,
		name = "Soil",
	})
	kit.model.Parent = town
	bean.plant = PaintCard.new(town, PLANT, PLANT_WIDTH)
	bean.plantAt = CFrame.new(site.x, floor + 0.2 + bean.plant.height / 2, site.z + 1)
	for index = 1, math.ceil(Loft.TOP / PIECE) do
		bean.pieces[index] = newStalk(index, site.x, floor, site.z, Loft.TOP)
	end
	bean.tip = buildTip()
end

-- Cette méthode permet de dresser les barricades autour de la plante, et le nombre de gribouillis à trouver ; elles arrêtent le joueur, chez lui seulement.
local function buildFence(): Model
	local site = Sky.SITES.bean
	local floor = Layout.floorAt(site.x, site.z)
	local kit = ModelKit.new("BeanFence")
	local reach = site.halfX + 1.2
	for turn = 0, 3 do
		local at = CFrame.new(site.x, floor, site.z) * CFrame.Angles(0, turn * math.pi / 2, 0) * CFrame.new(0, 0, reach)
		local tall, lift = CardModel.measure(FENCE, FENCE_WIDTH)
		local plank = Paper.part("Fence", Vector3.new(FENCE_WIDTH, tall, 0.05))
		plank.CFrame = at * CFrame.new(0, lift, 0)
		CardModel.print(plank, Enum.NormalId.Back, FENCE)
		CardModel.print(plank, Enum.NormalId.Front, FENCE)
		plank.Parent = kit.model
		kit:add({
			shape = "box",
			size = Vector3.new(reach * 2, 9, 0.8),
			at = at * CFrame.new(0, 4.5, 0),
			color = INK,
			transparency = 1,
			collide = true,
			name = "Stop",
		})
	end
	local board = kit:add({
		shape = "box",
		size = Vector3.new(3.8, 2.8, 0.3),
		at = CFrame.new(site.x, floor + 3.1, site.z + reach + 0.4),
		color = GOLD,
		outline = 0.25,
		name = "Board",
	})
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.LuckiestGuy
	label.TextScaled = true
	label.TextColor3 = INK
	label.Text = tostring(Sky.NEED)
	label.Parent = gui
	gui.Parent = board
	kit.model.Parent = town
	return kit.model
end

-- Cette méthode permet de dresser un bâtiment, au trait, et ce qui bougera dessus.
local function buildSite(style, site, floor: number)
	local card = PaintCard.new(city, style.image, style.width, DEEP)
	local built: any = {
		card = card,
		at = Vector3.new(site.x, floor - SINK + card.height / 2, site.z),
		-- Hauteur du dessin : la troupe et l'encre suivent la couleur
		tall = card.height * card.tall,
		turn = nil,
	}
	local rider = style.rider
	if rider then
		local name = rider.image .. "_trait"
		local part = Paper.part("Rider", Vector3.new(rider.width, CardModel.measure(name, rider.width), 0.05))
		-- Ses deux images, au trait puis en couleur, toujours là toutes les deux
		local prints = {}
		for index, version in { "_trait", "_rempli" } do
			prints[index] = CardModel.print(part, Enum.NormalId.Back, rider.image .. version, nil, index)
			prints[index].Transparency = if index == 1 then 0 else READY
		end
		built.rider = { part = part, prints = prints, isPainted = false, age = 0 }
		part.Parent = city
	end
	if style.lamp then
		-- Une cale : fine à la lampe, large au bout
		local part = Paper.part("Beam", Vector3.one)
		part.Shape, part.Color, part.Material = Enum.PartType.Wedge, BEAM_COLOR, Enum.Material.Neon
		part.Transparency = 0.72
		beam = part
	end
	return built
end

-- Cette méthode permet de bâtir les petites maisons, au trait.
local function buildHouses()
	for index, spot in Sky.HOUSES do
		local image = "cite/maison_" .. spot.kind
		local line = image .. "_trait"
		local tall, lift = CardModel.measure(line, HOUSE_WIDE)
		local part = Paper.part("House", Vector3.new(HOUSE_WIDE, tall, 0.05))
		local prints = {}
		for order, version in { "_trait", "_rempli" } do
			local name = image .. version
			local print = CardModel.print(part, Enum.NormalId.Back, name, nil, order)
			if index % 2 == 0 then
				local size = Art.size(name)
				Paper.crop(print, name, { 0, 0, size.X, size.Y }, true)
			end
			prints[order] = print
		end
		part.Parent = city
		houses[index] = {
			spot = spot,
			part = part,
			prints = prints,
			at = Vector3.new(spot.x, Layout.floorAt(spot.x, spot.z) + lift, spot.z),
			turn = nil,
			isPainted = nil,
			-- Instant de son saut ; passé, elle ne bouge plus
			hopAt = -math.huge,
		}
		-- Devant le moulin, l'une d'elles se dressait entre la caméra et son joueur, qui peignait sans se voir
		local foot = Vector3.new(spot.x, Layout.floorAt(spot.x, spot.z), spot.z)
		RoofView.watch(`house{index}`, function()
			return prints
		end, function(eye: Vector3, body: Vector3, wasAway: boolean)
			if (foot - body).Magnitude > SCREENS or (eye - body).Magnitude < (eye - foot).Magnitude then
				return false
			end
			local camera = workspace.CurrentCamera
			local view = Framing.view(camera.CFrame, camera.FieldOfView, 1, body)
			-- D'un étage du château, il la regarde de haut : elle ne lui cache rien
			return Framing.isLevel(view, foot, tall, TALL_BODY)
				and Framing.hides(view, foot, HOUSE_WIDE / 2 + (if wasAway then 1 else 0), tall)
		end)
	end
end

-- Cette méthode permet de faire sauter de joie toutes les maisons peintes, du sud au nord : le château se réveille.
local function cheerHouses()
	for _, house in houses do
		if house.isPainted then
			house.hopAt = clock + (Sky.START.z - house.spot.z) / 160
		end
	end
end

-- Cette méthode permet de savoir à quel lieu appartient une pièce du nord : "city", ce qui est bâti pour la cité ou en hauteur ; "far", les collines et les
-- plaines du lointain, qui n'existent que pour la ville ; nil, ce qu'on voit des deux : la mer de The Deep End va plus au nord que la cité ne commence.
local function placeOf(model: Instance, part: BasePart): string?
	if string.find(model.Name, Sky.ID, 1, true) == 1 or part.Position.Y > Sky.Y / 2 then
		return "city"
	end
	return if string.find(part.Name, "Horizon") == 1 or part.Name == "Plain" then "far" else nil
end

-- Cette méthode permet de trouver, dans le monde, ce qui ne se montre que d'en bas ou que d'en haut (`place` : voir placeOf) : les pièces plus au nord que
-- `edge`, et leurs images, sauf la page de la terrasse, dont CastleView s'occupe.
local function findNorth(edge: number, place: string): { Instance }
	local world, list = workspace:FindFirstChild("World"), {}
	for _, model in if world then world:GetChildren() else {} do
		for _, part in model:GetChildren() do
			if
				part:IsA("BasePart")
				and part.Position.Z < edge
				and not Castle.isTerracePage(part)
				and placeOf(model, part) == place
			then
				table.insert(list, part)
				for _, print in part:GetChildren() do
					table.insert(list, print)
				end
			end
		end
	end
	return list
end

-- Cette méthode permet de bâtir les quatre bâtiments lorsque le client démarre, s'il y a un ciel.
function SiteView.start()
	if not Sky.isOn() then
		return
	end
	buildBean()
	for id, site in Sky.SITES do
		local floor = Layout.floorAt(site.x, site.z)
		local style = (STYLES :: any)[id]
		sites[id] = {
			id = id,
			site = site,
			floor = floor,
			style = style,
			built = if style then buildSite(style, site, floor) else nil,
			shown = 0,
			floors = 0,
			sign = InkSign.new(folder, Balance.city.buildings[id].name, City.gift(id, 1)),
			paintedAt = -math.huge,
			cheerUntil = 0,
		}
	end
	buildHouses()
	WakeView.onWake = cheerHouses
	folder.Parent = workspace
	-- Les collines de l'horizon qui monteraient dans la cité font le lointain de la ville ; la cité entière, elle, ne se voit jamais de la ville, qui a son
	-- nuage et son petit château (client/LoftView)
	-- D'un coup : sous le nuage que l'on traverse, l'île doit être là avant qu'il ne s'ouvre
	local function never(): boolean
		return false
	end
	worlds[1] = RoofView.watch("skyHills", function()
		return findNorth(HILLS, "far")
	end, never, Loft.isAloft)
	worlds[2] = RoofView.watch(
		"skyWorld",
		function()
			return findNorth(CITY, "city")
		end,
		never,
		function(eye: Vector3)
			return not Loft.isAloft(eye)
		end
	)
end

-- Cette méthode permet de ne montrer que le côté où est la caméra : la plante en ville, les bâtiments et le bout de la tige là-haut.
local function stepAloft()
	local wanted = Loft.isAloft(workspace.CurrentCamera.CFrame.Position)
	if wanted ~= isAloft then
		isAloft = wanted
		town.Parent = if wanted then nil else folder
		city.Parent = if wanted then folder else nil
	end
end

-- Cette méthode permet de connaître la part peinte d'un bâtiment entier, tous étages compris, de 0 à 1.
local function partOf(id: string): number
	local floor, ink = City.next(state, id)
	local count = #Balance.city.buildings[id].floors
	return if floor and ink then (state[id].floors + state[id].spent / ink) / count else 1
end

-- Cette méthode permet de situer le haut de la couleur sur la plante, au-dessus du sol, pour une part peinte.
local function greenOf(part: number): number
	if part >= 1 then
		return Loft.TOP
	end
	local count = #Balance.city.buildings.bean.floors
	local at = part * count
	local floor = math.min(math.floor(at), count - 1)
	local low = if floor == 0 then 0 else TALL[floor]
	return low + (TALL[floor + 1] - low) * (at - floor)
end

-- Cette méthode permet de montrer la plante à sa hauteur, verte jusqu'à `green` ; seuls les morceaux qui changent sont touchés. Avant sa première poussée,
-- c'est une jeune plante qui dort.
local function drawBean(tall: number, green: number)
	local isYoung = tall <= TALL[1]
	if isYoung then
		PaintCard.set(bean.plant, bean.plantAt, math.clamp(green / TALL[1], 0, 1))
		bean.hasPlant = true
	elseif bean.hasPlant then
		bean.hasPlant = false
		for _, half in bean.plant.halves do
			half.part.Parent = nil
		end
		bean.plant.shown = -1
	end
	for index, piece in bean.pieces do
		local isSeen = not isYoung and piece.low < tall - 0.5
		local isGreen = piece.low + PIECE * 0.6 <= green or index == 1 and green > 1
		if piece.isSeen ~= isSeen then
			piece.isSeen = isSeen
			piece.kit.model.Parent = if isSeen then town else nil
		end
		if piece.isGreen ~= isGreen then
			paintStalk(piece, isGreen)
		end
	end
end

-- Cette méthode permet de tendre le faisceau du phare, de sa lampe à l'orage.
local function aimBeam(lamp: Vector3, isOn: boolean)
	local far = StormView.at() - lamp
	-- Il s'arrête au bord du nuage : jusqu'à son milieu, il délavait la moitié de son visage
	far = if far.Magnitude > 1 then far.Unit * math.max(far.Magnitude - StormView.SIZE.wide / 2 + BEAM_IN, 0) else far
	local part = beam :: Part
	if not isOn or far.Magnitude < 1 then
		part.Parent = nil
		return
	end
	-- La cale est un triangle rectangle : penchée de la moitié de son angle, elle vise juste par son milieu
	part.Size = Vector3.new(BEAM_THICK, BEAM_WIDE, far.Magnitude)
	part.CFrame = CFrame.lookAt(lamp, lamp + far)
		* CFrame.Angles(0, math.pi, 0)
		* CFrame.Angles(math.atan2(BEAM_WIDE, far.Magnitude) / 2, 0, 0)
		* CFrame.new(0, BEAM_WIDE / 2, far.Magnitude / 2)
	part.Parent = city
end

-- Cette méthode permet de tourner un bâtiment vers la caméra, d'y montrer sa couleur, et de faire bouger ce qui l'anime une fois fini.
local function drawSite(entry, dt: number)
	local built, style = entry.built, entry.style
	local card = built.card
	local camera = workspace.CurrentCamera.CFrame
	local isNear = (camera.Position - built.at).Magnitude < SEEN
	if not isNear and built.frame and card.shown == entry.shown then
		if style.lamp then
			aimBeam(built.at, false)
		end
		return
	end
	built.turn = Framing.swivel(camera, built.at, 0, built.turn, math.min(dt * TURN_SPEED, 1))
	built.frame = CFrame.new(built.at) * CFrame.Angles(0, built.turn, 0)
	PaintCard.set(card, built.frame, entry.shown)
	local isDone = entry.floors >= #Balance.city.buildings[entry.id].floors
	local rider = built.rider
	if rider then
		if rider.isPainted ~= isDone then
			rider.isPainted = isDone
			rider.prints[1].Transparency = if isDone then 1 else 0
			rider.prints[2].Transparency = if isDone then 0 else READY
		end
		-- Arrêtées, les ailes font une croix de travers, la cloche pend droit
		rider.age += if isDone then dt else 0
		local hang = style.rider.hang
		local roll = if hang
			then SWAY_ANGLE * math.sin(rider.age * SWING * math.pi * 2)
			else -rider.age * SPIN * math.pi * 2
		rider.part.CFrame = built.frame
			* PaintCard.spot(card, style.rider.at[1], style.rider.at[2], style.rider.ahead)
			* CFrame.Angles(0, 0, roll)
			* CFrame.new(0, -(hang or 0), 0)
	end
	if style.lamp then
		local lamp = (built.frame * PaintCard.spot(card, style.lamp[1], style.lamp[2], 0.5)).Position
		aimBeam(lamp, isDone and not StormView.isAway)
	end
end

-- Cette méthode permet de donner ses couleurs à une maison quand l'étage voisin est plein, et de la tourner vers la caméra.
local function stepHouses(dt: number)
	local camera = workspace.CurrentCamera.CFrame
	local fresh = 0
	for _, house in houses do
		local spot = house.spot
		local isPainted = state[spot.by].floors >= spot.floor
		if house.isPainted ~= isPainted then
			-- La première fois, et après un départ d'essai, sans fête
			if house.isPainted == false and isPainted and isKnown and clock >= quietUntil then
				house.hopAt = clock + 0.5 + fresh * HOUSE_GAP
				fresh += 1
				Effects.burst(house.at + Vector3.new(0, 4, 1), { GOLD, WHITE, GREEN }, 6, 7, 1.2)
			end
			house.isPainted = isPainted
			house.prints[1].Transparency = if isPainted then 1 else 0
			house.prints[2].Transparency = if isPainted then 0 else 1
			house.frame = nil
		end
		local age = clock - house.hopAt
		local isHopping = age >= 0 and age < HOUSE_HOP
		if house.frame and not isHopping and (camera.Position - house.at).Magnitude > SEEN then
			continue
		end
		local turn = Framing.swivel(camera, house.at, 0, house.turn, math.min(dt * TURN_SPEED, 1))
		if house.frame and not isHopping and not house.isAloft and math.abs(turn - house.shown) < STILL then
			house.turn = turn
			continue
		end
		local t = if isHopping then age / HOUSE_HOP else 0
		house.turn, house.shown, house.isAloft = turn, turn, isHopping
		house.frame = CFrame.new(house.at + Vector3.new(0, HOUSE_HIGH * 4 * t * (1 - t), 0)) * CFrame.Angles(0, turn, 0)
		house.part.CFrame = house.frame
	end
end

-- Cette méthode permet de fêter un étage plein : la plante bondit, la tour éclate de couleur, la troupe saute de joie.
local function celebrate(id: string, entry)
	entry.cheerUntil = clock + CHEER
	Audio.play("cheer")
	Audio.play("page")
	local tint = if entry.style then entry.style.tint else GREEN
	Effects.burst(Vector3.new(entry.site.x, entry.floor + 9, entry.site.z), { tint, GOLD, WHITE }, 26, 14, 1.5)
	TroopView.cheer(player.UserId, CHEER)
	if id == "bean" then
		bean.from, bean.goal, bean.age = bean.tall, TALL[math.min(entry.floors + 1, #TALL)], 0
		Audio.play("rise", 0.7)
	end
end

-- Cette méthode permet de relire la cité du joueur quand elle change ; la première fois, et après un départ d'essai, tout se pose sans fête.
local function refresh()
	local text = player:GetAttribute("City") :: string?
	if text == known and isKnown then
		return
	end
	known, state = text, City.read(text)
	local isQuiet = not isKnown or clock < quietUntil
	for id, entry in sites do
		local before = entry.floors
		entry.floors = state[id].floors
		if not isQuiet and entry.floors == before + 1 then
			celebrate(id, entry)
		elseif isQuiet or entry.floors ~= before then
			-- Tout autre écart se pose d'un coup, la hauteur de la plante comprise
			entry.shown = -1
			if id == "bean" then
				bean.tall = TALL[math.min(entry.floors + 1, #TALL)]
				bean.goal, bean.from, bean.age = bean.tall, bean.tall, math.huge
			end
		end
	end
	isKnown = text ~= nil
end

-- Cette méthode permet d'oublier la partie d'avant (départ d'essai).
function SiteView.forget()
	isKnown, quietUntil = false, clock + QUIET
end

-- Cette méthode permet de dire à la troupe où grimper : autour du bâtiment, du côté de son joueur, à la hauteur de la couleur, sans sortir de l'écran.
local function newWall(entry, root: BasePart)
	local site = entry.site
	local angle = math.atan2(root.Position.Z - site.z, root.Position.X - site.x)
	local wall = { isDone = false }
	-- Cette méthode permet de situer le n-ième de `count` gribouillis, au bord de la couleur, sur l'arc tourné vers son joueur.
	function wall.spot(index: number, count: number): Vector3
		local around = angle + (index - (count + 1) / 2) / math.max(count, 1) * math.pi * 1.3
		local high = if entry.built then entry.shown * entry.built.tall else greenOf(entry.shown)
		local radius = site.body + 1.2
		-- Deux rangs : à treize sur une tige, on ne verrait qu'eux
		local lift = math.clamp(high - 2.4, 0, 13) + (index % 2) * 2.2
		return Vector3.new(site.x + math.cos(around) * radius, entry.floor + lift, site.z + math.sin(around) * radius)
	end
	return wall
end

-- Cette méthode permet de montrer un coup de pinceau accepté par le serveur ; ceux du château : CastleView.
function SiteView.onCity(event)
	local entry = sites[event.id]
	if entry and event.result ~= "dry" then
		entry.paintedAt = clock
	end
end

-- Cette méthode permet de peindre à l'écran un bâtiment en cours : l'encre vole vers lui, la troupe grimpe, la pancarte dit ce qui manque.
local function stepSite(id: string, entry, dt: number, root: BasePart?, top: number)
	local part = partOf(id)
	if entry.shown < 0 then
		entry.shown = part
	elseif entry.shown ~= part then
		entry.shown += (part - entry.shown) * (1 - math.exp(-dt * PACE))
		entry.shown = if math.abs(part - entry.shown) < 0.0005 then part else entry.shown
	end
	if entry.built then
		drawSite(entry, dt)
	end
	local isBusy = root ~= nil and clock - entry.paintedAt < IDLE
	local floor, ink = City.next(state, id)
	local left: number? = nil
	local at = Vector3.zero
	if root then
		local site = entry.site
		local away = Vector3.new(root.Position.X - site.x, 0, root.Position.Z - site.z)
		local far = away.Magnitude
		local canPaint = id ~= "bean" or ZoneView.open()[Sky.ID] == true
		if floor and ink and canPaint and far < NEAR and math.abs(root.Position.Y - entry.floor) < 20 then
			left = ink - state[id].spent
		end
		-- À côté du bâtiment, un peu derrière : jamais entre le joueur et sa caméra
		local eye = workspace.CurrentCamera.CFrame
		local right = Vector3.new(eye.RightVector.X, 0, eye.RightVector.Z)
		right = if right.Magnitude > 0.01 then right.Unit else Vector3.xAxis
		at = Vector3.new(site.x, entry.floor + 9.5, site.z) + right * (site.body + SIDE)
		if isBusy and clock >= nextDrop then
			nextDrop = clock + 0.09
			local tint = if entry.style then entry.style.tint else GREEN
			local high = if entry.built then entry.shown * entry.built.tall else greenOf(entry.shown)
			local goal = Vector3.new(site.x, entry.floor + math.clamp(high, 1, 16), site.z)
				+ (if far > 0.1 then away.Unit * site.body else Vector3.zero)
			Effects.drop(GearView.potTop(player), function()
				return goal
			end, tint, 0.6, 4, 0.4)
			Audio.play("splash", 0.9 + 0.5 * part)
		end
		if isBusy and not entry.wall and not TroopView.wall then
			entry.wall = newWall(entry, root)
			TroopView.wall = entry.wall
		end
	end
	if entry.wall and not isBusy then
		if TroopView.wall == entry.wall then
			TroopView.wall = nil
		end
		entry.wall = nil
	end
	InkSign.set(entry.sign, dt, at, left, nil, top, floor and City.gift(id, floor), entry.site)
end

-- Cette méthode permet de faire vivre les bâtiments à chaque image ; `root` : le corps du joueur ; `top` : bas de la barre du haut, en pixels.
function SiteView.step(dt: number, root: BasePart?, top: number)
	if not Sky.isOn() then
		return
	end
	clock += dt
	if clock < LOADING and clock >= nextLook then
		nextLook = clock + 2
		for _, each in worlds do
			each.isStale = true
		end
	end
	stepAloft()
	refresh()
	stepHouses(dt)
	for id, entry in sites do
		stepSite(id, entry, dt, root, top)
	end
	-- La plante grandit, dépasse un peu, puis se pose
	if bean.age < GROW then
		bean.age += dt
		local t = math.min(bean.age / GROW, 1)
		local eased = 1 - (1 - t) ^ 3
		bean.tall = bean.from + (bean.goal - bean.from) * eased
	end
	drawBean(bean.tall, greenOf(sites.bean.shown));
	(bean.tip :: Model).Parent = if City.isDone(state, "bean") then city else nil
	local isClosed = player:GetAttribute("Zones") ~= nil and not ZoneView.open()[Sky.ID]
	if isClosed and not bean.fence then
		bean.fence = buildFence()
	elseif not isClosed and bean.fence then
		bean.fence:Destroy()
		bean.fence = nil
	end
end

-- Cette méthode permet de résumer les bâtiments, pour les essais.
function SiteView.state(): any
	local list: any = { bean = bean.tall, isFenced = bean.fence ~= nil }
	for id, entry in sites do
		list[id .. "Shown"], list[id .. "Floors"] = entry.shown, entry.floors
	end
	return list
end

return SiteView
