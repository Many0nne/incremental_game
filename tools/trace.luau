-- Empreinte de parties simulées, pour prouver qu'un remaniement ne change rien : `lune run tools/trace.luau [partie…]` (toutes par
-- défaut). À lancer sur l'ancien code et sur le nouveau : deux lignes égales = même partie, au bit près, à chaque pas
-- (dessins, troupe, portefeuille, événements). Un processus par partie permet de les lancer en parallèle.
local process = require("@lune/process")

local Bot = require("../tests/lib/Bot")
local Loader = require("../tests/lib/Loader")

local FIGHTERS = { "blot", "zippy", "grumpf", "krok", "tako", "volt", "megalo" }
local HELPERS = { "plume", "mine", "skwiz", "radin", "boucan", "buvard", "piko" }
-- [nom] = { minutes, options de Bot.play }
local GAMES = {
	average1 = { 40, { seed = 1, hesitation = 3, lost = 0.7, walkSpeed = 16 } },
	average2 = { 40, { seed = 97, hesitation = 3, lost = 0.7, walkSpeed = 16 } },
	average3 = { 40, { seed = 194, hesitation = 3, lost = 0.7, walkSpeed = 16 } },
	hesitant = { 30, { seed = 2, hesitation = 4 } },
	active = {
		30,
		{ seed = 1, collect = true, gifts = { 5, 10 }, decor = { "ramp2", "truck", "hoop", "speakers", "tower" } },
	},
	finisher = { 20, { seed = 3, finisher = true } },
	maxed = { 20, { seed = 4, maxed = true, big = "mix", given = { "speakers", "truck", "tower" } } },
	idle = { 10, { seed = 5, maxed = true, idle = true } },
	fighters = { 20, { seed = 6, gear = { pot = 5, brush = 2, notch = 2, page = 10, team = FIGHTERS } } },
	helpers = { 20, { seed = 7, gear = { pot = 5, brush = 3, notch = 4, page = 6, team = HELPERS } } },
	latecomer = { 20, { seed = 8, noQuests = true, monsters = "ignore", troop = 4 } },
}
local ORDER = {
	"average1",
	"average2",
	"average3",
	"hesitant",
	"active",
	"finisher",
	"maxed",
	"idle",
	"fighters",
	"helpers",
	"latecomer",
	"restored",
}

local bits = buffer.create(8)
local hash = 0

-- Cette méthode permet d'ajouter une valeur à l'empreinte ; un nombre compte par ses 64 bits, sans arrondi.
local function mix(value: any)
	if type(value) == "number" then
		buffer.writef64(bits, 0, value + 0)
		for at = 0, 4, 4 do
			hash = bit32.bxor(bit32.lrotate(hash, 5), buffer.readu32(bits, at)) * 69069 % 4294967296
		end
	elseif type(value) == "table" then
		local keys = {}
		for key in value do
			table.insert(keys, key)
		end
		table.sort(keys, function(a, b)
			return tostring(a) < tostring(b)
		end)
		for _, key in keys do
			mix(key)
			mix(value[key])
		end
	else
		local text = tostring(value)
		for at = 1, #text do
			hash = bit32.bxor(bit32.lrotate(hash, 5), string.byte(text, at)) * 69069 % 4294967296
		end
	end
end

-- Cette méthode permet de relever tout ce qu'un pas de simulation peut changer pour un joueur.
local function look(player)
	for index = 0, #player.page.items do
		local item = player.page.items[index]
		if item then
			mix(index)
			mix(item.state)
			mix(item.kind)
			mix(item.x)
			mix(item.z)
			mix(item.angle)
			mix(item.work)
			mix(item.painted)
			mix(item.freshUntil)
			mix(item.claims)
		end
	end
	for _, scribble in player.scribbles do
		mix(scribble.x)
		mix(scribble.z)
		mix(scribble.mode)
	end
	mix(player.wallet.Ink)
	mix(player.wallet.Coins)
end

-- Cette méthode permet de compter dans l'empreinte chaque événement annoncé aux clients.
local function listen(loader)
	local Sim = loader:require("src/server/Sim")
	local emit = Sim.emit
	Sim.emit = function(sim, event)
		mix(event)
		emit(sim, event)
	end
	return Sim
end

-- Cette méthode permet de reprendre une sauvegarde d'aujourd'hui (version 1), puis de marcher et peindre au hasard.
local function playRestored(loader, Sim)
	local SaveFormat = loader:require("src/server/SaveFormat")
	local seed = 11
	local function random(): number
		seed = (seed * 1103515245 + 12345) % 2147483648
		return seed / 2147483648
	end
	local sim = Sim.new(random)
	local player = sim:addPlayer(1)
	local progress = SaveFormat.read({
		version = 1,
		coins = 5200,
		ink = 40,
		pagesTurned = 7,
		big = "gorille",
		posters = { dragon = true, roirat = true },
		potTier = 4,
		brushTier = 2,
		brushNotch = 1,
		scribbles = 4,
		welcomed = true,
		scenery = { tower = { fill = 1, spent = 3500 } },
		quests = {},
	})
	SaveFormat.restore(sim, player, progress)
	for step = 1, 15 * 60 * 30 do
		local angle = step / 200
		player.x, player.z = math.cos(angle) * 50 * math.sin(angle * 0.37), -10 + math.sin(angle) * 38
		sim:stroke(1, player.x, player.z, 0, -1)
		sim:step(1 / 30)
		sim:drainEvents()
		player.wallet.Ink = 0
		look(player)
	end
	return player
end

for _, name in if #process.args > 0 then process.args else ORDER do
	hash = 0
	local loader = Loader.new()
	local Sim = listen(loader)
	local player
	if name == "restored" then
		player = playRestored(loader, Sim)
	else
		local minutes, options = table.unpack(GAMES[name])
		options.onStep = function(_, current)
			look(current)
		end
		player = Bot.play(loader, minutes, options).player
	end
	local stats = player.stats
	print(
		string.format(
			"%-10s %08x | %d pages, %d dessins, %d doubles, %d monstres, %d quêtes, vide %.2f %%",
			name,
			hash,
			player.pagesTurned,
			stats.pops,
			stats.doubles,
			stats.monsters.came,
			#stats.quests,
			stats.blank / math.max(stats.onPage, 1) * 100
		)
	)
end
