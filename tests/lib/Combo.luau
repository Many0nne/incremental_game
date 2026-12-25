-- Banc d'essai des combinaisons (docs/design/equilibrage.md, « Ce qu'un coup n'a pas le droit de faire ») : une équipe joue sur une page, s'arrête
-- net de temps en temps, et l'on regarde si le jeu continue sans elle. Sert à tools/combos.luau et à Combos.spec.
--
-- Une partie (`job`) : { stage = "40min" | "3h", field = page, team = { ids }, movers = { ids } ou nil (tous), extra = nom d'EXTRAS, seed, minutes }.
local Bot = require("./Bot")
local Deep = require("./Deep")
local Tour = require("./Tour")

local Combo = {}

-- Équipement à deux moments du jeu ; `profile` : raretés de l'équipe entière, crayon, feutre, aquarelle, néon
Combo.STAGES = {
	["40min"] = {
		size = 7,
		gear = { brush = 2, notch = 4, pot = 5, page = 10 },
		play = { hesitation = 3, lost = 0.7 },
		profile = { 2, 2, 2, 1 },
	},
	["3h"] = { size = 11, gear = { brush = 3, notch = 4, pot = 8, page = 25 }, play = {}, profile = { 3, 3, 3, 2 } },
} :: { [string]: any }

-- Une page par zone : là où l'on passe son temps, et les plus petites, où tout s'enchaîne le plus
Combo.FIELDS = { "first", "skatepark", "quay", "bigtop", "ghosts", "hill", "tongue" }

-- CE QUI S'AJOUTE À UNE ÉQUIPE. Un objet de plus dans le jeu = une entrée ici, puis `lune run tools/combos.luau paires 3h first <nom>`.
--   given : décors déjà coloriés ; city : étages finis dans la cité du ciel ; hasMonsters : les monstres de la page sont là ;
--   step(sim, player, isPlaying, dt) : appelée à chaque pas ; c'est là qu'on pose ou lance l'objet, comme le ferait un joueur qui en abuse. `isPlaying` :
--   faux pendant les pauses, où il ne touche à rien.
Combo.EXTRAS = {
	rien = {},
	decor = { given = { "truck", "speakers", "tower" } },
	-- Les mêmes, avec les monstres de la page : la troupe se bat, et fait ses coups, même pendant les pauses du joueur
	monstre = { given = { "truck", "speakers", "tower" }, hasMonsters = true },
	-- La cité du ciel au plafond : troupe + 25 %, un dessin doré sur sept (Balance.city) ; avec tout ce qui précède
	cite = { given = { "truck", "speakers", "tower" }, hasMonsters = true, city = { mill = 2, light = 2 } },
	-- La même sans monstres : dans la cité, un Kite Bully met KO en une vingtaine de secondes qui ne bouge plus, et la fin de la pause n'est plus jugée
	calme = { given = { "truck", "speakers", "tower" }, city = { mill = 2, light = 2 } },
} :: { [string]: any }

-- La poche de Smudge (shared/Pocket), jamais vide : le joueur se sert de chaque objet dès qu'il le peut, tant qu'il joue. Grands décors compris, pour le
-- pire cas ; "poche" : les trois à la fois
for name, items in
	{
		panneau = { "sign" },
		pochoir = { "stencil" },
		moustache = { "mustache" },
		poche = { "sign", "stencil", "mustache" },
	}
do
	Combo.EXTRAS[name] = {
		given = Combo.EXTRAS.decor.given,
		hasMonsters = table.find(items, "mustache") ~= nil,
		step = function(sim, player, isPlaying: boolean)
			local pocket = player.pocket
			for _, id in if isPlaying and sim.now >= player.nextAskAt then items else {} do
				local isReady = if id == "sign"
					then pocket.signWait <= 0
					elseif id == "stencil" then player.page.stencil == nil and pocket.last ~= nil
					else true
				if isReady then
					pocket.items[id] = 1
					if sim:request(player.id, "pocket", id) then
						player.stats.pocket = (player.stats.pocket or 0) + 1
						break
					end
					player.nextAskAt = sim.now
				end
			end
		end,
	}
end

-- LIMITES. Au-delà de l'une d'elles, la combinaison joue à la place du joueur, ou écrase les autres
Combo.LIMITS = {
	-- Secondes après son dernier geste où un coup ou une averse peut encore finir un dessin : la main du joueur (Balance.page.handSeconds), puis une
	-- averse entière
	tail = 15,
	-- Entre 15 et 30 s après ce geste, dessins finis face à la troupe au repos : on en compte si peu qu'un ou deux de plus doublent la valeur
	rush = 3,
	-- Part du temps sous boombox, et à x3, en % : 35 et 20 visés dans une partie sans arrêt (tools/seul.luau). Ici, chaque pause efface un calme
	party = 38,
	full = 25,
	-- Part du temps sous le cri de Zippy : 6 s, puis autant de souffle au moins
	hasty = 50,
	-- Pièces qui ne viennent ni de la cuve, ni d'une page tournée, ni d'un monstre, ni de la baleine
	outside = 0,
	-- Ce que gagne en dix minutes un joueur qui ne bouge plus, face au même joueur actif. Il ne va pas verser : ses pots pleins l'arrêtent.
	-- Se juge sur une équipe entière : les compagnons d'une paire n'ont pas de coup, le joueur actif y gagne moins qu'en vrai
	still = 0.35,
	-- Revenu face à la médiane des équipes de même taille et de mêmes raretés
	power = 2,
}

-- Il joue `EVERY` secondes, puis s'arrête `LASTS` secondes. Jouer trop peu fausserait la part de boombox : chaque pause efface un calme
local EVERY, LASTS = 110, 60
-- Il n'est « immobile » qu'une fois ses derniers gestes digérés
local CALM_AFTER = 30
local STILL_MINUTES = 10
-- Pauses qu'il faut au moins pour juger une partie de neuf minutes
local PAUSES = 2

-- Cette méthode permet de compter les pièces de la cuve, pour repérer celles qui viendraient d'ailleurs ; le module est figé, Sim en reçoit une copie.
local function countPours(loader, add: (number) -> ())
	local Wallet = loader:require("src/server/Wallet")
	loader.cache["src/server/Wallet.luau"] = setmetatable({
		pour = function(...)
			local coins = Wallet.pour(...)
			add(coins)
			return coins
		end,
	}, { __index = Wallet })
end

-- Cette méthode permet de jouer une partie et d'en relever ce que jugent les limites.
function Combo.play(job)
	local loader = Deep.new()
	if not loader:require("src/shared/Fields").find(job.field) or table.find(job.team, "flash") then
		-- Une page de la cité du ciel, ou son gribouillis
		loader = Deep.city()
	end
	local isSky = loader:require("src/shared/Sky").isOn()
	local stage, extra = Combo.STAGES[job.stage], Combo.EXTRAS[job.extra or "rien"]
	assert(stage and extra, `moment ou ajout inconnu : {job.stage}, {job.extra}`)
	local list = loader:require("src/server/Moves").LIST
	for id in table.clone(list) do
		if job.movers and not table.find(job.movers, id) then
			list[id] = nil
		end
	end
	local field = loader:require("src/shared/Fields").find(job.field)
	local options: any = table.clone(stage.play)
	options.gear = table.clone(stage.gear)
	options.gear.team = job.team
	-- Sans grand dessin, une page ne se tourne pas : elle reste au premier niveau
	options.gear.page = if field.big then options.gear.page else 1
	options.fields, options.seed = { field }, (job.seed or 1) * 97
	options.monsters = if extra.hasMonsters then nil else "none"
	options.city = extra.city and table.clone(extra.city) or {}
	if isSky then
		-- Sans le haricot, rien ne se peint là-haut ; ni sur la terrasse, sans le château
		options.city.bean, options.city.castle = 3, 6
	end
	if field.zone == "sky" then
		-- Il va vider ses pots par les vrais chemins de la cité, et revient toujours sur cette page. À la cour, sans cuve, il peint le château : à partir du
		-- deuxième étage, pour que l'avion l'y ramène s'il en est chassé
		local isCourt = job.field == "court"
		options.city.castle = if isCourt then 1 else 6
		options.tour = {
			make = Tour.new,
			order = if isCourt then { "castle", "castle", "castle", "castle", "castle" } else {},
			home = job.field,
		}
	end
	options.given, options.rests = extra.given, { every = EVERY, lasts = LASTS }
	-- Le pire cas : il cherche les boombox
	options.seeks, options.shares = "boombox", true

	local known, since, isHooked = 0, 0, false
	countPours(loader, function(coins)
		known += coins
	end)
	-- Encre des couches posées, à l'instant où elles le sont : une grande zone n'est payée qu'à la fin, parfois en pleine pause
	local laid = 0
	local Page = loader:require("src/server/Page")
	local paint = Page.paint
	Page.paint = function(self, index: number, ...)
		local had = self.items[index].painted
		local ink, double = paint(self, index, ...)
		laid += (self.items[index].painted - had) * self.inkPerWork
		return ink, double
	end
	local tail, last, rests = 0, 0, 0
	-- Qui a fini le dernier dessin trop tard, pour le retrouver
	local tailBy, lastBy = "", ""
	-- Dessins finis de 15 à 30 s après le dernier geste, puis de 30 s à la fin de la pause
	local rush, calm = 0, 0
	local onPage, party, full = 0, 0, 0
	-- Part du temps sous le cri de Zippy
	local hasty = 0
	local activeSeconds, activeInk, stillSeconds, stillInk = 0, 0, 0, 0
	local laidBefore = 0
	local bonus, paid, bonusBefore = 0, 0, 0
	options.onStep = function(sim, player, mode, dt)
		-- Cette fonction rend l'encre payée depuis le début, débordée comprise : pendant une pause, il ne va pas vider ses pots
		local function earned(): number
			local ink = player.stats.ink
			return ink.brush + ink.scribble + ink.rain + ink.move + player.stats.lost
		end
		if not isHooked then
			isHooked = true
			paid = earned()
			local emit = sim.emit
			sim.emit = function(self, event)
				-- Un dessin fini paie son travail, déjà compté couche par couche ; le reste (double, triple) est un gain de cet instant
				if event.type == "pop" and event.index then
					local page = player.page
					bonus += earned() - paid - page:worth(page.items[event.index])
				end
				paid = if event.type == "pop" or event.type == "turn" then earned() else paid
				if event.type == "turn" then
					known += event.coins
				elseif event.type == "clip" then
					-- Une cachette sur son chemin : ses pièces sont voulues
					known += (event.coins or 0) * loader:require("src/shared/Balance").testCoinMultiplier
				elseif event.type == "pop" and since > Combo.LIMITS.tail then
					rush += if since <= CALM_AFTER then 1 else 0
					calm += if since > CALM_AFTER then 1 else 0
				end
				if event.type == "pop" and since > 0 and (event.source == "rain" or event.source == "move") then
					last, lastBy = since, if event.source == "move" then "un coup" else "une averse"
				end
				emit(self, event)
			end
		end
		local isPlaying = mode ~= "rest"
		if isPlaying then
			if since > 0 then
				if last > tail then
					tail, tailBy = last, lastBy
				end
				last, since = 0, 0
			end
			activeSeconds += dt
			activeInk += laid - laidBefore + bonus - bonusBefore
			if player.page:covers(player.x, player.z, 6) then
				onPage += dt
				party += if player.beatStacks > 0 then dt else 0
				full += if player.beatStacks >= 3 then dt else 0
				hasty += if sim.now < player.hasteUntil then dt else 0
			end
		else
			rests += if since == 0 then 1 else 0
			since += dt
			stillSeconds += if since > CALM_AFTER then dt else 0
			stillInk += if since > CALM_AFTER then laid - laidBefore else 0
		end
		bonusBefore, laidBefore = bonus, laid
		if extra.step then
			extra.step(sim, player, isPlaying, dt)
		end
	end
	local log = Bot.play(loader, job.minutes or 9, options)
	-- Sans pause, « suite », « élan » et « immobile » vaudraient zéro et passeraient sans rien vérifier (#164)
	assert(rests >= PAUSES, `{job.field} : {rests} pause(s) seulement, le banc ne vérifie rien`)
	local income = activeInk / activeSeconds * 60
	-- Ses pots, feuilles de Buvard au complet
	local Balance = loader:require("src/shared/Balance")
	local sheets = Balance.moves.buvard
	local room = Balance.pots[stage.gear.pot].capacity * (1 + sheets.share * sheets.most)
	return {
		income = income,
		tail = math.max(tail, last),
		tailBy = if last > tail then lastBy else tailBy,
		-- Par pause et par tranche de 10 s, une de plus au repos : sur une grande page, la troupe n'en finit parfois aucun
		rush = rush / ((CALM_AFTER - Combo.LIMITS.tail) / 10) / (math.max(calm / 3, 0) + math.max(rests, 1) * 0.5),
		party = party / onPage * 100,
		full = full / onPage * 100,
		hasty = hasty / onPage * 100,
		-- Les jetons des monstres et de la baleine sont des pièces, et c'est voulu
		outside = math.round(log.player.wallet.Coins - known - log.stats.monsters.coins - log.stats.sneeze.coins),
		still = math.min(stillInk / math.max(stillSeconds, 1) * 60, room / STILL_MINUTES) / income,
		isWhole = job.movers == nil or #job.movers == #job.team,
		moves = log.stats.moves,
		pauses = rests,
		-- Objets de poche utilisés
		pocket = log.stats.pocket or 0,
	}
end

-- Cette méthode permet de juger le relevé d'une partie seule ; renvoie ce qui dépasse, en clair. `power` se juge entre équipes (Combo.powers).
function Combo.judge(row): { string }
	local limits, wrong = Combo.LIMITS, {}
	for _, name in { "tail", "rush", "party", "full", "hasty", "outside", "still" } do
		if row[name] > limits[name] and (name ~= "still" or row.isWhole) then
			local by = if name == "tail" then ` ({row.tailBy})` else ""
			table.insert(wrong, string.format("%s %.2f > %.2f%s", name, row[name], limits[name], by))
		end
	end
	return wrong
end

-- Cette méthode permet de connaître les raretés d'une liste de gribouillis, dans l'ordre : « 1123 ». Deux listes au même nom se comparent.
function Combo.raritiesOf(loader, ids: { string }): string
	local Characters = loader:require("src/shared/Characters")
	local ranks = loader:require("src/server/Collection").RANKS
	local list = {}
	for _, id in ids do
		table.insert(list, tostring(ranks[Characters.BY_ID[id].rarity]))
	end
	table.sort(list)
	return table.concat(list)
end

-- Cette méthode permet de rapporter chaque revenu à la médiane de ceux du même groupe : `groups[rang]` est le nom du groupe de la ligne.
function Combo.powers(rows: { any }, groups: { string }): { number }
	local lists: { [string]: { number } } = {}
	for index, row in rows do
		local group = groups[index]
		lists[group] = lists[group] or {}
		table.insert(lists[group], row.income)
	end
	for _, list in lists do
		table.sort(list)
	end
	local powers = {}
	for index, row in rows do
		local list = lists[groups[index]]
		powers[index] = row.income / list[math.ceil(#list / 2)]
	end
	return powers
end

-- Cette méthode permet de composer l'équipe d'un essai : ceux qu'on éprouve, puis toujours les mêmes compagnons, qui n'ont pas de coup.
function Combo.crew(ids: { string }, size: number): { string }
	local team = table.clone(ids)
	for _, other in
		{
			"blot",
			"zippy",
			"grumpf",
			"plume",
			"krok",
			"skwiz",
			"radin",
			"mine",
			"boucan",
			"tako",
			"piko",
			"buvard",
			"volt",
		}
	do
		if #team < size and not table.find(team, other) then
			table.insert(team, other)
		end
	end
	return team
end

return Combo
