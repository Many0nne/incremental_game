-- Les commandes de Smudge, sans fin : tirées au sort parmi ce que le joueur peut faire, une à la fois (docs/design/explorer.md). Une commande a la forme
-- d'une quête (QuestList) : dialogue, onglet et compte des cases servent tels quels. Calcul pur : server/Clips tire et paie, le client relit l'attribut `Order`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClipArt = require(Shared:WaitForChild("ClipArt"))
local Clips = require(Shared:WaitForChild("Clips"))

local Orders = {
	-- Son nom de quête, le même pour toutes, et celui qui les donne
	ID = "order",
	NPC = "smudge",
	-- Trombones reçus pour chacune
	pay = 2,
	-- Une première commande refusée, la suivante arrive tout de suite. Une autre avant d'en avoir rendu une : après tant de secondes
	sulk = 60,
	-- Part des commandes où il fait deviner une cachette
	riddles = 1 / 3,
	-- Cases à partir desquelles il demande la grande taille
	big = 7,
}

-- `id` : son nom dans la sauvegarde, à ne jamais changer ni réutiliser ; `zone` : il faut qu'elle soit ouverte ; `page` : là où elle envoie, jamais deux fois
-- de suite ; `counts` : la petite taille, puis la grande ; `ink` : couleur qu'il faut dans son équipe ; `on`, `where`, `samePage`, `icon` : voir QuestList ;
-- `task` : la phrase d'action, `ask` : ce qu'il dit. `{s}` : la marque du pluriel
local LIST: { any } = {
	{
		id = "skatepark",
		zone = "downtown",
		page = "skatepark",
		counts = { 60, 120 },
		on = "pop",
		where = { field = "skatepark" },
		icon = "page/skate",
		task = "Finish {count} drawings in the skatepark",
		ask = "The skatepark looks naked. {count} drawings over there.",
	},
	{
		id = "quay",
		zone = "docks",
		page = "quay",
		counts = { 60, 200 },
		on = "pop",
		where = { field = "quay" },
		icon = "page/ancre",
		task = "Finish {count} drawings on the quay",
		ask = "The long page by the water. {count} drawings. Don't fall in.",
	},
	{
		id = "deck",
		zone = "docks",
		page = "deck",
		counts = { 80, 240 },
		on = "pop",
		where = { field = "deck" },
		icon = "page/mouette",
		task = "Finish {count} drawings on the containers",
		ask = "Climb on the containers. {count} drawings. Don't look down.",
	},
	{
		id = "ghosts",
		zone = "fair",
		page = "ghosts",
		counts = { 80, 240 },
		on = "pop",
		where = { field = "ghosts" },
		icon = "page/fantome",
		task = "Finish {count} drawings on Ghost Alley",
		ask = "Ghost Alley, up at the fair. {count} drawings. The ghosts won't mind.",
	},
	{
		id = "nest",
		zone = "hill",
		page = "nest",
		counts = { 100, 280 },
		on = "pop",
		where = { field = "nest" },
		icon = "page/oeuf",
		task = "Finish {count} drawings in the nest",
		ask = "The nest, way up on the hill. {count} drawings. Don't wake the eggs.",
	},
	{
		id = "bigPark",
		zone = "downtown",
		page = "first",
		counts = { 1, 2 },
		on = "turn",
		where = { field = "first" },
		icon = "dragon/dragon",
		task = "Finish {count} giant drawing{s} in the park",
		ask = "Something huge sleeps in the park. Finish {count} giant drawing{s}.",
	},
	{
		id = "bigTent",
		zone = "fair",
		page = "bigtop",
		counts = { 1, 2 },
		on = "turn",
		where = { field = "bigtop" },
		icon = "gorille/gorille",
		task = "Finish {count} giant drawing{s} at the fair",
		ask = "Under the big tent, at the fair. Finish {count} giant drawing{s}.",
	},
	{
		id = "bigHill",
		zone = "hill",
		page = "hill",
		counts = { 1, 2 },
		on = "turn",
		where = { field = "hill" },
		icon = "tyranno/tyranno",
		task = "Finish {count} giant drawing{s} on the hill",
		ask = "The prairie, on Dino Hill. Finish {count} giant drawing{s}.",
	},
	{
		id = "crabs",
		zone = "docks",
		page = "crabs",
		counts = { 2, 3 },
		on = "pop",
		where = { monster = "crab" },
		icon = { "monstres/crabe_repos", "monstres/crabe_touche" },
		task = "Beat {count} Stapler Crabs",
		ask = "Crabs with staplers. They know too much. Beat {count} of them.",
	},
	{
		id = "clowns",
		zone = "fair",
		page = "clowns",
		counts = { 2, 3 },
		on = "pop",
		where = { monster = "clown" },
		icon = { "monstres/clown_repos", "monstres/clown_touche" },
		task = "Beat {count} balloon clowns",
		ask = "A clown laughed at my hat. Pop {count} of them. Any of them.",
	},
	{
		id = "tongue",
		zone = "deep",
		page = "tongue",
		counts = { 80, 240 },
		on = "pop",
		where = { field = "tongue" },
		icon = "page/requin",
		task = "Finish {count} drawings on the tongue",
		ask = "The whale's tongue. {count} drawings. If it sneezes, we never met.",
	},
	{
		id = "punch",
		zone = "deep",
		page = "punch",
		counts = { 2, 3 },
		on = "pop",
		where = { monster = "punch" },
		-- Images de remplacement, en attendant monstres/perfo
		icon = { "monstres/crayosaure_repos", "monstres/crayosaure_touche" },
		task = "Beat {count} monsters in the deep",
		ask = "Punch Fish made holes in my coat. Beat {count} of them, down in the deep.",
	},
	{
		id = "doubles",
		zone = "downtown",
		page = "doubles",
		counts = { 15, 25 },
		on = "pop",
		where = { double = true },
		samePage = true,
		icon = "page/poulpe",
		task = "Get {count} x2 on one page",
		ask = "Get {count} x2 on ONE page. Start lots of drawings, your crew does the rest.",
	},
	{
		id = "reds",
		zone = "downtown",
		page = "reds",
		ink = 1,
		counts = { 8, 20 },
		on = "pop",
		where = { color = 1, by = 1 },
		icon = "page/crane",
		task = "Let your reds finish {count} red drawings",
		ask = "I need red. Start {count} red drawings, and let your RED scribbles finish them.",
	},
	{
		id = "blues",
		zone = "downtown",
		page = "blues",
		ink = 2,
		counts = { 8, 20 },
		on = "pop",
		where = { color = 2, by = 2 },
		icon = "page/oeil",
		task = "Let your blues finish {count} blue ones",
		ask = "I need blue. Start {count} blue drawings, and let your BLUE scribbles finish them.",
	},
	{
		id = "yellows",
		zone = "downtown",
		page = "yellows",
		ink = 3,
		counts = { 8, 20 },
		on = "pop",
		where = { color = 3, by = 3 },
		icon = "page/banane",
		task = "Let your yellows finish {count} yellow ones",
		ask = "I need yellow. Start {count} yellow drawings, let your YELLOW scribbles finish them.",
	},
}

