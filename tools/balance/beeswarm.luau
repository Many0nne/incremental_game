-- Bee Swarm en comparaison : coûts du wiki (docs/research/bss-progression.md), revenus ESTIMÉS dans ce même document.
-- Les matériaux, quêtes, œufs offerts et boosts sont ignorés : ordres de grandeur seulement.
local beeswarm = {}

-- Bornes de miel par heure selon le nombre d'abeilles (section 3.2, marquées [E] : fragiles).
local INCOME = {
	{ 1, 5, 10e3, 80e3 },
	{ 5, 10, 50e3, 400e3 },
	{ 10, 15, 0.3e6, 2e6 },
	{ 15, 25, 2e6, 20e6 },
	{ 25, 35, 20e6, 150e6 },
	{ 35, 40, 0.1e9, 1e9 },
	{ 40, 45, 1e9, 8e9 },
	{ 45, 50, 8e9, 50e9 },
}

local TOOLS = {
	{ "Rake", 800, 0 },
	{ "Clippers", 2200, 0 },
	{ "Magnet", 5500, 0 },
	{ "Vacuum", 14000, 0 },
	{ "Super-Scooper", 40e3, 10 },
	{ "Pulsar", 125e3, 10 },
	{ "Electro-Magnet", 300e3, 10 },
	{ "Scissors", 850e3, 10 },
	{ "Honey Dipper", 1.5e6, 10 },
	{ "Scythe / Bubble Wand", 3.5e6, 15 },
	{ "Golden Rake", 20e6, 25 },
	{ "Spark Staff", 60e6, 25 },
	{ "Porcelain Dipper", 150e6, 25 },
	{ "Petal Wand", 1.5e9, 35 },
}

local BAGS = {
	{ "Jar", 650, 0 },
	{ "Backpack", 5500, 0 },
	{ "Canister", 22e3, 0 },
	{ "Mega-Jug", 50e3, 10 },
	{ "Compressor", 160e3, 10 },
	{ "Elite Barrel", 650e3, 10 },
	{ "Port-O-Hive", 1.25e6, 10 },
	{ "Port-O-Hive couleur", 12.5e6, 15 },
	{ "Porcelain Port-O-Hive", 250e6, 25 },
}

-- Emplacements 26 à 50 (section 2.1).
local SLOTS = {
	3e6,
	7.75e6,
	14.6e6,
	24.1e6,
	37.1e6,
	54.8e6,
	78.6e6,
	110e6,
	153e6,
	209e6,
	283e6,
	381e6,
	509e6,
	676e6,
	895e6,
	1.33e9,
	2.38e9,
	4.55e9,
	9.3e9,
	20.1e9,
	46.2e9,
	112e9,
	285e9,
	768e9,
	2169e9,
}

-- Cette méthode permet d'estimer le miel par heure lorsqu'on a `bees` abeilles (progression géométrique dans la tranche).
local function income(bees: number): number
	for _, band in INCOME do
		if bees < band[2] or band[2] == 50 then
			local low, high = band[3], band[4]
			return low * (high / low) ^ math.clamp((bees - band[1]) / (band[2] - band[1]), 0, 1)
		end
	end
	return INCOME[#INCOME][4]
end

-- Cette méthode permet de dérouler les achats de Bee Swarm lorsqu'on prend toujours le moins cher disponible.
-- Un œuf de base est supposé acheté pour chacune des 24 premières abeilles après la première.
function beeswarm.play(maxHours: number)
	local time, bees, tool, bag, egg = 0, 1, 1, 1, 0
	local log, reached = {}, { [1] = 0 }
	while time < maxHours and bees < 50 do
		local eggCost = 0
		for n = 1, egg + 1 do
			eggCost = math.min(10e6, 1.5 * eggCost + 1000 / n)
		end
		local options = {
			{ "abeille", if bees < 25 then eggCost else SLOTS[bees - 24], "abeille " .. bees + 1 },
		}
		if TOOLS[tool] and bees >= TOOLS[tool][3] then
			table.insert(options, { "outil", TOOLS[tool][2], TOOLS[tool][1] })
		end
		if BAGS[bag] and bees >= BAGS[bag][3] then
			table.insert(options, { "sac", BAGS[bag][2], BAGS[bag][1] })
		end
		table.sort(options, function(a, b)
			return a[2] < b[2]
		end)
		local choice = options[1]
		time += choice[2] / income(bees)
		if choice[1] == "abeille" then
			bees += 1
			egg += 1
			reached[bees] = time * 3600
		elseif choice[1] == "outil" then
			tool += 1
		else
			bag += 1
		end
		table.insert(log, { time = time * 3600, kind = choice[1], label = choice[3], count = bees })
	end
	return { log = log, reached = reached }
end

return beeswarm
