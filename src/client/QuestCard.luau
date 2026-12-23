-- La quête acceptée, dans l'interface : l'image de ce qu'on cherche, une phrase d'action, et ses cases à cocher ou une petite affiche par
-- grand dessin à finir. Une fois remplie, elle dit chez qui retourner.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Characters = require(Shared:WaitForChild("Characters"))
local Dialogue = require(Shared:WaitForChild("Dialogue"))
local Drawings = require(Shared:WaitForChild("Drawings"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local EMPTY, CHECKED = "interface/case_vide", "interface/case_cochee"
-- Marges sur les côtés, puis en haut et en bas, côté de l'image, largeur de la phrase, hauteur d'une de ses lignes et de la rangée de cases, en unités de l'interface
local PAD, EDGE, ICON, WORDS, LINE, ROW = 12, 8, 62, 214, 27, 30
-- Lettres qui tiennent sur une ligne
local LETTERS = 23
-- Espace entre deux cases, en part de leur côté
local GAP = 0.14
-- Affiches : hauteur (part de celle de la demande), largeur pour une hauteur de 1, écart, inclinaison (degrés), couleur du « ? »
local SHEET, SHEET_WIDE, SHEET_GAP = 0.92, 1.6, 0.2
local TILTS = { -3, 2.5, -2 }
local UNKNOWN = Color3.fromRGB(180, 160, 130)
-- Le signe de la couleur qui compte (carnet : flamme, goutte, éclair), sa hauteur, et de combien il mord sur le dessin
local SIGNS = { "interface/signe_rouge", "interface/signe_bleu", "interface/signe_jaune" }
local SIGN, BITE = 0.74, 0.14
-- Plusieurs dessins conviennent : ils défilent. Au-delà de tant de cases, un compteur les remplace
local EACH_SECONDS, MOST_BOXES = 1.3, 5
local MISS_SECONDS = 0.8

local QuestCard = {}
-- Dernière fois qu'un dessin demandé a été fini par quelqu'un qui ne compte pas
local missedAt = -10

-- Cette méthode permet de préparer une demande vide dans un cadre.
function QuestCard.new(parent: GuiObject)
	local icon = Paper.image(parent, "", 5)
	icon.ScaleType = Enum.ScaleType.Fit
	local sign = Paper.image(parent, "", 6)
	sign.AnchorPoint = Vector2.new(0.5, 0.5)
	-- Mot collé sur le dessin (« x2 »), et compteur d'une longue demande
	local badge = Ui.text({ TextColor3 = ModelKit.GOLD, Rotation = -8, ZIndex = 7 }, parent, true)
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	local tally = Ui.text({ ZIndex = 5, TextXAlignment = Enum.TextXAlignment.Left }, parent)
	local task = Ui.text({
		ZIndex = 5,
		TextSize = 24,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, parent)
	-- La tête de celui qui appellera
	local head = Paper.image(parent, "", 5)
	head.ScaleType = Enum.ScaleType.Fit
	return {
		parent = parent,
		icon = icon,
		sign = sign,
		badge = badge,
		tally = tally,
		task = task,
		head = head,
		boxes = {},
		sheets = {},
		count = -1,
		popAt = {},
	}
end

-- Cette méthode permet de secouer le signe de couleur lorsqu'un dessin demandé vient d'être fini par quelqu'un d'une autre couleur.
function QuestCard.miss()
	missedAt = os.clock()
end

-- Cette méthode permet de savoir si l'équipe du joueur a un gribouillis de la couleur `ink`.
local function hasCrew(ink: number): boolean
	for _, id in string.split(Players.LocalPlayer:GetAttribute("Team") or "", ",") do
		local character = Characters.BY_ID[id]
		if character and character.ink == ink then
			return true
		end
	end
	return false
end

-- Cette méthode permet de poser à côté du dessin le signe de la couleur qui doit le finir ; éteint et barré de secousses quand personne ne
-- l'a dans l'équipe. Renvoie la largeur prise en plus.
local function showSign(card, ink: number, x: number, y: number, height: number): number
	local side = height * SIGN
	if card.sign.Name ~= SIGNS[ink] then
		Paper.setImage(card.sign, SIGNS[ink])
	end
	local isHere = hasCrew(ink)
	local miss = math.max(1 - (os.clock() - missedAt) / MISS_SECONDS, 0)
	card.sign.Visible = true
	card.sign.ImageTransparency = if isHere then 0 else 0.45 + 0.35 * math.sin(os.clock() * 7)
	card.sign.Rotation = 22 * miss * math.sin(os.clock() * 32)
	card.sign.Size = UDim2.fromOffset(side * (1 + 0.35 * miss), side * (1 + 0.35 * miss))
	card.sign.Position = UDim2.fromOffset(x + side * (0.5 - BITE), y + height * 0.56)
	return side * (1 - BITE)
end

-- Cette méthode permet de choisir le dessin à montrer : celui de la quête, ou chacun à son tour quand plusieurs conviennent.
local function iconOf(quest, isReady: boolean): string
	local kinds = quest.needs
	if not isReady and quest.crew and kinds and #kinds > 1 then
		return Drawings.KINDS[kinds[math.floor(os.clock() / EACH_SECONDS) % #kinds + 1]].line
	end
	return quest.icon .. (if isReady then "_rempli" else "_trait")
end

-- Cette méthode permet de fabriquer une petite affiche : la même qu'au mur, son dessin ou un « ? ».
local function newSheet(parent: GuiObject, index: number)
	local frame = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = TILTS[(index - 1) % #TILTS + 1],
		ZIndex = 5,
	}, parent)
	local edge = Ui.new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, frame)
	local image = Paper.image(frame, "", 6)
	image.ScaleType = Enum.ScaleType.Fit
	local mark = Ui.new("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Enum.Font.LuckiestGuy,
		Text = "?",
		TextColor3 = UNKNOWN,
		ZIndex = 6,
	}, frame)
	return { frame = frame, edge = edge, image = image, mark = mark }
end

-- Cette méthode permet de grossir un instant ce qui vient d'être gagné.
local function popOf(card, index: number): number
	return 1 + 0.6 * math.max(1 - (os.clock() - (card.popAt[index] or 0)) / 0.4, 0)
end

-- Cette méthode permet d'afficher les affiches à finir, celles des grands dessins déjà finis d'abord ; renvoie la largeur prise.
local function showSheets(card, target: number, count: number, x: number, y: number, height: number): number
	local tall = height * SHEET
	local wide, gap = tall * SHEET_WIDE, height * SHEET_GAP
	local done = string.split(Players.LocalPlayer:GetAttribute("Posters") or "", ",")
	for index = 1, target do
		local sheet = card.sheets[index] or newSheet(card.parent, index)
		card.sheets[index] = sheet
		local isDone = index <= count
		if isDone then
			-- Une vieille sauvegarde peut avoir plus de pages tournées que d'affiches
			local id = if (done[index] or "") ~= "" then done[index] else Drawings.BIGS[index]
			local name = Drawings.BIG_ART[id].fill
			if sheet.image.Name ~= name then
				Paper.setImage(sheet.image, name)
			end
		end
		sheet.frame.Visible = true
		sheet.image.Visible, sheet.mark.Visible = isDone, not isDone
		sheet.mark.TextSize = math.round(tall * 0.8)
		sheet.frame.BackgroundColor3 = if isDone then ModelKit.PAGE else ModelKit.PAPER
		sheet.edge.Color = if isDone then ModelKit.INK else UNKNOWN
		sheet.edge.Thickness = math.max(height / 26, 1.5)
		local pop = popOf(card, index)
		sheet.frame.Size = UDim2.fromOffset(wide * pop, tall * pop)
		sheet.frame.Position = UDim2.fromOffset(x + wide / 2 + (index - 1) * (wide + gap), y + height / 2)
	end
	return target * wide + (target - 1) * gap
end

-- Cette méthode permet d'afficher le dessin voulu, son mot (« x2 ») et le signe de la couleur qui compte ; renvoie la largeur prise.
local function showIcon(card, quest, isReady: boolean, x: number, y: number, height: number): number
	-- Au trait, comme sur la page où il faut le trouver ; en couleur une fois la demande remplie
	local name = iconOf(quest, isReady)
	if card.name ~= name then
		card.name = name
		Paper.setImage(card.icon, name)
	end
	local pixels = Art.size(name)
	local width = height * math.clamp(pixels.X / pixels.Y, 1, 1.5)
	card.icon.Visible = true
	card.icon.Position = UDim2.fromOffset(x, y)
	card.icon.Size = UDim2.fromOffset(width, height)
	if quest.badge then
		card.badge.Visible, card.badge.Text = true, quest.badge
		card.badge.TextSize = math.round(height * 0.52)
		card.badge.Size = UDim2.fromOffset(height, height * 0.6)
		card.badge.Position = UDim2.fromOffset(x + width * 0.8, y + height * 0.8)
		width += height * 0.12
	end
	if quest.crew and not isReady then
		width += showSign(card, quest.crew, x + width, y, height)
	end
	return width
end

-- Cette méthode permet d'afficher les cases à cocher, ou un compteur s'il y en a beaucoup ; renvoie la largeur prise.
local function showBoxes(card, target: number, count: number, x: number, y: number, side: number): number
	if target > MOST_BOXES then
		local text = `{count}/{target}`
		card.tally.Visible, card.tally.Text = true, text
		card.tally.TextSize = math.round(side * 0.95 * (1 + 0.3 * (popOf(card, count) - 1)))
		card.tally.Position = UDim2.fromOffset(x, y)
		local wide = #`{target}/{target}` * side * 0.6
		card.tally.Size = UDim2.fromOffset(wide, side)
		return wide
	end
	local gap = side * GAP
	for index = 1, target do
		local box = card.boxes[index]
		if not box then
			box = Paper.image(card.parent, EMPTY, 5)
			box.AnchorPoint = Vector2.new(0.5, 0.5)
			card.boxes[index] = box
		end
		box.Visible = true
		local face = if index <= count then CHECKED else EMPTY
		if box.Name ~= face then
			Paper.setImage(box, face)
		end
		local pop = popOf(card, index)
		box.Size = UDim2.fromOffset(side * pop, side * pop)
		box.Position = UDim2.fromOffset(x + (index - 0.5) * side + (index - 1) * gap, y + side / 2)
	end
	return target * side + (target - 1) * gap
end

-- Cette méthode permet de tout cacher avant de montrer autre chose.
function QuestCard.hide(card)
	card.icon.Visible, card.head.Visible = false, false
	card.sign.Visible, card.badge.Visible, card.tally.Visible, card.task.Visible = false, false, false, false
	for _, box in card.boxes do
		box.Visible = false
	end
	for _, sheet in card.sheets do
		sheet.frame.Visible = false
	end
end

-- Cette méthode permet d'afficher la promesse d'une quête pas encore ouverte : la tête de celui qui appellera (`face` : image et cadre, voir
-- Cast.face) et la page où il le fera. Renvoie la largeur prise.
function QuestCard.wait(card, face, page: number, x: number, y: number, height: number): number
	QuestCard.hide(card)
	card.quest = nil
	if card.head.Name ~= face.image then
		Paper.setImage(card.head, face.image)
	end
	local rect = face.rect
	card.head.ImageRectOffset, card.head.ImageRectSize = Vector2.new(rect[1], rect[2]), Vector2.new(rect[3], rect[4])
	local width = height * rect[3] / rect[4]
	card.head.Visible = true
	card.head.Position, card.head.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(width, height)
	local text = `Page {page}`
	card.tally.Visible, card.tally.Text = true, text
	card.tally.TextSize = math.round(height * 0.62)
	card.tally.Position = UDim2.fromOffset(x + width + height * 0.16, y)
	local wide = #text * height * 0.33
	card.tally.Size = UDim2.fromOffset(wide, height)
	return width + height * 0.16 + wide
end

-- Cette méthode permet d'afficher la quête acceptée ; renvoie la taille que prend la carte. Ce qui vient d'être gagné rebondit.
function QuestCard.show(card, quest, count: number, isReady: boolean): Vector2
	if card.quest ~= quest then
		card.quest, card.count = quest, count
		card.words = Dialogue.fill(quest, quest.task)
	end
	for index = card.count + 1, count do
		card.popAt[index] = os.clock()
	end
	card.count = count
	QuestCard.hide(card)
	local words = if isReady then `Go back to {Layout.CHARACTERS[quest.npc].name}` else card.words
	local lines = if #words > LETTERS then 2 else 1
	local tall = math.max(lines * LINE + 5 + ROW, ICON)
	local x = PAD
	if quest.icon then
		x += showIcon(card, quest, isReady, PAD, EDGE + (tall - ICON) / 2, ICON) + 12
	end
	card.task.Visible, card.task.Text = true, words
	card.task.Position, card.task.Size = UDim2.fromOffset(x, EDGE), UDim2.fromOffset(WORDS, lines * LINE)
	local target, rowY = quest.goal.count or 1, EDGE + lines * LINE + 5
	if quest.posters then
		showSheets(card, target, count, x, rowY, ROW)
	else
		showBoxes(card, target, count, x, rowY, ROW)
	end
	return Vector2.new(x + WORDS + PAD, tall + EDGE * 2)
end

return QuestCard
