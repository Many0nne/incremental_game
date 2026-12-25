-- La route du ciel à l'écran. Bouton de peinture maintenu, elle se pose devant notre joueur sans attendre le serveur, qui confirme ou refuse chaque
-- pastille (server/Paving). Celles des autres arrivent par lui, et portent aussi bien. Une pastille pâlit et se fend avant de tomber.
-- Le nuage : il ramène qui est tombé, et la caméra ne plonge pas avec lui. Sur la route, elle se relève : on voit où l'on va par-dessus ses pots.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Layout = require(Shared:WaitForChild("Layout"))
local Loft = require(Shared:WaitForChild("Loft"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Road = require(Shared:WaitForChild("Road"))
local Sky = require(Shared:WaitForChild("Sky"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local GearView = require(script.Parent:WaitForChild("GearView"))
local StormView = require(script.Parent:WaitForChild("StormView"))

local RoadView = {}
local player = Players.LocalPlayer
local road = Road.new()
local set = Balance.road

-- Épaisseur d'une pastille, et du milieu du corps aux pieds d'un joueur
local THICK, WAIST = 0.8, 3
-- Elle s'étale en tant de secondes, et tombe pendant tant d'autres, à cette accélération
local GROW, FALL, WEIGHT = 0.1, 0.8, 70
-- Sans réponse du serveur au bout de ce temps, elle s'efface
local PATIENCE = 3
-- Pastilles qu'on peut poser d'un coup ; plus bas que `LOW` studs sous elle, ou plus haut que `HIGH`, on ne peint plus
local BURST, LOW, HIGH = 10, 2, 12
-- Un mot au plus tous les tant de secondes quand les pots sont vides
local DRY_EVERY = 2.5
-- Sur la route, la caméra monte de tant de studs, à cette vitesse (part du chemin par seconde), et redescend tant de secondes après l'avoir quittée
local RAISE, RAISE_PACE, LINGER = 12, 3, 1.6
-- Gouttes renversées par une chute : une pour tant d'encre, au plus tant
local SPILL_INK, SPILL_MOST = 300, 26
local PALE, WARNING = Color3.fromRGB(236, 232, 226), Color3.fromRGB(255, 120, 90)
-- Boules du nuage : place et taille
local PUFFS = {
	{ Vector3.new(0, -4.6, 0), Vector3.new(9, 3.6, 7) },
	{ Vector3.new(-4, -4.2, 0.5), Vector3.new(5.5, 3.6, 5) },
	{ Vector3.new(4, -4.1, -0.5), Vector3.new(6, 4, 5) },
}

local folder = Instance.new("Folder")
folder.Name = "Road"
-- Les pastilles, à part : de la ville, on ne les voit pas ; les nuages qui rattrapent, eux, servent aussi en bas
local discs = Instance.new("Folder")
discs.Name = "Discs"
discs.Parent = folder

local clock, seq, spare, nextDry = 0, 0, BURST, 0
-- Ce qu'on voit de chaque pastille ; celles qui tombent ; les pièces qui attendent de resservir
local views: { [string]: any } = {}
local falling: { any } = {}
local spares: { any } = {}
-- Les nôtres, posées sans réponse du serveur : [numéro] = depuis quand
local pending: { [number]: number } = {}
local clouds: { [number]: any } = {}
local ride: any = nil
local isLifted = false
local raise, roadAt = 0, -math.huge
-- L'horloge de l'orage, recalée sur celle du serveur
local stormClock, stormHeard = 0, nil :: number?
local send: (({ number }) -> ())?

-- Cette méthode permet de créer une pièce inerte de la route.
local function newPart(name: string, size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Name, part.Size, part.Color = name, size, color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Anchored, part.CanCollide, part.CanTouch, part.CastShadow = true, false, false, false
	return part
end

-- Cette méthode permet de prendre de quoi montrer une pastille : son disque, et ses deux fentes, cachées jusqu'à ce qu'elle craque.
local function newView(): any
	local view = table.remove(spares)
	if view then
		return view
	end
	local disc = newPart("RoadBlob", Vector3.one, ModelKit.PAINTS[1])
	disc.Shape = Enum.PartType.Cylinder
	local cracks = {}
	for index = 1, 2 do
		local crack = newPart("RoadCrack", Vector3.one, ModelKit.INK)
		crack.CanQuery = false
		cracks[index] = crack
	end
	return { disc = disc, cracks = cracks }
end

-- Cette méthode permet de montrer une pastille tout juste posée ; elle porte aussitôt.
local function show(key: string, x: number, z: number, color: Color3, wide: number)
	local blob = road:add(key, x, z, clock, wide)
	local view = newView()
	view.blob, view.wide = blob, wide
	view.x, view.z, view.color, view.age, view.isCracked, view.isWhole = x, z, color, 0, false, false
	view.turn = (x * 1.7 + z * 2.3) % math.pi
	-- Un rien de décalage : deux disques au même niveau scintilleraient. Trop peu pour qu'on y bute
	view.y = Sky.Y - THICK / 2 - 0.01 * (1 + seq % 4)
	view.disc.Color, view.disc.CanCollide = color, true
	view.disc.Size = Vector3.new(THICK, wide * 0.6, wide * 0.6)
	view.disc.CFrame = CFrame.new(x, view.y, z) * ModelKit.UPRIGHT
	view.disc.Parent = discs
	views[key] = view
end

-- Cette méthode permet de lâcher une pastille : elle ne porte plus, et tombe.
local function drop(key: string)
	road:remove(key)
	local view = views[key]
	if view then
		views[key] = nil
		view.disc.CanCollide, view.age = false, 0
		table.insert(falling, view)
	end
end

-- Cette méthode permet de connaître la couleur du pinceau d'un joueur.
local function colorOf(id: number): Color3
	local owner = Players:GetPlayerByUserId(id)
	local gear = owner and GearView.gears[owner]
	return if gear then gear.color else ModelKit.PAINTS[1]
end

-- Cette méthode permet de noter la réponse du serveur : la nôtre est confirmée, celle d'un autre apparaît.
function RoadView.onRoad(event)
	if event.playerId == player.UserId then
		pending[event.seq] = nil
	else
		show(`{event.playerId}:{event.seq}`, event.x, event.z, colorOf(event.playerId), event.wide)
	end
end

-- Cette méthode permet d'effacer celles que le serveur refuse.
function RoadView.onRefused(event)
	for _, refused in event.list do
		pending[refused] = nil
		drop(`own:{refused}`)
	end
end

-- Cette méthode permet de rendre la main à notre joueur, à l'arrivée du nuage ou s'il n'est plus là.
local function finish()
	local humanoid = ride.humanoid
	ride = nil
	if humanoid.Parent then
		humanoid.PlatformStand = false
	end
end

-- Cette méthode permet d'arrêter son retour lorsqu'il tombe KO.
function RoadView.cancel()
	if ride then
		finish()
	end
end

-- Cette méthode permet de savoir si le nuage porte notre joueur : au ciel, ou après un vol en planeur mal fini.
function RoadView.isRiding(): boolean
	return ride ~= nil
end

-- Cette méthode permet de faire venir le nuage sous un joueur qui tombe ; le nôtre s'y laisse porter jusqu'au départ.
function RoadView.onCaught(event)
	local owner = Players:GetPlayerByUserId(event.playerId)
	local character = owner and owner.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local old = clouds[event.playerId]
	if old then
		old.model:Destroy()
	end
	local kit = ModelKit.new("CatchCloud")
	for _, puff in PUFFS do
		kit:add({ shape = "ball", size = puff[2], at = CFrame.new(puff[1]), color = Color3.new(1, 1, 1), name = "Puff" })
	end
	kit.model.Parent = folder
	clouds[event.playerId] = { model = kit.model, pieces = kit.pieces, root = root, left = event.seconds + 0.35 }
	if event.playerId ~= player.UserId or ride then
		return
	end
	if event.ink > 0 then
		-- Son encre part dans le vide, et l'on voit combien
		local from, color = GearView.potTop(player), colorOf(player.UserId)
		for _ = 1, math.clamp(math.ceil(event.ink / SPILL_INK), 4, SPILL_MOST) do
			local away = Vector3.new(math.random() * 16 - 8, -45, math.random() * 16 - 8)
			Effects.drop(from, function()
				return from + away
			end, color, 0.7 + math.random() * 0.5, 4, 1)
		end
		Effects.label(from + Vector3.new(0, 4, 0), `-{event.ink} ink`, WARNING)
		Audio.play("splash", 0.8)
	end
	local humanoid = (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	Audio.play("rise", 0.9)
	humanoid.PlatformStand = true
	ride = {
		root = root,
		humanoid = humanoid,
		from = root.Position,
		to = Vector3.new(event.toX, event.toY + humanoid.HipHeight + root.Size.Y / 2, event.toZ),
		seconds = event.seconds,
		age = 0,
	}
end

-- Le corps suit le nuage image par image, juste avant la physique, comme au lance-pierres
RunService.PreSimulation:Connect(function(dt)
	if not ride then
		return
	end
	local root, humanoid = ride.root, ride.humanoid
	if not root.Parent or humanoid.Health <= 0 then
		finish()
		return
	end
	ride.age += dt
	local t = math.min(ride.age / ride.seconds, 1)
	local eased = t * t * (3 - 2 * t)
	-- Il remonte d'abord, puis file vers le départ
	local lift = 12 * math.sin(math.pi * t)
	root.CFrame = CFrame.new(ride.from:Lerp(ride.to, eased) + Vector3.new(0, lift, 0))
	root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	if t >= 1 then
		finish()
		Audio.play("pop", 0.8)
	end
end)

-- Cette méthode permet de peindre la route devant notre joueur tant que son bouton est tenu : seulement là où il n'y a pas de sol.
local function pave(root: BasePart, humanoid: Humanoid)
	local cost = Road.costFor((player:GetAttribute("PotTier") :: number?) or 1)
	local at, way = root.Position, humanoid.MoveDirection
	local feet = at.Y - WAIST - Sky.Y
	-- Trop bas, il tombe ; bien au-dessus, il est dans le château : le serveur refuserait (Paving.pave)
	if feet < -LOW or feet > HIGH then
		return
	end
	local isMoving = way.Magnitude > 0.1
	-- En marche, là où il va : au doigt, le corps se tourne avec un temps de retard
	way = if isMoving then way else root.CFrame.LookVector
	way = Vector3.new(way.X, 0, way.Z)
	if way.Magnitude < 0.01 then
		return
	end
	way = way.Unit
	local waiting = 0
	for _ in pending do
		waiting += 1
	end
	-- L'encre qu'il lui reste une fois payé ce qui attend encore sa réponse
	local ink = ((player:GetAttribute("Ink") :: number?) or 0) - waiting * cost
	local capacity = (player:GetAttribute("Capacity") :: number?) or 1
	local spots = road:plan(at.X, at.Z, way.X, way.Z, clock, isMoving, math.floor(spare), Layout.hasFloor)
	local list = {}
	for index, spot in spots do
		if ink < index * cost then
			if clock >= nextDry then
				nextDry = clock + DRY_EVERY
				Audio.play("deny")
				Effects.label(at + Vector3.new(0, 4, 0), "OUT OF INK!", WARNING)
			end
			break
		end
		seq += 1
		spare -= 1
		pending[seq] = clock
		local wide = Road.widthFor(ink - (index - 1) * cost, capacity)
		show(`own:{seq}`, spot.x, spot.z, colorOf(player.UserId), wide)
		table.insert(list, seq)
		table.insert(list, spot.x)
		table.insert(list, spot.z)
	end
	if #list > 0 and send then
		send(list)
	end
end

-- Cette méthode permet de faire vieillir les pastilles : elles s'étalent, pâlissent, se fendent, puis tombent.
local function age(dt: number)
	for key, view in views do
		view.age += dt
		local left = view.blob.fallsAt - clock
		if left <= 0 then
			drop(key)
		elseif not view.isWhole then
			local t = math.min(view.age / GROW, 1)
			local wide = view.wide * (0.6 + 0.4 * t)
			view.disc.Size = Vector3.new(THICK, wide, wide)
			view.isWhole = t >= 1
		elseif left < set.cracks then
			view.disc.Color = view.color:Lerp(PALE, 0.75 * (1 - left / set.cracks))
			if not view.isCracked then
				view.isCracked = true
				for index, crack in view.cracks do
					crack.Size = Vector3.new(0.35, 0.06, view.wide * (if index == 1 then 0.86 else 0.5))
					crack.CFrame = CFrame.new(view.x, Sky.Y + 0.02, view.z)
						* CFrame.Angles(0, view.turn + (index - 1) * 1.1, 0)
					crack.Parent = discs
				end
			end
		end
	end
	for at = #falling, 1, -1 do
		local view = falling[at]
		view.age += dt
		if view.age >= FALL then
			view.disc.Parent = nil
			for _, crack in view.cracks do
				crack.Parent = nil
			end
			table.remove(falling, at)
			table.insert(spares, view)
		else
			local down = WEIGHT / 2 * view.age ^ 2
			view.disc.CFrame = CFrame.new(view.x, view.y - down, view.z)
				* CFrame.Angles(view.age * 0.9, 0, view.age * 0.6)
				* ModelKit.UPRIGHT
			for _, crack in view.cracks do
				crack.Parent = nil
			end
		end
	end
end

-- Cette méthode permet de faire avancer les nuages sous ceux qu'ils portent, puis de les dissiper.
local function stepClouds(dt: number, eye: Vector3)
	for id, cloud in clouds do
		cloud.left -= dt
		if cloud.left <= 0 or not cloud.root.Parent then
			cloud.model:Destroy()
			clouds[id] = nil
		else
			cloud.model.Parent = if Loft.isGone(eye, cloud.root.Position) then nil else folder
			for _, piece in cloud.pieces do
				piece.part.CFrame = CFrame.new(cloud.root.Position) * piece.offset
			end
		end
	end
end

-- Cette méthode permet de garder la caméra à la hauteur de la route quand notre joueur passe dessous, et de la relever tant qu'il est dessus ; `isAway` :
-- le haricot ou le toboggan le porte, elle finit seulement de redescendre.
local function steady(root: BasePart?, humanoid: Humanoid?, dt: number, isAway: boolean?)
	if not root or not humanoid then
		isLifted, raise = false, 0
		return
	end
	local isInSky = not isAway and Sky.covers(root.Position.X, root.Position.Z)
	if isInSky and not ride and not Layout.hasFloor(root.Position.X, root.Position.Z) then
		roadAt = clock
	end
	raise += ((if isInSky and clock - roadAt < LINGER then RAISE else 0) - raise) * (1 - math.exp(-dt * RAISE_PACE))
	local gap = if isInSky then Sky.Y + WAIST - root.Position.Y else 0
	-- Bien plus bas, il ne tombe plus : il est ailleurs
	local lift = (if gap > 0.5 and gap < 80 then gap else 0) + (if raise > 0.05 then raise else 0)
	if lift > 0 or isLifted then
		humanoid.CameraOffset = Vector3.new(0, lift, 0)
		isLifted = lift > 0
	end
end

-- Cette méthode permet de brancher la route lorsque le client démarre ; `fire` envoie au serveur la liste à plat : numéro, x, z.
function RoadView.start(fire: ({ number }) -> ())
	send = fire
	folder.Parent = workspace
	if Sky.isOn() then
		StormView.start(workspace)
	end
	Layout.setRoad(function(x: number, z: number): boolean
		return road:holds(x, z, clock)
	end)
end

-- Cette méthode permet de situer le haut de la cuve du ciel, là où l'encre tombe.
function RoadView.vatTop(): Vector3
	return Vector3.new(Sky.VAT.x, Sky.Y + 6.6, Sky.VAT.z)
end

-- Cette méthode permet de savoir si l'orage épargne une pastille : Big Grumble est posé chez qui l'a peinte (attribut `Grumble`), comme sur le serveur.
local function isCalm(key: string): boolean
	local id = string.match(key, "^(%-?%d+):")
	local owner = if id then Players:GetPlayerByUserId(tonumber(id) :: number) else player
	return owner ~= nil and (owner:GetAttribute("Grumble") or "") ~= ""
end

-- Cette méthode permet de faire passer l'orage, au même endroit que sur le serveur : son horloge arrive une fois par seconde, on s'y recale en douceur.
local function stepStorm(dt: number)
	stormClock += dt
	local heard = workspace:GetAttribute("StormClock") :: number?
	if heard and heard ~= stormHeard then
		stormHeard = heard
		local gap = heard - stormClock
		stormClock += if math.abs(gap) > 1.5 then gap else gap * 0.2
	end
	local x, z = Sky.stormAt(stormClock)
	road:weather(x, z, dt, isCalm)
	StormView.step(dt, x, z)
end

-- Cette méthode permet de faire vivre la route à chaque image ; `isPainting` : bouton tenu, joueur debout, aucun écran ouvert ; `isAway` : le haricot ou
-- le toboggan le porte, sa caméra n'est pas à retenir.
function RoadView.step(dt: number, root: BasePart?, isPainting: boolean, isAway: boolean?)
	-- Le nuage sert aussi en bas, au planeur
	local eye = workspace.CurrentCamera.CFrame.Position
	stepClouds(dt, eye)
	if not Sky.isOn() then
		return
	end
	clock += dt
	-- Notre joueur dessus, elles sont toujours là, même quand sa caméra est à la longue-vue : elles le portent
	local isNeeded = Loft.isAloft(eye) or root ~= nil and Sky.covers(root.Position.X, root.Position.Z)
	if (discs.Parent ~= nil) ~= isNeeded then
		discs.Parent = if isNeeded then folder else nil
	end
	stepStorm(dt)
	spare = math.min(spare + set.rush / set.gap * dt, BURST)
	for own, since in pending do
		if clock - since > PATIENCE then
			pending[own] = nil
			drop(`own:{own}`)
		end
	end
	local humanoid = root and (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
	if root and humanoid and isPainting and not ride and Sky.covers(root.Position.X, root.Position.Z) then
		pave(root, humanoid)
	end
	age(dt)
	steady(root, humanoid, dt, isAway)
end

-- Cette méthode permet de résumer la route, pour les essais : pastilles debout, qui tombent, en réserve, sans réponse, et si le nuage nous porte.
function RoadView.state(): any
	local waiting = 0
	for _ in pending do
		waiting += 1
	end
	return { alive = road.count, falling = #falling, spares = #spares, pending = waiting, isRiding = ride ~= nil }
end

return RoadView
