-- La mer d'encre de The Deep End, vue de son seul joueur : tant que la vanne est fermée, une nappe recouvre toute la fosse. La première fois qu'il
-- s'approche avec la zone ouverte, elle descend et disparaît (Sluice.opening) ; ensuite, il la trouve vidée. Sa caméra reste à lui, rien ne le bloque.
-- Le fond, lui, est le même pour tous (server/World/Deep).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Sluice = require(Shared:WaitForChild("Sluice"))
local Zones = require(Shared:WaitForChild("Zones"))

local Audio = require(script.Parent:WaitForChild("Audio"))

local ZONE = "deep"
local FOAM, STREAK = Color3.fromRGB(255, 255, 255), Color3.fromRGB(92, 108, 196)
-- La passe sous la vanne, dans l'épaisseur du barrage
local GAP = { x1 = 0, x2 = 16, z1 = -198, z2 = -192.4 }
-- L'écume des parois : longueur d'un rouleau
local ROLL = 11
local WHALE = { x = 0, z = 0 }
for _, mark in Layout.LANDMARKS do
	if mark.id == "whale" then
		WHALE = { x = mark.x, z = mark.z }
	end
end

export type Show = { turn: number, lift: number, sea: number, isOver: boolean }

-- `onSeen` : à appeler quand la scène commence, pour qu'elle ne se rejoue jamais
local SeaView = { onSeen = function(_: string) end }
local SHUT: Show = { turn = 0, lift = 0, sea = 1, isOver = false }
local OPEN: Show = { turn = 0, lift = 1, sea = 0, isOver = true }
local isBuilt = false
local water, foam
-- Ce qui flotte sur la nappe : { part, offset }
local streaks = {}
local plug: Part
-- L'écume au ras de l'eau contre la baleine : { part, side (de -1 à 1), turn }
local collar = {}
-- nil : la vanne est fermée ; secondes depuis le début de la scène ; math.huge : ouverte
local since: number? = nil
local shown: number? = nil

-- Cette méthode permet de connaître la fosse : ses quatre bords.
local function edges(): (number, number, number, number)
	local area = Layout.ZONES.deep
	return area.minX, area.maxX, area.minZ, GAP.z1
end

-- Cette méthode permet de tendre la nappe et ses reflets, et de boucher la passe du barrage.
local function buildWater()
	local x1, x2, z1, z2 = edges()
	water = ModelKit.new("DeepSea")
	water:add({
		shape = "box",
		size = Vector3.new(x2 - x1 + 4, 0.2, z2 - z1 + 2),
		at = CFrame.new((x1 + x2) / 2, 0, (z1 + z2) / 2 - 1),
		color = Sluice.SEA.color,
		name = "Surface",
	})
	local random = Random.new(29)
	for index = 1, 22 do
		water:add({
			shape = "box",
			size = Vector3.new(random:NextNumber(5, 11), 0.06, 0.7),
			at = CFrame.new(x1 + (x2 - x1) * ((index * 0.382) % 1), 0.14, random:NextNumber(z1 + 6, z2 - 6)),
			color = STREAK,
			name = "Streak",
		})
	end
	for _, piece in water.pieces do
		table.insert(streaks, { part = piece.part, offset = piece.offset })
	end
	plug = water:add({
		shape = "box",
		size = Vector3.new(GAP.x2 - GAP.x1, 1, GAP.z2 - GAP.z1),
		at = CFrame.new((GAP.x1 + GAP.x2) / 2, 0, (GAP.z1 + GAP.z2) / 2),
		color = Sluice.SEA.color,
		name = "Plug",
	})
end

-- Cette méthode permet de cerner d'écume la baleine à demi noyée : sans elle, la nappe couperait son dessin net.
local function buildCollar()
	for index = 0, 8 do
		local isHigh = index % 2 == 0
		local first = #water.pieces + 1
		water:add({
			shape = "box",
			size = Vector3.new(13.4, if isHigh then 1.7 else 1.2, 2),
			at = CFrame.identity,
			color = FOAM,
			outline = 0.22,
			name = "Collar",
		})
		for at = first, #water.pieces do
			table.insert(collar, {
				part = water.pieces[at].part,
				side = index / 4 - 1,
				turn = CFrame.Angles(0, 0, math.rad(if isHigh then 3 else -4)),
			})
		end
	end
end

