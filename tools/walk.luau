-- Où l'on marche dans le monde, dessiné en caractères : `lune run tools/walk.luau [zone]`. « . » on y va et on en revient, « ! » on y reste coincé,
-- « # » plein, « o » fermé (jamais atteint). Le contrôle lui-même est dans tests/specs/World.spec.luau.
local process = require("@lune/process")

local Built = require("../tests/lib/Built")
local Walk = require("../tests/lib/Walk")

local loader, folder = Built.world()
local Layout = loader:require("src/shared/Layout")
loader:require("src/shared/Fields")
local solids = Built.solids(folder)
local area = if process.args[1] then Layout.ZONES[process.args[1]] else Layout.EDGE
local map = Walk.survey(solids, area, Layout.WALLS, Layout.groundAt)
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
