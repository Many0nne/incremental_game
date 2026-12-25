-- Un personnage de quête, tel que son joueur l'a complété : un autocollant toujours face à la caméra, comme les gribouillis, qui
-- change d'allure quand on lui rend une quête. Rien ici ne connaît un personnage en particulier : ils sont décrits dans Cast.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Story = require(Shared:WaitForChild("Story"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local CharacterTics = require(script.Parent:WaitForChild("CharacterTics"))
local Effects = require(script.Parent:WaitForChild("Effects"))

-- Le joueur est devant lui ; il ne l'est plus qu'un peu plus loin, pour ne pas hésiter à la limite
local NEAR, FAR = 24, 29
-- Vitesse à laquelle il se dandine vers sa nouvelle place (studs/s)
local STROLL = 7
-- « Non » de tout le corps : durée, et tous les combien il recommence
local NO_SECONDS, NO_EVERY = 0.7, 3.2
-- Un jet de bombe ; le lancer, élan compris, et l'instant où la bombe quitte sa main
local SPRAY_SECONDS, THROW_SECONDS, THROW_AT = 0.45, 1.1, 0.3
-- Son avion quand elle change d'île (`flies`) : plus loin que `APART` studs, elle vole au lieu de marcher ; durée, et hauteur de la cloche
local APART, FLIGHT, LOOP = 40, 4.2, 34
-- Son salut à qui passe : durée, et temps au moins entre deux
local GREET_SECONDS, GREET_EVERY = 1.1, 6

local CharacterView = {}
CharacterView.__index = CharacterView

-- Cette méthode permet de savoir si toutes les images d'un personnage et de son tic sont sur Roblox : s'il en manque une, il reste tel quel,
-- sans tic, plutôt que de disparaître le temps d'un geste.
local function canTic(spec): boolean
	local tic = CharacterTics.LIST[spec.tic or ""]
	local lists: { any } = if tic then { spec.images, tic.images } else {}
	for _, list in lists do
		for _, name in list do
			if Art.id(name) == "" then
				return false
			end
		end
	end
	return tic ~= nil
end

-- Cette méthode permet de fabriquer l'objet d'un tic (CharacterTics), caché : une image par face, sur une carte blanche ou découpée.
local function newProp(canvas: SurfaceGui, tic)
	local frame = Instance.new("Frame")
	frame.Name = "Prop"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BackgroundColor3 = ModelKit.PAGE
	frame.BackgroundTransparency = if tic.isCard then 0 else 1
	frame.BorderSizePixel = 0
	frame.ZIndex = 3
	frame.Visible = false
	if tic.isCard then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.1, 0)
		corner.Parent = frame
		local edge = Instance.new("UIStroke")
		edge.Thickness = 3
		edge.Color = ModelKit.INK
		edge.Parent = frame
	end
	local faces = {}
	for index, name in tic.images do
		faces[index] = Paper.image(frame, name, 4)
		faces[index].ScaleType = Enum.ScaleType.Fit
	end
	frame.Parent = canvas
	return { frame = frame, faces = faces }
end

