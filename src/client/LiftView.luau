-- Les vols de la cité du ciel à l'écran : la feuille au pied du haricot, qui emporte dans le nuage, le toboggan de nuage, à côté de la cuve de
-- là-haut, qui ramène devant son atelier, l'avion en papier de Loopy (PaperPlane), qui dépose au plus haut étage peint du château, et le toboggan géant, de
-- la terrasse à la cuve. On monte sur le disque, « E ». Le serveur accepte (server/City), le client de son joueur le fait voler, par la courbe de
-- shared/Lift ; sa troupe vole derrière lui. Entre la ville et la cité, un nuage passe devant l'écran (VeilView) ; les autres joueurs voient le voyageur
-- entrer dans un nuage et sortir de l'autre, jamais ce qu'il y a entre les deux.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Castle = require(Shared:WaitForChild("Castle"))
local City = require(Shared:WaitForChild("City"))
local Layout = require(Shared:WaitForChild("Layout"))
local Lift = require(Shared:WaitForChild("Lift"))
local Loft = require(Shared:WaitForChild("Loft"))
local CardModel = require(Shared:WaitForChild("Models"):WaitForChild("CardModel"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))
local Sky = require(Shared:WaitForChild("Sky"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local PaperPlane = require(script.Parent:WaitForChild("PaperPlane"))
local RoofView = require(script.Parent:WaitForChild("RoofView"))
local TroopView = require(script.Parent:WaitForChild("TroopView"))
local VeilView = require(script.Parent:WaitForChild("VeilView"))
local WakeView = require(script.Parent:WaitForChild("WakeView"))
local ZoneView = require(script.Parent:WaitForChild("ZoneView"))

local LiftView = {}
local player = Players.LocalPlayer

local WAIST = 3
local GREEN, LIGHT = Color3.fromRGB(75, 200, 75), Color3.fromRGB(150, 232, 120)
local CLOUD, BLUE = Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 200, 255)
local ORANGE = Color3.fromRGB(255, 138, 31)
local WAYS = {
	up = { words = "The Sky", does = "Ride the leaf!", tint = GREEN },
	down = { words = "Home", does = "Slide home!", tint = BLUE },
	top = { words = "Giant Slide", does = "Slide down!", tint = BLUE },
	plane = { words = "Loopy's plane", does = "Fly to the castle!", tint = ORANGE },
}
-- La feuille du bas, à plat : largeur, profondeur
local LEAF_WIDE, LEAF_DEEP = 10, 5.6
-- Où regarde la caméra : vers la ville, en glissant (elle s'y tourne en tant de secondes) ; puis, sous le nuage, vers le château en arrivant là-haut, et vers le
-- parc, comme au début de la partie, en revenant
local TO_TOWN, TURNING = Vector3.new(0, -0.32, 1).Unit, 0.9
local TO_CASTLE, TO_PARK = Vector3.new(0, -0.14, -1).Unit, Vector3.new(0.25, -0.2, -1).Unit
-- Les autres voient un voyageur en retard : on le suit encore tant de secondes après son vol
local LATE = 1
-- La feuille tourne sous lui, de tant de radians par seconde
local SPIN = 5
-- Le toboggan géant : autant de morceaux, où le dessin se répète tous les `GIANT_TILE` studs ; les `GIANT_OVER` premiers passent au-dessus des salles
local GIANT, GIANT_TILE, GIANT_OVER = 16, 11, 6
-- La rigole du toboggan, du disque au vide : morceaux, longueur et largeur de chacun ; elle ne plonge qu'une fois passé le bord de l'île
local CHUTE, CHUTE_LONG, CHUTE_WIDE, CHUTE_EDGE, CHUTE_DIP = 6, 5.5, 11, 0.24, 2.4

local folder = Instance.new("Folder")
folder.Name = "Lifts"
local pads: { [string]: any } = {}
-- Les morceaux du toboggan géant : { bed, middle, half }
local chutes: { any } = {}
local plane: any = nil
local flight: any = nil
-- Ceux qui passent de la ville à la cité, ou l'inverse : [joueur] = { way, character, root, left, leaf : la feuille sous lui, hidden : ce qu'on a éteint sur lui }
local riders: { [number]: any } = {}
-- Secondes depuis le départ de notre joueur, au pas de la physique ; elles courent encore après lui, le temps que toute sa troupe arrive
local aloft = 0

-- Cette méthode permet de situer un point de la rigole, à la part `part` de sa longueur.
local function chuteAt(spot, part: number): Vector3
	local dip = math.sin(math.clamp((part - CHUTE_EDGE) / (1 - CHUTE_EDGE), 0, 1) * math.pi)
	return Vector3.new(spot.x, Sky.Y + 0.4 - CHUTE_DIP * dip, spot.z + 4 + part * CHUTE * CHUTE_LONG)
end

-- Cette méthode permet de découper une feuille du haricot, à plat : celle du bas, ou celle qui emporte un joueur ; on la voit aussi d'en dessous.
local function newLeaf(): Part
	local leaf = Paper.part("Leaf", Vector3.new(LEAF_WIDE, 0.05, LEAF_DEEP))
	for _, face in { Enum.NormalId.Top, Enum.NormalId.Bottom } do
		CardModel.print(leaf, face, "cite/haricot_feuille_rempli")
	end
	return leaf
end

-- Cette méthode permet de poser le disque d'un vol, son invite, et ce qui l'annonce : une grande feuille, un avion en papier, ou un toboggan de nuage.
local function newPad(way: string, ask: (string) -> ())
	local spot, style = Lift.spot(way), (WAYS :: any)[way]
	local at = Vector3.new(spot.x, Layout.floorAt(spot.x, spot.z), spot.z)
	local kit = ModelKit.new("Lift_" .. way)
	for index, ring in { { 0, ModelKit.INK }, { 0.3, style.tint }, { spot.radius * 0.3, ModelKit.PAPER } } do
		local wide = (spot.radius - (ring[1] :: number)) * 2
		kit:add({
			shape = "tube",
			size = Vector3.new(0.1, wide, wide),
			at = CFrame.new(at + Vector3.new(0, 0.08 + index * 0.03, 0)) * ModelKit.UPRIGHT,
			color = ring[2],
			name = "LiftDisc",
		})
	end
	local leaf: Part? = nil
	if way == "up" then
		-- La feuille du bas, sur laquelle on saute
		local own = newLeaf()
		own.CFrame = CFrame.new(at + Vector3.new(0, 0.6, 0))
		own.Parent = kit.model
		leaf = own
	elseif way == "top" then
		for index = 1, GIANT do
			local from, to = Lift.slide((index - 1) / GIANT), Lift.slide(index / GIANT)
			local long = (to - from).Magnitude
			local bed = Paper.part("Chute", Vector3.new(CHUTE_WIDE, 0.05, long + 0.3))
			bed.CFrame = CFrame.lookAt(from:Lerp(to, 0.5), from)
			-- Vu aussi d'en dessous : de la cour, il passe au-dessus des maisons
			for _, face in { Enum.NormalId.Top, Enum.NormalId.Bottom } do
				local print = Paper.tile(bed, face, "cite/toboggan", CHUTE_WIDE)
				print.StudsPerTileV = long / math.max(math.round(long / GIANT_TILE), 1)
			end
			bed.Parent = kit.model
			chutes[index] = { bed = bed, middle = from:Lerp(to, 0.5), half = long / 2 }
		end
	elseif way == "plane" then
		plane = PaperPlane.new(at, kit.model)
	else
		for index = 1, CHUTE do
			local from, to = chuteAt(spot, (index - 1) / CHUTE), chuteAt(spot, index / CHUTE)
			local bed = Paper.part("Chute", Vector3.new(CHUTE_WIDE, 0.05, (to - from).Magnitude + 0.05))
			-- Le haut de l'image vers le disque, le bas vers l'arrivée
			bed.CFrame = CFrame.lookAt(from:Lerp(to, 0.5), from)
			local print = CardModel.print(bed, Enum.NormalId.Top, "cite/toboggan")
			Paper.crop(print, "cite/toboggan", { 0, if index % 2 == 1 then 0 else 256, 512, 256 })
			bed.Parent = kit.model
		end
	end
	local seat = Instance.new("Part")
	seat.Name = "Seat"
	seat.Size = Vector3.new(1, 1, 1)
	seat.CFrame = CFrame.new(at + Vector3.new(0, 2, 0))
	seat.Transparency = 1
	seat.Anchored, seat.CanCollide, seat.CanTouch, seat.CanQuery = true, false, false, false
	seat.Parent = kit.model
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText, prompt.ActionText = style.words, style.does
	prompt.MaxActivationDistance = spot.radius + 2
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.Enabled = false
	prompt.Triggered:Connect(function()
		if not flight then
			ask(way)
		end
	end)
	prompt.Parent = seat
	return { spot = spot, at = at, prompt = prompt, model = kit.model, leaf = leaf }
end

-- Cette méthode permet de poser les trois disques lorsque le client démarre, s'il y a un ciel ; `ask` demande le vol au serveur.
function LiftView.start(ask: (string) -> ())
	if not Sky.isOn() then
		return
	end
	for way in WAYS do
		pads[way] = newPad(way, ask)
	end
	pads.down.model.Parent = folder
	folder.Parent = workspace
	-- Les premiers morceaux sont au-dessus des salles : ils s'effacent s'ils passent devant leur joueur
	for index, chute in chutes do
		if index <= GIANT_OVER then
			RoofView.watch(`chute{index}`, function()
				return chute.bed:GetDescendants()
			end, function(eye: Vector3, body: Vector3, wasAway: boolean)
				local at, half = chute.middle, chute.half + (if wasAway then 2 else 1)
				local box = {
					minX = at.X - CHUTE_WIDE,
					maxX = at.X + CHUTE_WIDE,
					minY = at.Y - half * 0.6,
					maxY = at.Y + half * 0.6,
					minZ = at.Z - half,
					maxZ = at.Z + half,
				}
				return flight == nil
					and (
						Castle.cuts(box, eye, body + Vector3.new(0, 2, 0), 3)
						or Castle.cuts(box, eye, body - Vector3.new(0, 2.5, 0), 3)
					)
			end)
		end
	end
end

-- Cette méthode permet de savoir si notre joueur est en vol.
function LiftView.isFlying(): boolean
	return flight ~= nil
end

-- Cette méthode permet de montrer que l'avion refuse des pots trop pleins (raison "heavy" du serveur).
function LiftView.refuse()
	if plane then
		PaperPlane.refuse(plane)
	end
end

-- Cette méthode permet de savoir si une flèche au sol doit mener à la cuve de l'île : l'avion vient de refuser, les pots sont encore trop pleins,
-- et l'on est toujours sur l'île.
function LiftView.isGuiding(): boolean
	return plane ~= nil and PaperPlane.isGuiding(plane)
end

-- Cette méthode permet de rendre la main au joueur, à l'arrivée ou s'il n'est plus là.
local function finish()
	local humanoid = flight.humanoid
	flight = nil
	if humanoid.Parent then
		humanoid.PlatformStand = false
	end
end

-- Cette méthode permet de cacher un voyageur aux autres joueurs, avec tout ce qu'il porte, ou de le leur rendre ; à chaque image : ce qui lui arrive entre-temps
-- s'éteint aussi.
local function setHidden(rider, isHidden: boolean)
	if not isHidden and not next(rider.hidden) then
		return
	end
	for _, item in if isHidden then rider.character:GetDescendants() else {} do
		if item:IsA("BasePart") or item:IsA("Decal") then
			(item :: any).LocalTransparencyModifier = 1
			rider.hidden[item] = true
		elseif item:IsA("LayerCollector") and item.Enabled then
			item.Enabled = false
			rider.hidden[item] = true
		end
	end
	if not isHidden then
		for item in rider.hidden do
			if item:IsA("LayerCollector") then
				item.Enabled = true
			else
				(item :: any).LocalTransparencyModifier = 0
			end
		end
		table.clear(rider.hidden)
	end
end

-- Cette méthode permet d'oublier un voyageur arrivé, ou parti.
local function drop(id: number)
	local rider = riders[id]
	riders[id] = nil
	setHidden(rider, false)
	if rider.leaf then
		rider.leaf:Destroy()
	end
end

-- Cette méthode permet de suivre un joueur qui passe de la ville à la cité, ou l'inverse : sa feuille est sous lui, et personne d'autre ne le voit traverser.
local function follow(event)
	local owner = Players:GetPlayerByUserId(event.playerId)
	local character = owner and owner.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or not Lift.isCut(event.way) then
		return
	end
	if riders[event.playerId] then
		drop(event.playerId)
	end
	local leaf = if event.way == "up" then newLeaf() else nil
	if leaf then
		leaf.Parent = folder
	end
	riders[event.playerId] = {
		way = event.way,
		character = character,
		root = root,
		-- Le nôtre n'est pas en retard sur lui-même
		left = event.seconds + (if event.playerId == player.UserId then 0 else LATE),
		leaf = leaf,
		hidden = {},
	}
end

-- Cette méthode permet de tenir à jour les voyageurs à chaque image.
local function stepRiders(dt: number)
	local isLeafAway = false
	for id, rider in riders do
		rider.left -= dt
		if rider.left <= 0 or not rider.root.Parent then
			drop(id)
			continue
		end
		local at = rider.root.Position
		local isAway = id ~= player.UserId and Lift.isCrossing(rider.way, at)
		setHidden(rider, isAway)
		if rider.leaf then
			isLeafAway = true
			rider.leaf.Parent = if isAway then nil else folder
			rider.leaf.CFrame = CFrame.new(at - Vector3.new(0, WAIST - 0.1, 0)) * CFrame.Angles(0, rider.left * SPIN, 0)
		end
	end
	-- Celle du bas est partie avec lui ; une autre la remplace
	pads.up.leaf.Parent = if isLeafAway then nil else pads.up.model
end

-- Cette méthode permet de tourner la caméra autour de son joueur, vers `look` : une part `part` du chemin, par le plus court.
local function turnCamera(look: Vector3, part: number)
	local camera = workspace.CurrentCamera
	local own, focus = camera.CFrame.LookVector, camera.Focus.Position
	local from, to = math.atan2(-own.X, -own.Z), math.atan2(-look.X, -look.Z)
	local turn = from + ((to - from + math.pi) % (math.pi * 2) - math.pi) * part
	local tilt = math.asin(own.Y) + (math.asin(look.Y) - math.asin(own.Y)) * part
	local wanted = CFrame.Angles(0, turn, 0) * CFrame.Angles(tilt, 0, 0)
	camera.CFrame = wanted + (focus - wanted.LookVector * (camera.CFrame.Position - focus).Magnitude)
end

-- Cette méthode permet de faire vivre notre passage dans le nuage, à chaque image : le blanc, et la caméra qui se tourne vers la ville quand on glisse.
local function stepVeil(dt: number)
	if not flight then
		VeilView.clear(dt)
		return
	end
	local t = math.min(flight.age / flight.seconds, 1)
	VeilView.show(Lift.veil(flight.way, t), flight.way == "up", t >= Lift.CUT)
	if flight.way == "down" and flight.age < TURNING then
		-- Le reste du chemin, réparti sur le temps qui reste : elle part et s'arrête en douceur
		local before = math.clamp((flight.age - dt) / TURNING, 0, 1)
		local now = flight.age / TURNING
		local was, is = before * before * (3 - 2 * before), now * now * (3 - 2 * now)
		turnCamera(TO_TOWN, if was < 1 then (is - was) / (1 - was) else 1)
	end
end

-- Cette méthode permet d'arrêter le vol en cours lorsque son joueur tombe KO.
function LiftView.cancel()
	if flight then
		finish()
	end
end

-- Cette méthode permet de faire partir un joueur que le serveur a accepté ; sa troupe le suit, chez tout le monde.
function LiftView.onLift(event)
	local from, to = Vector3.new(event.x, event.y, event.z), Vector3.new(event.toX, event.toY, event.toZ)
	local isOurs = event.playerId == player.UserId
	aloft = if isOurs then 0 else aloft
	follow(event)
	-- Par la même courbe que lui, et aussi longtemps : l'un après l'autre, derrière lui
	TroopView.ride(event.playerId, from, to, false, {
		seconds = event.seconds,
		age = if isOurs
			then function(): number
				return aloft
			end
			else nil,
		at = function(a: Vector3, b: Vector3, t: number): Vector3
			return Lift.at(event.way, a, b, t)
		end,
	})
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if event.playerId ~= player.UserId or flight or not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	humanoid.PlatformStand = true
	Audio.play("rise", if event.way == "down" or event.way == "top" then 1.2 else 0.8)
	flight = {
		root = root,
		humanoid = humanoid,
		way = event.way,
		from = root.Position,
		to = to + Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0),
		seconds = event.seconds,
		age = 0,
		nextDrop = 0,
	}
