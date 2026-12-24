-- Ce que rapporte un tour complet dans le ciel (issue #141), sans Studio : route payée à l'aller et au retour, encre rapportée à la cuve, et par minute.
--   lune run tools/ciel.luau <île> <joueur> [lenteur]      île : near, far ; joueur : moyen, bon ; lenteur : remplissage divisé par tant (1 : le jeu d'aujourd'hui)
--   lune run tools/ciel.luau plan      redessine docs/design/ciel.svg, d'après shared/Sky
-- Le remplissage est joué par le joueur simulé (tests/lib/Bot), équipement de deux heures, pots vidés sur place, 3 graines de 6 min. Les trajets sont ceux de
-- la vraie route (shared/Road), courus en patins : tout droit, ou par les îlots. Une île et un joueur par processus : à lancer en parallèle.
local process = require("@lune/process")

local Bot = require("../tests/lib/Bot")
local Loader = require("../tests/lib/Loader")

-- `POTS` : le palier des pots, 18 000
local STEP, SPEED, POTS = 1 / 30, 25, 7
local TEAM = { "blot", "zippy", "grumpf", "plume", "krok", "mine", "skwiz", "radin", "boucan" }
local PLAYERS = { moyen = { hesitation = 3, lost = 0.7 }, bon = { hesitation = 1, lost = 0.3 } }
local PAGES = { near = "skyNear", far = "skyFar" }

local island, who = process.args[1] or "far", process.args[2] or "moyen"
local slow = tonumber(process.args[3]) or 1

-- Cette méthode permet de charger un jeu où le ciel est installé.
local function open()
	local loader = Loader.new()
	loader:require("src/shared/Sky").install()
	return loader
end

-- Cette méthode permet de courir d'un point de passage à l'autre en peignant la route qui manque ; renvoie l'encre et les secondes.
local function run(way): (number, number)
	local loader = open()
	local Road, Layout = loader:require("src/shared/Road"), loader:require("src/shared/Layout")
	local road, now, count = Road.new(), 0, 0
	local x, z = way[1][1], way[1][2]
	for index = 2, #way do
		local goalX, goalZ = way[index][1], way[index][2]
		while (goalX - x) ^ 2 + (goalZ - z) ^ 2 > 1 do
			local length = math.sqrt((goalX - x) ^ 2 + (goalZ - z) ^ 2)
			local dirX, dirZ = (goalX - x) / length, (goalZ - z) / length
			now += STEP
			x += dirX * SPEED * STEP
			z += dirZ * SPEED * STEP
			road:sweep(now)
			for _, spot in road:plan(x, z, dirX, dirZ, now, true, 24, Layout.hasFloor) do
				count += 1
				road:add(tostring(count), spot.x, spot.z, now)
			end
		end
	end
	return count * Road.costFor(POTS), now
end

local base = open()
local Balance, Sky = base:require("src/shared/Balance"), base:require("src/shared/Sky")
local spots = {}
for _, spot in Sky.ISLANDS do
	spots[spot.id] = spot
end
local vat, far, near = Sky.VAT, spots.skyFar, spots.skyNear
local a, b, c = spots.skyStoneA, spots.skyStoneB, spots.skyStoneC
local gate = { spots.skyStub.x, spots.skyStub.z }
local WAYS = {
	near = {
		["tout droit"] = { { vat.x, vat.z }, { 96, 607 }, { near.x + 30, near.z + 30 } },
	},
	far = {
		["tout droit"] = {
			{ vat.x, vat.z },
			gate,
			{ spots.skyStep.x, spots.skyStep.z },
			{ 137, far.z + far.halfZ - 6 },
		},
		["par les îlots"] = {
			{ vat.x, vat.z },
			gate,
			{ spots.skyStep.x - 8, spots.skyStep.z - 7 },
			{ a.x + 14, a.z + 12 },
			{ a.x - 14, a.z - 12 },
			{ b.x + 14, b.z + 12 },
			{ b.x + 2, b.z - 12 },
			{ c.x - 14, c.z + 12 },
			{ c.x + 14, c.z - 12 },
			{ far.x - far.halfX + 5, far.z + far.halfZ - 5 },
		},
	},
}

-- Cette méthode permet de dessiner le plan des îles vues de dessus, d'après shared/Sky et rien d'autre : docs/design/ciel.svg.
local function drawPlan()
	local loader = open()
	local Place = loader:require("src/shared/Sky")
	local storm = loader:require("src/shared/Balance").road.storm
	local scale, minX, minZ, maxX, maxZ = 2, -34, 262, 260, 690
	local lines = {}
	-- Cette méthode permet d'ajouter une ligne au dessin.
	local function add(text: string)
		table.insert(lines, text)
	end
	-- Cette méthode permet de tracer un rectangle du monde.
	local function rect(spot, style: string)
		local x, z = (spot.x - spot.halfX - minX) * scale, (spot.z - spot.halfZ - minZ) * scale
		add(`<rect x="{x}" y="{z}" width="{spot.halfX * 2 * scale}" height="{spot.halfZ * 2 * scale}" rx="6" {style}/>`)
	end
	-- Cette méthode permet d'écrire un mot, centré.
	local function word(x: number, z: number, text: string, size: number?)
		add(
			`<text x="{(x - minX) * scale}" y="{(z - minZ) * scale}" font-size="{size or 14}" text-anchor="middle">{text}</text>`
		)
	end
	-- Cette méthode permet de tracer un trajet.
	local function path(way, style: string)
		local points = {}
		for _, spot in way do
			table.insert(points, `{(spot[1] - minX) * scale},{(spot[2] - minZ) * scale}`)
		end
		add(
			`<polyline points="{table.concat(points, " ")}" fill="none" stroke-width="4" stroke-dasharray="9 7" {style}/>`
		)
	end
	local width, height = (maxX - minX) * scale, (maxZ - minZ) * scale
	add(
		`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}" font-family="sans-serif" fill="#26203a">`
	)
	add(`<rect width="{width}" height="{height}" fill="#cfe6f5"/>`)
	local loop = Place.STORM
	local at = `cx="{(loop.x - minX) * scale}" cy="{(loop.z - minZ) * scale}"`
	add(
		`<ellipse {at} rx="{(loop.halfX + storm.radius) * scale}" ry="{(loop.halfZ + storm.radius) * scale}" fill="#8a90b8" opacity="0.35"/>`
	)
	add(
		`<ellipse {at} rx="{loop.halfX * scale}" ry="{loop.halfZ * scale}" fill="none" stroke="#464a68" stroke-width="2"/>`
	)
	for _, island in Place.ISLANDS do
		rect(island, if island.isPaint then 'fill="#ff4d5e"' else 'fill="#ffffff" stroke="#26203a" stroke-width="2"')
	end
	for _, field in Place.PAGES do
		rect(field, 'fill="#ffeec4" stroke="#26203a"')
	end
	add(
		`<circle cx="{(Place.VAT.x - minX) * scale}" cy="{(Place.VAT.z - minZ) * scale}" r="{Place.VAT.radius * scale}" fill="#ffd633" stroke="#26203a"/>`
	)
	path(WAYS.far["tout droit"], 'stroke="#ff4d5e"')
	path(WAYS.far["par les îlots"], 'stroke="#3080ff"')
	path(WAYS.near["tout droit"], 'stroke="#2f9e44"')
	word(175, 334, "île lointaine")
	word(20, 552, "île proche")
	word(135, 646, "départ")
	word(Place.VAT.x, Place.VAT.z + 13, "cuve", 12)
	word(loop.x + 20, loop.z + 48, "orage", 13)
	add("</svg>")
	require("@lune/fs").writeFile("docs/design/ciel.svg", table.concat(lines, "\n") .. "\n")
	print("docs/design/ciel.svg réécrit")
end

if process.args[1] == "plan" then
	drawPlan()
	process.exit(0)
end

-- Cette méthode permet de retourner un trajet.
local function back(way)
	local list = {}
	for index = #way, 1, -1 do
		table.insert(list, way[index])
	end
	return list
end

local inks, minutes = 0, 6
for seed = 1, 3 do
	local loader = open()
	local Fields = loader:require("src/shared/Fields")
	local log = Bot.play(loader, minutes, {
		seed = seed * 97,
		hesitation = PLAYERS[who].hesitation,
		lost = PLAYERS[who].lost,
		monsters = "none",
		drain = true,
		fields = { Fields.find(PAGES[island]) },
		gear = { brush = 3, notch = 4, pot = POTS, page = 1, team = table.clone(TEAM) },
	})
	inks += log.total
end
local rate = inks / (3 * minutes) / slow
local pots = Balance.pots[POTS].capacity
print(
	string.format(
		"%s, joueur %s, lenteur %g : %.0f encre/min, pots pleins en %.0f s",
		island,
		who,
		slow,
		rate,
		pots / rate * 60
	)
)
for name, way in WAYS[island] do
	local go, goSeconds = run(way)
	local home, homeSeconds = run(back(way))
	local pour = Balance.pots[POTS].pour / (1 + Balance.workshop.pourHelp * (#TEAM - 1))
	-- Il garde à la cuve de quoi repartir : c'est l'aller du tour suivant
	local sold = pots - home - go
	local cycle = goSeconds + pots / rate * 60 + homeSeconds + pour
	local spilled = math.floor(pots * Balance.health.spill)
	local fallen = pots - spilled - go
	local fallCycle = goSeconds + pots / rate * 60 + Balance.road.ride + pour
	print(
		string.format(
			"  %s : aller %d (%.0f %% des pots, %.1f s), retour %d (%.1f s), chute %d | tour par la route : %d vendus en %.0f s, %.0f par minute | en tombant : %d vendus, %.0f par minute",
			name,
			go,
			go / pots * 100,
			goSeconds,
			home,
			homeSeconds,
			spilled,
			sold,
			cycle,
			sold / cycle * 60,
			fallen,
			fallen / fallCycle * 60
		)
	)
end
