-- Le carnet (touche N) : un album ouvert en grand, qui ne sert qu'à regarder. Page de gauche, tous les gribouillis en autocollants,
-- les plus rares en haut, ceux qui manquent en ombre (AlbumLayout) ; page de droite, la fiche de celui qu'on touche, comme une page de
-- croquis : son coup joué en boucle, son caractère, sa couleur, ses étoiles, l'encre qu'il a rapportée.
-- Aucun prix, aucun achat, aucune case : l'équipe se change sur place (CrewView). Il ne demande rien au serveur.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Album = require(Shared:WaitForChild("Album"))
local AlbumLayout = require(Shared:WaitForChild("AlbumLayout"))
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))
local Format = require(Shared:WaitForChild("Format"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Rarity = require(Shared:WaitForChild("Rarity"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local MoveDemo = require(script.Parent:WaitForChild("MoveDemo"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local NotebookView = { isOpen = false }

local INK, PAPER, GOLD = ModelKit.INK, ModelKit.PAPER, ModelKit.GOLD
local RED, GREEN = ModelKit.PAINTS[1], Color3.fromRGB(28, 154, 54)
local SOFT, GREY = Color3.fromRGB(110, 100, 145), Color3.fromRGB(150, 146, 166)
local TAPE = Color3.fromRGB(255, 233, 168)
-- Album dessiné à cette hauteur, large de MIN à MAX selon l'écran, puis mis à l'échelle
local HEIGHT, MIN, MAX = 680, 1180, 1420
-- Bord de la couverture, largeur de la reliure, part de la page de gauche, hauteur de son titre
local COVER, SPINE, LEFT_SHARE, HEAD = 12, 46, 0.56, 56
local SIGNS = { "interface/signe_rouge", "interface/signe_bleu", "interface/signe_jaune" }
local TASTES = { "Red first", "Blue first", "Yellow first" }
-- La scène du coup (MoveDemo) est dessinée en 280 sur 168 : on la grossit
local DEMO = 1.2

local gui, scale, book, left, right, count
local sheet: any = {}
local cells = {}
local tags = {}
local chosen: string? = nil
local album: any = nil
local earned: string? = nil
local clock, joyAt = 0, -10
local width = MIN
local isDirty = true

-- Cette méthode permet de placer le signe de couleur d'un gribouillis : flamme, goutte, éclair, ou tache pour les violets.
local function signOf(id: string): string
	return SIGNS[Characters.BY_ID[id].ink or 0] or "interface/signe_tous"
end

-- Cette méthode permet de regarder un gribouillis : sa fiche s'écrit à droite, et il fait son tic s'il est trouvé.
local function look(id: string)
	if chosen ~= id then
		Audio.play("coin", 0.85)
	end
	chosen, isDirty = id, true
	joyAt = clock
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

-- Cette méthode permet de construire la couverture, les deux pages et les anneaux de la reliure.
local function buildBook(root: Instance)
	book = Ui.new("Frame", {
		Name = "Book",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = RED,
	}, root)
	Ui.stopPresses(book)
	Ui.felt(book, 22, 6)
	left, right = buildSheet("Collection"), buildSheet("Sheet")
	Ui.text({
		Position = UDim2.fromOffset(18, 8),
		Size = UDim2.fromOffset(300, 44),
		Text = "Gribouillis",
		TextSize = 38,
		TextXAlignment = Enum.TextXAlignment.Left,
		Rotation = -2,
		ZIndex = 3,
	}, left)
	count = Ui.text({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -18, 0, 16),
		Size = UDim2.fromOffset(220, 30),
		TextSize = 24,
		TextColor3 = SOFT,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 3,
	}, left)
end

-- Cette méthode permet de poser les anneaux qui enjambent la reliure, une fois la largeur des pages connue.
local function buildRings()
	local rings = Ui.new("Frame", { Name = "Rings", BackgroundTransparency = 1, ZIndex = 6 }, book)
	for index = 1, 9 do
		local y = (index - 0.5) / 9
		for _, side in { 0, 1 } do
			local hole = Ui.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(side, if side == 0 then -12 else 12, y, 0),
				Size = UDim2.fromOffset(18, 18),
				BackgroundColor3 = INK,
				ZIndex = 6,
			}, rings)
			Ui.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, hole)
		end
		local ring = Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, y, -4),
			Size = UDim2.new(1, 30, 0, 13),
			BackgroundColor3 = Color3.fromRGB(197, 203, 217),
			ZIndex = 7,
		}, rings)
		Ui.felt(ring, 7, 3)
	end
	return rings
