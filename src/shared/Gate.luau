-- La porte d'une zone : où se dresse son arche, à quelle taille, et son passage. Partagé par le décor (server/World/Build), qui bâtit l'arche, et
-- par le client (ZoneView), qui y pose la vitre et le chiffre. Calcul pur : la règle d'ouverture est dans shared/Zones.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Layout = require(Shared:WaitForChild("Layout"))

local Gate = {}

-- Largeur de l'image à la taille 1 (studs) ; repères de l'image, en pixels (manifest.json, `reperes`)
local WIDTH = 20.2
local PASSAGE = { left = 232, right = 709, top = 310 }
local DIGIT = { x = 470, y = 636, height = 390, step = 0.84 }
-- L'arche se dresse à tant de studs du bord, dedans : son pied ne dépasse pas de la terrasse
local INSIDE = 1.5

Gate.FRAME = "porte/arche_fixe"

-- Cette méthode permet de décrire la porte d'une zone : `at` le milieu de son pied, façade (+Z) vers qui arrive ; `width` la largeur de
-- l'image ; `half` et `tall` : demi-largeur et hauteur du passage. Une rampe plus large donne une arche plus grande, mais pas autant.
function Gate.describe(id: string)
	local spot = (Layout.ZONES :: any)[id].gate
	local scale = 0.5 + spot.width * 0.05
	local width = WIDTH * scale
	local pixels, box = Art.size(Gate.FRAME), Art.box(Gate.FRAME)
	local stud = width / pixels.X
	local foot = (box.y + box.height) * pixels.Y
	return {
		at = CFrame.new(spot.x, Layout.floorAt(spot.x, spot.z), spot.z)
			* CFrame.Angles(0, math.rad(spot.turn), 0)
			* CFrame.new(0, 0, -INSIDE),
		width = width,
		stud = stud,
		half = (PASSAGE.right - PASSAGE.left) / 2 * stud,
		tall = (foot - PASSAGE.top) * stud,
	}
end

-- Cette méthode permet de placer les chiffres d'un nombre sur la vitre : { image, x, y, width, height } de chacun, depuis le pied de l'arche.
function Gate.digits(gate, number: number)
	local pixels, box = Art.size(Gate.FRAME), Art.box(Gate.FRAME)
	local foot = (box.y + box.height) * pixels.Y
	local height = DIGIT.height * gate.stud
	local size = Art.size("porte/chiffre_0")
	local width = height * size.X / size.Y
	local text = tostring(number)
	local list = {}
	for index = 1, #text do
		table.insert(list, {
			image = "porte/chiffre_" .. string.sub(text, index, index),
			x = (DIGIT.x - pixels.X / 2) * gate.stud + (index - (#text + 1) / 2) * width * DIGIT.step,
			y = (foot - DIGIT.y) * gate.stud,
			width = width,
			height = height,
		})
	end
	return list
end

-- Cette méthode permet de savoir si un point est en train de passer sous l'arche, à `reach` studs près de la vitre.
function Gate.isCrossing(gate, at: Vector3, reach: number): boolean
	local seen = gate.at:PointToObjectSpace(at)
	return math.abs(seen.Z) <= reach and math.abs(seen.X) <= gate.half + 1 and seen.Y > -4 and seen.Y < gate.tall + 6
end

return table.freeze(Gate)
