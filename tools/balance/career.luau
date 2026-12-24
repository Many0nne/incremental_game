--!optimize 2
-- La partie entière autour de la page (field.luau) : trajets, achats, quêtes, boulettes, zones. `field` et `config` sont
-- passés en paramètres pour que les tests puissent les charger sans Roblox.
local career = {}

-- Cette méthode permet d'arrondir un prix à deux chiffres significatifs lorsqu'il est affiché en jeu.
local function round(cost: number): number
	local unit = 10 ^ math.max(0, math.floor(math.log10(cost)) - 1)
	return math.floor(cost / unit + 0.5) * unit
end

-- Cette méthode permet d'obtenir le prix de la case numéro n lorsque la troupe compte n - 1 gribouillis.
function career.caseCost(config, n: number): number
	local cost = config.cases.first
	for rank = 3, n do
		for _, step in config.cases.ratios do
			if rank <= step.upTo then
				cost *= step.ratio
				break
			end
		end
	end
	return round(cost)
end

-- Cette méthode permet d'obtenir le prix d'un cran lorsque le pinceau numéro `brush` est tenu.
function career.notchCost(config, brush: number, notch: number): number
	local low = math.max(config.notches.first, config.brushes[brush].cost)
	local following = config.brushes[brush + 1]
	local high = if following then following.cost else config.notches.after
	return round(low * (high / low) ^ (notch / (config.notches.count + 1)))
end

-- Cette méthode permet d'obtenir le prix de la prochaine boulette d'une zone lorsque `bought` y ont déjà été achetées.
function career.boulettePrice(config, zone: number, bought: number): number
	local rules = config.collection.price
	local first = config.zones[zone].boulette
	return round(math.min(first * rules.ratio ^ bought, first * rules.cap))
end

