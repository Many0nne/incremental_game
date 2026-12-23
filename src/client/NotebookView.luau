-- Le carnet : une page de cahier avec les quatorze autocollants (en ombre, ceux qui manquent), l'équipe en haut, et à droite la
-- fiche de ce qu'on a touché. Toucher une case puis un autocollant, ou l'inverse, les échange ; seulement à l'atelier.
-- Tout tient sans défilement sur un téléphone. Ne décide de rien : il demande, le serveur répond par un événement.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Album = require(Shared:WaitForChild("Album"))
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Rarity = require(Shared:WaitForChild("Rarity"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Format = require(script.Parent:WaitForChild("Format"))
local MoveDemo = require(script.Parent:WaitForChild("MoveDemo"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local NotebookView = { isOpen = false }

local INK, PAPER, GOLD = ModelKit.INK, ModelKit.PAPER, ModelKit.GOLD
local GREEN, GREY = Color3.fromRGB(86, 214, 110), Color3.fromRGB(214, 214, 224)
local WARNING, SOFT = Color3.fromRGB(255, 120, 90), Color3.fromRGB(110, 100, 145)
local RULE = Color3.fromRGB(186, 214, 240)
-- Page dessinée à cette hauteur, large de MIN à MAX selon l'écran, puis mise à l'échelle
local HEIGHT, MIN, MAX = 680, 1180, 1420
-- Colonnes : reliure à gauche, fiche à droite
local LEFT, SHEET = 62, 304
local COLUMNS = 7
local ROWS = math.ceil(#Characters.LIST / COLUMNS)
local GRID_TOP = 176
-- Un doigt a besoin de 44 px : largeur au moins d'une case, une fois à l'échelle d'un téléphone
local SLOT = 100
local SIGNS = { "interface/signe_rouge", "interface/signe_bleu", "interface/signe_jaune" }
local TASTES = { "Runs to red first", "Runs to blue first", "Runs to yellow first" }

local gui, scale, page, notice, count
local sheet = {}
local slots, cells = {}, {}
local choice: any = {}
local album: any = nil
local context = { isHere = false, coins = 0, earned = nil :: string? }
local clock, shakeUntil, joyAt, joyId = 0, 0, -10, nil :: string?
local message, messageUntil = "", 0
local width = MIN
local isDirty = true
-- Envoie une demande au serveur ; posée par `NotebookView.start`
local ask: any = nil

-- Cette méthode permet de placer le signe de couleur d'un gribouillis : flamme, goutte, éclair, ou tache pour les violets.
local function signOf(id: string): string
	return SIGNS[Characters.BY_ID[id].ink or 0] or "interface/signe_tous"
end

-- Cette méthode permet de dire au joueur ce qui ne va pas : la consigne le répète en rouge et tremble.
function NotebookView.refuse(text: string)
	message, messageUntil, shakeUntil = text, clock + 2.2, clock + 0.35
	isDirty = true
	Audio.play("deny")
end

-- Cette méthode permet d'envoyer un échange, ou de rappeler qu'il se fait à l'atelier.
local function swap(slot: number?, id: string?)
	if not slot then
		return
	elseif not context.isHere then
		NotebookView.refuse("Swap your crew at the workshop!")
	elseif ask("equip", slot, id) then
		Audio.play("pop", 1.2)
	end
end

-- Cette méthode permet de toucher une case de l'équipe.
local function touchSlot(slot: number)
	if not album or slot > album.slots + 1 then
		return
	end
	local isArmed, wanted, id = Album.touchSlot(album, choice, slot)
	choice = isArmed
	isDirty = true
	if wanted then
		swap(wanted, id)
	else
		Audio.play("coin", 0.7)
	end
end

-- Cette méthode permet de toucher un autocollant de la page.
local function touchSticker(id: string)
	if not album then
		return
	end
	local next, wanted, chosen = Album.touchSticker(album, choice, id)
	choice = next
	isDirty = true
	joyAt, joyId = clock, id
	if wanted then
		swap(wanted, chosen)
	else
		Audio.play("coin", 0.85)
	end
end

-- Cette méthode permet d'acheter la case montrée par la fiche.
local function buySlot()
	if not album or not album.slotPrice or choice.slot ~= album.slots + 1 then
		return
	elseif not context.isHere then
		NotebookView.refuse("Buy slots at the workshop!")
	elseif context.coins < album.slotPrice then
		NotebookView.refuse(`You need {Format.number(album.slotPrice - context.coins)} more coins`)
	else
		ask("slot", nil, nil)
	end
end

-- Cette méthode permet de construire la feuille : papier, lignes bleues, trous de la reliure, bouton de fermeture.
local function buildPage(root: Instance)
	page = Ui.new("Frame", {
		Name = "Page",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = ModelKit.PAGE,
		Active = true,
	}, root)
	Ui.felt(page, 26, 6)
	for index = 1, 15 do
		Ui.new("Frame", {
			Position = UDim2.fromOffset(LEFT, 130 + (index - 1) * 36),
			Size = UDim2.new(1, -LEFT - 14, 0, 2),
			BackgroundColor3 = RULE,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
		}, page)
	end
	Ui.new("Frame", {
		Position = UDim2.fromOffset(LEFT - 8, 6),
		Size = UDim2.new(0, 3, 1, -12),
		BackgroundColor3 = Color3.fromRGB(255, 150, 160),
		BorderSizePixel = 0,
	}, page)
	for index = 1, 8 do
		local hole = Ui.new("Frame", {
			Position = UDim2.fromOffset(16, 34 + (index - 1) * 82),
			Size = UDim2.fromOffset(24, 24),
			BackgroundColor3 = INK,
		}, page)
		Ui.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, hole)
		local ring = Ui.new("Frame", {
			Position = UDim2.fromOffset(-28, 5),
			Size = UDim2.fromOffset(44, 13),
			BackgroundColor3 = Color3.fromRGB(150, 158, 196),
		}, hole)
		Ui.felt(ring, 7, 3)
	end
	notice = Ui.text({
		Position = UDim2.fromOffset(LEFT + 4, 126),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 40),
		BackgroundTransparency = 0,
		TextSize = 27,
	}, page)
	Ui.felt(notice, 14, 3)
	Ui.new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, notice)
	count = Ui.text({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -SHEET - 26, 0, 126),
		Size = UDim2.fromOffset(180, 40),
		TextSize = 27,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, page)
end

-- Cette méthode permet de construire une case de l'équipe : son occupant, un « + » si elle est vide, ou son prix.
local function buildSlot(index: number)
	local button = Ui.new("TextButton", {
		Name = `Slot{index}`,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = PAPER,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		SelectionOrder = index,
	}, page)
	local edge = Ui.felt(button, 18, 4)
	local mark = Ui.text({ Size = UDim2.fromScale(1, 0.94), TextSize = 64, Text = "+" }, button)
	local price = Ui.text({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 8),
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundTransparency = 0,
		TextSize = 23,
		ZIndex = 4,
	}, button)
	Ui.felt(price, 12, 3)
	button.Activated:Connect(function()
		touchSlot(index)
	end)
	slots[index] = {
		button = button,
		edge = edge,
		mark = mark,
		price = price,
		sticker = Ui.sticker(button, true, 2),
		index = index,
	}
end

-- Cette méthode permet de construire l'emplacement d'un gribouillis sur la page : autocollant, nom, étoiles, signe.
local function buildCell(index: number, character)
	local button = Ui.new("TextButton", {
		Name = character.id,
		BackgroundColor3 = GOLD,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		SelectionOrder = 100 + index,
	}, page)
	Ui.new("UICorner", { CornerRadius = UDim.new(0, 18) }, button)
	local cell = {
		id = character.id,
		index = index,
		button = button,
		sticker = Ui.sticker(button, true, 2),
		name = Ui.text({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 1, -66),
			Size = UDim2.new(1, 0, 0, 30),
			TextSize = 27,
			ZIndex = 4,
		}, button),
		sign = Paper.image(button, signOf(character.id), 5),
		check = Paper.image(button, "interface/case_cochee", 5),
		stars = {},
	}
	cell.sign.Size, cell.sign.Position = UDim2.fromOffset(38, 38), UDim2.fromOffset(2, 4)
	cell.check.Size, cell.check.Position = UDim2.fromOffset(38, 38), UDim2.new(1, -40, 0, 4)
	for star = 1, #Balance.stars.at do
		local image = Paper.image(button, "interface/etoile_vide", 4)
		image.Size = UDim2.fromOffset(25, 25)
		image.Position = UDim2.new(0.5, (star - 1 - #Balance.stars.at / 2) * 26, 1, -36)
		cell.stars[star] = image
	end
	button.Activated:Connect(function()
		touchSticker(character.id)
	end)
	cells[index] = cell
end

-- Cette méthode permet de construire la fiche de droite.
local function buildSheet()
	local frame = Ui.new("Frame", {
		Name = "Sheet",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 112),
		Size = UDim2.new(0, SHEET, 1, -126),
		BackgroundColor3 = PAPER,
	}, page)
	sheet.frame = frame
	Ui.felt(frame, 22, 4)
	sheet.sticker = Ui.sticker(frame, true, 2)
	sheet.sticker.frame.Size = UDim2.fromOffset(178, 178)
	sheet.mark = Ui.text({ Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 180), TextSize = 130 }, frame)
	sheet.name = Ui.text({ Position = UDim2.fromOffset(8, 182), Size = UDim2.new(1, -16, 0, 40), TextSize = 38 }, frame)
	sheet.pill = Ui.text({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 224),
		Size = UDim2.fromOffset(170, 32),
		BackgroundTransparency = 0,
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 24,
	}, frame)
	Ui.felt(sheet.pill, 17, 3)
	sheet.perk = Ui.text({
		Position = UDim2.fromOffset(14, 288),
		Size = UDim2.new(1, -28, 0, 56),
		TextSize = 25,
		TextWrapped = true,
		TextColor3 = SOFT,
	}, frame)
	-- Son coup, joué en boucle en haut de la fiche, et ce qu'il fait en six mots au plus
	sheet.move = Ui.new("Frame", {
		Name = "Move",
		Position = UDim2.fromOffset(12, 12),
		Size = UDim2.new(1, -24, 0, 168),
		BackgroundColor3 = ModelKit.PAGE,
		Visible = false,
	}, frame)
	Ui.felt(sheet.move, 16, 3)
	MoveDemo.start(sheet.move)
	sheet.does = Ui.text({
		Position = UDim2.fromOffset(12, 262),
		Size = UDim2.new(1, -24, 0, 58),
		TextSize = 26,
		TextWrapped = true,
	}, frame)
	sheet.sign = Paper.image(frame, "", 2)
	sheet.sign.Size, sheet.sign.Position = UDim2.fromOffset(36, 36), UDim2.fromOffset(20, 350)
	sheet.taste = Ui.text({
		Position = UDim2.fromOffset(64, 350),
		Size = UDim2.new(1, -72, 0, 36),
		TextSize = 23,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, frame)
	sheet.stars = {}
	for star = 1, #Balance.stars.at do
		sheet.stars[star] = Paper.image(frame, "interface/etoile_vide", 2)
		sheet.stars[star].Size = UDim2.fromOffset(40, 40)
		sheet.stars[star].Position = UDim2.new(0.5, (star - 1 - #Balance.stars.at / 2) * 44, 0, 390)
	end
	sheet.goal = Ui.text({ Position = UDim2.fromOffset(8, 432), Size = UDim2.new(1, -16, 0, 26), TextSize = 21 }, frame)
	-- En bas, l'encre qu'il a rapportée depuis toujours : de quoi comparer
	sheet.earned = Ui.new("Frame", {
		Name = "Earned",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.new(1, -28, 0, 66),
		BackgroundColor3 = Color3.fromRGB(214, 234, 255),
	}, frame)
	Ui.felt(sheet.earned, 16, 3)
	sheet.ink = Ui.text({
		Position = UDim2.fromOffset(6, 3),
		Size = UDim2.new(1, -12, 0, 36),
		TextSize = 34,
	}, sheet.earned)
	Ui.text({
		Position = UDim2.fromOffset(6, 38),
		Size = UDim2.new(1, -12, 0, 22),
		TextSize = 19,
		Text = "ink brought back",
		TextColor3 = SOFT,
	}, sheet.earned)
	sheet.buy = Ui.new("TextButton", {
		Name = "Buy",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 352),
		Size = UDim2.new(1, -36, 0, 92),
		AutoButtonColor = false,
		Font = Enum.Font.FredokaOne,
		TextSize = 34,
		TextColor3 = INK,
		SelectionOrder = 50,
	}, frame)
	Ui.felt(sheet.buy, 20, 4)
	sheet.buy.Activated:Connect(buySlot)
end

-- Cette méthode permet de construire le carnet, fermé, lorsque le client démarre ; `request` envoie une demande et renvoie faux
-- s'il faut attendre.
function NotebookView.start(request: (action: string, a: any, b: any) -> boolean)
	ask = request
	gui = Ui.new("ScreenGui", {
		Name = "Notebook",
		ResetOnSpawn = false,
		DisplayOrder = 10,
		Enabled = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		-- Sous les boutons de Roblox, qui sinon couvriraient les premières cases
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	})
	local veil = Ui.new("TextButton", {
		Name = "Veil",
		Position = UDim2.fromScale(-0.5, -0.5),
		Size = UDim2.fromScale(2, 2),
		BackgroundColor3 = INK,
		BackgroundTransparency = 0.45,
		AutoButtonColor = false,
		Text = "",
		Selectable = false,
	}, gui)
	veil.Activated:Connect(NotebookView.close)
	local root = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, gui)
	scale = Ui.new("UIScale", {}, root)
	buildPage(root)
	for index = 1, #Characters.LIST do
		buildSlot(index)
	end
	for index, character in Characters.LIST do
		buildCell(index, character)
	end
	buildSheet()
	local close = Ui.new("TextButton", {
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 8),
		Size = UDim2.fromOffset(100, 98),
		BackgroundColor3 = ModelKit.PAINTS[1],
		AutoButtonColor = false,
		Text = "",
		SelectionOrder = 40,
	}, page)
	Ui.felt(close, 22, 5)
	Ui.text({ Size = UDim2.fromScale(1, 1), Text = "X", TextSize = 54 }, close, true)
	close.Activated:Connect(NotebookView.close)

	-- Cette méthode permet d'adapter la page à l'écran : le plus grand possible, sans rien couper.
	local function relayout()
		local size = gui.AbsoluteSize
		scale.Scale = math.clamp(math.min(size.Y / (HEIGHT + 16), size.X / (MIN + 24)), 0.2, 1.3)
		width = math.clamp(size.X / scale.Scale - 24, MIN, MAX)
		root.Size = UDim2.fromOffset(width, HEIGHT)
		page.Size = UDim2.fromOffset(width, HEIGHT)
		isDirty = true
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	relayout()
end