-- Il deviendra une cachette (`spot`) : tout le reste vient d'elle (Clips.SPOTS)
local RIDDLE = "riddle"

-- Ce qu'il dit avant la commande, avant une devinette, et quand on la lui rend : à tour de rôle, sans lien avec ce qu'il demande
local INTROS = {
	"Somebody needs a job done. Who? Nobody. Stop asking.",
	"Keep walking. Don't look at me. Now listen.",
	"I have a job. It's legal. I looked it up. Mostly.",
	"You again! I mean... who are you? Never seen you.",
	"This stays between you, me, and the bin. The bin is cool.",
	"I would do it myself, but I'm a stain.",
}
local HIDDEN = {
	"Something shiny fell off my coat. I remember the place. Sort of.",
	"A little bird told me something. I paid him in clips.",
	"I'll say it once. Fine, twice. It's in your quests.",
}
local THANKS = {
	"Perfect. We never spoke. Here, take these.",
	"Nice work! What work? Exactly.",
	"You're good at this. Suspiciously good.",
	"My coat thanks you. I'm too cool to say it.",
}

local BY_ID = {}
for _, entry in LIST do
	BY_ID[entry.id] = entry
end
Orders.LIST = LIST

-- Cette méthode permet d'écrire le nombre demandé dans une phrase, et son pluriel.
local function fill(line: string, count: number): string
	return (string.gsub(string.gsub(line, "{count}", tostring(count)), "{s}", if count > 1 then "s" else ""))
end

