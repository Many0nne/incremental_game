-- La page de gauche de l'album (le bestiaire, touche N) : où se colle chaque gribouillis. Trois rangées, les plus rares en haut : les néons
-- (plus gros) et les aquarelles, puis les feutres, puis les crayons. Calcul pur, testé hors Roblox, en unités de l'interface.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Characters = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Characters"))

local AlbumLayout = {
	-- Sous chaque autocollant : son nom, puis ses étoiles
	NAME = 30,
	STARS = 24,
	-- Un néon est plus gros que les autres de tant
	RARE = 1.25,
}

-- Rangées, de haut en bas, et part de la hauteur que prend chacune
local ROWS = { { "neon", "aquarelle" }, { "feutre" }, { "crayon" } }
local SHARES = { 1.16, 1, 1 }
-- Un autocollant ne remplit pas toute sa case : il reste de l'air autour
local FILL = 0.94

-- Cette méthode permet de lister les gribouillis d'une rangée, dans l'ordre de ses raretés puis du catalogue.
local function members(rarities: { string }): { any }
	local list = {}
	for _, rarity in rarities do
		for _, character in Characters.LIST do
			if character.rarity == rarity then
				table.insert(list, character)
			end
		end
	end
	return list
end

-- Cette méthode permet de placer les quatorze autocollants dans une page de `width` sur `height` unités. Renvoie, par `id`, le centre de
-- l'autocollant (x, y), son côté (`side`), et la rangée (`row`) ; et le côté d'un autocollant ordinaire (`base`).
function AlbumLayout.cells(width: number, height: number)
	local total = 0
	for _, share in SHARES do
		total += share
	end
	-- Le côté ordinaire : ce que permet la rangée la plus chargée, en largeur puis en hauteur
	local base = math.huge
	for index, rarities in ROWS do
		local weight = 0
		for _, character in members(rarities) do
			weight += if character.rarity == "neon" then AlbumLayout.RARE else 1
		end
		local tall = height * SHARES[index] / total - AlbumLayout.NAME - AlbumLayout.STARS
		local big = if rarities[1] == "neon" then AlbumLayout.RARE else 1
		base = math.min(base, width * FILL / weight, tall / big)
	end
	local cells, top = {}, 0
	for index, rarities in ROWS do
		local list = members(rarities)
		local tall = height * SHARES[index] / total
		local wide = 0
		for _, character in list do
			wide += base * (if character.rarity == "neon" then AlbumLayout.RARE else 1)
		end
		-- L'air qui reste se partage entre les autocollants
		local gap = (width - wide) / #list
		local x = gap / 2
		for _, character in list do
			local side = base * (if character.rarity == "neon" then AlbumLayout.RARE else 1)
			cells[character.id] = {
				x = x + side / 2,
				-- Posés sur le bas de leur rangée, au-dessus de leur nom
				y = top + tall - AlbumLayout.NAME - AlbumLayout.STARS - side / 2,
				side = side,
				row = index,
				tall = tall,
				top = top,
			}
			x += side + gap
		end
		top += tall
	end
	return cells, base
end

return table.freeze(AlbumLayout)
