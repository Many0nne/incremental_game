-- Le jeu avance-t-il tout seul ? Mesures avec les vraies règles, page par page, sans monstres. Depuis la racine :
--   lune run tools/seul.luau fete [parties] [page,…]    part du temps sous boombox et à x3, sur la page
--   lune run tools/seul.luau suite [parties] [page,…]   ce qui se finit encore quand le joueur ne fait plus rien
--   lune run tools/seul.luau quete [parties] [page,…]   minutes pour faire jouer trois boombox à la fois (quête `sketBoombox`)
--   lune run tools/seul.luau encre [parties] [gribouillis,…]   part de l'encre payée sans passer par les pots
-- Deux joueurs : le moyen de docs/design/equilibrage.md, et un joueur équipé, sans temps mort, qui cherche les boombox. Au plus
-- 6 processus (JOBS).
local process = require("@lune/process")

local Bot = require("../tests/lib/Bot")
local Jobs = require("./lib/Jobs")
local Loader = require("../tests/lib/Loader")

local MINUTES = 15
local COMPANIONS =
	{ "blot", "zippy", "grumpf", "plume", "krok", "skwiz", "radin", "mine", "boucan", "tako", "piko", "buvard" }
local PLAYERS: { [string]: any } = {
	moyen = { hesitation = 3, lost = 0.7, gear = { brush = 2, notch = 4, pot = 5, page = 10 }, size = 7 },
	equipe = { gear = { brush = 3, notch = 4, pot = 8, page = 25 }, size = 11, seeks = "boombox" },
}
local ORDER = { "moyen", "equipe" }

-- Cette méthode permet de préparer les options d'une partie : le joueur `who` sur la seule page `field`, équipement fixe.
local function optionsOf(job, loader)
	local options = table.clone(PLAYERS[job.who])
	local field = loader:require("src/shared/Fields").find(job.field)
	options.gear = table.clone(options.gear)
	options.gear.team = table.move(COMPANIONS, 1, options.size, 1, {})
	-- Sans grand dessin, une page ne se tourne pas : elle reste au premier niveau
	options.gear.page = if field.big then options.gear.page else 1
	options.fields, options.monsters, options.seed = { field }, "none", job.seed * 97
	return options
end

-- Cette méthode permet d'écouter tout ce qu'annonce une partie, dès son premier pas.
local function listen(options, heard: (any) -> (), step: ((any, any, string, number) -> ())?)
	local isHooked = false
	options.onStep = function(sim, player, mode, dt)
		if not isHooked then
			isHooked = true
			local emit = sim.emit
			sim.emit = function(self, event)
				heard(event)
				emit(self, event)
			end
		end
		if step then
			step(sim, player, mode, dt)
		end
	end
end

local PLAY: { [string]: (any) -> any } = {}
local COUNTED: any = {}

-- Cette méthode permet de relever le temps passé sous boombox par un joueur qui est sur sa page.
function PLAY.fete(job)
	local loader = Loader.new()
	local options = optionsOf(job, loader)
	local onPage, on, full, run, longest = 0, 0, 0, 0, 0
	options.onStep = function(_, player, _, dt)
		run = if player.beatStacks > 0 then run + dt else 0
		longest = math.max(longest, run)
		if player.page:covers(player.x, player.z, 6) then
			onPage += dt
			on += if player.beatStacks > 0 then dt else 0
			full += if player.beatStacks >= 3 then dt else 0
		end
	end
	local log = Bot.play(loader, MINUTES, options)
	return { on = on / onPage * 100, full = full / onPage * 100, longest = longest, income = log.income / MINUTES }
end

-- Cette méthode permet de relever ce qui se finit encore, seconde après seconde, une fois le joueur les bras ballants.
function PLAY.suite(job)
	local loader = Loader.new()
	local options = optionsOf(job, loader)
	options.rests = { every = 40, lasts = 60 }
	local since, rests, tails, last = 0, 0, {}, 0
	-- Dessins finis de 0 à 10 s, de 10 à 20, de 20 à 30, puis jusqu'à 60
	local windows = { 0, 0, 0, 0 }
	listen(options, function(event)
		if since > 0 and event.type == "pop" then
			windows[math.min(math.floor(since / 10) + 1, 4)] += 1
			last = if event.source == "rain" or event.source == "move" then since else last
		end
	end, function(_, _, mode, dt)
		if mode == "rest" then
			rests += if since == 0 then 1 else 0
			since += dt
		elseif since > 0 then
			table.insert(tails, last)
			since, last = 0, 0
		end
	end)
	Bot.play(loader, MINUTES, options)
	for index, count in windows do
		-- Par tranche de 10 s
		windows[index] = count / math.max(rests, 1) / (if index == 4 then 3 else 1)
	end
	return { tails = tails, windows = windows }
end

