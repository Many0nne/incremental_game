-- Le ciel de chaque zone, chez son seul joueur : plein jour en ville, un peu de mer aux quais, la nuit à la fête, une fin d'après-midi sur la colline.
-- On passe de l'un à l'autre en douceur en changeant de zone ; entre deux zones (pont, rampes), le dernier reste.
-- La nuit de la fête est peinte : l'heure reste celle du jour. La vraie nuit de Roblox noircit le ciel, et la page avec.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Layout = require(Shared:WaitForChild("Layout"))
local Zones = require(Shared:WaitForChild("Zones"))

-- La brume ne commence qu'à tant de studs : de près, les couleurs restent franches
local CLEAR = 130
-- Part du chemin faite par seconde (en exponentielle) ; écart sous lequel on y est
local PACE, CLOSE = 1.5, 0.002
-- Le changement de ciel se fait derrière un voile de brume : secondes pour monter, puis autant pour descendre ; sa force
local VEIL_SECONDS, VEIL_HAZE, VEIL_DENSITY = 0.6, 10, 0.42
local FACES = { "SkyboxBk", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp", "SkyboxDn" }
-- `clock` : l'heure ; `light` : ce qui éclaire tout ; `haze`, `density` : la brume, qui pâlit le lointain sans le cacher ; `isNight` : ciel étoilé ;
-- `exposure` : ce qu'on ajoute à l'exposition, 0 sinon
local SKIES = {
	downtown = {
		clock = 13.2,
		brightness = 0.85,
		light = Color3.fromRGB(240, 236, 230),
		haze = Color3.fromRGB(214, 234, 247),
		density = 0.26,
		isNight = false,
	},
	docks = {
		clock = 12,
		brightness = 0.85,
		light = Color3.fromRGB(218, 224, 230),
		haze = Color3.fromRGB(178, 214, 244),
		density = 0.26,
		isNight = false,
	},
	fair = {
		clock = 13,
		brightness = 0.6,
		light = Color3.fromRGB(222, 217, 236),
		haze = Color3.fromRGB(74, 58, 156),
		density = 0.16,
		isNight = true,
	},
	hill = {
		clock = 15.6,
		brightness = 0.9,
		light = Color3.fromRGB(230, 224, 202),
		haze = Color3.fromRGB(226, 226, 200),
		density = 0.24,
		isNight = false,
	},
	-- Au-dessus des nuages : le blanc est blanc, et les couleurs du château franches
	sky = {
		clock = 13.2,
		brightness = 1.5,
		exposure = 0.25,
		light = Color3.fromRGB(255, 253, 250),
		haze = Color3.fromRGB(206, 232, 252),
		density = 0.18,
		isNight = false,
	},
	-- Clair, le bleu au loin seulement : au fond aussi, la page reste ce qu'on voit d'abord
	deep = {
		clock = 13,
		brightness = 0.85,
		light = Color3.fromRGB(214, 224, 236),
		haze = Color3.fromRGB(70, 104, 190),
		density = 0.2,
		isNight = false,
	},
}

local SkyView = {}
local goal: any = SKIES.downtown
local now: any = table.clone(goal)
local air: Atmosphere
local sky: any
local isMoving = true
-- Les six images de chaque ciel ; celui qu'on voit ; le voile, de 0 à 1
local day: { [string]: string }, night: { [string]: string } = {}, {}
local isNight, veil = false, 0

-- Cette méthode permet de lister les six images d'un ciel peint (assets/art, groupe « ciel ») ; nil tant qu'elles ne sont pas envoyées.
local function facesOf(name: string): { [string]: string }?
	local side, up, down = Art.id(`ciel/{name}_cote`), Art.id(`ciel/{name}_haut`), Art.id(`ciel/{name}_bas`)
	if side == "" or up == "" or down == "" then
		return nil
	end
	return { SkyboxBk = side, SkyboxFt = side, SkyboxLf = side, SkyboxRt = side, SkyboxUp = up, SkyboxDn = down }
end

-- Cette méthode permet d'habiller le ciel de ses images, de jour ou de nuit.
local function dress()
	local faces: { [string]: string } = if isNight then night else day
	for name, image in faces do
		sky[name] = image
	end
end

-- Cette méthode permet de préparer la brume et le ciel lorsque le client démarre.
function SkyView.start()
	air = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	air.Offset, air.Glare, air.Haze = 0, 0, 0
	-- (`any` : plus récent que nos définitions de types)
	local own = air :: any
	own.StartDistance = CLEAR
	air.Parent = Lighting
	-- Halo, flou et rayons d'une place neuve délavent les aplats
	for _, item in Lighting:GetChildren() do
		if item:IsA("PostEffect") then
			item.Enabled = false
		end
	end
	sky = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
	for _, name in FACES do
		day[name] = sky[name]
	end
	day = facesOf("jour") or day
	night = facesOf("nuit") or day
	-- Soleil, lune et étoiles de Roblox : les nôtres sont dessinés
	sky.CelestialBodiesShown = false
	sky.StarCount = 0
	dress()
	sky.Parent = Lighting
end

-- Cette méthode permet de donner au monde la lumière du moment.
local function apply()
	local cover = veil * veil * (3 - 2 * veil)
	Lighting.ClockTime = now.clock
	Lighting.Brightness = now.brightness
	Lighting.ExposureCompensation = now.exposure or 0
	Lighting.Ambient = now.light
	Lighting.OutdoorAmbient = now.light
	air.Color, air.Decay = now.haze, now.haze
	air.Density = now.density + (VEIL_DENSITY - now.density) * cover
	air.Haze = VEIL_HAZE * cover
end

-- Cette méthode permet de lever le voile, de changer de ciel derrière, puis de le laisser retomber.
local function stepVeil(dt: number)
	if goal.isNight ~= isNight then
		veil = math.min(veil + dt / VEIL_SECONDS, 1)
		if veil == 1 then
			isNight = goal.isNight
			dress()
		end
	else
		veil = math.max(veil - dt / VEIL_SECONDS, 0)
	end
end

-- Cette méthode permet de savoir si la lumière du moment est celle qu'on vise. L'heure seule ne suffit pas : la ville et la cité ont la même.
local function hasArrived(): boolean
	for _, name in { "clock", "brightness", "exposure", "density" } do
		if math.abs((goal[name] or 0) - (now[name] or 0)) >= CLOSE then
			return false
		end
	end
	for _, name in { "light", "haze" } do
		local a, b = goal[name], now[name]
		if math.max(math.abs(a.R - b.R), math.abs(a.G - b.G), math.abs(a.B - b.B)) >= CLOSE then
			return false
		end
	end
	return veil == 0 and goal.isNight == isNight
end

-- Cette méthode permet de glisser vers le ciel de la zone où est le joueur, si elle lui est ouverte ; `from` : sa position.
function SkyView.step(dt: number, from: Vector3?, open: { [string]: boolean })
	local id = if from then Layout.zoneAt(from.X, from.Z) else nil
	local own = if id and open[id] and Zones.BY_ID[id] then (SKIES :: any)[id] else nil
	if own and own ~= goal then
		goal, isMoving = own, true
	end
	if not isMoving then
		return
	end
	local part = 1 - math.exp(-dt * PACE)
	now.clock += (goal.clock - now.clock) * part
	now.brightness += (goal.brightness - now.brightness) * part
	now.exposure = (now.exposure or 0) + ((goal.exposure or 0) - (now.exposure or 0)) * part
	now.density += (goal.density - now.density) * part
	now.light = now.light:Lerp(goal.light, part)
	now.haze = now.haze:Lerp(goal.haze, part)
	stepVeil(dt)
	if hasArrived() then
		now, isMoving = table.clone(goal), false
	end
	apply()
end

-- Cette méthode permet de résumer le ciel du moment, pour les tests.
function SkyView.state(): { isNight: boolean, veil: number }
	return { isNight = isNight, veil = veil }
end

return SkyView
