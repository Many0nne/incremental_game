-- Présentoirs de l'atelier : pour chaque famille, le prochain article en vrai volume, qui tourne ; son prix se lit de tout près.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Zones = require(Shared:WaitForChild("Zones"))
local Format = require(script.Parent:WaitForChild("Format"))
local NearTag = require(script.Parent:WaitForChild("NearTag"))
local Models = Shared:WaitForChild("Models")
local BrushModel = require(Models:WaitForChild("BrushModel"))
local PotModel = require(Models:WaitForChild("PotModel"))
local WatchModel = require(Models:WaitForChild("WatchModel"))
local StickerModel = require(Models:WaitForChild("StickerModel"))

local ShopView = {}

local GREEN, GREY = Color3.fromRGB(86, 214, 110), Color3.fromRGB(214, 214, 224)
-- Une étiquette se lit en entier à cette distance du présentoir, celle de son bouton d'achat (studs), et plus du tout à celle-ci
local TAG_NEAR, TAG_FAR = 11, 17
local player = Players.LocalPlayer
local tierOf = Upgrades.reader(player)
local stands = {}
local clock = 0
-- Invite du présentoir des cases, quand il n'a plus rien à vendre lui-même
local notebookPrompt: ProximityPrompt

-- Cette méthode permet de construire l'article exposé lorsqu'un nouveau palier est à vendre ; renvoie le kit et sa hauteur.
local function buildItem(kind: string, tier: number, item)
	if kind == "brush" then
		return BrushModel.build(tier),
			CFrame.new(0, 3.4, 0) * CFrame.Angles(math.rad(-52), 0, 0) * CFrame.new(0, 0, 1.4)
	elseif kind == "pot" then
		local kit, liquids = PotModel.build(tier)
		PotModel.setLevel(liquids, 0.65)
		return kit, CFrame.new(0, 2.3, -1.2)
	elseif kind == "shoes" then
		-- En attendant leur dessin : une paire de semelles
		local kit = ModelKit.new("Shoes")
		for _, side in { -1, 1 } do
			kit:add({
				shape = "box",
				size = Vector3.new(1.2, 1, 3),
				at = CFrame.new(side * 0.9, 0, 0),
				color = ModelKit.PAINTS[tier],
				outline = 0.18,
				name = "Shoe",
			})
		end
		return kit, CFrame.new(0, 1.4, 0)
	elseif kind == "notch" then
		return WatchModel.build(), CFrame.new(0, 2.2, 0)
	end
	-- Un autocollant à deux faces, rangé comme un modèle à une seule pièce
	local sticker = StickerModel.build(item.id, true)
	local model = Instance.new("Model")
	sticker.part.Parent = model
	return { model = model, pieces = { { part = sticker.part, offset = CFrame.new(0, sticker.size.Y / 2, 0) } } },
		CFrame.new()
end

-- Cette méthode permet de créer l'étiquette d'un présentoir lorsque l'atelier apparaît.
local function buildTag(part: BasePart)
	-- Ancrée à une pièce à elle : le plateau du présentoir est un cylindre couché, dont l'axe fausse les décalages
	local anchor = Instance.new("Part")
	anchor.Name = "TagAnchor"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.Position = part.Position + Vector3.new(0, 9.4, 0)
	anchor.Parent = workspace
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(8.6, 4.4)
	gui.LightInfluence = 0
	gui.Adornee = anchor
	gui.ResetOnSpawn = false
	local card = Instance.new("Frame")
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundColor3 = ModelKit.PAPER
	card.Parent = gui
	local rounded = Instance.new("UICorner")
	rounded.CornerRadius = UDim.new(0.14, 0)
	rounded.Parent = card
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Thickness = 3
	edge.Color = ModelKit.INK
	edge.Parent = card

	-- Cette méthode permet d'ajouter une ligne de texte lorsque l'étiquette se construit.
	local function line(y: number, height: number, font: Enum.Font): TextLabel
		local label = Instance.new("TextLabel")
		label.Position = UDim2.fromScale(0.05, y)
		label.Size = UDim2.fromScale(0.9, height)
		label.BackgroundTransparency = 1
		label.Font = font
		label.TextScaled = true
		label.TextColor3 = ModelKit.INK
		label.Parent = card
		return label
	end
	local name = line(0.06, 0.3, Enum.Font.FredokaOne)
	local perk = line(0.37, 0.2, Enum.Font.FredokaOne)

	local price = Instance.new("TextLabel")
	price.AnchorPoint = Vector2.new(0.5, 0)
	price.Position = UDim2.fromScale(0.5, 0.62)
	price.Size = UDim2.fromScale(0.7, 0.28)
	price.Font = Enum.Font.FredokaOne
	price.TextScaled = true
	price.TextColor3 = ModelKit.INK
	price.Parent = card
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.4, 0)
	corner.Parent = price
	local border = Instance.new("UIStroke")
	border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	border.Thickness = 2
	border.Color = ModelKit.INK
	border.Parent = price
	gui.Parent = player:WaitForChild("PlayerGui")
	return {
		gui = gui,
		near = NearTag.new(gui, TAG_NEAR, TAG_FAR),
		anchor = anchor,
		name = name,
		perk = perk,
		price = price,
	}
end

