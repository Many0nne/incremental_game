-- L'écran de l'équipe : les cases en haut, les gribouillis trouvés dessous. Toucher une case puis un autocollant, ou l'inverse, les
-- échange ; la case suivante s'y achète. Il ne s'ouvre que sur place (aujourd'hui au présentoir des gribouillis, demain à la station du
-- joueur : c'est celui qui l'ouvre qui sait où l'on est), et se ferme dès qu'on s'en éloigne.
-- Ne décide de rien : il demande, le serveur vérifie et répond par un événement.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Album = require(Shared:WaitForChild("Album"))
local Characters = require(Shared:WaitForChild("Characters"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Format = require(script.Parent:WaitForChild("Format"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local CrewView = { isOpen = false }

local INK, PAPER, GOLD = ModelKit.INK, ModelKit.PAPER, ModelKit.GOLD
local GREEN, GREY = Color3.fromRGB(86, 214, 110), Color3.fromRGB(214, 214, 224)
local WARNING, SOFT = Color3.fromRGB(255, 120, 90), Color3.fromRGB(110, 100, 145)
-- Panneau dessiné à cette taille, puis mis à l'échelle
local WIDE, HEIGHT = 1040, 640
local PAD = 26
-- Cases et autocollants par rangée ; côté d'une case : un doigt a besoin de 44 px une fois à l'échelle d'un téléphone
local PER_ROW, SLOT = 7, 100
-- Haut des cases, et hauteur d'une rangée d'autocollants
local SLOTS_TOP, CELL_TALL = 84, 136

local gui, scale, panel, notice, buy, hint
local slots, cells = {}, {}
local choice: any = {}
local album: any = nil
local coins = 0
local clock, shakeUntil = 0, 0
local message, messageUntil = "", 0
local stickersTop = 0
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

-- Cette méthode permet de toucher une case de l'équipe.
local function touchSlot(slot: number)
	if not album or slot > album.slots + 1 then
		return
	end
	local isArmed, wanted, id = Album.touchSlot(album, choice, slot)
	choice, isDirty = isArmed, true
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
	choice, isDirty = next, true
	if wanted then
		swap(wanted, chosen)
	else
		Audio.play("coin", 0.85)
	end
end

-- Cette méthode permet d'acheter la case suivante.
local function buySlot()
	if not album or not album.slotPrice then
		return
	elseif coins < album.slotPrice then
		CrewView.refuse(`You need {Format.number(album.slotPrice - coins)} more coins`)
	else
		ask("slot", nil, nil)
	end
end

-- Cette méthode permet de construire une case de l'équipe : son occupant, un « + » si elle est vide, ou son prix si elle est à vendre.
local function buildSlot(index: number)
	local button = Ui.new("TextButton", {
		Name = `Slot{index}`,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = PAPER,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		SelectionOrder = index,
		ZIndex = 3,
	}, panel)
	local edge = Ui.felt(button, 18, 4)
	local mark = Ui.text({ Size = UDim2.fromScale(1, 0.94), TextSize = 60, Text = "+", ZIndex = 4 }, button)
	local price = Ui.text({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 8),
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 0,
		TextSize = 21,
		ZIndex = 6,
	}, button)
	Ui.felt(price, 12, 3)
	button.Activated:Connect(function()
		touchSlot(index)
	end)
	slots[index] = { button = button, edge = edge, mark = mark, price = price, sticker = Ui.sticker(button, true, 4) }
end

-- Cette méthode permet de construire l'emplacement d'un gribouillis trouvé : autocollant, nom, et le scotch de ceux qui sont dans l'équipe.
local function buildCell(index: number, character)
	local button = Ui.new("TextButton", {
		Name = character.id,
		BackgroundColor3 = GOLD,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		SelectionOrder = 100 + index,
		ZIndex = 3,
	}, panel)
	Ui.new("UICorner", { CornerRadius = UDim.new(0, 18) }, button)
	local tape = Ui.tape(button, 58, GOLD, "CREW", 7)
	tape.Position, tape.Rotation = UDim2.new(0.76, 0, 0, 16), 12
	cells[character.id] = {
		id = character.id,
		button = button,
		sticker = Ui.sticker(button, true, 4),
		tape = tape,
		name = Ui.text({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -4),
			Size = UDim2.new(1, 0, 0, 28),
			Text = character.name,
			TextSize = 24,
			ZIndex = 5,
		}, button),
	}
	button.Activated:Connect(function()
		touchSticker(character.id)
	end)
end

-- Cette méthode permet de construire l'écran, fermé, lorsque le client démarre ; `request` envoie une demande et renvoie faux
-- s'il faut attendre.
function CrewView.start(request: (action: string, a: any, b: any) -> boolean)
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
		Size = UDim2.fromOffset(WIDE, HEIGHT),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, gui)
	scale = Ui.new("UIScale", {}, root)
	panel = Ui.new(
		"Frame",
		{ Name = "Panel", Size = UDim2.fromScale(1, 1), BackgroundColor3 = ModelKit.PAGE, Active = true },
		root
	)
	Ui.felt(panel, 24, 6)
	Ui.text({
		Position = UDim2.fromOffset(PAD, 14),
		Size = UDim2.fromOffset(260, 50),
		Text = "Your crew",
		TextSize = 42,
		TextXAlignment = Enum.TextXAlignment.Left,
		Rotation = -2,
		ZIndex = 3,
	}, panel)
	notice = Ui.text({
		Position = UDim2.fromOffset(PAD + 250, 20),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 40),
		BackgroundTransparency = 0,
		TextSize = 25,
		ZIndex = 3,
	}, panel)
	Ui.felt(notice, 14, 3)
	Ui.new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, notice)
	hint = Ui.text({
		Size = UDim2.fromOffset(300, 26),
		Text = "Your stickers",
		TextColor3 = SOFT,
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 3,
	}, panel)
	buy = Ui.new("TextButton", {
		Name = "Buy",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -PAD - 76, 0, 14),
		Size = UDim2.fromOffset(310, 54),
		AutoButtonColor = false,
		Font = Enum.Font.FredokaOne,
		TextSize = 27,
		TextColor3 = INK,
		SelectionOrder = 50,
		Visible = false,
		ZIndex = 5,
	}, panel)
	Ui.felt(buy, 18, 4)
	buy.Activated:Connect(buySlot)
	for index = 1, PER_ROW * 2 do
		buildSlot(index)
	end
	for index, character in Characters.LIST do
		buildCell(index, character)
	end
	Ui.close(panel, 84, CrewView.close).SelectionOrder = 40

	-- Cette méthode permet d'adapter le panneau à l'écran : le plus grand possible, sans rien couper.
	local function relayout()
		local size = gui.AbsoluteSize
		scale.Scale = math.clamp(math.min(size.Y / (HEIGHT + 40), size.X / (WIDE + 60)), 0.2, 1.3)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	relayout()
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

