-- Les personnages de quête : qui ils sont (des données), à qui l'on peut parler, et qui porte un signe. Chacun a sa suite de quêtes, sans
-- attendre les autres. En ajouter un : une entrée ici, sa place dans Layout.CHARACTERS, ses quêtes dans QuestList, ses
-- bavardages dans Chatter.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClipArt = require(Shared:WaitForChild("ClipArt"))
local Dialogue = require(Shared:WaitForChild("Dialogue"))
local Layout = require(Shared:WaitForChild("Layout"))
local Loft = require(Shared:WaitForChild("Loft"))
local Sky = require(Shared:WaitForChild("Sky"))
local Story = require(Shared:WaitForChild("Story"))
local Zones = require(Shared:WaitForChild("Zones"))

local CharacterView = require(script.Parent:WaitForChild("CharacterView"))
local PigeonHead = require(script.Parent:WaitForChild("PigeonHead"))
local SketRide = require(script.Parent:WaitForChild("SketRide"))
local TalkView = require(script.Parent:WaitForChild("TalkView"))

-- `width`, `height` : taille de l'image en studs ; `pedestal` : hauteur de ce qui le porte ; `images` : une par allure (QuestList,
-- `pose`), `first` : celle d'avant toute quête ; `heads` : haut de la tête dans l'image, en part de sa hauteur (son signe s'y pose) ;
-- `faces` : cadre de sa tête dans chaque image { gauche, haut, largeur, hauteur } en pixels, pour son portrait ;
-- `beat`, `sway` : rythme et ampleur de son balancement au repos.
-- Facultatifs : `ride`, `ridePose` : l'allure où il ne tient plus en place, et son trajet ; `refuses` : il fait « non » de tout le corps
-- à qui s'approche, tant qu'on ne lui a rien rendu ; `greets` : l'allure où il salue
-- qui passe ; `tic` : ce qu'il fait de temps en temps devant le joueur (CharacterTics) ; `shiver` : il grelotte, ampleur ; `flies` : ce qu'il crie quand il
-- change d'île en avion
local SPECS = {
	{
		npc = "sket",
		-- Moitié plus grand que la taille conseillée : il doit se voir depuis la page
		width = 8.8,
		height = 11,
		-- La palette de bois où il attend (SketCorner)
		pedestal = 1.5,
		images = {
			sitting = "personnages/sket_assis",
			legs = "personnages/sket_debout",
			skating = "personnages/sket_skate",
		},
		first = "sitting",
		heads = { sitting = 0.7, legs = 0.88, skating = 0.94 },
		faces = { sitting = { 116, 186, 268, 272 }, legs = { 116, 74, 268, 272 }, skating = { 102, 40, 268, 272 } },
		shadow = 5,
		beat = 3,
		sway = 0.045,
		ride = SketRide,
		ridePose = "skating",
	},
	{
		npc = "pigeon",
		-- Plus grand que Sket : c'est le videur
		width = 9.6,
		height = 12,
		pedestal = 0,
		images = {
			guard = "personnages/pigeon_sans_tete",
			-- Une fois le pont colorié, il s'écarte. Toujours pas de tête
			aside = "personnages/pigeon_sans_tete",
			-- Dès que la gomme lui a rendu sa tête (PigeonHead)
			head = "personnages/pigeon_tete",
		},
		first = "guard",
		heads = { guard = 0.84, aside = 0.84, head = 0.84 },
		-- Sans tête, son portrait montre ce qui manque
		faces = { guard = { 110, 70, 300, 304 }, aside = { 110, 70, 300, 304 }, head = { 130, 90, 288, 292 } },
		shadow = 6.5,
		-- Lourd et lent : il n'a pas que ça à faire
		beat = 1.6,
		sway = 0.025,
		refuses = true,
		greets = "head",
	},
	{
		npc = "mamie",
		-- Petite et teigneuse : à 9 studs de haut, on ne la voyait pas de la page. La caisse où elle se perche (SiloView) fait le reste
		width = 9.2,
		height = 11.5,
		pedestal = 2.4,
		images = { bossy = "personnages/mamie_un_bras", armed = "personnages/mamie_deux_bras" },
		first = "bossy",
		heads = { bossy = 0.86, armed = 0.86 },
		faces = { bossy = { 146, 92, 222, 262 }, armed = { 146, 92, 222, 262 } },
		shadow = 5,
		-- Nerveuse : elle tape du pied
		beat = 4.4,
		sway = 0.03,
	},
	{
		npc = "zaza",
		width = 8,
		height = 10,
		-- Elle flotte déjà dans son image
		pedestal = 0,
		images = { start = "personnages/zaza" },
		first = "start",
		heads = { start = 0.96 },
		faces = { start = { 106, 88, 300, 300 } },
		shadow = 4.6,
		beat = 1.8,
		sway = 0.04,
		tic = "wrongCard",
	},
	{
		npc = "rocky",
		-- Plus petit que le joueur : tout son caractère est là
		width = 4.4,
		height = 5.5,
		pedestal = 0,
		-- `toothless` : le temps de son tic seulement
		images = { start = "personnages/rocky", toothless = "personnages/rocky_bouche" },
		first = "start",
		heads = { start = 0.96, toothless = 0.96 },
		faces = { start = { 102, 30, 324, 324 }, toothless = { 102, 30, 324, 324 } },
		shadow = 3,
		beat = 1.2,
		sway = 0.02,
		tic = "lostTeeth",
	},
	{
		npc = "smudge",
		width = 6.4,
		height = 8,
		pedestal = 0,
		-- `open` : le temps de montrer sa marchandise (CoatView)
		images = { start = ClipArt.smudge, open = ClipArt.smudgeOpen },
		first = "start",
		heads = { start = 0.92, open = 0.92 },
		faces = { start = { 96, 40, 330, 330 }, open = { 96, 40, 330, 330 } },
		shadow = 5,
		-- Il s'étale et se ramasse, comme une tache
		beat = 1.4,
		sway = 0.03,
	},
	{
		npc = "bob",
		-- Un canard de bain : c'est sa baignoire et son chapeau qu'on voit de la rampe
		width = 8,
		height = 10,
		pedestal = 0,
		-- `floats` : sa dernière quête rendue, une flaque sous sa baignoire
		images = { dry = "personnages/bob", floats = "personnages/bob_flotte" },
		first = "dry",
		heads = { dry = 0.94, floats = 0.97 },
		faces = { dry = { 131, 243, 250, 250 }, floats = { 131, 243, 250, 250 } },
		shadow = 6,
		-- Il se balance comme s'il flottait encore
		beat = 1.5,
		sway = 0.05,
	},
	{
		-- Dans la cité du ciel (shared/SkyFolk) : à l'arrivée, puis dans son hangar
		npc = "loopy",
		width = 7.6,
		height = 9.5,
		pedestal = 0,
		images = { start = "personnages/loopy" },
		first = "start",
		heads = { start = 0.88 },
		faces = { start = { 96, 72, 320, 320 } },
		shadow = 5,
		beat = 2.2,
		sway = 0.02,
		-- Elle a le vertige : elle grelotte, et de temps en temps elle regarde en bas
		shiver = 0.011,
		tic = "vertigo",
		flies = "AAAAAAH!",
	},
}

local Cast = {}
local views = {}
-- Le carnet de quêtes du joueur, et vrai tant qu'on n'a pas encore vu où chacun en est : une demande déjà remplie ne se fête pas
local known: any = {}
local isFirstLook = false
-- Signe et invite de chacun (TalkView)
local signs = {}

-- Cette méthode permet d'installer tous les personnages lorsque le client démarre, sauf ceux d'une zone en chantier ; Loopy est là dès que la cité est
-- dans la partie, même si sa porte n'a pas encore de chiffre ; `onTalk` reçoit le nom de
-- celui à qui le joueur parle.
function Cast.start(onTalk: (npc: string) -> ())
	TalkView.start()
	for _, spec in SPECS do
		local home = (Layout.CHARACTERS :: any)[spec.npc]
		local zone = home and Layout.zoneAt(home.x, home.z)
		if not home or (Zones.isComing(zone) and zone ~= Sky.ID) then
			continue
		end
		views[spec.npc] = CharacterView.new(spec)
		signs[spec.npc] = TalkView.new(function()
			onTalk(spec.npc)
		end)
	end
end

-- Cette méthode permet de compléter les personnages lorsque le carnet de quêtes change. `silent` : déjà gagné au chargement ; sinon,
-- celui à qui on vient de rendre la sienne saute de joie.
function Cast.setBook(book, silent: boolean)
	known = book
	isFirstLook = isFirstLook or silent
	for _, view in views do
		view:setQuest(book, silent)
	end
end

-- Cette méthode permet de connaître la poitrine d'un personnage lorsque des pièces en jaillissent.
function Cast.position(npc: string): Vector3
	return views[npc].part.Position
end

-- Cette méthode permet de faire jouer un geste à un personnage (CharacterView.act).
function Cast.act(npc: string, name: string)
	views[npc]:act(name)
end

-- Cette méthode permet de donner à un personnage une allure d'un moment, hors de ses quêtes ; à redire à chaque image, nil : la sienne.
function Cast.dress(npc: string, pose: string?)
	local view = views[npc]
	local wanted = pose or view.spec.first
	if view.shownPose and view.shownPose ~= wanted then
		view.pose, view.shownPose = wanted, wanted
	end
end

-- Cette méthode permet de connaître la tête d'un personnage, pour son portrait et la carte qui annonce sa quête : image et cadre.
function Cast.face(npc: string)
	local view = views[npc]
	local pose = view.shownPose or view.pose
	return { image = view.spec.images[pose], rect = view.spec.faces[pose] }
end

-- Cette méthode permet de connaître la place d'un personnage à l'écran, en pixels, pour ne pas le couvrir ; nil derrière la caméra.
function Cast.rect(npc: string)
	return views[npc]:rect()
end

-- Cette méthode permet de situer la tête d'un personnage lorsque quelque chose vole jusqu'à elle.
function Cast.crown(npc: string): Vector3
	return views[npc]:crown()
end

-- Cette méthode permet de savoir si une quête acceptée attend encore ce que son personnage prend dès que sa demande est remplie (`early`).
function Cast.isWaiting(id: string): boolean
	local quest, entry = Story.find(id), known[id]
	return quest ~= nil
		and quest.early == true
		and entry ~= nil
		and (entry.state == "going" or entry.state == "ready")
		and views[quest.npc].pose ~= quest.pose
end

-- Cette méthode permet d'animer tout le monde à chaque image. `from` : la position du joueur ; `speaker` : celui qui parle, `isFree` : le joueur
-- peut parler à quelqu'un ; `roof` : bas de l'interface du haut, en pixels.
function Cast.step(dt: number, from: Vector3?, speaker: string?, isFree: boolean, roof: number)
	TalkView.tick(dt)
	for npc, character in views do
		local quest, state = Story.current(npc, known)
		character.isSpeaking = npc == speaker
		if quest and character.shownPose and state == "ready" and quest.early and not PigeonHead.isFlying() then
			-- Sa nouvelle allure dès que la demande est remplie, une fois arrivé ce qui vole vers lui
			character:wear(quest.pose, isFirstLook)
		end
		character:step(dt, quest, state == "ready", from)
		if npc == "loopy" then
			-- De la ville, on ne voit rien de la cité (shared/Loft)
			local home = if Loft.isAloft(workspace.CurrentCamera.CFrame.Position) then workspace else nil
			character.part.Parent, character.shadow.Parent = home, home
		end
		if character.shownPose then
			local top, foot = character:ends()
			-- En plein vol, elle hurle : on attend qu'elle se pose
			local isHere = isFree and not character.flight
			local canTalk = isHere and from ~= nil and Story.canTalk(npc, known, from.X, from.Z)
			-- Rien au-dessus de celui qui parle : sa boîte le dit déjà
			local sign = if npc == speaker then nil else Dialogue.sign(npc, known)
			local isFirst = Story.isFirstMeeting(npc, known)
			TalkView.step(signs[npc], sign, canTalk, top, foot, character.spec.width, from, roof, isFirst)
		end
	end
	if next(known) then
		isFirstLook = false
	end
end

return Cast
