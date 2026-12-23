-- Affichage des gribouillis de tous les joueurs : des autocollants plats, toujours face à la caméra, qui sautillent,
-- peignent et ont chacun leur tic. Le serveur annonce ce que chacun fait (événement "scribble") ; la position affichée
-- est calculée ici, à la même vitesse.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Characters = require(Shared:WaitForChild("Characters"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local StickerModel = require(Shared:WaitForChild("Models"):WaitForChild("StickerModel"))

local Effects = require(script.Parent:WaitForChild("Effects"))
local PerkView = require(script.Parent:WaitForChild("PerkView"))

-- `troops[joueur][id]` : gribouillis affichés ; `teams[joueur]` : l'équipe (attribut `Team`) qu'ils représentent
local TroopView = { troops = {}, teams = {} }

local folder = Instance.new("Folder")
folder.Name = "Scribbles"
folder.Parent = workspace

local random = Random.new()
local clock = 0
local parts, frames = {}, {}
local BACKWARDS = CFrame.Angles(0, math.pi, 0)

-- Cette méthode permet de faire naître un gribouillis près de son joueur lorsqu'il rejoint la troupe, dans la case `index`.
local function spawnScribble(id: string, index: number, at: Vector3)
	local sticker = StickerModel.build(id, false)
	sticker.part.Parent = folder
	local shadow = ModelKit.blob(2.7)
	shadow.Parent = folder
	local dx, dz = Layout.followOffset(index)
	return {
		sticker = sticker,
		shadow = shadow,
		index = index,
		style = Characters.BY_ID[id],
		x = at.X + dx,
		z = at.Z + dz,
		mode = "follow",
		pace = 1,
		stride = random:NextNumber(0, 6),
		joyUntil = clock + 1.6,
		idleSince = clock,
		facing = 1,
		turn = 1,
	}
end

-- Cette méthode permet de retirer un gribouillis de l'écran lorsqu'il quitte la troupe.
local function despawn(scribble)
	scribble.sticker.part:Destroy()
	scribble.shadow:Destroy()
end

-- Cette méthode permet d'ajuster les gribouillis affichés lorsque l'équipe du joueur change : ceux qui restent gardent
-- leur place à l'écran, même s'ils changent de case.
local function sync(player: Player, at: Vector3)
	local old = TroopView.troops[player.UserId] or {}
	local team = (player:GetAttribute("Team") :: string?) or ""
	if TroopView.teams[player.UserId] == team then
		return old
	end
	local troop = {}
	for slot, id in string.split(team, ",") do
		if Characters.BY_ID[id] then
			troop[id] = old[id] or spawnScribble(id, slot, at)
			troop[id].index = slot
		end
	end
	for id, scribble in old do
		if not troop[id] then
			despawn(scribble)
		end
	end
	TroopView.troops[player.UserId], TroopView.teams[player.UserId] = troop, team
	return troop
end

-- Cette méthode permet de retirer la troupe d'un joueur lorsqu'il quitte le serveur.
function TroopView.remove(player: Player)
	for _, scribble in TroopView.troops[player.UserId] or {} do
		despawn(scribble)
	end
	TroopView.troops[player.UserId], TroopView.teams[player.UserId] = nil, nil
end

-- Cette méthode permet de noter la nouvelle activité d'un gribouillis lorsque le serveur l'annonce.
function TroopView.onEvent(event)
	local scribble = (TroopView.troops[event.playerId] or {})[event.id]
	if scribble then
		scribble.mode, scribble.pace = event.mode, event.pace
		scribble.goalX, scribble.goalZ, scribble.faceX = event.x, event.z, event.faceX
	end
end

-- Cette méthode permet de faire sauter de joie toute une troupe lorsqu'il y a de quoi.
function TroopView.cheer(playerId: number, seconds: number)
	for _, scribble in TroopView.troops[playerId] or {} do
		scribble.joyUntil = clock + seconds
	end
end

-- Cette méthode permet de faire décoller avec son joueur la troupe qui le suit, le temps d'un saut de rampe.
function TroopView.leap(playerId: number, seconds: number)
	for _, scribble in TroopView.troops[playerId] or {} do
		-- L'un après l'autre, comme une chenille
		scribble.leapAt = clock + 0.06 * scribble.index
		scribble.leapSeconds = seconds
	end
end

-- Cette méthode permet de savoir où en est le vol d'un gribouillis : 0 à 1, ou nil s'il est au sol ou occupé à peindre.
local function leapOf(scribble): number?
	local t = scribble.leapAt and (clock - scribble.leapAt) / scribble.leapSeconds
	return if t and t >= 0 and t <= 1 and scribble.mode == "follow" then t else nil
end

-- Un tic déforme l'autocollant : `slide` (à droite), `hop`, `roll` (penche dans son plan), `squash` (tasse), `poke` (vers
-- la caméra). `t` va de 0 à 1 pendant le tic.
local TICS = {
	-- Blot se baisse et lèche la peinture à grands coups de langue
	lick = function(t: number)
		local dip = math.sin(math.clamp(t * 1.15, 0, 1) * math.pi)
		return { slide = 0.5 * dip, roll = -0.5 * dip, squash = 0.2 * dip + 0.07 * dip * math.sin(t * 34) }
	end,
	-- Zippy court en rond (le déplacement est fait par `orbit`)
	circle = function(t: number)
		return { hop = math.abs(math.sin(t * 40)) * 0.6, roll = math.sin(t * 40) * 0.14 }
	end,
	-- Grumpf boxe le vide : gauche, droite, gauche, puis un grand coup
	box = function(t: number)
		local jab = math.sin(t * math.pi * 7)
		local fade = math.sin(t * math.pi)
		return {
			slide = jab * 0.7 * fade,
			roll = -jab * 0.26 * fade,
			squash = -0.12 * math.abs(jab) * fade,
			poke = math.max(jab, 0) * 0.6,
		}
	end,
	-- Plume trébuche, reste le nez par terre, puis se relève d'un bond
	trip = function(t: number)
		if t < 0.2 then
			local fall = t / 0.2
			return { roll = -1.45 * fall * fall, slide = 0.8 * fall }
		elseif t < 0.72 then
			return { roll = -1.45 + 0.05 * math.sin(t * 60), slide = 0.8 }
		end
		local up = (t - 0.72) / 0.28
		return { roll = -1.45 * (1 - up), slide = 0.8 * (1 - up), hop = math.sin(up * math.pi) * 1.8 }
	end,
}

-- Cette méthode permet de faire courir en rond un gribouillis qui ne tient pas en place ; renvoie son décalage au sol.
local function orbit(scribble, t: number): (number, number)
	local angle = t * math.pi * 6
	local radius = 2.6 * math.sin(math.clamp(t * 1.4, 0, 1) * math.pi) ^ 0.5
	scribble.facing = if math.cos(angle + math.pi / 2) > 0 then 1 else -1
	return math.cos(angle) * radius, math.sin(angle) * radius
end

-- Cette méthode permet de savoir où en est le tic d'un gribouillis à l'arrêt : 0 à 1 pendant le tic, sinon nil.
local function ticProgress(scribble): number?
	local style = scribble.style
	if not style.tic then
		return nil
	end
	local since = clock - scribble.idleSince - style.every * (0.5 + 0.13 * scribble.index)
	if since < 0 then
		return nil
	end
	local phase = since % (style.every + style.lasts)
	if phase >= style.lasts then
		scribble.spilled = false
		return nil
	end
	return phase / style.lasts
end

-- Cette méthode permet de poser l'autocollant d'un gribouillis selon son allure ; `right` : la droite de la caméra ; `isLoud` : il
-- peint au son du mur d'enceintes.
local function pose(scribble, moving: boolean, painting: boolean, facingCamera: CFrame, right: Vector3, isLoud: boolean)
	local joyful = clock < scribble.joyUntil
	local ground = Layout.groundAt(scribble.x, scribble.z)
	local slide, hop, roll, squash, poke = 0, 0, 0, 0, 0
	local offsetX, offsetZ = 0, 0

	local leap = leapOf(scribble)
	if leap then
		hop = Balance.boost.height * 0.8 * 4 * leap * (1 - leap)
		roll = leap * leap * (3 - 2 * leap) * math.pi * 2
	elseif scribble.mode == "point" and not moving then
		-- Il montre le dessin : de grands bonds penchés vers lui
		hop = math.abs(math.sin(clock * 6)) * 1.8
		roll = 0.35 + 0.15 * math.sin(clock * 12)
		squash = 0.1 - hop * 0.1
	elseif joyful then
		hop = math.abs(math.sin(clock * 9 + scribble.index)) * 1.4
		roll = math.sin(clock * 9 + scribble.index) * 0.22
		squash = 0.12 - hop * 0.16
	elseif moving then
		hop = math.abs(math.sin(scribble.stride)) * 0.75
		roll = math.sin(scribble.stride) * 0.13 - 0.1
		squash = 0.1 - hop * 0.2
	elseif painting then
		roll = math.sin(clock * 17 + scribble.index) * 0.13
		slide = math.sin(clock * 17 + scribble.index) * 0.25
		squash = 0.05 * math.sin(clock * 21)
		if isLoud then
			-- Il danse en peignant
			hop = math.abs(math.sin(clock * 11 + scribble.index)) * 1.3
			roll *= 2.2
		end
	else
		squash = 0.03 * math.sin(clock * 3.2 + scribble.index)
		local t = ticProgress(scribble)
		if t then
			local tic = TICS[scribble.style.tic](t)
			slide, hop, roll, squash, poke = tic.slide or 0, tic.hop or 0, tic.roll or 0, tic.squash or 0, tic.poke or 0
			if scribble.style.tic == "circle" then
				offsetX, offsetZ = orbit(scribble, t)
			elseif scribble.style.tic == "trip" and t > 0.2 and not scribble.spilled then
				-- Ses pots se renversent
				scribble.spilled = true
				Effects.burst(
					Vector3.new(scribble.x, ground, scribble.z) + right * scribble.facing * 2,
					ModelKit.PAINTS,
					6,
					2.2
				)
			end
		end
	end

	-- Il se retourne comme une carte, en passant par la tranche
	scribble.turn += (scribble.facing - scribble.turn) * 0.3
	local side = if scribble.turn >= 0 then 1 else -1
	local flatness = math.max(math.abs(scribble.turn), 0.12)
	local sticker = scribble.sticker
	StickerModel.show(sticker, painting, side < 0)

	local size = sticker.size
	local wide = size.X * (1 + squash * 0.6) * flatness
	local tall = size.Y * (1 - squash)
	if math.abs(wide - sticker.part.Size.X) > 0.03 or math.abs(tall - sticker.part.Size.Y) > 0.03 then
		sticker.part.Size = Vector3.new(wide, tall, 0.05)
	end
	local feet = Vector3.new(scribble.x + offsetX, ground + hop, scribble.z + offsetZ)
		+ right * (slide * scribble.facing)
	-- Penche autour de ses pieds ; de face, l'axe Z de la pièce s'éloigne de la caméra
	table.insert(parts, sticker.part)
	table.insert(
		frames,
		CFrame.new(feet)
			* facingCamera
			* CFrame.new(0, 0, -poke)
			* CFrame.Angles(0, 0, -roll * scribble.facing)
			* CFrame.new(0, tall / 2, 0)
	)
	table.insert(parts, scribble.shadow)
	table.insert(frames, CFrame.new(feet.X, ground + 0.12, feet.Z) * ModelKit.UPRIGHT)
end

-- Cette méthode permet de déplacer un gribouillis vers son but à la vitesse du serveur ; renvoie vrai s'il se déplace.
local function advance(scribble, root: BasePart, dt: number): boolean
	local goalX, goalZ = scribble.goalX, scribble.goalZ
	if scribble.mode == "follow" or not goalX then
		local dx, dz = Layout.followOffset(scribble.index)
		goalX, goalZ = root.Position.X + dx, root.Position.Z + dz
	end
	local dx, dz = goalX - scribble.x, goalZ - scribble.z
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance > 70 then
		scribble.x, scribble.z = goalX, goalZ
		return false
	end
	-- Petit jeu avant de repartir : sans lui, il tremblerait à chaque pas du joueur
	if distance < (if scribble.moving then 0.25 else 1.2) then
		return false
	end
	local leap = if leapOf(scribble) then Balance.boost.troopPace else 1
	local stride = math.min(distance, Balance.scribble.speed * scribble.pace * leap * 1.12 * dt)
	scribble.x += dx / distance * stride
	scribble.z += dz / distance * stride
	scribble.stride += stride * 0.62
	scribble.headX, scribble.headZ = dx, dz
	return true
end

-- Cette méthode permet de déplacer et d'animer toutes les troupes à chaque image.
function TroopView.step(dt: number)
	clock += dt
	table.clear(parts)
	table.clear(frames)
	local camera = workspace.CurrentCamera.CFrame
	local right = Vector3.new(camera.RightVector.X, 0, camera.RightVector.Z).Unit
	-- Debout, un peu renversé vers la caméra quand elle plonge : l'autocollant se voit toujours en entier
	local pitch = math.clamp(-camera.LookVector.Y, 0, 0.9) * 0.55
	local back = Vector3.new(camera.LookVector.X, 0, camera.LookVector.Z)
	local facingCamera = CFrame.lookAt(Vector3.zero, if back.Magnitude > 0.01 then back else Vector3.zAxis)
		* BACKWARDS
		* CFrame.Angles(pitch, 0, 0)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			for _, scribble in sync(player, root.Position) do
				local moving = advance(scribble, root, dt)
				local painting = not moving and scribble.mode == "paint"
				if moving then
					local across = scribble.headX * right.X + scribble.headZ * right.Z
					if math.abs(across) > 0.4 then
						scribble.facing = if across > 0 then 1 else -1
					end
				elseif scribble.mode == "point" then
					scribble.facing = if (Layout.WELCOME.x - scribble.x) * right.X >= 0 then 1 else -1
				elseif painting and scribble.faceX then
					scribble.facing = if (scribble.faceX - scribble.x) * right.X >= 0 then 1 else -1
				end
				if moving or painting then
					scribble.idleSince = clock
				end
				scribble.moving = moving
				local isLoud = painting and player == Players.LocalPlayer and PerkView.isLoud(scribble.x, scribble.z)
				pose(scribble, moving, painting, facingCamera, right, isLoud)
			end
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return TroopView
