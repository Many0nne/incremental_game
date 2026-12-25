-- La pancarte de la cité du ciel : l'étiquette de la ville (client/PriceTag), plantée sur ce qu'on peint. Toujours face à la caméra, elle se lit aussi de
-- biais, et sur un petit téléphone ; elle reste dans l'écran, sous sa barre du haut.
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
-- côté ou un peu plus bas, ou nulle part (nil) s'il faudrait trop descendre. `eye`, `fov` : la caméra et son champ vertical en degrés ; `screen`, `size` :
-- l'écran et la pancarte, en pixels.
function InkSign.under(at: Vector3, eye: CFrame, fov: number, screen: Vector2, top: number, size: Vector2): Vector3?
	local place = eye:PointToObjectSpace(at)
	if place.Z > -1 then
		return at
	end
	local perStud = screen.Y / (2 * -place.Z * math.tan(math.rad(fov) / 2))
	-- De côté, seulement si son milieu est à l'écran : sinon on ne regarde pas vers elle
	local x = screen.X / 2 + place.X * perStud
	if x > 0 and x < screen.X then
		local half = math.min(size.X / 2 + EDGE, screen.X / 2)
		at += eye.RightVector * ((math.clamp(x, half, screen.X - half) - x) / perStud)
		place = eye:PointToObjectSpace(at)
	end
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

-- Cette méthode permet de montrer la pancarte en `at` avec l'encre qui manque, ou de la cacher (`left` nil) ; `name`, `does` : quand elle passe à un autre
-- lieu. Elle glisse vers sa place au lieu d'y sauter, et ne passe jamais sur la barre du haut (`top`).
function InkSign.set(sign, dt: number, at: Vector3, left: number?, name: string?, top: number, does: string?)
	local tag = sign.tag
	if left then
		local camera = workspace.CurrentCamera
		local screen = camera.ViewportSize
		PriceTag.rename(tag, name or tag.name.Text, does or tag.does.Text)
		PriceTag.write(tag, Format.number(left), screen.Y)
		local size = Vector2.new(tag.gui.Size.X.Offset, tag.gui.Size.Y.Offset)
		local place = InkSign.under(at, camera.CFrame, camera.FieldOfView, screen, top, size)
		if place then
			at = place
		else
			left = nil
		end
	end
	local isOn = left ~= nil
	if tag.gui.Enabled ~= isOn then
		tag.gui.Enabled = isOn
		sign.at = nil
	end
	if not left then
		return
	end
	-- Dorée, comme en ville, quand ses pots suffisent à le finir
	tag.card.BackgroundColor3 = if (player:GetAttribute("Ink") or 0) >= left then ModelKit.GOLD else ModelKit.PAPER
	local place = if sign.at then sign.at:Lerp(at, 1 - math.exp(-dt * PACE)) else at
	if not sign.at or (place - sign.at).Magnitude > 0.005 then
		sign.at = place
		sign.anchor.CFrame = CFrame.new(place)
	end
end

return table.freeze(InkSign)
