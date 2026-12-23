-- Les personnages de quête : qui ils sont (des données) et lequel parle. Un seul demande quelque chose à la fois ; les autres se
-- taisent, mais restent vivants. En ajouter un : une entrée ici, sa place dans Layout.CHARACTERS, ses quêtes dans QuestList.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Story = require(Shared:WaitForChild("Story"))

local Bubble = require(script.Parent:WaitForChild("Bubble"))
local CharacterView = require(script.Parent:WaitForChild("CharacterView"))
local PigeonHead = require(script.Parent:WaitForChild("PigeonHead"))
local SceneryView = require(script.Parent:WaitForChild("SceneryView"))
local SketRide = require(script.Parent:WaitForChild("SketRide"))

-- `width`, `height` : taille de l'image en studs ; `pedestal` : hauteur de ce qui le porte ; `images` : une par allure (QuestList,
-- `pose`), `first` : celle d'avant toute quête ; `heads` : haut de la tête dans l'image, en part de sa hauteur (la bulle s'y pose) ;
-- `front` : de combien le décor avance devant lui ; `beat`, `sway` : rythme et ampleur de son balancement au repos.
-- Facultatifs : `ride`, `ridePose` : l'allure où il ne tient plus en place, et son trajet ; `refuses` : il fait « non » de tout le corps
-- à qui s'approche, tant qu'on ne lui a rien rendu ; `rattles` : il secoue sa bombe en attendant son heure ; `faces` : cadre de sa tête dans
-- chaque image { gauche, haut, largeur, hauteur } en pixels, pour la carte qui annonce sa quête ; `speaksUp` : il parle dès
-- que son tour vient, même si le joueur était déjà là ;
-- `greets`, `greeting` : l'allure où il salue qui passe, et ce qu'il dit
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
		faces = { skating = { 108, 44, 252, 268 } },
		shadow = 5,
		-- La façade de la rampe, et son enseigne : vue de biais, elle est plus près de la caméra que lui
		front = 18,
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
		shadow = 6.5,
		-- Le mur des affiches, à côté de lui : sa bulle passe devant
		front = 14,
		-- Lourd et lent : il n'a pas que ça à faire
		beat = 1.6,
		sway = 0.025,
		refuses = true,
		greets = "head",
		greeting = "Hmpf.",
		speaksUp = true,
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
		-- La spirale du carnet, à deux pas d'elle : sa bulle passe devant
		front = 13,
		-- Nerveuse : elle tape du pied
		beat = 4.4,
		sway = 0.03,
		speaksUp = true,
	},
}

local Cast = {}
local views = {}
-- Personnage de la quête en cours, et cette quête
local asker: any, asked: any = nil, nil
-- Il a déjà rempli sa demande en arrivant : rien à fêter
local isFirstLook = false
-- Merci de celui à qui on vient de rendre une quête (QuestList, `thanks`) : { view, quest, untilAt }
local thanks: any = nil
local THANKS_SECONDS = 6
-- Sa quête n'est pas encore ouverte : il appellera à ce moment-là
local isPending = false

-- Cette méthode permet d'installer tous les personnages lorsque le client démarre.
function Cast.start()
	for _, spec in SPECS do
		views[spec.npc] = CharacterView.new(spec)
	end
	Bubble.start()
end

-- Cette méthode permet de compléter les personnages lorsque la quête en cours change. `silent` : déjà gagné au chargement ; sinon,
-- celui à qui on vient de rendre la sienne saute de joie.
function Cast.setQuest(id: string, silent: boolean)
	local before = asker
	if not silent and before and asked and asked.thanks then
		thanks = { view = before, quest = { line = asked.thanks, goal = {} }, untilAt = before.clock + THANKS_SECONDS }
	end
	local quest = Story.find(id)
	asker, asked, isFirstLook = quest and views[quest.npc], quest, silent
	isPending = false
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