-- Cette méthode permet de mettre un présentoir à jour lorsque les pièces ou les paliers du joueur changent.
local function refresh(stand)
	local kind = stand.kind
	local tier = tierOf(kind)
	local coins = player:GetAttribute("Coins") or 0
	local following = Upgrades.next(kind, tierOf)
	-- La suite se vend dans une autre zone : ce présentoir-ci est vide
	local item = if following and following.shop == stand.shop then following else nil
	-- Un cran change de boutique avec le pinceau, sans changer de palier
	local shown = if item then `{tier}` else ""
	if stand.shown ~= shown then
		stand.shown = shown
		if stand.kit then
			stand.kit.model:Destroy()
			stand.kit = nil
		end
		if item then
			stand.kit, stand.offset = buildItem(kind, tier + 1, item)
			stand.kit.model.Parent = workspace
		end
	end
	if item then
		local affordable = coins >= item.price
		stand.tag.name.Text = item.name
		stand.tag.perk.Text = item.perk
		stand.tag.price.Text = `{Format.number(item.price)} coins`
		stand.tag.price.BackgroundColor3 = if affordable then GREEN else GREY
		stand.prompt.ObjectText = item.name
		stand.prompt.ActionText = if affordable then "Buy!" else `Need {Format.number(item.price - coins)} more`
	else
		stand.tag.name.Text = if kind == "notch" then "Full speed!" else "All yours!"
		stand.tag.perk.Text = if following then "More, further up!" else "That's all of them"
		stand.tag.price.Text = if following then Zones.SHOPS[following.shop] else "MAX"
		stand.tag.price.BackgroundColor3 = ModelKit.GOLD
	end
	stand.prompt.Enabled = item ~= nil
	if kind == "scribble" then
		-- Après la dernière case du présentoir, les suivantes s'achètent dans le carnet
		local price = if item then nil else Upgrades.slotPrice(tier + 1)
		notebookPrompt.Enabled = price ~= nil
		if price then
			stand.tag.name.Text = `Crew slot {tier + 1}`
			stand.tag.perk.Text = "In your notebook"
			stand.tag.price.Text = `{Format.number(price)} coins`
			stand.tag.price.BackgroundColor3 = if coins >= price then GREEN else GREY
		end
	end
end

-- Cette méthode permet de relier les présentoirs du décor à l'état du joueur lorsque le client démarre ; `openNotebook` ouvre le
-- carnet.
function ShopView.start(openNotebook: () -> ())
	local folder = workspace:WaitForChild("World"):WaitForChild("Stands")
	for shop in Layout.SHOPS do
		for _, kind in Upgrades.KINDS do
			local isSold = if kind == "scribble" or shop == "kiosk"
				then kind == "scribble" and shop == "kiosk"
				else Layout.standOf(shop, kind) ~= nil
			if isSold then
				local part = folder:WaitForChild(`{shop}_{kind}`) :: BasePart
				local prompt = part:WaitForChild("Buy") :: ProximityPrompt
				table.insert(stands, { shop = shop, kind = kind, part = part, prompt = prompt, tag = buildTag(part) })
			end
		end
	end
	notebookPrompt = Instance.new("ProximityPrompt")
	notebookPrompt.ObjectText = "Crew slots"
	notebookPrompt.ActionText = "Open your notebook"
	notebookPrompt.MaxActivationDistance = 11
	notebookPrompt.RequiresLineOfSight = false
	notebookPrompt.KeyboardKeyCode = Enum.KeyCode.E
	notebookPrompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	notebookPrompt.Enabled = false
	notebookPrompt.Parent = folder:WaitForChild("kiosk_scribble")
	notebookPrompt.Triggered:Connect(openNotebook)

	-- Cette méthode permet de tout rafraîchir lorsqu'un attribut utile change.
	local function refreshAll()
		for _, stand in stands do
			refresh(stand)
		end
	end
	for _, name in { "Coins", "PotTier", "BrushTier", "BrushNotch", "Slots", "ShoeTier" } do
		player:GetAttributeChangedSignal(name):Connect(refreshAll)
	end
	refreshAll()
end

-- Cette méthode permet de connaître la place du présentoir le plus proche de cette famille lorsqu'un achat doit être fêté.
function ShopView.position(kind: string): Vector3
	local camera = workspace.CurrentCamera.CFrame.Position
	local best, bestDistance = Layout.STANDS[kind], math.huge
	for _, stand in stands do
		local distance = (stand.part.Position - camera).Magnitude
		if stand.kind == kind and distance < bestDistance then
			best, bestDistance = { x = stand.part.Position.X, z = stand.part.Position.Z }, distance
		end
	end
	return Vector3.new(best.x, Layout.floorAt(best.x, best.z) + 3, best.z)
end

-- Cette méthode permet de faire tourner les articles exposés et de montrer les prix de tout près ; `from` : position du joueur.
function ShopView.step(dt: number, from: Vector3?)
	clock += dt
	local camera = workspace.CurrentCamera.CFrame.Position
	for _, stand in stands do
		-- Une étiquette collée à la caméra boucherait la vue (joueur qui rentre à reculons)
		local isInFace = (camera - stand.tag.anchor.Position).Magnitude <= 12
		NearTag.step(stand.tag.near, dt, from, stand.part.Position, if isInFace then false else nil)
		if stand.kit and (camera - stand.part.Position).Magnitude < 130 then
			-- Un tour lent, sans rebond : il s'expose, il n'appelle pas
			local base = CFrame.new(stand.part.Position + Vector3.new(0, 0.2, 0))
				* CFrame.Angles(0, clock * 0.6, 0)
				* stand.offset
			for _, piece in stand.kit.pieces do
				piece.part.CFrame = base * piece.offset
			end
		end
	end
end

return ShopView