-- Cette méthode permet de rouler l'écume en haut des trois parois : elle n'apparaît qu'avec la fosse, sinon elle en trahirait la forme.
local function buildFoam()
	local x1, x2, z1, z2 = edges()
	foam = ModelKit.new("DeepFoam")
	for _, side in
		{
			{ from = Vector3.new(x1, 0, z2), to = Vector3.new(x1, 0, z1), turn = 90 },
			{ from = Vector3.new(x1, 0, z1), to = Vector3.new(x2, 0, z1), turn = 0 },
			{ from = Vector3.new(x2, 0, z1), to = Vector3.new(x2, 0, z2), turn = -90 },
		}
	do
		local length = (side.to - side.from).Magnitude
		local count = math.round(length / ROLL)
		for index = 1, count do
			local isHigh = index % 2 == 0
			foam:add({
				shape = "box",
				size = Vector3.new(length / count + 0.8, if isHigh then 2.2 else 1.7, 2.6),
				at = CFrame.new(side.from:Lerp(side.to, (index - 0.5) / count))
					* CFrame.Angles(0, math.rad(side.turn), 0)
					* CFrame.new(0, Sluice.SEA.y + 0.4, if isHigh then 0.5 else 0.1)
					* CFrame.Angles(math.rad(12), 0, math.rad(if isHigh then 3 else -3)),
				color = FOAM,
				outline = 0.24,
				name = "Foam",
			})
		end
	end
end

-- Cette méthode permet de préparer la mer lorsque le client démarre ; rien tant que la zone est en chantier.
function SeaView.start()
	isBuilt = not Zones.isComing(ZONE)
	if not isBuilt then
		return
	end
	buildWater()
	buildCollar()
	buildFoam()
	water.model.Parent = workspace
end

-- Cette méthode permet de poser la mer à son niveau, de 1 (pleine) à 0 (partie) ; elle ne bouge que si le niveau a changé.
local function draw(level: number)
	if level == shown then
		return
	end
	shown = level
	foam.model.Parent = if level < 1 then workspace else nil
	water.model.Parent = if level > 0 then workspace else nil
	if level <= 0 then
		return
	end
	local y = Sluice.seaAt(level)
	local rise = CFrame.new(0, y - 0.1, 0)
	for _, item in streaks do
		item.part.CFrame = rise * item.offset
	end
	-- Demi-largeur de la baleine à cette hauteur, relevée sur son image : ses nageoires s'écartent sous l'eau
	local half = 44.5 + 8.5 * math.clamp((1.6 - y) / 9, 0, 1)
	for _, tuft in collar do
		tuft.part.CFrame = CFrame.new(WHALE.x + tuft.side * (half - 5), y + 0.3, WHALE.z + 1.4) * tuft.turn
	end
	-- Le mur d'encre de la passe baisse avec elle, jusqu'au seuil
	local sill = Layout.QUAY.y
	local tall = math.max(y - sill, 0.05)
	plug.Size = Vector3.new(plug.Size.X, tall, plug.Size.Z)
	plug.CFrame = CFrame.new((GAP.x1 + GAP.x2) / 2, sill + tall / 2, (GAP.z1 + GAP.z2) / 2)
	plug.Transparency = if y > sill then 0 else 1
end

-- Cette méthode permet de décider si la scène commence : zone ouverte, sauvegarde lue (`seen` présent), et le joueur tout près.
-- `isSettled` : plus aucune goutte en route vers la vanne.
local function follow(from: Vector3?, isOpen: boolean, seen: string?, isSettled: boolean)
	if since or not isOpen or not seen then
		return
	end
	if Zones.read(seen)[ZONE] then
		since = math.huge
		return
	end
	local spot = Layout.SLUICE
	if
		from
		and isSettled
		and (Vector3.new(from.X, 0, from.Z) - Vector3.new(spot.x, 0, spot.z)).Magnitude < Sluice.OPENING.near
	then
		since = 0
		SeaView.onSeen(ZONE)
	end
end

-- Cette méthode permet de faire vivre la mer à chaque image, et de dire à la vanne où en est l'ouverture. `isOpen` : la zone est ouverte au joueur ;
-- `seen` : l'attribut du même nom, nil tant que la sauvegarde n'est pas lue ; `isSettled` : la vanne a reçu toutes ses gouttes.
function SeaView.step(dt: number, from: Vector3?, isOpen: boolean, seen: string?, isSettled: boolean): Show
	if not isBuilt then
		return SHUT
	end
	follow(from, isOpen, seen, isSettled)
	local show = SHUT
	if since == math.huge then
		show = OPEN
	elseif since then
		local before = Sluice.opening(since)
		since += dt
		show = Sluice.opening(since)
		local times = Sluice.OPENING
		if before.lift == 0 and show.lift > 0 then
			Audio.play("bass", 0.8)
		elseif before.sea == 1 and show.sea < 1 then
			Audio.play("splash", 0.7)
		end
		-- La mer qui s'en va s'entend comme l'encre qu'on verse
		SeaView.isPouring = since > times.turn + times.lift and not show.isOver
		if show.isOver then
			since = math.huge
		end
	end
	draw(show.sea)
	return show
end

-- Vrai pendant que la mer descend : init.client le dit à Audio.pour
SeaView.isPouring = false

return SeaView
