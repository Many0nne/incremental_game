-- La cité du ciel sans Studio (docs/design/ciel.md) : ce que rapportent ses étages, et la partie qu'il faut pour tout peindre, avec les vraies règles et le
-- joueur simulé (tests/lib/Tour), équipement « baignoire » d'un bon joueur. Depuis la racine, une commande par processus :
--   lune run tools/ciel.luau revenu <étages> <graines> [minutes] [première graine]     pièces par minute à ne faire que vendre, aux cerfs-volants, trajets compris
--   lune run tools/ciel.luau tournee <part vendue> <graine> <étages> [pots]     peint toute la liste du § 4, ou les premiers étages (« 3 »), et chronomètre
--   lune run tools/ciel.luau limites <page> <graine> [cite|calme]     tests/lib/Combo, moulin et phare finis, trois équipes fortes, dont une avec Vrill, Ouate, Bizou et Flash
--   lune run tools/ciel.luau grumble <moyen|bon> <gribouillis> <combats> [forte|faible|passif|neufs|neufsforts]     durée du combat contre Big Grumble (tests/lib/Brawl)
--   lune run tools/ciel.luau plan      redessine docs/design/ciel.svg, d'après shared/Sky
-- `étages` de revenu : `rien`, `tout`, ou « mill=1,light=2,castle=2 ». Réglages, dans n'importe quel ordre : `queue` lui donne la queue du Fossil Shop, `rouleau` le
-- Cloud Roller, `pots=10` un autre palier de pots, `prime=11000` une autre prime du grand dessin des cerfs-volants, et, pour `revenu` seulement, `page=roof` la seule
-- page où il remplit ses pots (`court`, `roof`, ou une page de la ville, mesurée sans les autres réglages ; sinon les cerfs-volants). Une page de la ville passe par
-- `Gear.income` (il vend aussi à la cuve du bus, sans Big Grumble), celles du ciel par `Tour.play` : deux chiffres proches ne se
-- comparent pas.
local process = require("@lune/process")

local Brawl = require("../tests/lib/Brawl")
local Combo = require("../tests/lib/Combo")
local Deep = require("../tests/lib/Deep")
local Gear = require("../tests/lib/Gear")
local Tour = require("../tests/lib/Tour")

-- Les réglages se retirent de la commande, où qu'ils soient ; ce qui reste garde son ordre
local args: { string } = {}
local tail = 0
local pots, brush, prize = nil :: number?, nil :: number?, nil :: number?
local home: string? = nil
for index, text in process.args do
	local name, value = string.match(text, "^(%a+)=(%d+)$")
	if string.match(text, "^page=%a+$") then
		home = string.sub(text, 6)
	elseif text == "queue" then
		tail = 1
	elseif text == "rouleau" then
		brush = 5
	elseif name == "pots" then
		pots = tonumber(value)
	elseif name == "prime" then
		prize = tonumber(value)
	else
		-- Seule la liste des étages, juste après `revenu`, a un signe égal
		assert(index == 2 or not string.find(text, "=", 1, true), `réglage illisible : {text}`)
		table.insert(args, text)
	end
end

-- Cette méthode permet de refuser une page inconnue, et de savoir si elle est dans la cité.
local function isSkyPage(id: string): boolean
	local own = Deep.sky()
	local known = {}
	for _, field in own:require("src/shared/Fields").LIST do
		table.insert(known, field.id)
	end
	assert(table.find(known, id), `page inconnue : {id} (pages : {table.concat(known, ", ")})`)
	for _, field in own:require("src/shared/Sky").PAGES do
		if field.id == id then
			return true
		end
	end
	return false
end

-- Cette méthode permet de lire des étages finis : « mill=1,light=2 », `rien` ou `tout`.
local function readCity(text: string): { [string]: number }
	local city = {}
	if text == "tout" then
		for id, building in Deep.sky():require("src/shared/Balance").city.buildings do
			city[id] = #building.floors
		end
	elseif text ~= "rien" then
		for id, floors in string.gmatch(text, "(%a+)=(%d+)") do
			city[id] = tonumber(floors) :: number
		end
	end
	return city
end