end

-- Cette méthode permet de construire l'emplacement d'un gribouillis sur la page de gauche : rond au feutre s'il est choisi, autocollant,
-- signe de sa couleur, scotch de l'équipe, nom, étoiles.
local function buildCell(order: number, character)
	local button = Ui.new("TextButton", {
		Name = character.id,
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		SelectionOrder = order,
		ZIndex = 3,
	}, left)
	local circle = Paper.image(button, "interface/entoure", 3)
	circle.AnchorPoint = Vector2.new(0.5, 0.5)
	circle.ImageColor3 = RED
	local cell = {
		id = character.id,
		button = button,
		circle = circle,
		sticker = Ui.sticker(button, true, 4),
		mark = Ui.text({ Text = "?", TextColor3 = Color3.new(1, 1, 1), ZIndex = 6 }, button, true),
		sign = Paper.image(button, signOf(character.id), 6),
		tape = Ui.tape(button, 60, GOLD, "CREW", 7),
		name = Ui.text({ AnchorPoint = Vector2.new(0.5, 0), ZIndex = 5 }, button),
		stars = {},
	}
	cell.mark.AnchorPoint = Vector2.new(0.5, 0.5)
	cell.tape.Rotation = 12
	for star = 1, #Balance.stars.at do
		cell.stars[star] = Paper.image(button, "interface/etoile_vide", 5)
	end
	button.Activated:Connect(function()
		look(character.id)
	end)
	cells[character.id] = cell
end

-- Cette méthode permet d'écrire un titre de note, en petit et en rouge, sur la page de droite.
local function heading(words: string, x: number, y: number): TextLabel
	return Ui.text({
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(200, 20),
		Text = words,
		TextColor3 = RED,
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 3,
	}, right)
end

-- Cette méthode permet d'écrire une note à la main sous son titre.
local function note(x: number, y: number, tall: number, size: number): TextLabel
	return Ui.text({
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.new(1, -x - 16, 0, tall),
		TextSize = size,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 3,
	}, right)
end

