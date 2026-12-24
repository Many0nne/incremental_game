-- Les zones fermées, vues de leur seul joueur : des murs invisibles, et sous l'arche une vitre hachurée avec le chiffre à atteindre, qui laisse
-- voir la suite. Une zone qui s'ouvre laisse passer tout de suite ; sa vitre attend son joueur, et se brise en papier la première fois qu'il la
-- traverse, sans l'arrêter. Une porte nue (Layout, `isBare`) n'a pas de vitre : la vanne en tient lieu. C'est le serveur qui refuse tout ce qu'on ferait dans une zone fermée (Sim).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gate = require(Shared:WaitForChild("Gate"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Zones = require(Shared:WaitForChild("Zones"))
local CardModel = require(Shared:WaitForChild("Models"):WaitForChild("CardModel"))

local Audio = require(script.Parent:WaitForChild("Audio"))

-- Épaisseur d'un mur, et son haut : assez pour arrêter le plus grand saut ; il part de sous le fond de la mer (Layout.WALL_LOW)
local THICK, TOP = 0.4, 130
-- Loin de la porte, un mur se devine quand on le touche presque : à tant de studs, et sa transparence tout contre
local NEAR, CLEAR = 9, 0.72
-- Les éclats : combien, combien de temps, et la pesanteur du papier
local SHARDS, SHARD_SECONDS, FALL = 30, 1.5, 34
local TINTS = { ModelKit.RIVER, ModelKit.PAPER, Color3.fromRGB(150, 208, 255) }

local ZoneView = {}
local player = Players.LocalPlayer
local random = Random.new()
-- [zone] = ses murs, tant qu'elle est fermée ; [zone] = sa vitre, jusqu'à ce qu'on la traverse
local walls: { [string]: { any } } = {}
local panes: { [string]: any } = {}
-- [zone] = sa porte (Gate.describe), avec ou sans vitre
local gates: { [string]: any } = {}
local shards = {}
-- Faux tant que la sauvegarde n'est pas là : ce qui est déjà ouvert l'est sans rien montrer
local isKnown = false
local folder = Instance.new("Folder")
folder.Name = "ZonePanes"

-- Cette méthode permet de créer une pièce inerte de papier.
local function newPart(name: string, size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	return part
end

-- Cette méthode permet de dresser un mur de la zone, d'un coin à l'autre.
local function addWall(list, x1: number, x2: number, z1: number, z2: number)
	local low = Layout.WALL_LOW
	local size = Vector3.new(math.max(x2 - x1, THICK), TOP - low, math.max(z2 - z1, THICK))
	local part = newPart("Wall", size, ModelKit.RIVER)
	part.CFrame = CFrame.new((x1 + x2) / 2, (TOP + low) / 2, (z1 + z2) / 2)
	part.Transparency = 1
	part.CanCollide = true
	part.Parent = folder
	table.insert(list, { part = part, x1 = x1, x2 = x2, z1 = z1, z2 = z2, shown = 1 })
end

-- Cette méthode permet de poser la vitre d'une porte et son chiffre, dans l'épaisseur de l'arche.
local function newPane(zone: Zones.Zone)
	local gate = Gate.describe(zone.id)
	local model = Instance.new("Model")
	model.Name = "Pane_" .. zone.id
	CardModel.build({ image = "porte/vitre", at = gate.at, width = gate.width, fixed = true, both = true }).Parent =
		model
	for _, digit in Gate.digits(gate, zone.need) do
		-- Un chiffre se lit à l'endroit des deux côtés : une carte devant, une autre derrière
		for _, back in { 0, math.pi } do
			CardModel.build({
				image = digit.image,
				at = gate.at
					* CFrame.Angles(0, back, 0)
					* CFrame.new(if back == 0 then digit.x else -digit.x, digit.y, 0.35),
				width = digit.width,
				fixed = true,
				hangs = true,
			}).Parent =
				model
		end
	end
	model.Parent = folder
	return { gate = gate, model = model }
end

-- Cette méthode permet de briser une vitre en papier : les éclats partent devant le joueur et retombent.
local function shatter(pane, push: Vector3)
	pane.model:Destroy()
	Audio.play("page", 1.25)
	Audio.play("pop", 0.7)
	local gate = pane.gate
	for index = 1, SHARDS do
		local x, y = random:NextNumber(-1, 1) * gate.half * 0.95, random:NextNumber(0.05, 0.95) * gate.tall
		local wide = random:NextNumber(0.7, 2)
		local part =
			newPart("Shard", Vector3.new(wide, wide * random:NextNumber(0.6, 1.4), 0.06), TINTS[index % #TINTS + 1])
		local frame = gate.at * CFrame.new(x, y, 0) * CFrame.Angles(0, 0, random:NextNumber(0, math.pi))
		part.CFrame = frame
		part.Parent = folder
		local aside = gate.at:VectorToWorldSpace(Vector3.new(x * 0.7, 0, 0))
		table.insert(shards, {
			part = part,
			size = part.Size,
			frame = frame,
			speed = push * random:NextNumber(0.5, 1.2) + aside + Vector3.new(0, random:NextNumber(4, 14), 0),
			spin = Vector3.new(random:NextNumber(-7, 7), random:NextNumber(-7, 7), random:NextNumber(-7, 7)),
			floor = gate.at.Position.Y + 0.15,
			age = 0,
		})
	end
end

-- Cette méthode permet de connaître les zones ouvertes du joueur, pour ce qui en dépend ailleurs (sauts par-dessus la rivière).
function ZoneView.open(): { [string]: boolean }
	return Zones.read(player:GetAttribute("Zones"))
end

-- Cette méthode permet de fermer ce qui l'est, et de laisser passer dans ce qui vient de s'ouvrir.
local function refresh()
	local open = ZoneView.open()
	for _, zone in Zones.LIST do
		local own = walls[zone.id]
		if open[zone.id] and own then
			for _, wall in own do
				wall.part:Destroy()
			end
			walls[zone.id] = nil
			if not isKnown and panes[zone.id] then
				panes[zone.id].model:Destroy()
				panes[zone.id] = nil
			end
		elseif not open[zone.id] and not own and not Zones.isComing(zone.id) then
			local area = (Layout.ZONES :: any)[zone.id]
			local list = {}
			addWall(list, area.minX, area.maxX, area.maxZ, area.maxZ)
			addWall(list, area.minX, area.maxX, area.minZ, area.minZ)
			addWall(list, area.minX, area.minX, area.minZ, area.maxZ)
			addWall(list, area.maxX, area.maxX, area.minZ, area.maxZ)
			walls[zone.id] = list
			gates[zone.id] = Gate.describe(zone.id)
			if not area.gate.isBare then
				panes[zone.id] = panes[zone.id] or newPane(zone)
			end
		end
	end
	isKnown = player:GetAttribute("Zones") ~= nil
end

-- Cette méthode permet de suivre l'ouverture des zones lorsque le client démarre.
function ZoneView.start()
	folder.Parent = workspace
	refresh()
	player:GetAttributeChangedSignal("Zones"):Connect(refresh)
end

-- Cette méthode permet de faire deviner un mur au joueur qui s'y cogne ; devant la porte, la vitre suffit.
local function stepWalls(from: Vector3)
	for id, list in walls do
		local gate = gates[id]
		local isAtGate = (from - gate.at.Position).Magnitude < gate.width
		for _, wall in list do
			local dx = math.max(wall.x1 - from.X, from.X - wall.x2, 0)
			local dz = math.max(wall.z1 - from.Z, from.Z - wall.z2, 0)
			local near = if isAtGate then 0 else 1 - math.clamp(math.sqrt(dx * dx + dz * dz) / NEAR, 0, 1)
			local shown = 1 - (1 - CLEAR) * math.round(near * 10) / 10
			if wall.shown ~= shown then
				wall.shown = shown
				wall.part.Transparency = shown
			end
		end
	end
end

-- Cette méthode permet d'animer les éclats de papier : ils tournoient, se posent, puis rapetissent.
local function stepShards(dt: number)
	for at = #shards, 1, -1 do
		local shard = shards[at]
		shard.age += dt
		if shard.age >= SHARD_SECONDS then
			shard.part:Destroy()
			table.remove(shards, at)
			continue
		end
		shard.speed = shard.speed * math.exp(-1.1 * dt) - Vector3.new(0, FALL * dt, 0)
		local place = shard.frame.Position + shard.speed * dt
		if place.Y <= shard.floor then
			place, shard.speed, shard.spin = Vector3.new(place.X, shard.floor, place.Z), Vector3.zero, Vector3.zero
		end
		local spin = shard.spin * dt
		shard.frame = CFrame.new(place) * shard.frame.Rotation * CFrame.Angles(spin.X, spin.Y, spin.Z)
		shard.part.CFrame = shard.frame
		local left = math.clamp((SHARD_SECONDS - shard.age) / 0.4, 0.05, 1)
		if left < 1 then
			shard.part.Size = Vector3.new(shard.size.X * left, shard.size.Y * left, shard.size.Z)
		end
	end
end

-- Cette méthode permet de faire vivre les portes à chaque image ; `root` : corps du joueur.
function ZoneView.step(dt: number, root: BasePart?)
	stepShards(dt)
	if not root then
		return
	end
	stepWalls(root.Position)
	for id, pane in panes do
		if not walls[id] and Gate.isCrossing(pane.gate, root.Position, 2.5) then
			panes[id] = nil
			local speed = root.AssemblyLinearVelocity
			shatter(pane, Vector3.new(speed.X, 0, speed.Z) * 1.1)
		end
	end
end

-- Cette méthode permet de résumer les portes, pour les tests : ce qui arrête encore, les vitres debout, les éclats en l'air.
function ZoneView.state(): any
	local state: any = { shards = #shards }
	for _, zone in Zones.LIST do
		state[zone.id] = { isSolid = walls[zone.id] ~= nil, hasPane = panes[zone.id] ~= nil }
	end
	return state
end

return ZoneView
