-- Les bâtiments de la cité du ciel qu'on peint du dehors, en formes simples (docs/design/ciel.md, parties 3 et 5) : le haricot, au milieu de la ville, puis
-- le moulin, le phare et le beffroi. La couleur monte de bas en haut avec l'encre versée ; la troupe y grimpe ; un étage plein se fête. Le haricot
-- pousse à chaque poussée finie, jusque dans les nuages ; les ailes du moulin tournent dès son premier étage. Tant que la cité est fermée, des barricades
-- gardent la plante, avec le nombre de gribouillis à trouver.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local City = require(Shared:WaitForChild("City"))
local Layout = require(Shared:WaitForChild("Layout"))
local Lift = require(Shared:WaitForChild("Lift"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Sky = require(Shared:WaitForChild("Sky"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local GearView = require(script.Parent:WaitForChild("GearView"))
local InkSign = require(script.Parent:WaitForChild("InkSign"))
local TroopView = require(script.Parent:WaitForChild("TroopView"))
local ZoneView = require(script.Parent:WaitForChild("ZoneView"))

local SiteView = {}
local player = Players.LocalPlayer

local WHITE, INK, GOLD = Color3.fromRGB(250, 250, 252), ModelKit.INK, ModelKit.GOLD
local GREEN, LEAF = Color3.fromRGB(75, 200, 75), Color3.fromRGB(150, 232, 120)
local SOIL, WOOD = Color3.fromRGB(150, 98, 60), Color3.fromRGB(205, 140, 78)
-- Hauteur de la plante : le petit plant, puis après chaque poussée ; elle grandit en tant de secondes
local TALL = { 5, 22, 60, Lift.TOP }
local GROW = 1.1
-- La tige : longueur d'un morceau, rayon en bas et en haut, et son ondulation
local PIECE, THICK, THIN, SWAY = 6, 1.7, 0.9, 1.2
-- Les tours : anneaux empilés, rayon en bas et en haut, couleur
local TOWERS = {
	mill = { rings = 8, tall = 27, low = 7, high = 4.6, tint = Color3.fromRGB(255, 94, 94) },
	light = { rings = 8, tall = 34, low = 5, high = 3.2, tint = Color3.fromRGB(255, 184, 0) },
	bell = { rings = 8, tall = 32, low = 5.5, high = 5, tint = Color3.fromRGB(143, 91, 255) },
}
-- Tours par seconde des ailes, par étage fini ; elles s'arrêtent de calculer au-delà de tant de studs
local SPIN, SEEN = 0.09, 420
-- Part du chemin que fait la couleur montrée vers la vraie, par seconde ; sans coup de pinceau, la troupe redescend au bout de tant de secondes
local PACE, IDLE, CHEER = 7, 0.9, 1.6
-- La pancarte se lit à moins de tant de studs du bâtiment, et se tient à tant de studs de son flanc : plus près, il la cacherait à moitié sur un téléphone
local NEAR, SIDE = 46, 11

local folder = Instance.new("Folder")
folder.Name = "Sites"
local clock, nextDrop = 0, 0
-- [bâtiment] = { site, floor (hauteur du sol), shown : part montrée, floors, sign, paintedAt, cheerUntil }
local sites: { [string]: any } = {}
local bean = { pieces = {}, tall = 0, goal = 0, from = 0, age = math.huge, fence = nil :: Model? }
local sails: { any } = {}
local spin = 0
local state: City.State = City.new()
local known: string? = nil
local isKnown = false
-- Après un départ d'essai, tout se pose sans fête jusqu'à cet instant : l'annonce arrive avant la nouvelle cité, ou après, selon les fois
local quietUntil = 0
local QUIET = 2

-- Cette méthode permet de bâtir un morceau de tige et sa feuille, à la hauteur `index` ; cachés d'abord.
local function newStalk(index: number, x: number, floor: number, z: number)
	local part = (index - 1) * PIECE / Lift.TOP
	local radius = THICK + (THIN - THICK) * part
	local at = Vector3.new(
		x + math.sin(index * 0.7) * SWAY,
		floor + (index - 0.5) * PIECE,
		z + math.cos(index * 0.9) * SWAY - SWAY
	)
	local kit = ModelKit.new("Stalk")
	kit:add({
		shape = "tube",
		size = Vector3.new(PIECE + 0.6, radius * 2, radius * 2),
		at = CFrame.new(at) * ModelKit.UPRIGHT,
		color = WHITE,
		outline = 0.25,
		name = "Stem",
	})
	local side = if index % 2 == 0 then 1 else -1
	local turn = CFrame.Angles(0, index * 1.9, side * 0.35)
	kit:add({
		shape = "ball",
		size = Vector3.new(6.5, 0.8, 4),
		at = CFrame.new(at) * turn * CFrame.new(side * 4, 0.6, 0),
		color = WHITE,
		outline = 0.2,
		name = "Leaf",
	})
	kit.model.Parent = folder
	return { kit = kit, low = (index - 1) * PIECE, isGreen = false, isSeen = true }
end

-- Cette méthode permet de planter le haricot : son carré de terre, et tous les morceaux de sa tige.
local function buildBean()
	local site = Sky.SITES.bean
	local floor = Layout.floorAt(site.x, site.z)
	local kit = ModelKit.new("BeanBed")
	kit:add({
		shape = "box",
		size = Vector3.new(site.halfX * 2, 0.5, site.halfZ * 2),
		at = CFrame.new(site.x, floor + 0.2, site.z),
		color = SOIL,
		outline = 0.25,
		name = "Soil",
	})
	kit.model.Parent = folder
	for index = 1, math.ceil(Lift.TOP / PIECE) do
		bean.pieces[index] = newStalk(index, site.x, floor, site.z)
	end
end

-- Cette méthode permet de dresser les barricades autour de la plante, et le nombre de gribouillis à trouver ; elles arrêtent le joueur, chez lui seulement.
local function buildFence(): Model
	local site = Sky.SITES.bean
	local floor = Layout.floorAt(site.x, site.z)
	local kit = ModelKit.new("BeanFence")
	local reach = site.halfX + 1.2
	for turn = 0, 3 do
		local at = CFrame.new(site.x, floor, site.z) * CFrame.Angles(0, turn * math.pi / 2, 0) * CFrame.new(0, 0, reach)
		for _, plank in { { 1.6, 0.05 }, { 3.4, -0.06 } } do
			kit:add({
				shape = "box",
				size = Vector3.new(reach * 2 + 1, 0.9, 0.4),
				at = at * CFrame.new(0, plank[1], 0) * CFrame.Angles(0, 0, plank[2]),
				color = WOOD,
				outline = 0.18,
				name = "Plank",
			})
		end
		kit:add({
			shape = "box",
			size = Vector3.new(0.8, 4.8, 0.8),
			at = at * CFrame.new(-reach, 2.4, 0),
			color = WOOD,
			outline = 0.18,
			name = "Post",
		})
		kit:add({
			shape = "box",
			size = Vector3.new(reach * 2, 9, 0.8),
			at = at * CFrame.new(0, 4.5, 0),
			color = INK,
			transparency = 1,
			collide = true,
			name = "Stop",
		})
	end
	local board = kit:add({
		shape = "box",
		size = Vector3.new(5, 3.6, 0.4),
		at = CFrame.new(site.x, floor + 4.2, site.z + reach + 0.5),
		color = GOLD,
		outline = 0.25,
		name = "Board",
	})
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.LuckiestGuy
	label.TextScaled = true
	label.TextColor3 = INK
	label.Text = tostring(Sky.NEED)
	label.Parent = gui
	gui.Parent = board
	kit.model.Parent = folder
	return kit.model
end

-- Cette méthode permet de bâtir une tour d'anneaux blancs, chacun avec sa couleur par-dessus, encore cachée ; et ses ailes, si c'est le moulin.
local function buildTower(id: string, style, site, floor: number)
	local kit = ModelKit.new("Site_" .. id)
	local paints = {}
	local tall = style.tall / style.rings
	for index = 1, style.rings do
		local wide = (style.low + (style.high - style.low) * (index - 1) / (style.rings - 1)) * 2
		local at = CFrame.new(site.x, floor + (index - 0.5) * tall, site.z) * ModelKit.UPRIGHT
		kit:add({
			shape = "tube",
			size = Vector3.new(tall, wide, wide),
			at = at,
			color = WHITE,
			outline = 0.25,
			name = "Ring",
		})
		local coat = kit:add({
			shape = "tube",
			size = Vector3.new(tall, wide + 0.3, wide + 0.3),
			at = at,
			color = if index % 2 == 0 then style.tint else style.tint:Lerp(WHITE, 0.25),
			transparency = 1,
			name = "Coat",
		})
		paints[index] = { part = coat, wide = wide + 0.3, shown = -1 }
	end
	local top = floor + style.tall
	kit:add({
		shape = "ball",
		size = Vector3.new(style.high * 2 + 2, style.high * 1.8, style.high * 2 + 2),
		at = CFrame.new(site.x, top, site.z),
		color = WHITE,
		outline = 0.3,
		name = "Dome",
	})
	if id == "mill" then
		-- Face à l'est, d'où l'on arrive
		local hub = CFrame.new(site.x + style.high + 1.6, top - 4, site.z)
		for blade = 0, 3 do
			local from = #kit.pieces
			kit:add({
				shape = "box",
				size = Vector3.new(0.5, 13, 3),
				at = CFrame.new(),
				color = WHITE,
				outline = 0.2,
				name = "Sail",
			})
			for at = from + 1, #kit.pieces do
				table.insert(sails, { part = kit.pieces[at].part, hub = hub, turn = blade * math.pi / 2 })
			end
		end
	end
	kit.model.Parent = folder
	return paints
end

-- Cette méthode permet de bâtir les quatre bâtiments lorsque le client démarre, s'il y a un ciel.
function SiteView.start()
	if not Sky.isOn() then
		return
	end
	buildBean()
	for id, site in Sky.SITES do
		local floor = Layout.floorAt(site.x, site.z)
		local style = (TOWERS :: any)[id]
		sites[id] = {
			site = site,
			floor = floor,
			style = style,
			paints = if style then buildTower(id, style, site, floor) else nil,
			shown = 0,
			floors = 0,
			sign = InkSign.new(folder, Balance.city.buildings[id].name),
			paintedAt = -math.huge,
			cheerUntil = 0,
		}
	end
	folder.Parent = workspace
end

-- Cette méthode permet de connaître la part peinte d'un bâtiment entier, tous étages compris, de 0 à 1.
local function partOf(id: string): number
	local floor, ink = City.next(state, id)
	local count = #Balance.city.buildings[id].floors
	return if floor and ink then (state[id].floors + state[id].spent / ink) / count else 1
end

-- Cette méthode permet de situer le haut de la couleur sur la plante, au-dessus du sol, pour une part peinte.
local function greenOf(part: number): number
	if part >= 1 then
		return Lift.TOP
	end
	local count = #Balance.city.buildings.bean.floors
	local at = part * count
	local floor = math.min(math.floor(at), count - 1)
	local low = if floor == 0 then 0 else TALL[floor]
	return low + (TALL[floor + 1] - low) * (at - floor)
end

-- Cette méthode permet de montrer la plante à sa hauteur, verte jusqu'à `green` ; seuls les morceaux qui changent sont touchés.
local function drawBean(tall: number, green: number)
	for index, piece in bean.pieces do
		local isSeen = piece.low < tall - 0.5
		local isGreen = piece.low + PIECE * 0.6 <= green or index == 1 and green > 1
		if piece.isSeen ~= isSeen then
			piece.isSeen = isSeen
			piece.kit.model.Parent = if isSeen then folder else nil
		end
		if piece.isGreen ~= isGreen then
			piece.isGreen = isGreen
			for _, each in piece.kit.pieces do
				if not each.hull then
					each.part.Color = if not isGreen then WHITE elseif each.part.Name == "Leaf" then LEAF else GREEN
				end
			end
		end
	end
end

-- Cette méthode permet de montrer la couleur d'une tour : anneau par anneau, celui du haut à moitié.
local function drawTower(entry)
	local style = entry.style
	local tall = style.tall / style.rings
	for index, coat in entry.paints do
		local part = math.clamp(entry.shown * style.rings - (index - 1), 0, 1)
		if math.abs(part - coat.shown) > 0.004 then
			coat.shown = part
			coat.part.Transparency = if part > 0.01 then 0 else 1
			local high = math.max(tall * part, 0.05)
			coat.part.Size = Vector3.new(high, coat.wide, coat.wide)
			coat.part.CFrame = CFrame.new(entry.site.x, entry.floor + (index - 1) * tall + high / 2, entry.site.z)
				* ModelKit.UPRIGHT
		end
	end
end

-- Cette méthode permet de fêter un étage plein : la plante bondit, la tour éclate de couleur, la troupe saute de joie.
local function celebrate(id: string, entry)
	entry.cheerUntil = clock + CHEER
	Audio.play("cheer")
	Audio.play("page")
	local tint = if entry.style then entry.style.tint else GREEN
	Effects.burst(Vector3.new(entry.site.x, entry.floor + 9, entry.site.z), { tint, GOLD, WHITE }, 26, 14, 1.5)
	TroopView.cheer(player.UserId, CHEER)
	if id == "bean" then
		bean.from, bean.goal, bean.age = bean.tall, TALL[math.min(entry.floors + 1, #TALL)], 0
		Audio.play("rise", 0.7)
	end
end

-- Cette méthode permet de relire la cité du joueur quand elle change ; la première fois, et après un départ d'essai, tout se pose sans fête.
local function refresh()
	local text = player:GetAttribute("City") :: string?
	if text == known and isKnown then
		return
	end
	known, state = text, City.read(text)
	local isQuiet = not isKnown or clock < quietUntil
	for id, entry in sites do
		local before = entry.floors
		entry.floors = state[id].floors
		if not isQuiet and entry.floors == before + 1 then
			celebrate(id, entry)
		elseif isQuiet or entry.floors ~= before then
			-- Tout autre écart se pose d'un coup, la hauteur de la plante comprise
			entry.shown = -1
			if id == "bean" then
				bean.tall = TALL[math.min(entry.floors + 1, #TALL)]
				bean.goal, bean.from, bean.age = bean.tall, bean.tall, math.huge
			end
		end
	end
	isKnown = text ~= nil
end

-- Cette méthode permet d'oublier la partie d'avant (départ d'essai).
function SiteView.forget()
	isKnown, quietUntil = false, clock + QUIET
end

-- Cette méthode permet de dire à la troupe où grimper : autour du bâtiment, du côté de son joueur, à la hauteur de la couleur, sans sortir de l'écran.
local function newWall(entry, root: BasePart)
	local site = entry.site
	local angle = math.atan2(root.Position.Z - site.z, root.Position.X - site.x)
	local wall = { isDone = false }
	-- Cette méthode permet de situer le n-ième de `count` gribouillis, au bord de la couleur, sur l'arc tourné vers son joueur.
	function wall.spot(index: number, count: number): Vector3
		local around = angle + (index - (count + 1) / 2) / math.max(count, 1) * math.pi * 1.3
		local high = if entry.style then entry.shown * entry.style.tall else greenOf(entry.shown)
		local radius = site.body + 1.2
		-- Deux rangs : à treize sur une tige, on ne verrait qu'eux
		local lift = math.clamp(high - 2.4, 0, 13) + (index % 2) * 2.2
		return Vector3.new(site.x + math.cos(around) * radius, entry.floor + lift, site.z + math.sin(around) * radius)
	end
	return wall
end

-- Cette méthode permet de montrer un coup de pinceau accepté par le serveur ; ceux du château : CastleView.
function SiteView.onCity(event)
	local entry = sites[event.id]
	if entry and event.result ~= "dry" then
		entry.paintedAt = clock
	end
end

-- Cette méthode permet de peindre à l'écran un bâtiment en cours : l'encre vole vers lui, la troupe grimpe, la pancarte dit ce qui manque.
local function stepSite(id: string, entry, dt: number, root: BasePart?, top: number)
	local part = partOf(id)
	if entry.shown < 0 then
		entry.shown = part
	elseif entry.shown ~= part then
		entry.shown += (part - entry.shown) * (1 - math.exp(-dt * PACE))
		entry.shown = if math.abs(part - entry.shown) < 0.0005 then part else entry.shown
	end
	if entry.paints then
		drawTower(entry)
	end
	local isBusy = root ~= nil and clock - entry.paintedAt < IDLE
	local floor, ink = City.next(state, id)
	local left: number? = nil
	local at = Vector3.zero
	if root then
		local site = entry.site
		local away = Vector3.new(root.Position.X - site.x, 0, root.Position.Z - site.z)
		local far = away.Magnitude
		local canPaint = id ~= "bean" or ZoneView.open()[Sky.ID] == true
		if floor and ink and canPaint and far < NEAR and math.abs(root.Position.Y - entry.floor) < 20 then
			left = ink - state[id].spent
		end
		-- À côté du bâtiment, un peu derrière : jamais entre le joueur et sa caméra
		local eye = workspace.CurrentCamera.CFrame
		local right = Vector3.new(eye.RightVector.X, 0, eye.RightVector.Z)
		right = if right.Magnitude > 0.01 then right.Unit else Vector3.xAxis
		at = Vector3.new(site.x, entry.floor + 9.5, site.z) + right * (site.body + SIDE)
		if isBusy and clock >= nextDrop then
			nextDrop = clock + 0.09
			local tint = if entry.style then entry.style.tint else GREEN
			local high = if entry.style then entry.shown * entry.style.tall else greenOf(entry.shown)
			local goal = Vector3.new(site.x, entry.floor + math.clamp(high, 1, 16), site.z)
				+ (if far > 0.1 then away.Unit * site.body else Vector3.zero)
			Effects.drop(GearView.potTop(player), function()
				return goal
			end, tint, 0.6, 4, 0.4)
			Audio.play("splash", 0.9 + 0.5 * part)
		end
		if isBusy and not entry.wall and not TroopView.wall then
			entry.wall = newWall(entry, root)
			TroopView.wall = entry.wall
		end
	end
	if entry.wall and not isBusy then
		if TroopView.wall == entry.wall then
			TroopView.wall = nil
		end
		entry.wall = nil
	end
	InkSign.set(entry.sign, dt, at, left, nil, top)
end

-- Cette méthode permet de faire vivre les bâtiments à chaque image ; `root` : le corps du joueur ; `top` : bas de la barre du haut, en pixels.
function SiteView.step(dt: number, root: BasePart?, top: number)
	if not Sky.isOn() then
		return
	end
	clock += dt
	refresh()
	for id, entry in sites do
		stepSite(id, entry, dt, root, top)
	end
	-- La plante grandit, dépasse un peu, puis se pose
	if bean.age < GROW then
		bean.age += dt
		local t = math.min(bean.age / GROW, 1)
		local eased = 1 - (1 - t) ^ 3
		bean.tall = bean.from + (bean.goal - bean.from) * eased
	end
	drawBean(bean.tall, greenOf(sites.bean.shown))
	local isClosed = player:GetAttribute("Zones") ~= nil and not ZoneView.open()[Sky.ID]
	if isClosed and not bean.fence then
		bean.fence = buildFence()
	elseif not isClosed and bean.fence then
		bean.fence:Destroy()
		bean.fence = nil
	end
	local mill = sites.mill
	if #sails > 0 and (mill.floors > 0 or spin == 0) then
		spin += dt * SPIN * mill.floors * math.pi * 2 + (if spin == 0 then 0.4 else 0)
		local eye = workspace.CurrentCamera.CFrame.Position
		if spin < 1 or (eye - sails[1].hub.Position).Magnitude < SEEN then
			for _, sail in sails do
				sail.part.CFrame = sail.hub * CFrame.Angles(spin + sail.turn, 0, 0) * CFrame.new(0, 7.5, 0)
			end
		end
	end
end

-- Cette méthode permet de résumer les bâtiments, pour les essais.
function SiteView.state(): any
	local list: any = { bean = bean.tall, isFenced = bean.fence ~= nil }
	for id, entry in sites do
		list[id .. "Shown"], list[id .. "Floors"] = entry.shown, entry.floors
	end
	return list
end

return SiteView
