-- L'écran de l'équipe, ouvert à son atelier (touche C) : un album à couverture bleue. Page de gauche, toutes les cases, les fermées comprises ; page de
-- droite, celui qu'on regarde, puis les gribouillis trouvés. Toucher une case puis un autocollant, ou l'inverse, les échange.
-- On n'y achète rien : les cases se vendent au kiosque. Ne décide de rien : il demande, le serveur vérifie et répond par un événement.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Album = require(Shared:WaitForChild("Album"))
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))
local CrewLayout = require(Shared:WaitForChild("CrewLayout"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Rarity = require(Shared:WaitForChild("Rarity"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local TraceTag = require(script.Parent:WaitForChild("TraceTag"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local CrewView = { isOpen = false }

local INK, PAPER, GOLD = ModelKit.INK, ModelKit.PAPER, ModelKit.GOLD
local RED, BLUE = ModelKit.PAINTS[1], ModelKit.PAINTS[2]
local WARNING, SOFT, GREY = Color3.fromRGB(255, 120, 90), Color3.fromRGB(110, 100, 145), Color3.fromRGB(150, 146, 166)
local TAPE = Color3.fromRGB(255, 233, 168)
-- Mêmes mesures que l'album (NotebookView) : hauteur, largeurs extrêmes, bord de la couverture, reliure, part de la page de gauche, titre
local HEIGHT, MIN, MAX = 680, 1180, 1420
local COVER, SPINE, HEAD = 12, 46, 64
-- Part de la page de gauche : à vingt et un gribouillis, ceux de droite ont besoin de place pour rester sous un pouce (test Shops)
local LEFT_SHARE = 0.49
local SIGNS = { "interface/signe_rouge", "interface/signe_bleu", "interface/signe_jaune" }
local TASTES = { "Red first", "Blue first", "Yellow first" }
-- Papier scotché de celui qu'on regarde
local CARD = 196

local gui, scale, book, left, right, notice, count
local sheet: any = {}
local slots, cells = {}, {}
local choice: any = {}
local album: any = nil
local clock, shakeUntil, joyAt = 0, 0, -10
local message, messageUntil = "", 0
local isDirty = true
-- Envoie une demande au serveur ; posée par `CrewView.start`
local ask: any = nil

-- Cette méthode permet de dire au joueur ce qui ne va pas : la consigne le répète en rouge et tremble un instant.
function CrewView.refuse(text: string)
	message, messageUntil, shakeUntil = text, clock + 2.2, clock + 0.35
	isDirty = true
	Audio.play("deny")
end

-- Cette méthode permet d'envoyer un échange.
local function swap(slot: number?, id: string?)
	if slot and ask("equip", slot, id) then
		Audio.play("pop", 1.2)
	end
end

-- Cette méthode permet de toucher une case ; une case fermée dit seulement où l'ouvrir.
local function touchSlot(slot: number)
	if not album then
		return
	elseif slot > album.slots then
		CrewView.refuse("More slots at the kiosk")
		return
	end
	local isArmed, wanted, id = Album.touchSlot(album, choice, slot)
	choice, isDirty, joyAt = isArmed, true, clock
	if wanted then
		swap(wanted, id)
	else
		Audio.play("coin", 0.7)
	end
end

-- Cette méthode permet de toucher un autocollant.
local function touchSticker(id: string)
	if not album then
		return
	end
	local next, wanted, chosen = Album.touchSticker(album, choice, id)
	choice, isDirty, joyAt = next, true, clock
	if wanted then
		swap(wanted, chosen)
	else
		Audio.play("coin", 0.85)
	end
end

-- Cette méthode permet de poser une page de cahier : papier ligné, coins ronds, contour au feutre.
local function buildSheet(name: string): ImageLabel
	local page = Paper.image(book, "page/carnet_fond_lignes", 2)
	page.Name = name
	page.ScaleType = Enum.ScaleType.Tile
	page.TileSize = UDim2.fromOffset(620, 620)
	page.BackgroundColor3, page.BackgroundTransparency = ModelKit.PAGE, 0
	Ui.felt(page, 12, 4)
	return page
end

-- Cette méthode permet de poser les anneaux qui enjambent la reliure.
local function buildRings()
	local rings = Ui.new("Frame", { Name = "Rings", BackgroundTransparency = 1, ZIndex = 6 }, book)
	for index = 1, 9 do
		local ring = Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, (index - 0.5) / 9, -4),
			Size = UDim2.new(1, 30, 0, 13),
			BackgroundColor3 = Color3.fromRGB(197, 203, 217),
			ZIndex = 7,
		}, rings)
		Ui.felt(ring, 7, 3)
	end
	return rings
end

-- Cette méthode permet de construire une case : son carton, son occupant et son nom.
local function buildSlot(index: number)
	local button = Ui.new("TextButton", {
		Name = `Slot{index}`,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		SelectionOrder = index,
		ZIndex = 3,
	}, left)
	local ring = Paper.image(button, "interface/entoure", 7)
	ring.AnchorPoint, ring.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	ring.Size, ring.ImageColor3 = UDim2.fromScale(1.3, 1.26), RED
	button.Activated:Connect(function()
		touchSlot(index)
	end)
	slots[index] = {
		button = button,
		ring = ring,
		face = Paper.image(button, "atelier/case_vide", 3),
		sticker = Ui.sticker(button, true, 5),
		name = Ui.text({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.new(1.3, 0, 0, CrewLayout.SLOT_NAME),
			TextSize = CrewLayout.SLOT_NAME - 4,
			ZIndex = 5,
		}, button),
	}
end

-- Cette méthode permet de construire l'emplacement d'un gribouillis trouvé : autocollant, nom, et le scotch de ceux qui sont dans l'équipe.
local function buildCell(index: number, character)
	local button = Ui.new("TextButton", {
		Name = character.id,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = GOLD,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		SelectionOrder = 100 + index,
		ZIndex = 3,
	}, right)
	Ui.new("UICorner", { CornerRadius = UDim.new(0, 18) }, button)
	local tape = Ui.tape(button, 54, GOLD, "CREW", 7)
	tape.Position, tape.Rotation = UDim2.fromScale(0.8, 0.08), 12
	cells[character.id] = {
		id = character.id,
		button = button,
		sticker = Ui.sticker(button, true, 4),
		tape = tape,
		name = Ui.text({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.new(1.4, 0, 0, CrewLayout.NAME),
			Text = character.name,
			TextSize = CrewLayout.NAME - 4,
			ZIndex = 5,
		}, button),
	}
	button.Activated:Connect(function()
		touchSticker(character.id)
	end)
end

-- Cette méthode permet de construire le haut de la page de droite : le gribouillis qu'on regarde sur un papier scotché, et trois notes.
local function buildFiche()
	local card = Ui.new("Frame", {
		Name = "Card",
		Position = UDim2.fromOffset(20, 26),
		Size = UDim2.fromOffset(CARD, CARD),
		BackgroundColor3 = PAPER,
		Rotation = -2,
		ZIndex = 3,
	}, right)
	Ui.felt(card, 10, 4)
	for _, spot in { { 0.1, -24 }, { 0.9, 20 } } do
		local tape = Ui.tape(card, 76, TAPE, nil, 8)
		tape.Position, tape.Rotation = UDim2.fromScale(spot[1], 0), spot[2]
	end
	sheet.sticker = Ui.sticker(card, true, 4)
	sheet.empty = Paper.image(card, "atelier/case_vide", 4)
	sheet.empty.AnchorPoint, sheet.empty.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	sheet.empty.Size = UDim2.fromScale(0.8, 0.8)
	sheet.trace = TraceTag.new(card, function()
		if sheet.trace.canStick then
			ask("clips", "stick", choice.id)
		end
	end)
	local side = 20 + CARD + 22
	-- Cette méthode permet d'écrire une note à droite du papier.
	local function note(y: number, tall: number, size: number, color: Color3): TextLabel
		return Ui.text({
			Position = UDim2.fromOffset(side, y),
			Size = UDim2.new(1, -side - 14, 0, tall),
			TextColor3 = color,
			TextSize = size,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 3,
		}, right)
	end
	sheet.name = note(16, 46, 42, INK)
	sheet.pill = Ui.tag(right, "", GREY, 18, 3, 4)
	sheet.pill.Position = UDim2.fromOffset(side + 2, 66)
	sheet.stars = {}
	for star = 1, #Balance.stars.at do
		sheet.stars[star] = Paper.image(right, "interface/etoile_vide", 3)
		sheet.stars[star].Size = UDim2.fromOffset(32, 32)
		sheet.stars[star].Position = UDim2.fromOffset(side + (star - 1) * 33, 102)
	end
	sheet.sign = Paper.image(right, "", 3)
	sheet.sign.Size, sheet.sign.Position = UDim2.fromOffset(34, 34), UDim2.fromOffset(side - 2, 140)
	sheet.taste = note(144, 28, 24, INK)
	sheet.taste.Position = UDim2.fromOffset(side + 38, 144)
	sheet.does = note(180, 56, 23, SOFT)
end

-- Cette méthode permet de poser l'invite de son atelier, où l'on change son équipe : elle suit le numéro que donne le serveur.
local function addHomePrompt(onTalk: () -> ())
	local player = Players.LocalPlayer
	local spot = Paper.part("HomeCrew", Vector3.one)
	local prompt = Ui.new("ProximityPrompt", {
		ObjectText = "Your crew",
		ActionText = "Change it",
		MaxActivationDistance = 9,
		RequiresLineOfSight = false,
		KeyboardKeyCode = Enum.KeyCode.C,
		GamepadKeyCode = Enum.KeyCode.DPadRight,
	}, spot)
	prompt.Triggered:Connect(onTalk)
	-- Cette méthode permet de la mettre devant la cuve de l'atelier du moment.
	local function place()
		local shop = Layout.workshop(player:GetAttribute("Workshop"))
		spot.Position = Vector3.new(shop.x, 4, shop.door - 6)
	end
	place()
	player:GetAttributeChangedSignal("Workshop"):Connect(place)
	spot.Parent = workspace
end

-- Cette méthode permet de construire l'écran, fermé, lorsque le client démarre ; `request` envoie une demande et renvoie faux s'il faut
-- attendre ; `onTalk` est appelée quand le joueur presse « C » à son atelier.
function CrewView.start(request: (action: string, a: any, b: any) -> boolean, onTalk: () -> ())
	ask = request
	gui = Ui.new("ScreenGui", {
		Name = "Crew",
		ResetOnSpawn = false,
		DisplayOrder = 10,
		Enabled = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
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
	veil.Activated:Connect(CrewView.close)
	local root = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, gui)
	scale = Ui.new("UIScale", {}, root)
	book = Ui.new("Frame", {
		Name = "Book",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = BLUE,
	}, root)
	Ui.stopPresses(book)
	Ui.felt(book, 22, 6)
	left, right = buildSheet("Slots"), buildSheet("Stickers")
	local rings = buildRings()
	Ui.text({
		Position = UDim2.fromOffset(18, 10),
		Size = UDim2.fromOffset(220, 46),
		Text = "Your crew",
		TextSize = 40,
		TextXAlignment = Enum.TextXAlignment.Left,
		Rotation = -2,
		ZIndex = 3,
	}, left)
	count = Ui.text({
		AnchorPoint = Vector2.new(1, 0),
		-- Loin des anneaux de la reliure
		Position = UDim2.new(1, -34, 0, 18),
		Size = UDim2.fromOffset(150, 30),
		TextSize = 24,
		TextColor3 = SOFT,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 3,
	}, left)
	notice = Ui.text({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 20, 0, 14),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 38),
		BackgroundTransparency = 0,
		TextSize = 23,
		ZIndex = 4,
	}, left)
	Ui.felt(notice, 14, 3)
	Ui.new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, notice)
	for index = 1, Upgrades.MAX_SLOTS do
		buildSlot(index)
	end
	buildFiche()
	for index, character in Characters.LIST do
		buildCell(index, character)
	end
	Ui.close(book, 84, CrewView.close).SelectionOrder = 40

	-- Cette méthode permet d'adapter l'album à l'écran : le plus grand possible, sans rien couper.
	local function relayout()
		local size = gui.AbsoluteSize
		scale.Scale = math.clamp(math.min(size.Y / (HEIGHT + 30), size.X / (MIN + 40)), 0.2, 1.3)
		local width = math.clamp(size.X / scale.Scale - 40, MIN, MAX)
		root.Size = UDim2.fromOffset(width, HEIGHT)
		local inner = width - COVER * 2 - SPINE
		local wide = math.floor(inner * LEFT_SHARE)
		left.Position, left.Size = UDim2.fromOffset(COVER, COVER), UDim2.fromOffset(wide, HEIGHT - COVER * 2)
		right.Position = UDim2.fromOffset(COVER + wide + SPINE, COVER)
		right.Size = UDim2.fromOffset(inner - wide, HEIGHT - COVER * 2)
		rings.Position, rings.Size = UDim2.fromOffset(COVER + wide, COVER), UDim2.fromOffset(SPINE, HEIGHT - COVER * 2)
		isDirty = true
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	relayout()
	addHomePrompt(onTalk)
end

-- Cette méthode permet d'ouvrir l'écran sur ce qui presse : une case vide, sinon un gribouillis qui attend.
function CrewView.open()
	if CrewView.isOpen or not album then
		return
	end
	CrewView.isOpen, gui.Enabled, isDirty = true, true, true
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

-- Cette méthode permet de fermer l'écran lorsque le joueur le demande, ou qu'il s'éloigne.
function CrewView.close()
	if not CrewView.isOpen then
		return
	end
	CrewView.isOpen, gui.Enabled = false, false
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
		GuiService.SelectedObject = nil
	end
	Audio.play("page", 1.6)
end

-- Cette méthode permet de fêter un échange accepté par le serveur.
function CrewView.confirm(event)
	isDirty, joyAt = true, clock
	Audio.play("double", 1.3)
	choice = { slot = event.slot, id = event.id }
end

-- Cette méthode permet de coller les cases sur la page de gauche : occupées, vides, puis fermées.
local function drawSlots()
	local wide, tall = left.Size.X.Offset, left.Size.Y.Offset - HEAD - 8
	local side, places = CrewLayout.grid(#slots, wide - 20, tall, CrewLayout.SLOT_NAME, 150)
	local isWaiting = Album.isFree(album, choice.id)
	for index, slot in slots do
		local id = album.team[index] or ""
		local isOwned = index <= album.slots
		slot.button.Size = UDim2.fromOffset(side, side)
		slot.button.Position = UDim2.fromOffset(10 + places[index].x, HEAD + places[index].y)
		local face = if not isOwned
			then "atelier/case_verrou"
			elseif id ~= "" then "atelier/case_prise"
			else "atelier/case_vide"
		if slot.face.Name ~= face then
			Paper.setImage(slot.face, face)
		end
		slot.face.ImageTransparency = if isOwned then 0 else 0.35
		-- Une case qui peut recevoir l'autocollant choisi se colore : rien ne bat
		local isOffered = isOwned and (isWaiting or (id == "" and #album.waiting > 0))
		slot.face.ImageColor3 = if isOffered then Color3.fromRGB(255, 236, 140) else Color3.new(1, 1, 1)
		Ui.showSticker(slot.sticker, if id ~= "" then id else nil)
		slot.sticker.frame.Size = UDim2.fromScale(0.86, 0.86)
		slot.sticker.frame.Position = UDim2.fromScale(0.5, 0.47)
		slot.ring.Visible = choice.slot == index
		slot.name.Text = if id ~= "" then Characters.BY_ID[id].name elseif isOwned then "Empty" else ""
		slot.name.TextColor3 = if id ~= "" then INK else GREY
	end
	count.Text = `{album.slots} / {#slots} slots`
end

-- Cette méthode permet de coller les gribouillis trouvés au bas de la page de droite : moins il y en a, plus ils sont gros.
local function drawCells()
	local wide, tall = right.Size.X.Offset - 16, right.Size.Y.Offset - CrewLayout.FICHE - 10
	local side, places = CrewLayout.grid(math.max(album.found, 1), wide, tall, CrewLayout.NAME, 150)
	local index = 0
	for _, character in Characters.LIST do
		local cell = cells[character.id]
		local isFound = album.copies[cell.id] ~= nil
		cell.button.Visible = isFound
		if isFound then
			index += 1
			cell.button.Size = UDim2.fromOffset(side, side)
			cell.button.Position = UDim2.fromOffset(8 + places[index].x, CrewLayout.FICHE + places[index].y)
			Ui.showSticker(cell.sticker, cell.id)
			cell.sticker.frame.Size = UDim2.fromScale(0.9, 0.9)
			cell.sticker.frame.Position = UDim2.fromScale(0.5, 0.5)
			cell.tape.Visible = album.slotOf[cell.id] ~= nil
			local isFree = Album.isFree(album, cell.id)
			-- Une case attend : ceux qui peuvent y entrer se montrent
			cell.button.BackgroundTransparency = if choice.id == cell.id
				then 0.3
				elseif choice.isArmed and isFree then 0.68
				else 1
		end
	end
end

-- Cette méthode permet d'écrire la fiche de celui qu'on regarde ; une case vide n'a que son carton.
local function drawFiche()
	local id = choice.id
	local character = id and Characters.BY_ID[id]
	sheet.empty.Visible = character == nil
	Ui.showSticker(sheet.sticker, if character then id else nil)
	for _, part in { sheet.pill, sheet.sign, sheet.taste } do
		part.Visible = character ~= nil
	end
	for _, star in sheet.stars do
		star.Visible = character ~= nil
	end
	if not character then
		sheet.name.Text = "Empty slot"
		sheet.does.Text = "Pick who joins you"
		return
	end
	local rarity = Rarity.BY_ID[character.rarity]
	sheet.name.Text, sheet.does.Text = character.name, character.move
	sheet.pill.Text, sheet.pill.BackgroundColor3 = rarity.name, rarity.color
	Paper.setImage(sheet.sign, SIGNS[character.ink or 0] or "interface/signe_tous")
	sheet.taste.Text = TASTES[character.ink or 0] or "Any color"
	local stars = Album.progress(album.copies[id] or 1)
	for star, image in sheet.stars do
		Paper.setImage(image, if star <= stars then "interface/etoile" else "interface/etoile_vide")
	end
end

-- Cette méthode permet d'écrire la consigne : ce qu'il faut toucher ensuite.
local function drawNotice()
	local isWarning = clock < messageUntil and message ~= ""
	if isWarning then
		notice.Text = message
	elseif choice.isArmed and choice.slot then
		notice.Text = "Now tap a sticker"
	elseif Album.isFree(album, choice.id) then
		notice.Text = "Now tap a slot"
	else
		notice.Text = "Tap a slot"
	end
	notice.BackgroundColor3 = if isWarning then WARNING else GOLD
end

-- Cette méthode permet d'animer et de rafraîchir l'écran ; `now` : le carnet lu (Album.read), `isHere` : le joueur est toujours chez lui. Les textes
-- et les images ne changent que si quelque chose a changé.
function CrewView.step(dt: number, now, isHere: boolean)
	clock += dt
	if album ~= now then
		album, isDirty = now, true
	end
	if CrewView.isOpen and not isHere then
		CrewView.close()
	end
	if not CrewView.isOpen or not album then
		return
	end
	if messageUntil > 0 and clock >= messageUntil then
		messageUntil, isDirty = 0, true
	end
	if isDirty then
		isDirty = false
		drawSlots()
		drawCells()
		drawFiche()
		drawNotice()
	end
	TraceTag.step(sheet.trace, choice.id, choice.id and album.copies[choice.id])
	if choice.id then
		-- Celui qu'on vient de toucher fait son tic, une fois
		local part = (clock - joyAt) / Characters.BY_ID[choice.id].lasts
		Ui.poseSticker(sheet.sticker, 0, CARD * 0.42, CARD * 0.84, if part < 1 then Ui.tic(choice.id, part) else {})
	end
	notice.Rotation = if clock < shakeUntil then math.sin(clock * 60) * 2.5 else 0
end

return CrewView
