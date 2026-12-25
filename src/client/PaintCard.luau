-- Une image dressée qui prend sa couleur de bas en haut (bâtiments de la cité du ciel) : la version en couleur en bas, celle au trait au-dessus, bord à bord.
-- Elles ne se recouvrent jamais : Roblox trie les images transparentes selon le milieu de leur pièce, et le trait passerait devant la couleur.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local CardModel = require(Shared:WaitForChild("Models"):WaitForChild("CardModel"))
local Paper = require(Shared:WaitForChild("Paper"))

local PaintCard = {}

-- Cette méthode permet de fabriquer une carte au trait ; `image` : son nom sans « _trait » ni « _rempli », `width` : sa largeur en studs. `deep` : de combien
-- le milieu de ses pièces recule derrière l'image, pour que ce qui est posé devant elle passe toujours devant.
function PaintCard.new(parent: Instance, image: string, width: number, deep: number?)
	local line, fill = image .. "_trait", image .. "_rempli"
	local pixels, box = Art.size(line), Art.box(line)
	local height = width * pixels.Y / pixels.X
	local card = {
		parent = parent,
		width = width,
		height = height,
		-- Studs par pixel, et le milieu de l'image en pixels
		unit = width / pixels.X,
		pixels = pixels,
		deep = deep or 0.05,
		-- La marge sous le dessin, et la hauteur du dessin, en parts de l'image : la couleur ne monte que là où il y a quelque chose
		low = 1 - box.y - box.height,
		tall = box.height,
		shown = -1,
		frame = nil :: CFrame?,
		halves = {},
	}
	for index, name in { fill, line } do
		local part = Paper.part("PaintCard", Vector3.new(width, height, card.deep))
		card.halves[index] =
			{ part = part, name = name, print = CardModel.print(part, Enum.NormalId.Back, name), up = 0, tall = 0 }
	end
	return card
end

-- Cette méthode permet de situer un pixel de l'image, `ahead` studs devant elle, par rapport à son milieu.
function PaintCard.spot(card, x: number, y: number, ahead: number): CFrame
	return CFrame.new((x - card.pixels.X / 2) * card.unit, (card.pixels.Y / 2 - y) * card.unit, ahead)
end

-- Cette méthode permet de poser la carte, son milieu en `frame`, sa face vers +Z, et sa couleur à la part `shown`, de 0 à 1 ; rien n'a changé, elle ne
-- touche à rien.
function PaintCard.set(card, frame: CFrame, shown: number)
	local hasPaint = math.abs(shown - card.shown) > 0.002 or shown ~= card.shown and (shown <= 0 or shown >= 1)
	if hasPaint then
		card.shown = shown
		local cut = if shown <= 0 then 0 elseif shown >= 1 then 1 else card.low + shown * card.tall
		for index, half in card.halves do
			local part = if index == 1 then cut else 1 - cut
			half.tall = card.height * part
			half.up = if index == 1 then (half.tall - card.height) / 2 else (card.height - half.tall) / 2
			if half.tall > 0.02 then
				local top = if index == 1 then 1 - cut else 0
				half.part.Size = Vector3.new(card.width, half.tall, card.deep)
				Paper.crop(half.print, half.name, { 0, top * card.pixels.Y, card.pixels.X, part * card.pixels.Y })
				half.part.Parent = card.parent
			else
				half.part.Parent = nil
			end
		end
	end
	if hasPaint or card.frame ~= frame then
		card.frame = frame
		for _, half in card.halves do
			half.part.CFrame = frame * CFrame.new(0, half.up, -card.deep / 2)
		end
	end
end

return table.freeze(PaintCard)