-- Cette méthode permet d'ouvrir le carnet sur ce qui presse : une case vide, sinon un gribouillis qui attend.
function NotebookView.open()
	if NotebookView.isOpen or not album then
		return
	end
	NotebookView.isOpen, gui.Enabled, isDirty = true, true, true
	message = ""
	if album.empty and #album.waiting > 0 then
		choice = { slot = album.empty, isArmed = true }
	elseif #album.waiting > 0 then
		choice = { id = album.waiting[1] }
	else
		choice = { slot = 1, id = album.team[1], isArmed = false }
	end
	Audio.play("page", 1.3)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = slots[1].button
	end
end

-- Cette méthode permet de fermer le carnet lorsque le joueur le demande.
function NotebookView.close()
	if not NotebookView.isOpen then
		return
	end
	NotebookView.isOpen, gui.Enabled = false, false
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
		GuiService.SelectedObject = nil
	end
	Audio.play("page", 1.6)
end

-- Cette méthode permet de fêter dans le carnet la réponse du serveur : case achetée (aussitôt choisie) ou échange fait.
function NotebookView.confirm(event)
	isDirty = true
	if event.type == "slot" then
		Audio.play("buy")
		choice = { slot = event.slot, id = if event.id ~= "" then event.id else nil, isArmed = true }
	else
		Audio.play("double", 1.3)
		choice = { slot = event.slot, id = event.id }
		joyAt, joyId = clock, event.id
	end
