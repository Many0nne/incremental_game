-- La pancarte de la cité du ciel : l'étiquette de la ville (client/PriceTag), plantée sur ce qu'on peint. Toujours face à la caméra, elle se lit aussi de
-- biais, et sur un petit téléphone ; elle reste dans l'écran, sous sa barre du haut et à droite de ses boutons. Sa taille est en pixels : rapprochée de la
-- caméra le long du même regard, elle ne change pas à l'écran et sort des murs.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Format = require(Shared:WaitForChild("Format"))

local PriceTag = require(script.Parent:WaitForChild("PriceTag"))

local InkSign = {}

local player = Players.LocalPlayer

-- Au-delà de tant de studs, elle disparaît
local FAR = 130
-- Elle descend d'autant de studs au plus pour rester sous la barre du haut de l'écran ; au-delà, elle s'efface. Une carte plus haute que `TALL` studs et
-- `MORE` pixels descend d'autant plus : haute ou basse, elle se voit des mêmes endroits
local DROP, TALL, MORE = 3.6, 4.4, 14
-- Marge gardée avec les côtés de l'écran, en pixels
local EDGE = 6
-- Part du chemin faite par seconde vers sa nouvelle place
local PACE = 6
-- Devant un bâtiment, au moins tant de studs en avant de son milieu : sa découpe tourne, et les ailes du moulin sont larges
local CLEAR = 7
-- Devant la marche et les murs du château, tant de studs
local GAP = 0.4
-- Ce que le joueur et ses pots prennent autour de son milieu, en studs : de côté, et en hauteur
local BODY_WIDE, BODY_TALL = 3, 3.5

-- Bord droit des boutons de gauche de l'écran, en pixels
local beside = 0

-- Cette méthode permet de tenir les pancartes à droite des boutons de gauche, qui finissent à `px` pixels.
function InkSign.beside(px: number)
	beside = px
end

-- Cette méthode permet de planter une pancarte, cachée d'abord ; `name` : le lieu ; `does` : à quoi il sert, en une ligne.
function InkSign.new(parent: Instance, name: string, does: string)
	local anchor = Instance.new("Part")
	anchor.Name = "InkSign"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored, anchor.CanCollide, anchor.CanTouch, anchor.CanQuery, anchor.CastShadow =
		true, false, false, false, false
	local tag = PriceTag.new({ name = name, does = { does } })
	tag.gui.MaxDistance = FAR
	tag.gui.Enabled = false
	tag.gui.Parent = anchor
	anchor.Parent = parent
	return { anchor = anchor, tag = tag, at = nil :: Vector3? }
end

-- Cette méthode permet de trouver où la planter pour qu'elle reste dans l'écran et sous `top`, le bas de la barre du haut, en pixels : en `at`, ramenée d'un
-- côté, au-dessus du bord du bas ou un peu plus bas, ou nulle part (nil) s'il faudrait trop descendre. `eye`, `fov` : la caméra et son champ vertical
-- en degrés ; `screen`, `size` : l'écran et la pancarte, en pixels ; `left` : le bord droit des boutons de gauche.
function InkSign.under(
	at: Vector3,
	eye: CFrame,
	fov: number,
	screen: Vector2,
	top: number,
	size: Vector2,
	left: number?
): Vector3?
	local place = eye:PointToObjectSpace(at)
	if place.Z > -1 then
		return at
	end
	local perStud = screen.Y / (2 * -place.Z * math.tan(math.rad(fov) / 2))
	-- De côté, sans saut : son milieu sorti de l'écran, elle le suit dehors deux fois plus vite, puis n'est plus retenue
	local x = screen.X / 2 + place.X * perStud
	local low, high = (left or 0) + size.X / 2 + EDGE, screen.X - size.X / 2 - EDGE
	if low > high then
		low, high = (low + high) / 2, (low + high) / 2
	end
	local shown = math.max(x, math.min(low, low + 2 * x))
	shown = math.min(shown, math.max(high, high + 2 * (shown - screen.X)))
	at += eye.RightVector * ((shown - x) / perStud)
	-- En bas, de la même façon
	local y = screen.Y / 2 - eye:PointToObjectSpace(at).Y * perStud
	local floor = screen.Y - size.Y / 2 - EDGE
	at += eye.UpVector * ((y - math.min(y, math.max(floor, floor + 2 * (y - screen.Y)))) / perStud)
	place = eye:PointToObjectSpace(at)
	local edge = screen.Y / 2 - place.Y * perStud - size.Y / 2
	-- Un stud de moins au monde fait un peu moins d'un stud à l'écran : la caméra plonge
	local drawn = perStud * math.max(eye.UpVector.Y, 0.2)
	local down = (top - edge) / drawn
	if down <= 0 then
		return at
	end
	local spare = math.max(size.Y - TALL * perStud - MORE, 0) / 2 / drawn
	return if down <= DROP + spare then at - Vector3.new(0, down, 0) else nil
end

-- Cette méthode permet de décaler la pancarte d'un bâtiment de sa demi-largeur, vers la droite de la caméra : c'est son bord, et non son milieu, qui part de
-- `at`, quelle que soit la distance.
function InkSign.beyond(at: Vector3, eye: CFrame, fov: number, screen: Vector2, size: Vector2): Vector3
	local depth = math.max(-eye:PointToObjectSpace(at).Z, 0)
	return at + eye.RightVector * (size.X * depth * math.tan(math.rad(fov) / 2) / screen.Y)
end

