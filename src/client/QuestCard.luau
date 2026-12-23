-- Une demande en images : le dessin voulu et ses cases à cocher. Sert à la bulle du personnage et au rappel de l'interface.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Paper = require(Shared:WaitForChild("Paper"))

local EMPTY, CHECKED = "interface/case_vide", "interface/case_cochee"
-- Part de la hauteur : case à cocher, espace entre deux éléments
local BOX, GAP = 0.6, 0.08

local QuestCard = {}

-- Cette méthode permet de préparer une demande vide dans un cadre.
function QuestCard.new(parent: GuiObject)
	local icon = Paper.image(parent, "", 5)
	icon.ScaleType = Enum.ScaleType.Fit
	return { parent = parent, icon = icon, boxes = {}, count = -1, popAt = {} }
end

-- Cette méthode permet d'afficher une quête à la hauteur `height` (pixels), en partant de (`x`, `y`) ; renvoie la largeur
-- prise. Une case qui se coche rebondit.
function QuestCard.show(card, quest, count: number, isReady: boolean, x: number, y: number, height: number): number
	local target = quest.goal.count or 1
	-- Au trait, comme sur la page où il faut le trouver ; en couleur une fois la demande remplie
	local name = quest.icon .. (if isReady then "_rempli" else "_trait")
	if card.name ~= name then
		card.name = name
		Paper.setImage(card.icon, name)
	end
	if card.quest ~= quest then
		card.quest, card.count = quest, count
	end
	for index = card.count + 1, count do
		card.popAt[index] = os.clock()
	end
	card.count = count

	local pixels = Art.size(name)
	local width = height * math.clamp(pixels.X / pixels.Y, 1, 1.7)
	card.icon.Position = UDim2.fromOffset(x, y)
	card.icon.Size = UDim2.fromOffset(width, height)
	local side, gap = height * BOX, height * GAP
	for index = 1, math.max(target, #card.boxes) do
		local box = card.boxes[index]
		if not box then
			box = Paper.image(card.parent, EMPTY, 5)
			box.AnchorPoint = Vector2.new(0.5, 0.5)
			card.boxes[index] = box
		end
		box.Visible = index <= target
		if box.Visible then
			local face = if index <= count then CHECKED else EMPTY
			if box.Name ~= face then
				Paper.setImage(box, face)
			end
			local age = os.clock() - (card.popAt[index] or 0)
			local pop = 1 + 0.6 * math.max(1 - age / 0.4, 0)
			box.Size = UDim2.fromOffset(side * pop, side * pop)
			box.Position = UDim2.fromOffset(x + width + gap + (index - 0.5) * (side + gap * 0.5), y + height / 2)
		end
	end
	return width + gap + target * (side + gap * 0.5)
end

return QuestCard
