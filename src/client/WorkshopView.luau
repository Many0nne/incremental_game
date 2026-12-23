-- Les quatre ateliers, en rang au sud du parc : façade à la couleur du rang, nom, panneau où sont collés les gribouillis de l'équipe (une case par
-- place) et cuve à visage. Tout se déduit des attributs de chaque joueur (Workshop, Team, Slots, Ink) : chacun voit ceux de tous, en direct.
-- Libre : une façade pâle, un panneau blanc, pas de cuve. Le disque et ce qui arrête le joueur sont dans le décor commun (server/World/Downtown).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local CardModel = require(Shared:WaitForChild("Models"):WaitForChild("CardModel"))

local Effects = require(script.Parent:WaitForChild("Effects"))
local GearView = require(script.Parent:WaitForChild("GearView"))
local Ui = require(script.Parent:WaitForChild("Ui"))

-- L'image de la façade : largeur en studs, et ses repères en pixels (manifest.json, `reperes`)
local FACADE, WIDTH = "atelier/facade_fixe", 24
local PANEL = { x = 181, y = 562, cell = 95, columns = 7 }
local PLATE = { x = 273, y = 389, width = 478, height = 82 }
-- La cuve : largeur, et place devant la façade (à gauche quand on la regarde)
local VAT, VAT_WIDTH, VAT_X, VAT_AHEAD = "atelier/cuve", 6.5, -10.2, 2.4
-- Les cases à débloquer sont dessinées au crayon pâle : un peu de gris, pour qu'on les compte du parc
local LOCKED = Color3.fromRGB(196, 200, 214)
-- Un gribouillis déborde un peu de sa case
local STICKER = 1.12
-- Libre, tout est gris : la façade, le toit, les murs
local FREE, DULL = Color3.fromRGB(150, 152, 162), Color3.fromRGB(172, 174, 184)
local WALL, ROOF = Color3.fromRGB(255, 232, 186), Color3.fromRGB(195, 201, 216)
-- Le drapeau et le nom de l'occupant, au-dessus du toit : on reconnaît le sien de l'autre bout du parc
local FLAG, POLE, NAME = Vector3.new(9, 5.4, 0.3), 36, Vector3.new(17, 4, 0.5)
-- Celui qui verse : une goutte toutes les tant de secondes chez les autres, jusqu'à tant de studs de la caméra
local DROP_EVERY, SEEN = 0.13, 170
-- La cuve gonfle quand elle est pleine de nouvelle encre, pendant ce temps
local BURP_SECONDS = 0.55
local POP_SECONDS = 0.35

local WorkshopView = { shops = {} :: { [number]: any } }
local shops = WorkshopView.shops
local spare: any
local clock = 0
local folder = Instance.new("Folder")
folder.Name = "Workshops"

-- Cette méthode permet de poser une cuve à visage, et de retenir de quoi la faire gonfler sur son pied.
local function newVat(at: CFrame, parent: Instance)
	local part = CardModel.build({ image = VAT, at = at, width = VAT_WIDTH, fixed = true, both = true })
	part.Name = "Vat"
	part.Parent = parent
	local height, lift = CardModel.measure(VAT, VAT_WIDTH)
	return { part = part, at = at, height = height, lift = lift, burpAt = -10, dropAt = 0 }
end

-- Cette méthode permet de préparer les cases du panneau : le fond, et la place du gribouillis par-dessus.
local function newCells(canvas: Instance)
	local cells = {}
	for index = 1, Balance.slots.max do
		local column, row = (index - 1) % PANEL.columns, (index - 1) // PANEL.columns
		local frame = Ui.new("Frame", {
			Name = "Cell",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(PANEL.x + (column + 0.5) * PANEL.cell, PANEL.y + (row + 0.5) * PANEL.cell),
			Size = UDim2.fromOffset(PANEL.cell, PANEL.cell),
			BackgroundTransparency = 1,
			Visible = false,
		}, canvas)
		local sticker = Paper.image(frame, "", 3)
		sticker.AnchorPoint = Vector2.new(0.5, 0.5)
		sticker.Position = UDim2.fromScale(0.5, 0.47)
		sticker.Size = UDim2.fromScale(STICKER, STICKER)
		cells[index] = { frame = frame, back = Paper.image(frame, "", 2), sticker = sticker, id = nil, popAt = nil }
	end
	return cells
