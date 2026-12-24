-- La barre des objets de Smudge, en bas au milieu : une case par objet déjà eu, son image, sa touche, combien il en reste. Un appui ou sa touche s'en
-- sert aussitôt ; la souris dessus, le doigt qui reste ou la manette qui la choisit dit ce qu'il fait. Le pinceau n'y est pas : il est toujours en
-- main. Ne décide de rien : le serveur répond par l'événement "pocket" (server/Pocket).
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HudLayout = require(Shared:WaitForChild("HudLayout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Pocket = require(Shared:WaitForChild("Pocket"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local PocketView = {}

local INK, PAPER, GOLD, SOFT = ModelKit.INK, ModelKit.PAPER, ModelKit.GOLD, Color3.fromRGB(110, 100, 145)
-- Case vide : son image pâlit
local SPENT = 0.65
-- Secondes du doigt posé avant que la case parle au lieu de servir ; temps de la phrase d'un nouvel objet
local HOLD, TOLD = 0.4, 5
-- La phrase : largeur de sa bulle, lettres qui tiennent sur une ligne, et hauteur avec une ou deux lignes
local BUBBLE_WIDE, LETTERS, ONE_LINE, TWO_LINES = 400, 41, 66, 86

local bar: Frame, bubble: Frame, padKey: TextLabel
local ui: any = {}
local cells: { any } = {}
local onUse: any = nil
local scale, clock = 1, 0
-- Objets déjà eus, tels qu'affichés ; `known` : ceux qu'il avait en arrivant, qui ne s'annoncent pas
local had: { [string]: boolean } = {}
local known: { [string]: boolean }? = nil
local news: { string } = {}
-- L'objet dont la bulle est ouverte par le joueur, et celui qu'on lui annonce
local chosen: string? = nil
local told: string? = nil
local toldUntil = 0
local pressed: { id: string, at: number }? = nil

-- Cette méthode permet de se servir d'un objet, d'un appui ou d'une touche ; qui ne l'a jamais eu n'en demande rien.
function PocketView.use(id: string)
	if had[id] then
		PocketView.close()
		onUse(id)
	end
end

-- Cette méthode permet de refermer la bulle et de rendre la manette au jeu.
function PocketView.close()
	chosen, pressed = nil, nil
	if bar and GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(bar) then
		GuiService.SelectedObject = nil
	end
end

-- Cette méthode permet de choisir un objet à la manette (L1) : la croix passe d'une case à l'autre, A s'en sert, L1 encore la quitte.
function PocketView.focus()
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(bar) then
		PocketView.close()
		return
	end
	for _, cell in cells do
		if bar.Visible and cell.button.Visible then
			GuiService.SelectedObject = cell.button
			return
		end
	end
end

-- Cette méthode permet de savoir si le joueur joue au doigt.
local function isTouch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

-- Cette méthode permet de refermer la bulle d'une case qu'on quitte, sauf si une autre est déjà ouverte.
local function leave(id: string)
	if chosen == id then
		chosen = nil
	end
end

-- Cette méthode permet de fabriquer la case d'un objet : image, touche dans un coin, compte dans l'autre, et les secondes d'attente par-dessus.
local function newCell(index: number, item)
	local button = Ui.new("TextButton", {
		Name = item.id,
		BackgroundColor3 = PAPER,
		AutoButtonColor = false,
		Selectable = true,
		Text = "",
		Visible = false,
		-- Un peu de travers, comme des morceaux de papier collés
		Rotation = ({ -2, 1, -1 })[index] or 0,
		SelectionOrder = index,
	}, bar)
	local edge = Ui.felt(button, 14, 4)
	local icon = Paper.image(button, item.image, 2)
	icon.AnchorPoint, icon.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.52)
	icon.Size = UDim2.fromScale(0.78, 0.78)
	icon.ScaleType = Enum.ScaleType.Fit
	local key = Ui.text({
		Position = UDim2.fromOffset(-5, -7),
		Size = UDim2.fromOffset(26, 26),
		BackgroundTransparency = 0,
		BackgroundColor3 = PAPER,
		Text = tostring(index),
		TextSize = 20,
		ZIndex = 5,
	}, button)
	Ui.felt(key, 8, 2)
	local count = Ui.text({
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, 4, 1, 5),
		Size = UDim2.fromOffset(44, 28),
		TextSize = 24,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 5,
	}, button, true)
	local wait = Ui.text({
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = INK,
		BackgroundTransparency = 0.45,
		TextSize = 24,
		Visible = false,
		ZIndex = 4,
	}, button, true)
	Ui.new("UICorner", { CornerRadius = UDim.new(0, 14) }, wait)
	button.MouseEnter:Connect(function()
		-- Au doigt aussi, Roblox annonce une entrée juste avant l'appui
		if not isTouch() then
			chosen = item.id
		end
	end)
	button.MouseLeave:Connect(function()
		if not isTouch() then
			leave(item.id)
		end
	end)
	button.SelectionGained:Connect(function()
		chosen = item.id
	end)
	button.SelectionLost:Connect(function()
		leave(item.id)
	end)
	button.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch then
			pressed = { id = item.id, at = clock }
		end
	end)
	button.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch then
			leave(item.id)
			-- `Activated` arrive après : il lit encore la durée de l'appui
			task.defer(function()
				pressed = nil
			end)
		end
	end)
	button.Activated:Connect(function()
		-- Resté appuyé : il lisait, il ne s'en sert pas
		if not (pressed and pressed.id == item.id and clock - pressed.at >= HOLD) then
			PocketView.use(item.id)
		end
	end)
	return { id = item.id, button = button, edge = edge, icon = icon, key = key, count = count, wait = wait }
