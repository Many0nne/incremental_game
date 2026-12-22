-- Moteur de simulation : enchaîne récolte, retour à l'atelier et achats, sans dépendre de Roblox.
local sim = {}

-- Cette méthode permet de créer un générateur aléatoire reproductible lorsqu'on veut rejouer la même partie.
local function newRandom(seed: number): () -> number
	local state = seed * 7919 + 17
	return function()
		state = (state * 16807) % 2147483647
		return state / 2147483647
	end
end

-- Cette méthode permet d'obtenir le prix de la case numéro n lorsque la troupe compte n - 1 gribouillis.
function sim.slotCost(config, n: number): number
	local cost = config.slots.first
	for rank = 3, n do
		for _, step in config.slots.ratios do
			if rank <= step.upTo then
				cost *= step.ratio
				break
			end
		end
	end
	-- arrondi à deux chiffres significatifs, comme affiché en jeu
	local unit = 10 ^ math.max(0, math.floor(math.log10(cost)) - 1)
	return math.floor(cost / unit + 0.5) * unit
end

-- Cette méthode permet d'obtenir le prix d'un cran lorsque le pinceau numéro `brush` est tenu.
function sim.notchCost(config, brush: number, notch: number): number
	local low = math.max(config.notches.first, config.brushes[brush].cost)
	local high = if config.brushes[brush + 1] then config.brushes[brush + 1].cost else config.notches.after
	local cost = low * (high / low) ^ (notch / (config.notches.count + 1))
	local unit = 10 ^ math.max(0, math.floor(math.log10(cost)) - 1)
	return math.floor(cost / unit + 0.5) * unit
end

-- Cette méthode permet de trouver la meilleure page ouverte lorsqu'on connaît la taille de la troupe.
function sim.pageFor(config, count: number)
	local best = config.pages[1]
	for _, page in config.pages do
		if count >= page.need then
			best = page
		end
	end
	return best
end

-- Cette méthode permet de calculer les revenus au champ lorsque troupe, pinceau et page sont connus.
-- Une fleur touchée puis finie par la troupe compte double : le bonus vaut une fleur entière par fleur ainsi finie.
function sim.rates(config, state, profile)
	local page = sim.pageFor(config, state.count)
	local brush = config.brushes[state.brush]
	local touched = brush.cells / brush.every * (1 + config.notches.gain * state.notch) * profile.aim
	local brushLayers = touched * brush.hit
	local troopLayers = config.troop.base * state.power
	local left = page.layers - brush.hit
	local fresh = if left > 0 then math.min(touched, troopLayers / left) else 0
	local bubble = 1 + math.min(profile.bubble[3], profile.bubble[1] + profile.bubble[2] * state.count)
	local carriers = if state.count >= config.carriers.from
		then math.min(config.carriers.max, config.carriers.each * state.count / 4)
		else 0
	return {
		page = page,
		ink = (brushLayers + troopLayers + fresh * page.layers) * bubble * page.value,
		carriers = carriers,
		brushShare = brushLayers / (brushLayers + troopLayers + fresh * page.layers),
		freshShare = fresh * page.layers / (brushLayers + troopLayers + fresh * page.layers),
		-- la troupe ne finit qu'une partie des fleurs touchées : au-delà, elles sèchent
		wasted = if touched > 0 then 1 - fresh / touched else 0,
		flowers = (brushLayers + troopLayers) * bubble / page.layers,
	}
end

-- Cette méthode permet d'obtenir l'encre gagnée pendant `stay` secondes au champ lorsque les pots peuvent déborder.
local function harvest(rates, cap: number, stay: number): number
	local fill = cap / (rates.ink * (1 - rates.carriers))
	if stay <= fill then
		return rates.ink * stay
	end
	return rates.ink * fill + rates.ink * rates.carriers * (stay - fill)
end

-- Cette méthode permet d'estimer le revenu moyen par seconde lorsque les allers-retours sont compris.
function sim.income(config, state, profile): number
	local rates = sim.rates(config, state, profile)
	local cap = config.pots[state.pot].cap
	local stay = profile.stay or cap / (rates.ink * (1 - rates.carriers))
	return harvest(rates, cap, stay) * profile.quest / (stay + rates.page.walk + profile.stop)
