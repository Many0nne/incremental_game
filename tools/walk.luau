-- Où l'on marche dans le monde, dessiné en caractères : `lune run tools/walk.luau [zone]`. « . » on y va et on en revient, « ! » on y reste coincé,
-- « # » plein, « o » fermé (jamais atteint). Le contrôle lui-même est dans tests/specs/World.spec.luau.
-- `lune run tools/walk.luau retour` : le plus court chemin à pied de chaque page à l'atelier le plus lointain, en studs et en secondes selon les chaussures.
local process = require("@lune/process")

local Built = require("../tests/lib/Built")
local Walk = require("../tests/lib/Walk")

local loader, folder = Built.world()
local Layout = loader:require("src/shared/Layout")
local Fields = loader:require("src/shared/Fields")
local solids = Built.solids(folder)
if process.args[1] == "retour" then
	local Upgrades = loader:require("src/shared/Upgrades")
	local whole = Walk.survey(solids, Layout.EDGE, Zones.walls(), Layout.groundAt)
	for _, field in Fields.LIST do
		local far = 0
		for _, shop in Layout.WORKSHOPS do
			far = math.max(far, Walk.length(whole, field.x, field.z, shop.x, shop.z - shop.radius))
		end
		local line = string.format("%-10s %4.0f studs", field.id, far)
		for tier = 0, 3 do
			line ..= string.format(" | %4.1f s à %.1f", far / Upgrades.walkSpeed(tier), Upgrades.walkSpeed(tier))
		end
		print(line)
	end
	process.exit(0)
end
local area = if process.args[1] then Layout.ZONES[process.args[1]] else Layout.EDGE
local map = Walk.survey(solids, area, Zones.walls(), Layout.groundAt)
local start = if process.args[1] and process.args[1] ~= "downtown"
	then Layout.ZONES[process.args[1]].gate
	else { x = 15, z = 92 }
local home = Walk.cellAt(map, start.x, start.z - (if start.turn then 4 else 0))
local there = Walk.flood(map, { home }, false, {})
local back = Walk.flood(map, { home }, true, {})
for row = 0, map.deep - 1 do
	local line = {}
	for column = 0, map.wide - 1 do
		local cell = row * map.wide + column
		table.insert(
			line,
			if not map.cells[cell]
				then "#"
				elseif there[cell] and back[cell] then "."
				elseif there[cell] then "!"
				else "o"
		)
	end
	print(table.concat(line))
end
