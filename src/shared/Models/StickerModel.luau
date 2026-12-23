-- Un gribouillis en autocollant : une pièce plate et ses deux images (repos, peinture). La face avant (-Z) regarde la caméra.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Characters = require(Shared:WaitForChild("Characters"))
local Paper = require(Shared:WaitForChild("Paper"))

local StickerModel = {}

-- Cette méthode permet de construire l'autocollant d'un gribouillis (`id` de Characters) ; `twoSided` : visible aussi de dos
-- (présentoir).
function StickerModel.build(id: string, twoSided: boolean)
	local style = Characters.BY_ID[id]
	local pixels = Art.size(style.rest)
	local size = Vector2.new(style.height * pixels.X / pixels.Y, style.height)
	local part = Paper.part("Sticker", Vector3.new(size.X, size.Y, 0.05))
	local sticker = { part = part, size = size, style = style, faces = {} }
	local sides = { Enum.NormalId.Front }
	if twoSided then
		table.insert(sides, Enum.NormalId.Back)
	end
	for _, face in sides do
		local canvas = Paper.canvas(part, face, size.X, size.Y)
		canvas.CanvasSize *= 2
		local rest, paint = Paper.image(canvas, style.rest, 1), Paper.image(canvas, style.paint, 1)
		paint.Visible = false
		table.insert(sticker.faces, { rest = rest, paint = paint })
	end
	return sticker
end

-- Cette méthode permet de changer la pose et le sens d'un autocollant, seulement s'ils ont changé.
function StickerModel.show(sticker, painting: boolean, flipped: boolean)
	if sticker.painting ~= painting then
		sticker.painting = painting
		for _, face in sticker.faces do
			face.rest.Visible = not painting
			face.paint.Visible = painting
		end
	end
	if sticker.flipped ~= flipped then
		sticker.flipped = flipped
		for _, face in sticker.faces do
			Paper.mirror(face.rest, sticker.style.rest, flipped)
			Paper.mirror(face.paint, sticker.style.paint, flipped)
		end
	end
end

return table.freeze(StickerModel)
