-- Schéma du monde vu de dessus, dessiné d'après Layout, Fields et Zones, et rien d'autre : `lune run tools/carte.luau` depuis la racine
-- réécrit docs/design/carte.svg. À relancer après tout changement de coordonnée : ce qu'on y voit est ce que le jeu lira.
local fs = require("@lune/fs")

local Loader = require("../tests/lib/Loader")

local loader = Loader.new()
local Layout = loader:require("src/shared/Layout")
local Fields = loader:require("src/shared/Fields")
local Zones = loader:require("src/shared/Zones")

local OUT = "docs/design/carte.svg"
-- Pixels par stud, et marge autour du monde
local SCALE, MARGIN = 2, 24
local EDGE = Layout.EDGE
local WIDTH = (EDGE.maxX - EDGE.minX + MARGIN * 2) * SCALE
local HEIGHT = (EDGE.maxZ - EDGE.minZ + MARGIN * 2) * SCALE

local TINTS = { downtown = "#f1ead8", docks = "#cfe3ee", fair = "#e0d2f2", hill = "#d6ebc4", deep = "#b9b3e6" }
local lines = {}

-- Cette méthode permet de situer un point du monde sur le dessin : le nord (-z) est en haut.
local function px(x: number, z: number): (number, number)
	return (x - EDGE.minX + MARGIN) * SCALE, (z - EDGE.minZ + MARGIN) * SCALE
end

-- Cette méthode permet d'ajouter une forme au dessin.
local function put(text: string)
	table.insert(lines, text)
end

-- Cette méthode permet de dessiner un rectangle du monde, donné par ses bords.
local function rect(minX: number, maxX: number, minZ: number, maxZ: number, style: string)
	local x, y = px(minX, minZ)
	put(`<rect x="{x}" y="{y}" width="{(maxX - minX) * SCALE}" height="{(maxZ - minZ) * SCALE}" {style}/>`)
end

-- Cette méthode permet de dessiner un disque du monde.
local function disc(x: number, z: number, radius: number, style: string)
	local cx, cy = px(x, z)
	put(`<circle cx="{cx}" cy="{cy}" r="{radius * SCALE}" {style}/>`)
end

-- Cette méthode permet d'écrire un nom au milieu d'un lieu.
local function label(x: number, z: number, text: string, size: number?, color: string?)
	local cx, cy = px(x, z)
	put(
		`<text x="{cx}" y="{cy}" font-size="{size or 13}" fill="{color or "#26203a"}" text-anchor="middle" dominant-baseline="middle">{text}</text>`
	)
end

-- Cette méthode permet de tracer un trajet, en pointillés.
local function link(x1: number, z1: number, x2: number, z2: number, color: string)
	local ax, ay = px(x1, z1)
	local bx, by = px(x2, z2)
	put(`<line x1="{ax}" y1="{ay}" x2="{bx}" y2="{by}" stroke="{color}" stroke-width="2" stroke-dasharray="6 5"/>`)
end

put(
	`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {WIDTH} {HEIGHT}" width="{WIDTH}" height="{HEIGHT}" font-family="Arial, sans-serif">`
)
put(`<rect width="{WIDTH}" height="{HEIGHT}" fill="#ffffff"/>`)

-- Zones, terrains réservés, eau
for _, zone in Zones.LIST do
	local area = Layout.ZONES[zone.id]
	rect(area.minX, area.maxX, area.minZ, area.maxZ, `fill="{TINTS[zone.id]}" stroke="#8a84a0" stroke-width="2"`)
end
for _, block in Layout.BLOCKS do
	rect(
		block.minX,
		block.maxX,
		block.minZ,
		block.maxZ,
		`fill="#ffffff" fill-opacity="0.55" stroke="#b9b4c8" stroke-dasharray="4 4"`
	)
end
local town, river, quay, jetty = Layout.ZONES.downtown, Layout.RIVER, Layout.QUAY, Layout.JETTY
rect(town.minX, town.maxX, river.z - river.halfWidth, river.z + river.halfWidth, `fill="#7fbdf2"`)
rect(quay.minX, quay.maxX, Layout.ZONES.docks.minZ, quay.north, `fill="#7fbdf2"`)
rect(jetty.x - jetty.halfWidth, jetty.x + jetty.halfWidth, jetty.north, quay.north, `fill="#d9b27c"`)
local bridge = Layout.BRIDGE
rect(
	bridge.x - bridge.halfWidth,
	bridge.x + bridge.halfWidth,
	bridge.z - bridge.reach,
	bridge.z + bridge.reach,
	`fill="#d9b27c" stroke="#26203a"`
)

-- Terrasses qui ne sont pas toute une zone : conteneurs, nid, rampes, avec leur hauteur
for at = #Layout.TERRACES, 1, -1 do
	local ground = Layout.TERRACES[at]
	if ground.id ~= ground.zone then
		local isRamp = ground.climbX or ground.climbZ
		rect(
			ground.x - ground.halfX,
			ground.x + ground.halfX,
			ground.z - ground.halfZ,
			ground.z + ground.halfZ,
			`fill="{if isRamp then "#ffe08a" else "#c4b79a"}" stroke="#26203a"`
		)
	end
end

