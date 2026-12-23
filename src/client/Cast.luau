-- Les personnages de quête : qui ils sont (des données), à qui l'on peut parler, et qui porte un signe. Un seul demande quelque chose à la
-- fois ; les autres bavardent. En ajouter un : une entrée ici, sa place dans Layout.CHARACTERS, ses quêtes dans QuestList, ses
-- bavardages dans Chatter.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Dialogue = require(Shared:WaitForChild("Dialogue"))
local Story = require(Shared:WaitForChild("Story"))

local CharacterView = require(script.Parent:WaitForChild("CharacterView"))
local PigeonHead = require(script.Parent:WaitForChild("PigeonHead"))
local SketRide = require(script.Parent:WaitForChild("SketRide"))
local TalkView = require(script.Parent:WaitForChild("TalkView"))

-- `width`, `height` : taille de l'image en studs ; `pedestal` : hauteur de ce qui le porte ; `images` : une par allure (QuestList,
-- `pose`), `first` : celle d'avant toute quête ; `heads` : haut de la tête dans l'image, en part de sa hauteur (son signe s'y pose) ;
-- `faces` : cadre de sa tête dans chaque image { gauche, haut, largeur, hauteur } en pixels, pour son portrait ;
-- `beat`, `sway` : rythme et ampleur de son balancement au repos.
-- Facultatifs : `ride`, `ridePose` : l'allure où il ne tient plus en place, et son trajet ; `refuses` : il fait « non » de tout le corps
-- à qui s'approche, tant qu'on ne lui a rien rendu ; `rattles` : il secoue sa bombe en attendant son heure ; `greets` : l'allure où il salue
-- qui passe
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
		rattles = true,
		shadow = 5,
		-- Nerveuse : elle tape du pied
		beat = 4.4,
		sway = 0.03,
	},
}

local Cast = {}
local views = {}
-- Personnage de la quête en cours, et cette quête
local asker: any, asked: any = nil, nil
-- Il a déjà rempli sa demande en arrivant : rien à fêter
local isFirstLook = false
-- Sa quête n'est pas encore ouverte : il appellera à ce moment-là
local isPending = false
-- Le joueur a accepté la quête en cours
local isAccepted = false
-- Signe et invite de chacun (TalkView)
local signs = {}

-- Cette méthode permet d'installer tous les personnages lorsque le client démarre ; `onTalk` reçoit le nom de celui à qui le joueur parle.
function Cast.start(onTalk: (npc: string) -> ())
	TalkView.start()
	for _, spec in SPECS do
		views[spec.npc] = CharacterView.new(spec)
		signs[spec.npc] = TalkView.new(function()
			onTalk(spec.npc)
		end)
	end
end

-- Cette méthode permet de compléter les personnages lorsque la quête en cours change. `silent` : déjà gagné au chargement ; sinon,
-- celui à qui on vient de rendre la sienne saute de joie.
function Cast.setQuest(id: string, silent: boolean)
	local before = asker
	local quest = Story.find(id)
	asker, asked, isFirstLook = quest and views[quest.npc], quest, silent
	isPending, isAccepted = false, false
	for _, view in views do
		view:setQuest(id, silent, view == before)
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

-- Cette méthode permet de savoir si quelqu'un attend encore son heure pour demander.
function Cast.isPending(): boolean
	return isPending
end

-- Cette méthode permet de situer la tête d'un personnage lorsque quelque chose vole jusqu'à elle.
function Cast.crown(npc: string): Vector3
	return views[npc]:crown()
end

-- Cette méthode permet de savoir si celui qui demande attend encore ce qui lui manque, rendu dès que sa demande est remplie.
function Cast.isWaiting(id: string): boolean
	return isAccepted and asked ~= nil and asked.id == id and asked.early == true and asker.pose ~= asked.pose
end

-- Cette méthode permet de lui donner sa nouvelle allure dès que la demande est remplie, une fois arrivé ce qui vole vers lui.
local function dress(quest, isReady: boolean)
	if isReady and quest.early and not PigeonHead.isFlying() then
		asker:wear(quest.pose, isFirstLook)
	end
	isFirstLook = false
end

-- Cette méthode permet de savoir si le joueur est devant celui qui demande : l'interface n'a pas à l'y envoyer.
function Cast.isNear(): boolean
	return asker ~= nil and asker.isNear
end

-- Cette méthode permet d'animer tout le monde à chaque image. `view` : l'avancée du joueur (Dialogue) ; `from` : sa position ; `speaker` :
-- celui qui parle, `isFree` : le joueur peut parler à quelqu'un ; `roof` : bas de l'interface du haut, en pixels.
function Cast.step(dt: number, view, from: Vector3?, speaker: string?, isFree: boolean, roof: number)
	TalkView.tick(dt)
	local quest = if view.isOpen then asked else nil
	if quest and isPending and asker.shownPose then
		asker:call()
	end
	isPending, isAccepted = asked ~= nil and not view.isOpen, view.isAccepted
	if quest and asker.shownPose then
		dress(quest, view.isReady)
	end
	for npc, character in views do
		local isHis = character == asker
		character.isWaiting, character.isSpeaking = isHis and isPending, npc == speaker
		character:step(dt, if isHis then quest else nil, isHis and view.isReady, from)
		if character.shownPose then
			local top, foot = character:ends()
			local canTalk = isFree and from ~= nil and Story.canTalk(npc, view.id, from.X, from.Z)
			-- Rien au-dessus de celui qui parle : sa boîte le dit déjà
			local sign = if npc == speaker then nil else Dialogue.sign(npc, view)
			TalkView.step(signs[npc], sign, canTalk, top, foot, character.spec.width, from, roof)
		end
	end
end

return Cast