end

-- Cette méthode permet de rafraîchir la rangée de l'équipe.
local function drawSlots()
	local shown = math.min(album.slots + (if album.slotPrice then 1 else 0), #slots)
	local room = width - LEFT - SHEET + 180
	local side = math.min(SLOT, room / shown - 8)
	local isWaiting = Album.isFree(album, choice.id)
	for index, slot in slots do
		slot.button.Visible = index <= shown
		if index <= shown then
			local id = album.team[index] or ""
			local isOwned = index <= album.slots
			slot.side = side
			slot.button.Size = UDim2.fromOffset(side, side)
			slot.button.Position = UDim2.fromOffset(LEFT + 6 + (index - 0.5) * (side + 8), 14 + SLOT / 2)
			Ui.showSticker(slot.sticker, if id ~= "" then id else nil)
			slot.sticker.frame.Size = UDim2.fromOffset(side * 0.84, side * 0.84)
			slot.sticker.frame.Position = UDim2.fromScale(0.5, 0.48)
			slot.mark.Visible = id == ""
			slot.mark.TextColor3 = if isOwned then SOFT else GREY
			slot.mark.TextSize = math.round(side * 0.62)
			slot.price.Visible = not isOwned
			slot.price.Text = Format.number(album.slotPrice or 0)
			slot.price.TextSize = if side < 90 then 19 else 23
			slot.price.BackgroundColor3 = if context.coins >= (album.slotPrice or math.huge) then GREEN else GREY
			local isChosen = choice.slot == index
			slot.edge.Color = if isChosen then ModelKit.PAINTS[1] else INK
			slot.edge.Thickness = if isChosen then 7 else 4
			slot.button.BackgroundColor3 = if not isOwned
				then Color3.fromRGB(240, 236, 226)
				elseif id == "" then Color3.fromRGB(255, 246, 190)
				else PAPER
			-- Une case qui attend quelqu'un bat : vide, ou prête à recevoir l'autocollant choisi
			slot.beats = context.isHere and isOwned and ((id == "" and #album.waiting > 0) or isWaiting)
		end
	end
end

-- Cette méthode permet de rafraîchir les quatorze autocollants.
local function drawCells()
	local wide = (width - LEFT - SHEET - 30) / COLUMNS
	local tall = (HEIGHT - GRID_TOP - 8) / ROWS
	for _, cell in cells do
		local copies = album.copies[cell.id]
		local column, row = (cell.index - 1) % COLUMNS, (cell.index - 1) // COLUMNS
		cell.button.Size = UDim2.fromOffset(wide - 6, tall - 6)
		cell.button.Position = UDim2.fromOffset(LEFT + 6 + column * wide, GRID_TOP + row * tall)
		cell.side = math.min(wide * 0.98, tall - 84)
		cell.x, cell.y = 0, tall / 2 - 74
		Ui.showSticker(cell.sticker, cell.id, copies == nil)
		cell.name.Text = if copies then Characters.BY_ID[cell.id].name else "???"
		cell.name.TextColor3 = if copies then INK else SOFT
		cell.sign.Visible = copies ~= nil
		cell.check.Visible = album.slotOf[cell.id] ~= nil
		local stars = Album.progress(copies or 1)
		for star, image in cell.stars do
			image.Visible = copies ~= nil
			local face = if star <= stars then "interface/etoile" else "interface/etoile_vide"
			if image.Name ~= face then
				Paper.setImage(image, face)
			end
		end
		cell.button.BackgroundTransparency = if choice.id == cell.id then 0.35 else 1
		cell.beats = context.isHere and choice.isArmed and Album.isFree(album, cell.id)
	end
end

-- Cette méthode permet d'écrire la fiche d'un gribouillis possédé, d'une ombre, ou d'une case.
local function drawSheet()
	local id = choice.id
	local copies = id and album.copies[id]
	local isSale = id == nil and choice.slot == album.slots + 1 and album.slotPrice ~= nil
	-- Un inconnu ne montre que son ombre : ni son coup, ni ce qu'il fait
	Ui.showSticker(sheet.sticker, if copies then nil else id, true)
	sheet.move.Visible, sheet.does.Visible, sheet.earned.Visible = copies ~= nil, copies ~= nil, copies ~= nil
	sheet.perk.Position = UDim2.fromOffset(14, if copies then 320 else 288)
	sheet.perk.Size = UDim2.new(1, -28, 0, if copies then 28 else 56)
	sheet.perk.TextSize = if copies then 21 else 25
	sheet.mark.Visible = id == nil
	sheet.mark.Text = if isSale then "+" else "?"
	sheet.mark.TextColor3 = GREY
	sheet.pill.Visible = id ~= nil
	sheet.sign.Visible, sheet.taste.Visible = copies ~= nil, copies ~= nil
	sheet.goal.Visible = copies ~= nil
	sheet.buy.Visible = isSale
	for _, star in sheet.stars do
		star.Visible = copies ~= nil
	end
	if not id then
		sheet.name.Text = if isSale then `Crew slot {choice.slot}` else "Empty slot"
		sheet.perk.Text = if isSale
			then "One more friend painting with you"
			elseif #album.waiting > 0 then "Tap a sticker to put it here"
			else "Open paper balls to fill it"
		if isSale then
			sheet.buy.Text = `{Format.number(album.slotPrice)} coins`
			sheet.buy.BackgroundColor3 = if context.isHere and context.coins >= album.slotPrice then GREEN else GREY
		end
		return
	end
	local character = Characters.BY_ID[id]
	local rarity = Rarity.BY_ID[character.rarity]
	sheet.pill.Text, sheet.pill.BackgroundColor3 = rarity.name, rarity.color
	if not copies then
		sheet.name.Text = "???"
		sheet.perk.Text = `Hides in {rarity.chance} of paper balls`
		return
	end
	sheet.name.Text = character.name
	sheet.perk.Text = character.perk
	sheet.does.Text = character.move
	sheet.ink.Text = Format.number(Album.earned(context.earned, id))
	MoveDemo.show(id)
	Paper.setImage(sheet.sign, signOf(id))
	sheet.taste.Text = TASTES[character.ink or 0] or "Runs to any color"
	local stars, have, need = Album.progress(copies)
	for star, image in sheet.stars do
		Paper.setImage(image, if star <= stars then "interface/etoile" else "interface/etoile_vide")
	end
	sheet.goal.Text = if not need
		then "All stars!"
		elseif need - have == 1 then "1 double for the next star"
		else `{need - have} doubles for the next star`
end

-- Cette méthode permet d'écrire la consigne : ce qu'il faut toucher ensuite, ou où aller pour échanger.
local function drawNotice()
	local isWarning = clock < messageUntil and message ~= ""
	if isWarning then
		notice.Text = message
	elseif not context.isHere then
		notice.Text = "Swap your crew at the workshop"
	elseif #album.waiting == 0 then
		notice.Text = "Your crew"
	elseif choice.isArmed and choice.slot and choice.slot <= album.slots then
		notice.Text = "Now tap a sticker"
	elseif Album.isFree(album, choice.id) then
		notice.Text = `Now tap a slot for {Characters.BY_ID[choice.id].name}`
	else
		notice.Text = "Tap a slot, then a sticker"
	end
	notice.BackgroundColor3 = if isWarning
		then WARNING
		elseif context.isHere then GOLD
		else Color3.fromRGB(255, 206, 190)
	count.Text = `{album.found} / {#Characters.LIST}`
end

-- Cette méthode permet d'animer et de rafraîchir le carnet ; `state` : isHere (à l'atelier), coins, earned (attribut `Earned`). Les textes et les images ne
-- changent que si quelque chose a changé.
function NotebookView.step(dt: number, now, state)
	clock += dt
	if
		album ~= now
		or context.isHere ~= state.isHere
		or context.coins ~= state.coins
		or context.earned ~= state.earned
	then
		album, isDirty = now, true
		context.isHere, context.coins, context.earned = state.isHere, state.coins, state.earned
	end
	if not NotebookView.isOpen or not album then
		return
	end
	if messageUntil > 0 and clock >= messageUntil then
		messageUntil, isDirty = 0, true
	end
	if isDirty then
		isDirty = false
		drawSlots()
		drawCells()
		drawSheet()
		drawNotice()
	end
	notice.Rotation = if clock < shakeUntil then math.sin(clock * 60) * 2.5 else 0
	local beat = 0.5 + 0.5 * math.sin(clock * 7)
	for _, slot in slots do
		if slot.button.Visible then
			local side = slot.side + (if slot.beats then beat * 7 else 0)
			slot.button.Size = UDim2.fromOffset(side, side)
		end
	end
	for _, cell in cells do
		local move: any = {}
		if joyId == cell.id and album.copies[cell.id] then
			local part = (clock - joyAt) / Characters.BY_ID[cell.id].lasts
			if part < 1 then
				move = Ui.tic(cell.id, part)
			end
		elseif cell.beats then
			move = { hop = 0.35 * math.abs(math.sin(clock * 5 + cell.index)), roll = 0.05 * math.sin(clock * 5) }
		end
		Ui.poseSticker(cell.sticker, cell.x, cell.y, cell.side, move)
	end
	local shown = choice.id
	if shown and album.copies[shown] then
		MoveDemo.step(dt)
	elseif shown then
		Ui.poseSticker(sheet.sticker, 0, 180 - (HEIGHT - 126) / 2, 160, {})
	end
end

return NotebookView
