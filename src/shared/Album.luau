-- Le carnet d'un joueur vu par son écran : lecture des attributs publiés par le serveur (Collection.describe), et ce que fait un
-- appui sur une case ou un autocollant. Calculs purs : le serveur vérifie tout de son côté.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Zones = require(Shared:WaitForChild("Zones"))

local Album = {
	-- Les attributs que lit `read` : l'écran ne relit le carnet que si l'un d'eux a changé. Un oubli, et il montrerait une valeur périmée
	FIELDS = { "Slots", "Team", "Carnet", "Pity", "Doubles", "BoulettesGifted", "Neon", "Zones" },
}

-- Cette méthode permet de lire le carnet lorsque les attributs du joueur arrivent ou changent ; `get` renvoie un attribut.
-- `waiting` : possédés sans case, dans l'ordre du catalogue ; `empty` : première case vide, ou nil.
function Album.read(get: (name: string) -> any)
	local slots = get("Slots") or 1
	local album = {
		slots = slots,
		team = {},
		copies = {},
		slotOf = {},
		found = 0,
		waiting = {},
		empty = nil :: number?,
		gifts = get("BoulettesGifted") or 0,
		pity = get("Pity") or 0,
		doubles = get("Doubles") or 0,
		-- Chance de néon en plus (beffroi) : Rarity.chanceOf
		neon = get("Neon") or 0,
		price = 0,
		slotPrice = Upgrades.slotPrice(slots + 1),
		-- Certains ne sortent d'une boulette qu'une fois leur zone ouverte
		zones = Zones.read(get("Zones")),
	}
	local names = string.split(get("Team") or "", ",")
	for slot = 1, slots do
		local id = names[slot] or ""
		album.team[slot] = id
		if id ~= "" then
			album.slotOf[id] = slot
		else
			album.empty = album.empty or slot
		end
	end
	for _, entry in string.split(get("Carnet") or "", ",") do
		local id, copies = string.match(entry, "^([^=]+)=(%d+)$")
		if id then
			album.copies[id] = tonumber(copies)
		end
	end
	for _, character in Characters.LIST do
		if album.copies[character.id] then
			album.found += 1
			if not album.slotOf[character.id] then
				table.insert(album.waiting, character.id)
			end
		end
	end
	album.price = Upgrades.boulettePrice(album.copies)
	return album
end

-- Cette méthode permet de lire l'encre qu'un gribouillis a rapportée depuis toujours (attribut `Earned`, voir
-- Collection.describeEarned).
function Album.earned(text: string?, id: string): number
	for _, entry in string.split(text or "", ",") do
		local name, ink = string.match(entry, "^([^=]+)=(%d+)$")
		if name == id then
			return tonumber(ink) or 0
		end
	end
	return 0
end

-- Cette méthode permet de savoir si le jeu réclame une case pour qui attend : seulement si le joueur peut la lui donner. "place" : une
-- case est vide ; "buy" : il a de quoi acheter la suivante, et elle ne vient pas déjà avec son gribouillis ; nil : on se tait.
function Album.call(album, coins: number): string?
	if #album.waiting == 0 then
		return nil
	elseif album.empty then
		return "place"
	end
	local isFree = album.slots >= Balance.slots.onStand
	return if isFree and album.slotPrice and coins >= album.slotPrice then "buy" else nil
end

-- Cette méthode permet d'annoncer la garantie contre les doublons (Balance.boulettes.newAfter) ; "" quand elle n'a plus rien à promettre.
function Album.promise(album): string
	local left = Balance.boulettes.newAfter - album.doubles
	if not Upgrades.promisesNew(album.copies, album.zones) then
		return ""
	elseif left <= 0 then
		return "Next one is NEW!"
	end
	return if left == 1 then "Double? Next is NEW!" else `{left} doubles? Next is NEW!`
end

-- Cette méthode permet de situer un gribouillis entre deux étoiles : étoiles gagnées, doublons depuis la dernière, et doublons à
-- réunir pour la suivante (nil : il les a toutes).
function Album.progress(copies: number): (number, number, number?)
	local stars, doubles, at = Upgrades.stars(copies), copies - 1, Balance.stars.at
	local from, goal = at[stars] or 0, at[stars + 1]
	return stars, doubles - from, if goal then goal - from else nil
end

-- Cette méthode permet de savoir si un gribouillis peut entrer dans une case : possédé, et pas déjà dans l'équipe.
function Album.isFree(album, id: string?): boolean
	return id ~= nil and album.copies[id] ~= nil and album.slotOf[id] == nil
end

-- Un choix en cours : `slot` et `id` décrivent ce que montre la fiche ; `isArmed` : la case a été touchée, le prochain autocollant
-- libre y entre. Toucher un autocollant puis un autre ne fait que les regarder.

-- Cette méthode permet de toucher une case ; renvoie le nouveau choix et, s'il y a échange, la case et l'`id` à demander.
function Album.touchSlot(album, choice, slot: number): (any, number?, string?)
	if slot > album.slots then
		return { slot = slot }, nil, nil
	elseif not choice.isArmed and Album.isFree(album, choice.id) then
		return { slot = slot, id = choice.id }, slot, choice.id
	end
	local id = album.team[slot]
	return { slot = slot, id = if id ~= "" then id else nil, isArmed = true }, nil, nil
end

-- Cette méthode permet de toucher un autocollant du carnet ; mêmes valeurs que `touchSlot`.
function Album.touchSticker(album, choice, id: string): (any, number?, string?)
	if Album.isFree(album, id) then
		if choice.isArmed then
			return { slot = choice.slot, id = id }, choice.slot, id
		end
		return { id = id }, nil, nil
	elseif album.slotOf[id] then
		return { slot = album.slotOf[id], id = id }, nil, nil
	end
	-- Une ombre : on la regarde, sans perdre la case choisie
	return { slot = choice.slot, id = id, isArmed = choice.isArmed }, nil, nil
end

-- Ce que l'écran répond à un refus du serveur (raisons : Sim et Collection)
local REFUSALS = {
	poor = "Not enough coins",
	far = "Too far away!",
	home = "Only at your workshop!",
	closed = "This place is still closed!",
	fast = "Easy! Try again",
	max = "No more for now",
	order = "Not this one yet",
	price = "New price! Look again",
	none = "No paper ball left",
	-- Papier calque (server/Clips)
	clips = "Not enough clips",
	sheet = "No tracing paper",
	tracing = "One at a time!",
	stars = "Already has all stars",
	-- Objets de poche (server/Pocket)
	full = "Your pocket is full!",
	empty = "You have none left",
	rest = "Wait for your crew!",
	page = "Put it on a page!",
	wait = "The last one is still drying",
	last = "Finish a drawing here first!",
	busy = "Already using one!",
	monster = "No monster close enough",
	-- L'avion de Loopy (server/City.lift)
	heavy = "Too heavy! Empty your jars",
}

-- Cette méthode permet d'expliquer un refus au joueur en quelques mots.
function Album.why(reason: string?): string
	return REFUSALS[reason or ""] or "Can't do that"
end

return table.freeze(Album)