-- Cette méthode permet de mesurer le revenu d'une cité, à ne faire que vendre : milieu des graines et erreur type.
local function measure(text: string, seeds: number, minutes: number, first: number)
	local list, sum, turns = {}, 0, 0
	local isSky = not home or isSkyPage(home)
	assert(isSky or tail == 0 and not (pots or brush or prize), "page de la ville : sans queue, rouleau, pots ni prime")
	for seed = first, first + seeds - 1 do
		if not isSky then
			local stage = Gear.stage("baignoire")
			local page = home :: string
			local pay = Gear.income(Deep.sky(), Gear.PROFILES.bon, stage, page, stage.page, seed, minutes, readCity(text))
			table.insert(list, pay)
			sum += pay / seeds
			continue
		end
		local log, pay = Tour.play({
			order = {},
			sells = 1,
			minutes = minutes,
			seed = seed,
			city = readCity(text),
			tail = tail,
			pot = pots,
			brush = brush,
			prize = prize,
			home = home,
		})
		turns += #log.stats.pageTurns / minutes / seeds
		table.insert(list, pay)
		sum += pay :: number / seeds
	end
	local square = 0
	for _, pay in list do
		square += (pay - sum) ^ 2
	end
	local wrong = math.sqrt(square / math.max(seeds - 1, 1) / seeds)
	print(
		string.format(
			"%-6s %-27s queue %d, pots %d, pinceau %d, prime %s, graines %d à %d : %6d pièces/min (± %d), %s page/min",
			home or "kites",
			text,
			tail,
			pots or 9,
			brush or 4,
			tostring(prize or "du jeu"),
			first,
			first + seeds - 1,
			sum,
			wrong,
			if isSky then string.format("%.3f", turns) else "non mesuré,"
		)
	)
end

-- Cette méthode permet de chronométrer la tournée, étage par étage.
local function tour(sells: number, seed: number, count: number, pot: number?)
	local order = table.move(Tour.ORDER, 1, count, 1, {})
	local log = Tour.play({
		order = order,
		sells = sells,
		minutes = 900,
		seed = seed,
		tail = tail,
		pot = pot,
		["until"] = true,
	})
	local last = 0
	for _, floor in log.tour.floors do
		print(
			string.format(
				"%-7s %d : à %5.1f min (+ %5.1f), %3d voyages",
				floor.id,
				floor.floor,
				floor.at / 60,
				(floor.at - last) / 60,
				floor.trips
			)
		)
		last = floor.at
	end
	local paving = log.player.paving
	print(
		string.format(
			"part vendue %.2f, graine %d : %.2f h, %d voyages pour peindre, %d pour vendre, route %d encre, %d retours en nuage, %d encre renversée",
			sells,
			seed,
			log.minutes / 60,
			log.tour.trips,
			log.tour.sales,
			paving.spent,
			paving.falls,
			paving.lost
		)
	)
end

-- Cette méthode permet de juger trois équipes fortes sur une page, au plafond de la troupe et du doré.
local function judge(field: string, seed: number, extra: string?)
	local teams = {
		{ "volt", "megalo", "piko", "tako", "plouf", "boucan", "skwiz", "krok", "zippy", "grumpf", "plume" },
		{ "splaf", "volt", "meduz", "buvard", "piko", "kado", "radin", "boucan", "zippy", "blot", "mine" },
		{ "flash", "volt", "ouate", "bizou", "tako", "vrill", "boucan", "krok", "zippy", "grumpf", "plume" },
	}
	for index, team in teams do
		local row = Combo.play({ stage = "3h", field = field, extra = extra or "cite", team = team, seed = seed })
		local wrong = Combo.judge(row)
		print(
			string.format(
				"%-9s équipe %d : %6d encre/min ; fin %.1f s, ruée %.1f, fête %.0f %%, x3 %.0f %%, cri %.0f %%, immobile %.0f %% ; %s",
				field,
				index,
				row.income,
				row.tail,
				row.rush,
				row.party,
				row.full,
				row.hasty,
				row.still * 100,
				if #wrong == 0 then "rien ne dépasse" else table.concat(wrong, " | ")
			)
		)
	end
end