-- Cette méthode permet de tirer une boulette lorsque le joueur en ouvre une ; `gift` : "feutre" ou "nouveau" garantissent
-- un gribouillis absent du carnet. Renvoie le personnage, et vrai s'il est nouveau.
function career.draw(config, book, random, zone: number, gift: string?)
	local rules = config.collection
	local pick, rarity = random(), #rules.odds
	for index, odd in rules.odds do
		pick -= odd
		if pick <= 0 then
			rarity = index
			break
		end
	end
	if gift == "feutre" then
		rarity = 2
	end
	if rarity < 3 and book.pity + 1 >= rules.pity then
		rarity = 3
	end
	-- Cette méthode permet de lister les gribouillis de la zone et de la rareté tirée, absents seulement si `missing`.
	local function pool(rank: number, missing: boolean)
		local list = {}
		for _, character in config.characters do
			if character.zone == zone and character.rarity == rank and not (missing and book.owned[character.id]) then
				table.insert(list, character)
			end
		end
		return list
	end
	local list = pool(rarity, gift ~= nil)
	if gift and #list == 0 then
		-- Rareté complète : la suivante, sinon la précédente
		for _, rank in { rarity + 1, rarity + 2, rarity + 3, rarity - 1, rarity - 2, rarity - 3 } do
			if rank >= 1 and rank <= #rules.odds then
				list = pool(rank, true)
				if #list > 0 then
					rarity = rank
					break
				end
			end
		end
		if #list == 0 then
			list = pool(rarity, false)
		end
	end
	book.pity = if rarity >= 3 then 0 else book.pity + 1
	book.opened += 1
	local character = list[math.floor(random() * #list) + 1]
	local entry = book.owned[character.id]
	if not entry then
		book.owned[character.id] = { character = character, copies = 0, stars = 0 }
		book.count += 1
		return character, true
	end
	entry.copies += 1
	if rules.stars[entry.stars + 1] and entry.copies >= rules.stars[entry.stars + 1] then
		entry.stars += 1
	elseif entry.stars >= #rules.stars then
		book.surplus += 1
	end
	return character, false
end

-- Cette méthode permet de recomposer la troupe lorsqu'une case, un gribouillis ou une étoile arrive : les plus rares
-- d'abord, puis les plus étoilés.
local function compose(field, g, book)
	local list = {}
	for _, entry in book.owned do
		table.insert(list, entry)
	end
	table.sort(list, function(a, b)
		if a.character.rarity ~= b.character.rarity then
			return a.character.rarity > b.character.rarity
		elseif a.stars ~= b.stars then
			return a.stars > b.stars
		end
		return a.character.id < b.character.id
	end)
	for _, scribble in g.troop do
		if scribble.target then
			scribble.target.claims -= 1
		end
	end
	table.clear(g.troop)
	for index = 1, math.min(book.cases, #list) do
		field.join(g, list[index].character, list[index].stars)
	end
end

-- Cette méthode permet de laisser passer du temps lorsque le joueur n'est pas sur la page.
local function absent(field, g, seconds: number)
	local dt = g.config.dt
	for _ = 1, math.ceil(seconds / dt) do
		field.step(g, dt, false)
	end
end

-- Cette méthode permet de poser un équipement fixe lorsqu'on mesure un revenu ; `gear` : brush, notch, pot, zone, page, team
-- (identifiants), neutral (coups coupés, sauf pour `only`).
local function equip(field, config, g, gear)
	g.brush, g.notch, g.pot = gear.brush, gear.notch or 0, gear.pot
	g.zone, g.page = gear.zone or 1, gear.page or 1
	g.dominant = gear.dominant
	g.nextEraser = if gear.erasers then 0 else math.huge
	field.layout(g)
	for _, id in gear.team do
		for _, character in config.characters do
			if character.id == id then
				field.join(g, character, gear.stars or 0)
				local scribble = g.troop[#g.troop]
				if gear.neutral and gear.only ~= id then
					scribble.coup = nil
				end
			end
		end
	end
end

-- Cette méthode permet de mesurer un revenu à équipement constant, trajets compris, lorsqu'on compare deux réglages.
-- Renvoie les pièces par minute, puis la partie (statistiques, durée des trajets).
function career.rate(field, config, profileName: string, gear, minutes: number, seed: number): (number, any)
	local profile = config.profiles[profileName]
	local g = field.new(config, profile, seed)
	equip(field, config, g, gear)
	g.x, g.z = 0, 6
	local dt, trips, away = config.dt, 0, 0
	local value = config.zones[g.zone].value
	while g.now < minutes * 60 do
		field.stepPainter(g, dt)
		if field.step(g, dt, true) and gear.hold then
			g.page = gear.page
			field.layout(g)
		end
		if g.ink >= field.capacity(g) * 0.999 then
			local shop = config.places.workshop
			local walk = math.sqrt((shop.x - g.x) ^ 2 + (shop.z - g.z) ^ 2) / config.mesures.walkSpeed
			local spent = walk
				+ config.pourSeconds
				+ config.returnSeconds
				+ config.mesures.tripExtra
				+ profile.hesitation * 2
			absent(field, g, spent)
			trips += 1
			away += spent
			g.coins += g.ink * value
			g.ink, g.sheets = 0, 0
			if profile.idle then
				g.x, g.z = 0, 6
			else
				g.x, g.z = config.places.spawn.x, config.places.spawn.z
			end
			g.target = nil
		end
	end
	g.trips, g.awayTime = trips, away
	return (g.coins + g.direct + g.ink * value) / (g.now / 60), g
end

-- Cette méthode permet de jouer une partie entière lorsqu'on fournit les réglages, un profil, une durée (h) et une graine.
-- Renvoie le journal (achats, quêtes, nouveaux, zones) et l'état final.
function career.play(field, config, profileName: string, hours: number, seed: number)
	local profile = config.profiles[profileName]
	local g = field.new(config, profile, seed)
	local places, measures = config.places, config.mesures
	local dt = config.dt
	local book = { owned = {}, count = 0, cases = 1, pity = 0, opened = 0, surplus = 0, bought = {} }
	local c = {
		g = g,
		book = book,
		log = {},
		samples = {},
		purse = 0,
		quest = 1,
		progress = nil,
		bus = false,
		trips = 0,
		away = 0,
		earned = 0,
		boulettes = false,
		nextBig = config.bigEraser and config.bigEraser.first or math.huge,
	}

	-- Cette méthode permet de noter une nouveauté lorsqu'elle se voit à l'écran.
	local function note(kind: string, label: string, cost: number?)
		table.insert(c.log, {
			time = g.now,
			kind = kind,
			label = label,
			cost = cost,
			cases = book.cases,
			count = book.count,
			zone = g.zone,
			pages = g.stats.pages,
		})
	end
	-- Cette méthode permet de quitter la page pendant un temps donné lorsqu'on va à l'atelier ou voir un personnage.
	local function leave(seconds: number)
		c.away += seconds
		absent(field, g, seconds)
		g.target = nil
	end
	-- Cette méthode permet d'ajouter des pièces gagnées lorsqu'elles arrivent, en gardant la part des boulettes.
	local function earn(coins: number)
		c.earned += coins
		local treat = if c.boulettes then config.collection.treat else 0
		c.purse += coins * treat
		g.coins += coins * (1 - treat)
	end
	-- Cette méthode permet d'ouvrir une boulette, offerte ou achetée, et de noter ce qui en sort.
	local function open(gift: string?, zone: number?)
		leave(config.collection.openSeconds)
		local character, isNew = career.draw(config, book, g.random, zone or g.zone, gift)
		compose(field, g, book)
		note(if isNew then "nouveau" else "doublon", character.id, nil)
		if not isNew and book.owned[character.id].stars >= #config.collection.stars and not gift then
			c.purse += (c.lastPrice or 0) * config.collection.refund
		end
	end
	-- Cette méthode permet de donner sa place au n-ième gribouillis imposé lorsque sa case est achetée.
	local function welcome(index: number)
		local character = config.characters[index]
		if not book.owned[character.id] then
			book.owned[character.id] = { character = character, copies = 0, stars = 0 }
			book.count += 1
		end
	end
	welcome(1)
	compose(field, g, book)

	-- Cette méthode permet de lister l'achat courant le moins cher lorsque le joueur vise ou se tient à l'atelier.
	local function cheapest()
		local best
		-- Cette méthode permet de retenir une offre lorsqu'elle est la moins chère.
		local function offer(kind: string, label: string, cost: number)
			if not best or cost < best.cost then
				best = { kind = kind, label = label, cost = cost }
			end
		end
		local pot = config.pots[g.pot + 1]
		if pot then
			offer("pots", `pots {g.pot + 1}`, pot.cost)
		end
		local brush = config.brushes[g.brush + 1]
		if brush then
			offer("pinceau", brush.name, brush.cost)
		end
		if g.notch < config.notches.count then
			offer("cran", `cran {g.notch + 1}`, career.notchCost(config, g.brush, g.notch + 1))
		end
		if book.cases < config.cases.max and (book.cases < 4 or book.count > book.cases) then
			offer("case", `case {book.cases + 1}`, career.caseCost(config, book.cases + 1))
		end
		return best
	end

	-- Cette méthode permet de choisir le distributeur du joueur : le moins cher où il manque un gribouillis, sinon celui de
	-- la zone. Renvoie le prix et la zone.
	local function dispenser(): (number, number)
		local bestPrice, bestZone = nil, nil
		for zone = 1, g.zone do
			local missing = false
			for _, character in config.characters do
				if character.zone == zone and not book.owned[character.id] then
					missing = true
					break
				end
			end
			local price = career.boulettePrice(config, zone, book.bought[zone] or 0)
			if missing and (not bestPrice or price < bestPrice) then
				bestPrice, bestZone = price, zone
			end
		end
		if bestPrice then
			return bestPrice, bestZone
		end
		return career.boulettePrice(config, g.zone, book.bought[g.zone] or 0), g.zone
	end

	-- Cette méthode permet de tout acheter à l'atelier lorsque les pièces suffisent.
	local function shop()
		while true do
			local item = cheapest()
			if not item or item.cost > g.coins then
				break
			end
			leave(measures.shopSeconds + profile.hesitation)
			g.coins -= item.cost
			if item.kind == "pots" then
				g.pot += 1
			elseif item.kind == "pinceau" then
				g.brush += 1
				g.notch = 0
			elseif item.kind == "cran" then
				g.notch += 1
			else
				book.cases += 1
				if book.cases <= 4 then
					welcome(book.cases)
				end
				compose(field, g, book)
			end
			note(item.kind, item.label, item.cost)
		end
		while c.boulettes do
			local price, zone = dispenser()
			if c.purse < price then
				break
			end
			c.purse -= price
			c.lastPrice = price
			book.bought[zone] = (book.bought[zone] or 0) + 1
			open(nil, zone)
		end
	end

	-- Cette méthode permet de vider les pots lorsqu'ils sont pleins ou qu'un achat est payable : au bus s'il suffit, sinon à
	-- l'atelier, où l'on achète.
	local function trip(wanted)
		local value = config.zones[g.zone].value
		local worth = g.coins + g.ink * value * (if c.boulettes then 1 - config.collection.treat else 1)
		local place = places.workshop
		local buying = (wanted and worth >= wanted.cost) or (c.boulettes and c.purse >= dispenser())
		-- Cette méthode permet de mesurer la marche jusqu'à un lieu lorsqu'on choisit où verser.
		local function walk(spot): number
			return math.sqrt((spot.x - g.x) ^ 2 + (spot.z - g.z) ^ 2) / measures.walkSpeed
		end
		if c.bus and not buying and walk(places.bus) < walk(place) then
			place = places.bus
		end
		local seconds = walk(place)
		leave(seconds + config.pourSeconds + measures.tripExtra + profile.hesitation)
		earn(g.ink * value)
		g.ink, g.sheets = 0, 0
		c.trips += 1
		if place == places.workshop then
			shop()
			leave(config.returnSeconds)
			g.x, g.z = places.spawn.x, places.spawn.z
		else
			leave(seconds)
		end
	end

	-- Cette méthode permet de connaître la quête en cours lorsque le joueur a tourné assez de pages.
	local function currentQuest()
		if g.zone == 1 then
			local quest = config.quests[c.quest]
			return if quest and g.stats.pages >= (quest.from or 0) then quest else nil
		end
		local rules = config.laterQuests
		if not rules or g.page - 1 < rules.first + c.laterDone * rules.every then
			return nil
		end
		local index = c.laterDone + 1
		return {
			name = `{config.zones[g.zone].name} {index}`,
			ink = if index % 3 == 2 then rules.ink * g.small else nil,
			away = rules.away,
			coins = rules.reward * g.small * config.zones[g.zone].value,
			gift = if index % 2 == 0 then "nouveau" else nil,
			later = true,
		}
	end

	-- Cette méthode permet de faire avancer la quête en cours et de la rendre lorsqu'elle est remplie.
	local function stepQuest()
		local quest = currentQuest()
		if not quest then
			return
		end
		local progress = c.progress
		if not progress then
			progress = {
				kind = quest.kind and (g.finished[quest.kind] or 0) or 0,
				matched = g.matched,
				erasers = g.stats.erasers,
				spent = 0,
			}
			c.progress = progress
			g.wanted = if quest.kind
				then { kind = quest.kind }
				elseif quest.stacks then { kind = "boombox" }
				elseif quest.matched then { color = 1 }
				else nil
		end
		local extra = 0
		if quest.ink then
			local need = quest.ink - progress.spent
			local cap = field.capacity(g)
			if need > 0 then
				if g.ink < math.min(need, cap * 0.95) then
					return
				end
				local poured = math.min(need, g.ink)
				g.ink -= poured
				progress.spent += poured
				-- Huit coups de pinceau sur la silhouette
				extra = 8 * config.stroke.interval
				if progress.spent < quest.ink - 1e-6 then
					leave(quest.away + extra)
					return
				end
			end
		elseif quest.kind then
			if (g.finished[quest.kind] or 0) - progress.kind < quest.count then
				return
			end
		elseif quest.pages then
			if g.stats.pages < quest.pages then
				return
			end
		elseif quest.erasers then
			if g.stats.erasers - progress.erasers < quest.erasers then
				return
			end
		elseif quest.matched then
			if g.matched - progress.matched < quest.matched then
				return
			end
		elseif quest.doubles then
			if g.doublesOnPage < quest.doubles then
				return
			end
		elseif quest.stacks then
			if g.beatStacks < quest.stacks then
				return
			end
		end
		c.progress = nil
		g.wanted = nil
		if quest.later then
			c.laterDone += 1
		else
			c.quest += 1
		end
		leave(quest.away + extra + profile.hesitation)
		if quest.coins > 0 then
			earn(quest.coins)
		end
		note("quete", quest.name, quest.coins)
		if quest.unlock == "bus" then
			c.bus = true
		end
		if quest.gift then
			c.boulettes = true
			open(quest.gift)
		end
	end

	-- Cette méthode permet de passer à la zone suivante lorsque assez de pages sont tournées et que la vanne est ouverte.
	local function stepZone()
		local following = config.zones[g.zone + 1]
		if not following or g.page - 1 < following.pages or g.turnAt then
			return
		end
		if g.zone == 1 and #config.quests > 0 and c.quest <= #config.quests then
			return
		end
		-- Les pots se vident avant de partir : l'encre d'une zone se vend au prix de cette zone
		trip(cheapest())
		g.zone += 1
		g.page = 1
		c.laterDone = 0
		c.progress = nil
		leave(15)
		g.x, g.z = places.spawn.x, places.spawn.z
		field.layout(g)
		note("zone", following.name, nil)
	end

	-- Cette méthode permet d'affronter la Grosse Gomme lorsque sa page arrive ; la première victoire offre une boulette.
	local function stepBig()
		if g.stats.pages < c.nextBig or g.turnAt then
			return
		end
		local rules = config.bigEraser
		local first = c.nextBig == rules.first
		c.nextBig = g.stats.pages + rules.every
		c.away += rules.seconds
		absent(field, g, rules.seconds)
		earn(rules.reward * g.small * config.zones[g.zone].value)
		if first then
			note("gomme", "Grosse Gomme", nil)
			c.boulettes = true
			open("nouveau")
		end
	end

	local paintingSince, nextCheck, nextSample = 0, 0, 0
	local wanted = cheapest()
	while g.now < hours * 3600 do
		field.stepPainter(g, dt)
		field.step(g, dt, true)
		if g.now >= nextCheck and not g.turnAt then
			nextCheck = g.now + 0.5
			if g.direct > 0 then
				earn(g.direct)
				g.direct = 0
			end
			if config.eraser and g.nextEraser == math.huge and g.stats.pages >= config.eraser.fromPage then
				g.nextEraser = g.now
			end
			stepQuest()
			if config.bigEraser then
				stepBig()
			end
			stepZone()
			local value = config.zones[g.zone].value
			local treat = if c.boulettes then 1 - config.collection.treat else 1
			local enough = wanted and g.coins + g.ink * value * treat >= wanted.cost and g.now - paintingSince > 90
			if g.ink >= field.capacity(g) * 0.999 or enough then
				trip(wanted)
				wanted = cheapest()
				paintingSince = g.now
			end
		end
		if g.now >= nextSample then
			nextSample = g.now + 300
			table.insert(c.samples, {
				time = g.now,
				earned = c.earned + g.ink * config.zones[g.zone].value,
				away = c.away,
				trips = c.trips,
				pages = g.stats.pages,
				cases = book.cases,
				count = book.count,
				opened = book.opened,
				zone = g.zone,
				blank = g.stats.blank,
				onPage = g.stats.onPage,
				lost = g.stats.lost,
				ink = g.stats.ink,
			})
		end
	end
	return c
end

return career