end

-- Cette méthode permet de bâtir la façade numéro `index`, encore libre.
local function newShop(index: number)
	local spot = Layout.WORKSHOPS[index]
	local at = CFrame.new(spot.x, Layout.GROUND_Y, spot.door) * CFrame.Angles(0, math.pi, 0)
	local card = CardModel.build({
		image = { FACADE, "atelier/facade_teinte" },
		tint = FREE,
		at = at,
		width = WIDTH,
		fixed = true,
	})
	card.Name = "Facade"
	card.Parent = folder
	-- Un vrai volume derrière la façade. Il disparaît quand la caméra passe derrière : elle voit alors son joueur
	local kit = ModelKit.new("Workshop" .. index)
	local splash
	local volumes = {}
	for _, box in
		{
			{ name = "Body", size = Vector3.new(19.6, 14, 8), y = 7, color = WALL },
			{ name = "Roof", size = Vector3.new(21.4, 3.8, 8.6), y = 15.8, color = ROOF },
			{ name = "Splash", size = Vector3.new(10, 2.6, 6.4), y = 17.6, color = FREE, x = 4 },
		}
	do
		local part = kit:add({
			shape = if box.name == "Splash" then "ball" else "box",
			size = box.size,
			at = at * CFrame.new(0.9 + (box.x or 0), box.y, -box.size.Z / 2 - 0.3),
			color = box.color,
			name = box.name,
		})
		splash = if box.name == "Splash" then part else splash
		volumes[part] = box.color
	end
	local crown = ModelKit.new("Crown" .. index)
	crown:add({
		shape = "tube",
		size = Vector3.new(POLE, 0.6, 0.6),
		at = at * CFrame.new(-7.6, POLE / 2, -1.6) * ModelKit.UPRIGHT,
		color = ROOF,
		outline = 0.2,
		name = "Pole",
	})
	crown:add({
		shape = "box",
		size = FLAG,
		at = at * CFrame.new(-7.6 + FLAG.X / 2, POLE - FLAG.Y / 2 - 0.3, -1.6),
		color = Layout.WORKSHOP_TINTS[index],
		outline = 0.25,
		name = "Flag",
	})
	local banner = crown:add({
		shape = "box",
		size = NAME,
		at = at * CFrame.new(2.4, 26, -1.4),
		color = ModelKit.PAPER,
		outline = 0.25,
		lineColor = ModelKit.INK,
		name = "Banner",
	})
	-- Lisible du parc, et de dos quand la caméra passe derrière
	local titles = {}
	for _, face in { Enum.NormalId.Back, Enum.NormalId.Front } do
		local sheet = Paper.canvas(banner, face, NAME.X, NAME.Y)
		table.insert(
			titles,
			Ui.text({
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.92, 0.8),
				Font = Enum.Font.LuckiestGuy,
				TextScaled = true,
				TextColor3 = Layout.WORKSHOP_TINTS[index],
			}, sheet)
		)
		Ui.new("UIStroke", { Thickness = 5, Color = ModelKit.INK }, titles[#titles])
	end
	local pixels = Art.size(FACADE)
	local board = Paper.part("Board", card.Size)
	board.CFrame = card.CFrame * CFrame.new(0, 0, 0.08)
	local canvas = Paper.canvas(board, Enum.NormalId.Back, WIDTH, card.Size.Y)
	canvas.CanvasSize = pixels
	-- Des hauteurs, l'équipe ne se distingue plus
	canvas.MaxDistance = 240
	local plate = Paper.image(canvas, "atelier/plaque_nom", 2)
	plate.Position, plate.Size = UDim2.fromOffset(PLATE.x, PLATE.y), UDim2.fromOffset(PLATE.width, PLATE.height)
	local name = Ui.text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromScale(0.8, 0.66),
		Font = Enum.Font.LuckiestGuy,
		TextScaled = true,
		Text = "",
		ZIndex = 3,
	}, plate)
	board.Parent = folder
	return {
		spot = spot,
		card = card,
		tints = { card:FindFirstChild("atelier/facade_teinte") },
		plain = card:FindFirstChild(FACADE),
		volumes = volumes,
		crown = crown.model,
		titles = titles,
		splash = splash,
		body = kit.model,
		name = name,
		cells = newCells(canvas),
		vat = newVat(at * CFrame.new(VAT_X, 0, VAT_AHEAD), folder),
		tint = Layout.WORKSHOP_TINTS[index],
		key = nil,
		owner = nil,
	}