end

-- Le corps suit la courbe image par image, juste avant la physique, comme au lance-pierres
RunService.PreSimulation:Connect(function(dt)
	aloft += dt
	if not flight then
		return
	end
	local root, humanoid = flight.root, flight.humanoid
	if not root.Parent or humanoid.Health <= 0 then
		finish()
		return
	end
	flight.age += dt
	local t = math.min(flight.age / flight.seconds, 1)
	local at = Lift.at(flight.way, flight.from, flight.to, t)
	if Lift.isCut(flight.way) and t >= Lift.CUT and not flight.hasCrossed then
		-- Sous le blanc : la caméra de Roblox suit son joueur, et garde la direction qu'on lui donne ici
		flight.hasCrossed = true
		local camera = workspace.CurrentCamera
		local look = if flight.way == "up" then TO_CASTLE else TO_PARK
		camera.CFrame = CFrame.lookAt(camera.CFrame.Position, camera.CFrame.Position + look)
	end
	-- Debout, face à sa route : au sud sur un toboggan, au nord sinon
	local isSliding = flight.way == "down" or flight.way == "top"
	root.CFrame = CFrame.new(at) * CFrame.Angles(0, if isSliding then math.pi else 0, 0)
	root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	flight.nextDrop -= dt
	if flight.nextDrop <= 0 then
		flight.nextDrop = 0.06
		local fall = at - Vector3.new(math.random() * 6 - 3, 14, math.random() * 6 - 3)
		Effects.drop(at, function()
			return fall
		end, if flight.way == "up" then LIGHT else CLOUD, 0.7, 1, 0.9)
	end
	if t >= 1 then
		local way = flight.way
		finish()
		Audio.play("pop", 0.8)
		local ground = at - Vector3.new(0, WAIST, 0)
		Effects.burst(ground, if way == "up" then { CLOUD, LIGHT } else { CLOUD, BLUE }, 16, 8)
	end
end)

