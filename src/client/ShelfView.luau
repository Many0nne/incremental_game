-- Les étagères des trois boutiques et l'étal du kiosque, avec tous leurs articles posés dessus : ceux qu'on a déjà comme ceux qu'on ne peut pas
-- s'offrir. Rien ne tourne, rien ne flotte, aucun prix : on les reconnaît de la rue, le reste se lit au comptoir (ShopView).
-- Places : Shelves. Un article acheté saute vers son joueur, puis un autre exemplaire reprend sa place.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Shelves = require(Shared:WaitForChild("Shelves"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Zones = require(Shared:WaitForChild("Zones"))
local Models = Shared:WaitForChild("Models")
local BrushModel = require(Models:WaitForChild("BrushModel"))
local GliderModel = require(Models:WaitForChild("GliderModel"))
local PotModel = require(Models:WaitForChild("PotModel"))
local TailModel = require(Models:WaitForChild("TailModel"))
local StickerModel = require(Models:WaitForChild("StickerModel"))
local WatchModel = require(Models:WaitForChild("WatchModel"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local ShelfView = {}

local SHOES = { "objets/baskets", "objets/patins", "objets/bottes_fusees" }
-- Bois des étagères de chaque boutique, et tissu de l'étal
local WOODS = {
	art = Color3.fromRGB(184, 115, 58),
	prize = Color3.fromRGB(143, 91, 255),
	fossil = Color3.fromRGB(142, 151, 173),
	wreck = Color3.fromRGB(150, 98, 62),
	kiosk = Color3.fromRGB(176, 134, 255),
	cloud = Color3.fromRGB(255, 160, 208),
}
-- Encre des bocaux exposés : une couleur par palier, on ne les confond pas
local INKS = ModelKit.PAINTS
-- Un rien au-dessus de la planche : au ras, leur contour la traverse en éclats noirs
local CLEAR = 0.05
-- Le planeur exposé est ouvert, bien plus petit que le vrai ; la queue, un peu moins grande
local WING_SCALE, TAIL_SCALE = 0.47, 0.8
-- L'article acheté : temps du saut vers le joueur, puis de l'étagère vide, puis du suivant qui se pose
local LEAP, GONE, SETTLE = 0.5, 0.25, 0.18

-- [boutique][clé] = { base, pieces = { { part, offset } }, model } ; `taking` : ceux qui viennent d'être achetés
local shelves: { [string]: { [string]: any } } = {}
local taking: { any } = {}
local folder = Instance.new("Folder")
folder.Name = "Shelves"
-- Ce que montre une boutique qui n'est pas toujours là (Cloud Shop) : rangé hors du monde tant que son étage n'est pas peint
local away = Instance.new("Folder")
local isAway: { [string]: boolean } = {}

-- Cette méthode permet de nommer la place d'un article : toutes les cases vides partagent la même, tous les crans d'une boutique aussi.
local function keyOf(kind: string, tier: number): string
	return if kind == "notch"
		then "notch"
		elseif kind == "scribble" then `scribble{math.min(tier, #Upgrades.LISTS.scribble + 1)}`
		else `{kind}{tier}`
end

-- Cette méthode permet de changer la taille de toutes les pièces d'un article exposé.
local function rescale(pieces: { any }, scale: number)
	for _, piece in pieces do
		piece.offset = piece.offset.Rotation + piece.offset.Position * scale
		-- L'encre d'un bocal a déjà sa hauteur, plus petite que celle du bocal plein
		ModelKit.resize(piece, (if piece.hull then piece.size else piece.part.Size) * scale)
	end
end

-- Cette méthode permet de fabriquer un article, posé à l'origine et tourné vers +Z ; `wide` : sa largeur (Shelves.place) ; `shift` : ce qui met son pied à zéro.
local function build(article, wide: number): ({ model: Model, pieces: { any } }, CFrame)
	local kind, tier = article.kind, article.tier
	if kind == "pot" then
		local kit, liquids = PotModel.build(tier)
		PotModel.setLevel(liquids, 0.7)
		local kept = {}
		for _, piece in kit.pieces do
			-- La planche qui les tient au dos ne sert à rien ici
			if string.sub(piece.part.Name, 1, 5) == "Board" then
				piece.part:Destroy()
			else
				if piece.part.Name == "Paint" then
					piece.part.Color = INKS[tier % #INKS + 1]
				end
				table.insert(kept, piece)
			end
		end
		kit.pieces = kept
		local scale = Shelves.POT_SCALE
		rescale(kept, scale)
		local _, _, tall = PotModel.back(tier)
		return kit, CFrame.new(0, (tall / 2 + 0.19) * scale + CLEAR, 0)
	elseif kind == "brush" then
		-- Debout, poils en l'air, le manche dans un pied
		local kit = BrushModel.build(tier)
		local up = CFrame.new(0, 1.85 + CLEAR, 0) * CFrame.Angles(math.rad(90), 0, 0)
		kit:add({
			shape = "tube",
			size = Vector3.new(0.9, 1.7, 1.7),
			at = up:Inverse() * CFrame.new(0, 0.45, 0) * ModelKit.UPRIGHT,
			color = ModelKit.GOLD,
			outline = 0.1,
			name = "Holder",
		})
		return kit, up
	elseif kind == "notch" then
		return WatchModel.build(), CFrame.new(0, 1.6 + CLEAR, 0) * CFrame.Angles(0, math.pi, 0)
	elseif kind == "glider" then
		-- Debout sur ses deux bouts, le dessus vers qui le regarde
		local kit = GliderModel.open(true, true)
		rescale(kit.pieces, WING_SCALE)
		return kit, CFrame.new(0, 3.5 * WING_SCALE + CLEAR, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	elseif kind == "tail" then
		local kit = TailModel.build(true)
		rescale(kit.pieces, TAIL_SCALE)
		return kit, CFrame.new(-1.7 * TAIL_SCALE, 1.09 * TAIL_SCALE + CLEAR, 0) * CFrame.Angles(0, math.rad(82), 0)
	elseif kind == "shoes" then
		local model = Instance.new("Model")
		local pieces = Paper.cutout(SHOES[tier], wide * 64 / Art.size(SHOES[tier]).X)
		for _, piece in pieces do
			piece.part.Parent = model
		end
		return { model = model, pieces = pieces }, CFrame.new()
	end
	-- Une case : son gribouillis debout, ou un carton vide
	local model, part = Instance.new("Model"), nil
	if article.id then
		local sticker = StickerModel.build(article.id, true)
		local small = 3.6 / sticker.size.Y
		part = sticker.part
		part.Size = Vector3.new(sticker.size.X * small, 3.6, 0.05)
	else
		part = Paper.part("Slot", Vector3.new(3, 3, 0.05))
		local canvas = Paper.canvas(part, Enum.NormalId.Front, 3, 3)
		Paper.image(canvas, "atelier/case_vide", 1)
		Ui.text(
			{ Size = UDim2.fromScale(1, 0.94), Text = "+", TextSize = 60, TextColor3 = WOODS.kiosk, ZIndex = 2 },
			canvas
		)
	end
	part.Parent = model
	return { model = model, pieces = { { part = part, offset = CFrame.new() } } },
		CFrame.new(0, part.Size.Y / 2, 0) * CFrame.Angles(0, math.pi, 0)
end

-- Cette méthode permet de poser toutes les pièces d'un article quelque part.
local function put(item, at: CFrame)
	for _, piece in item.pieces do
		piece.part.CFrame = at * item.shift * piece.offset
	end
end

-- Cette méthode permet de garnir une boutique de tous ses articles, chacun à sa place.
local function stock(shop: string, tierOf: (kind: string) -> number)
	local items = {}
	for _, article in Upgrades.shelf(shop, tierOf) do
		-- Le distributeur a son propre affichage (DispenserView)
		if article.kind ~= "ball" then
			local kit, shift = build(article, Shelves.place(shop, article.kind, article.tier).wide)
			local item = {
				model = kit.model,
				pieces = kit.pieces,
				shift = shift,
				base = Shelves.stand(shop, article.kind, article.tier),
			}
			put(item, item.base)
			item.model.Name = `{shop}_{keyOf(article.kind, article.tier)}`
			item.model.Parent = folder
			items[keyOf(article.kind, article.tier)] = item
		end
	end
	shelves[shop] = items
end

-- Cette méthode permet de monter les planches d'une salle, ou l'étal du kiosque, et ce qui arrête le joueur dessous.
local function furnish(shop: string)
	local kit = ModelKit.new(`{shop}_boards`)
	local frame, color = Shelves.frame(shop), WOODS[shop]
	local boards = if shop == Upgrades.KIOSK then { Shelves.STALL } else Shelves.BOARDS[shop]
	for _, board in boards do
		local top = board.top
		local at = frame * CFrame.new(board.x, 0, board.z)
		kit:add({
			shape = "box",
			size = Vector3.new(board.wide, Shelves.THICK, board.deep),
			at = at * CFrame.new(0, top - Shelves.THICK / 2, 0),
			color = if shop == Upgrades.KIOSK then ModelKit.PAPER else color,
			outline = 0.14,
			name = "Board",
		})
		local under = top - Shelves.THICK
		if shop == Upgrades.KIOSK then
			-- Le tissu rayé de l'étal
			local bands = 7
			for band = 1, bands do
				kit:add({
					shape = "box",
					size = Vector3.new((board.wide - 0.6) / bands, under, board.deep - 0.6),
					at = at * CFrame.new((band - (bands + 1) / 2) * (board.wide - 0.6) / bands, under / 2, 0),
					color = if band % 2 == 0 then ModelKit.PAPER else color,
					name = "Cloth",
				})
			end
		else
			-- Deux montants pleins, un à chaque bout
			local isAlongX = board.wide > board.deep
			for _, side in { -1, 1 } do
				local gap = (if isAlongX then board.wide else board.deep) / 2 - 0.5
				kit:add({
					shape = "box",
					size = if isAlongX
						then Vector3.new(0.5, under, board.deep - 0.4)
						else Vector3.new(board.wide - 0.4, under, 0.5),
					at = at
						* CFrame.new(if isAlongX then side * gap else 0, under / 2, if isAlongX then 0 else side * gap),
					color = color,
					outline = 0.1,
					name = "Leg",
				})
			end
		end
		-- Invisible : la caméra de Roblox bondit devant ce qui est visible et solide
		kit:add({
			shape = "box",
			size = Vector3.new(board.wide, 9, board.deep),
			at = at * CFrame.new(0, 4.5, 0),
			color = color,
			transparency = 1,
			collide = true,
			name = "Blocker",
		})
	end
	local panel = (Shelves.PANELS :: any)[shop]
	if panel then
		-- Assez loin du mur pour que son contour n'y entre pas : le mur se verrait entre les deux
		kit:add({
			shape = "box",
			size = Vector3.new(panel.wide, panel.high - panel.low, 0.15),
			at = frame * CFrame.new(0, (panel.high + panel.low) / 2, 0.24 - Shelves.ROOM.halfZ),
			color = panel.color,
			outline = 0.14,
			name = "Panel",
		})
	end
	kit.model.Parent = folder
end

-- Cette méthode permet de montrer ou de ranger tout ce que montre une boutique : à l'étage 3 du château, elle n'est là qu'une fois l'étage peint.
function ShelfView.setShown(shop: string, isShown: boolean)
	if isAway[shop] == not isShown then
		return
	end
	isAway[shop] = not isShown
	local from, to = if isShown then away else folder, if isShown then folder else away
	for _, model in from:GetChildren() do
		if string.find(model.Name, shop .. "_", 1, true) == 1 then
			model.Parent = to
		end
	end
end

-- Cette méthode permet de garnir toutes les boutiques lorsque le client démarre ; `tierOf` : voir Upgrades.reader.
function ShelfView.start(tierOf: (kind: string) -> number)
	for shop in Layout.SHOPS do
		if not Zones.isShopComing(shop) then
			furnish(shop)
			stock(shop, tierOf)
		end
	end
	folder.Parent = workspace
end

-- Cette méthode permet de copier un article pour le montrer dans sa fiche ; nil si une image lui suffit. Renvoie la copie, posée au pied de
-- `ShelfView.at`, sans ses toiles : une vignette ne les dessine pas.
function ShelfView.copy(shop: string, kind: string, tier: number): Model?
	local item = shelves[shop] and shelves[shop][keyOf(kind, tier)]
	if not item or kind == "shoes" or kind == "scribble" then
		return nil
	end
	return item.model:Clone()
end

-- Cette méthode permet de situer le milieu d'un article dans le monde, là où l'on fête son achat.
function ShelfView.middle(shop: string, kind: string, tier: number): Vector3
	return (Shelves.stand(shop, kind, tier) * CFrame.new(0, Shelves.place(shop, kind, tier).tall / 2, 0)).Position
end

-- Cette méthode permet de faire sauter un article acheté de son étagère jusqu'à son joueur ; `goal` donne sa place à chaque image.
function ShelfView.take(shop: string, kind: string, tier: number, goal: () -> Vector3)
	local item = shelves[shop] and shelves[shop][keyOf(kind, tier)]
	if item and not table.find(taking, item) then
		item.age, item.goal = 0, goal
		table.insert(taking, item)
	end
end

-- Cette méthode permet d'animer les articles qui s'en vont ; tous les autres ne bougent jamais.
function ShelfView.step(dt: number)
	for index = #taking, 1, -1 do
		local item = taking[index]
		item.age += dt
		local t = item.age / LEAP
		if t < 1 then
			-- Il s'accroupit, bondit, et tombe dans les bras de son joueur en tournant une fois
			local from = item.base.Position
			local at = from:Lerp(item.goal(), t * t) + Vector3.new(0, 2.6 * 4 * t * (1 - t), 0)
			put(item, item.base.Rotation * CFrame.Angles(0, t * t * math.pi * 2, 0) + at)
		elseif item.age < LEAP + GONE then
			put(item, item.base - Vector3.new(0, 80, 0))
		else
			local drop = 1 - math.min((item.age - LEAP - GONE) / SETTLE, 1)
			put(item, item.base + Vector3.new(0, drop * drop * 1.6, 0))
			if drop == 0 then
				table.remove(taking, index)
			end
		end
	end
end

return ShelfView