-- Cette méthode permet d'installer un personnage lorsque le client démarre ; `spec` : voir Cast.
function CharacterView.new(spec)
	local home = Layout.CHARACTERS[spec.npc]
	local self = setmetatable({
		spec = spec,
		faces = {},
		clock = 0,
		pose = spec.first,
		shownPose = nil :: string?,
		-- La dernière allure dont l'image était arrivée (`show`)
		lastPose = nil :: string?,
		joyUntil = 0,
		sprayUntil = 0,
		thrownAt = -10,
		-- Sa quête n'est pas encore ouverte (Cast.step)
		isWaiting = false,
		morphAt = -10,
		-- Son vol vers une place lointaine : { from, age }
		flight = nil :: any,
		-- Il parle au joueur (Cast.step)
		isSpeaking = false,
		-- Où sont ses pieds en ce moment
		feet = Vector3.new(home.x, Layout.floorAt(home.x, home.z) + spec.pedestal, home.z),
		isNear = false,
		nearAt = 0,
		greetAt = -10,
		-- Quêtes déjà rendues à ce personnage
		done = 0,
		place = home,
		x = home.x,
		z = home.z,
	}, CharacterView)
	self.part = Paper.part(home.name, Vector3.new(spec.width, spec.height, 0.05))
	local canvas = Paper.canvas(self.part, Enum.NormalId.Front, spec.width, spec.height)
	for pose, image in spec.images do
		self.faces[pose] = Paper.image(canvas, image, 1)
		self.faces[pose].Visible = false
	end
	if canTic(spec) then
		self.prop = newProp(canvas, CharacterTics.LIST[spec.tic])
	end
	self.part.Parent = workspace
	self.shadow = ModelKit.blob(spec.shadow)
	self.shadow.Parent = workspace
	return self
end

-- Cette méthode permet de savoir s'il a quitté sa place pour de bon, comme Sket sur sa rampe.
function CharacterView:rides(): boolean
	return self.spec.ride ~= nil and self.shownPose == self.spec.ridePose
end

-- Cette méthode permet de le compléter d'après le carnet de quêtes (QuestBook) : nouvelle allure, nouvelle place. `silent` : il l'avait déjà quand le
-- joueur a chargé ; sinon, il saute de joie si c'est à lui qu'on vient de rendre une quête (`isHis`).
function CharacterView:setQuest(book, silent: boolean)
	local done, gained = Story.progress(self.spec.npc, book)
	-- C'est à lui qu'on vient de rendre une quête
	local isHis = done > self.done
	self.done = done
	self.pose = gained or self.spec.first
	self.place = Story.place(self.spec.npc, book)
	if silent then
		self.shownPose = self.pose
		self.x, self.z = self.place.x, self.place.z
	elseif self.pose ~= self.shownPose then
		self.morphAt = self.clock
	end
	if not silent and isHis then
		self.joyUntil = self.clock + 2.2
	end
end

-- Cette méthode permet de lui faire jouer un geste de peintre : "spray" (il se jette sur sa bombe) ou "throw" (il la lance en pirouette).
function CharacterView:act(name: string)
	if name == "spray" then
		self.sprayUntil = self.clock + SPRAY_SECONDS
	else
		self.sprayUntil, self.thrownAt = 0, self.clock
	end
end

-- Cette méthode permet de calculer un geste en cours : bond, penché et écrasement à ajouter ; nil s'il n'en joue aucun.
function CharacterView:gesture(): (number?, number, number)
	local clock = self.clock
	local t = (clock - self.thrownAt) / THROW_SECONDS
	if t < 1 then
		if t < THROW_AT then
			-- Il se ramasse
			return 0, 0, 0.3 * math.sin(t / THROW_AT * math.pi / 2)
		end
		local air = (t - THROW_AT) / (1 - THROW_AT)
		return 5 * 4 * air * (1 - air), math.pi * 2 * air * air * (3 - 2 * air), 0
	elseif clock < self.sprayUntil then
		return math.abs(math.sin(clock * 15)) * 1.5, 0.2 * math.sin(clock * 15), 0.05 * math.sin(clock * 40)
	end
	return nil, 0, 0
end

-- Cette méthode permet de lui donner une allure avant même qu'on lui rende sa quête (QuestList, `early`). `silent` : il l'avait déjà
-- quand le joueur a chargé.
function CharacterView:wear(pose: string, silent: boolean)
	if self.pose == pose then
		return
	end
	self.pose = pose
	if silent then
		self.shownPose = pose
	else
		self.morphAt, self.joyUntil = self.clock, self.clock + 2.2
	end
end

-- Cette méthode permet de situer sa tête : là où elle se pose quand elle lui revient, et d'où part un mot.
function CharacterView:crown(): Vector3
	return self.part.CFrame * Vector3.new(0, self.part.Size.Y * 0.24, 0)