end

-- Cette méthode permet de construire la barre, cachée, dans l'interface (`root`, déjà à l'échelle) ; `use` envoie la demande au serveur.
function PocketView.start(root: Instance, use: (id: string) -> ())
	onUse = use
	bar = Ui.new("Frame", {
		Name = "Pocket",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -HudLayout.BAR_MARGIN),
		BackgroundTransparency = 1,
		Visible = false,
	}, root)
	for index, item in Pocket.LIST do
		cells[index] = newCell(index, item)
	end
	-- À la manette, le bouton qui mène à la barre, à côté d'elle
	padKey = Ui.text({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(0, -10, 0.5, 0),
		Size = UDim2.fromOffset(36, 28),
		BackgroundTransparency = 0,
		BackgroundColor3 = PAPER,
		Text = "L1",
		TextSize = 20,
		Visible = false,
	}, bar)
	Ui.felt(padKey, 8, 2)
	bubble = Ui.new("Frame", {
		Name = "PocketWords",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(BUBBLE_WIDE, TWO_LINES),
		BackgroundColor3 = PAPER,
		Visible = false,
		ZIndex = 10,
	}, root)
	Ui.felt(bubble, 16, 4)
	ui.name = Ui.text({
		Position = UDim2.fromOffset(14, 6),
		Size = UDim2.new(1, -28, 0, 28),
		TextSize = 25,
		ZIndex = 11,
	}, bubble)
	ui.words = Ui.text({
		Position = UDim2.fromOffset(14, 34),
		Size = UDim2.new(1, -28, 1, -40),
		TextColor3 = SOFT,
		TextSize = 20,
		TextWrapped = true,
		ZIndex = 11,
	}, bubble)
end

-- Cette méthode permet de suivre l'échelle de l'interface lorsque l'écran change.
function PocketView.layout(ratio: number)
	scale = ratio
end

-- Cette méthode permet de relever les objets déjà eus, et d'annoncer une fois chacun de ceux qui sont nouveaux depuis l'arrivée.
local function readHad(get: (name: string) -> any)
	had = {}
	for id in string.gmatch(get("PocketHad") or "", "%a+") do
		had[id] = true
	end
	-- Tant que la sauvegarde n'est pas là, on ne sait pas ce qu'il avait
	if get("PocketHad") == nil then
		return
	end
	if not known then
		known = table.clone(had)
		return
	end
	for _, item in Pocket.LIST do
		if had[item.id] and not known[item.id] then
			known[item.id] = true
			table.insert(news, item.id)
		end
	end
end

-- Cette méthode permet de tenir la barre à jour ; `get` lit un attribut du joueur, `isHidden` : un écran est ouvert ou un personnage parle.
-- Renvoie la place qu'elle prend en bas (0 : pas de barre), et si sa bulle est ouverte : la consigne lui laisse alors la place.
function PocketView.step(dt: number, get: (name: string) -> any, isHidden: boolean): (number, boolean)
	clock += dt
	readHad(get)
	local counts = Pocket.read(get("Pocket"))
	local shown = {}
	for index, item in Pocket.LIST do
		if had[item.id] then
			table.insert(shown, index)
		end
		cells[index].button.Visible = had[item.id] == true
	end
	bar.Visible = #shown > 0 and not isHidden
	if not bar.Visible then
		PocketView.close()
		bubble.Visible = false
		return 0, false
	end

	local place = HudLayout.bar(#shown, scale)
	bar.Size = UDim2.fromOffset(place.wide, place.side)
	local device = UserInputService.PreferredInput
	padKey.Visible = device == Enum.PreferredInput.Gamepad
	local wait = get("SignWait") or 0
	for order, index in shown do
		local cell = cells[index]
		local count = counts[cell.id]
		local isWaiting = cell.id == "sign" and wait > 0 and count > 0
		cell.button.Size = UDim2.fromOffset(place.side, place.side)
		cell.button.Position = UDim2.fromOffset((order - 1) * (place.side + HudLayout.SLOT_GAP), 0)
		cell.button.BackgroundColor3 = if chosen == cell.id then GOLD elseif count > 0 then PAPER else ModelKit.PAGE
		cell.edge.Transparency = if count > 0 then 0 else 0.5
		cell.icon.ImageTransparency = if count > 0 then 0 else SPENT
		cell.count.Text = `x{count}`
		cell.count.Visible = count > 0
		cell.key.Visible = device == Enum.PreferredInput.KeyboardAndMouse
		cell.wait.Visible = isWaiting
		cell.wait.Text = `{wait}s`
	end

	if pressed and clock - pressed.at >= HOLD then
		chosen = pressed.id
	end
	if clock >= toldUntil then
		told = table.remove(news, 1)
		toldUntil = if told then clock + TOLD else 0
	end
	local id = chosen or told
	bubble.Visible = id ~= nil
	if id then
		local item = Pocket.BY_ID[id]
		ui.name.Text, ui.words.Text = item.name, item.words
		bubble.Size = UDim2.fromOffset(BUBBLE_WIDE, if #item.words <= LETTERS then ONE_LINE else TWO_LINES)
		bubble.Position = UDim2.new(0.5, 0, 1, -(place.top + 14))
	end
	return place.top, bubble.Visible
end

return PocketView