-- Cette méthode permet de mesurer le combat contre Big Grumble : durée, coups reçus, butin.
local function fight(profile: string, size: number, count: number, kind: string?)
	local list, lost, hits, kos, clips, balls = {}, 0, 0, 0, 0, 0
	for seed = 1, count do
		local row = Brawl.play({
			profile = profile,
			size = size,
			seed = seed,
			isStrong = kind == "forte" or kind == "neufsforts",
			isFresh = kind == "neufs" or kind == "neufsforts",
			weak = kind == "faible",
			passive = kind == "passif",
		})
		if row.seconds then
			table.insert(list, row.seconds)
		else
			lost += 1
		end
		hits, kos, clips, balls = hits + row.hits, kos + row.kos, clips + row.clips, balls + row.balls
	end
	table.sort(list)
	print(
		string.format(
			"%-5s %2d gribouillis %-6s : battu en %5.1f s (%.1f à %.1f), reparti %d fois sur %d ; par combat : %.1f coups, %.1f KO, %.1f trombones, %.2f boulette",
			profile,
			size,
			kind or "",
			list[math.ceil(#list / 2)] or 0,
			list[1] or 0,
			list[#list] or 0,
			lost,
			count,
			hits / count,
			kos / count,
			clips / count,
			balls / count
		)
	)
end

-- Cette méthode permet de dessiner le plan de la cité vue de dessus, d'après shared/Sky et rien d'autre : docs/design/ciel.svg.
local function drawPlan()
	local loader = Deep.sky()
	local Place = loader:require("src/shared/Sky")
	local storm = loader:require("src/shared/Balance").road.storm
	local scale, minX, minZ, maxX, maxZ = 2, -186, -1030, 186, -480
	local lines = {}
	-- Cette méthode permet d'ajouter une ligne au dessin.
	local function add(text: string)
		table.insert(lines, text)
	end
	-- Cette méthode permet de tracer un rectangle du monde.
	local function rect(spot, style: string)
		local x, z = (spot.x - spot.halfX - minX) * scale, (spot.z - spot.halfZ - minZ) * scale
		add(`<rect x="{x}" y="{z}" width="{spot.halfX * 2 * scale}" height="{spot.halfZ * 2 * scale}" {style}/>`)
	end
	-- Cette méthode permet d'écrire un mot, centré.
	local function word(x: number, z: number, text: string, size: number?)
		add(
			`<text x="{(x - minX) * scale}" y="{(z - minZ) * scale}" font-size="{size or 14}" text-anchor="middle">{text}</text>`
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
	for _, island in Place.ISLANDS do
		rect(island, 'rx="10" fill="#ffffff" stroke="#26203a" stroke-width="2"')
	end
	-- Les gradins d'abord : les escaliers sont posés dessus
	for _, isStep in { true, false } do
		for _, ground in Place.CASTLE do
			if (ground.isStep == true) == isStep then
				rect(ground, `fill="{if isStep then "#ffe08a" else "#b8733a"}" stroke="#26203a"`)
			end
			if isStep and ground.isStep then
				word(0, ground.z + 2, `étage {ground.storey}, y {ground.y}`, 12)
			end
		end
	end
	for _, field in Place.PAGES do
		rect(field, 'fill="#ffeec4" stroke="#26203a"')
		word(field.x, field.z, field.id, 16)
	end
	for id, site in Place.SITES do
		if Place.covers(site.x, site.z) then
			rect(site, 'rx="8" fill="#ff8a1f" stroke="#26203a"')
			word(site.x, site.z + site.halfZ + 7, id, 12)
		end
	end
	add(
		`<circle cx="{(Place.VAT.x - minX) * scale}" cy="{(Place.VAT.z - minZ) * scale}" r="{Place.VAT.radius * scale}" fill="#ffd633" stroke="#26203a"/>`
	)
	word(Place.VAT.x, Place.VAT.z + 13, "cuve", 12)
	word(Place.START.x, Place.START.z, "arrivée", 12)
	word(loop.x + 20, loop.z, "orage", 13)
	add("</svg>")
	require("@lune/fs").writeFile("docs/design/ciel.svg", table.concat(lines, "\n") .. "\n")
	print("docs/design/ciel.svg réécrit")
end

assert(not home or args[1] == "revenu", "page= ne vaut que pour revenu")
if args[1] == "revenu" then
	measure(args[2], tonumber(args[3]) :: number, tonumber(args[4]) or 15, tonumber(args[5]) or 1)
elseif args[1] == "tournee" then
	tour(tonumber(args[2]) :: number, tonumber(args[3]) :: number, tonumber(args[4]) or #Tour.ORDER, tonumber(args[5]))
elseif args[1] == "limites" then
	judge(args[2], tonumber(args[3]) or 1, args[4])
elseif args[1] == "grumble" then
	fight(args[2], tonumber(args[3]) :: number, tonumber(args[4]) or 6, args[5])
elseif args[1] == "plan" then
	drawPlan()
else
	error("revenu, tournee, limites, grumble ou plan : voir l'en-tête")
end
