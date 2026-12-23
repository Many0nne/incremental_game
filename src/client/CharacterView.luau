-- Un personnage de quête, tel que son joueur l'a complété : un autocollant toujours face à la caméra, comme les gribouillis, qui
-- change d'allure quand on lui rend une quête. Rien ici ne connaît un personnage en particulier : ils sont décrits dans Cast.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Story = require(Shared:WaitForChild("Story"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))

-- Le joueur est devant lui ; il ne l'est plus qu'un peu plus loin, pour ne pas hésiter à la limite
local NEAR, FAR = 24, 29
-- Vitesse à laquelle il se dandine vers sa nouvelle place (studs/s)
local STROLL = 7
-- « Non » de tout le corps : durée, et tous les combien il recommence
local NO_SECONDS, NO_EVERY = 0.7, 3.2
-- En attendant son heure, il secoue sa bombe : durée, et tous les combien
local SHAKE_SECONDS, SHAKE_EVERY = 0.9, 3.6
-- Son heure est venue : il bondit et appelle, visible de la page
local CALL_SECONDS = 3.5
-- Un jet de bombe ; le lancer, élan compris, et l'instant où la bombe quitte sa main
local SPRAY_SECONDS, THROW_SECONDS, THROW_AT = 0.45, 1.1, 0.3
-- Son salut à qui passe : durée, et temps au moins entre deux
local GREET_SECONDS, GREET_EVERY = 1.1, 6

local CharacterView = {}
CharacterView.__index = CharacterView

-- Cette méthode permet d'installer un personnage lorsque le client démarre ; `spec` : voir Cast.
function CharacterView.new(spec)
	local home = Layout.CHARACTERS[spec.npc]
	local self = setmetatable({
		spec = spec,
		faces = {},
		clock = 0,
		pose = spec.first,
		shownPose = nil :: string?,
		joyUntil = 0,
		callUntil = 0,
		sprayUntil = 0,
		thrownAt = -10,
		-- Sa quête n'est pas encore ouverte (Cast.step)
		isWaiting = false,
		rattledAt = 0,
		morphAt = -10,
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
	self.part.Parent = workspace
	self.shadow = ModelKit.blob(spec.shadow)
	self.shadow.Parent = workspace
	return self
end

-- Cette méthode permet de savoir s'il a quitté sa place pour de bon, comme Sket sur sa rampe.
function CharacterView:rides(): boolean
	return self.spec.ride ~= nil and self.shownPose == self.spec.ridePose
end

-- Cette méthode permet de le compléter d'après la quête en cours : nouvelle allure, nouvelle place. `silent` : il l'avait déjà quand le
-- joueur a chargé ; sinon, il saute de joie si c'est à lui qu'on vient de rendre une quête (`isHis`).
function CharacterView:setQuest(id: string, silent: boolean, isHis: boolean)
	local done, gained = Story.progress(self.spec.npc, id)
	self.done = done
	self.pose = gained or self.spec.first
	self.place = Story.place(self.spec.npc, id)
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

-- Cette méthode permet de le faire appeler le joueur lorsque sa quête s'ouvre : il bondit, au moment où son « ! » apparaît.
function CharacterView:call()
	self.callUntil = self.clock + CALL_SECONDS
	local at = self.part.Position
	Audio.play("rise", 0.9)
	Audio.play("double", 0.7)
	Effects.burst(at, { ModelKit.GOLD, Color3.new(1, 1, 1) }, 18, 8)
	Effects.ring(Vector3.new(at.X, Layout.floorAt(at.X, at.Z), at.Z), ModelKit.GOLD, 16)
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

-- Cette méthode permet de le faire secouer sa bombe tant qu'il attend son heure ; de près, on entend la bille. Renvoie son penché.
function CharacterView:rattle(): number
	local t = (self.clock % SHAKE_EVERY) / SHAKE_SECONDS
	if not self.isWaiting or not self.spec.rattles or t >= 1 then
		return 0
	end
	if self.isNear and self.clock - self.rattledAt > 0.11 then
		self.rattledAt = self.clock
		Audio.play("spray", 1.2 + math.random() * 0.2)
	end
	return 0.075 * math.sin(self.clock * 46) * math.sin(t * math.pi)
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
	for name, face in self.faces do
		face.Visible = name == self.shownPose
	end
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
	local isCalling = clock < self.callUntil
	local feet, lean, squash = nil, 0, 0
	local floor = Layout.floorAt(self.x, self.z)
	local ground = floor + 0.12
	if self:rides() and morph >= 1 then
		feet, lean = spec.ride.at(clock)
		self.feet = feet
		-- Vu de dos, la pente s'inverse
		lean *= if camera.RightVector.X >= 0 then 1 else -1
		if joyful or isCalling then
			feet += Vector3.new(0, math.abs(math.sin(clock * 9)) * (if isCalling then 3 else 0.8), 0)
		end
	else
		local isWalking = self:stroll(dt)
		self.feet = Vector3.new(self.x, floor + spec.pedestal, self.z)
		local beat = if isReady or joyful or isCalling or isWalking then 9 else spec.beat
		local hop = if isCalling then 3.4 elseif joyful then 2.4 elseif isReady then 1.2 elseif isWalking then 0.5 else 0
		feet = Vector3.new(self.x, floor + spec.pedestal + math.abs(math.sin(clock * beat)) * hop, self.z)
		squash = 0.035 * math.sin(clock * beat * 2)
		-- Il hoche la tête en rythme : sûr de lui, même incomplet
		lean = math.sin(clock * beat) * (if hop > 0 then 0.12 else spec.sway)
		ground += spec.pedestal
		local hail = math.clamp((clock - self.greetAt) / GREET_SECONDS, 0, 1)
		-- Il se redresse, puis pique du bec vers le visiteur
		lean += 0.16 * math.sin(hail * math.pi) * (if from and from.X < self.x then -1 else 1)
		squash += 0.16 * math.sin(hail * math.pi * 3) * (1 - hail)
		lean += self:rattle()
		local jump, tilt, crouch = self:gesture()
		if jump then
			feet = Vector3.new(self.x, floor + spec.pedestal + jump, self.z)
			lean, squash = tilt, crouch
		end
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
