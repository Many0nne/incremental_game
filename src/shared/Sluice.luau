-- La vanne du quai, en chiffres : combien de ses cases sont pleines, jusqu'où la couleur monte dans son dessin, et le déroulé de son ouverture.
-- Calculs purs, testés hors Roblox ; SluiceView et SeaView les affichent.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Layout = require(Shared:WaitForChild("Layout"))

local Sluice = {}

-- Repères du dessin (`reperes` de assets/art/manifest.json), en pixels. Les cases se remplissent par le bas, de gauche à droite, comme
-- la couleur qui monte
Sluice.CELLS = {}
for _, y in { 565, 455 } do
	for column = 0, 6 do
		table.insert(Sluice.CELLS, { x = 296 + column * 72, y = y })
	end
end
Sluice.CELL_RADIUS = 29
Sluice.WHEEL = { x = 512, y = 206, radius = 138 }
-- Bas et haut de la partie dessinée
local BOTTOM, TOP = 712, 64

-- La mer d'encre derrière le barrage : sa surface, et là où elle disparaît, sous le fond
Sluice.SEA = { y = 4.6, dry = -12.4, color = Color3.fromRGB(38, 44, 108) }
-- De combien la porte se lève, en studs du dessin à la taille 1 : 12 vrais studs au-dessus de qui passe
Sluice.LIFT = 20.7
-- L'ouverture, vue une seule fois : le volant tourne, la porte se lève, la mer descend. Secondes de chaque temps ; `near` : elle commence quand le
-- joueur est à moins de tant de studs
Sluice.OPENING = { turn = 1, lift = 1.5, sink = 3, near = 60 }

-- Du quai, le volant doit tenir sous les jauges ; de la page, les cases doivent dépasser le mur. Une taille fixe qui fait les deux serait de
-- 20 studs de large : illisible de loin. Elle rapetisse donc à mesure qu'on approche, moins vite que la distance ne diminue : à l'écran,
-- elle ne fait jamais que grandir. `scale` et `y` (pied du dessin) aux deux bouts, et `z` du joueur où ils sont atteints
local QUAY = { scale = 0.58, y = 0.7, z = Layout.RIVER.z + Layout.RIVER.halfWidth }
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

-- Cette méthode permet de connaître le nombre de cases pleines : une par gribouillis différent trouvé, jamais plus qu'il n'y en a.
function Sluice.filled(found: number): number
	return math.clamp(math.floor(found), 0, Balance.sluice.found)
end

-- Cette méthode permet de savoir si la vanne est pleine.
function Sluice.isFull(found: number): boolean
	return Sluice.filled(found) >= Balance.sluice.found
end

-- Cette méthode permet de connaître la part en couleur d'un morceau du dessin, de `top` à `bottom` (pixels), lorsque `count` cases
-- sont pleines (un nombre à virgule pendant que la couleur monte).
function Sluice.wipe(count: number, top: number, bottom: number): number
	local edge = BOTTOM - (BOTTOM - TOP) * count / Balance.sluice.found
	return math.clamp((bottom - edge) / (bottom - top), 0, 1)
end

-- Cette méthode permet de connaître l'angle du volant, en radians : un tour complet pour toutes les cases.
function Sluice.angle(count: number): number
	return -count * math.pi * 2 / Balance.sluice.found
end

-- Cette méthode permet d'adoucir le départ et l'arrivée d'un mouvement, de 0 à 1.
local function ease(t: number): number
	local part = math.clamp(t, 0, 1)
	return part * part * (3 - 2 * part)
end

-- Cette méthode permet de situer l'ouverture `since` secondes après son début : `turn` (tours faits par le volant), `lift` (la porte, de 0 à 1), `sea`
-- (la mer, de 1, pleine, à 0, partie) et `isOver`.
function Sluice.opening(since: number): { turn: number, lift: number, sea: number, isOver: boolean }
	local times = Sluice.OPENING
	return {
		turn = 2 * ease(since / times.turn),
		lift = ease((since - times.turn) / times.lift),
		sea = 1 - ease((since - times.turn - times.lift) / times.sink),
		isOver = since >= times.turn + times.lift + times.sink,
	}
end

-- Cette méthode permet de connaître la hauteur de la mer, de 1 (pleine) à 0 (partie).
function Sluice.seaAt(level: number): number
	return Sluice.SEA.dry + (Sluice.SEA.y - Sluice.SEA.dry) * level
end

return table.freeze(Sluice)