end

-- Cette méthode permet de recalculer la force de la troupe lorsqu'un gribouillis change de niveau ou de rareté.
local function refresh(config, state)
	local power = 0
	for _, member in state.members do
		power += config.troop.power[member.rarity] * (1 + config.troop.perLevel * (member.level - 1))
	end
	state.power = power
	state.count = #state.members
end

-- Cette méthode permet de tirer une boulette lorsque le joueur en ouvre une (rareté, garantie, brillant).
local function roll(config, state): number
	local troop = config.troop
	local pick, rarity = state.random(), 1
	for index, odd in troop.odds do
		rarity = index
		pick -= odd
		if pick <= 0 then
			break
		end
	end
	state.pity += 1
	if rarity < 3 and state.pity >= troop.pity then
		rarity = 3
	end
	if rarity >= 3 then
		state.pity = 0
	end
	state.opened += 1
	if state.random() < troop.shiny then
		state.shiny += 1
		state.firstShiny = state.firstShiny or state.time
	end
	return rarity
end

-- Cette méthode permet de retrouver le gribouillis le plus faible lorsqu'une boulette peut le remplacer.
local function weakest(state)
	local worst = state.members[1]
	for _, member in state.members do
		if member.rarity < worst.rarity then
			worst = member
		end
	end
	return worst
end

-- Cette méthode permet de copier l'état utile lorsqu'on veut essayer un achat sans le faire.
local function preview(state, changes)
	local copy = { brush = state.brush, notch = state.notch, pot = state.pot, power = state.power, count = state.count }
	for key, value in changes do
		copy[key] = value
	end
	return copy
end

-- Cette méthode permet de lister les achats possibles lorsque le joueur est à l'atelier.
-- Chaque achat porte son prix, le gain attendu et l'action qui l'applique.
local function offers(config, state, profile)
	local list = {}
	local income = sim.income(config, state, profile)
	-- Cette méthode permet d'ajouter un achat lorsque son effet sur le revenu est connu.
	local function add(kind, label, cost, changes, apply, totalCost)
		local gain = sim.income(config, preview(state, changes), profile) - income
		local spent = totalCost or cost
		local score = if gain > 1e-9 then spent / income + spent / gain else math.huge
		table.insert(list, { kind = kind, label = label, cost = cost, score = score, apply = apply })
	end

	if state.count < config.troopMax then
		local average = state.power / state.count
		-- une case se juge seule, ou comme étape vers la page suivante
		local targets = { state.count + 1 }
		for _, page in config.pages do
			if page.need > state.count + 1 then
				table.insert(targets, page.need)
				break
			end
		end
		for _, target in targets do
			local total = 0
			for n = state.count + 1, target do
				total += sim.slotCost(config, n)
			end
			local power = state.power + average * 0.7 * (target - state.count)
			add("case", "case " .. (state.count + 1), sim.slotCost(config, state.count + 1), {
				count = target,
				power = power,
			}, function()
				table.insert(state.members, { rarity = roll(config, state), level = 1 })
			end, total)
		end
	end

	local nextBrush = config.brushes[state.brush + 1]
	if nextBrush then
		add("pinceau", nextBrush.name, nextBrush.cost, { brush = state.brush + 1, notch = 0 }, function()
			state.brush += 1
			state.notch = 0
		end)
	end
	if state.notch < config.notches.count then
		add("cran", "cran " .. (state.notch + 1), sim.notchCost(config, state.brush, state.notch + 1), {
			notch = state.notch + 1,
		}, function()
			state.notch += 1
		end)
	end
	local nextPot = config.pots[state.pot + 1]
	if nextPot then
		add("pots", "pots " .. (state.pot + 1), nextPot.cost, { pot = state.pot + 1 }, function()
			state.pot += 1
		end)
	end

	if config.rerolls ~= false and state.count >= 3 then
		local worst = weakest(state)
		local level = 1 + config.troop.perLevel * (worst.level - 1)
		local gain = 0
		for index, odd in config.troop.odds do
			gain += odd * math.max(0, config.troop.power[index] - config.troop.power[worst.rarity]) * level
		end
		add(
			"boulette",
			"boulette",
			sim.pageFor(config, state.count).boulette,
			{ power = state.power + gain },
			function()
				local rarity = roll(config, state)
				if rarity > worst.rarity then
					worst.rarity = rarity
				end
			end
		)
	end

	table.sort(list, function(a, b)
		return if a.score == b.score then a.cost < b.cost else a.score < b.score
	end)
	return list
