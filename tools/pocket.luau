-- Ce que vaut un objet de poche (#77) par trombone dépensé, bien et mal utilisé, joueur moyen simulé (tests/lib/Bot), depuis la racine :
--   lune run tools/pocket.luau [sign|stencil|mustache] [1h|2h|weak] [seeds=6] [jobs=2] [usage=1] [objet.réglage=valeur]
-- Profils : 1h (7 gribouillis, pots de 10 000), 2h (10 gribouillis, 18 000), weak (4 gribouillis devant les monstres de la colline). Chaque graine est jouée
-- sans l'objet, puis avec chaque usage, équipement fixe et trajets compris : seule compte la différence. Les objets ne manquent jamais : on mesure un usage,
-- pas une réserve. `usage=1` : le meilleur seulement ; `sign.radius=35` essaie un réglage de shared/Pocket sans toucher au jeu. Sans argument, tout : environ 5 min. À relancer après tout changement de règle (boombox, coups, dégâts, jetons).
local process = require("@lune/process")
local serde = require("@lune/serde")
local task = require("@lune/task")

local Bot = require("../tests/lib/Bot")
local Loader = require("../tests/lib/Loader")

local MINUTES = 20
local PROFILES: { [string]: any } = {
	["1h"] = {
		gear = {
			brush = 3,
			notch = 3,
			pot = 6,
			page = 5,
			team = { "blot", "zippy", "grumpf", "plume", "krok", "skwiz", "radin" },
		},
		pages = { sign = { "first", "ghosts" }, mustache = { "bigtop" }, stencil = { "ghosts", "deck" } },
	},
	["2h"] = {
		gear = {
			brush = 3,
			notch = 4,
			pot = 7,
			page = 8,
			team = { "blot", "zippy", "grumpf", "plume", "mine", "krok", "skwiz", "radin", "tako", "piko" },
		},
		pages = { sign = { "hill", "nest" }, mustache = { "hill" }, stencil = { "ghosts", "deck" } },
	},
	weak = {
		gear = { brush = 2, notch = 2, pot = 5, page = 3, team = { "blot", "zippy", "grumpf", "plume" } },
		pages = { mustache = { "hill" } },
	},
}
-- Dessins qu'une quête demande sur ces pages, et combien (ExploreQuests) : le pochoir sert à les finir plus vite
local HUNTS: { [string]: any } = { ghosts = { kind = "train", count = 12 }, deck = { kind = "octopus", count = 25 } }

-- Cette méthode permet de situer le joueur sur la page qu'il peint, à une marge près.
local function isOn(player, margin: number): boolean
	return player.page:covers(player.x, player.z, margin)
end

-- Cette méthode permet de se servir d'un objet, sans jamais en manquer ; renvoie vrai si c'est fait.
local function use(tools, sim, player, id: string): boolean
	player.pocket.items[id] = 1
	local ok = tools.Pocket.request(sim, 1, id)
	return ok
end

-- Les façons de s'en servir, de la meilleure à la pire : `act` est appelée à chaque pas ; `bias` : ce qui attire ou éloigne le joueur d'un dessin
local USAGES: { [string]: { any } } = {
	sign = {
		{
			name = "pots vides, et il reste dans le cercle",
			stays = true,
			act = function(tools, sim, player, mode: string)
				local isEmpty = player.wallet.Ink <= tools.Wallet.capacity(player.wallet) * 0.2
				return mode == "paint" and isEmpty and isOn(player, -8) and use(tools, sim, player, "sign")
			end,
		},
		{
			name = "pots vides, puis il peint où il veut",
			act = function(tools, sim, player, mode: string)
				local isEmpty = player.wallet.Ink <= tools.Wallet.capacity(player.wallet) * 0.2
				return mode == "paint" and isEmpty and isOn(player, -8) and use(tools, sim, player, "sign")
			end,
		},
		{
			name = "pots pleins aux trois quarts",
			act = function(tools, sim, player, mode: string)
				local isFull = player.wallet.Ink >= tools.Wallet.capacity(player.wallet) * 0.75
				return mode == "paint" and isFull and isOn(player, -8) and use(tools, sim, player, "sign")
			end,
		},
	},
	stencil = {
		{
			name = "pour finir une quête : il copie le dessin demandé",
			isHunt = true,
			act = function(tools, sim, player, mode: string, field: string)
				local last = player.pocket.last
				local isRight = last ~= nil and last.kind == HUNTS[field].kind and player.page.stencil == nil
				local isOver = tools.result.found >= HUNTS[field].count
				return mode == "paint" and isRight and not isOver and use(tools, sim, player, "stencil")
			end,
		},
		{
			name = "sans raison, sur le premier dessin venu",
			act = function(tools, sim, player, mode: string)
				return mode == "paint" and player.page.stencil == nil and use(tools, sim, player, "stencil")
			end,
		},
	},
	mustache = {
		{
			name = "pots presque vides : il finit le combat",
			act = function(tools, sim, player, mode: string)
				local isEmpty = player.wallet.Ink <= tools.Wallet.capacity(player.wallet) * 0.4
				return mode == "paint" and isEmpty and use(tools, sim, player, "mustache")
			end,
		},
		{
			name = "dès qu'un monstre est là",
			act = function(tools, sim, player, mode: string)
				return mode == "paint" and use(tools, sim, player, "mustache")
			end,
		},
	},
}

-- Réglages à essayer, donnés sur la ligne de commande : { objet, nom, valeur } ; et le seul usage à jouer, s'il est dit
local trials, onlyUsage = {}, nil
for _, word in process.args do
	local id, name, value = string.match(word, "^(%a+)%.(%a+)=([%d%.]+)$")
	if id then
		table.insert(trials, { id = id, name = name, value = tonumber(value) })
	end
	onlyUsage = tonumber(string.match(word, "^usage=(%d+)$")) or onlyUsage
end

-- Ce que joue un processus fils : un objet, un profil
local object, profile = process.args[2], PROFILES[process.args[3] or ""]

-- Cette méthode permet de jouer une partie ; `usage` : une entrée de USAGES, nil : sans l'objet. Renvoie ce qu'elle a rapporté et ce qui s'y est passé.
local function play(seed: number, fieldId: string, usage: any)
	local loader = Loader.new()
	local tools: any = {
		Pocket = loader:require("src/server/Pocket"),
		Wallet = loader:require("src/server/Wallet"),
		Data = loader:require("src/shared/Pocket"),
	}
	local field = table.clone(loader:require("src/shared/Fields").find(fieldId))
	field.zone = nil
	local hunt = HUNTS[fieldId]
	local me: any, clock = nil, 0
	-- `angry` : monstres à moustache battus ; les autres moustaches sont rendues, donc pas dépensées
	local result: any = { uses = 0, direct = 0, found = 0, angry = 0 }
	local Species = loader:require("src/shared/Species")
	tools.result = result
	for _, trial in trials do
		assert(tools.Data[trial.id][trial.name], trial.name)
		tools.Data[trial.id][trial.name] = trial.value
	end
	local log = Bot.play(loader, MINUTES, {
		seed = seed * 97,
		hesitation = 3,
		lost = 0.7,
		fields = { field },
		gear = profile.gear,
		-- À la chasse, avec ou sans pochoir, il va d'abord aux dessins demandés
		bias = function(item)
			if object == "stencil" and hunt and item.kind == hunt.kind then
				return -60
			end
			local sign = me and me.pocket.sign
			local isStaying = usage and usage.stays and sign and clock < sign.untilAt
			local isOut = isStaying and (item.x - sign.x) ^ 2 + (item.z - sign.z) ^ 2 > tools.Data.sign.radius ^ 2
			return if isOut then 80 else 0
		end,
		tune = function(own)
			local Sim = own:require("src/server/Sim")
			local emit = Sim.emit
			Sim.emit = function(sim, event)
				emit(sim, event)
				if event.angry then
					local coins, ink = Species.loot(Species.BY_ID[event.monster], event.level)
					result.angry += 1
					result.direct += coins + ink
				end
				if event.type ~= "pop" or not event.kind and not event.times then
					return
				end
				if hunt and event.kind == hunt.kind then
					result.found += 1
					if result.found == hunt.count then
						result.foundAt = sim.now
					end
				end
				if event.times then
					-- Ce qui est entré dans les pots grâce au panneau : le reste y serait entré à x2
					local player = sim.players[event.playerId]
					local plain = event.ink * 2 / event.times
					if event.full then
						plain = math.min(event.ink, player.page:worth(player.page.items[event.index]) * 2)
					end
					result.direct += event.ink - plain
				end
			end
		end,
		onStep = function(sim, player, mode: string)
			me, clock = player, sim.now
			if usage and usage.act(tools, sim, player, mode, fieldId) then
				result.uses += 1
			end
		end,
	})
	local fights = log.stats.monsters
	result.income = log.income / 1
	result.beaten, result.fought, result.hits = fights.beaten, fights.fought, fights.hits
	result.left, result.boulettes = fights.left, fights.boulettes
	return result
end

-- Cette méthode permet de résumer une série : moyenne et erreur type.
local function mean(list: { number }): (number, number)
	local sum, square = 0, 0
	for _, value in list do
		sum += value
	end
	local middle = sum / #list
	for _, value in list do
		square += (value - middle) ^ 2
	end
	return middle, if #list > 1 then math.sqrt(square / (#list - 1) / #list) else 0
end

if process.args[1] == "one" then
	-- Une graine, toutes les pages et tous les usages de cet objet, en JSON
	local seed, rows = tonumber(process.args[4]) :: number, {}
	for _, fieldId in profile.pages[object] do
		local without = play(seed, fieldId, nil)
		for order, usage in USAGES[object] do
			if onlyUsage and order ~= onlyUsage then
				continue
			end
			table.insert(rows, { field = fieldId, order = order, with = play(seed, fieldId, usage), without = without })
		end
	end
	print("@@" .. serde.encode("json", rows))
	return
end

local wantedObject, wantedProfile, count, jobs = nil, nil, 6, 2
for _, word in process.args do
	wantedObject = if USAGES[word] then word else wantedObject
	wantedProfile = if PROFILES[word] then word else wantedProfile
	count = tonumber(string.match(word, "^seeds=(%d+)$")) or count
	jobs = tonumber(string.match(word, "^jobs=(%d+)$")) or jobs
end

-- Les parties à jouer, puis leurs résultats rangés par objet, profil, page et usage
local queue, groups, names = {}, {}, {}
for _, id in { "sign", "stencil", "mustache" } do
	for _, name in { "1h", "2h", "weak" } do
		local isWanted = (not wantedObject or wantedObject == id) and (not wantedProfile or wantedProfile == name)
		for seed = 1, if isWanted and PROFILES[name].pages[id] then count else 0 do
			table.insert(queue, { object = id, profile = name, seed = seed })
		end
	end
end
local at, running = 0, 0
for _ = 1, jobs do
	running += 1
	task.spawn(function()
		while at < #queue do
			at += 1
			local job = queue[at]
			local args = { "run", "tools/pocket.luau", "one", job.object, job.profile, tostring(job.seed) }
			for _, word in process.args do
				if string.find(word, "=", 1, true) then
					table.insert(args, word)
				end
			end
			local done = process.exec("lune", args)
			local text = string.match(done.stdout, "@@([^\r\n]+)")
			if not text then
				error(`{job.object} {job.profile} graine {job.seed} : {done.stderr}`)
			end
			for _, row in serde.decode("json", text) do
				local usage = USAGES[job.object][row.order].name
				local key = `{job.object} | {job.profile} | {row.field} | {usage}`
				if not groups[key] then
					groups[key] = { object = job.object, field = row.field, rows = {} }
					table.insert(names, key)
				end
				table.insert(groups[key].rows, row)
			end
		end
		running -= 1
	end)
end
while running > 0 do
	task.wait(0.2)
end
table.sort(names)

-- Cette méthode permet de moyenner une mesure sur toutes les graines d'un groupe ; `read` la lit dans une ligne, nil : elle ne compte pas.
local function average(rows, read: (any) -> number?): (number, number, number)
	local list = {}
	for _, row in rows do
		table.insert(list, read(row))
	end
	local middle, error = mean(list)
	return middle, error, #list
end

for _, key in names do
	local group = groups[key]
	local rows = group.rows
	local rate = average(rows, function(row)
		return row.without.income / (MINUTES * 60)
	end)
	local uses = average(rows, function(row)
		return row.with.uses
	end)
	local gain, wide = average(rows, function(row)
		return (row.with.income - row.without.income) / math.max(row.with.uses, 1)
	end)
	local direct = average(rows, function(row)
		return row.with.direct / math.max(row.with.uses, 1)
	end)
	print(
		string.format(
			"%s\n  %.1f usages ; par usage : %+.0f ± %.0f pièces, soit %+.0f s de travail%s",
			key,
			uses,
			gain,
			wide,
			gain / rate,
			if group.object == "sign" then string.format(" ; entré dans les pots grâce à lui : %.0f", direct) else ""
		)
	)
	if group.object == "stencil" then
		local plain = average(rows, function(row)
			return row.without.foundAt
		end)
		local saved, error, seen = average(rows, function(row)
			return if row.with.foundAt and row.without.foundAt then row.without.foundAt - row.with.foundAt else nil
		end)
		local hunt = HUNTS[group.field]
		print(
			string.format(
				"  %d %s : %.0f s sans, %+.0f ± %.0f s gagnées (%d parties)",
				hunt.count,
				hunt.kind,
				plain,
				saved,
				error,
				seen
			)
		)
	elseif group.object == "mustache" then
		local spent = average(rows, function(row)
			return row.with.angry
		end)
		local loot = average(rows, function(row)
			return row.with.direct
		end)
		print(
			string.format(
				"  %.1f moustaches dépensées ; jetons en plus : %.0f pièces chacune, soit %.0f s de travail",
				spent,
				loot / math.max(spent, 0.01),
				loot / math.max(spent, 0.01) / rate
			)
		)
		for _, side in { "without", "with" } do
			-- Cette méthode permet de moyenner un relevé des combats, de ce côté.
			local function tell(name: string): number
				return (average(rows, function(row)
					return row[side][name]
				end))
			end
			local beaten = math.max(tell("beaten"), 0.01)
			print(
				string.format(
					"  %s : %.1f battus, %.1f repartis, %.1f s par combat, %.1f coups reçus par combat, %.2f boulettes",
					if side == "with" then "avec" else "sans",
					beaten,
					tell("left"),
					tell("fought") / beaten,
					tell("hits") / beaten,
					tell("boulettes")
				)
			)
		end
	end
end
