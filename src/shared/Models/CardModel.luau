-- Une image dressée debout : arbre, réverbère, enseigne, grand repère. Une seule pièce invisible, imprimée d'un côté ; client/CardView la tourne vers
-- la caméra, sauf si elle est `fixed` : elle garde sa façade. De dos, une carte à une face ne cache rien.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Paper = require(Shared:WaitForChild("Paper"))

export type Row = {
	-- Image de assets/art, ou plusieurs de même cadrage, de la plus basse à la plus haute ; celles en « _teinte » prennent `tint`
	image: string | { string },
	tint: Color3?,
	-- Milieu de son pied, façade (+Z) comprise
	at: CFrame,
	-- Largeur de l'image, en studs ; sa hauteur suit
	width: number,
	fixed: boolean?,
	-- Imprimée aussi au dos : elle se voit des deux côtés
	both: boolean?,
	-- L'image ne touche pas le sol : `at` est alors son milieu
	hangs: boolean?,
}

local CardModel = {
	-- Étiquette des cartes que le client tourne, et l'attribut qui garde leur façade, en degrés
	TAG = "Card",
	TURN = "Turn",
}

-- Cette méthode permet d'imprimer une image sur toute une face d'une pièce ; `color` la teinte.
function CardModel.print(part: BasePart, face: Enum.NormalId, image: string, color: Color3?, order: number?): Decal
	local decal = Instance.new("Decal")
	decal.Name = image
	decal.Face = face
	decal.Texture = Art.id(image)
	decal.Color3 = color or Color3.new(1, 1, 1)
	decal.ZIndex = order or 1
	decal.Parent = part
	return decal
end

-- Cette méthode permet de connaître la hauteur d'une image dressée sur `width` studs, et celle de son milieu quand son dessin touche le sol.
function CardModel.measure(image: string, width: number): (number, number)
	local pixels, box = Art.size(image), Art.box(image)
	local height = width * pixels.Y / pixels.X
	return height, height * (box.y + box.height - 0.5)
end

-- Cette méthode permet de fabriquer une carte ; à son auteur de la ranger dans un modèle.
function CardModel.build(row: Row): Part
	local images = if type(row.image) == "table" then row.image else { row.image }
	local height, lift = CardModel.measure(images[1], row.width)
	local part = Paper.part("Card", Vector3.new(row.width, height, 0.05))
	part.CFrame = if row.hangs then row.at else row.at * CFrame.new(0, lift, 0)
	for order, image in images do
		local color = if string.find(image, "_teinte", 1, true) then row.tint else nil
		CardModel.print(part, Enum.NormalId.Back, image, color, order)
		if row.both then
			CardModel.print(part, Enum.NormalId.Front, image, color, order)
		end
	end
	if not row.fixed then
		local out = row.at.LookVector
		part:SetAttribute(CardModel.TURN, math.deg(math.atan2(-out.X, -out.Z)))
		CollectionService:AddTag(part, CardModel.TAG)
	end
	return part
end

return table.freeze(CardModel)