end

-- Cette méthode permet de dresser les ateliers lorsque le client démarre.
function WorkshopView.start()
	folder.Parent = workspace
	for index in Layout.WORKSHOPS do
		shops[index] = newShop(index)
	end
	-- La place commune : une cuve et son disque, montrés seulement quand quelqu'un n'a pas d'atelier
	local kit = ModelKit.new("SpareWorkshop")
	local spot = Layout.SPARE
	for index, ring in { { 0, ModelKit.INK }, { 0.3, FREE }, { 1.6, ModelKit.PAPER } } do
		local wide = (spot.radius - 1 - (ring[1] :: number)) * 2
		kit:add({
			shape = "tube",
			size = Vector3.new(0.1, wide, wide),
			at = CFrame.new(spot.x, 0.1 + index * 0.03, spot.z) * ModelKit.UPRIGHT,
			color = ring[2],
			name = "SpareDisc",
		})
	end
	local at = CFrame.new(spot.x, Layout.GROUND_Y, spot.door) * CFrame.Angles(0, math.pi, 0)
	spare = { spot = spot, body = kit.model, vat = newVat(at, kit.model) }
end

-- Cette méthode permet de lire l'état de la place commune, pour les tests.
function WorkshopView.spare()
	return spare
end

-- Cette méthode permet de situer le haut de la cuve d'un atelier (0 : la place commune), là où l'encre tombe.
function WorkshopView.vatTop(index: number?): Vector3
	local shop = shops[index or 0] or spare
	return (shop.vat.at * CFrame.new(0, shop.vat.height * 0.74, 0.4)).Position
end

-- Cette méthode permet de faire gonfler la cuve d'un atelier lorsqu'elle vient d'avaler tout un sac d'encre.
function WorkshopView.burp(index: number?)
	local shop = shops[index or 0] or spare
	shop.vat.burpAt = clock
end

-- Cette méthode permet de remplir le panneau d'un atelier : les gribouillis de l'équipe, les cases libres, celles à débloquer. nil : personne.
local function dress(shop, owner: Player?)
	local team = string.split((owner and owner:GetAttribute("Team") :: string?) or "", ",")
	local slots = (owner and owner:GetAttribute("Slots") :: number?) or 0
	local key = if owner then `{owner.UserId};{owner.DisplayName};{slots};{table.concat(team, ",")}` else ""
	if shop.key == key then
		return
	end
	local isSame = shop.owner == owner and shop.key ~= nil
	shop.key, shop.owner = key, owner
	local tint = if owner then shop.tint else FREE
	for _, decal in shop.tints do
		decal.Color3 = tint
	end
	for part, color in shop.volumes do
		part.Color = if owner then color else DULL
	end
	shop.splash.Color = tint
	shop.plain.Color3 = if owner then Color3.new(1, 1, 1) else DULL
	shop.name.Text = if owner then owner.DisplayName else ""
	for _, title in shop.titles do
		title.Text = shop.name.Text
	end
	for index, cell in shop.cells do
		local style = Characters.BY_ID[team[index] or ""]
		local id = if style and index <= slots then style.id else nil
		cell.frame.Visible = owner ~= nil
		if owner then
			local back = if id then "prise" elseif index <= slots then "vide" else "verrou"
			Paper.setImage(cell.back, "atelier/case_" .. back)
			cell.back.ImageColor3 = if back == "verrou" then LOCKED else Color3.new(1, 1, 1)
		end
		if cell.id ~= id then
			-- Un nouveau venu se colle d'un coup sec ; au chargement, ils sont tous déjà là
			cell.popAt = if id and isSame then clock else nil
			cell.id = id
			Paper.setImage(cell.sticker, if id then style.rest else "")
		end
		cell.sticker.Visible = id ~= nil
	end
end

-- Cette méthode permet de savoir si un joueur est en train de verser chez lui ; renvoie son corps.
local function pourer(owner: Player?, spot): BasePart?
	local character = owner and owner.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if
		root
		and Layout.inside(spot, root.Position.X, root.Position.Z)
		and ((owner :: Player):GetAttribute("Ink") or 0) > 0
	then
		return root
	end
	return nil