-- Cette méthode permet de construire la fiche, page de droite : le nom, le coup joué sur un papier scotché, puis les notes.
local function buildFiche()
	sheet.name = Ui.text({
		Position = UDim2.fromOffset(20, 10),
		Size = UDim2.fromOffset(260, 52),
		TextSize = 48,
		TextXAlignment = Enum.TextXAlignment.Left,
		Rotation = -2,
		ZIndex = 3,
	}, right)
	sheet.pill = Ui.tag(right, "", GREY, 19, 3, 4)
	local wide, tall = 280 * DEMO + 20, 168 * DEMO + 20
	sheet.card = Ui.new("Frame", {
		Name = "Card",
		Position = UDim2.fromOffset(18, 78),
		Size = UDim2.fromOffset(wide, tall),
		BackgroundColor3 = PAPER,
		ZIndex = 3,
	}, right)
	Ui.felt(sheet.card, 10, 4)
	for _, spot in { { 0.06, -24 }, { 0.94, 22 } } do
		local tape = Ui.tape(sheet.card, 84, TAPE, nil, 8)
		tape.Position, tape.Rotation = UDim2.new(spot[1], 0, 0, 2), spot[2]
	end
	sheet.move = Ui.new("Frame", {
		Name = "Move",
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.fromOffset(280, 168),
		BackgroundTransparency = 1,
		ZIndex = 4,
	}, sheet.card)
	Ui.new("UIScale", { Scale = DEMO }, sheet.move)
	MoveDemo.start(sheet.move)
	sheet.shadow = Ui.sticker(sheet.card, true, 4)
	sheet.shadow.frame.Position = UDim2.fromScale(0.5, 0.52)
	sheet.shadow.frame.Size = UDim2.fromOffset(tall * 0.74, tall * 0.74)
	sheet.mark = Ui.text({
		Size = UDim2.fromScale(1, 1),
		Text = "?",
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 96,
		ZIndex = 6,
	}, sheet.card, true)

	-- À droite du papier : sa couleur et ses étoiles
	local side = 18 + wide + 20
	sheet.lovesTitle = heading("LOVES", side, 82)
	sheet.sign = Paper.image(right, "", 3)
	sheet.sign.Size, sheet.sign.Position = UDim2.fromOffset(40, 40), UDim2.fromOffset(side - 4, 104)
	sheet.taste = note(side + 42, 110, 30, 26)
	sheet.starsTitle = heading("STARS", side, 162)
	sheet.stars = {}
	for star = 1, #Balance.stars.at do
		sheet.stars[star] = Paper.image(right, "interface/etoile_vide", 3)
		sheet.stars[star].Size = UDim2.fromOffset(42, 42)
		sheet.stars[star].Position = UDim2.fromOffset(side - 4 + (star - 1) * 44, 184)
	end
	sheet.goal = note(side, 230, 50, 19)
	sheet.goal.TextColor3 = SOFT
	-- Sous le papier : qui il est, ce que fait son coup
	local below = 78 + tall + 18
	sheet.aboutTitle = heading("ABOUT", 22, below)
	sheet.perk = note(22, below + 22, 32, 26)
	sheet.moveTitle = heading("MOVE", 22, below + 64)
	sheet.does = note(22, below + 86, 64, 26)
	-- En bas : l'encre qu'il a rapportée depuis toujours, et le tampon de l'équipe
	sheet.earned = Ui.new("Frame", {
		Name = "Earned",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 20, 1, -18),
		Size = UDim2.fromOffset(250, 86),
		BackgroundColor3 = Color3.fromRGB(184, 220, 255),
		Rotation = -2,
		ZIndex = 3,
	}, right)
	Ui.felt(sheet.earned, 14, 4)
	sheet.ink = Ui.text(
		{ Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 44), TextSize = 40, ZIndex = 4 },
		sheet.earned
	)
	Ui.text({
		Position = UDim2.fromOffset(6, 50),
		Size = UDim2.new(1, -12, 0, 26),
		Text = "ink brought back",
		TextColor3 = Color3.fromRGB(58, 79, 120),
		TextSize = 22,
		ZIndex = 4,
	}, sheet.earned)
	sheet.stamp = Ui.text({
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -24, 1, -36),
		Size = UDim2.fromOffset(210, 44),
		Text = "IN YOUR CREW",
		TextColor3 = GREEN,
		TextSize = 25,
		Rotation = 7,
		ZIndex = 3,
	}, right)
	Ui.new("UICorner", { CornerRadius = UDim.new(0, 8) }, sheet.stamp)
	Ui.new("UIStroke", { Thickness = 3.5, Color = GREEN, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, sheet.stamp)
end

-- Cette méthode permet de construire le carnet, fermé, lorsque le client démarre.
function NotebookView.start()
	gui = Ui.new("ScreenGui", {
		Name = "Notebook",
		ResetOnSpawn = false,
		DisplayOrder = 10,
		Enabled = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		-- Sous les boutons de Roblox, qui sinon couvriraient le haut de l'album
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
	buildBook(root)
	local rings = buildRings()
	for order, character in Characters.LIST do
		buildCell(order, character)
	end
	for _, rarity in Rarity.LIST do
		-- La seconde sert quand ses gribouillis débordent sur la rangée du dessous
		local tilt = if rarity.rank % 2 == 0 then 3 else -3
		tags[rarity.id] = {}
		for turn = 1, 2 do
			tags[rarity.id][turn] = Ui.tag(left, rarity.name, rarity.color, 18, tilt, 8)
		end
	end
	buildFiche()
	Ui.close(book, 84, NotebookView.close).SelectionOrder = 40

	-- Cette méthode permet d'adapter l'album à l'écran : le plus grand possible, sans rien couper.
	local function relayout()
		local size = gui.AbsoluteSize
		scale.Scale = math.clamp(math.min(size.Y / (HEIGHT + 30), size.X / (MIN + 40)), 0.2, 1.3)
		width = math.clamp(size.X / scale.Scale - 40, MIN, MAX)
		root.Size = UDim2.fromOffset(width, HEIGHT)
		book.Size = UDim2.fromOffset(width, HEIGHT)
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
end

-- Cette méthode permet d'ouvrir le carnet sur le premier gribouillis de l'équipe.
function NotebookView.open()
	if NotebookView.isOpen or not album then
		return
	end
	NotebookView.isOpen, gui.Enabled, isDirty = true, true, true
	if not chosen or not album.copies[chosen] then
		chosen = if album.team[1] ~= "" then album.team[1] else Characters.LIST[1].id
	end
	Audio.play("page", 1.3)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = cells[chosen :: string].button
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

-- Cette méthode permet de coller tous les autocollants à leur place sur la page de gauche, et les étiquettes de rareté.
local function drawCells()
	local wide, tall = left.Size.X.Offset, left.Size.Y.Offset - HEAD - 8
	local places = AlbumLayout.cells(wide, tall)
	local firstOf = {}
	for _, character in Characters.LIST do
		local cell, place = cells[character.id], places[character.id]
		local copies = album.copies[cell.id]
		local side = place.side
		cell.side = side
		cell.button.Position = UDim2.fromOffset(place.x, HEAD + place.y - side / 2)
		cell.button.Size = UDim2.fromOffset(side, side + AlbumLayout.NAME + AlbumLayout.STARS)
		Ui.showSticker(cell.sticker, cell.id, copies == nil)
		cell.mark.Visible = copies == nil
		cell.mark.Position, cell.mark.Size = UDim2.new(0.5, 0, 0, side * 0.52), UDim2.fromOffset(side, side * 0.5)
		cell.mark.TextSize = math.round(side * 0.4)
		cell.circle.Visible = chosen == cell.id
		cell.circle.Position, cell.circle.Size =
			UDim2.new(0.5, 0, 0, side * 0.5), UDim2.fromOffset(side * 1.34, side * 1.3)
		cell.sign.Visible = copies ~= nil
		cell.sign.Size, cell.sign.Position =
			UDim2.fromOffset(side * 0.27, side * 0.27), UDim2.fromOffset(0, side * 0.02)
		cell.tape.Visible = album.slotOf[cell.id] ~= nil
		cell.tape.Position = UDim2.new(0.78, 0, 0, side * 0.08)
		cell.tape.Size = UDim2.fromOffset(side * 0.5, side * 0.2);
		(cell.tape:FindFirstChildOfClass("TextLabel") :: TextLabel).TextSize = math.round(side * 0.13)
		cell.name.Text = if copies then character.name else "???"
		cell.name.TextColor3 = if copies then INK else GREY
		cell.name.Position, cell.name.Size = UDim2.new(0.5, 0, 0, side), UDim2.new(1.4, 0, 0, AlbumLayout.NAME)
		cell.name.TextSize = AlbumLayout.NAME - 5
		local stars = Album.progress(copies or 1)
		-- Jamais plus larges que lui, à elles toutes : celles de deux voisins se touchaient à vingt et un
		local star = math.min(AlbumLayout.STARS - 2, math.floor(side * 0.9 / #cell.stars))
		for index, image in cell.stars do
			image.Visible = copies ~= nil
			image.Size = UDim2.fromOffset(star, star)
			image.Position = UDim2.new(0.5, (index - 1 - #cell.stars / 2) * star, 0, side + AlbumLayout.NAME - 2)
			local face = if index <= stars then "interface/etoile" else "interface/etoile_vide"
			if image.Name ~= face then
				Paper.setImage(image, face)
			end
		end
		-- L'étiquette de la rareté se colle au-dessus du premier de son groupe, sur chaque rangée où il s'étale
		local rowsOf = firstOf[character.rarity] or {}
		firstOf[character.rarity] = rowsOf
		if not table.find(rowsOf, place.row) then
			table.insert(rowsOf, place.row)
			tags[character.rarity][#rowsOf].Position = UDim2.fromOffset(
				math.max(place.x - side * 0.62, 6),
				HEAD + place.top + math.max(place.tall - side - 84, 0)
			)
		end
	end
	for id, pair in tags do
		for turn, tag in pair do
			tag.Visible = firstOf[id] ~= nil and firstOf[id][turn] ~= nil
		end
	end
	count.Text = `{album.found} / {#Characters.LIST} found`
end

-- Cette méthode permet d'écrire la fiche du gribouillis choisi : tout pour un trouvé, son ombre et sa rareté pour un inconnu.
local function drawFiche()
	local id = chosen :: string
	local character = Characters.BY_ID[id]
	local copies = album.copies[id]
	local rarity = Rarity.BY_ID[character.rarity]
	local isKnown = copies ~= nil
	sheet.name.Text = if isKnown then character.name else "???"
	sheet.pill.Text, sheet.pill.BackgroundColor3 = rarity.name, rarity.color
	sheet.pill.Position = UDim2.fromOffset(34 + #sheet.name.Text * 27, 24)
	sheet.move.Visible = isKnown
	Ui.showSticker(sheet.shadow, if isKnown then nil else id, true)
	sheet.mark.Visible = not isKnown
	for _, part in
		{ sheet.lovesTitle, sheet.sign, sheet.taste, sheet.starsTitle, sheet.goal, sheet.moveTitle, sheet.does }
	do
		part.Visible = isKnown
	end
	for _, star in sheet.stars do
		star.Visible = isKnown
	end
	sheet.earned.Visible = isKnown
	sheet.stamp.Visible = album.slotOf[id] ~= nil
	if not isKnown then
		sheet.aboutTitle.Text = "NOT FOUND YET"
		sheet.perk.Text = `Hides in {Rarity.chanceOf(rarity.rank, album.neon)} of paper balls`
		return
	end
	sheet.aboutTitle.Text = "ABOUT"
	sheet.perk.Text = character.perk
	sheet.does.Text = character.move
	sheet.ink.Text = Format.number(Album.earned(earned, id))
	MoveDemo.show(id)
	Paper.setImage(sheet.sign, signOf(id))
	sheet.taste.Text = TASTES[character.ink or 0] or "Any color"
	local stars, have, need = Album.progress(copies)
	for star, image in sheet.stars do
		Paper.setImage(image, if star <= stars then "interface/etoile" else "interface/etoile_vide")
	end
	sheet.goal.Text = if not need
		then "All stars!"
		elseif need - have == 1 then "1 double for the next star"
		else `{need - have} doubles for the next star`
end

-- Cette méthode permet d'animer et de rafraîchir le carnet ; `now` : le carnet lu (Album.read), `earnedText` : l'attribut `Earned`. Les textes
-- et les images ne changent que si quelque chose a changé.
function NotebookView.step(dt: number, now, earnedText: string?)
	clock += dt
	if album ~= now or earned ~= earnedText then
		album, earned, isDirty = now, earnedText, true
	end
	if not NotebookView.isOpen or not album or not chosen then
		return
	end
	if isDirty then
		isDirty = false
		drawCells()
		drawFiche()
	end
	for id, cell in cells do
		local move: any = {}
		if chosen == id and album.copies[id] then
			-- Celui qu'on vient de toucher fait son tic, une fois
			local part = (clock - joyAt) / Characters.BY_ID[id].lasts
			if part < 1 then
				move = Ui.tic(id, part)
			end
		end
		Ui.poseSticker(cell.sticker, 0, cell.side, cell.side, move)
		-- Ses pieds au bas de sa case, quel que soit le haut du bouton
		cell.sticker.frame.Position =
			UDim2.new(0.5, cell.sticker.frame.Position.X.Offset, 0, cell.sticker.frame.Position.Y.Offset)
	end
	if album.copies[chosen] then
		MoveDemo.step(dt)
	end
end

return NotebookView