-- Cette méthode permet de faire vivre l'avion : léger ou affaissé selon les pots, sous son joueur pendant le vol. `isOn` : il y a un étage où aller.
local function stepPlane(dt: number, from: Vector3?, isOn: boolean)
	pads.plane.model.Parent = if isOn then folder else nil
	if not isOn or not from or Sky.islandAt(from.X, from.Z) ~= "skyTown" then
		-- Tombé KO ou reparti, la flèche vers la cuve n'a plus rien à montrer
		PaperPlane.settle(plane)
	end
	if not isOn then
		return
	end
	local ink, capacity = player:GetAttribute("Ink") or 0, player:GetAttribute("Capacity") or 1
	local isHeavy = ink > capacity * Balance.plane.most
	if not isHeavy then
		PaperPlane.settle(plane)
	end
	local rider = if flight and flight.way == "plane" then flight.root.CFrame else nil
	PaperPlane.step(plane, dt, isHeavy, from, rider)
	local prompt, style = pads.plane.prompt, WAYS.plane
	prompt.ObjectText = if isHeavy then "Too heavy!" else style.words
	prompt.ActionText = if isHeavy then "Empty your jars first" else style.does
end

-- Cette méthode permet de tenir à jour les trois disques à chaque image : la feuille n'est là qu'une fois le haricot fini, l'avion qu'une fois peint un
-- étage du château. `from` : le joueur.
function LiftView.step(dt: number, from: Vector3?)
	if not Sky.isOn() then
		return
	end
	stepRiders(dt)
	stepVeil(dt)
	local state = City.read(player:GetAttribute("City") :: string?)
	local canClimb = City.canClimb(state, ZoneView.open())
	-- Le toboggan géant n'est là qu'une fois le château fini, et après la fête et son réveil
	local isWaking = WakeView.isDue or WakeView.isOn()
	local hasTop = canClimb and City.isDone(state, "castle") and not isWaking
	-- De la ville, on ne voit rien de la cité
	local isAloft = Loft.isAloft(workspace.CurrentCamera.CFrame.Position)
	local canFly = canClimb and state.castle.floors > 0
	pads.up.model.Parent = if canClimb then folder else nil
	stepPlane(dt, from, canFly and isAloft)
	pads.down.model.Parent = if isAloft then folder else nil
	pads.top.model.Parent = if hasTop and isAloft then folder else nil
	for way, pad in pads do
		local isOn = from ~= nil
			and Layout.inside({ x = pad.spot.x, z = pad.spot.z, radius = pad.spot.radius + 1 }, from.X, from.Z)
			and math.abs(from.Y - WAIST - pad.at.Y) < 5
		local isReady = if way == "plane" then canFly elseif way == "top" then hasTop else canClimb
		pad.prompt.Enabled = isReady and isOn and flight == nil
	end
end

return LiftView