-- Cette méthode permet de relever le temps que prend la quête des trois boombox, acceptée au bout d'une minute.
function PLAY.quete(job)
	local loader = Loader.new()
	local options = optionsOf(job, loader)
	options.seeks, options.shares = "boombox", true
	local Quests = loader:require("src/server/Quests")
	local asked, done = nil, nil
	options.onStep = function(sim, player)
		if not asked and sim.now >= 60 then
			asked = sim.now
			for _, quest in player.quests.list do
				if quest.npc == "sket" and quest.id ~= "sketBoombox" then
					player.quests.done[quest.id] = true
				end
			end
			Quests.restore(player.quests, { sketBoombox = { count = 0 } })
		elseif asked and not done and player.quests.active.sketBoombox.isReady then
			done = sim.now
		end
	end
	Bot.play(loader, MINUTES, options)
	return { minutes = if done and asked then (done - asked) / 60 else 99 }
end

-- Cette méthode permet de relever l'encre changée en pièces ailleurs qu'à la cuve, face à tout ce que gagne le joueur.
function PLAY.encre(job)
	local loader = Loader.new()
	local options = optionsOf(job, loader)
	local team = options.gear.team
	if not table.find(team, job.id) then
		team[#team] = job.id
	end
	-- Pièces de la cuve et des pages tournées : tout le reste n'est pas passé par les pots
	local known = 0
	local Wallet = loader:require("src/server/Wallet")
	local pour = Wallet.pour
	table.clear(COUNTED)
	COUNTED.pour = function(...)
		local coins = pour(...)
		known += coins
		return coins
	end
	-- Le module est figé : Sim en reçoit une copie qui compte
	loader.cache["src/server/Wallet.luau"] = setmetatable(COUNTED, { __index = Wallet })
	listen(options, function(event)
		known += if event.type == "turn" then event.coins else 0
	end)
	local log = Bot.play(loader, MINUTES, options)
	return { share = (log.player.wallet.Coins - known) / log.income * 100, returns = log.returns / MINUTES }
end

Jobs.reply(function(job)
	return PLAY[job.kind](job)
end)

local kind, games = process.args[1] or "", tonumber(process.args[2]) or 4
if not PLAY[kind] then
	print("Mesures : fete, suite, quete [parties] [page,…] ; encre [parties] [gribouillis,…]")
	process.exit(1)
end
local loader = Loader.new()
local names, jobs = {}, {}
for _, one in loader:require(if kind == "encre" then "src/shared/Characters" else "src/shared/Fields").LIST do
	local isWanted = true
	if process.args[3] then
		isWanted = table.find(string.split(process.args[3], ","), one.id) ~= nil
	elseif kind ~= "encre" and kind ~= "suite" then
		isWanted = not one.kinds or table.find(one.kinds, "boombox") ~= nil
	end
	if isWanted then
		table.insert(names, one.id)
	end
end
for _, name in names do
	for _, who in ORDER do
		for seed = 1, games do
			local isPage = kind ~= "encre"
			table.insert(jobs, {
				kind = kind,
				who = who,
				seed = seed,
				field = if isPage then name else "first",
				id = if isPage then nil else name,
			})
		end
	end
end

-- Cette méthode permet de moyenner un champ sur les parties d'une ligne.
local function mean(list, field: string): number
	local values = {}
	for _, row in list do
		table.insert(values, row[field])
	end
	return (Jobs.mean(values))
end

local TEXT: { [string]: (any) -> string } = {
	fete = function(list)
		return string.format(
			"boombox %3.0f %%, x3 %3.0f %%, %4.0f s d'affilée au plus, %5.0f pièces/min",
			mean(list, "on"),
			mean(list, "full"),
			mean(list, "longest"),
			mean(list, "income")
		)
	end,
	suite = function(list)
		local tails, windows = {}, { 0, 0, 0, 0 }
		for _, row in list do
			table.move(row.tails, 1, #row.tails, #tails + 1, tails)
			for index, value in row.windows do
				windows[index] += value / #list
			end
		end
		table.sort(tails)
		return string.format(
			"pluie et coups : %4.1f s au milieu, %4.1f s 9 fois sur 10, %4.1f s au pire (%d pauses) ; dessins par 10 s : %.1f, %.1f, %.1f puis %.1f",
			Jobs.median(tails),
			tails[math.ceil(#tails * 0.9)],
			tails[#tails],
			#tails,
			windows[1],
			windows[2],
			windows[3],
			windows[4]
		)
	end,
	quete = function(list)
		local minutes = {}
		for _, row in list do
			table.insert(minutes, row.minutes)
		end
		table.sort(minutes)
		return string.format("%4.1f min au milieu, %4.1f au pire", Jobs.median(minutes), minutes[#minutes])
	end,
	encre = function(list)
		return string.format(
			"%3.0f %% sans passer par les pots, %.2f retours/min",
			mean(list, "share"),
			mean(list, "returns")
		)
	end,
}

local rows, at = Jobs.playAll("tools/seul.luau", jobs), 0
print(`{kind}, {games} parties de {MINUTES} min par ligne`)
for _, name in names do
	for _, who in ORDER do
		local list = table.move(rows, at + 1, at + games, 1, {})
		at += games
		print(string.format("%-10s %-7s %s", name, who, TEXT[kind](list)))
	end
end
