-- La vanne du quai, en chiffres : combien de ses cases sont pleines, et jusqu'où la couleur monte dans son dessin. Calculs purs,
-- testés hors Roblox ; SluiceView les affiche.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))

local Sluice = {}

-- Repères du dessin (`reperes` de assets/art/manifest.json), en pixels. Les cases se remplissent par le bas, de gauche à droite, comme
-- la couleur qui monte
Sluice.CELLS = {}
for _, y in { 565, 455 } do
	for column = 0, 5 do
		table.insert(Sluice.CELLS, { x = 312 + column * 80, y = y })
	end
end
Sluice.CELL_RADIUS = 31
Sluice.WHEEL = { x = 512, y = 206, radius = 138 }
-- Bas et haut de la partie dessinée
local BOTTOM, TOP = 712, 64

-- Cette méthode permet de connaître le nombre de cases pleines : une par page tournée, jamais plus qu'il n'y en a.
function Sluice.filled(pages: number): number
	return math.clamp(math.floor(pages), 0, Balance.sluice.pages)
end

-- Cette méthode permet de savoir si la vanne est pleine.
function Sluice.isFull(pages: number): boolean
	return Sluice.filled(pages) >= Balance.sluice.pages
end

-- Cette méthode permet de connaître la part en couleur d'un morceau du dessin, de `top` à `bottom` (pixels), lorsque `count` cases
-- sont pleines (un nombre à virgule pendant que la couleur monte).
function Sluice.wipe(count: number, top: number, bottom: number): number
	local edge = BOTTOM - (BOTTOM - TOP) * count / Balance.sluice.pages
	return math.clamp((bottom - edge) / (bottom - top), 0, 1)
end

-- Cette méthode permet de connaître l'angle du volant, en radians : un douzième de tour par case.
function Sluice.angle(count: number): number
	return -count * math.pi * 2 / Balance.sluice.pages
end

return table.freeze(Sluice)