end

-- Cette méthode permet de le faire saluer celui qui arrive devant lui, une fois au complet : un grand coup de menton.
function CharacterView:greet()
	if self.shownPose ~= self.spec.greets or self.clock < self.greetAt + GREET_EVERY or self.clock < self.joyUntil then
		return
	end
	self.greetAt = self.clock
	Audio.play("rise", 0.7)
end

-- Cette méthode permet de connaître le haut de sa tête et ses pieds en ce moment, bonds et vrilles non compris : son signe et son
-- invite s'y posent.
function CharacterView:ends(): (Vector3, Vector3)
	local spec = self.spec
	return self.feet + Vector3.new(0, spec.height * spec.heads[self.shownPose or self.pose], 0), self.feet
end

-- Cette méthode permet de connaître le rectangle qu'il occupe à l'écran, en pixels ; nil derrière la caméra.
function CharacterView:rect()
	local camera = workspace.CurrentCamera
	local top, foot = self:ends()
	local high, low = camera:WorldToViewportPoint(top), camera:WorldToViewportPoint(foot)
	if high.Z <= 0 or low.Z <= 0 then
		return nil
	end
	local half = math.abs(low.Y - high.Y) * self.spec.width / self.spec.height * 0.45
	return {
		left = high.X - half,
		right = high.X + half,
		top = math.min(high.Y, low.Y),
		bottom = math.max(high.Y, low.Y),
	}
end

-- Cette méthode permet de savoir si le joueur arrive devant lui ou le quitte. `quest` : la quête dont il est question avec lui, nil quand
-- il ne demande rien : alors il salue.
function CharacterView:stepNear(quest, from: Vector3?)
	local spot = if self:rides() then self.spec.ride.spot else self
	local gap = if from then math.sqrt((from.X - spot.x) ^ 2 + (from.Z - spot.z) ^ 2) else math.huge
	local wasNear = self.isNear
	self.isNear = gap < (if wasNear then FAR else NEAR)
	if self.isNear and not wasNear then
		self.nearAt = self.clock
		if not quest then
			self:greet()
		end
	end
end

-- Cette méthode permet de montrer l'allure `pose` lorsqu'il en change. Son image ne se charge que visible : le temps qu'elle arrive, il garde
-- celle qu'il avait, dessous, plutôt que de disparaître.
function CharacterView:show(pose: string)
	local isLate = not self.faces[pose].IsLoaded
	for name, face in self.faces do
		face.Visible = name == pose or (isLate and name == self.lastPose)
	end
	if not isLate then
		self.lastPose = pose
	end
end

-- Cette méthode permet de jouer son tic à cet instant, s'il en a un en cours : montre son objet et l'allure du moment ; renvoie penché,
-- écrasement, bond et pas de côté à ajouter. `isIdle` : rien d'autre ne l'occupe ; sinon, tout se range aussitôt.
function CharacterView:stepTic(isIdle: boolean): (number, number, number, number)
	local prop = self.prop
	if not prop then
		return 0, 0, 0, 0
	end
	local t = if isIdle and self.isNear then CharacterTics.at(self.spec.tic, self.clock - self.nearAt) else nil
	local tic = CharacterTics.LIST[self.spec.tic]
	local act = if t then tic.move(t) else nil
	local at = if act then act.prop else nil
	prop.frame.Visible = at ~= nil
	if at then
		-- Placé en part de son image : il suit sa taille et ses écrasements
		local pixels = Art.size(self.spec.images[self.spec.first])
		prop.frame.Position = UDim2.fromScale(at.x / pixels.X, at.y / pixels.Y)
		prop.frame.Size = UDim2.fromScale(tic.width * at.wide / pixels.X, tic.height * at.tall / pixels.Y)
		prop.frame.Rotation = at.turn
		for index, face in prop.faces do
			face.Visible = index == at.face
		end
	end
	if not act then
		return 0, 0, 0, 0
	end
	self:show(act.pose or self.shownPose)
	return act.lean, act.squash, act.hop, act.slide or 0
