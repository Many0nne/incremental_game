-- La page de gauche de l'album (le bestiaire, touche N) : où se colle chaque gribouillis. Trois rangées, les plus rares en haut : les néons
-- (plus gros) et les aquarelles, puis les feutres, puis les crayons. Calcul pur, testé hors Roblox, en unités de l'interface.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Characters = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Characters"))

local AlbumLayout = {
	-- Sous chaque autocollant : son nom, puis ses étoiles
	NAME = 33,
	STARS = 28,
	-- Un néon est plus gros que les autres de tant
	RARE = 1.2,
}

-- Rangées, de haut en bas, et part de la hauteur que prend chacune
local ROWS = { { "neon", "aquarelle" }, { "feutre" }, { "crayon" } }
local SHARES = { 1.16, 1, 1 }
-- Largeur qu'une rangée peut porter, en autocollants ordinaires. Au-delà (dix-huit gribouillis), le plus petit ferait 34 px sur Galaxy A06 : les raretés
-- se suivent alors sans s'arrêter en bout de rangée, et il en fait 45
local MOST = 6.6
-- Presque toute la largeur : chaque image a déjà sa marge, qui laisse de l'air entre deux autocollants
local FILL = 0.99

-- Cette méthode permet de lister les gribouillis d'une rangée, dans l'ordre de ses raretés puis du catalogue.
local function members(all: { any }, rarities: { string }): { any }
	local list = {}
	for _, rarity in rarities do
		for _, character in all do
			if character.rarity == rarity then
				table.insert(list, character)
			end
		end
	end
	return list
end

-- Cette méthode permet de connaître la largeur d'une partie d'une rangée, en autocollants ordinaires.
local function weigh(list: { any }, from: number?, to: number?): number
	local weight = 0
	for index = from or 1, to or #list do
		weight += if list[index].rarity == "neon" then AlbumLayout.RARE else 1
	end
	return weight
end

-- Cette méthode permet de répartir les gribouillis en trois rangées : une par rareté tant qu'elles tiennent ; sinon à la suite, coupées là où la plus
-- chargée l'est le moins.
local function split(all: { any }): { { any } }
	local rows, line, widest = {}, {}, 0
	for index, rarities in ROWS do
		rows[index] = members(all, rarities)
		widest = math.max(widest, weigh(rows[index]))
		table.move(rows[index], 1, #rows[index], #line + 1, line)
	end
	if widest <= MOST then
		return rows
	end
	local best, first, second = math.huge, 0, 0
	for one = 1, #line - 2 do
		for two = one + 1, #line - 1 do
			local most = math.max(weigh(line, 1, one), weigh(line, one + 1, two), weigh(line, two + 1))
			if most < best then
				best, first, second = most, one, two
			end
		end
	end
	return {
		table.move(line, 1, first, 1, {}),
		table.move(line, first + 1, second, 1, {}),
		table.move(line, second + 1, #line, 1, {}),
	}
end

-- Cette méthode permet de placer tous les autocollants dans une page de `width` sur `height` unités. Renvoie, par `id`, le centre de
-- l'autocollant (x, y), son côté (`side`), et la rangée (`row`) ; et le côté d'un autocollant ordinaire (`base`).
function AlbumLayout.cells(width: number, height: number, all: { any }?)
	local rows = split(all or Characters.LIST)
	local total = 0
	for _, share in SHARES do
		total += share
	end
	-- Le côté ordinaire : ce que permet la rangée la plus chargée, en largeur puis en hauteur
	local base = math.huge
	for index, list in rows do
		local tall = height * SHARES[index] / total - AlbumLayout.NAME - AlbumLayout.STARS
		local big = if list[1].rarity == "neon" then AlbumLayout.RARE else 1
		base = math.min(base, width * FILL / weigh(list), tall / big)
	end
	local cells, top = {}, 0
	for index, list in rows do
		local tall = height * SHARES[index] / total
		-- L'air qui reste se partage entre les autocollants
		local gap = (width - base * weigh(list)) / #list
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
