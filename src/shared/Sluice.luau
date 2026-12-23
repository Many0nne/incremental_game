-- La vanne du quai, en chiffres : combien de ses cases sont pleines, et jusqu'où la couleur monte dans son dessin. Calculs purs,
-- testés hors Roblox ; SluiceView les affiche.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Layout = require(Shared:WaitForChild("Layout"))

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

-- Du quai, le volant doit tenir sous les jauges ; de la page, les cases doivent dépasser le mur. Une taille fixe qui fait les deux serait de
-- 20 studs de large : illisible de loin. Elle rapetisse donc à mesure qu'on approche, moins vite que la distance ne diminue : à l'écran,
-- elle ne fait jamais que grandir. `scale` et `y` (pied du dessin) aux deux bouts, et `z` du joueur où ils sont atteints
local QUAY = { scale = 0.55, y = 0.9, z = Layout.RIVER.z + Layout.RIVER.halfWidth }
local PAGE = { scale = 1, y = Layout.SLUICE.y - 1.2, z = 6 }
-- La caméra suit le joueur à cette distance, au sol
local BEHIND = 24.5
local POWER = math.log(PAGE.scale / QUAY.scale)
	/ math.log((PAGE.z + BEHIND - Layout.SLUICE.z) / (QUAY.z + BEHIND - Layout.SLUICE.z))

-- Cette méthode permet de connaître la taille de la vanne (1 : celle qu'on voit de la page) et la hauteur de son pied lorsque le joueur est
-- à la profondeur `z`.
function Sluice.pose(z: number): (number, number)
	local far = z + BEHIND - Layout.SLUICE.z
	local near = QUAY.z + BEHIND - Layout.SLUICE.z
	local scale = math.clamp(QUAY.scale * (math.max(far, near) / near) ^ POWER, QUAY.scale, PAGE.scale)
	local t = (scale - QUAY.scale) / (PAGE.scale - QUAY.scale)
	return scale, QUAY.y + (PAGE.y - QUAY.y) * t
end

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