end

-- Cette méthode permet de changer d'allure au milieu de l'éclat, quand il est tassé sur lui-même.
function CharacterView:stepPose(morph: number)
	if self.shownPose ~= self.pose and morph >= 0.5 then
		self.shownPose = self.pose
		Audio.play("rise")
		Effects.burst(
			self.part.Position,
			{ ModelKit.GOLD, ModelKit.PAINTS[1], ModelKit.PAINTS[2], Color3.new(1, 1, 1) },
			26,
			9
		)
	end
	self:show(self.shownPose)
end

-- Cette méthode permet de le faire marcher jusqu'à sa place ; renvoie vrai tant qu'il est en route.
function CharacterView:stroll(dt: number): boolean
	local gapX, gapZ = self.place.x - self.x, self.place.z - self.z
	local gap = math.sqrt(gapX * gapX + gapZ * gapZ)
	if self.spec.ride or gap < 0.01 or self.shownPose ~= self.pose then
		return false
	end
	local stride = math.min(STROLL * dt / gap, 1)
	self.x += gapX * stride
	self.z += gapZ * stride
	return true
end

-- Cette méthode permet de l'emporter dans les airs jusqu'à une place trop lointaine pour ses jambes, en hurlant ; renvoie ses pieds, nil s'il ne vole pas.
function CharacterView:fly(dt: number): Vector3?
	local home = self.place
	if not self.flight then
		local gap = math.sqrt((home.x - self.x) ^ 2 + (home.z - self.z) ^ 2)
		if not self.spec.flies or gap < APART then
			return nil
		end
		self.flight = { from = self.feet, age = 0 }
		Audio.play("rise", 1.3)
		Effects.label(self:crown(), self.spec.flies, Color3.new(1, 1, 1), true)
	end
	local flight = self.flight
	flight.age += dt
	local t = math.min(flight.age / FLIGHT, 1)
	local to = Vector3.new(home.x, Layout.floorAt(home.x, home.z) + self.spec.pedestal, home.z)
	if t >= 1 then
		self.flight, self.x, self.z = nil, home.x, home.z
		Audio.play("pop", 0.8)
		Effects.burst(to, { ModelKit.PAPER, ModelKit.GOLD }, 14, 7)
		return nil
	end
	local eased = t * t * (3 - 2 * t)
	return flight.from:Lerp(to, eased) + Vector3.new(0, LOOP * 4 * t * (1 - t), 0)
end