-- Pages : la feuille, le grand dessin, le nom, la taille et la hauteur
for _, field in Fields.LIST do
	rect(
		field.x - field.halfX,
		field.x + field.halfX,
		field.z - field.halfZ,
		field.z + field.halfZ,
		`fill="#fff6d6" stroke="#26203a" stroke-width="2.5"`
	)
	if field.big then
		local x, z = field.x + field.big.x, field.z + field.big.z
		rect(x - 31, x + 31, z - 15.5, z + 15.5, `fill="none" stroke="#e0576a" stroke-dasharray="5 4"`)
	end
	label(field.x, field.z - 4, field.id, 17)
	label(field.x, field.z + 5, `{field.halfX * 2} × {field.halfZ * 2}, y {field.y}`, 11, "#6b6580")
end

-- Ateliers, boutiques, distributeur, cuve du bus
for index, shop in Layout.WORKSHOPS do
	disc(shop.x, shop.z, shop.radius, `fill="#96d8ff" stroke="#26203a"`)
	rect(shop.x - 12, shop.x + 12, shop.door, shop.door + 10, `fill="#ffffff" stroke="#26203a"`)
	label(shop.x, shop.z, tostring(index), 14)
	disc(shop.x, shop.spawn, 1.5, `fill="#26203a"`)
end
disc(Layout.SPARE.x, Layout.SPARE.z, Layout.SPARE.radius, `fill="none" stroke="#3a8fd0" stroke-dasharray="4 3"`)
label(Layout.SPARE.x, Layout.SPARE.z, "secours", 10, "#3a8fd0")
for id, shop in Layout.SHOPS do
	disc(
		shop.counter.x,
		shop.counter.z,
		shop.counter.radius,
		`fill="#ffb454" fill-opacity="0.25" stroke="#c77a12" stroke-dasharray="4 3"`
	)
	disc(shop.x, shop.z, 9, `fill="#ffb454" stroke="#26203a"`)
	label(shop.x, shop.z, id, 12)
end
disc(Layout.BUS_POUR.x, Layout.BUS_POUR.z, Layout.BUS_POUR.radius, `fill="#96d8ff" stroke="#26203a"`)

-- Repères, décor à colorier (raccourcis et sauts tracés), personnages, lance-pierres
for _, mark in Layout.LANDMARKS do
	disc(mark.x, mark.z, mark.radius, `fill="#ffffff" stroke="#26203a" stroke-width="3"`)
	label(mark.x, mark.z, mark.id, 13)
end
for _, spot in Layout.SCENERY do
	if spot.flat then
		link(spot.x, spot.z, spot.top.x, spot.top.z, "#1f9d63")
	elseif spot.leap then
		local out, side = math.rad(spot.turn), spot.leap.side or 1
		link(
			spot.x,
			spot.z,
			spot.x + math.sin(out) * side * spot.leap.distance,
			spot.z + math.cos(out) * side * spot.leap.distance,
			"#1f9d63"
		)
	end
	disc(spot.x, spot.z, spot.radius, `fill="#bfe8cf" stroke="#1f9d63"`)
	label(spot.x, spot.z, spot.id, 11)
end
disc(Layout.SILO.x, Layout.SILO.z, 9, `fill="#ffffff" stroke="#26203a"`)
label(Layout.SILO.x, Layout.SILO.z, "silo", 11)
for _, npc in Layout.CHARACTERS do
	disc(npc.x, npc.z, 4, `fill="#e0576a" stroke="#26203a"`)
	label(npc.x, npc.z + 8, npc.name, 12, "#a8213a")
end
for _, sling in Layout.SLINGS do
	disc(sling.x, sling.z, sling.radius, `fill="#8f6be0" stroke="#26203a"`)
	label(sling.x, sling.z - 8, sling.id, 10, "#5c3bb0")
end

-- Portes, avec leur chiffre
for _, zone in Zones.LIST do
	local gate = Layout.ZONES[zone.id].gate
	if gate then
		local isAcross = math.abs(math.sin(math.rad(gate.turn))) < 0.5
		local halfX, halfZ = if isAcross then gate.width / 2 else 1.5, if isAcross then 1.5 else gate.width / 2
		rect(gate.x - halfX, gate.x + halfX, gate.z - halfZ, gate.z + halfZ, `fill="#26203a"`)
		disc(gate.x, gate.z, 6, `fill="#26203a"`)
		label(gate.x, gate.z, tostring(zone.need), 16, "#ffffff")
	end
end
for _, zone in Zones.LIST do
	local area = Layout.ZONES[zone.id]
	local x, y = px(area.minX + 4, area.maxZ - 5)
	put(`<text x="{x}" y="{y}" font-size="22" font-weight="bold" fill="#26203a" fill-opacity="0.6">{zone.name}</text>`)
end
-- Échelle : cinq secondes de marche
local x, y = px(EDGE.minX, EDGE.minZ + 6)
put(`<line x1="{x}" y1="{y}" x2="{x + 100 * SCALE}" y2="{y}" stroke="#26203a" stroke-width="4"/>`)
put(`<text x="{x}" y="{y - 10}" font-size="15" fill="#26203a">100 studs, 5 s de marche. Le nord est en haut.</text>`)
put("</svg>")

fs.writeFile(OUT, table.concat(lines, "\n") .. "\n")
print(`{OUT} : {#lines} formes`)