-- Cette méthode permet de connaître la tête d'un personnage pour la carte qui annonce sa quête : image et cadre ; nil s'il n'en a pas.
function Cast.face(npc: string)
	local view = views[npc]
	local rect = view.spec.faces and view.spec.faces[view.pose]
	return if rect then { image = view.spec.images[view.pose], rect = rect } else nil
end

-- Cette méthode permet de savoir si quelqu'un attend encore son heure pour demander.
function Cast.isPending(): boolean
	return isPending
end

-- Cette méthode permet de savoir si la bulle de celui qui demande se lit à l'écran, ou si un merci arrive : l'interface n'a pas à la
-- répéter, ni à annoncer déjà la suite.
function Cast.isShown(): boolean
	return thanks ~= nil or Bubble.isSeen()
end

-- Cette méthode permet de situer la tête d'un personnage lorsque quelque chose vole jusqu'à elle.
function Cast.crown(npc: string): Vector3
	return views[npc]:crown()
end

-- Cette méthode permet de savoir si celui qui demande attend encore ce qui lui manque, rendu dès que sa demande est remplie.
function Cast.isWaiting(id: string): boolean
	return asked ~= nil and asked.id == id and asked.early == true and asker.pose ~= asked.pose
end

-- Cette méthode permet de lui donner sa nouvelle allure dès que la demande est remplie, une fois arrivé ce qui vole vers lui.
local function dress(quest, isReady: boolean)
	if isReady and quest.early and not PigeonHead.isFlying() then
		asker:wear(quest.pose, isFirstLook)
	end
	isFirstLook = false
end

-- Cette méthode permet de montrer la bulle de `speaker` en évitant les autres personnages.
local function speak(speaker, quest, count: number, isReady: boolean, isTalking: boolean, from: Vector3?, view)
	local others = {}
	for _, character in views do
		if character ~= speaker and character.shownPose then
			table.insert(others, character:body())
		end
	end
	Bubble.step(speaker.clock, quest, count, isReady, isTalking, speaker:body(), others, from, view)
end

-- Cette méthode permet de savoir si le joueur est devant celui qui demande : il voit sa bulle, l'interface n'a pas à la répéter.
function Cast.isNear(): boolean
	return asker ~= nil and asker.isNear
end

-- Cette méthode permet d'animer tout le monde à chaque image. `quest` : la quête en cours (nil : plus aucune, ou pas encore ouverte, `waits`),
-- `count` ses cases cochées, `isReady` : à rendre ; `from` : position du joueur ; `view` : roof (bas de l'interface du haut, en pixels) et boxes (rectangles de ses
-- boutons à l'écran) ; `pages` : pages tournées.
function Cast.step(
	dt: number,
	quest,
	count: number,
	isReady: boolean,
	from: Vector3?,
	view,
	pages: number,
	waits: boolean
)
	if quest and isPending and asker and asker.shownPose then
		asker:call(quest)
	end
	isPending = waits
	if quest and quest == asked and asker.shownPose then
		dress(quest, isReady)
	end
	for _, character in views do
		local isHis = character == asker
		character.isWaiting = isHis and waits
		character:step(dt, if isHis then quest else nil, isHis and isReady, from)
	end
	-- Son décor est mérité et l'appelle de loin (étiquette, tapis, points au sol) : sa bulle ne parle plus que de près
	local wanted = quest and quest.goal.scenery
	local isCalled = wanted and SceneryView.isReady(wanted, pages) and not Cast.isNear()
	if thanks and thanks.view.clock >= thanks.untilAt then
		thanks = nil
	end
	if thanks then
		-- Son merci passe avant la demande suivante, une fois la joie retombée
		if thanks.view:isJoyful() then
			Bubble.hide()
		else
			speak(thanks.view, thanks.quest, 0, false, true, from, view)
		end
	elseif quest and asker and asker.shownPose and not asker:isJoyful() and not isCalled then
		speak(asker, quest, count, isReady, asker:isTalking(), from, view)
	else
		Bubble.hide()
	end
end

return Cast
