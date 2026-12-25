-- L'étiquette de prix, la même partout (décor de la ville, cité du ciel) : papier crème, trait d'encre arrondi, la goutte (ou la page) à gauche de ce qui manque,
-- en Fredoka. Pour un grand décor (`does`), son nom devant et dessous à quoi il sert. Sa taille est en pixels : elle se lit aussi bien sur un grand écran que
-- sur un téléphone. Ce module ne la place pas : à chacun de l'accrocher.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ModelKit = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelKit"))

local PriceTag = {}

-- Cette méthode permet de dessiner le signe d'une étiquette, à gauche de son nombre : une goutte d'encre, ou une page
-- pour ce qui se gagne en tournant des pages.
local function buildSign(card: Frame, isPage: boolean)
	local sign = Instance.new("Frame")
	sign.AnchorPoint = Vector2.new(0.5, 0.5)
	sign.SizeConstraint = Enum.SizeConstraint.RelativeYY
	sign.BackgroundColor3 = if isPage then ModelKit.PAGE else ModelKit.PAINTS[2]
	local corner = Instance.new("UICorner")
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Thickness = 2.5
	edge.Color = ModelKit.INK
	edge.Parent = sign
	if isPage then
		sign.Position = UDim2.fromScale(0, 0.5)
		sign.Size = UDim2.fromScale(0.46, 0.6)
		corner.CornerRadius = UDim.new(0.12, 0)
		for line = 1, 3 do
			local rule = Instance.new("Frame")
			rule.BorderSizePixel = 0
			rule.BackgroundColor3 = ModelKit.PAINTS[2]
			rule.Position = UDim2.fromScale(0.18, line * 0.25 - 0.04)
			rule.Size = UDim2.fromScale(0.64, 0.08)
			rule.Parent = sign
		end
	else
		-- Un carré debout sur un coin, arrondi partout sauf en haut : une goutte
		sign.Position = UDim2.fromScale(0, 0.55)
		sign.Size = UDim2.fromScale(0.42, 0.42)
		sign.Rotation = 45
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.TopLeftRadius = UDim.new(0, 0)
	end
	corner.Parent = sign
	sign.Parent = card
	return sign
end

-- Cette méthode permet d'ajouter un texte à gauche d'une étiquette.
local function newText(card: Frame, words: string): TextLabel
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.TextColor3 = ModelKit.INK
	text.Text = words
	text.Parent = card
	return text
end

-- Cette méthode permet de retenir la plus longue des lignes qui disent à quoi il sert, pour la largeur de l'étiquette.
local function measure(tag, lines: { string })
	tag.widest = 0
	for _, line in lines do
		tag.widest = math.max(tag.widest, #line)
	end
end

-- Cette méthode permet de créer une étiquette, à accrocher par l'appelant ; `cost` : { pages?, name?, does? (lignes) }. Avec `does`, c'est celle d'un grand
-- décor, qui porte son nom.
function PriceTag.new(cost)
	local gui = Instance.new("BillboardGui")
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	local card = Instance.new("Frame")
	-- Marge pour le trait, que le cadre couperait
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.new(1, -8, 1, -8)
	card.BackgroundColor3 = ModelKit.PAPER
	card.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.35, 0)
	corner.Parent = card
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Thickness = 3
	edge.Color = ModelKit.INK
	edge.Parent = card
	local tag: any = {
		gui = gui,
		text = newText(card, ""),
		card = card,
		corner = corner,
		sign = buildSign(card, cost.pages ~= nil),
		hasSign = true,
	}
	if cost.does then
		-- Son nom devant le nombre, et dessous, à quoi il sert
		tag.name, tag.does = newText(card, cost.name), newText(card, table.concat(cost.does, "\n"))
		tag.does.TextYAlignment = Enum.TextYAlignment.Top
		measure(tag, cost.does)
		tag.sign.SizeConstraint = Enum.SizeConstraint.RelativeXY
	end
	return tag
end

-- Cette méthode permet de changer le nom et la ligne d'un grand décor lorsque l'étiquette passe à un autre ; il faut ensuite la réécrire.
function PriceTag.rename(tag, name: string, does: string)
	if tag.name.Text == name and tag.does.Text == does then
		return
	end
	tag.name.Text, tag.does.Text = name, does
	measure(tag, string.split(does, "\n"))
	tag.message = nil
end

-- Cette méthode permet de ranger l'étiquette d'un grand décor : son nom, ce qu'il en manque s'il n'est pas fini, et à quoi il sert ; `height` : hauteur
-- d'une ligne, `letter` : celle de ses lettres.
local function layGrand(tag, message: string, height: number, letter: number)
	local left, small = height * 0.36, math.max(math.round(letter * 0.74), 15)
	local after = left + letter * 0.57 * #tag.name.Text
	local hasPrice = message ~= ""
	tag.sign.Visible = hasPrice and tag.hasSign
	tag.name.Position, tag.name.Size = UDim2.fromOffset(left, 0), UDim2.fromOffset(after - left, height)
	tag.name.TextSize = letter
	if hasPrice then
		tag.sign.Position, tag.sign.Size =
			UDim2.fromOffset(after + height * 0.5, height * 0.56), UDim2.fromOffset(height * 0.4, height * 0.4)
		tag.text.Position = UDim2.fromOffset(after + height * 0.84, 0)
		after += height * 0.84 + letter * 0.6 * #message
		tag.text.Size, tag.text.TextSize = UDim2.fromOffset(letter * 0.6 * #message + 8, height), letter
	end
	tag.text.Text = message
	local _, breaks = string.gsub(tag.does.Text, "\n", "")
	local tall = small * 1.1 * (breaks + 1)
	tag.does.Position, tag.does.Size = UDim2.fromOffset(left, height * 0.92), UDim2.new(1, -left, 0, tall)
	tag.does.TextSize = small
	tag.corner.CornerRadius = UDim.new(0, height * 0.32)
	tag.gui.Size = UDim2.fromOffset(
		math.max(after, left + small * 0.55 * tag.widest) + left + 8,
		height * 0.92 + tall + height * 0.28 + 8
	)
end

-- Cette méthode permet d'écrire une étiquette et de l'ajuster à son texte et à l'écran, seulement lorsqu'ils changent.
function PriceTag.write(tag, message: string, screenHeight: number)
	if tag.message == message and tag.screenHeight == screenHeight then
		return
	end
	tag.message, tag.screenHeight = message, screenHeight
	local height = math.clamp(math.round(screenHeight * 0.06), 34, 64)
	local letter = height * 0.62
	if tag.does then
		layGrand(tag, message, height, letter)
		return
	end
	-- FredokaOne : un caractère fait environ six dixièmes de sa hauteur
	local width = letter * 0.6 * #message
	local before = height * (if tag.sign.Visible then 0.78 else 0.36)
	tag.gui.Size = UDim2.fromOffset(before + height * 0.47 + width, height)
	tag.sign.Position = UDim2.new(0, height * 0.42, tag.sign.Position.Y.Scale, 0)
	tag.text.Position = UDim2.fromOffset(before, 0)
	tag.text.Size = UDim2.new(1, -before, 1, 0)
	tag.text.TextSize = letter
	tag.text.Text = message
end

return table.freeze(PriceTag)