-- Cette méthode permet de dire devant quoi passer : au château, devant la marche (`around` : sa boîte) et entre ses murs de côté ; ailleurs, devant le
-- bâtiment (`around` : { x, z, halfX }), dont la découpe regarde la caméra.
function InkSign.walls(around: any, eye: Vector3): { any }
	if around.maxZ then
		return {
			{ point = Vector3.new(0, 0, around.maxZ + GAP), normal = Vector3.zAxis, height = around.maxY },
			{ point = Vector3.new(around.minX + GAP, 0, 0), normal = Vector3.xAxis },
			{ point = Vector3.new(around.maxX - GAP, 0, 0), normal = -Vector3.xAxis },
		}
	end
	local middle = Vector3.new(around.x, 0, around.z)
	local way = Vector3.new(eye.X - around.x, 0, eye.Z - around.z)
	way = if way.Magnitude > 0.1 then way.Unit else Vector3.zAxis
	return { { point = middle + way * (math.max(around.halfX, CLEAR) + 1), normal = way } }
end

-- Cette méthode permet de rapprocher la pancarte de la caméra, le long du même regard, jusqu'à ce qu'aucun de ses coins ne soit derrière un des `walls`.
-- Elle ne passe jamais devant `body`, le joueur, quand elle le recouvrirait à l'écran.
function InkSign.front(
	at: Vector3,
	eye: CFrame,
	fov: number,
	screen: Vector2,
	size: Vector2,
	walls: { any },
	body: Vector3?
): Vector3
	local from, look = eye.Position, eye.LookVector
	local depth = (at - from):Dot(look)
	if depth <= 1 then
		return at
	end
	-- Par stud de profondeur : le regard vers son milieu, et la taille d'un pixel
	local ray = (at - from) / depth
	local pixel = 2 * math.tan(math.rad(fov) / 2) / screen.Y
	local best = depth
	for _, wall in walls do
		local room = (from - wall.point):Dot(wall.normal)
		if room <= 0 then
			continue
		end
		for _, side in { -1, 1 } do
			for _, rise in { -1, 1 } do
				local corner = ray
					+ eye.RightVector * (side * size.X / 2 * pixel)
					+ eye.UpVector * (rise * size.Y / 2 * pixel)
				local rate = -corner:Dot(wall.normal)
				local limit = if rate > 0 then room / rate else math.huge
				-- Au-dessus de la marche, rien ne le cache
				if
					limit < best
					and not (
						wall.height
						and from.Y + corner.Y * math.max(limit, 0) >= wall.height
						and from.Y + corner.Y * depth >= wall.height
					)
				then
					best = limit
				end
			end
		end
	end
	if body then
		local him = eye:PointToObjectSpace(body)
		local me = eye:PointToObjectSpace(at)
		if him.Z < -1 then
			local mine, his = 1 / (-me.Z * pixel), 1 / (-him.Z * pixel)
			local apart = Vector2.new(me.X * mine - him.X * his, me.Y * mine - him.Y * his)
			if
				math.abs(apart.X) < size.X / 2 + BODY_WIDE * his
				and math.abs(apart.Y) < size.Y / 2 + BODY_TALL * his
			then
				best = math.max(best, math.min(depth, -him.Z + 1))
			end
		end
	end
	return from + ray * math.max(best, 1)
end

-- Cette méthode permet de montrer la pancarte en `at` avec l'encre qui manque, ou de la cacher (`left` nil) ; `name`, `does` : quand elle passe à un autre
-- lieu ; `around` : ce devant quoi elle passe (InkSign.walls). Son ancre glisse vers `at`, et l'écran s'applique ensuite, à chaque image : elle ne nage pas
-- quand la caméra tourne.
function InkSign.set(
	sign,
	dt: number,
	at: Vector3,
	left: number?,
	name: string?,
	top: number,
	does: string?,
	around: any
)
	local tag = sign.tag
	local shown: Vector3? = nil
	if left then
		local camera = workspace.CurrentCamera
		local screen = camera.ViewportSize
		PriceTag.rename(tag, name or tag.name.Text, does or tag.does.Text)
		PriceTag.write(tag, Format.number(left), screen.Y)
		local size = Vector2.new(tag.gui.Size.X.Offset, tag.gui.Size.Y.Offset)
		-- Un bâtiment (`body`) : elle se tient à côté, sans le couvrir
		if around and around.body then
			at = InkSign.beyond(at, camera.CFrame, camera.FieldOfView, screen, size)
		end
		sign.at = if sign.at then sign.at:Lerp(at, 1 - math.exp(-dt * PACE)) else at
		shown = InkSign.under(sign.at, camera.CFrame, camera.FieldOfView, screen, top, size, beside)
		if shown and around then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local walls = InkSign.walls(around, camera.CFrame.Position)
			shown = InkSign.front(shown, camera.CFrame, camera.FieldOfView, screen, size, walls, root and root.Position)
		end
	else
		sign.at = nil
	end
	local isOn = shown ~= nil
	if tag.gui.Enabled ~= isOn then
		tag.gui.Enabled = isOn
	end
	if not shown then
		return
	end
	-- Dorée, comme en ville, quand ses pots suffisent à le finir
	tag.card.BackgroundColor3 = if (player:GetAttribute("Ink") or 0) >= left :: number
		then ModelKit.GOLD
		else ModelKit.PAPER
	if (sign.anchor.CFrame.Position - shown).Magnitude > 0.005 then
		sign.anchor.CFrame = CFrame.new(shown)
	end
end

return table.freeze(InkSign)
