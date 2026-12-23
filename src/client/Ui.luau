-- Briques communes de l'interface : éléments, contour au feutre, texte rond, et images d'un gribouillis à l'écran.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Characters = require(Shared:WaitForChild("Characters"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Tics = require(script.Parent:WaitForChild("Tics"))

local Ui = {}

local INK = ModelKit.INK
local WHITE = Color3.new(1, 1, 1)
-- Un bord de rareté dépasse de l'autocollant : son image est plus grande d'autant (assets/art/README.md)
local BORDER = 1.25

-- Cette méthode permet de créer un élément d'interface avec ses propriétés lorsqu'on assemble un écran.
function Ui.new(class: string, props, parent: Instance?): any
	local object = Instance.new(class)
	for name, value in props do
		(object :: any)[name] = value
	end
	object.Parent = parent
	return object
end

-- Cette méthode permet de donner à un cadre des coins ronds et un contour au feutre ; renvoie le contour.
function Ui.felt(frame: GuiObject, radius: number, thickness: number): UIStroke
	Ui.new("UICorner", { CornerRadius = UDim.new(0, radius) }, frame)
	return Ui.new(
		"UIStroke",
		{ Thickness = thickness, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
		frame
	)
end

-- Cette méthode permet d'ajouter un texte rond, cerné s'il doit se lire sur n'importe quel fond.
function Ui.text(props, parent: Instance, outlined: boolean?): TextLabel
	local label = Ui.new(
		"TextLabel",
		-- Vide d'abord : sinon « Label » s'affiche pendant que le jeu charge
		{ BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, Text = "", TextColor3 = INK, TextSize = 26 },
		parent
	)
	for name, value in props do
		(label :: any)[name] = value
	end
	if outlined then
		label.TextColor3 = props.TextColor3 or WHITE
		Ui.new("UIStroke", { Thickness = 3, Color = INK }, label)
	end
	return label
end

-- Cette méthode permet de poser un gribouillis à l'écran, avec son bord de rareté si `hasBorder`. Son cadre est centré sur sa
-- position ; `Ui.showSticker` choisit qui il montre.
function Ui.sticker(parent: Instance, hasBorder: boolean, zIndex: number)
	local frame = Ui.new("Frame", {
		Name = "Sticker",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		ZIndex = zIndex,
	}, parent)
	local border
	if hasBorder then
		border = Paper.image(frame, "", 1)
		border.AnchorPoint = Vector2.new(0.5, 0.5)
		border.Position = UDim2.fromScale(0.5, 0.5)
		border.Size = UDim2.fromScale(BORDER, BORDER)
	end
	return { frame = frame, border = border, image = Paper.image(frame, "", 2), id = nil :: string? }
end

-- Cette méthode permet de montrer un gribouillis (nil : personne) ; `isShadow` : son ombre, pour ceux qui manquent.
function Ui.showSticker(sticker, id: string?, isShadow: boolean?)
	sticker.frame.Visible = id ~= nil
	if not id then
		return
	end
	if sticker.id ~= id then
		sticker.id = id
		Paper.setImage(sticker.image, Characters.BY_ID[id].rest)
		if sticker.border then
			Paper.setImage(sticker.border, `bords/{id}_repos_bord`)
		end
	end
	-- Noir pur : la moindre teinte laisserait deviner le dessin
	sticker.image.ImageColor3 = if isShadow then Color3.new() else WHITE
	sticker.image.ImageTransparency = if isShadow then 0.45 else 0
	if sticker.border then
		sticker.border.ImageTransparency = if isShadow then 0.35 else 0
	end
end

-- Cette méthode permet de poser un autocollant à l'écran, pieds en (`x`, `y`), haut de `side` pixels, déformé par `move` (mêmes
-- champs qu'un tic, en studs) : il penche autour de ses pieds, comme dans le monde.
function Ui.poseSticker(sticker, x: number, y: number, side: number, move)
	local stud = side / 5
	local near = 1 + (move.poke or 0) * 0.14
	local squash = move.squash or 0
	local wide, tall = side * near * (1 + squash * 0.6), side * near * (1 - squash)
	local roll = move.roll or 0
	local feetX, feetY = x + (move.slide or 0) * stud, y - (move.hop or 0) * stud
	-- Le cadre tourne autour de son centre : on déplace ce centre pour que les pieds restent en place
	sticker.frame.Position = UDim2.new(0.5, feetX + math.sin(roll) * tall / 2, 0.5, feetY - math.cos(roll) * tall / 2)
	sticker.frame.Size = UDim2.fromOffset(wide, tall)
	sticker.frame.Rotation = math.deg(roll)
end

-- Cette méthode permet de calculer la pose du tic d'un gribouillis à l'écran ; `t` de 0 à 1.
function Ui.tic(id: string, t: number)
	local name = Characters.BY_ID[id].tic
	local move = Tics.MOVES[name](t)
	if name == "circle" then
		-- À plat, courir en rond se réduit à un aller et retour
		move.slide = Tics.orbit(t) * 0.7
	end
	return move
end

return table.freeze(Ui)
