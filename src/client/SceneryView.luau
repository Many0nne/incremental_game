-- Décor à colorier, vu par son seul joueur : une silhouette de papier debout, la peinture qui monte, puis le vrai volume,
-- pour toujours, avec sa couleur qui déborde sur le sol. L'état vient du serveur (canal Scenery).
-- Un grand décor dit à quoi il sert (Balance.scenery, `does`) : de près avec son prix tant qu'il est au trait, sans lui une fois fini.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Balance = require(Shared:WaitForChild("Balance"))
local Framing = require(Shared:WaitForChild("Framing"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local PlaceModel = require(Shared:WaitForChild("Models"):WaitForChild("PlaceModel"))
local SceneryModel = require(Shared:WaitForChild("Models"):WaitForChild("SceneryModel"))
local Story = require(Shared:WaitForChild("Story"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local NearTag = require(script.Parent:WaitForChild("NearTag"))

local SceneryView = {
	-- Prévenu quand un élément prend sa couleur : son nom, et vrai s'il l'avait déjà au chargement
	onFinish = nil :: ((id: string, silent: boolean) -> ())?,
}

local GROW_SECONDS, SPILL_SECONDS, BOUNCE_SECONDS = 0.7, 1.6, 0.4
-- Une étiquette se lit en entier à cette distance du bord de l'élément (studs), et plus du tout à celle-ci : de la page, on n'en voit aucune.
-- Peindre l'élément la montre aussi, le temps de voir le nombre baisser
local TAG_NEAR, TAG_FAR, TAG_SECONDS = 4, 10, 2
-- Une fois fini, il faut être plus près pour relire à quoi il sert ; il le dit de lui-même, juste après avoir surgi, pendant tant de secondes
local DONE_NEAR, DONE_FAR, DONE_SECONDS = 2, 7, 6
-- Hauteur d'une étiquette au-dessus du sol. Celle d'un grand décor se pose `GRAND_OVER` studs au-dessus de son dessin, sans rien couvrir ; sur un
-- décor plus haut que `TALL`, à `TALL_UP`, au-dessus du joueur et de sa troupe
local TAG_UP, GRAND_OVER, TALL, TALL_UP = 2.6, 2.6, 20, 9
-- Dessus du papier au pied des silhouettes : une étiquette passe devant lui, d'où que le joueur la regarde
local FLOOR = 0.4
-- Le pinceau reste allumé : ce qui manque se redit après ce délai, pas à chaque coup
local DENY_SECONDS = 3
-- Largeur du papier (studs), images, couleur et rayon de la tache qui déborde. `isGhost` : la caméra passe à travers le volume
local STYLES = {
	ramp = {
		width = 25,
		line = "decor/rampe_trait",
		fill = "decor/rampe_rempli",
		spill = Color3.fromRGB(255, 220, 160),
		reach = 17,
	},
	bus = {
		width = 28,
		line = "decor/bus_trait",
		fill = "decor/bus_rempli",
		spill = Color3.fromRGB(255, 226, 130),
		reach = 19,
	},
	-- Raccourcis : à plat, sans image à eux
	ladder = { spill = Color3.fromRGB(255, 220, 160), reach = 6 },
	planks = { spill = Color3.fromRGB(255, 220, 160), reach = 6 },
	truck = {
		line = "decor/camion_trait",
		spill = Color3.fromRGB(255, 205, 196),
		reach = 17,
	},
	hoop = {
		line = "decor/panier_trait",
		spill = Color3.fromRGB(222, 206, 255),
		reach = 13,
	},
	speakers = {
		line = "decor/enceintes_trait",
		spill = Color3.fromRGB(214, 200, 255),
		reach = 19,
	},
	tower = {
		line = "decor/chateau_trait",
		spill = Color3.fromRGB(176, 220, 255),
		reach = 17,
	},
}
for kind, art in PlaceModel.ART do
	local style: any = STYLES[kind]
	style.width, style.fill, style.isGhost = art.width, art.fill, true
	-- Posés tout autour de la page, ils se voient aussi de dos ; leur dessin touche le sol, sans la marge de son image
	style.hasBack, style.sink = true, PlaceModel.frame(art.fill, art.width).sink
end
STYLES.ramp.isGhost = true

local player = Players.LocalPlayer
local items = {}
local nextDeny = 0
local folder = Instance.new("Folder")
folder.Name = "Scenery"
folder.Parent = workspace

-- Cette méthode permet de dessiner le signe d'une étiquette, à gauche de son nombre : une goutte d'encre, ou une page
-- pour ce qui se gagne en tournant des pages.
local function buildSign(card: Frame, isPage: boolean)
	local sign = Instance.new("Frame")
	sign.AnchorPoint = Vector2.new(0.5, 0.5)
	sign.SizeConstraint = Enum.SizeConstraint.RelativeYY
	sign.BackgroundColor3 = if isPage then ModelKit.PAGE else ModelKit.PAINTS[2]
	local corner = Instance.new("UICorner")
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Thickness = 2.5
	edge.Color = ModelKit.INK
	edge.Parent = sign
	if isPage then
		sign.Position = UDim2.fromScale(0, 0.5)
		sign.Size = UDim2.fromScale(0.46, 0.6)
		corner.CornerRadius = UDim.new(0.12, 0)
		for line = 1, 3 do
			local rule = Instance.new("Frame")
			rule.BorderSizePixel = 0
			rule.BackgroundColor3 = ModelKit.PAINTS[2]
			rule.Position = UDim2.fromScale(0.18, line * 0.25 - 0.04)
			rule.Size = UDim2.fromScale(0.64, 0.08)
			rule.Parent = sign
		end
	else
		-- Un carré debout sur un coin, arrondi partout sauf en haut : une goutte
		sign.Position = UDim2.fromScale(0, 0.55)
		sign.Size = UDim2.fromScale(0.42, 0.42)
		sign.Rotation = 45
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.TopLeftRadius = UDim.new(0, 0)
	end
	corner.Parent = sign
	sign.Parent = card
	return sign
end

-- Cette méthode permet d'ajouter un texte à gauche d'une étiquette.
local function newText(card: Frame, words: string): TextLabel
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.TextColor3 = ModelKit.INK
	text.Text = words
	text.Parent = card
	return text
end

-- Cette méthode permet de créer l'étiquette d'une silhouette : une goutte (ou une page) et ce qu'il en manque. Sa taille
-- est en pixels : elle se lit aussi bien sur un grand écran que sur un téléphone.
local function buildTag(anchor: BasePart, cost)
	local gui = Instance.new("BillboardGui")
	gui.LightInfluence = 0
	gui.Adornee = anchor
	gui.ResetOnSpawn = false
	local card = Instance.new("Frame")
	-- Marge pour le trait, que le cadre couperait
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.new(1, -8, 1, -8)
	card.BackgroundColor3 = ModelKit.PAPER
	card.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.35, 0)
	corner.Parent = card
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Thickness = 3
	edge.Color = ModelKit.INK
	edge.Parent = card
	local tag: any = {
		gui = gui,
		text = newText(card, ""),
		card = card,
		corner = corner,
		up = TAG_UP,
		sign = buildSign(card, cost.pages ~= nil),
	}
	if cost.does then
		-- Son nom devant le nombre, et dessous, à quoi il sert
		tag.name, tag.does = newText(card, cost.name), newText(card, table.concat(cost.does, "\n"))
		tag.does.TextYAlignment = Enum.TextYAlignment.Top
		tag.widest = 0
		for _, line in cost.does do
			tag.widest = math.max(tag.widest, #line)
		end
		tag.sign.SizeConstraint = Enum.SizeConstraint.RelativeXY
	end
	gui.Parent = player:WaitForChild("PlayerGui")
	return tag
end

-- Cette méthode permet d'accrocher une étiquette au pied de sa silhouette, en avant du papier ; si elle devait passer
-- derrière l'interface du haut de l'écran, qui finit à `roof` pixels, elle descend juste dessous, devant le sol. `thick` : de
-- combien le volume, une fois surgi, avance vers la caméra.
local function hang(tag, sheet: BasePart, roof: number, thick: number)
	local camera = workspace.CurrentCamera
	local foot = sheet.Position + Vector3.new(0, tag.up - sheet.Size.Y / 2, 0)
	local back = (camera.CFrame.Position - sheet.Position) * Vector3.new(1, 0, 1)
	local ahead = if back.Magnitude > 0.1 then back.Unit * thick else Vector3.zero
	local spot = camera:WorldToScreenPoint(foot)
	if spot.Z <= 0 then
		return
	end
	local half = tag.gui.Size.Y.Offset / 2
	local y = math.max(spot.Y, roof + 6 + half)
	local through = camera:ScreenPointToRay(spot.X, y).Direction
	local low = camera:ScreenPointToRay(spot.X, y + half).Direction
	-- `FLOOR` se compte depuis le sol qui porte le décor : la fête et la colline sont en hauteur
	local floor = sheet.Position.Y - sheet.Size.Y / 2 + FLOOR + 0.2
	local reach = Framing.reach(camera.CFrame, through, low, foot + ahead, sheet.Position + ahead, floor)
	local at = camera.CFrame.Position + through * reach
	-- Malgré son nom, StudsOffsetWorldSpace suit l'orientation de la pièce
	local offset = sheet.CFrame:PointToObjectSpace(at)
	if (offset - tag.gui.StudsOffsetWorldSpace).Magnitude > 0.02 then
		tag.gui.StudsOffsetWorldSpace = offset
	end
end

-- Cette méthode permet de ranger l'étiquette d'un grand décor : son nom, ce qu'il en manque s'il n'est pas fini, et à quoi il sert ; `height` : hauteur
-- d'une ligne, `letter` : celle de ses lettres.
local function layGrand(tag, message: string, height: number, letter: number)
	local left, small = height * 0.36, math.max(math.round(letter * 0.74), 15)
	local after = left + letter * 0.57 * #tag.name.Text
	local hasPrice = message ~= ""
	tag.sign.Visible = hasPrice and tag.hasSign
	tag.name.Position, tag.name.Size = UDim2.fromOffset(left, 0), UDim2.fromOffset(after - left, height)
	tag.name.TextSize = letter
	if hasPrice then
		tag.sign.Position, tag.sign.Size =
			UDim2.fromOffset(after + height * 0.5, height * 0.56), UDim2.fromOffset(height * 0.4, height * 0.4)
		tag.text.Position = UDim2.fromOffset(after + height * 0.84, 0)
		after += height * 0.84 + letter * 0.6 * #message
		tag.text.Size, tag.text.TextSize = UDim2.fromOffset(letter * 0.6 * #message + 8, height), letter
	end
	tag.text.Text = message
	local _, breaks = string.gsub(tag.does.Text, "\n", "")
	local tall = small * 1.1 * (breaks + 1)
	tag.does.Position, tag.does.Size = UDim2.fromOffset(left, height * 0.92), UDim2.new(1, -left, 0, tall)
	tag.does.TextSize = small
	tag.corner.CornerRadius = UDim.new(0, height * 0.32)
	tag.gui.Size = UDim2.fromOffset(
		math.max(after, left + small * 0.55 * tag.widest) + left + 8,
		height * 0.92 + tall + height * 0.28 + 8
	)
end

-- Cette méthode permet d'écrire une étiquette et de l'ajuster à son texte et à l'écran, seulement lorsqu'ils changent.
local function writeTag(tag, message: string, screenHeight: number)
	if tag.message == message and tag.screenHeight == screenHeight then
		return
	end
	tag.message, tag.screenHeight = message, screenHeight
	local height = math.clamp(math.round(screenHeight * 0.06), 34, 64)
	local letter = height * 0.62
	if tag.does then
		layGrand(tag, message, height, letter)
		return
	end
	-- FredokaOne : un caractère fait environ six dixièmes de sa hauteur
	local width = letter * 0.6 * #message
	local before = height * (if tag.sign.Visible then 0.78 else 0.36)
	tag.gui.Size = UDim2.fromOffset(before + height * 0.47 + width, height)
	tag.sign.Position = UDim2.new(0, height * 0.42, tag.sign.Position.Y.Scale, 0)
	tag.text.Position = UDim2.fromOffset(before, 0)
	tag.text.Size = UDim2.new(1, -before, 1, 0)
	tag.text.TextSize = letter
	tag.text.Text = message
end

-- Cette méthode permet de coucher un raccourci (`flat`) là où il servira : une bande de papier où il est dessiné au crayon, du pied à son sommet,
-- et qui prend la couleur à mesure qu'on la peint.
local function newFlat(spot): BasePart
	local from, top = Vector3.new(spot.x, 0, spot.z), Vector3.new(spot.top.x, 0, spot.top.z)
	local part = Paper.part(spot.id, Vector3.new(spot.width, 0.1, (top - from).Magnitude))
	part.CFrame = CFrame.lookAt(from:Lerp(top, 0.5), top) + Vector3.new(0, Layout.floorAt(spot.x, spot.z) + 0.2, 0)
	part.Transparency = 0
	part.Color = ModelKit.PAPER
	-- Deux montants, et des barreaux en travers ; sur la face du dessus, la droite de la toile suit la longueur
	local length = part.Size.Z
	local canvas = Paper.canvas(part, Enum.NormalId.Top, length, spot.width)
	canvas.CanvasSize = Vector2.new(length, spot.width) * 12
	-- Cette méthode permet de tracer un trait de crayon, en parts de la bande.
	local function mark(x: number, y: number, wide: number, tall: number)
		local line = Instance.new("Frame")
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Position, line.Size = UDim2.fromScale(x, y), UDim2.fromScale(wide, tall)
		line.BackgroundColor3 = ModelKit.PAINTS[2]
		line.BorderSizePixel = 0
		line.Parent = canvas
	end
	mark(0.5, 0.14, 0.96, 0.05)
	mark(0.5, 0.86, 0.96, 0.05)
	local count = math.round(length / 2.2)
	for rung = 1, count do
		mark((rung - 0.5) / count, 0.5, 0.3 / length, 0.72)
	end
	return part
end

-- Cette méthode permet de dresser l'échelle contre sa falaise : des montants et des barreaux de bois, et des treillis invisibles, où l'on grimpe.
local function raiseLadder(kit, spot, tall: number)
	local wood = Color3.fromRGB(235, 178, 112)
	for _, side in { -1, 1 } do
		kit:add({
			shape = "box",
			size = Vector3.new(0.8, tall + 1.6, 0.8),
			at = CFrame.new(side * (spot.width / 2 - 0.4), tall / 2 + 0.8, 0.6),
			color = wood,
			outline = 0.2,
			name = "Upright",
		})
	end
	local count = math.round(tall / 1.6)
	for rung = 1, count do
		kit:add({
			shape = "tube",
			size = Vector3.new(spot.width - 1, 0.5, 0.5),
			at = CFrame.new(0, (rung - 0.4) * tall / count, 0.6),
			color = if rung % 2 == 0 then ModelKit.GOLD else wood,
			outline = 0.14,
			name = "Rung",
		})
	end
end

-- Cette méthode permet de lever un raccourci une fois peint, depuis son pied, que renvoie aussi cette méthode : une passerelle où l'on monte en
-- marchant, ou une échelle où l'on grimpe, dressée contre le bord du sol d'en haut.
local function raise(spot): (any, CFrame)
	local low = Layout.floorAt(spot.x, spot.z)
	local from = Vector3.new(spot.x, low, spot.z)
	local topX, topZ, high = Layout.slopeTop(spot)
	local kit = ModelKit.new(spot.id)
	local ahead = Vector3.new(topX - spot.x, 0, topZ - spot.z)
	local facing = CFrame.Angles(0, math.atan2(-ahead.X, -ahead.Z), 0)
	if spot.kind == "ladder" then
		local base = CFrame.new(topX, low, topZ) * facing
		raiseLadder(kit, spot, high - low)
		-- Un treillis fait 2 studs de côté ; il monte jusqu'au bord, pas plus haut
		for index = 1, math.floor(spot.width / 2) do
			local truss = Instance.new("TrussPart")
			truss.Name = "Climb"
			truss.Size = Vector3.new(2, high - low, 2)
			truss.CFrame = base * CFrame.new((index - (math.floor(spot.width / 2) + 1) / 2) * 2, (high - low) / 2, 1.1)
			truss.Transparency = 1
			truss.Anchored = true
			truss.CastShadow = false
			truss.Parent = kit.model
		end
		return kit, base
	end
	local length = math.sqrt(ahead.Magnitude ^ 2 + (high - low) ^ 2)
	kit:add({
		shape = "box",
		size = Vector3.new(spot.width, 0.8, length),
		at = CFrame.Angles(math.atan2(high - low, ahead.Magnitude), 0, 0) * CFrame.new(0, -0.4, -length / 2),
		color = Color3.fromRGB(235, 178, 112),
		outline = 0.26,
		name = "Slope",
		collide = true,
	})
	return kit, CFrame.new(from) * facing
end

-- Cette méthode permet de dresser une silhouette de papier à sa place lorsque le client démarre.
local function newItem(index: number)
	local spot = Layout.SCENERY[index]
	local style = STYLES[spot.kind]
	if spot.flat then
		local flat = newFlat(spot)
		flat.Parent = folder
		local tag = buildTag(flat, Balance.scenery[spot.id])
		return {
			index = index,
			spot = spot,
			style = style,
			cost = Balance.scenery[spot.id],
			base = CFrame.identity,
			sheet = flat,
			fills = {},
			tag = tag,
			near = NearTag.new(tag.gui, spot.radius + TAG_NEAR, spot.radius + TAG_FAR),
			strokeAt = -math.huge,
			level = 0,
			shown = 0,
			age = -1,
		}
	end
	local pixels = Art.size(style.line)
	local width = style.width * spot.scale
	local height = width * pixels.Y / pixels.X
	local base = CFrame.new(spot.x, Layout.floorAt(spot.x, spot.z), spot.z) * CFrame.Angles(0, math.rad(spot.turn), 0)
	local part = Paper.part(spot.id, Vector3.new(width, height, 0.05))
	-- Face avant (-Z) tournée vers le sud
	local lift = height / 2 - (style.sink or 0) * spot.scale
	part.CFrame = base * CFrame.new(0, lift, style.forward or 0) * CFrame.Angles(0, math.pi, 0)
	local fills = {}
	local faces = { Enum.NormalId.Front }
	if style.hasBack then
		table.insert(faces, Enum.NormalId.Back)
	end
	for _, face in faces do
		local canvas = Paper.canvas(part, face, width, height)
		local line, fill = Paper.image(canvas, style.line, 1), Paper.image(canvas, style.fill, 2)
		local gradient = Paper.gradient(fill, "wipe")
		gradient.Rotation = -90
		fill.Visible = false
		if face == Enum.NormalId.Back then
			Paper.mirror(line, style.line, true)
			Paper.mirror(fill, style.fill, true)
		end
		table.insert(fills, { image = fill, gradient = gradient })
	end
	part.Parent = folder
	local cost = Balance.scenery[spot.id]
	local tag = buildTag(part, cost)
	if tag.does then
		local top = height * (1 - Art.box(style.line).y)
		tag.up = if top > TALL then TALL_UP else top + GRAND_OVER
	end
	-- Ni encre ni pages : elle porte le nom de celui qui la donnera
	tag.hasSign = cost.quest == nil
	tag.sign.Visible = tag.hasSign
	return {
		index = index,
		spot = spot,
		style = style,
		cost = cost,
		base = base,
		sheet = part,
		fills = fills,
		tag = tag,
		near = NearTag.new(tag.gui, spot.radius + TAG_NEAR, spot.radius + TAG_FAR),
		strokeAt = -math.huge,
		level = 0,
		shown = 0,
		age = -1,
	}
end

-- Cette méthode permet de préparer toutes les silhouettes lorsque le client démarre.
function SceneryView.start()
	for index in Layout.SCENERY do
		items[index] = newItem(index)
	end
end

-- Cette méthode permet de connaître le sommet d'un élément lorsqu'un mot doit s'afficher au-dessus.
function SceneryView.position(index: number): Vector3
	local item = items[index]
	return item.sheet.Position
end

-- Cette méthode permet de savoir ce qu'un élément a déjà reçu de peinture, de 0 à 1 (fini).
function SceneryView.level(id: string): number
	return items[Layout.SCENERY_INDEX[id]].level
end

-- Cette méthode permet de savoir si un élément est colorié et a pris son volume, pour l'élan des rampes.
function SceneryView.isColored(index: number): boolean
	local item = items[index]
	return item ~= nil and item.placed == true
end

-- Cette méthode permet de savoir si un élément payé en pages attend ses coups de pinceau, pour le tapis de Pigeon.
function SceneryView.isReady(id: string, pages: number): boolean
	for _, item in items do
		if item.spot.id == id then
			return item.level < 1 and item.cost.pages ~= nil and pages >= item.cost.pages
		end
	end
	return false
end

-- Cette méthode permet de faire surgir le volume et déborder sa couleur lorsqu'un élément vient d'être fini ; `silent` :
-- il l'était déjà quand le joueur a chargé.
local function finish(item, silent: boolean)
	if item.spot.flat then
		item.kit, item.base = raise(item.spot)
	else
		item.kit = SceneryModel.build(item.spot.kind)
	end
	item.kit.model.Parent = folder
	item.sheet.Parent = nil
	if not item.cost.does then
		item.tag.gui.Enabled = false
	else
		-- La silhouette partie, ce qu'elle disait reste là, sans prix
		local anchor = Paper.part("Tag", item.sheet.Size)
		anchor.CFrame = item.sheet.CFrame
		anchor.Parent = folder
		item.tag.gui.Adornee = anchor
		item.tag.card.BackgroundColor3 = ModelKit.PAPER
		item.near.near, item.near.far = item.spot.radius + DONE_NEAR, item.spot.radius + DONE_FAR
		item.toldUntil = if silent then 0 else os.clock() + GROW_SECONDS + DONE_SECONDS
	end
	item.age = if silent then SPILL_SECONDS else 0
	local spill = Instance.new("Part")
	spill.Name = "Spill"
	spill.Shape = Enum.PartType.Cylinder
	spill.Color = item.style.spill
	spill.Material = Enum.Material.SmoothPlastic
	spill.Anchored = true
	spill.CanCollide = false
	spill.CanTouch = false
	spill.CanQuery = false
	spill.CastShadow = false
	local floor = Layout.floorAt(item.spot.x, item.spot.z)
	spill.CFrame = CFrame.new(item.spot.x, floor + 0.095, item.spot.z) * ModelKit.UPRIGHT
	spill.Parent = folder
	item.spill = spill
	if SceneryView.onFinish then
		SceneryView.onFinish(item.spot.id, silent)
	end
	if silent then
		return
	end
	local at = item.sheet.Position
	Audio.play("rise")
	Effects.burst(at, ModelKit.PAINTS, 34, 13)
	Effects.label(
		-- La méga rampe est si haute que son cri passerait derrière les jauges : devant sa façade, écarté de la tour de la petite rampe,
		-- qui le coupait vu de chez Sket
		at + (if item.cost.quest then Vector3.new(7, -4, 14) else Vector3.new(0, 7, 0)),
		if item.spot.kind == "bus" then "POUR INK HERE!" elseif item.cost.quest then "MEGA RAMP!" else "COLORED!",
		ModelKit.GOLD,
		true
	)
end

-- Cette méthode permet d'appliquer l'état du décor reçu du serveur : { numéro, remplissage }. `first` : premier envoi.
function SceneryView.apply(list, first: boolean)
	for _, data in list do
		local item = items[data[1]]
		item.level = data[2]
		if first then
			item.shown = item.level
			item.dirty = true
		end
		if item.level >= 1 and not item.kit and first then
			finish(item, true)
		end
	end
end

-- Cette méthode permet de réagir à un coup de pinceau sur le décor : gouttes, ou explication de ce qui manque.
function SceneryView.onStroke(event, from: Vector3?)
	local item = items[event.index]
	local at = item.sheet.Position
	item.strokeAt = os.clock()
	local isDenied = event.result == "dry" or event.result == "pages" or event.result == "quest"
	if isDenied then
		if os.clock() < nextDeny then
			return
		end
		nextDeny = os.clock() + DENY_SECONDS
	end
	if event.result == "dry" then
		Audio.play("deny")
		Effects.label(at, "Bring ink in your jars!", Color3.fromRGB(255, 120, 90))
	elseif event.result == "pages" then
		Audio.play("deny")
		Effects.label(at, "Turn more pages first!", Color3.fromRGB(255, 120, 90))
	elseif event.result == "quest" then
		Audio.play("deny")
		Effects.label(at, "Hands off! It's Sket's!", Color3.fromRGB(255, 120, 90))
	else
		Audio.play("pop", 0.7 + item.level * 0.7)
		if from then
			for _ = 1, 4 do
				Effects.drop(from, function()
					return at
				end, ModelKit.PAINTS[math.random(1, 3)], 0.35 + math.random() * 0.15, 3, 0.7)
			end
		end
	end
end

-- Cette méthode permet de séparer ce qui se voit de ce qui se touche une fois un décor posé (`isGhost`). La caméra de Roblox bondit vers
-- le joueur dès qu'une pièce visible et solide passe devant lui : derrière une rampe, à chaque saut, elle s'y collerait.
local function splitColliders(item)
	for _, piece in item.kit.pieces do
		local part = piece.part
		if part.CanCollide then
			local solid = Instance.new("Part")
			solid.Name = "Collider"
			solid.Shape = part.Shape
			solid.Size = part.Size
			solid.CFrame = part.CFrame
			solid.Transparency = 1
			solid.Anchored = true
			solid.CanTouch = false
			solid.CanQuery = false
			solid.CastShadow = false
			solid.Parent = item.kit.model
			part.CanCollide = false
			part.CanQuery = false
		end
	end
end

-- Cette méthode permet de poser le volume à la taille `scale` (rebond de l'apparition).
local function place(item, scale: number)
	local whole = scale * item.spot.scale
	item.size = whole
	for _, piece in item.kit.pieces do
		ModelKit.resize(piece, piece.size * whole)
		piece.part.CFrame = item.base * CFrame.new(piece.offset.Position * whole) * piece.offset.Rotation
	end
end

-- Cette méthode permet de connaître la taille du moment d'un décor colorié, pour ce qui y est accroché ; 0 : il n'est pas encore là.
function SceneryView.scale(id: string): number
	return items[Layout.SCENERY_INDEX[id]].size or 0
end

-- Cette méthode permet de faire sursauter un décor colorié lorsqu'il vient de servir ; `strength` : part de sa taille.
function SceneryView.bounce(id: string, strength: number)
	local item = items[Layout.SCENERY_INDEX[id]]
	if item and item.placed then
		item.bounce, item.bounceAge = strength, 0
	end
end

-- Cette méthode permet d'animer un sursaut ; ses collisions, elles, ne bougent pas.
local function stepBounce(item, dt: number)
	item.bounceAge += dt
	local t = math.min(item.bounceAge / BOUNCE_SECONDS, 1)
	place(item, 1 + item.bounce * math.sin(t * math.pi * 3) * (1 - t))
	if t >= 1 then
		item.bounceAge = nil
	end
end

-- Cette méthode permet de connaître ce qui manque à une silhouette, et si le joueur l'a, lorsque l'encre ou les pages
-- changent.
local function describe(item, pages: number): (string, boolean)
	local cost = item.cost
	if cost.quest then
		local quest = Story.find(cost.quest)
		return if quest then string.upper(Layout.CHARACTERS[quest.npc].name) .. "'S, SOON!" else "?", false
	elseif cost.pages then
		local left = cost.pages - pages
		return if left > 0 then tostring(left) else "PAINT!", left <= 0
	end
	local left = math.ceil(cost.ink * (1 - item.level))
	return tostring(left), (player:GetAttribute("Ink") or 0) >= left
end

-- Cette méthode permet de garder lisible, tout près d'un grand décor fini, à quoi il sert ; il le dit aussi de lui-même juste après avoir surgi.
local function stepDone(item, dt: number, from: Vector3?, roof: number, screenHeight: number)
	writeTag(item.tag, "", screenHeight)
	local isTelling = item.placed and os.clock() < item.toldUntil
	if NearTag.step(item.near, dt, from, item.sheet.Position, if isTelling then true else nil) then
		hang(item.tag, item.sheet, roof, item.spot.radius)
	end
end

-- Cette méthode permet d'animer le décor à chaque image : peinture qui monte, volume qui surgit, couleur qui déborde.
-- `from` : position du joueur. Une étiquette ne se montre que tout près, ou quand il peint l'élément. `roof` : bas de l'interface du haut
-- de l'écran.
function SceneryView.step(dt: number, from: Vector3?, roof: number)
	local pages = player:GetAttribute("PagesTurned") or 0
	local screenHeight = workspace.CurrentCamera.ViewportSize.Y
	for _, item in items do
		if not item.kit then
			if item.shown ~= item.level or item.dirty then
				item.dirty = false
				item.shown += (item.level - item.shown) * math.min(dt * 8, 1)
				if math.abs(item.level - item.shown) < 0.004 then
					item.shown = item.level
				end
				if item.spot.flat then
					item.sheet.Color = ModelKit.PAPER:Lerp(item.style.spill, item.shown)
				end
				for _, fill in item.fills do
					fill.image.Visible = item.shown > 0
					Paper.wipe(fill.gradient, item.shown)
				end
			end
			if item.shown >= 1 then
				finish(item, false)
			else
				local text, ready = describe(item, pages)
				writeTag(item.tag, text, screenHeight)
				item.tag.card.BackgroundColor3 = if ready then ModelKit.GOLD else ModelKit.PAPER
				local isPainted = os.clock() - item.strokeAt < TAG_SECONDS
				if NearTag.step(item.near, dt, from, item.sheet.Position, if isPainted then true else nil) then
					hang(item.tag, item.sheet, roof, 0)
				end
			end
		elseif item.age >= 0 then
			item.age += dt
			local t = math.min(item.age / GROW_SECONDS, 1)
			if not item.placed then
				place(item, 1 - (1 - t) ^ 3 + 0.22 * math.sin(t * math.pi) * (1 - t * 0.5))
				item.placed = t >= 1
				if item.placed and item.style.isGhost then
					splitColliders(item)
				end
			end
			local spilled = math.min(item.age / SPILL_SECONDS, 1)
			local radius = (item.spot.spill or item.style.reach * item.spot.scale) * (1 - (1 - spilled) ^ 3)
			item.spill.Size = Vector3.new(0.06, radius * 2, radius * 2)
			if spilled >= 1 then
				item.age = -1
			end
		end
		if item.bounceAge then
			stepBounce(item, dt)
		end
		if item.kit and item.tag.does then
			stepDone(item, dt, from, roof, screenHeight)
		end
	end
end

return SceneryView
