-- Le silo de Mamie Bombe : des volumes calés sur les pixels du dessin, et le dessin collé sur leurs façades, comme les grands décors
-- (PlaceModel). La fresque partage la toile de la façade : deux toiles superposées se trieraient au hasard de la caméra.
-- Pied au sol à l'origine, façade vers +Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local PlaceModel = require(Shared:WaitForChild("Models"):WaitForChild("PlaceModel"))

local IMAGE, SKETCH, MURAL = "decor/silo_rempli", "decor/fresque_trait", "decor/fresque_rempli"
local RED, YELLOW = Color3.fromRGB(255, 51, 85), Color3.fromRGB(255, 212, 13)
local STEEL, STEEL_LIGHT = Color3.fromRGB(145, 152, 176), Color3.fromRGB(196, 202, 218)
-- Profondeur du corps et de son socle, en studs
local DEPTH, BASE_DEPTH = 9, 11
-- Façades { gauche, haut, droite, bas }, en pixels du dessin
local FRONT, FOOT = { 100, 30, 960, 930 }, { 100, 930, 960, 1000 }
-- La fresque { gauche, haut, droite, bas }, sans ses trois coulures : elles pendent dessous, jusque sur le socle
local PICTURE, DRIPS_LOW = { 200, 312, 824, 912 }, 968
-- Taches de peinture qui la dévoilent, l'une après l'autre : centre et rayon (0 à 1, la largeur de la fresque). La couleur monte par
-- les bords ; le visage, au milieu, reste nu jusqu'à la dernière : de près, le haut de la fresque passe sous les jauges
local BLOBS = {
	{ 0.13, 0.87, 0.3 },
	{ 0.5, 0.98, 0.26 },
	{ 0.87, 0.87, 0.3 },
	{ 0.92, 0.5, 0.28 },
	{ 0.08, 0.5, 0.28 },
	{ 0.13, 0.13, 0.3 },
	{ 0.5, 0.04, 0.27 },
	{ 0.87, 0.13, 0.3 },
	{ 0.5, 0.53, 0.46 },
}
-- Largeur d'une coulure fraîche, en pixels du dessin
local RUN_WIDE = 24

local SiloModel = {}

-- Cette méthode permet de poser sur une toile un morceau { gauche, haut, droite, bas } de la fresque peinte ; `corner` : coin
-- de la toile dans le dessin.
local function crop(canvas: Instance, rect: { number }, corner: { number }, zIndex: number): ImageLabel
	local image = Paper.image(canvas, MURAL, zIndex)
	image.Position = UDim2.fromOffset(rect[1] - corner[1], rect[2] - corner[2])
	image.Size = UDim2.fromOffset(rect[3] - rect[1], rect[4] - rect[2])
	image.ImageRectOffset = Vector2.new(rect[1], rect[2])
	image.ImageRectSize = Vector2.new(rect[3] - rect[1], rect[4] - rect[2])
	image.Visible = false
	return image
end

-- Cette méthode permet de préparer la fresque, cachée : la peinture finie, ses taches, une coulure fraîche par tache, et ses trois coulures
-- du bas, à cheval sur la façade et sur le socle. Tout est créé d'avance : une image demandée au moment de la montrer arrive trop tard.
local function buildMural(front: Instance, foot: Instance)
	local mural = { whole = crop(front, PICTURE, FRONT, 3), blobs = {}, runs = {}, drips = {} }
	for index, at in BLOBS do
		local image = crop(front, PICTURE, FRONT, 3)
		local gradient = Paper.gradient(image, "blot")
		gradient.Offset = Vector2.new(at[1] - 0.5, at[2] - 0.5)
		local x, y = PICTURE[1] + (PICTURE[3] - PICTURE[1]) * at[1], PICTURE[2] + (PICTURE[4] - PICTURE[2]) * at[2]
		mural.blobs[index] = { image = image, gradient = gradient, x = x, y = y, radius = at[3] }
		local run = Instance.new("Frame")
		run.AnchorPoint = Vector2.new(0.5, 0)
		run.Position = UDim2.fromOffset(x - FRONT[1] + (index % 3 - 1) * 60, y - FRONT[2])
		run.Size = UDim2.fromOffset(RUN_WIDE, 0)
		run.BackgroundColor3 = ModelKit.PAINTS[index % 3 + 1]
		run.BorderSizePixel = 0
		run.ZIndex = 4
		run.Visible = false
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = run
		local edge = Instance.new("UIStroke")
		edge.Thickness = 6
		edge.Color = ModelKit.INK
		edge.Parent = run
		run.Parent = front
		mural.runs[index] = { frame = run, edge = edge }
	end
	for _, part in { { front, FRONT, PICTURE[4], FRONT[4] }, { foot, FOOT, FOOT[2], DRIPS_LOW } } do
		local image = crop(part[1], { PICTURE[1], part[3], PICTURE[3], part[4] }, part[2], 3)
		table.insert(mural.drips, { image = image, top = part[3], bottom = part[4] })
	end
	mural.dripsTop, mural.dripsLow = PICTURE[4], DRIPS_LOW
	return mural
end

-- Cette méthode permet de construire le silo, `width` studs de large ; renvoie le modèle, le dégradé qui dévoile l'esquisse (Paper.wipe),
-- une fonction qui situe un pixel du dessin sur la façade, et la fresque (buildMural).
function SiloModel.build(width: number)
	local kit = ModelKit.new("Silo")
	local frame = PlaceModel.frame(IMAGE, width)
	local block, panel = PlaceModel.block, PlaceModel.panel
	block(kit, frame, { 192, 312, 836, 940 }, 0, DEPTH, { color = STEEL_LIGHT, name = "Body" })
	-- Le toit : un ovale couché, dont seule la moitié haute dépasse du corps
	kit:add({
		shape = "drum",
		size = Vector3.new(DEPTH - 1, 370 * frame.unit, 716 * frame.unit),
		at = CFrame.new(frame.x(514), frame.y(312), 0) * ModelKit.FORWARD,
		color = RED,
		outline = 0.2,
		name = "Roof",
	})
	block(kit, frame, { 472, 72, 558, 130 }, 0, 3, { color = STEEL, name = "Neck" })
	block(kit, frame, { 444, 42, 586, 76 }, 0, 5, { color = RED, name = "Cap" })
	block(kit, frame, { 122, 312, 164, 950 }, 1.5, 2, { color = YELLOW, name = "Pipe" })
	block(kit, frame, { 850, 246, 942, 966 }, 1, 1.8, { color = STEEL, name = "Ladder" })
	block(kit, frame, { 118, 940, 912, 986 }, 0, BASE_DEPTH, { color = STEEL, name = "Base" })

	local z = DEPTH / 2 + 0.3
	local canvas = panel(kit, frame, FRONT, z)
	local foot = panel(kit, frame, FOOT, BASE_DEPTH / 2 + 0.3)
	local sketch = Paper.image(canvas, SKETCH, 2)
	sketch.ImageRectOffset = Vector2.new(FRONT[1], FRONT[2])
	sketch.ImageRectSize = Vector2.new(FRONT[3] - FRONT[1], FRONT[4] - FRONT[2])

	-- Cette méthode permet de situer un pixel du dessin par rapport au pied du silo.
	local function at(x: number, y: number): Vector3
		return Vector3.new(frame.x(x), frame.y(y), z)
	end
	return kit, Paper.gradient(sketch, "wipe"), at, buildMural(canvas, foot)
end

return table.freeze(SiloModel)