end

-- Cette méthode permet de dépenser les paillettes lorsqu'il y en a assez pour le gribouillis le moins cher à nourrir.
local function feed(config, state)
	while true do
		local lowest = state.members[1]
		for _, member in state.members do
			if member.level < lowest.level then
				lowest = member
			end
		end
		local cost = config.troop.levelCost * config.troop.levelRatio ^ (lowest.level - 1)
		if state.glitter < cost then
			break
		end
		state.glitter -= cost
		lowest.level += 1
		state.fed += 1
	end
end

-- Cette méthode permet de jouer une partie entière lorsqu'on fournit les réglages, un profil et une durée limite (h).
-- `stopAt` arrête la partie à cette taille de troupe. Elle renvoie l'état final et le journal des achats, avec l'heure et la troupe au moment de l'achat.
function sim.play(config, profileName: string, hours: number, seed: number, stopAt: number?)
	local profile = config.profiles[profileName]
	local state = {
		time = 0,
		coins = 0,
		purse = 0,
		glitter = 0,
		members = { { rarity = 1, level = 1 } },
		brush = 1,
		notch = 0,
		pot = 1,
		pity = 0,
		opened = 0,
		shiny = 0,
		fed = 0,
		trips = 0,
		log = {},
		samples = {},
		reached = { [1] = 0 },
		random = newRandom(seed),
	}
	refresh(config, state)
	while state.time < hours * 3600 and not (stopAt and state.count >= stopAt) do
		local target = offers(config, state, profile)[1]
		local rates = sim.rates(config, state, profile)
		local cap = config.pots[state.pot].cap
		local stay = profile.stay
		if not stay then
			-- le joueur actif rentre pots pleins, ou dès que l'achat visé est payable (45 s de peinture au moins)
			local missing = math.max(0, (if target then target.cost else math.huge) - state.coins)
				/ (rates.ink * profile.quest)
			stay = math.min(cap / (rates.ink * (1 - rates.carriers)), math.max(45, missing))
		end
		local cycle = stay + rates.page.walk + profile.stop
		local earned = harvest(rates, cap, stay) * profile.quest
		local treat = if config.rerolls ~= false and state.count >= 3 then config.treat else 0
		state.coins += earned * (1 - treat)
		state.purse += earned * treat
		state.glitter += rates.page.glitter * profile.glitter * cycle / 3600
		state.time += cycle
		state.trips += 1
		table.insert(state.samples, {
			time = state.time,
			count = state.count,
			stay = stay,
			cycle = cycle,
			income = sim.income(config, state, profile) * 3600,
			rates = rates,
		})
		feed(config, state)
		refresh(config, state)
		while true do
			-- la réserve de boulettes d'abord, puis l'achat le plus rentable
			local list = offers(config, state, profile)
			local boulette
			for _, offer in list do
				if offer.kind == "boulette" then
					boulette = offer
				end
			end
			if boulette and state.purse >= boulette.cost then
				state.purse -= boulette.cost
				boulette.apply()
				refresh(config, state)
				table.insert(state.log, {
					time = state.time,
					kind = "boulette",
					label = "boulette",
					cost = boulette.cost,
					count = state.count,
				})
				continue
			end
			local best = list[1]
			if best == nil or best.cost > state.coins then
				break
			end
			state.coins -= best.cost
			best.apply()
			refresh(config, state)
			state.reached[state.count] = state.reached[state.count] or state.time
			table.insert(
				state.log,
				{ time = state.time, kind = best.kind, label = best.label, cost = best.cost, count = state.count }
			)
		end
	end
	return state
end

return sim
