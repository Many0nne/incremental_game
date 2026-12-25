-- Les objets de poche d'un joueur : combien il en a, et ce qu'ils font une fois posés (shared/Pocket pour les réglages). Règles pures, sans service Roblox.
--   panneau    `Pocket.finish` relève ce que paie un dessin fini dans son cercle, s'il payait déjà double ;
--   pochoir    il se pose sur la page (`page.stencil`), et le crayon le suit (Page.pickKind) ;
--   moustache  le monstre a plus de vie et frappe plus fort ; battu, ses jetons tombent deux fois.
--
-- Événement "pocket", la réponse à une demande : `item`, `ok`, `reason` ; posé : `x`, `z`, `seconds` (panneau) ; `kind` (pochoir) ; `monster`, `level`, `health`,
-- `most` (moustache). Un dessin fini sous le panneau porte `times` dans son événement "pop" ; un monstre à moustache battu, `angry`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Data = require(Shared:WaitForChild("Pocket"))
local Drawings = require(Shared:WaitForChild("Drawings"))
local Server = ServerScriptService:WaitForChild("Server")
local Drops = require(Server:WaitForChild("Drops"))
local Health = require(Server:WaitForChild("Health"))
local Monsters = require(Server:WaitForChild("Monsters"))

local Pocket = {}

-- Cette méthode permet de préparer la poche, vide, d'un joueur qui arrive.
function Pocket.join(player)
	player.pocket = {
		items = { sign = 0, stencil = 0, mustache = 0 },
		-- Ceux qu'il a déjà eus : leur case reste dans sa barre, même vide
		had = {},
		-- Panneau posé : { x, z, page, untilAt } ; et les secondes avant de pouvoir en poser un autre
		sign = nil,
		signWait = 0,
		-- Pochoir en cours : { kind, class, left }, le même que `page.stencil`, et sa page
		stencil = nil,
		stencilPage = nil,
		-- Dernier dessin fini que sa main a touché : { kind, page }
		last = nil,
		-- Ce que le dernier dessin payé a rapporté de plus, et le monstre qui meurt : l'événement suivant le dira
		times = nil,
		dying = nil,
	}
end

-- Cette méthode permet de laisser passer `dt` secondes : l'attente avant le panneau suivant.
function Pocket.step(player, dt: number)
	player.pocket.signWait = math.max(player.pocket.signWait - dt, 0)
end

-- Cette méthode permet de retirer le pochoir de sa page : page tournée ou quittée, il est perdu.
local function liftStencil(pocket)
	if pocket.stencilPage then
		pocket.stencilPage.stencil = nil
	end
	pocket.stencil, pocket.stencilPage = nil, nil
end

-- Cette méthode permet de rendre à un monstre son vrai caractère, une fois battu ou rentré chez lui.
local function calm(monster)
	local before = monster.angry
	monster.species, monster.most, monster.angry = before.species, before.most, nil
end

-- Cette méthode permet de tenir compte d'un dessin que le joueur ou sa troupe vient de finir ; renvoie l'encre qu'il paie, panneau compris. `double` : il
-- payait déjà double.
function Pocket.finish(sim, player, item, ink: number, double: boolean): number
	local pocket = player.pocket
	pocket.times = nil
	if item.by.brush <= 0 then
		return ink
	end
	if not item.zone and not Drawings.KINDS[item.kind].effect then
		pocket.last = { kind = item.kind, page = player.page }
	end
	local sign = pocket.sign
	-- Sa main vient de peindre : ce que la troupe finit toute seule, une fois qu'il s'est arrêté, paie comme d'habitude
	local isPainting = sim.now - player.lastPaintAt <= Balance.page.freshSeconds
	local isUnder = sign ~= nil
		and isPainting
		and sim.now < sign.untilAt
		and sign.page == player.page
		and (item.x - sign.x) ^ 2 + (item.z - sign.z) ^ 2 <= Data.sign.radius ^ 2
	if not double or not isUnder then
		return ink
	end
	pocket.times = Data.sign.times
	return ink / Balance.page.freshMultiplier * Data.sign.times
end

-- Cette méthode permet de tenir compte de ce qu'annonce la partie, avant que les quêtes ne le lisent (Sim:emit).
function Pocket.notify(sim, player, event)
	local pocket = player.pocket
	if event.type == "turn" or event.type == "field" then
		liftStencil(pocket)
	elseif event.type == "monster" and event.act == "left" then
		local monster = Monsters.of(player.page)[event.id]
		if monster and monster.angry then
			-- Il rentre chez lui avec : on la récupère
			calm(monster)
			pocket.items.mustache += 1
		end
	elseif event.type == "monster" and event.act == "dead" then
		pocket.dying = Monsters.of(player.page)[event.id]
	elseif event.type == "pop" and event.monster then
		local monster = pocket.dying
		pocket.dying = nil
		if monster and monster.angry then
			event.angry = true
			local species = monster.angry.species
			-- Une seconde fournée de jetons ; la boulette y tombe assez souvent pour faire en tout la chance annoncée
			local chance = (Data.mustache.boulette - species.boulette) / (1 - species.boulette)
			for _ = 1, Data.mustache.loot do
				Drops.loot(sim, player, {
					species = setmetatable({ boulette = chance }, { __index = species }),
					level = monster.level,
					x = monster.x,
					z = monster.z,
				})
			end
			calm(monster)
		end
	elseif event.type == "pop" then
		event.times, pocket.times = pocket.times, nil
	end
end

