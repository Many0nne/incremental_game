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

-- Cette méthode permet d'arrêter sur le papier d'un panneau tout appui qui ne vise rien, avant le voile qui le fermerait. Seul un bouton arrête
-- l'appui destiné à un autre bouton dessous : `Active` ne protège que le monde 3D, et `InputSink` ne suffit pas (essayés dans Studio, #102).
function Ui.stopPresses(panel: Instance): TextButton
	return Ui.new("TextButton", {
		Name = "Floor",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Selectable = false,
		Text = "",
		ZIndex = 0,
	}, panel)
end

-- Cette méthode permet de poser le bouton rouge qui ferme un panneau, sur son coin haut droit ; `side` : son côté, en unités.
function Ui.close(parent: Instance, side: number, onPress: () -> ()): TextButton
	local button = Ui.new("TextButton", {
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, side * 0.22, 0, -side * 0.22),
		Size = UDim2.fromOffset(side, side),
		BackgroundColor3 = ModelKit.PAINTS[1],
		AutoButtonColor = false,
		Text = "",
		Rotation = 4,
		ZIndex = 20,
	}, parent)
	Ui.felt(button, side * 0.24, math.max(side * 0.055, 3))
	Ui.text({ Size = UDim2.fromScale(1, 1), Text = "X", TextSize = math.round(side * 0.56), ZIndex = 21 }, button, true)
	button.Activated:Connect(onPress)
	return button
end

-- Cette méthode permet de coller une étiquette de couleur, un peu de travers : le nom d'une rareté, ou un mot court. Sa largeur suit le mot.
function Ui.tag(parent: Instance, words: string, color: Color3, size: number, tilt: number, zIndex: number): TextLabel
	local label = Ui.text({
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, math.round(size * 1.5)),
		BackgroundTransparency = 0,
		BackgroundColor3 = color,
		Text = words,
		TextSize = size,
		Rotation = tilt,
		ZIndex = zIndex,
	}, parent, true)
	local stroke = label:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Thickness = math.max(size * 0.13, 2)
	end
	Ui.new("UICorner", { CornerRadius = UDim.new(0, math.round(size * 0.25)) }, label)
	Ui.new("UIPadding", { PaddingLeft = UDim.new(0, size * 0.5), PaddingRight = UDim.new(0, size * 0.5) }, label)
	-- Le bord de l'étiquette : un cadre à part, le contour du texte étant déjà pris
	local edge = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = zIndex }, label)
	Ui.new("UICorner", { CornerRadius = UDim.new(0, math.round(size * 0.25)) }, edge)
	Ui.new("UIStroke", { Thickness = math.max(size * 0.14, 2), Color = INK }, edge)
	return label
end

-- Cette méthode permet de coller un bout de scotch teinté, avec un mot dessus s'il en porte un (« CREW ») ; `wide` : sa longueur.
function Ui.tape(parent: Instance, wide: number, color: Color3, words: string?, zIndex: number): ImageLabel
	local tape = Paper.image(parent, "interface/scotch", zIndex)
	tape.AnchorPoint = Vector2.new(0.5, 0.5)
	tape.Size = UDim2.fromOffset(wide, wide * 0.4)
	tape.ImageColor3 = color
	if words then
		Ui.text(
			{ Size = UDim2.fromScale(1, 1), Text = words, TextSize = math.round(wide * 0.26), ZIndex = zIndex + 1 },
			tape
		)
	end
	return tape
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