-- Cette méthode permet de fêter la réponse du serveur : case achetée (aussitôt choisie) ou échange fait.
function CrewView.confirm(event)
	isDirty = true
	if event.type == "slot" then
		Audio.play("buy")
		choice = { slot = event.slot, id = if event.id ~= "" then event.id else nil, isArmed = true }
	else
		Audio.play("double", 1.3)
		choice = { slot = event.slot, id = event.id }
	end
end

-- Cette méthode permet de rafraîchir les cases de l'équipe, sur une ou deux rangées ; renvoie le bas de la dernière.
local function drawSlots(): number
	local shown = math.min(album.slots + (if album.slotPrice then 1 else 0), #slots)
	local rows = math.ceil(shown / PER_ROW)
	local isWaiting = Album.isFree(album, choice.id)
	for index, slot in slots do
		slot.button.Visible = index <= shown
		if index <= shown then
			local id = album.team[index] or ""
			local isOwned = index <= album.slots
			local column, row = (index - 1) % PER_ROW, (index - 1) // PER_ROW
			slot.button.Size = UDim2.fromOffset(SLOT, SLOT)
			slot.button.Position =
				UDim2.fromOffset(PAD + SLOT / 2 + column * (SLOT + 12), SLOTS_TOP + SLOT / 2 + row * (SLOT + 22))
			Ui.showSticker(slot.sticker, if id ~= "" then id else nil)
			slot.sticker.frame.Size = UDim2.fromOffset(SLOT * 0.84, SLOT * 0.84)
			slot.sticker.frame.Position = UDim2.fromScale(0.5, 0.48)
			slot.mark.Visible = id == ""
			slot.mark.TextColor3 = if isOwned then SOFT else GREY
			slot.price.Visible = not isOwned
			slot.price.Text = Format.number(album.slotPrice or 0)
			slot.price.BackgroundColor3 = if coins >= (album.slotPrice or math.huge) then GREEN else GREY
			local isChosen = choice.slot == index
			slot.edge.Color = if isChosen then ModelKit.PAINTS[1] else INK
			slot.edge.Thickness = if isChosen then 7 else 4
			slot.button.BackgroundColor3 = if not isOwned
				then Color3.fromRGB(240, 236, 226) -- Une case qui peut recevoir l'autocollant choisi se colore : rien ne bat

				elseif (id == "" and #album.waiting > 0) or isWaiting then Color3.fromRGB(255, 240, 160)
				else PAPER
		end
	end
	return SLOTS_TOP + rows * (SLOT + 22)
end

-- Cette méthode permet de rafraîchir les autocollants trouvés, rangés dans l'ordre du catalogue.
local function drawCells(top: number)
	local wide = (WIDE - PAD * 2) / PER_ROW
	local place = 0
	for _, character in Characters.LIST do
		local cell = cells[character.id]
		local isFound = album.copies[cell.id] ~= nil
		cell.button.Visible = isFound
		if isFound then
			local column, row = place % PER_ROW, place // PER_ROW
			place += 1
			cell.button.Size = UDim2.fromOffset(wide - 8, CELL_TALL - 8)
			cell.button.Position = UDim2.fromOffset(PAD + column * wide, top + row * CELL_TALL)
			Ui.showSticker(cell.sticker, cell.id)
			local side = CELL_TALL - 42
			cell.sticker.frame.Size = UDim2.fromOffset(side, side)
			cell.sticker.frame.Position = UDim2.new(0.5, 0, 0, side / 2 + 2)
			cell.tape.Visible = album.slotOf[cell.id] ~= nil
			local isFree = Album.isFree(album, cell.id)
			cell.button.BackgroundTransparency = if choice.id == cell.id
				then 0.3 -- Une case attend : ceux qui peuvent y entrer se montrent

				elseif choice.isArmed and isFree then 0.72
				else 1
		end
	end
end

-- Cette méthode permet d'écrire la consigne : ce qu'il faut toucher ensuite.
local function drawNotice()
	local isWarning = clock < messageUntil and message ~= ""
	if isWarning then
		notice.Text = message
	elseif choice.isArmed and choice.slot and choice.slot <= album.slots then
		notice.Text = "Now tap a sticker"
	elseif Album.isFree(album, choice.id) then
		notice.Text = `Now tap a slot for {Characters.BY_ID[choice.id].name}`
	else
		notice.Text = "Tap a slot, then a sticker"
	end
	notice.BackgroundColor3 = if isWarning then WARNING else GOLD
	local isSale = album.slotPrice ~= nil and choice.slot == album.slots + 1
	buy.Visible = isSale
	if isSale then
		buy.Text = `Buy slot {choice.slot}: {Format.number(album.slotPrice)} coins`
		buy.BackgroundColor3 = if coins >= album.slotPrice then GREEN else GREY
	end
end

-- Cette méthode permet d'animer et de rafraîchir l'écran ; `now` : le carnet lu (Album.read), `purse` : les pièces du joueur, `isHere` : il est
-- toujours sur place. Les textes et les images ne changent que si quelque chose a changé.
function CrewView.step(dt: number, now, purse: number, isHere: boolean)
	clock += dt
	if album ~= now or coins ~= purse then
		album, coins, isDirty = now, purse, true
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
		local bottom = drawSlots()
		stickersTop = bottom + 36
		hint.Position = UDim2.fromOffset(PAD, bottom + 4)
		drawCells(stickersTop)
		drawNotice()
	end
	notice.Rotation = if clock < shakeUntil then math.sin(clock * 60) * 2.5 else 0
end

return CrewView
