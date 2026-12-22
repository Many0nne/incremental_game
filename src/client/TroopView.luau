-- Affichage des gribouillis de tous les joueurs : course, peinture, regard, clignements. Le serveur annonce ce que chacun
-- fait (événement "scribble") ; la position affichée est calculée ici, à la même vitesse.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Grid = require(Shared:WaitForChild("Grid"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local ScribbleModel = require(Shared:WaitForChild("Models"):WaitForChild("ScribbleModel"))

local TroopView = { troops = {} }

local folder = Instance.new("Folder")
folder.Name = "Scribbles"
folder.Parent = workspace

local random = Random.new()
local clock = 0
local parts, frames = {}, {}

-- Cette méthode permet de connaître la hauteur du sol lorsque le gribouillis passe de la feuille à l'atelier.
local function groundAt(x: number, z: number): number
	return if Grid.contains(Balance.field, x, z, 3) then Layout.FIELD_Y else 0.14
end

-- Cette méthode permet de faire naître un gribouillis près de son joueur lorsqu'il rejoint la troupe.
local function spawnScribble(index: number, at: Vector3)
	local kit = ScribbleModel.build(index)
	kit.model.Parent = folder
	local shadow = ModelKit.blob(2.7)
	shadow.Parent = kit.model
	local dx, dz = Layout.followOffset(index)
	return {
		kit = kit,
		shadow = shadow,
		index = index,
		x = at.X + dx,
		z = at.Z + dz,
		yaw = 0,
		mode = "follow",
		pace = 1,
		stride = random:NextNumber(0, 6),
		blinkAt = clock + random:NextNumber(1, 4),
		joyUntil = clock + 1.6,
		squash = 0,
	}
end

-- Cette méthode permet d'ajuster le nombre de gribouillis affichés lorsque l'attribut du joueur change.
local function sync(player: Player, at: Vector3)
	local troop = TroopView.troops[player.UserId]
	if not troop then
		troop = {}
		TroopView.troops[player.UserId] = troop
	end
	for index = #troop + 1, (player:GetAttribute("Scribbles") :: number?) or 0 do
		troop[index] = spawnScribble(index, at)
	end
	return troop
end

-- Cette méthode permet de retirer la troupe d'un joueur lorsqu'il quitte le serveur.
function TroopView.remove(player: Player)
	for _, scribble in TroopView.troops[player.UserId] or {} do
		scribble.kit.model:Destroy()
	end
	TroopView.troops[player.UserId] = nil
end

-- Cette méthode permet de noter la nouvelle activité d'un gribouillis lorsque le serveur l'annonce.
function TroopView.onEvent(event)
	local scribble = (TroopView.troops[event.playerId] or {})[event.index]
	if scribble then
		scribble.mode, scribble.cell, scribble.pace = event.mode, event.cell, event.pace
	end
end

-- Cette méthode permet de faire sauter de joie une troupe (`index` nil) ou un seul gribouillis lorsqu'il y a de quoi.
function TroopView.cheer(playerId: number, index: number?, seconds: number)
	for at, scribble in TroopView.troops[playerId] or {} do
		if not index or index == at then
			scribble.joyUntil = clock + seconds
		end
	end
end

-- Cette méthode permet de savoir où est un gribouillis lorsqu'un effet doit partir de lui.
function TroopView.position(playerId: number, index: number): Vector3?
	local scribble = (TroopView.troops[playerId] or {})[index]
	return scribble and Vector3.new(scribble.x, groundAt(scribble.x, scribble.z), scribble.z)
end

-- Cette méthode permet de tourner autour d'un point du corps lorsqu'un membre bouge.
local function around(pivot: Vector3, rotation: CFrame): CFrame
	return CFrame.new(pivot) * rotation * CFrame.new(-pivot)
end

-- Cette méthode permet de poser toutes les pièces d'un gribouillis selon son allure : `moving` (0 ou 1), en train de
-- peindre, joyeux. L'écrasement du corps donne du poids sans aucune animation enregistrée.
local function pose(scribble, moving: number, painting: boolean, joyful: boolean)
	local beat = scribble.stride
	local hop = if joyful then math.abs(math.sin(clock * 9)) * 1.1 else math.abs(math.sin(beat)) * 0.55 * moving
	local squash = if joyful or moving > 0
		then math.clamp(0.16 - hop * 0.3, -0.12, 0.16)
		else 0.035 * math.sin(clock * 3.2 + scribble.index)
	if painting then
		squash = 0.07 * math.sin(clock * 22)
	end
	local wide, tall = 1 + squash * 0.6, 1 - squash
	local lean = if painting then -0.3 else -0.16 * moving
	local root = CFrame.new(scribble.x, groundAt(scribble.x, scribble.z) + hop, scribble.z)
		* CFrame.Angles(0, scribble.yaw + (if joyful then math.sin(clock * 6) * 0.5 else 0), 0)
		* CFrame.Angles(lean, 0, math.sin(beat) * 0.09 * moving)

	table.insert(parts, scribble.shadow)
	table.insert(frames, CFrame.new(scribble.x, groundAt(scribble.x, scribble.z) + 0.04, scribble.z) * ModelKit.UPRIGHT)

	local swing = math.sin(beat) * 0.9 * moving
	local reach = 1.3
	local groups = {
		footL = CFrame.new(0, math.max(0, math.sin(beat)) * 0.35 * moving, -math.cos(beat) * 0.45 * moving),
		footR = CFrame.new(0, math.max(0, -math.sin(beat)) * 0.35 * moving, math.cos(beat) * 0.45 * moving),
		armL = around(Vector3.new(-reach, 1.6, 0), CFrame.Angles(if joyful then 2.6 else swing, 0, 0)),
		armR = around(
			Vector3.new(reach, 1.6, 0),
			if painting
				then CFrame.Angles(0.25, math.sin(clock * 20) * 0.65, 0)
				else CFrame.Angles(if joyful then 2.2 else -swing * 0.5, 0, 0)
		),
		top = around(
			Vector3.new(0, 2.5, 0),
			CFrame.Angles(math.sin(clock * 5 + beat) * 0.07 + moving * 0.16, 0, math.sin(clock * 3.7) * 0.05)
		),
	}

	local blink = clock > scribble.blinkAt
	if clock > scribble.blinkAt + 0.13 then
		scribble.blinkAt = clock + random:NextNumber(1.6, 4.5)
	end
	local scale = Vector3.new(wide, tall, wide)
	-- Changer la taille d'une pièce coûte plus cher que la déplacer : on ne le fait que si l'œil peut le voir
	local resize = math.abs(squash - scribble.squash) > 0.012 or blink ~= scribble.blinking or joyful ~= scribble.joyful
	if resize then
		scribble.squash, scribble.blinking, scribble.joyful = squash, blink, joyful
	end
	for _, piece in scribble.kit.pieces do
		local offset = piece.offset
		local at = CFrame.new(offset.Position * scale) * offset.Rotation
		local move = groups[piece.group]
		table.insert(parts, piece.part)
		table.insert(frames, root * (if move then move * at else at))
		if resize then
			local size = piece.size * scale
			if blink and (piece.group == "eyes" or piece.group == "pupils") then
				size *= Vector3.new(1, 0.12, 1)
			elseif joyful and piece.group == "mouth" then
				size *= Vector3.new(1.35, 1.7, 1)
			end
			ModelKit.resize(piece, size)
		end
	end
end

-- Cette méthode permet de déplacer et d'animer toutes les troupes à chaque image.
function TroopView.step(dt: number)
	clock += dt
	table.clear(parts)
	table.clear(frames)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			for index, scribble in sync(player, root.Position) do
				local goalX, goalZ, faceX, faceZ
				if scribble.cell then
					faceX, faceZ = Grid.position(Balance.field, scribble.cell)
					local dx, dz = scribble.x - faceX, scribble.z - faceZ
					local length = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
					goalX, goalZ = faceX + dx / length * 1.9, faceZ + dz / length * 1.9
				else
					local dx, dz = Layout.followOffset(index)
					goalX, goalZ = root.Position.X + dx, root.Position.Z + dz
				end
				local dx, dz = goalX - scribble.x, goalZ - scribble.z
				local distance = math.sqrt(dx * dx + dz * dz)
				if distance > 70 then
					scribble.x, scribble.z, distance = goalX, goalZ, 0
				end
				local stride = math.min(distance, Balance.scribble.speed * scribble.pace * 1.12 * dt)
				local moving = if distance > 0.25 then 1 else 0
				if moving == 1 then
					scribble.x += dx / distance * stride
					scribble.z += dz / distance * stride
					scribble.stride += stride * 1.05
				end
				local lookX, lookZ = dx, dz
				if moving == 0 then
					lookX = (faceX or root.Position.X) - scribble.x
					lookZ = (faceZ or root.Position.Z) - scribble.z
				end
				if lookX * lookX + lookZ * lookZ > 0.05 then
					local goal = math.atan2(-lookX, -lookZ)
					local turn = (goal - scribble.yaw + math.pi) % (math.pi * 2) - math.pi
					scribble.yaw += turn * math.min(dt * 12, 1)
				end
				pose(scribble, moving, moving == 0 and scribble.mode == "paint", clock < scribble.joyUntil)
			end
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return TroopView
