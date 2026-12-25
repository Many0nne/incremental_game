-- Les trombones cachés, pour leur joueur seul : debout dans leur coin, face à la caméra, sans lueur, ni flèche, ni clignotement (docs/design/explorer.md).
-- On les trouve en regardant derrière les choses. Ramassés, ils filent au joueur avec un petit bruit de métal.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClipArt = require(Shared:WaitForChild("ClipArt"))
local Format = require(Shared:WaitForChild("Format"))
local Framing = require(Shared:WaitForChild("Framing"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Paper = require(Shared:WaitForChild("Paper"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))

local ClipView = {}

-- Hauteur d'un trombone, en studs ; plus loin que `FAR` studs du joueur, il ne se dessine pas
local SIDE, FAR = 3.2, 220
-- Celui d'un monstre rapetisse ses dernières secondes, comme les jetons (DropView) ; ramassé, il file au joueur
local SHRINK, SMALLEST, GRAB = 4, 0.35, 0.3
-- Trombones d'une récompense : un tous les tant de secondes
local APART = 0.09

local folder: Folder
local clock = 0
-- Autocollants libres, ceux des cachettes ([place]), ceux des monstres ([numéro]), et ceux qui volent
local pool: { any } = {}
local hidden: { [string]: any } = {}
local loose: { [number]: any } = {}
local flying: { any } = {}

-- Cette méthode permet de prendre un trombone de papier dans la réserve, ou de le construire.
local function takeSticker()
	local sticker = table.remove(pool)
	if not sticker then
		local part = Paper.part("Clip", Vector3.new(SIDE, SIDE, 0.05))
		Paper.image(Paper.canvas(part, Enum.NormalId.Front, 5, 5), ClipArt.clip, 1)
		sticker = { part = part, shadow = ModelKit.blob(1) }
	end
	sticker.part.Parent, sticker.shadow.Parent = folder, folder
	return sticker
end

-- Cette méthode permet de rendre un trombone à la réserve.
local function giveSticker(sticker)
	sticker.part.Parent, sticker.shadow.Parent = nil, nil
	table.insert(pool, sticker)
end

-- Cette méthode permet de poser un trombone debout, son pied en `foot` ; `ground` : hauteur de son ombre, nil en vol.
local function place(sticker, foot: Vector3, size: number, ground: number?, facing: CFrame)
	local side = SIDE * size
	sticker.part.Size = Vector3.new(side, side, 0.05)
	sticker.part.CFrame = CFrame.new(foot + Vector3.new(0, side / 2, 0)) * facing
	local round = if ground then side * 0.7 else 0.05
	sticker.shadow.Size = Vector3.new(0.05, round, round)
	sticker.shadow.CFrame = CFrame.new(foot.X, (ground or foot.Y) + 0.12, foot.Z) * ModelKit.UPRIGHT
end

-- Cette méthode permet de préparer le dossier des trombones lorsque le client démarre.
function ClipView.start()
	folder = Instance.new("Folder")
	folder.Name = "Clips"
	folder.Parent = workspace
end

-- Cette méthode permet de faire voler un trombone d'un point jusqu'au joueur ; `to()` : où il est, `delay` : secondes avant de partir.
local function fly(from: Vector3, to: () -> Vector3, delay: number)
	table.insert(flying, { sticker = takeSticker(), from = from, to = to, age = -delay })
end

-- Cette méthode permet de poser le trombone qu'un monstre battu laisse tomber.
function ClipView.onDrop(event)
	local ground = Layout.groundAt(event.x, event.z)
	loose[event.id] = {
		sticker = takeSticker(),
		foot = Vector3.new(event.x, ground + 0.15, event.z),
		ground = ground,
		untilAt = clock + event.seconds,
	}
end

-- Cette méthode permet de ramasser un trombone à l'écran : il file au joueur, avec son compte ; `to()` : où est le joueur.
function ClipView.onTake(event, to: () -> Vector3)
	local from = Vector3.new(event.x, Layout.groundAt(event.x, event.z) + 0.15, event.z)
	for id, drop in loose do
		if not event.spot and (drop.foot - from).Magnitude < 0.5 then
			giveSticker(drop.sticker)
			loose[id] = nil
			break
		end
	end
	local spot = event.spot and hidden[event.spot]
	if spot then
		giveSticker(spot)
		hidden[event.spot] = nil
	end
	fly(from, to, 0)
	Audio.play("coin", 1.6)
	-- Les pièces d'une cachette, comme les jetons d'un monstre ; dessous, en clair, le trombone
	if event.coins then
		Effects.tally("coins", from + Vector3.new(0, SIDE + 2.4, 0), event.coins, "+", ModelKit.GOLD)
	end
	Effects.tally("clips", from + Vector3.new(0, SIDE + 0.6, 0), 1, "+", ModelKit.PAPER)
end

-- Cette méthode permet de donner au joueur les trombones et le papier calque d'une récompense ; `at` : la poitrine de celui qui les donne ; `coins` : ses pièces.
function ClipView.pay(at: Vector3, clips: number?, sheets: number?, to: () -> Vector3, coins: number?)
	for index = 1, clips or 0 do
		fly(at, to, index * APART)
	end
	if clips then
		local more = if coins then `+{Format.number(coins)} coins, ` else ""
		Effects.label(at + Vector3.new(0, 2.6, 0), `{more}+{clips} paper clips`, ModelKit.GOLD, true)
	end
	if sheets then
		Effects.label(at + Vector3.new(0, 5, 0), "TRACING PAPER!", ModelKit.GOLD, true)
	end
end

-- Cette méthode permet de tenir les cachettes à jour et d'animer ce qui vole ; `spots` : les places garnies (Clips.read), `from` : le joueur.
function ClipView.step(dt: number, spots: { [string]: any }, from: Vector3?)
	clock += dt
	local facing = Framing.standing(workspace.CurrentCamera.CFrame)
	for id, sticker in hidden do
		if not spots[id] then
			giveSticker(sticker)
			hidden[id] = nil
		end
	end
	for id, spot in spots do
		local isNear = from ~= nil and (from.X - spot.x) ^ 2 + (from.Z - spot.z) ^ 2 < FAR * FAR
		if isNear and not hidden[id] then
			hidden[id] = takeSticker()
		elseif not isNear and hidden[id] then
			giveSticker(hidden[id])
			hidden[id] = nil
		end
		if hidden[id] then
			local ground = Layout.groundAt(spot.x, spot.z) + (spot.up or 0)
			place(hidden[id], Vector3.new(spot.x, ground + 0.15, spot.z), 1, ground, facing)
		end
	end
	for id, drop in loose do
		local left = drop.untilAt - clock
		if left <= 0 then
			giveSticker(drop.sticker)
			loose[id] = nil
		else
			local size = SMALLEST + (1 - SMALLEST) * math.clamp(left / SHRINK, 0, 1)
			place(drop.sticker, drop.foot, size, drop.ground, facing)
		end
	end
	for index = #flying, 1, -1 do
		local flight = flying[index]
		flight.age += dt
		local t = math.max(flight.age / GRAB, 0)
		if t >= 1 then
			giveSticker(flight.sticker)
			table.remove(flying, index)
		else
			local at = flight.from:Lerp(flight.to(), t * t) + Vector3.new(0, 5 * t * (1 - t), 0)
			place(flight.sticker, at, if flight.age < 0 then 0.01 else 1 - 0.6 * t, nil, facing)
		end
	end
end

return ClipView