end

-- Cette méthode permet d'animer une cuve : elle tremble en avalant, gonfle une fois pleine, et retombe sur son pied.
local function stepVat(vat, isPouring: boolean)
	local swell = if isPouring then 0.05 * math.sin(clock * 24) + 0.05 else 0
	local t = (clock - vat.burpAt) / BURP_SECONDS
	if t < 1 then
		swell += 0.3 * math.sin(t * math.pi * 3) * (1 - t)
	end
	if math.abs((vat.swell or 0) - swell) > 0.002 then
		vat.swell = swell
		local tall = 1 + swell
		vat.part.Size = Vector3.new(VAT_WIDTH * (1 - swell * 0.5), vat.height * tall, 0.05)
		vat.part.CFrame = vat.at * CFrame.new(0, vat.lift * tall, 0)
	end
end

-- Cette méthode permet de faire sauter les gribouillis du panneau pendant qu'on verse, en vague, et de coller les nouveaux.
local function stepCells(shop, isPouring: boolean)
	if not isPouring and not shop.isDancing and not shop.isPopping then
		return
	end
	shop.isDancing, shop.isPopping = isPouring, false
	for index, cell in shop.cells do
		if not cell.id then
			continue
		end
		local hop = if isPouring then math.abs(math.sin(clock * 9 - index * 0.7)) * 0.16 else 0
		local size = STICKER
		if cell.popAt then
			local t = (clock - cell.popAt) / POP_SECONDS
			if t < 1 then
				size *= 1 + 0.9 * (1 - t) ^ 2
				shop.isPopping = true
			else
				cell.popAt = nil
			end
		end
		cell.sticker.Position = UDim2.fromScale(0.5, 0.47 - hop)
		cell.sticker.Size = UDim2.fromScale(size, size)
	end
end

-- Cette méthode permet de faire couler l'encre d'un autre joueur vers sa cuve ; la sienne : init.client, qui y ajoute les pièces.
local function pourOther(owner: Player, vat, index: number, camera: Vector3)
	if clock < vat.dropAt or (vat.at.Position - camera).Magnitude > SEEN then
		return
	end
	vat.dropAt = clock + DROP_EVERY
	local top = WorkshopView.vatTop(index)
	Effects.drop(GearView.potTop(owner), function()
		return top
	end, ModelKit.PAINTS[math.random(1, 3)], 0.5, 5, 0.8)
end

-- Cette méthode permet de faire vivre tous les ateliers à chaque image.
function WorkshopView.step(dt: number)
	clock += dt
	local camera = workspace.CurrentCamera.CFrame.Position
	local owners: { [number]: Player } = {}
	for _, player in Players:GetPlayers() do
		local index = player:GetAttribute("Workshop") :: number?
		if index then
			owners[index] = player
		end
	end
	for index, shop in shops do
		local owner: Player? = owners[index]
		dress(shop, owner)
		local isPouring = pourer(owner, shop.spot) ~= nil
		stepVat(shop.vat, isPouring)
		for _, cell in shop.cells do
			shop.isPopping = shop.isPopping or cell.popAt ~= nil
		end
		stepCells(shop, isPouring)
		if isPouring and owner ~= Players.LocalPlayer then
			pourOther(owner :: Player, shop.vat, index, camera)
		end
		-- La caméra derrière la façade : plus rien entre elle et le joueur
		local isBehind = camera.Z > shop.spot.door - 1 and math.abs(camera.X - shop.spot.x) < WIDTH * 2
		if shop.isBehind ~= isBehind then
			shop.isBehind = isBehind
			shop.body.Parent = if isBehind then nil else folder
		end
		-- La cuve, le drapeau et le nom arrivent avec leur peintre
		local hasVat = owner ~= nil and not isBehind
		if shop.hasVat ~= hasVat then
			shop.hasVat = hasVat
			shop.vat.part.Parent = if hasVat then folder else nil
			shop.crown.Parent = if hasVat then folder else nil
		end
	end
	local isShared = owners[0] ~= nil
	if spare.isShown ~= isShared then
		spare.isShown = isShared
		spare.body.Parent = if isShared then folder else nil
	end
	if isShared then
		stepVat(spare.vat, pourer(owners[0], spare.spot) ~= nil)
	end
end

return WorkshopView