-- Ce que fait chaque objet quand on s'en sert ; `event` est complété. Renvoie nil si c'est fait, sinon la raison du refus (Album.why).
local USES = {
	sign = function(sim, player, event): string?
		local pocket, page = player.pocket, player.page
		if page.turnAt or not page:covers(player.x, player.z) then
			return "page"
		elseif pocket.signWait > 0 then
			return "wait"
		end
		pocket.sign = { x = player.x, z = player.z, page = page, untilAt = sim.now + Data.sign.seconds }
		pocket.signWait = Data.sign.wait
		event.x, event.z, event.seconds = player.x, player.z, Data.sign.seconds
		return nil
	end,
	stencil = function(_, player, event): string?
		local pocket, page = player.pocket, player.page
		local last = pocket.last
		if page.turnAt or not last or last.page ~= page then
			return "last"
		elseif page.stencil then
			return "busy"
		end
		page.stencil = { kind = last.kind, class = Drawings.KINDS[last.kind].class, left = Data.stencil.count }
		pocket.stencil, pocket.stencilPage = page.stencil, page
		event.kind = last.kind
		return nil
	end,
	mustache = function(_, player, event): string?
		local best, bestGap = nil, Data.mustache.reach
		for _, monster in Monsters.awake(player.page) do
			local gap = Monsters.distance(monster, player.x, player.z)
			if gap <= bestGap and not monster.angry and not monster.species.isBoss then
				best, bestGap = monster, gap
			end
		end
		if not best then
			return "monster"
		end
		local species = best.species
		best.angry = { species = species, most = best.most }
		-- Le même monstre, qui frappe plus fort ; tout le reste de son espèce se lit dans l'original
		best.species = setmetatable({ hit = math.round(species.hit * Data.mustache.hit) }, { __index = species })
		local more = math.round(species.health * Balance.monsters.perLevel.health * Data.mustache.levels)
		best.most += more
		best.health += more
		event.monster, event.level = best.id, best.level + Data.mustache.levels
		event.health, event.most = best.health, best.most
		return nil
	end,
}

-- Cette méthode permet à un joueur de se servir d'un objet de sa poche (Sim:request) ; refusé, il le garde.
function Pocket.request(sim, id: number, item: any): (boolean, string?)
	local player = sim.players[id]
	local use = if type(item) == "string" then USES[item] else nil
	if not player or not use then
		return false, "unknown"
	end
	local items = player.pocket.items
	local event: any = { type = "pocket", playerId = id, item = item }
	-- À terre, ou sa troupe endormie après un KO : il attend
	local isUp = Health.isCrewUp(player, sim.now)
	local reason = if items[item] < 1 then "empty" elseif not isUp then "rest" else use(sim, player, event)
	if not reason then
		player.pocket.had[item] = true
		items[item] -= 1
	end
	event.ok, event.reason = reason == nil, reason
	sim:emit(event)
	return reason == nil, reason
end

-- Cette méthode permet de résumer la poche en un attribut (Pocket.read).
function Pocket.describe(player): string
	local list = {}
	for _, item in Data.LIST do
		table.insert(list, `{item.id}={player.pocket.items[item.id]}`)
	end
	return table.concat(list, ",")
end

-- Cette méthode permet de nommer les objets qu'il a déjà eus, ceux qu'il a en ce moment compris : { [objet] = true }.
function Pocket.had(player): { [string]: boolean }
	local pocket = player.pocket
	for _, item in Data.LIST do
		if pocket.items[item.id] > 0 then
			pocket.had[item.id] = true
		end
	end
	return pocket.had
end

-- Cette méthode permet de résumer en un attribut les objets déjà eus (« sign,mustache »).
function Pocket.describeHad(player): string
	local had, list = Pocket.had(player), {}
	for _, item in Data.LIST do
		if had[item.id] then
			table.insert(list, item.id)
		end
	end
	return table.concat(list, ",")
end

-- Cette méthode permet de connaître les secondes qui restent au panneau posé, puis avant de pouvoir en poser un autre.
function Pocket.signTimes(player, now: number): (number, number)
	local pocket = player.pocket
	return math.max(0, math.ceil(if pocket.sign then pocket.sign.untilAt - now else 0)), math.ceil(pocket.signWait)
end

-- Cette méthode permet de connaître le pochoir en cours : combien de dessins encore, et lequel ; 0 et "" sans lui.
function Pocket.stencilOf(player): (number, string)
	local stencil = player.pocket.stencil
	if stencil and stencil.left > 0 then
		return stencil.left, stencil.kind
	end
	return 0, ""
end

-- Cette méthode permet de lire un nombre entier enregistré, entre 0 et `high`.
local function count(value: any, high: number): number
	local isFine = type(value) == "number" and value == value
	return if isFine then math.floor(math.clamp(value, 0, high)) else 0
end

-- Cette méthode permet de rendre sa poche à un joueur ; `items` et `wait` : ce que dit sa sauvegarde. Ce qui était posé ne l'est plus, mais l'attente du
-- panneau continue : quitter et revenir ne l'efface pas. `had` : les objets déjà eus.
function Pocket.restore(player, items: any, wait: any, had: any)
	for _, item in Data.LIST do
		player.pocket.items[item.id] = count(if type(items) == "table" then items[item.id] else nil, Data.most)
		player.pocket.had[item.id] = if type(had) == "table" and had[item.id] == true then true else nil
	end
	player.pocket.signWait = count(wait, Data.sign.wait)
end

return table.freeze(Pocket)
