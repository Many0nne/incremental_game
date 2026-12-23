-- Ce que Sket est seul à faire : rouler sur sa rampe, pour toujours, et s'envoler en vrille. CharacterView fait le reste.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))

-- Aller et retour dans la cuvette, et tous les combien il s'envole du bord en vrille
local RIDE_SECONDS, TRICK_EVERY = 3.4, 3

local ramp = Layout.SCENERY[Layout.SCENERY_INDEX.ramp1]

local SketRide = {
	-- Sa bulle se place autour de toute la rampe au lieu de rouler avec lui
	spot = ramp,
	size = Vector3.new(25, 13.5, 6),
}

-- Cette méthode permet de placer Sket dans la cuvette : renvoie ses pieds et la pente qu'il suit. Tous les trois passages,
-- il s'envole du bord et fait un tour complet.
function SketRide.at(clock: number): (Vector3, number)
	local turn = clock / RIDE_SECONDS
	local swing = math.sin(turn * math.pi * 2)
	local angle = math.rad(72) * swing
	-- Même courbe que la rampe (SceneryModel)
	local x = 7.6 * math.sin(angle)
	local y = 0.9 + 8.3 * (1 - math.cos(angle)) / (1 - math.cos(math.rad(80)))
	local lean = angle * 0.8
	-- Le sommet d'un côté : `turn` vaut un quart de tour
	local peak = math.abs((turn + 0.25) % 1 - 0.5) / 0.13
	if math.floor(turn + 0.25) % TRICK_EVERY == 0 and peak < 1 then
		local air = (1 - peak * peak)
		y += 5.5 * air
		local through = ((turn + 0.25) % 1 - 0.5) / 0.26 + 0.5
		lean += math.pi * 2 * through * through * (3 - 2 * through)
	end
	return Vector3.new(ramp.x + x * ramp.scale, Layout.GROUND_Y + y * ramp.scale, ramp.z + 1.5), lean
end

return table.freeze(SketRide)