-- Cette méthode permet de choisir une phrase d'une liste, à tour de rôle.
local function nth(list: { string }, turn: number): string
	return list[turn % #list + 1]
end

-- Cette méthode permet de savoir si une commande enregistrée existe encore.
function Orders.exists(id: any, spot: any): boolean
	return BY_ID[id] ~= nil or (id == RIDDLE and Clips.BY_ID[spot] ~= nil)
end

-- Cette méthode permet de fabriquer une commande, comme une quête ; `id` : de LIST, ou "riddle" et sa cachette `spot` ; `target` : ce qu'il faut faire ;
-- `turn` : combien il en a déjà reçu, pour ne pas se répéter.
function Orders.make(id: string, target: number, spot: string?, turn: number): any
	local quest = {
		id = Orders.ID,
		npc = Orders.NPC,
		isOrder = true,
		kind = id,
		spot = spot,
		target = target,
		turn = turn,
		clips = Orders.pay,
		deal = "Deal!",
		thanks = { nth(THANKS, turn) },
	} :: any
	if id == RIDDLE then
		local place = Clips.BY_ID[spot :: string]
		local riddle = place.riddle
		-- Les autres commandes paient déjà par leurs dessins
		quest.coins = Clips.coins[place.zone]
		quest.goal = { on = "clip", where = { spot = spot }, count = 1 }
		quest.icon = { ClipArt.clip, ClipArt.clip }
		quest.task, quest.remind = riddle, riddle
		quest.offer = {
			nth(HIDDEN, turn),
			riddle,
			`Find it, it's yours. Then come back: {quest.coins} coins and {Orders.pay} more clips.`,
		}
		return quest
	end
	local entry = BY_ID[id]
	quest.goal = { on = entry.on, where = entry.where, count = target, samePage = entry.samePage }
	quest.icon = entry.icon
	quest.task, quest.remind = fill(entry.task, target), fill(entry.ask, target)
	quest.offer = { nth(INTROS, turn), quest.remind, `{Orders.pay} paper clips. Don't tell anyone.` }
	return quest
end

-- Cette méthode permet de tirer la commande suivante. `facts` : `zones` ouvertes, `slots`, `inks` (couleurs de l'équipe), `spots` (cachettes ouvertes et
-- vides) et `turn` ; `last` : là où envoyait la précédente. Renvoie aussi là où elle envoie.
function Orders.draw(facts, last: string?, random: () -> number): (any, string)
	if #facts.spots > 0 and random() < Orders.riddles then
		local spot = facts.spots[math.floor(random() * #facts.spots) + 1]
		return Orders.make(RIDDLE, 1, spot, facts.turn), RIDDLE
	end
	local list = {}
	for _, entry in LIST do
		local isOpen = facts.zones[entry.zone] == true and (entry.ink == nil or facts.inks[entry.ink] == true)
		if isOpen and entry.page ~= last then
			table.insert(list, entry)
		end
	end
	local entry = list[math.floor(random() * #list) + 1]
	local target = entry.counts[if facts.slots >= Orders.big then 2 else 1]
	return Orders.make(entry.id, target, nil, facts.turn), entry.page
end

-- Cette méthode permet d'écrire où en est une commande en un attribut : « going:quay:60:12:3: » (état, laquelle, but, cases cochées, tour, cachette).
function Orders.write(state: string, quest, count: number): string
	return `{state}:{quest.kind}:{quest.target}:{count}:{quest.turn}:{quest.spot or ""}`
end

-- Il boude : ni commande ni case, une seule phrase
local SULKING = {
	id = Orders.ID,
	npc = Orders.NPC,
	isOrder = true,
	goal = {},
	wait = "Two jobs thrown away! I need a minute. Stains sulk too, you know.",
}
Orders.WAIT = "wait"

-- Cette méthode permet de relire cet attribut chez le client : { state, count, quest }, ou nil.
function Orders.read(text: string?): any
	if text == Orders.WAIT then
		return { state = Orders.WAIT, count = 0, quest = SULKING }
	end
	local state, id, target, count, turn, spot = string.match(text or "", "^(%l+):(%w+):(%d+):(%d+):(%d+):(%w*)$")
	if not state or not Orders.exists(id, spot) then
		return nil
	end
	local quest =
		Orders.make(id :: string, tonumber(target) or 1, if spot ~= "" then spot else nil, tonumber(turn) or 0)
	return { state = state, count = tonumber(count) or 0, quest = quest }
end

-- Cette méthode permet d'ajouter la commande au carnet de quêtes du joueur (QuestBook.read), et à la liste de celles qu'il mène.
function Orders.join(text: string?, book, accepted: { any })
	local order = Orders.read(text)
	if not order then
		return
	end
	book[Orders.ID] = order
	if order.state == "going" or order.state == "ready" then
		local isReady = order.state == "ready"
		local entry = { quest = order.quest, count = order.count, target = order.quest.goal.count, isReady = isReady }
		table.insert(accepted, if isReady then 1 else #accepted + 1, entry)
	end
end

-- Le premier trombone trouvé dit où aller : une ligne de l'onglet, tant qu'on n'a pas parlé à Smudge. Rien ailleurs
local HINT = {
	id = "clipHint",
	npc = Orders.NPC,
	goal = { stat = "clipsFound", count = 3 },
	icon = { ClipArt.clip, ClipArt.clip },
	task = "Paper clips: someone in the alley wants these",
}

-- Cette méthode permet d'ajouter cette ligne à la liste du joueur ; `found` : les trombones trouvés depuis toujours.
function Orders.hint(found: number?, book, accepted: { any })
	local entry = book.smudgeClips
	if (found or 0) > 0 and entry and entry.state == "offer" then
		table.insert(accepted, { quest = HINT, count = math.min(found :: number, 3), target = 3, isReady = false })
	end
end

return table.freeze(Orders)
