-- Point d'entrée client : branche les événements du serveur sur l'affichage et envoie les coups de pinceau.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
-- Le ciel à l'essai, dans Studio seulement : avant tout ce qui lit la liste des zones et des pages
local Sky = require(Shared:WaitForChild("Sky"))
if RunService:IsStudio() then
	Sky.install()
end
local Album = require(Shared:WaitForChild("Album"))
local Art = require(Shared:WaitForChild("Art"))
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))
local City = require(Shared:WaitForChild("City"))
local CloudShop = require(Shared:WaitForChild("CloudShop"))
local Clips = require(Shared:WaitForChild("Clips"))
local Drawings = require(Shared:WaitForChild("Drawings"))
local Fields = require(Shared:WaitForChild("Fields"))
local Framing = require(Shared:WaitForChild("Framing"))
local Layout = require(Shared:WaitForChild("Layout"))
local Loft = require(Shared:WaitForChild("Loft"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Objective = require(Shared:WaitForChild("Objective"))
local Orders = require(Shared:WaitForChild("Orders"))
local QuestBook = require(Shared:WaitForChild("QuestBook"))
local PaintHold = require(Shared:WaitForChild("PaintHold"))
local Pocket = require(Shared:WaitForChild("Pocket"))
local Premium = require(Shared:WaitForChild("Premium"))
local Rarity = require(Shared:WaitForChild("Rarity"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Roofs = require(Shared:WaitForChild("Roofs"))
local ShopCard = require(Shared:WaitForChild("ShopCard"))
local Sling = require(Shared:WaitForChild("Sling"))
local Species = require(Shared:WaitForChild("Species"))
local Story = require(Shared:WaitForChild("Story"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Zones = require(Shared:WaitForChild("Zones"))

local Audio = require(script:WaitForChild("Audio"))
local BoostView = require(script:WaitForChild("BoostView"))
local BrawlView = require(script:WaitForChild("BrawlView"))
local BusView = require(script:WaitForChild("BusView"))
local CameraGuard = require(script:WaitForChild("CameraGuard"))
local CardView = require(script:WaitForChild("CardView"))
local Cast = require(script:WaitForChild("Cast"))
local CastleToys = require(script:WaitForChild("CastleToys"))
local CastleView = require(script:WaitForChild("CastleView"))
local InkSign = require(script:WaitForChild("InkSign"))
local ClipView = require(script:WaitForChild("ClipView"))
local CoatView = require(script:WaitForChild("CoatView"))
local CollectionInput = require(script:WaitForChild("CollectionInput"))
local CrewView = require(script:WaitForChild("CrewView"))
local CrowdView = require(script:WaitForChild("CrowdView"))
local DialogueView = require(script:WaitForChild("DialogueView"))
local DispenserView = require(script:WaitForChild("DispenserView"))
local DrawingView = require(script:WaitForChild("DrawingView"))
local DropView = require(script:WaitForChild("DropView"))
local Effects = require(script:WaitForChild("Effects"))
local GearView = require(script:WaitForChild("GearView"))
local GlideView = require(script:WaitForChild("GlideView"))
local GrumbleView = require(script:WaitForChild("GrumbleView"))
local Hud = require(script:WaitForChild("Hud"))
local HurtView = require(script:WaitForChild("HurtView"))
local KoView = require(script:WaitForChild("KoView"))
local LiftView = require(script:WaitForChild("LiftView"))
local LoftView = require(script:WaitForChild("LoftView"))
local MarkView = require(script:WaitForChild("MarkView"))
local MotionView = require(script:WaitForChild("MotionView"))
local MusicView = require(script:WaitForChild("MusicView"))
local MonsterView = require(script:WaitForChild("MonsterView"))
local MoveView = require(script:WaitForChild("MoveView"))
local NotebookView = require(script:WaitForChild("NotebookView"))
local OpeningView = require(script:WaitForChild("OpeningView"))
local PageView = require(script:WaitForChild("PageView"))
local PaintInput = require(script:WaitForChild("PaintInput"))
local PencilView = require(script:WaitForChild("PencilView"))
local PerkShow = require(script:WaitForChild("PerkShow"))
local PerkView = require(script:WaitForChild("PerkView"))
local PigeonCorner = require(script:WaitForChild("PigeonCorner"))
local PocketView = require(script:WaitForChild("PocketView"))
local PigeonHead = require(script:WaitForChild("PigeonHead"))
local PropView = require(script:WaitForChild("PropView"))
local PuffView = require(script:WaitForChild("PuffView"))
local RoadView = require(script:WaitForChild("RoadView"))
local RoofView = require(script:WaitForChild("RoofView"))
local QuayView = require(script:WaitForChild("QuayView"))
local QuestPanel = require(script:WaitForChild("QuestPanel"))
local QuestMarks = require(script:WaitForChild("QuestMarks"))
local SceneryView = require(script:WaitForChild("SceneryView"))
local SeaView = require(script:WaitForChild("SeaView"))
local SkyView = require(script:WaitForChild("SkyView"))
local SketCorner = require(script:WaitForChild("SketCorner"))
local ShopView = require(script:WaitForChild("ShopView"))
local SignView = require(script:WaitForChild("SignView"))
local SiloView = require(script:WaitForChild("SiloView"))
local SiteView = require(script:WaitForChild("SiteView"))
local SlingView = require(script:WaitForChild("SlingView"))
local SluiceView = require(script:WaitForChild("SluiceView"))
local StoreView = require(script:WaitForChild("StoreView"))
local TalkView = require(script:WaitForChild("TalkView"))
local Trail = require(script:WaitForChild("Trail"))
local TroopView = require(script:WaitForChild("TroopView"))
local WaitingView = require(script:WaitForChild("WaitingView"))
local WallView = require(script:WaitForChild("WallView"))
local Wave = require(script:WaitForChild("Wave"))
local WhaleView = require(script:WaitForChild("WhaleView"))
local WorkshopView = require(script:WaitForChild("WorkshopView"))
local WakeView = require(script:WaitForChild("WakeView"))
local ZoneView = require(script:WaitForChild("ZoneView"))

local player = Players.LocalPlayer
local tierOf = Upgrades.reader(player)
local WHITE = Color3.new(1, 1, 1)
local WARNING = Color3.fromRGB(255, 120, 90)
-- Altitude où flottent la boombox et la bombe
local SKY = 17
-- Grosseur des gouttes et des éclats d'un dessin fini : petits, comme lui (PuffView.SIZE)
local SPARK = 0.7
-- Le « x2 » reste en grand le temps de l'apprendre : le joueur moyen en voit une trentaine en cinq minutes
local LESSON = 40
-- Fini à moins de tant de studs d'un monstre, un dessin se lève bien plus petit et éclate vite : c'est le monstre qu'on doit voir
local FOE_NEAR, FOE_SIZE, FOE_SECONDS = 15, 0.42, 0.32
-- Ce que paie un dessin dont Radin s'occupe : une zone, qui n'a pas de couleur, garde son x2
local RICH = Balance.page.freshMultiplier + Balance.moves.radin.extra
-- Une demande sans réponse après ce délai est oubliée : les boutons ne restent jamais bloqués
local ASK_SECONDS = 1.5
-- Une goutte de peinture vole vers Big Grumble toutes les tant de secondes, tant qu'on peint à côté de lui
local SPLASH_EVERY = 0.9

-- Vrai une fois le décor connu : ce qui se colorie ensuite se fête
local sceneryKnown = false
-- Ce que le joueur a déjà fait, pour ne lui montrer que la consigne suivante
local progress = { pops = 0, doubles = 0 }
local said, isOnPage = Objective.memory(), false
-- Le moins cher de ce que vend le kiosque à qui n'y a jamais rien acheté : la première case, ou la première boulette
local KIOSK_PRICE = math.min(Upgrades.slotPrice(Upgrades.START.scribble + 1) :: number, Upgrades.boulettePrice({}))
local nextSplash = 0
local nextStroke, nextPourDrop, combo, comboAt, turningUntil = 0, 0, 0, 0, 0
-- Dessins que le dernier coup vient de finir
local wave = Wave.new()
-- Page qui se tourne jusqu'à `turningUntil`
local turningField: string? = nil
-- Aides déjà données à un nouveau joueur (voir Balance.welcome), et prochain rappel du premier dessin
local help, helpIndex, nextHelp = 0, nil, 0
local startedAt = os.clock()
-- Carnet affiché (Album) : figé pendant une ouverture, pour ne rien trahir ; `askedUntil` : une demande est en route
local album = Album.read(function()
	return nil
end)
local askedUntil = 0
local albumKey, knownAlbum = "", album

-- Carnet de quêtes du joueur (QuestBook), et celles qu'il mène (QuestBook.accepted) ; vides tant que la sauvegarde n'est pas là
local book: any, accepted: any = {}, {}
-- Celles que montre le panneau : les mêmes, ou l'essai demandé dans Studio
local listed: any, previewed: any = {}, nil

-- Cette méthode permet de lister les quêtes acceptées pour le panneau et le bouton des quêtes (QuestLog). Dans Studio, l'attribut
-- `QuestPreview` de workspace en montre autant qu'on veut, pour essayer la liste.
local function listedQuests()
	local preview = if RunService:IsStudio() then workspace:GetAttribute("QuestPreview") else nil
	if type(preview) ~= "number" then
		listed, previewed = accepted, nil
	elseif preview ~= previewed then
		listed, previewed = {}, preview
		for index = 1, preview do
			local sample = Story.list()[(index - 1) % #Story.list() + 1]
			local count = index % ((sample.goal.count or 1) + 1)
			table.insert(listed, { quest = sample, count = count, isReady = index % 3 == 2 })
		end
	end
	return listed
end

-- Cette méthode permet de connaître la position du joueur lorsqu'un effet part de lui ou va vers lui.
local function rootPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root and root.Position
end

-- Cette méthode permet de situer le haut de la cuve du joueur, dans son atelier.
local function vatTop(): Vector3
	return WorkshopView.vatTop(player:GetAttribute("Workshop"))
end

-- Cette méthode permet d'envoyer l'encre d'un dessin vers les bocaux, avec son nombre, lorsqu'il éclate ; près d'un monstre qui annonce son coup,
-- rien que deux gouttes. `isJoined` : la suite d'un même coup, son encre s'ajoute au nombre déjà affiché.
local function sendInk(at: Vector3, event, color: Color3, count: number, isJoined: boolean?)
	local isTense = MonsterView.isTense(at)
	if event.full then
		-- La jauge le dit déjà : rien de plus dans le monde
		Hud.shakeFull()
		return
	end
	for _ = 1, if isTense then 2 else count do
		local spread = Vector3.new(math.random() * 4 - 2, math.random() * 3, math.random() * 4 - 2)
		Effects.drop(at + spread, function()
			return GearView.potTop(player)
		end, if event.double then ModelKit.GOLD else color, 0.45 + math.random() * 0.3, 3 + math.random() * 3, 0.55)
	end
	if isTense then
		return
	end
	-- Les dessins enchaînés montent la gamme
	combo = if os.clock() - comboAt < 1.6 then math.min(combo + 1, 14) else 0
	comboAt = os.clock()
	if event.double then
		Audio.play("double", 1 + combo * 0.04)
		-- Un coup part, ou arrive : le gain s'allège pour le laisser voir
		local isLight = event.move ~= nil or event.source == "move"
		Effects.burst(at, { ModelKit.GOLD, color, WHITE }, if isLight then 3 else 7, 4.2, SPARK)
		-- Le panneau « peinture fraîche » paie x4 au lieu de x2 (`times`), et Radin ajoute toujours la même part, sauf sur une zone du grand dessin
		local isRich = event.move == "radin" and event.color ~= nil
		local times = (event.times or 2) + (if isRich then RICH - 2 else 0)
		Effects.gain(at, event.ink, times, not isLight and progress.doubles <= LESSON, isJoined)
	else
		Audio.play("pop", 1 + combo * 0.04)
		Effects.burst(at, { color, WHITE }, 4, 3.5, SPARK)
		Effects.gain(at, event.ink, 1, false, isJoined)
	end
end

-- Cette méthode permet de montrer un dessin fini : il se lève en volume, puis éclate en encre. La boombox et la bombe
-- donnent leur encre tout de suite et s'envolent le temps de leur effet (`event.effect`) ; sans lui, elles éclatent comme les autres.
local function onPop(event)
	local drawing = DrawingView.drawings[event.index]
	if not drawing then
		return
	end
	local at, color = DrawingView.position(event.index), DrawingView.color(event.index)
	progress.pops += 1
	progress.doubles += if event.double then 1 else 0
	GearView.tint(player, color)
	Hud.tint(color)
	if drawing.zone then
		sendInk(at + Vector3.new(0, 1, 0), event, color, 4)
		return
	end
	local kind = Drawings.KINDS[drawing.kind]
	-- Celui dont le gribouillis fait un coup lui laisse la place
	local isStruck = event.source == "move"
	local size = DrawingView.sizeOf(drawing) * (if event.move or isStruck then PuffView.STRUCK_SIZE else PuffView.SIZE)
	-- Ni le monstre, ni les jetons qu'il vient de laisser ne se cachent derrière un dessin levé
	local isByFoe = #MonsterView.around(at, FOE_NEAR) > 0 or DropView.isNear(at, FOE_NEAR)
	size *= if isByFoe then FOE_SIZE else 1
	local view = MoveView.view
	local isInWay = isByFoe
		and (MonsterView.isTense(at) or view ~= nil and MonsterView.isHiddenBy(view, at, size * 0.5, size * 1.2))
	if not event.effect and MoveView.isEaten(event.index) or SiloView.isWatched(rootPosition()) or isInWay then
		-- Krok l'a avalé, ou il cacherait la fresque que Mamie peint, ou un monstre : il ne se lève pas
		sendInk(at + Vector3.new(0, 1, 0), event, color, 4)
		return
	end
	if event.effect then
		Audio.play("rise", 1.1 + math.random() * 0.15)
		sendInk(at + Vector3.new(0, 2, 0), event, color, 4)
		PuffView.rise(kind.fill, {
			at = at,
			width = size * PuffView.EFFECT_SIZE,
			height = size * PuffView.EFFECT_SIZE,
			hold = if event.effect == "beat" then PuffView.BEAT else Balance.rain.seconds + 0.6,
			flyTo = SKY,
			onBurst = function(where)
				Effects.burst(where, { color, WHITE }, 7, 4.2, SPARK)
			end,
		})
		return
	end
	-- Un coup qui en finit beaucoup les lève en vague : la page reste lisible
	local rank = if isStruck then Wave.join(wave, os.clock()) else 1
	local stand = if isStruck then PuffView.STRUCK_STAND else PuffView.STAND
	local place = Wave.place(rank, if isByFoe then FOE_SECONDS else stand)
	local here = DrawingView.here
	local function rise()
		-- La page a tourné, ou il est parti sur une autre : trop tard
		if rank > 1 and (DrawingView.here ~= here or os.clock() < turningUntil) then
			return
		end
		Audio.play("rise", 1.1 + math.random() * 0.15)
		PuffView.rise(kind.fill, {
			at = at,
			width = size * place.size,
			height = size * place.size,
			hold = place.hold,
			onBurst = function(where)
				local drops = if rank > Wave.NEAR then 2 elseif event.double and not event.move then 6 else 4
				sendInk(where, event, color, drops, rank > 1)
			end,
		})
	end
	if place.delay > 0 then
		task.delay(place.delay, rise)
	else
		rise()
	end
end

-- Cette méthode permet de fêter un monstre battu : la gomme de la quête 5 recrache la tête de Pigeon.
local function onBeaten(at: Vector3)
	if Cast.isWaiting("pigeonGum") then
		PigeonHead.expect()
		PigeonHead.launch(at, function()
			return Cast.crown("pigeon")
		end)
	end
	TroopView.cheer(player.UserId, 1.2)
end

-- Temps laissé au grand dessin levé pour apparaître avant d'effacer celui du sol
local LIFT_SECONDS = 0.07

-- Cette méthode permet de tourner la page à l'écran : le grand dessin se lève, joue son moment, puis la feuille s'en va.
local function onTurn(event)
	local settings = Balance.page
	local id = event.field
	turningUntil, turningField = os.clock() + settings.riseSeconds + settings.turnSeconds, id
	MoveView.cut()
	PageView.turn(id, settings.riseSeconds, settings.turnSeconds, DrawingView.visibleSheets, DrawingView.clear)
	-- Le dessin debout met une image à se dessiner : celui du sol l'attend, sinon la page reste vide un instant
	task.delay(LIFT_SECONDS, DrawingView.hideBig, id)
	local center = DrawingView.center(id)
	WallView.origin = center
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
			Effects.label(where, `{Drawings.BIG_ART[event.big].title} DONE!\n+{event.coins} coins`, ModelKit.GOLD, true)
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

-- Cette méthode permet de nommer l'écran ouvert : "Notebook" (le carnet), "Quests", "Store" (la boutique en Robux), "Crew" (l'équipe), "Shop" (une étagère), "Spyglass" (la longue-vue), ou nil. Il n'y en a
-- jamais deux.
local function openPanel(): string?
	return if NotebookView.isOpen
		then "Notebook"
		elseif QuestPanel.isOpen then "Quests"
		elseif StoreView.isOpen then "Store"
		elseif CrewView.isOpen then "Crew"
		elseif ShopView.isOpen or CoatView.isOpen then "Shop"
		elseif CastleToys.isSpying() then "Spyglass"
		else nil
end

-- Cette méthode permet de fermer le panneau ouvert, quel qu'il soit.
local function closePanels()
	NotebookView.close()
	QuestPanel.close()
	StoreView.close()
	CrewView.close()
	CoatView.close()
end

-- Cette méthode permet de commencer à regarder les étagères d'une boutique, si rien d'autre n'est ouvert. Le kiosque ouvert est découvert : sa
-- consigne ne reviendra jamais.
local function openShop(shop: string)
	if not openPanel() and not OpeningView.isBusy() and not DialogueView.isOpen() then
		local lesson = player:GetAttribute("Lesson") or ""
		-- Envoyé là pour acheter : le kiosque s'ouvre sur ce qu'il peut payer
		ShopView.open(shop, if lesson == "kiosk" and shop == Upgrades.KIOSK then player:GetAttribute("Coins") else nil)
		if ShopView.isOpen and shop == Upgrades.KIOSK and lesson ~= "" then
			Remotes.Collection:FireServer("kiosk")
			Objective.done(said)
		end
	end
end

-- Cette méthode permet de suivre l'écran ouvert : les commandes changent avec lui. Les touches du dialogue sont dans DialogueView ; une invite
-- voisine ne répond pas au même appui que lui.
local function showScreen()
	CollectionInput.show(
		if OpeningView.isBusy()
			then "Opening"
			elseif openPanel() then openPanel()
			elseif DialogueView.isOpen() then "Dialogue"
			else nil
	)
end

-- Cette méthode permet d'expliquer un refus au bon endroit : dans l'écran de l'équipe ou sur la fiche de l'article s'ils sont ouverts, sinon
-- au-dessus du lieu concerné.
local function refuse(reason: string?, at: Vector3?)
	local words = Album.why(reason)
	if CrewView.isOpen then
		CrewView.refuse(words)
		return
	elseif ShopView.isOpen then
		ShopView.refuse(reason)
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
		refuse(event.reason)
		return
	end
	if not event.isGift then
		DispenserView.shake()
		Audio.play("coin", 0.6)
	end
	closePanels()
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

-- Cette méthode permet de fêter une case achetée au kiosque, ou un échange dans l'équipe, à l'atelier.
local function onCrew(event)
	askedUntil = 0
	if not event.ok then
		refuse(if event.type == "equip" and event.reason == "far" then "home" else event.reason)
		return
	end
	album = Album.read(read)
	if event.type == "slot" then
		ShopView.confirm("scribble", event.slot, ShopCard.slotNews(event.gift, event.starter))
	else
		CrewView.confirm(event)
		TroopView.cheer(player.UserId, 1.6)
	end
end

-- Cette méthode permet de fêter un achat, ou d'expliquer un refus, lorsque le serveur a répondu.
local function onBuy(event)
	askedUntil = 0
	if event.ok then
		-- Le planeur n'a pas de bouton à lui : le geste se dit au moment où on l'achète
		ShopView.confirm(event.kind, event.tier, if event.kind == "glider" then "Jump twice to fly!" else nil)
	else
		refuse(event.reason)
	end
end

-- Cette méthode permet de savoir vers où vole ce que le joueur reçoit.
local function toPlayer(): Vector3
	return rootPosition() or GearView.potTop(player)
end

-- Cette méthode permet de montrer la réponse du serveur à une demande de papier calque : devant le manteau de Smudge, ou dans l'écran de l'équipe.
local function onClips(event)
	askedUntil = 0
	if CoatView.isOpen then
		CoatView.answer(event)
	elseif not event.ok then
		refuse(event.reason)
	else
		Audio.play("double", 1.3)
	end
end

-- Cette méthode permet de montrer ce que fait un objet de poche, ou pourquoi il ne peut pas servir ici.
local function onPocket(event)
	askedUntil = 0
	if not event.ok then
		refuse(event.reason)
	elseif event.item == "sign" then
		SignView.place(event)
	elseif event.item == "stencil" then
		Audio.play("spray")
	else
		MonsterView.anger(event)
	end
end

-- Cette méthode permet de montrer la réponse du serveur à la boutique en Robux : l'achat se fête dans le monde, boutique fermée, pour qu'on voie l'effet ; un
-- refus se dit sur le bouton de l'article.
local function onStore(event)
	askedUntil = 0
	if event.act == "pour" then
		if not event.ok then
			Audio.play("deny")
			Effects.label(toPlayer() + Vector3.new(0, 3, 0), "Your jars are empty!", WARNING)
		end
	elseif event.ok then
		StoreView.close()
		PerkShow.cheer(event.item)
		if event.item == "shower" and not isOnPage then
			-- Elle attend : rien ne tombe à côté
			Effects.label(toPlayer() + Vector3.new(0, 5, 0), "Go to a page!", ModelKit.GOLD, true)
		end
	elseif event.item then
		StoreView.refuse(event.item, event.reason)
	end
end

-- Cette méthode permet de faire tomber notre joueur : tout ce qu'il regardait se ferme, tout vol s'arrête, et la caméra lui revient.
local function onKo(event)
	closePanels()
	PocketView.close()
	ShopView.close(true)
	DialogueView.close()
	SlingView.cancel()
	LiftView.cancel()
	GlideView.cancel()
	RoadView.cancel()
	BoostView.cancel()
	local character = player.Character
	KoView.onKo(event, character and character:FindFirstChild("HumanoidRootPart") :: BasePart?)
end

-- Cette méthode permet de le relever devant son atelier.
local function onWake(event)
	-- Une étagère ouverte entre-temps n'est plus devant lui
	ShopView.close(true)
	local character = player.Character
	KoView.onWake(event, character and character:FindFirstChild("HumanoidRootPart") :: BasePart?)
end

-- Cette méthode permet de faire éternuer la baleine : qui était sur sa langue s'envole, et ce qu'il lisait se ferme. Chez les autres, on ne voit que lui.
local function onSneeze(event)
	local isOurs = event.playerId == player.UserId
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if isOurs then
		WhaleView.onSneeze(root ~= nil and Layout.zoneAt(root.Position.X, root.Position.Z) == "deep")
	end
	if not event.flies then
		return
	end
	if isOurs then
		closePanels()
		DialogueView.close()
	end
	SlingView.onEvent(event, root, true)
end

-- Cette méthode permet de situer d'où viennent des jetons qui ne sont pas ceux d'un monstre : du pot de Kado, ou de la baleine. Ceux-là pleuvent là où le
-- joueur retombe, ou sortent de sa gueule s'il est resté à terre.
local function launchOf(event)
	if event.by == "kado" then
		local at = TroopView.place(player.UserId, event.by)
		return at and { from = at + Vector3.new(0, 4, 0), wait = 0.26, seconds = 0.5 }
	elseif event.by ~= "sneeze" then
		return nil
	elseif SlingView.isFlying() then
		local ground = Layout.groundAt(event.x, event.z)
		return { from = Vector3.new(event.x, ground + 40, event.z), wait = Sling.FLIGHT - 0.2, seconds = 0.55 }
	end
	return { from = WhaleView.mouth(), wait = 0.1, seconds = 0.9 }
end

-- Un étage de la cité vient d'être fini, bouton tenu : le serveur attend qu'on le relâche pour verser dans le suivant
local hasFinished = false

local HANDLERS = {
	clips = onClips,
	pocket = onPocket,
	store = onStore,
	clipDrop = ClipView.onDrop,
	clip = function(event)
		ClipView.onTake(event, toPlayer)
	end,
	-- Le calque est plein : un exemplaire de plus
	traced = function(event)
		local words = `{Characters.BY_ID[event.id].name} copied!`
		Audio.play("cheer")
		Effects.label(
			toPlayer() + Vector3.new(0, 5, 0),
			if event.hasStar then words .. " NEW STAR!" else words,
			ModelKit.GOLD,
			true
		)
		TroopView.cheer(player.UserId, 1.8)
	end,
	order = function(event)
		Audio.play("buy")
		ClipView.pay(Cast.position(Orders.NPC), event.clips, nil, toPlayer, event.coins)
	end,
	pop = onPop,
	ko = onKo,
	wake = onWake,
	turn = onTurn,
	scribble = TroopView.onEvent,
	move = MoveView.onEvent,
	monster = function(event)
		if event.act == "strike" and event.isHit then
			HurtView.flash()
		end
		if event.act == "appear" and Species.BY_ID[event.species].isBoss then
			event.from = GrumbleView.place()
		end
		MonsterView.onEvent(event, onBeaten)
	end,
	grumble = GrumbleView.onEvent,
	drop = function(event)
		local gear = GearView.gears[player]
		DropView.onDrop(
			event,
			GearView.potTop(player),
			if gear then gear.color else ModelKit.PAINTS[1],
			launchOf(event)
		)
	end,
	take = function(event)
		DropView.onTake(event, function()
			return GearView.potTop(player)
		end)
	end,
	buy = onBuy,
	boulette = onBoulette,
	slot = onCrew,
	equip = onCrew,
	-- Le joueur vient d'entrer sur une autre page à farmer
	field = function(event)
		local left = DrawingView.here
		if left.field.id ~= event.field then
			DrawingView.enter(event.field)
			MonsterView.enter()
			Effects.stopRains()
		end
	end,
	beat = function(event)
		local at = Vector3.new(event.x, Layout.groundAt(event.x, event.z), event.z)
		if event.source == "truck" then
			PerkView.takeSlices(rootPosition)
		end
		Audio.play("cheer")
		if not MonsterView.isTense(at, 26) then
			-- Pas de mot : le carré en haut à droite dit ce qui agit (BuffView)
			Effects.ring(at, ModelKit.GOLD, 18)
		end
		TroopView.cheer(player.UserId, 1.2)
	end,
	rain = function(event)
		local at = Vector3.new(event.x, Layout.groundAt(event.x, event.z), event.z)
		-- Le château d'eau tout juste fini surgit d'abord : sa goutte part ensuite, et vole toujours le même temps
		local flight = if event.source == "tower" then math.min(event.delay, Balance.perks.tower.delay) else event.delay
		task.delay(event.delay - flight, function()
			-- `isBack` : elle tombait déjà quand il est parti, elle reprend
			if not event.isBack then
				Audio.play("splash")
				if not MonsterView.isTense(at) then
					Effects.word(at + Vector3.new(0, 5, 0), "PAINT RAIN!", ModelKit.PAINTS[2])
				end
			end
			if event.source == "tower" then
				PerkView.spit(at + Vector3.new(0, SKY + 1, 0), flight)
			end
		end)
		Effects.rain(at, SKY + 1, Balance.rain.radius, ModelKit.PAINTS, event.delay + 0.2, event.seconds, SPARK)
	end,
	-- Le serveur accepte, ou dit pourquoi pas ; le vol des autres emporte leur troupe
	sling = function(event)
		if event.playerId == player.UserId then
			askedUntil = 0
		end
		if event.ok then
			local character = player.Character
			SlingView.onEvent(event, character and character:FindFirstChild("HumanoidRootPart") :: BasePart?)
		elseif event.playerId == player.UserId then
			refuse(event.reason)
		end
	end,
	glideNo = GlideView.onRefused,
	road = RoadView.onRoad,
	roadNo = RoadView.onRefused,
	city = function(event)
		hasFinished = hasFinished or event.result == "finish"
		CastleView.onCity(event)
		SiteView.onCity(event)
	end,
	-- La feuille du haricot et le toboggan : accepté, ou pourquoi pas ; le vol des autres emporte leur troupe
	lift = function(event)
		if event.playerId == player.UserId then
			askedUntil = 0
		end
		if event.ok then
			LiftView.onLift(event)
		elseif event.playerId == player.UserId and event.reason == "heavy" then
			-- L'avion le montre lui-même : rien au milieu de l'écran
			LiftView.refuse()
		elseif event.playerId == player.UserId then
			refuse(event.reason)
		end
	end,
	-- Sur un étage du château qui n'est pas à lui : le nuage l'en ramène ; s'il n'y est toujours pas, le serveur l'y pose (`isHard`)
	cityBack = function(event)
		if not event.isHard then
			RoadView.onCaught({
				playerId = event.playerId,
				toX = event.x,
				toY = event.y,
				toZ = event.z,
				seconds = event.seconds,
				ink = 0,
			})
		end
	end,
	caught = function(event)
		if event.playerId == player.UserId then
			GlideView.cancel()
		end
		RoadView.onCaught(event)
		-- Sa troupe saute après lui, chacun de là où il est
		TroopView.ride(
			event.playerId,
			Vector3.new(event.x, event.y, event.z),
			Vector3.new(event.toX, event.toY, event.toZ),
			true
		)
	end,
	-- Départ d'essai (server/TrialStart) : une partie déjà avancée arrive d'un coup. Rien n'en est à fêter, ni à apprendre
	trial = function()
		progress.pops, progress.doubles, sceneryKnown = 99, 99, false
		CastleView.forget()
		SiteView.forget()
		GrumbleView.forget()
		Objective.done(said)
	end,
	sneezeWarn = WhaleView.onWarn,
	sneeze = onSneeze,
	scenery = function(event)
		SceneryView.onStroke(event, GearView.potTop(player))
	end,
	help = function(event)
		help, helpIndex, nextHelp = event.step, event.index, 0
	end,
	-- Une porte vient de s'ouvrir : sa vitre attend qu'on la traverse (ZoneView)
	zone = function(event)
		Audio.play("cheer")
		Effects.label(
			(rootPosition() or Vector3.zero) + Vector3.new(0, 6, 0),
			`{Zones.BY_ID[event.id].name} is open!`,
			ModelKit.GOLD,
			true
		)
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
		ClipView.pay(at, event.clips, event.sheets, toPlayer)
		if event.isGift then
			-- Une grosse boule de papier vole jusqu'au joueur : elle l'attend dans l'interface
			Effects.label(at + Vector3.new(0, 5, 0), "A PAPER BALL!", ModelKit.GOLD, true)
			Effects.drop(at, function()
				return rootPosition() or at
			end, ModelKit.PAPER, 0.9, 9, 2.4)
			TroopView.cheer(player.UserId, 1.8)
			return
		end
		if event.coins <= 0 then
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
		Audio.play("cash")
		if event.vat == "bus" then
			BusView.burp()
		elseif event.vat == "sky" then
			Effects.burst(RoadView.vatTop(), { ModelKit.GOLD, WHITE }, 18, 7)
		elseif event.vat == "fly" then
			PerkShow.burp()
		else
			WorkshopView.burp(player:GetAttribute("Workshop"))
			Effects.burst(vatTop(), { ModelKit.GOLD, WHITE }, 18, 7)
		end
		TroopView.cheer(player.UserId, 1)
	end,
}

-- Événements qui parlent de dessins par leur numéro sur la page
local ABOUT_DRAWINGS = { pop = true, move = true, help = true }

-- Cette méthode permet de désigner les dessins d'un événement par leur clé (DrawingView.key) : il se joue ainsi sur sa page, même si le joueur
-- l'a quittée entre-temps.
local function locate(event)
	if not ABOUT_DRAWINGS[event.type] then
		return
	end
	event.index = event.index and DrawingView.key(event.field, event.index)
	for at, index in event.targets or {} do
		event.targets[at] = DrawingView.key(event.field, index)
	end
end

-- Ce qui répond à une consigne : elle n'a plus à rester
local DONE = { buy = true, slot = true, equip = true, boulette = true, quest = true, poured = true, turn = true }

-- Cette méthode permet de savoir si le joueur est debout, sans rien d'ouvert devant lui, pas même un dialogue ; sinon, l'appui en cours est
-- oublié (PaintHold), il faudra appuyer de nouveau.
local function canPaint(): boolean
	return PaintHold.isUp(player.Character)
		and not GlideView.isFlying()
		and not KoView.isDown()
		and not openPanel()
		and not OpeningView.isBusy()
		and not DialogueView.isOpen()
		and not WakeView.isOn()
end

-- Cette méthode permet de savoir si la boutique du château est ouverte à ce joueur : son étage est peint. Les autres le sont toujours.
local function hasShop(shop: string): boolean
	if shop ~= CloudShop.ID then
		return true
	end
	return ZoneView.open()[Sky.ID] == true
		and City.read(player:GetAttribute("City") :: string?).castle.floors >= CloudShop.STOREY
end

-- Cette méthode permet de donner un coup de pinceau lorsque le bouton est maintenu et que la cadence le permet.
local function paint(root: BasePart?)
	local isStroke = PaintInput.step(root ~= nil and canPaint(), os.clock() >= nextStroke)
	GearView.isPainting = PaintInput.isActive()
	if not isStroke or not root then
		return
	end
	nextStroke = os.clock() + Upgrades.strokeInterval(tierOf("notch"))
	GearView.swing(player)
	local position, look = root.Position, root.CFrame.LookVector
	local boss = MonsterView.bossAt()
	if boss and isOnPage and os.clock() >= nextSplash then
		-- C'est sa peinture qui blesse l'orage : elle y vole, une goutte de temps en temps
		nextSplash = os.clock() + SPLASH_EVERY
		local gear, spread = GearView.gears[player], Vector3.new(math.random() * 6 - 3, 5 + math.random() * 3, 0)
		Effects.drop(position + look * 3, function()
			return (MonsterView.bossAt() or boss) + spread
		end, if gear then gear.color else ModelKit.PAINTS[1], 0.5, 5, 0.9)
	end
	local canReach = Layout.sceneryAt(position.X, position.Z, Balance.sceneryReach, Balance.stroke.offset)
	if Fields.onAny(position.X, position.Z, 5) or canReach or CastleView.canPaint(position, look) then
		Remotes.Stroke:FireServer(position.X, position.Z, look.X, look.Z)
	end
end

-- Cette méthode permet de faire couler l'encre des bocaux vers la cuve lorsque le joueur verse, sa troupe avec lui : plus elle est grande, plus il en
-- vole, et plus vite c'est fini (TroopView.nextPourer). `vat` : laquelle (Layout.vatAt).
local function pourDrops(root: BasePart, vat: string)
	if os.clock() < nextPourDrop then
		return
	end
	-- Le versement éclair se voit : deux fois plus de gouttes
	local isQuick = string.find(player:GetAttribute("StoreOwned") or "", "pour=", 1, true) ~= nil
	nextPourDrop = os.clock() + 0.06 / (if isQuick then Premium.pour.times else 1)
	local top = if vat == "bus"
		then BusView.top()
		elseif vat == "sky" then RoadView.vatTop()
		elseif vat == "fly" then PerkShow.vatTop() or root.Position + Vector3.new(0, 6, 0)
		else vatTop()
	Effects.drop(GearView.potTop(player), function()
		return top
	end, ModelKit.PAINTS[math.random(1, 3)], 0.5, 5, 0.8)
	Effects.drop(top, function()
		return root.Position
	end, ModelKit.GOLD, 0.55, 4, 0.55)
	local helper = TroopView.nextPourer(player.UserId)
	if helper then
		Effects.drop(helper, function()
			return top
		end, ModelKit.PAINTS[math.random(1, 3)], 0.6, 6, 0.8)
	end
end

-- Cette méthode permet de relire le carnet, seulement si un de ses attributs a changé : c'est demandé à chaque image.
local function readAlbum()
	local key = ""
	for _, name in Album.FIELDS do
		key ..= `{player:GetAttribute(name)};`
	end
	if key ~= albumKey then
		albumKey, knownAlbum = key, Album.read(read)
	end
	return knownAlbum
end

-- Trombones du joueur (Clips.read), relus seulement quand un de leurs attributs a changé
local clipsKey, knownClips = "", Clips.read(read)
local CLIP_FIELDS = { "Clips", "ClipsFound", "ClipSpots", "Sheets", "Trace" }

-- Cette méthode permet de relire ses trombones : c'est demandé à chaque image.
local function readClips()
	local key = ""
	for _, name in CLIP_FIELDS do
		key ..= `{player:GetAttribute(name)};`
	end
	if key ~= clipsKey then
		clipsKey, knownClips = key, Clips.read(read)
	end
	return knownClips
end

-- Cette méthode permet de nommer l'appareil de jeu, dont dépend la commande à écrire.
local function deviceName(): string
	local input = UserInputService.PreferredInput
	return if input == Enum.PreferredInput.Touch
		then "touch"
		elseif input == Enum.PreferredInput.Gamepad then "pad"
		else "mouse"
end

-- Cette méthode permet de résumer l'état du joueur lorsque la consigne et l'interface se rafraîchissent.
local function describe(root: BasePart?)
	local x, z = 0, 0
	if root then
		x, z = root.Position.X, root.Position.Z
	end
	local _, item = Upgrades.cheapest(tierOf, hasShop)
	local pages = player:GetAttribute("PagesTurned") or 0
	local workshop = player:GetAttribute("Workshop")
	local vatIn = Layout.vatAt(x, z, SceneryView.level("bus") >= 1, workshop)
		or (if player:GetAttribute("FlyPour") == true then "fly" else nil)
	-- On peint les dessins du bord en se tenant juste dehors ; on ne quitte la page qu'un peu plus loin, pour ne pas hésiter
	isOnPage = Fields.onAny(x, z, if isOnPage then 10 else 5)
	return {
		isNew = player:GetAttribute("Welcomed") == false,
		-- Un joueur qui revient en a fini des dizaines (skipLessons)
		isLearning = progress.pops == 0 and player:GetAttribute("Welcomed") ~= nil,
		help = help,
		device = deviceName(),
		lesson = player:GetAttribute("Lesson") or "",
		kioskPrice = KIOSK_PRICE,
		onPage = isOnPage,
		ink = player:GetAttribute("Ink") or 0,
		capacity = player:GetAttribute("Capacity") or 1,
		coins = player:GetAttribute("Coins") or 0,
		nextShop = item and item.shop,
		nextName = item and item.name,
		nextPrice = item and item.price,
		-- L'équipe ne se change que chez soi (le serveur juge)
		inWorkshop = Layout.atHome(x, z, workshop),
		inPour = vatIn ~= nil,
		vatIn = vatIn,
		pages = pages,
		bigless = DrawingView.here.field.big == nil,
		turning = os.clock() < turningUntil and DrawingView.here.field.id == turningField,
	}
end

-- Cette méthode permet de sauter les consignes du début lorsque la sauvegarde dit que le joueur les connaît déjà.
local function skipLessons()
	if player:GetAttribute("Welcomed") ~= true then
		return
	end
	progress.pops, progress.doubles = 99, 99
end

-- Cette méthode permet de réagir à l'arrivée de la sauvegarde, puis à chaque quête rendue : le monde se complète.
local function onQuest(isFirst: boolean)
	book = QuestBook.read(player:GetAttribute("Quests"))
	accepted = QuestBook.accepted(book)
	City.join(player:GetAttribute("City"), book)
	Orders.join(player:GetAttribute("Order"), book, accepted)
	Orders.hint(player:GetAttribute("ClipsFound"), book, accepted)
	Cast.setBook(book, isFirst)
	SketCorner.setQuest(book, isFirst)
	SiloView.setQuest(book, isFirst)
end

-- Cette méthode permet de rappeler le premier dessin à un nouveau joueur qui ne peint pas : le crayon repasse dessus.
local function remind()
	local drawing = helpIndex and DrawingView.drawings[helpIndex]
	if help == 0 or not drawing or player:GetAttribute("Welcomed") ~= false or os.clock() < nextHelp then
		return
	end
	nextHelp = os.clock() + 3
	PencilView.retrace(drawing, 1.2)
end

-- À l'arrivée, la caméra regarde un peu à droite du parc (degrés) : on y voit la page, la porte des quais, la rampe et la porte de la fête, la grande roue et le volcan
local ARRIVAL_TURN = 14
-- De plus loin et moins penchée : l'horizon passe sous la jauge d'encre
local ARRIVAL_ZOOM, ARRIVAL_TILT = 32, -0.2
-- Elle vise tant de studs au-dessus de lui : il est dans le tiers bas, le monde au-dessus. Dès qu'il marche, elle revient sur lui en `ARRIVAL_EASE` s
local ARRIVAL_LIFT, ARRIVAL_EASE = 7, 1.4
-- Temps pendant lequel son angle est tenu, à l'arrivée comme après une chute
local ARRIVAL_HOLD = 1.5

-- Cette méthode permet de cadrer le monde de haut lorsque le personnage apparaît devant son atelier : le parc à gauche, et au fond tout ce qui
-- l'attend. Le joueur garde ensuite la main sur la caméra.
local function frameCamera(character: Model)
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	player.CameraMaxZoomDistance = 60
	player.CameraMinZoomDistance = ARRIVAL_ZOOM
	task.wait(0.3)
	local camera = workspace.CurrentCamera
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.CameraOffset = Vector3.new(0, ARRIVAL_LIFT, 0)
	local ahead = CFrame.Angles(0, -math.rad(ARRIVAL_TURN), 0) * root.CFrame.LookVector
	local wanted = Vector3.new(ahead.X, ARRIVAL_TILT, ahead.Z).Unit
	-- La caméra de Roblox peut démarrer après nous, ou reprendre son angle un peu après une réapparition : on tient le nôtre un instant, sauf si le
	-- joueur part déjà
	local held = 0
	while held < ARRIVAL_HOLD and root.Parent and humanoid.MoveDirection.Magnitude < 0.1 do
		if camera.CFrame.LookVector:Dot(wanted) < 0.999 then
			camera.CFrame = CFrame.lookAt(camera.CFrame.Position, camera.CFrame.Position + wanted)
		end
		held += RunService.RenderStepped:Wait()
	end
	player.CameraMinZoomDistance = 8
	while root.Parent and humanoid.MoveDirection.Magnitude < 0.1 do
		RunService.RenderStepped:Wait()
	end
	local since = 0
	while root.Parent and since < ARRIVAL_EASE do
		since += RunService.RenderStepped:Wait()
		local left = 1 - math.min(since / ARRIVAL_EASE, 1)
		humanoid.CameraOffset = Vector3.new(0, ARRIVAL_LIFT * left * left * (3 - 2 * left), 0)
	end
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

-- Cette méthode permet d'ouvrir un panneau, ou de le fermer s'il l'est déjà ; jamais par-dessus une boulette qui s'ouvre ni un personnage
-- qui parle, et un seul à la fois.
local function toggle(view)
	local wasOpen = view.isOpen
	closePanels()
	if not wasOpen and not OpeningView.isBusy() and not DialogueView.isOpen() then
		view.open()
	end
end

-- Cette méthode permet d'ouvrir ou de fermer le carnet.
local function toggleNotebook()
	toggle(NotebookView)
end

-- Cette méthode permet d'ouvrir ou de fermer le panneau des quêtes.
local function toggleQuests()
	toggle(QuestPanel)
end

-- Cette méthode permet d'ouvrir ou de fermer la boutique en Robux.
local function toggleStore()
	toggle(StoreView)
end

-- Cette méthode permet de faire verser la cuve volante, ou de l'arrêter ; sans elle, la touche ne fait rien.
local function flyPour()
	if (player:GetAttribute("VatLeft") or 0) > 0 then
		ask("flyPour")
	end
end

-- Cette méthode permet d'ouvrir l'écran de l'équipe, depuis l'endroit où elle se change.
local function openCrew()
	if not CrewView.isOpen then
		toggle(CrewView)
	end
end

-- Cette méthode permet de se servir d'un objet de poche.
local function useItem(id: string)
	ask("pocket", id)
end

-- Cette méthode permet de garder dans la sauvegarde que la musique est coupée, ou non.
local function saveMusic(isOff: boolean)
	Remotes.Collection:FireServer("music", isOff)
end

PaintInput.start(
	Hud.start({
		notebook = toggleNotebook,
		quests = toggleQuests,
		store = toggleStore,
		pour = flyPour,
		gift = openGift,
		use = useItem,
	}, saveMusic),
	canPaint
)
OpeningView.start(onReveal)
NotebookView.start()
CrewView.start(ask, openCrew)
ShopView.start(ask, openShop)
CoatView.start(ask)
ClipView.start()
QuestPanel.start(Cast.face)
StoreView.start({
	read = read,
	buy = function(id: string)
		Remotes.Store:FireServer(id)
	end,
	use = function(id: string)
		ask("charge", id)
	end,
	seen = function()
		Remotes.Collection:FireServer("storeSeen")
	end,
})
CollectionInput.start({
	toggle = toggleNotebook,
	quests = toggleQuests,
	store = toggleStore,
	pour = flyPour,
	gift = openGift,
	pocket = PocketView.focus,
	item1 = function()
		PocketView.use(Pocket.LIST[1].id)
	end,
	item2 = function()
		PocketView.use(Pocket.LIST[2].id)
	end,
	item3 = function()
		PocketView.use(Pocket.LIST[3].id)
	end,
	music = MusicView.toggle,
	close = closePanels,
	strike = OpeningView.press,
	-- Une étagère ou le manteau de Smudge : celui des deux qui est fermé ne fait rien
	previous = function()
		ShopView.turn(-1)
		CoatView.turn(-1)
	end,
	next = function()
		ShopView.turn(1)
		CoatView.turn(1)
	end,
	buy = function()
		ShopView.buy()
		CoatView.buy()
	end,
	leaveShop = function()
		ShopView.leave()
		CoatView.leave()
	end,
	odds = ShopView.odds,
	leaveSpyglass = CastleToys.leave,
})
DispenserView.start()
WaitingView.start()
PencilView.start()
SceneryView.start()
PerkView.start()
WorkshopView.start()
SkyView.start()
PropView.start()
CardView.start()
MotionView.start()
QuayView.start()
SluiceView.start()
SeaView.start()
WhaleView.start()
SeaView.onSeen = function(zone: string)
	Remotes.Collection:FireServer("seen", zone)
end
PigeonCorner.start()
SiloView.start()
SketCorner.start()
DialogueView.start(function(order: string, id: string)
	Remotes.Talk:FireServer(order, id)
end, function(name: string)
	-- Smudge ouvre son manteau, ou reprend sa commande
	if name == "shop" then
		CoatView.open()
	else
		Remotes.Talk:FireServer("drop", Orders.ID)
	end
end)
-- Combien de fois on a parlé à chacun : il ne se répète pas
local visits: { [string]: number } = {}
Cast.start(function(npc: string)
	if DialogueView.isFree() and not OpeningView.isBusy() and not openPanel() then
		visits[npc] = (visits[npc] or 0) + 1
		DialogueView.open(npc, book, visits[npc])
	end
end)
WallView.start()
ZoneView.start()
CameraGuard.start()
RoofView.start()
RoofView.watch("dam", QuayView.dam, Roofs.isDamAway)
CastleView.start()
CastleToys.start()
SiteView.start()
LoftView.start()
LiftView.start(function(way: string)
	ask("lift", way)
end)
RoadView.start(function(list: { number })
	Remotes.Road:FireServer(list)
end)
GlideView.start(function(isOpen: boolean, yaw: number?)
	Remotes.Collection:FireServer("glide", isOpen, yaw)
end)
SlingView.start(function(id: string)
	ask("sling", id)
end)
-- En parallèle : la page n'attend pas les images
task.spawn(function()
	-- Par des ImageLabel, pas par adresse : une adresse nue demande une version « texture » que Roblox ne prépare pas tout
	-- de suite, et l'appel échoue sans rien charger
	ContentProvider:PreloadAsync(OpeningView.images())
	local labels = {}
	for _, id in Art.all(Sky.isOn()) do
		local label = Instance.new("ImageLabel")
		label.Image = id
		table.insert(labels, label)
	end
	ContentProvider:PreloadAsync(labels)
end)

-- Les attributs arrivent avec la sauvegarde : avant, rien n'est montré comme gagné à l'instant
task.spawn(function()
	while player:GetAttribute("Quests") == nil or player:GetAttribute("Posters") == nil do
		task.wait()
	end
	skipLessons()
	onQuest(true)
	WallView.refresh()
	for _, name in { "Quests", "Order", "ClipsFound" } do
		player:GetAttributeChangedSignal(name):Connect(function()
			onQuest(false)
		end)
	end
	-- L'attribut change à chaque coup de pinceau : seul un étage fini du château déplace quelqu'un
	player:GetAttributeChangedSignal("City"):Connect(function()
		local city = City.read(player:GetAttribute("City"))
		if book.city and city.castle.floors ~= book.city.castle.floors then
			onQuest(false)
		end
	end)
	player:GetAttributeChangedSignal("Posters"):Connect(WallView.refresh)
end)

SceneryView.onFinish = function(id: string, silent: boolean)
	if id == "bus" then
		BusView.open()
	end
	if not silent then
		PerkView.demo(id)
		if id == "speakers" then
			TroopView.cheer(player.UserId, 2)
		end
	end
end
-- Les quais sont-ils en couleur ; nil tant que la sauvegarde n'est pas là
local isQuayColored: boolean? = nil
Remotes.Drawings.OnClientEvent:Connect(function(list, id)
	DrawingView.apply(list, id, rootPosition())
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
			locate(event)
			handler(event)
		end
	end
end)
Players.PlayerRemoving:Connect(function(leaving)
	TroopView.remove(leaving)
	GearView.remove(leaving)
	CrowdView.remove(leaving)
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

-- Cette méthode permet de réunir les genres de dessins que demandent les quêtes en cours, pour les entourer ; nil : aucun.
local function neededKinds(): { string }?
	local kinds = {}
	for _, entry in accepted do
		for _, kind in if entry.isReady then {} else entry.quest.needs or {} do
			table.insert(kinds, kind)
		end
	end
	return if #kinds > 0 then kinds else nil
end

-- Cette méthode permet de faire vivre la conversation en cours : elle se ferme si le joueur s'éloigne, meurt ou ouvre un autre écran.
local function stepDialogue(dt: number, root: BasePart?)
	local npc, firstBook = DialogueView.speaker()
	local isNear, face, rect = false, nil, nil
	if npc and root and not OpeningView.isBusy() and not openPanel() then
		local x, z = root.Position.X, root.Position.Z
		local humanoid = (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
		-- Une quête rendue peut l'emmener plus loin : on lui parle encore de là où l'on était
		isNear = (Story.canTalk(npc, book, x, z, Story.LEAVE) or Story.canTalk(npc, firstBook, x, z, Story.LEAVE))
			and humanoid ~= nil
			and humanoid.Health > 0
		face, rect = Cast.face(npc), Cast.rect(npc)
	end
	DialogueView.step(dt, book, isNear, face, rect, Hud.top())
end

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
	if hasFinished and not PaintInput.isActive() then
		hasFinished = false
		Remotes.Collection:FireServer("release")
	end
	paint(root)
	RoadView.step(dt, root, PaintInput.isActive() and canPaint() and not LiftView.isFlying(), LiftView.isFlying())
	local isPouring = root ~= nil and state.vatIn ~= nil and state.ink > 0
	if root and isPouring then
		pourDrops(root, state.vatIn)
	end
	Audio.pour(dt, if isPouring then state.ink / state.capacity elseif SeaView.isPouring then 0.5 else nil)
	local zone = root and Layout.zoneAt(root.Position.X, root.Position.Z)
	Audio.music(dt, zone, MusicView.isOn(), GearView.isPainting and state.onPage)
	-- Avant l'affichage : ils règlent le champ de vision et la place de la caméra, dont dépend le cadrage
	local isCarried = SlingView.isFlying() or LiftView.isFlying() or KoView.isDown() or RoadView.isRiding()
	GlideView.step(
		dt,
		root,
		not isCarried and not BoostView.isJumping() and not DialogueView.isOpen() and not OpeningView.isBusy()
	)
	BoostView.step(dt, if isCarried or GlideView.isFlying() then nil else root)
	SlingView.step(dt, if root and not KoView.isDown() then root.Position else nil)
	KoView.step(dt)
	ZoneView.step(dt, root)
	TalkView.hush(ShopView.isOpen)
	ShopView.step(dt, album, state.coins, OpeningView.isBusy())
	InkSign.beside(Hud.side())
	CastleView.step(dt, root, Hud.top())
	CastleToys.step(dt, root)
	if Sky.isOn() then
		-- De la ville, on ne voit rien de la cité (shared/Loft)
		ShopView.setShown(CloudShop.ID, hasShop(CloudShop.ID) and Loft.isAloft(workspace.CurrentCamera.CFrame.Position))
	end
	SiteView.step(dt, root, Hud.top())
	LoftView.step(LiftView.isFlying())
	LiftView.step(dt, root and root.Position)
	CrowdView.step(dt)
	RoofView.step(dt, root and root.Position)
	local camera = workspace.CurrentCamera
	local screen = camera.ViewportSize
	local view = Framing.view(camera.CFrame, camera.FieldOfView, screen.X / screen.Y, root and root.Position)
	DrawingView.step(dt, root and root.Position)
	MonsterView.step(dt, view, Hud.top(), read("Hand") ~= true)
	GrumbleView.step(dt, root and root.Position)
	DropView.step(dt)
	local clips = readClips()
	ClipView.step(dt, clips.spots, root and root.Position)
	SignView.step(dt)
	CoatView.step(dt, clips, if PaintHold.isUp(character) then root else nil)
	Cast.dress(Orders.NPC, if CoatView.isOpen then "open" else nil)
	HurtView.step(dt)
	PencilView.step(dt, view, WhaleView.isWarning())
	PuffView.step(dt, view, function(foot: Vector3, halfWidth: number, height: number): boolean
		return MonsterView.isHiddenBy(view, foot, halfWidth, height)
	end)
	PageView.step(dt)
	SceneryView.step(dt, root and root.Position, Hud.bottom())
	BusView.step(dt, state.ink, state.vatIn == "bus" and state.ink > 0)
	PerkView.step(dt, root and root.Position)
	WorkshopView.step(dt)
	SkyView.step(dt, root and root.Position, ZoneView.open())
	PropView.step(dt)
	CardView.step(dt)
	MotionView.step(dt)
	TroopView.step(dt)
	BrawlView.step(dt)
	MoveView.step(dt, view)
	MarkView.step(dt)
	GearView.step(dt)
	WaitingView.step(dt, album, Album.call(album, state.coins) ~= nil, root and root.Position)
	DispenserView.step(dt, album, root and root.Position)
	NotebookView.step(dt, album, read("Earned"))
	CrewView.step(dt, album, state.inWorkshop)
	StoreView.step(dt)
	PerkShow.step(dt, ShopView.isOpen or CoatView.isOpen)
	Effects.step(dt)
	Trail.step(dt, root and root.Position, if LiftView.isGuiding() then "skyVat" else goal)
	remind()
	WallView.step(dt)
	SketCorner.step(dt)
	SiloView.step(dt, sprayFrom, actMamie)
	if read("Zones") then
		local isOpen = ZoneView.open().docks == true
		PigeonCorner.set(isOpen)
		-- Les quais ouverts prennent leur couleur : d'un coup s'ils l'étaient déjà au chargement, sinon une vague venue du pont
		if isOpen and isQuayColored ~= true then
			QuayView.color(isQuayColored == nil)
		end
		isQuayColored = isOpen
	end
	PigeonCorner.step(dt)
	PigeonHead.step(dt)
	QuayView.step(dt, root and root.Position)
	local at = root and root.Position
	local show = SeaView.step(
		dt,
		at,
		ZoneView.open().deep == true,
		player:GetAttribute("Seen") :: string?,
		SluiceView.isSettled()
	)
	SluiceView.step(dt, at, show, OpeningView.isBusy())
	local isBusy = OpeningView.isBusy() or openPanel() ~= nil or DialogueView.isOpen()
	WhaleView.step(dt, read("WhaleMood"), read("Tickle"), read("TickleNeed"), at, Hud.top(), isBusy)
	QuestMarks.step(dt, neededKinds())
	stepDialogue(dt, root)
	Cast.step(dt, root and root.Position, DialogueView.speaker(), DialogueView.isFree(), Hud.top())
	local quests = listedQuests()
	QuestPanel.step(quests, if clips.found > 0 then clips.count else nil)
	Hud.step(dt, {
		loading = if player:GetAttribute("Coins") == nil then os.clock() - startedAt else nil,
		quests = quests,
		-- La boîte de dialogue prend la place des consignes
		objective = if DialogueView.isOpen() then "" else objective,
		painting = PaintInput.isActive(),
		album = album,
		isOpening = OpeningView.isBusy(),
		isReading = openPanel() ~= nil,
		isTalking = DialogueView.isOpen(),
	})
end)
