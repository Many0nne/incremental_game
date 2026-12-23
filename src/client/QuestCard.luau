-- Une demande en images : le dessin voulu et ses cases à cocher, ou une petite affiche par grand dessin à finir. Sert à la bulle du
-- personnage et au rappel de l'interface.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Drawings = require(Shared:WaitForChild("Drawings"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local EMPTY, CHECKED = "interface/case_vide", "interface/case_cochee"
-- Part de la hauteur : case à cocher, espace entre deux éléments
local BOX, GAP = 0.6, 0.08
-- Affiches : hauteur (part de celle de la demande), largeur pour une hauteur de 1, écart, inclinaison (degrés), couleur du « ? »
local SHEET, SHEET_WIDE, SHEET_GAP = 0.86, 1.6, 0.16
local TILTS = { -3, 2.5, -2 }
local UNKNOWN = Color3.fromRGB(180, 160, 130)

local QuestCard = {}

-- Cette méthode permet de préparer une demande vide dans un cadre.
function QuestCard.new(parent: GuiObject)
	local icon = Paper.image(parent, "", 5)
	icon.ScaleType = Enum.ScaleType.Fit
	return { parent = parent, icon = icon, boxes = {}, sheets = {}, count = -1, popAt = {} }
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

-- Cette méthode permet d'afficher le dessin voulu et ses cases à cocher ; renvoie la largeur prise.
local function showBoxes(card, quest, count: number, isReady: boolean, x: number, y: number, height: number): number
	-- Au trait, comme sur la page où il faut le trouver ; en couleur une fois la demande remplie
	local name = quest.icon .. (if isReady then "_rempli" else "_trait")
	if card.name ~= name then
		card.name = name
		Paper.setImage(card.icon, name)
	end
	local target = quest.goal.count or 1
	local pixels = Art.size(name)
	local width = height * math.clamp(pixels.X / pixels.Y, 1, 1.7)
	card.icon.Position = UDim2.fromOffset(x, y)
	card.icon.Size = UDim2.fromOffset(width, height)
	local side, gap = height * BOX, height * GAP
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
		box.Position = UDim2.fromOffset(x + width + gap + (index - 0.5) * (side + gap * 0.5), y + height / 2)
	end
	return width + gap + target * (side + gap * 0.5)
end

-- Cette méthode permet de cacher la demande lorsque la réplique du personnage prend sa place.
function QuestCard.hide(card)
	card.icon.Visible = false
	for _, box in card.boxes do
		box.Visible = false
	end
	for _, sheet in card.sheets do
		sheet.frame.Visible = false
	end
end

-- Cette méthode permet d'afficher une quête à la hauteur `height` (pixels), en partant de (`x`, `y`) ; renvoie la largeur
-- prise. Ce qui vient d'être gagné rebondit.
function QuestCard.show(card, quest, count: number, isReady: boolean, x: number, y: number, height: number): number
	if card.quest ~= quest then
		card.quest, card.count = quest, count
	end
	for index = card.count + 1, count do
		card.popAt[index] = os.clock()
	end
	card.count = count
	QuestCard.hide(card)
	if quest.posters then
		return showSheets(card, quest.goal.count or 1, count, x, y, height)
	end
	card.icon.Visible = true
	return showBoxes(card, quest, count, isReady, x, y, height)
end

return QuestCard
