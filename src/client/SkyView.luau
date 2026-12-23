-- Le ciel de chaque zone, chez son seul joueur : plein jour en ville, un peu de mer aux quais, la nuit à la fête, une fin d'après-midi sur la colline.
-- On passe de l'un à l'autre en douceur en changeant de zone ; entre deux zones (pont, rampes), le dernier reste.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local Zones = require(Shared:WaitForChild("Zones"))

-- Part du chemin faite par seconde (en exponentielle) ; écart sous lequel on y est
local PACE, CLOSE = 1.5, 0.002
-- `clock` : l'heure (la nuit : 23,9, pour avancer vers le soir et non reculer) ; `light` : ce qui éclaire tout ; `haze`, `density` : la brume, qui
-- pâlit le lointain sans le cacher
local SKIES = {
	downtown = {
		clock = 13.2,
		brightness = 0.85,
		light = Color3.fromRGB(226, 221, 214),
		haze = Color3.fromRGB(190, 220, 242),
		density = 0.24,
	},
	docks = {
		clock = 12,
		brightness = 0.85,
		light = Color3.fromRGB(218, 224, 230),
		haze = Color3.fromRGB(178, 214, 244),
		density = 0.26,
	},
	fair = {
		clock = 23.9,
		brightness = 0.5,
		light = Color3.fromRGB(142, 124, 196),
		haze = Color3.fromRGB(52, 38, 100),
		density = 0.3,
	},
	hill = {
		clock = 15.6,
		brightness = 0.9,
		light = Color3.fromRGB(230, 224, 202),
		haze = Color3.fromRGB(226, 226, 200),
		density = 0.24,
	},
}

local SkyView = {}
local goal = SKIES.downtown
local now = table.clone(goal)
local air: Atmosphere
local isMoving = true

-- Cette méthode permet de préparer la brume lorsque le client démarre.
function SkyView.start()
	air = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	air.Offset, air.Glare, air.Haze = 0, 0, 0
	air.Parent = Lighting
end

-- Cette méthode permet de donner au monde la lumière du moment.
local function apply()
	Lighting.ClockTime = now.clock
	Lighting.Brightness = now.brightness
	Lighting.Ambient = now.light
	Lighting.OutdoorAmbient = now.light
	air.Color, air.Decay = now.haze, now.haze
	air.Density = now.density
end

-- Cette méthode permet de glisser vers le ciel de la zone où est le joueur, si elle lui est ouverte ; `from` : sa position.
function SkyView.step(dt: number, from: Vector3?, open: { [string]: boolean })
	local id = if from then Layout.zoneAt(from.X, from.Z) else nil
	local sky = if id and open[id] and Zones.BY_ID[id] then (SKIES :: any)[id] else nil
	if sky and sky ~= goal then
		goal, isMoving = sky, true
	end
	if not isMoving then
		return
	end
	local part = 1 - math.exp(-dt * PACE)
	now.clock += (goal.clock - now.clock) * part
	now.brightness += (goal.brightness - now.brightness) * part
	now.density += (goal.density - now.density) * part
	now.light = now.light:Lerp(goal.light, part)
	now.haze = now.haze:Lerp(goal.haze, part)
	if math.abs(goal.clock - now.clock) < CLOSE then
		now, isMoving = table.clone(goal), false
	end
	apply()
end

return SkyView
