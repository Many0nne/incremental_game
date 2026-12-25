-- Papier : tout ce qui est plat et dessiné (dessins de la page, gribouillis, silhouettes) est une image posée sur une
-- pièce invisible. Couleurs franches quel que soit l'éclairage, et peinture dévoilée par un dégradé, jamais au pixel.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))

local Paper = {}

-- Pixels de toile par stud : assez pour un bord net, l'image elle-même garde sa résolution
local DENSITY = 24
-- Tranche des découpes de carton
local EDGE = Color3.fromRGB(38, 32, 58)

-- Dégradé opaque jusqu'à son bord, puis transparent : c'est lui qui découpe une tache ou un trait en cours.
-- Construits une fois : changer `Transparency` à chaque image coûterait cher, on n'anime que `Offset` et `Scale`.
local BLOT = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.94, 0),
	NumberSequenceKeypoint.new(0.97, 1),
	NumberSequenceKeypoint.new(1, 1),
})
local SOFT = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.15),
	NumberSequenceKeypoint.new(0.6, 0.45),
	NumberSequenceKeypoint.new(1, 1),
})
local WIPE = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.49, 0),
	NumberSequenceKeypoint.new(0.51, 1),
	NumberSequenceKeypoint.new(1, 1),
})

-- Cette méthode permet de créer une pièce invisible et inerte lorsqu'une image doit exister dans le monde.
function Paper.part(name: string, size: Vector3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	return part
end

-- Cette méthode permet d'ouvrir une toile sur une face d'une pièce ; `width` et `height` : sa taille en studs.
function Paper.canvas(part: BasePart, face: Enum.NormalId, width: number, height: number): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(width * DENSITY, height * DENSITY)
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = part
	return gui
end

-- Cette méthode permet de poser une image du catalogue Art sur une toile, en plein cadre.
function Paper.image(parent: Instance, name: string, zIndex: number): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Image = Art.id(name)
	label.ZIndex = zIndex
	label.Parent = parent
	return label
end

-- Cette méthode permet de changer l'image d'un élément lorsqu'un autre dessin prend sa place.
function Paper.setImage(label: ImageLabel, name: string)
	label.Name = name
	label.Image = Art.id(name)
end

-- Cette méthode permet de retourner une image de gauche à droite lorsqu'un personnage regarde de l'autre côté.
function Paper.mirror(label: ImageLabel, name: string, flipped: boolean)
	local size = Art.size(name)
	label.ImageRectOffset = if flipped then Vector2.new(size.X, 0) else Vector2.zero
	label.ImageRectSize = if flipped then Vector2.new(-size.X, size.Y) else Vector2.zero
end

-- Cette méthode permet d'ajouter un dégradé à un élément ; `kind` : "blot" (tache nette), "soft" (halo) ou "wipe" (trait
-- qui avance de gauche à droite).
function Paper.gradient(target: GuiObject, kind: string): UIGradient
	local gradient = Instance.new("UIGradient")
	if kind == "wipe" then
		gradient.Transparency = WIPE
	else
		gradient.Type = Enum.GradientType.Radial
		gradient.Transparency = if kind == "blot" then BLOT else SOFT
	end
	gradient.TileMode = Enum.GradientTileMode.Clamp
	gradient.Parent = target
	return gradient
end

-- Cette méthode permet d'avancer un dégradé "wipe" : 0 cache tout, 1 montre tout.
function Paper.wipe(gradient: UIGradient, amount: number)
	-- Le bord part juste avant l'image et finit juste après. Le décalage ne tourne pas avec le dégradé : tourné vers le haut (-90), il
	-- se décale vers le haut
	local shift = -0.52 + 1.04 * amount
	gradient.Offset = if gradient.Rotation == -90 then Vector2.new(0, -shift) else Vector2.new(shift, 0)
end

-- Cette méthode permet de poser un disque de couleur doux (halo de peinture fraîche, tache laissée au sol) sur une toile.
function Paper.disc(parent: Instance, name: string, color: Color3, zIndex: number): Frame
	local disc = Instance.new("Frame")
	disc.Name = name
	disc.AnchorPoint = Vector2.new(0.5, 0.5)
	disc.Position = UDim2.fromScale(0.5, 0.5)
	disc.Size = UDim2.fromScale(1, 1)
	disc.BackgroundColor3 = color
	disc.BorderSizePixel = 0
	disc.ZIndex = zIndex
	disc.Visible = false
	Paper.gradient(disc, "soft")
	disc.Parent = parent
	return disc
end

-- Cette méthode permet de tapisser une face d'un papier qui se répète ; `tile` : côté du motif en studs.
function Paper.tile(part: BasePart, face: Enum.NormalId, name: string, tile: number): Texture
	local texture = Instance.new("Texture")
	texture.Name = name
	texture.Face = face
	texture.Texture = Art.id(name)
	texture.StudsPerTileU = tile
	texture.StudsPerTileV = tile
	texture.Parent = part
	return texture
end

-- Cette méthode permet de ne montrer, sur toute la face d'une pièce, qu'un morceau d'une image : `rect` { gauche, haut, largeur, hauteur } en pixels.
-- `isFlipped` : retourné de gauche à droite ; `times` : répété autant de fois en largeur (morceau aussi large que l'image).
function Paper.crop(print: Decal, name: string, rect: { number }, isFlipped: boolean?, times: number?)
	local size = Art.size(name)
	local wide = rect[3] / size.X * (times or 1)
	-- (`any` : plus récent que nos définitions de types)
	local own = print :: any
	own.UVScale = Vector2.new(if isFlipped then -wide else wide, rect[4] / size.Y)
	own.UVOffset = Vector2.new(rect[1] / size.X + (if isFlipped then wide else 0), rect[2] / size.Y)
end

-- Cette méthode permet de découper une image dans du carton : une face en couleur vers +Z, une au dos, et une tranche sombre entre
-- les deux. `scale` : 1 à 64 pixels par stud. Renvoie ses pièces et leur place par rapport au pied du dessin.
function Paper.cutout(name: string, scale: number): { { part: BasePart, offset: CFrame } }
	local pixels, box = Art.size(name), Art.box(name)
	local width, height = pixels.X / 64 * scale, pixels.Y / 64 * scale
	-- La marge sous le dessin passe sous terre
	local lift = height * (box.y + box.height - 0.5)
	local layers = {}
	-- Une pièce par épaisseur : Roblox trie les toiles selon le centre de leur pièce, une tranche sombre couvrirait la couleur
	for layer = -2, 2 do
		local part = Paper.part("Cutout", Vector3.new(width, height, 0.05))
		for _, face in { Enum.NormalId.Back, Enum.NormalId.Front } do
			local isBack = face == Enum.NormalId.Back
			-- Une face en couleur ne se voit que de son côté
			if layer == (if isBack then -2 else 2) then
				continue
			end
			local image = Paper.image(Paper.canvas(part, face, width, height), name, 1)
			if math.abs(layer) < 2 then
				image.ImageColor3 = EDGE
			end
			Paper.mirror(image, name, not isBack)
		end
		table.insert(layers, { part = part, offset = CFrame.new(0, lift, layer * 0.2) })
	end
	return layers
end

-- Cette méthode permet de coucher une image au sol, haut du dessin vers le nord : la toile de la face du dessus a sa
-- droite sur l'axe Z de la pièce, d'où le quart de tour. La pièce mesure donc (hauteur, épaisseur, largeur).
function Paper.flat(x: number, y: number, z: number, degrees: number): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(degrees - 90), 0)
end

return table.freeze(Paper)
