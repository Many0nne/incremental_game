-- Surface peinte d'un dessin : la taille de ses taches se déduit de l'endroit où il est vraiment dessiné (ArtMasks), pour
-- que la couleur visible suive l'avancement. Une taille choisie d'avance ne le peut pas : les dessins ne remplissent pas
-- leur carré, et des taches qui n'en couvrent pas les coins cachent déjà tout le trait. Calcul pur, testé hors Roblox.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArtMasks = require(Shared:WaitForChild("ArtMasks"))
local ArtIds = require(Shared:WaitForChild("ArtIds"))

-- Longueurs en parts de la largeur de l'image. Chaque tache naît quand les précédentes ont grandi d'autant
local STARTS = { 0, 0.14, 0.24 }
-- Un dégradé de taille 1 dessine une tache dont le bord net est à cette part de la demi-largeur (voir Paper, BLOT)
local EDGE = 0.955
-- Finesse du relevé : pas de croissance des taches, puis nombre de parts retenues
local BINS, BIN, SHARES = 180, 0.01, 40

local Coverage = {}

-- Cette méthode permet de savoir quelle part du dessin doit être en couleur pour un avancement de 0 à 1 : elle le suit,
-- mais garde toujours au moins un huitième au crayon tant qu'il reste une couche. Le premier coup se voit toujours.
function Coverage.visible(level: number): number
	if level <= 0 then
		return 0
	end
	return if level >= 1 then 1 else 0.06 + 0.8 * level
end

-- Cette méthode permet de placer les taches d'un petit dessin, la première du côté du joueur (`angle`, en radians dans le
-- repère de l'image). Les autres la flanquent : ce qui reste au crayon forme une seule part nette, du côté opposé.
function Coverage.aim(angle: number, random: () -> number): { { x: number, y: number } }
	local blots = {}
	for index, turn in { 0, 1, -1 } do
		local own = angle + turn * (0.9 + 0.6 * random())
		local away = if index == 1 then 0.26 else 0.3
		blots[index] = { x = math.cos(own) * away, y = math.sin(own) * away }
	end
	return blots
end

-- Cette méthode permet de placer la tache d'une zone du grand dessin, elle aussi décalée vers le joueur ; `center`,
-- `width` et `depth` : sa boîte, en parts de l'image.
function Coverage.aimZone(
	center: { x: number, y: number },
	width: number,
	depth: number,
	angle: number
): { x: number, y: number }
	return { x = center.x + math.cos(angle) * width * 0.3, y = center.y + math.sin(angle) * depth * 0.3 }
end

-- Cette méthode permet de relever la croissance des taches qui couvre chaque part du dessin lorsqu'elles viennent d'être
-- placées ; `blots` : leurs centres { x, y }, en parts de l'image depuis son milieu.
function Coverage.plan(name: string, blots: { { x: number, y: number } }): { number }
	local mask, image = ArtMasks[name], ArtIds[name]
	local grid = math.round(math.sqrt(#mask.cells))
	local box, stretch = mask.box, image.height / image.width
	local bins, total = table.create(BINS, 0), 0
	for cell = 1, #mask.cells do
		local weight = tonumber(string.sub(mask.cells, cell, cell), 16) :: number
		if weight > 0 then
			local column, row = (cell - 1) % grid, (cell - 1) // grid
			local x = (box[1] + (column + 0.5) * box[3] / grid) / image.width - 0.5
			local y = ((box[2] + (row + 0.5) * box[4] / grid) / image.height - 0.5) * stretch
			-- La case est peinte par la première tache qui l'atteint
			local reached = math.huge
			for index, blot in blots do
				reached = math.min(reached, math.sqrt((x - blot.x) ^ 2 + (y - blot.y * stretch) ^ 2) + STARTS[index])
			end
			local bin = math.min(reached // BIN + 1, BINS)
			bins[bin] += weight
			total += weight
		end
	end
	local plan, share, painted = table.create(SHARES, 0), 1, 0
	for bin, weight in bins do
		while share <= SHARES and weight > 0 and painted + weight >= total * share / SHARES - 1e-6 do
			plan[share] = (bin - 1 + (total * share / SHARES - painted) / weight) * BIN
			share += 1
		end
		painted += weight
	end
	return plan
end

-- Cette méthode permet de connaître la part d'une image qui est vraiment dessinée (0 à 1) lorsqu'il faut savoir ce qu'elle
-- cache à l'écran ; 1 si elle n'a pas été relevée.
function Coverage.solid(name: string): number
	local mask, image = ArtMasks[name], ArtIds[name]
	if not mask then
		return 1
	end
	local sum = 0
	for cell = 1, #mask.cells do
		sum += tonumber(string.sub(mask.cells, cell, cell), 16) :: number
	end
	return sum / (15 * #mask.cells) * mask.box[3] * mask.box[4] / (image.width * image.height)
end

-- Cette méthode permet de connaître la taille du dégradé de la tache `index` lorsque la part `share` du dessin doit être
-- en couleur ; 0 ou moins : elle n'est pas encore née.
function Coverage.scale(plan: { number }, index: number, share: number): number
	local at = math.clamp(share, 0, 1) * SHARES
	local low = math.floor(at)
	local from = if low == 0 then 0 else plan[low]
	local grown = if low >= SHARES then from else from + (plan[low + 1] - from) * (at - low)
	return (grown - STARTS[index]) * 2 / EDGE
end

return table.freeze(Coverage)
