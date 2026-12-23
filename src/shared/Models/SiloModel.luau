-- Le silo de Mamie Bombe : des volumes calés sur les pixels du dessin, et le dessin collé sur leurs façades, comme les grands décors
-- (PlaceModel). La fresque partage la toile de la façade : deux toiles superposées se trieraient au hasard de la caméra.
-- Pied au sol à l'origine, façade vers +Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local PlaceModel = require(Shared:WaitForChild("Models"):WaitForChild("PlaceModel"))

local IMAGE, SKETCH = "decor/silo_rempli", "decor/fresque_trait"
local RED, YELLOW = Color3.fromRGB(255, 51, 85), Color3.fromRGB(255, 212, 13)
local STEEL, STEEL_LIGHT = Color3.fromRGB(145, 152, 176), Color3.fromRGB(196, 202, 218)
-- Profondeur du corps et de son socle, en studs
local DEPTH, BASE_DEPTH = 9, 11
-- Façades { gauche, haut, droite, bas }, en pixels du dessin
local FRONT, FOOT = { 100, 30, 960, 930 }, { 100, 930, 960, 1000 }

local SiloModel = {}

-- Cette méthode permet de construire le silo, `width` studs de large ; renvoie le modèle, le dégradé qui dévoile l'esquisse (Paper.wipe) et
-- une fonction qui situe un pixel du dessin sur la façade.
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
	panel(kit, frame, FOOT, BASE_DEPTH / 2 + 0.3)
	local sketch = Paper.image(canvas, SKETCH, 2)
	sketch.ImageRectOffset = Vector2.new(FRONT[1], FRONT[2])
	sketch.ImageRectSize = Vector2.new(FRONT[3] - FRONT[1], FRONT[4] - FRONT[2])

	-- Cette méthode permet de situer un pixel du dessin par rapport au pied du silo.
	local function at(x: number, y: number): Vector3
		return Vector3.new(frame.x(x), frame.y(y), z)
	end
	return kit, Paper.gradient(sketch, "wipe"), at
end

return table.freeze(SiloModel)
