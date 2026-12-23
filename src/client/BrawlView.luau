-- La bagarre des autres joueurs : chacun a ses monstres, que nous ne voyons pas. Leur troupe taperait dans le vide ; un petit nuage de dessin
-- animé la cache à moitié, sans dire contre qui elle se bat.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))

local TroopView = require(script.Parent:WaitForChild("TroopView"))

local BrawlView = {}

-- Au plus tant de nuages, et pas plus loin que cela de la caméra : une bagarre lointaine ne regarde personne
local MOST, FAR = 4, 110
-- Ses bouffées : { angle, écart au milieu, hauteur, diamètre }
local PUFFS = {
	{ 0, 1.5, 1.5, 2.9 },
	{ 1.3, 1.6, 1.7, 2.5 },
	{ 2.5, 1.5, 1.4, 2.8 },
	{ 3.8, 1.6, 1.8, 2.6 },
	{ 5.1, 1.5, 1.5, 2.7 },
	{ 0.6, 0.4, 2.9, 2.8 },
}
local DUST = Color3.fromRGB(240, 240, 248)
-- Temps pour gonfler, puis se dissiper
local FADE = 0.25

local folder = Instance.new("Folder")
folder.Name = "Brawls"
folder.Parent = workspace

local clock = 0
-- [joueur:monstre] = nuage à l'écran ; nuages rangés
local clouds: { [string]: any } = {}
local pool: { any } = {}

-- Cette méthode permet de construire un nuage : des bouffées cernées d'encre, dont les bords se fondent.
local function build()
	local kit = ModelKit.new("Brawl")
	for index, puff in PUFFS do
		kit:add({
			shape = "ball",
			size = Vector3.one * puff[4],
			color = DUST,
			outline = 0.2,
			group = tostring(index),
		})
	end
	return kit
end

-- Cette méthode permet de poser un nuage : il tourne et bouillonne autour de la mêlée.
local function place(cloud)
	local ground = Layout.groundAt(cloud.x, cloud.z)
	for _, piece in cloud.kit.pieces do
		local index = tonumber(piece.group) :: number
		local puff = PUFFS[index]
		local angle = puff[1] + clock * 1.6
		local beat = 1 + 0.16 * math.sin(clock * 9 + index * 2.1)
		local reach = puff[2] * cloud.open
		piece.part.CFrame = CFrame.new(
			cloud.x + math.cos(angle) * reach,
			ground + puff[3] * cloud.open + 0.2 * math.sin(clock * 7 + index),
			cloud.z + math.sin(angle) * reach
		)
		ModelKit.resize(piece, piece.size * math.max(beat * cloud.open, 0.02))
	end
end

-- Cette méthode permet de suivre les bagarres des autres à chaque image.
function BrawlView.step(dt: number)
	clock += dt
	local seen, count = {}, 0
	for _ in clouds do
		count += 1
	end
	local eye = workspace.CurrentCamera.CFrame.Position
	for key, brawl in TroopView.brawls() do
		local isNear = (brawl.x - eye.X) ^ 2 + (brawl.z - eye.Z) ^ 2 < FAR * FAR
		if isNear and (clouds[key] or count < MOST) then
			local cloud = clouds[key]
			if not cloud then
				cloud = { kit = table.remove(pool) or build(), open = 0, x = brawl.x, z = brawl.z }
				cloud.kit.model.Parent = folder
				clouds[key] = cloud
				count += 1
			end
			seen[key] = true
			local rate = 1 - math.exp(-dt * 6)
			cloud.x += (brawl.x - cloud.x) * rate
			cloud.z += (brawl.z - cloud.z) * rate
		end
	end
	for key, cloud in clouds do
		cloud.open = math.clamp(cloud.open + (if seen[key] then dt else -dt) / FADE, 0, 1)
		if cloud.open <= 0 and not seen[key] then
			cloud.kit.model.Parent = nil
			table.insert(pool, cloud.kit)
			clouds[key] = nil
		else
			place(cloud)
		end
	end
end

return BrawlView
