-- Point d'entrée client : branche les événements du serveur sur l'affichage et envoie les coups de pinceau.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Album = require(Shared:WaitForChild("Album"))
local Art = require(Shared:WaitForChild("Art"))
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))
local Drawings = require(Shared:WaitForChild("Drawings"))
local Framing = require(Shared:WaitForChild("Framing"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Objective = require(Shared:WaitForChild("Objective"))
local Rarity = require(Shared:WaitForChild("Rarity"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Story = require(Shared:WaitForChild("Story"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))

local Audio = require(script:WaitForChild("Audio"))
local BoostView = require(script:WaitForChild("BoostView"))
local BusView = require(script:WaitForChild("BusView"))
local Cast = require(script:WaitForChild("Cast"))
local CollectionInput = require(script:WaitForChild("CollectionInput"))
local DialogueView = require(script:WaitForChild("DialogueView"))
local DispenserView = require(script:WaitForChild("DispenserView"))
local DrawingView = require(script:WaitForChild("DrawingView"))
local Effects = require(script:WaitForChild("Effects"))
local GearView = require(script:WaitForChild("GearView"))
local GumView = require(script:WaitForChild("GumView"))
local Hud = require(script:WaitForChild("Hud"))
local MarkView = require(script:WaitForChild("MarkView"))
local MoveView = require(script:WaitForChild("MoveView"))
local NotebookView = require(script:WaitForChild("NotebookView"))
local OpeningView = require(script:WaitForChild("OpeningView"))
local PageView = require(script:WaitForChild("PageView"))
local PaintInput = require(script:WaitForChild("PaintInput"))
local PencilView = require(script:WaitForChild("PencilView"))
local PerkView = require(script:WaitForChild("PerkView"))
local PigeonCorner = require(script:WaitForChild("PigeonCorner"))
local PigeonHead = require(script:WaitForChild("PigeonHead"))
local PropView = require(script:WaitForChild("PropView"))
local PuffView = require(script:WaitForChild("PuffView"))
local QuayView = require(script:WaitForChild("QuayView"))
local QuestCard = require(script:WaitForChild("QuestCard"))
local QuestMarks = require(script:WaitForChild("QuestMarks"))
local SceneryView = require(script:WaitForChild("SceneryView"))
local SketCorner = require(script:WaitForChild("SketCorner"))
local ShopView = require(script:WaitForChild("ShopView"))
local SiloView = require(script:WaitForChild("SiloView"))
local SluiceView = require(script:WaitForChild("SluiceView"))
local Trail = require(script:WaitForChild("Trail"))
local TroopView = require(script:WaitForChild("TroopView"))
local WaitingView = require(script:WaitForChild("WaitingView"))
local WallView = require(script:WaitForChild("WallView"))

local player = Players.LocalPlayer
local tierOf = Upgrades.reader(player)
local WHITE = Color3.new(1, 1, 1)
local WARNING = Color3.fromRGB(255, 120, 90)
local VAT_TOP = Vector3.new(Layout.VAT.x, 8.2, Layout.VAT.z)
-- Temps qu'un dessin fini passe debout avant d'éclater, et altitude où flottent la boombox et la bombe
local STAND_SECONDS, SKY = 0.95, 17
-- Le « x2 » reste en grand le temps de l'apprendre : le joueur moyen en voit une trentaine en cinq minutes
local LESSON = 40
-- Le même temps quand son encre part à l'atelier : elle doit rejoindre Plume avant qu'elle ne lance son avion
local SENT_SECONDS = 0.2
-- Fini par un coup : ils sont plusieurs à la fois, ils restent debout moins longtemps
local STRUCK_SECONDS = 0.6
-- Pourquoi un dessin demandé n'a pas compté : la consigne le dit pendant ce temps
local MISSED_SECONDS = 6
-- Une demande sans réponse après ce délai est oubliée : les boutons ne restent jamais bloqués
local ASK_SECONDS = 1.5

-- Ce que le joueur a déjà fait, pour ne lui montrer que la consigne suivante
-- `newQuay` : le pont vient d'être colorié, et le joueur n'a pas encore vu l'autre rive
local progress = { strokes = 0, pops = 0, doubles = 0, hasBought = false, newQuay = false }
local said, isOnPage = Objective.memory(), false
local nextStroke, nextPourDrop, combo, comboAt, turningUntil = 0, 0, 0, 0, 0
local missedUntil = 0
-- Aides déjà données à un nouveau joueur (voir Balance.welcome), et prochain rappel du premier dessin
local help, helpIndex, nextHelp = 0, nil, 0
local startedAt = os.clock()
-- Carnet affiché (Album) : figé pendant une ouverture, pour ne rien trahir ; `askedUntil` : une demande est en route
local album = Album.read(function()
	return nil
end)
local askedUntil = 0
local ALBUM_FIELDS = { "Slots", "Team", "Carnet", "Pity", "BoulettesBought", "BoulettesGifted" }
local albumKey, knownAlbum = "", album

-- Cette méthode permet de connaître la quête en cours ("" : plus aucune, ou sauvegarde pas encore là).
local function questId(): string
	return player:GetAttribute("Quest") or ""
end

-- Cette méthode permet de connaître la quête que le joueur a acceptée ; nil tant qu'il n'a pas dit oui.
local function acceptedQuest()
	return if player:GetAttribute("QuestAccepted") == true then Story.find(questId()) else nil
end

-- Cette méthode permet de résumer l'avancée du joueur pour les personnages et leurs dialogues (voir Dialogue).
local function readQuest()
	return {
		id = questId(),
		-- La quête s'est ouverte avec la page : il appelle une fois la nouvelle feuille posée
		isOpen = player:GetAttribute("QuestOpen") == true and not (Cast.isPending() and os.clock() < turningUntil),
		isAccepted = player:GetAttribute("QuestAccepted") == true,
		isReady = player:GetAttribute("QuestReady") == true,
	}
end

-- Cette méthode permet de connaître la position du joueur lorsqu'un effet part de lui ou va vers lui.
local function rootPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root and root.Position
end

-- Cette méthode permet d'envoyer l'encre d'un dessin vers les bocaux, avec son nombre, lorsqu'il éclate.
local function sendInk(at: Vector3, event, color: Color3, count: number)
	if event.full then
		Hud.shakeFull()
		Effects.word(at, "FULL!", WARNING)
		return
	end
	for _ = 1, count do
		local spread = Vector3.new(math.random() * 4 - 2, math.random() * 3, math.random() * 4 - 2)
		Effects.drop(at + spread, function()
			-- Plume emporte l'encre : elle vole vers elle, pas vers les pots
			return event.sent and TroopView.place(player.UserId, event.move) or GearView.potTop(player)
		end, if event.double then ModelKit.GOLD else color, 0.45 + math.random() * 0.3, 3 + math.random() * 3, 0.75)
	end
	-- Les dessins enchaînés montent la gamme
	combo = if os.clock() - comboAt < 1.6 then math.min(combo + 1, 14) else 0
	comboAt = os.clock()
	if event.double then
		Audio.play("double", 1 + combo * 0.04)
		-- Un coup part, ou arrive : le gain s'allège pour le laisser voir
		local isLight = event.move ~= nil or event.source == "move"
		Effects.burst(at, { ModelKit.GOLD, color, WHITE }, if isLight then 4 else 10, 6)
		Effects.gain(at, event.ink, if event.move == "radin" then 3 else 2, not isLight and progress.doubles <= LESSON)
	else
		Audio.play("pop", 1 + combo * 0.04)
		Effects.burst(at, { color, WHITE }, 6, 5)
		Effects.gain(at, event.ink, 1)
	end
end

-- Cette méthode permet de montrer un dessin fini : il se lève en volume, puis éclate en encre. La boombox et la bombe
-- donnent leur encre tout de suite et s'envolent le temps de leur effet.
local function onPop(event)
	local drawing = DrawingView.drawings[event.index]
	if not drawing then
		return
	end
	local at, color = DrawingView.position(event.index), DrawingView.color(event.index)
	progress.pops += 1
	local quest = acceptedQuest()
	if quest and quest.crew and event.color == quest.crew and event.by ~= quest.crew then
		missedUntil = os.clock() + MISSED_SECONDS
		QuestCard.miss()
	end
	progress.doubles += if event.double then 1 else 0
	GearView.tint(player, color)
	Hud.tint(color)
	if event.index == Drawings.GUM then
		-- C'est elle qui avait mangé la tête de Pigeon
		local hasHead = Cast.isWaiting("pigeonGum")
		if hasHead then
			PigeonHead.expect()
		end
		GumView.burst(function(where)
			if hasHead then
				PigeonHead.launch(where, function()
					return Cast.crown("pigeon")
				end)
			end
			for index = 1, 18 do
				local spread = Vector3.new(math.random() * 8 - 4, math.random() * 6 - 2, math.random() * 4 - 2)
				Effects.drop(where + spread, function()
					return GearView.potTop(player)
				end, ModelKit.PAINTS[index % 3 + 1], 0.6 + math.random() * 0.5, 5 + math.random() * 5, 0.9)
			end
			Audio.play("double", 0.8)
			Effects.label(where + Vector3.new(0, 3, 0), `+{event.ink}`, ModelKit.GOLD, true)
			TroopView.cheer(player.UserId, 1.8)
		end)
		return
	end
	if drawing.zone then
		sendInk(at + Vector3.new(0, 1, 0), event, color, 6)
		return
	end
	local kind = Drawings.KINDS[drawing.kind]
	-- Celui dont le gribouillis fait un coup lui laisse la place
	local isStruck = event.source == "move"
	local size = DrawingView.sizeOf(drawing) * (if event.move or isStruck then 0.6 else 0.85)
	if not kind.effect and MoveView.isEaten(event.index) or SiloView.isWatched(rootPosition()) then
		-- Krok l'a avalé, ou il cacherait la fresque que Mamie peint : il ne se lève pas
		sendInk(at + Vector3.new(0, 1, 0), event, color, 6)
		return
	end
	Audio.play("rise", 1.1 + math.random() * 0.15)
	if kind.effect then
		sendInk(at + Vector3.new(0, 2, 0), event, color, 6)
		PuffView.rise(kind.fill, {
			at = at,
			width = size * 0.85,
			height = size * 0.85,
			hold = if kind.effect == "beat" then 5 else Balance.rain.seconds + 0.6,
			flyTo = SKY,
			onBurst = function(where)
				Effects.burst(where, { color, WHITE }, 10, 6)
			end,
		})
		return
	end
	PuffView.rise(kind.fill, {
		at = at,
		width = size,
		height = size,
		hold = if event.sent then SENT_SECONDS elseif isStruck then STRUCK_SECONDS else STAND_SECONDS,
		onBurst = function(where)
			sendInk(where, event, color, if event.double and not event.move then 9 else 6)
		end,
	})
end

-- Cette méthode permet de tourner la page à l'écran : le grand dessin se lève, joue son moment, puis la feuille s'en va.
local function onTurn(event)
	local settings = Balance.page
	turningUntil = os.clock() + settings.riseSeconds + settings.turnSeconds
	MoveView.cut()
	PageView.turn(settings.riseSeconds, settings.turnSeconds, DrawingView.visibleSheets, DrawingView.clear)
	DrawingView.hideBig()
	local center = Vector3.new(Layout.BIG.x, Layout.PAGE_Y, Layout.BIG.z)
	PuffView.rise(Drawings.BIG_ART[event.big].fill, {
		big = event.big,
		at = center,
		width = Drawings.BIG_SIZE.x * 0.8,
		height = Drawings.BIG_SIZE.z * 0.8,
		hold = settings.riseSeconds + 0.25,
		-- Ses propres pattes, son trône ou ses platines suffisent
		noLegs = true,
		onCue = function(cue, where, ground)
			Audio.play(cue.sound, cue.pitch)
			if cue.burst then
				Effects.burst(where, ModelKit.PAINTS, cue.burst, 26)
			end
			if cue.ring then
				Effects.ring(ground, ModelKit.GOLD, cue.ring)
			end
		end,
		onBurst = function(where)
			Effects.burst(where, { ModelKit.GOLD, ModelKit.PAINTS[1], ModelKit.PAINTS[2], WHITE }, 40, 24)
			Effects.label(where, `PAGE {event.pages} DONE!  +{event.coins} coins`, ModelKit.GOLD, true)
			Audio.play("page")
		end,
	})
	Audio.play("cheer")
	TroopView.cheer(player.UserId, settings.riseSeconds + settings.turnSeconds)
end

-- Cette méthode permet de lire un attribut de notre joueur.
local function read(name: string): any
	return player:GetAttribute(name)
end

-- Cette méthode permet d'envoyer une demande sur la collection ; faux si la précédente attend encore sa réponse (double appui) ou
-- si une boulette s'ouvre.
local function ask(action: string, a: any, b: any): boolean
	if os.clock() < askedUntil or OpeningView.isBusy() then
		return false
	end
	askedUntil = os.clock() + ASK_SECONDS
	Remotes.Collection:FireServer(action, a, b)
	return true
end

-- Cette méthode permet de suivre l'écran ouvert : les commandes changent avec lui.
local function showScreen()
	CollectionInput.show(if OpeningView.isBusy()
		then "Opening"
		elseif
			NotebookView.isOpen
		then "Notebook" -- Ses touches sont dans DialogueView ; une invite voisine ne répond pas au même appui que lui

		elseif DialogueView.isOpen() then "Dialogue"
		else nil)
end

-- Cette méthode permet d'expliquer un refus au bon endroit : dans le carnet s'il est ouvert, sinon au-dessus du lieu concerné.
local function refuse(reason: string?, at: Vector3?)
	local words = Album.why(reason)
	if NotebookView.isOpen then
		NotebookView.refuse(words)
		return
	end
	Audio.play("deny")
	Effects.label((at or rootPosition() or Vector3.zero) + Vector3.new(0, 3, 0), words, WARNING)
end

-- Cette méthode permet d'ouvrir à l'écran la boulette que le serveur vient d'ouvrir, ou de montrer pourquoi il a refusé.
local function onBoulette(event)
	askedUntil = 0
	if not event.ok then
		DispenserView.shake()
		refuse(event.reason, if event.reason == "poor" then DispenserView.position() else nil)
		return
	end
	if not event.isGift then
		DispenserView.shake()
		Audio.play("coin", 0.6)
	end
	NotebookView.close()
	local gear = GearView.gears[player]
	local hasSlot = Album.read(read).slotOf[event.id] ~= nil
	OpeningView.play(event, tierOf("brush"), gear and gear.color, hasSlot)
	TroopView.hidden = OpeningView.hidden()
end

-- Cette méthode permet de fêter dans le monde ce qui sort d'une boulette : plus c'est rare, plus la troupe et le sol s'en mêlent.
local function onReveal(event)
	TroopView.hidden = OpeningView.hidden()
	local at = rootPosition()
	if not at then
		return
	end
	local rarity = Rarity.BY_ID[event.rarity]
	TroopView.cheer(player.UserId, 1 + rarity.rank)
	if rarity.rank >= 3 then
		local ground = Vector3.new(at.X, Layout.groundAt(at.X, at.Z), at.Z)
		Effects.ring(ground, rarity.color, 10 * rarity.rank)
		Effects.rain(ground, 16, 5 * rarity.rank, { rarity.color, ModelKit.GOLD, WHITE }, 0, rarity.rank)
	end
end

-- Cette méthode permet de fêter une case achetée ou un échange dans l'équipe.
local function onCrew(event)
	askedUntil = 0
	if not event.ok then
		refuse(event.reason)
		return
	end
	album = Album.read(read)
	NotebookView.confirm(event)
	TroopView.cheer(player.UserId, 1.6)
	if event.type == "slot" then
		progress.hasBought = true
		Effects.burst(ShopView.position("scribble"), { ModelKit.GOLD, WHITE }, 24, 8)
	end
end

-- Cette méthode permet de fêter un achat, ou d'expliquer un refus, lorsque le serveur a répondu.
local function onBuy(event)
	if not event.kind then
		return
	end
	local at = ShopView.position(event.kind)
	if event.ok then
		progress.hasBought = true
		Audio.play("buy")
		Effects.burst(at, { ModelKit.GOLD, ModelKit.PAINTS[1], ModelKit.PAINTS[2], WHITE }, 30, 8)
		Effects.label(at + Vector3.new(0, 3, 0), "NEW!", ModelKit.GOLD, true)
		TroopView.cheer(player.UserId, 1.8)
	else
		Audio.play("deny")
		Effects.label(at + Vector3.new(0, 3, 0), Album.why(event.reason), WARNING)
	end
end

local HANDLERS = {
	pop = onPop,
	turn = onTurn,
	scribble = TroopView.onEvent,
	move = MoveView.onEvent,
	gum = function(event)
		GumView.onEvent(event, player.UserId)
	end,
	buy = onBuy,
	boulette = onBoulette,
	slot = onCrew,
	equip = onCrew,
	beat = function(event)
		local at = Vector3.new(event.x, Layout.PAGE_Y, event.z)
		local isPizza = event.source == "truck"
		if isPizza then
			PerkView.takeSlices(rootPosition)
		end
		Audio.play("cheer")
		Effects.ring(at, ModelKit.GOLD, 26)
		Effects.word(at + Vector3.new(0, 5, 0), if isPizza then "PIZZA!" else "BOOMBOX!", ModelKit.GOLD)
		TroopView.cheer(player.UserId, 1.2)
	end,
	rain = function(event)
		local at = Vector3.new(event.x, Layout.PAGE_Y, event.z)
		Audio.play("splash")
		Effects.word(at + Vector3.new(0, 5, 0), "PAINT RAIN!", ModelKit.PAINTS[2])
		Effects.rain(at, SKY + 1, Balance.rain.radius, ModelKit.PAINTS, event.delay + 0.2, event.seconds)
		if event.source == "tower" then
			PerkView.spit(at + Vector3.new(0, SKY + 1, 0), event.delay)
		end
	end,
	scenery = function(event)
		SceneryView.onStroke(event, GearView.potTop(player))
	end,
	help = function(event)
		help, helpIndex, nextHelp = event.step, event.index, 0
	end,
	-- Le client de celui qui saute l'a déjà fait décoller : ceci ne sert qu'aux autres
	boost = function(event)
		if event.playerId ~= player.UserId then
			TroopView.leap(event.playerId, event.seconds)
		end
	end,
	quest = function(event)
		local owner = Story.find(event.id)
		local at = Cast.position(if owner then owner.npc else "sket")
		Audio.play("buy")
		Audio.play("cheer")
		Effects.burst(at, { ModelKit.GOLD, WHITE }, 24, 9)
		if event.isGift then
			-- Une grosse boule de papier vole jusqu'au joueur : elle l'attend dans l'interface
			Effects.label(at + Vector3.new(0, 5, 0), "A PAPER BALL!", ModelKit.GOLD, true)
			Effects.drop(at, function()
				return rootPosition() or at
			end, ModelKit.PAPER, 0.9, 9, 2.4)
			TroopView.cheer(player.UserId, 1.8)
			return
		end
		Effects.label(at + Vector3.new(0, 5, 0), `+{event.coins} coins`, ModelKit.GOLD, true)
		for _ = 1, 16 do
			local spread = Vector3.new(math.random() * 5 - 2.5, math.random() * 4, 0)
			Effects.drop(at + spread, function()
				return rootPosition() or at
			end, ModelKit.GOLD, 0.6 + math.random() * 0.5, 5 + math.random() * 4, 0.8)
		end
		TroopView.cheer(player.UserId, 1.8)
	end,
	poured = function(event)
		Audio.play("buy", 1.2)
		if event.vat == "bus" then
			BusView.burp()
		else
			Effects.burst(VAT_TOP, { ModelKit.GOLD, WHITE }, 18, 7)
		end
		TroopView.cheer(player.UserId, 1)
	end,
}

-- Ce qui répond à une consigne : elle n'a plus à rester
local DONE = { buy = true, slot = true, equip = true, boulette = true, quest = true, poured = true, turn = true }

-- Cette méthode permet de donner un coup de pinceau lorsque le bouton est actif et que la cadence le permet.
local function paint(root: BasePart)
	-- On ne peint pas en parlant
	if not PaintInput.active or DialogueView.isOpen() or os.clock() < nextStroke then
		return
	end
	nextStroke = os.clock() + Upgrades.strokeInterval(tierOf("notch"))
	GearView.swing(player)
	local position, look = root.Position, root.CFrame.LookVector
	local canReach = Layout.sceneryAt(position.X, position.Z, Balance.sceneryReach, Balance.stroke.offset)
	if Layout.onPage(position.X, position.Z, 5) or canReach then
		progress.strokes += 1
		Remotes.Stroke:FireServer(position.X, position.Z, look.X, look.Z)
		Audio.play("stroke", 0.95 + math.random() * 0.15)
	end
end

-- Cette méthode permet de faire couler l'encre des bocaux vers la cuve lorsque le joueur verse ; `vat` : laquelle (Layout.vatAt).
local function pourDrops(root: BasePart, vat: string)
	if os.clock() < nextPourDrop then
		return
	end
	nextPourDrop = os.clock() + 0.06
	local top = if vat == "bus" then BusView.top() else VAT_TOP
	Effects.drop(GearView.potTop(player), function()
		return top
	end, ModelKit.PAINTS[math.random(1, 3)], 0.5, 5, 0.8)
	Effects.drop(top, function()
		return root.Position
	end, ModelKit.GOLD, 0.55, 4, 0.55)
	Audio.play("coin", 0.9 + math.random() * 0.3)
end

-- Cette méthode permet de relire le carnet, seulement si un de ses attributs a changé : c'est demandé à chaque image.
local function readAlbum()
	local key = ""
	for _, name in ALBUM_FIELDS do
		key ..= `{player:GetAttribute(name)};`
	end
	if key ~= albumKey then
		albumKey, knownAlbum = key, Album.read(read)
	end
	return knownAlbum
end

-- Cette méthode permet de résumer l'état du joueur lorsque la consigne et l'interface se rafraîchissent.
local function describe(root: BasePart?)
	local x, z = 0, 0
	if root then
		x, z = root.Position.X, root.Position.Z
	end
	local kind, item = Upgrades.cheapest(tierOf)
	local ink, pages = player:GetAttribute("Ink") or 0, player:GetAttribute("PagesTurned") or 0
	local quest = acceptedQuest()
	local wanted = quest and quest.goal.scenery
	local cost = wanted and Balance.scenery[wanted]
	local level = if wanted then SceneryView.level(wanted) else 0
	local nearAsker = quest ~= nil and Cast.isNear()
	local coins, hasBus = player:GetAttribute("Coins") or 0, SceneryView.level("bus") >= 1
	local vatIn = Layout.vatAt(x, z, hasBus)
	local crew = nil
	if quest and quest.crew then
		local id, isOwned = Album.missing(album, quest.crew)
		crew = if id then { name = Characters.BY_ID[id].name, isOwned = isOwned } else nil
	end
	if progress.newQuay and z < Layout.QUAY.south - 8 then
		progress.newQuay = false
	end
	-- On peint les dessins du bord en se tenant juste dehors ; on ne quitte la page qu'un peu plus loin, pour ne pas hésiter
	isOnPage = Layout.onPage(x, z, if isOnPage then 10 else 5)
	return {
		isNew = player:GetAttribute("Welcomed") == false,
		help = help,
		questReady = player:GetAttribute("QuestReady") == true,
		-- Demandé seulement après une première page : avant, l'encre sert à découvrir l'atelier. Sauf s'il est déjà venu le voir.
		-- On compte ce qui manque encore : le chemin ne s'efface pas au milieu du coloriage
		questColor = if cost
				and cost.ink
				and level < 1
				and (pages >= 1 or nearAsker)
				and ink >= (if level > 0 then 1 else cost.ink)
			then wanted
			else nil,
		nearAsker = nearAsker,
		asker = quest and quest.npc,
		askerName = quest and Layout.CHARACTERS[quest.npc].name,
		wantsBridge = wanted == "bridge",
		newQuay = progress.newQuay,
		onPage = isOnPage,
		ink = ink,
		capacity = player:GetAttribute("Capacity") or 1,
		coins = coins,
		worth = coins + ink * Balance.workshop.coinsPerInk * Balance.testCoinMultiplier,
		vat = Layout.nearestVat(x, z, hasBus),
		crew = crew,
		missed = os.clock() < missedUntil,
		nextKind = kind,
		nextName = item and item.name,
		nextPrice = item and item.price,
		hasBought = progress.hasBought,
		inWorkshop = Layout.inside(Layout.WORKSHOP, x, z),
		inPour = vatIn ~= nil,
		vatIn = vatIn,
		pops = progress.pops,
		doubles = progress.doubles,
		pages = pages,
		zones = player:GetAttribute("ZonesDone") or 0,
		big = DrawingView.bigName(),
		turning = os.clock() < turningUntil,
		bridgeReady = SceneryView.isReady("bridge", pages),
		-- La quête 5 rendue, il sait s'y prendre
		gumIgnored = GumView.isIgnored() and select(2, Story.progress("pigeon", questId())) ~= "head",
		gifts = album.gifts,
		-- Quelqu'un attend, et une case est vide
		recruit = album.empty and album.waiting[1] and Characters.BY_ID[album.waiting[1]].name,
		canTryBall = read("BoulettesBought") == 0 and (read("Coins") or 0) >= album.price,
	}
end

-- Cette méthode permet de sauter les consignes du début lorsque la sauvegarde dit que le joueur les connaît déjà.
local function skipLessons()
	if player:GetAttribute("Welcomed") ~= true then
		return
	end
	progress.strokes, progress.pops, progress.doubles = 99, 99, 99
	for _, kind in Upgrades.KINDS do
		progress.hasBought = progress.hasBought or tierOf(kind) > Upgrades.START[kind]
	end
end

-- Cette méthode permet de réagir à l'arrivée de la sauvegarde, puis à chaque quête rendue : le monde se complète.
local function onQuest(isFirst: boolean)
	Cast.setQuest(questId(), isFirst)
	SketCorner.setQuest(questId(), isFirst)
	SiloView.setQuest(questId(), isFirst)
end

-- Cette méthode permet de rappeler le premier dessin à un nouveau joueur qui ne peint pas : le crayon repasse dessus.
local function remind()
	local drawing = helpIndex and DrawingView.drawings[helpIndex]
	if help == 0 or not drawing or player:GetAttribute("Welcomed") ~= false or os.clock() < nextHelp then
		return
	end
	nextHelp = os.clock() + 3
	PencilView.retrace(drawing, 1.2)
	Effects.ring(DrawingView.position(drawing.index), ModelKit.GOLD, 9)
end

-- Cette méthode permet de cadrer la page de haut lorsque le personnage apparaît : on voit son chemin, les dessins, la troupe,
-- et au fond, sous l'interface, Sket et le mur. Le joueur garde ensuite la main sur la caméra.
local function frameCamera(character: Model)
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	player.CameraMaxZoomDistance = 60
	player.CameraMinZoomDistance = 27
	task.wait(0.3)
	local camera = workspace.CurrentCamera
	local look = root.CFrame.LookVector
	camera.CFrame = CFrame.lookAt(camera.CFrame.Position, camera.CFrame.Position + Vector3.new(look.X, -0.46, look.Z))
	task.wait(0.3)
	player.CameraMinZoomDistance = 8
end

player.CharacterAdded:Connect(frameCamera)
if player.Character then
	task.spawn(frameCamera, player.Character)
end

Audio.start()

-- Cette méthode permet d'ouvrir une boulette offerte, où que soit le joueur.
local function openGift()
	if album.gifts > 0 then
		ask("gift")
	end
end

-- Cette méthode permet d'ouvrir ou de fermer le carnet ; jamais par-dessus une boulette qui s'ouvre.
local function toggleNotebook()
	if NotebookView.isOpen then
		NotebookView.close()
	elseif not OpeningView.isBusy() then
		NotebookView.open()
	end
end

PaintInput.start(Hud.start({
	bookmark = function()
		Remotes.Bookmark:FireServer()
	end,
	notebook = toggleNotebook,
	gift = openGift,
}))
OpeningView.start(onReveal)
NotebookView.start(ask)
CollectionInput.start({
	toggle = toggleNotebook,
	gift = openGift,
	close = NotebookView.close,
	strike = OpeningView.press,
})
-- À part : il attend le décor de l'atelier
task.spawn(DispenserView.start, function()
	ask("boulette")
end)
WaitingView.start()
PencilView.start()
SceneryView.start()
PerkView.start()
PropView.start()
QuayView.start()
SluiceView.start()
PigeonCorner.start()
SiloView.start()
SketCorner.start()
DialogueView.start(function(order: string, id: string)
	Remotes.Talk:FireServer(order, id)
end)
-- Combien de fois on a parlé à chacun : il ne se répète pas
local visits: { [string]: number } = {}
Cast.start(function(npc: string)
	if DialogueView.isFree() and not OpeningView.isBusy() and not NotebookView.isOpen then
		visits[npc] = (visits[npc] or 0) + 1
		DialogueView.open(npc, readQuest(), visits[npc])
	end
end)
WallView.start()
-- En parallèle : la page n'attend ni l'atelier, ni les images
task.spawn(ShopView.start, NotebookView.open)
task.spawn(function()
	-- Par des ImageLabel, pas par adresse : une adresse nue demande une version « texture » que Roblox ne prépare pas tout
	-- de suite, et l'appel échoue sans rien charger
	ContentProvider:PreloadAsync(OpeningView.images())
	local labels = {}
	for _, id in Art.all() do
		local label = Instance.new("ImageLabel")
		label.Image = id
		table.insert(labels, label)
	end
	ContentProvider:PreloadAsync(labels)
end)

-- Les attributs arrivent avec la sauvegarde : avant, rien n'est montré comme gagné à l'instant
task.spawn(function()
	while player:GetAttribute("Quest") == nil or player:GetAttribute("Posters") == nil do
		task.wait()
	end
	skipLessons()
	onQuest(true)
	WallView.refresh()
	player:GetAttributeChangedSignal("Quest"):Connect(function()
		onQuest(false)
	end)
	player:GetAttributeChangedSignal("Posters"):Connect(WallView.refresh)
end)

-- Le pont colorié ouvre l'autre rive : la couleur gagne le quai
SceneryView.onFinish = function(id: string, silent: boolean)
	if id == "bridge" then
		QuayView.color(silent)
		progress.newQuay = not silent
	elseif id == "bus" then
		BusView.open()
	end
end
local sceneryKnown = false
Remotes.Drawings.OnClientEvent:Connect(function(list)
	DrawingView.apply(list, rootPosition())
end)
Remotes.Scenery.OnClientEvent:Connect(function(list)
	SceneryView.apply(list, not sceneryKnown)
	sceneryKnown = true
end)
Remotes.Events.OnClientEvent:Connect(function(events)
	for _, event in events do
		local handler = HANDLERS[event.type]
		if DONE[event.type] then
			Objective.done(said)
		end
		if handler then
			handler(event)
		end
	end
end)
Players.PlayerRemoving:Connect(function(leaving)
	TroopView.remove(leaving)
	GearView.remove(leaving)
end)
Remotes.Ready:FireServer()

-- Cette méthode permet de situer la bombe de Mamie, au bout de son bras levé.
local function sprayFrom(): Vector3
	return Cast.position("mamie") + Vector3.new(2.4, 2, 0)
end

-- Cette méthode permet de faire jouer à Mamie ses gestes de peintre.
local function actMamie(name: string)
	Cast.act("mamie", name)
end

-- Cette méthode permet de faire vivre la conversation en cours : elle se ferme si le joueur s'éloigne, meurt ou ouvre un autre écran.
local function stepDialogue(dt: number, view, root: BasePart?)
	local npc, firstId = DialogueView.speaker()
	local isNear, face, rect = false, nil, nil
	if npc and firstId and root and not OpeningView.isBusy() and not NotebookView.isOpen then
		local x, z = root.Position.X, root.Position.Z
		local humanoid = (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
		-- Une quête rendue peut l'emmener plus loin : on lui parle encore de là où l'on était
		isNear = (Story.canTalk(npc, view.id, x, z, Story.LEAVE) or Story.canTalk(npc, firstId, x, z, Story.LEAVE))
			and humanoid ~= nil
			and humanoid.Health > 0
		face, rect = Cast.face(npc), Cast.rect(npc)
	end
	DialogueView.step(dt, view, isNear, face, rect, Hud.top())
end

local onBookmark = false
RunService.RenderStepped:Connect(function(dt)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	OpeningView.step(dt)
	showScreen()
	if not OpeningView.isBusy() then
		album = readAlbum()
	end
	local state = describe(root)
	local text, wanted = Objective.pick(state)
	local objective, goal = Objective.settle(said, text, wanted, os.clock())
	if root then
		paint(root)
		if state.vatIn and state.ink > 0 then
			pourDrops(root, state.vatIn)
		end
		-- Marcher sur le marque-page suffit ; un seul envoi par passage
		local standing = Layout.inside(Layout.BOOKMARK, root.Position.X, root.Position.Z)
		if standing and not onBookmark then
			Remotes.Bookmark:FireServer()
		end
		onBookmark = standing
	end
	-- Avant l'affichage : il règle le champ de vision dont dépend le cadrage
	BoostView.step(dt, root)
	local camera = workspace.CurrentCamera
	local screen = camera.ViewportSize
	local view = Framing.view(camera.CFrame, camera.FieldOfView, screen.X / screen.Y, root and root.Position)
	DrawingView.step(dt)
	GumView.step(dt, view)
	PencilView.step(dt, view)
	PuffView.step(dt, view)
	PageView.step(dt)
	SceneryView.step(dt, root and root.Position, Hud.bottom())
	BusView.step(dt, state.ink, state.vatIn == "bus" and state.ink > 0)
	PerkView.step(dt, root and root.Position)
	PropView.step(dt)
	TroopView.step(dt)
	MoveView.step(dt, view)
	MarkView.step(dt)
	GearView.step(dt)
	ShopView.step(dt)
	WaitingView.step(dt, album, Album.call(album, state.coins) ~= nil)
	DispenserView.step(dt, album, state.coins, os.clock() < askedUntil or OpeningView.isBusy(), root and root.Position)
	NotebookView.step(dt, album, { isHere = state.inWorkshop, coins = state.coins, earned = read("Earned") })
	Effects.step(dt)
	Trail.step(dt, root and root.Position, goal, questId())
	remind()
	WallView.step(dt)
	SketCorner.step(dt)
	SiloView.step(dt, sprayFrom, actMamie)
	if sceneryKnown and read("PagesTurned") then
		PigeonCorner.set(state.bridgeReady, SceneryView.level("bridge") >= 1)
	end
	PigeonCorner.step(dt)
	PigeonHead.step(dt)
	QuayView.step(dt, root and root.Position)
	SluiceView.step(dt, root and root.Position)
	local advance, quest = readQuest(), acceptedQuest()
	QuestMarks.step(dt, if quest and not advance.isReady then quest.needs else nil)
	stepDialogue(dt, advance, root)
	Cast.step(dt, advance, root and root.Position, DialogueView.speaker(), DialogueView.isFree(), Hud.top())
	-- La carte se tait pendant que Mamie peint. La promesse de la suite attend que les personnages deviennent le sujet : une page tournée,
	-- ou une quête déjà rendue
	local coming = Story.find(questId())
	local isTold = not SiloView.isBusy()
	local waits = coming ~= nil and Cast.isPending() and (state.pages >= 1 or Story.progress("sket", questId()) > 0)
	local face = if isTold and waits then Cast.face(coming.npc) else nil
	Hud.step(dt, {
		loading = if player:GetAttribute("Coins") == nil then os.clock() - startedAt else nil,
		quest = if isTold then quest else nil,
		-- Le numéro qu'aura la page, celui de la jauge du haut
		promise = if face then { face = face, page = coming.opensAt + 1 } else nil,
		questCount = player:GetAttribute("QuestCount") or 0,
		questReady = state.questReady,
		-- La boîte de dialogue prend la place des consignes
		objective = if DialogueView.isOpen() then "" else objective,
		inWorkshop = state.inWorkshop,
		-- Pinceau allumé d'office : la commande ne s'explique qu'à qui l'a éteint
		showHint = progress.strokes < 40 and not PaintInput.active and not DialogueView.isOpen(),
		painting = PaintInput.active,
		album = album,
		isOpening = OpeningView.isBusy(),
		isReading = NotebookView.isOpen,
	})
end)
