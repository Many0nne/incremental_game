-- Cherche les combinaisons de gribouillis qui jouent à la place du joueur, avec les vraies règles (tests/lib/Combo : ce qu'on mesure, les limites, et
-- où ajouter un objet). À lancer pour tout nouveau gribouillis, coup ou objet. Depuis la racine :
--   lune run tools/combos.luau seuls <40min|3h> <page> [ajout]     chacun seul à faire son coup
--   lune run tools/combos.luau paires <40min|3h> <page> [ajout] [gribouillis,…] [graines]   toutes les paires ; ou seulement celles de ces
--     gribouillis, ou celles qu'on nomme (`boucan+meduz`) ; `graines` : parties par paire (1)
--   lune run tools/combos.luau equipes <40min|3h> <page> [ajout]   équipes entières, tous les coups : les plus prometteuses, et des ordinaires
-- `ajout` : une entrée de Combo.EXTRAS ("decor" par défaut : pizza, enceintes et château d'eau). Pages : celles de shared/Fields.
-- Sort en code 1 si une combinaison dépasse une limite. Au plus 6 processus (JOBS).
local process = require("@lune/process")

local Combo = require("../tests/lib/Combo")
local Deep = require("../tests/lib/Deep")
local Jobs = require("./lib/Jobs")

Jobs.reply(Combo.play)

local kind, stage, field = process.args[1], process.args[2] or "", process.args[3] or ""
local extra, wanted = process.args[4] or "decor", process.args[5] and string.split(process.args[5], ",")
local seeds = tonumber(process.args[6]) or 1
local loader = Deep.city()
local isKnown = Combo.STAGES[stage] and loader:require("src/shared/Fields").find(field) and Combo.EXTRAS[extra]
if not isKnown or not table.find({ "seuls", "paires", "equipes" }, kind) then
	print("lune run tools/combos.luau <seuls|paires|equipes> <40min|3h> <page> [ajout] [gribouillis]")
	process.exit(1)
end

local ids = {}
for _, character in loader:require("src/shared/Characters").LIST do
	table.insert(ids, character.id)
end
local size = Combo.STAGES[stage].size
local jobs, names, groups = {}, {}, {}

-- Cette méthode permet d'ajouter une partie : ceux qu'on éprouve (`movers`), et leur équipe.
local function add(movers: { string }, team: { string }, seed: number?)
	table.insert(jobs, { stage = stage, field = field, extra = extra, team = team, movers = movers, seed = seed or 1 })
	table.insert(names, table.concat(movers, " + "))
	table.insert(groups, Combo.raritiesOf(loader, movers))
end

-- Cette méthode permet de tirer une équipe aux raretés du moment (`profile`), en prenant chacun d'autant plus tôt que `scoreOf` est haut.
local function compose(scoreOf: (string) -> number): { string }
	local team = {}
	local order = table.clone(ids)
	table.sort(order, function(a, b)
		local one, two = scoreOf(a), scoreOf(b)
		return if one == two then a < b else one > two
	end)
	for rank, count in Combo.STAGES[stage].profile do
		local left = count
		for _, id in order do
			if left > 0 and Combo.raritiesOf(loader, { id }) == tostring(rank) then
				left -= 1
				table.insert(team, id)
			end
		end
	end
	return team
end

if kind == "seuls" then
	for _, id in ids do
		for seed = 1, 2 do
			add({ id }, Combo.crew({ id }, size), seed)
		end
	end
elseif kind == "paires" then
	for index, one in ids do
		for other = index + 1, #ids do
			local two = ids[other]
			local isWanted = not wanted
			for _, name in wanted or {} do
				isWanted = isWanted or name == one or name == two or name == `{one}+{two}` or name == `{two}+{one}`
			end
			for seed = 1, if isWanted then seeds else 0 do
				add({ one, two }, Combo.crew({ one, two }, size), seed)
			end
		end
	end
else
	-- D'abord ce que vaut chacun, puis les équipes bâties autour des meilleurs, et de quoi les comparer
	local alone = {}
	for _, id in ids do
		table.insert(
			alone,
			{ stage = stage, field = field, extra = extra, team = Combo.crew({ id }, size), movers = { id } }
		)
	end
	local force = {}
	for index, row in Jobs.playAll("tools/combos.luau", alone) do
		force[ids[index]] = row.income
	end
	local seen, draw = {}, 7
	for attempt = 1, 60 do
		-- Un hasard grandissant autour de la force : les premières équipes sont les plus fortes, les dernières quelconques
		local noise = {}
		for _, id in ids do
			draw = (draw * 1103515245 + 12345) % 2147483648
			noise[id] = draw / 2147483648
		end
		local spread = (attempt - 1) / 12
		local team = compose(function(id)
			return force[id] / force[ids[1]] + noise[id] * spread
		end)
		local key = table.concat(team, " ")
		if not seen[key] and #jobs < 16 then
			seen[key] = true
			add(team, team)
		end
	end
end

local rows = Jobs.playAll("tools/combos.luau", jobs)
local powers = Combo.powers(rows, groups)
local order, failures = {}, 0
for index in rows do
	order[index] = index
end
table.sort(order, function(a, b)
	return rows[a].income > rows[b].income
end)
print(`{kind}, {stage}, {field}, {extra} : {#rows} parties, les plus riches d'abord`)
print("encre/min  fois la médiane  immobile  suite (s)  élan  boombox  à x3")
for rank, index in order do
	local row, wrong = rows[index], Combo.judge(rows[index])
	if powers[index] > Combo.LIMITS.power then
		table.insert(wrong, string.format("power %.2f > %.2f", powers[index], Combo.LIMITS.power))
	end
	failures += if #wrong > 0 then 1 else 0
	if rank <= 8 or #wrong > 0 or kind ~= "paires" then
		print(
			string.format(
				"%7.0f  %6.2f  %5.0f %%  %5.1f  %5.2f  %3.0f %%  %3.0f %%  %s%s",
				row.income,
				powers[index],
				row.still * 100,
				row.tail,
				row.rush,
				row.party,
				row.full,
				names[index],
				if #wrong > 0 then "  <<< " .. table.concat(wrong, ", ") else ""
			)
		)
	end
end
print(`{failures} combinaison(s) au-delà d'une limite`)
process.exit(if failures > 0 then 1 else 0)