-- Cette méthode permet de l'animer à chaque image. `quest` : sa quête en cours (nil : il ne demande rien) ; `isReady` : à rendre ;
-- `from` : position du joueur.
function CharacterView:step(dt: number, quest, isReady: boolean, from: Vector3?)
	self.clock += dt
	if not self.shownPose then
		-- Sauvegarde pas encore là : on ne sait pas à quoi il ressemble
		return
	end
	local spec, clock = self.spec, self.clock
	local morph = (clock - self.morphAt) / 0.5
	self:stepPose(morph)

	local camera = workspace.CurrentCamera.CFrame
	local flat = Vector3.new(camera.LookVector.X, 0, camera.LookVector.Z)
	local look = if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis
	local pitch = math.clamp(-camera.LookVector.Y, 0, 0.9) * 0.45
	-- La face avant (-Z) regarde la caméra, un peu renversée quand elle plonge
	local facing = CFrame.lookAt(Vector3.zero, -look) * CFrame.Angles(pitch, 0, 0)

	local joyful = clock < self.joyUntil
	local feet, lean, squash = nil, 0, 0
	local floor = Layout.floorAt(self.x, self.z)
	local ground = floor + 0.12
	if self:rides() and morph >= 1 then
		feet, lean = spec.ride.at(clock)
		self.feet = feet
		-- Vu de dos, la pente s'inverse
		lean *= if camera.RightVector.X >= 0 then 1 else -1
		if joyful then
			feet += Vector3.new(0, math.abs(math.sin(clock * 9)) * 0.8, 0)
		end
	elseif self.flight or self.spec.flies then
		feet = self:fly(dt)
		-- Elle vient peut-être de se poser, plus haut que d'où elle est partie
		floor = Layout.floorAt(self.x, self.z)
		ground = floor + 0.12
	end
	if feet and self.flight then
		-- Elle ne tient pas en place, là-haut
		self.feet, ground = feet, feet.Y - 200
		lean, squash = 0.12 * math.sin(clock * 6) + 0.05 * math.sin(clock * 47), 0.04 * math.sin(clock * 31)
	elseif not feet then
		local isWalking = self:stroll(dt)
		self.feet = Vector3.new(self.x, floor + spec.pedestal, self.z)
		local beat = if joyful or isWalking then 9 else spec.beat
		local hop = if joyful then 2.4 elseif isWalking then 0.5 else 0
		feet = Vector3.new(self.x, floor + spec.pedestal + math.abs(math.sin(clock * beat)) * hop, self.z)
		squash = 0.035 * math.sin(clock * beat * 2)
		-- Il hoche la tête en rythme : sûr de lui, même incomplet
		lean = math.sin(clock * beat) * (if hop > 0 then 0.12 else spec.sway)
		ground += spec.pedestal
		local hail = math.clamp((clock - self.greetAt) / GREET_SECONDS, 0, 1)
		-- Il se redresse, puis pique du bec vers le visiteur
		lean += 0.16 * math.sin(hail * math.pi) * (if from and from.X < self.x then -1 else 1)
		squash += 0.16 * math.sin(hail * math.pi * 3) * (1 - hail)
		local jump, tilt, crouch = self:gesture()
		if jump then
			feet = Vector3.new(self.x, floor + spec.pedestal + jump, self.z)
			lean, squash = tilt, crouch
		end
		local ticLean, ticSquash, ticHop, ticSlide =
			self:stepTic(hop == 0 and not jump and not self.isSpeaking and morph >= 1)
		-- `lean` penche vers la gauche de l'écran, un tic vers la droite
		lean -= ticLean
		squash += ticSquash
		feet += Vector3.new(0, ticHop, 0) + camera.RightVector * ticSlide
		-- Il grelotte, un rien, tout le temps
		lean += (spec.shiver or 0) * math.sin(clock * 41)
		local no = (clock - self.nearAt) % NO_EVERY
		if self.isSpeaking and hop == 0 then
			-- Il parle avec tout le corps
			squash += 0.03 * math.sin(clock * 15)
			lean += 0.05 * math.sin(clock * 7)
		elseif spec.refuses and self.done == 0 and self.isNear and not isReady and no < NO_SECONDS then
			lean += 0.13 * math.sin(no / NO_SECONDS * math.pi * 6) * (1 - no / NO_SECONDS)
		end
	end
	if morph < 1 then
		squash += 0.55 * math.sin(math.clamp(morph, 0, 1) * math.pi)
	end
	local tall, wide = spec.height * (1 - squash), spec.width * (1 + squash * 0.7)
	self.part.Size = Vector3.new(wide, tall, 0.05)
	-- Penché autour de ses pieds ; un tour complet se fait autour de son ventre
	local pivot = if math.abs(lean) > 1.4 then tall * 0.45 else 0
	self.part.CFrame = CFrame.new(feet + Vector3.new(0, pivot, 0))
		* facing
		* CFrame.Angles(0, 0, -lean)
		* CFrame.new(0, tall / 2 - pivot, 0)
	self.shadow.CFrame = CFrame.new(feet.X, ground, feet.Z) * ModelKit.UPRIGHT

	self:stepNear(quest, from)
end

return CharacterView
