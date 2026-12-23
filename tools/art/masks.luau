-- Relève où chaque dessin à peindre est vraiment dessiné, pour que sa couleur suive son avancement (voir Coverage.luau).
-- Depuis la racine, après `node tools/art/import.mjs build` : `lune run tools/art/masks.luau`, puis check.sh --fix.
local fs = require("@lune/fs")

local Loader = require("../../tests/lib/Loader")
local Png = require("./png")

local GRID = 24

local loader = Loader.new()
local ArtIds = loader:require("src/shared/ArtIds")
local Drawings = loader:require("src/shared/Drawings")

local names = {}
for _, kind in Drawings.KINDS do
	table.insert(names, kind.fill)
end
for _, big in Drawings.BIG_ART do
	table.insert(names, big.fill)
	for _, zone in big.zones do
		table.insert(names, zone.image)
	end
end
table.sort(names)

local lines = {
	"-- Généré par `lune run tools/art/masks.luau` : ne pas modifier à la main.",
	`-- Part dessinée de chaque case ({GRID} x {GRID}) de la boîte d'une image, de 0 (vide) à f (pleine), ligne par ligne.`,
	"return {",
}
for _, name in names do
	local alpha, width = Png.alpha(`assets/art/png/{name}.png`)
	local box = ArtIds[name].box
	local cells = {}
	for row = 0, GRID - 1 do
		for column = 0, GRID - 1 do
			local x1, x2 = box[1] + column * box[3] // GRID, box[1] + (column + 1) * box[3] // GRID - 1
			local y1, y2 = box[2] + row * box[4] // GRID, box[2] + (row + 1) * box[4] // GRID - 1
			local drawn, total = 0, 0
			for y = y1, y2 do
				for x = x1, x2 do
					total += 1
					drawn += if buffer.readu8(alpha, y * width + x) >= 128 then 1 else 0
				end
			end
			table.insert(cells, string.format("%x", math.round(drawn / total * 15)))
		end
	end
	table.insert(lines, `\t["{name}"] = \{ box = \{ {table.concat(box, ", ")} }, cells = "{table.concat(cells)}" },`)
end
table.insert(lines, "}\n")
fs.writeFile("src/shared/ArtMasks.luau", table.concat(lines, "\n"))
print(`{#names} images relevées`)
