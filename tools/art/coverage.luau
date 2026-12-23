-- Surface dessinée réellement en couleur selon l'avancement, au pixel près, pour chaque dessin à peindre et chaque zone du
-- grand dessin. Depuis la racine : `lune run tools/art/coverage.luau`. Lire : part couverte, pas part restante.
-- Les taches sont tirées comme dans DrawingView (joueur au hasard autour du dessin) ; la valeur est le pire des tirages,
-- c'est-à-dire le plus couvert. « avant » : la formule d'origine (issue #20), gardée pour comparer.
local Loader = require("../../tests/lib/Loader")
local Png = require("./png")

local LEVELS = { 0.25, 0.5, 0.75, 0.95 }
local DRAWS, STEP, EDGE = 24, 3, 0.955

local loader = Loader.new()
local ArtIds = loader:require("src/shared/ArtIds")
local Coverage = loader:require("src/shared/Coverage")
local Drawings = loader:require("src/shared/Drawings")

local seed = 7
-- Cette méthode permet de tirer un nombre dans [0, 1[ de façon reproductible.
local function random(): number
	seed = (seed * 16807) % 2147483647
	return seed / 2147483647
end

-- Cette méthode permet de mesurer la part des pixels dessinés que couvrent des taches { x, y, rayon }, en pixels.
local function covered(pixels, blots): number
	local count = 0
	for index = 1, #pixels, 2 do
		local x, y = pixels[index], pixels[index + 1]
		for _, blot in blots do
			if (x - blot[1]) ^ 2 + (y - blot[2]) ^ 2 <= blot[3] ^ 2 then
				count += 1
				break
			end
		end
	end
	return count / (#pixels / 2)
end

local OLD_STARTS = { 0, 0.22, 0.5 }

-- Cette méthode permet de calculer les taches d'avant l'issue #20 : même taille pour tous les dessins.
local function before(level: number, count: number, side: number)
	local blots = {}
	for index = 1, count do
		local own = (level - OLD_STARTS[index]) / (1 - OLD_STARTS[index])
		if own > 0 then
			local angle, away = random() * math.pi * 2, if index == 1 then 0.26 else 0.3
			local x, y = math.cos(angle) * away, math.sin(angle) * away
			table.insert(blots, { (0.5 + x) * side, (0.5 + y) * side, (0.32 + own * 0.72) * side / 2 * EDGE })
		end
	end
	return blots
end

-- Cette méthode permet de calculer les taches du jeu ; `aimed` : leurs centres, en parts de l'image depuis son milieu.
local function after(name: string, level: number, aimed)
	local image = ArtIds[name]
	local plan, blots = Coverage.plan(name, aimed), {}
	for index, blot in aimed do
		local scale = Coverage.scale(plan, index, Coverage.visible(level))
		if scale > 0 then
			local radius = scale * image.width / 2 * EDGE
			table.insert(blots, { (0.5 + blot.x) * image.width, (0.5 + blot.y) * image.height, radius })
		end
	end
	return blots
end

-- Cette méthode permet de garder le pire tirage (le plus couvert) à chaque avancement, écrit en pour cent.
local function row(pixels, make: (number) -> any, draws: number): string
	local cells = {}
	for _, level in LEVELS do
		local worst = 0
		for _ = 1, draws do
			worst = math.max(worst, covered(pixels, make(level)))
		end
		table.insert(cells, string.format("%3.0f", worst * 100))
	end
	return table.concat(cells, " ")
end

local function pixelsOf(name: string)
	local alpha, width, height = Png.alpha(`assets/art/png/{name}.png`)
	local pixels = {}
	for y = 0, height - 1, STEP do
		for x = 0, width - 1, STEP do
			if buffer.readu8(alpha, y * width + x) >= 128 then
				table.insert(pixels, x)
				table.insert(pixels, y)
			end
		end
	end
	return pixels
end

print(`couverture (%) à {table.concat({ "25", "50", "75", "95" }, " / ")} % d'avancement, pire de {DRAWS} tirages`)
print(
	string.format(
		"%-22s | %-15s | %-15s | %-15s | %-15s",
		"image",
		"avant 1 tache",
		"avant 3",
		"après 1 tache",
		"après 3"
	)
)
local kinds = {}
for _, kind in Drawings.KINDS do
	table.insert(kinds, kind.fill)
end
table.sort(kinds)
for _, name in kinds do
	local pixels, side = pixelsOf(name), ArtIds[name].width
	-- Cette méthode permet de placer `count` taches comme le fait le jeu, autour d'un joueur tiré au hasard.
	local function game(count: number)
		return function(level: number)
			local aimed = Coverage.aim(random() * math.pi * 2, random)
			return after(name, level, table.move(aimed, 1, count, 1, {}))
		end
	end
	print(string.format(
		"%-22s | %-15s | %-15s | %-15s | %-15s",
		name,
		row(pixels, function(level)
			return before(level, 1, side)
		end, DRAWS),
		row(pixels, function(level)
			return before(level, 3, side)
		end, DRAWS),
		row(pixels, game(1), DRAWS),
		row(pixels, game(3), DRAWS)
	))
end
for _, id in Drawings.BIGS do
	for zone, spot in Drawings.BIG_ART[id].zones do
		local pixels, image = pixelsOf(spot.image), ArtIds[spot.image]
		local center = { x = spot.x / Drawings.BIG_SIZE.x, y = spot.z / Drawings.BIG_SIZE.z }
		local width, depth = spot.width / Drawings.BIG_SIZE.x, spot.depth / Drawings.BIG_SIZE.z
		-- Avant : une tache au centre, jusqu'au coin de la boîte
		local old = row(pixels, function(level)
			local corner = math.sqrt(spot.width ^ 2 + spot.depth ^ 2) / 2
			local radius = (0.3 + level * 0.75) * corner / Drawings.BIG_SIZE.x * image.width * EDGE
			return { { (0.5 + center.x) * image.width, (0.5 + center.y) * image.height, radius } }
		end, 1)
		local new = row(pixels, function(level)
			return after(spot.image, level, { Coverage.aimZone(center, width, depth, random() * math.pi * 2) })
		end, DRAWS)
		print(string.format("%-22s | %-15s | %-15s | %-15s | %-15s", `{id} zone {zone}`, old, "-", new, "-"))
	end
end
