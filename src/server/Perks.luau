-- Ce que rendent les grands décors une fois coloriés : le mur d'enceintes presse la troupe, le camion offre une part de pizza par
-- page tournée, le château d'eau arrose chaque nouvelle page. Le panier est un élan (shared/Boost). Règles pures, sans service
-- Roblox ; réglages dans Balance.perks.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Fields = require(Shared:WaitForChild("Fields"))
local Layout = require(Shared:WaitForChild("Layout"))

local settings = Balance.perks
local SPEAKERS = Layout.SCENERY[Layout.SCENERY_INDEX.speakers]
local TRUCK = Layout.SCENERY[Layout.SCENERY_INDEX.truck]
local TOWER = Layout.SCENERY[Layout.SCENERY_INDEX.tower]
-- L'averse tombe assez loin du bord pour que toutes ses gouttes trouvent la page
local SHOWER_MARGIN = 12

local Perks = {}

-- Cette méthode permet de savoir si un joueur a fini de colorier un élément du décor.
function Perks.has(player, id: string): boolean
	return player.scenery[Layout.SCENERY_INDEX[id]].fill >= 1
end

-- Cette méthode permet de savoir si deux points sont à moins de `radius` studs.
local function isNear(spot, x: number, z: number, radius: number): boolean
	return (x - spot.x) ^ 2 + (z - spot.z) ^ 2 <= radius * radius
end

-- Cette méthode permet de savoir si le mur d'enceintes d'un joueur, une fois colorié, porte jusqu'en (x, z).
function Perks.isLoud(player, x: number, z: number): boolean
	return isNear(SPEAKERS, x, z, settings.speakers.radius) and Perks.has(player, "speakers")
end

-- Cette méthode permet de connaître la cadence d'un gribouillis qui peint en (x, z) : plus vive à portée du mur d'enceintes.
function Perks.paintPace(player, x: number, z: number): number
	return if Perks.isLoud(player, x, z) then settings.speakers.pace else 1
end

-- Cette méthode permet de poser une part de plus sur le comptoir, tant qu'il y a de la place.
local function serve(player)
	player.slices = math.min(player.slices + 1, settings.truck.most)
end

-- Cette méthode permet d'arroser la page du joueur dans `delay` secondes, près de lui ; s'il est ailleurs, au bord le plus proche.
local function shower(sim, player, delay: number)
	local field = player.page.field
	local halfX, halfZ = math.max(field.halfX - SHOWER_MARGIN, 0), math.max(field.halfZ - SHOWER_MARGIN, 0)
	local x = math.clamp(player.x, field.x - halfX, field.x + halfX)
	local z = math.clamp(player.z, field.z - halfZ, field.z + halfZ)
	player.stats.effects.shower += 1
	sim:addRain(player, x, z, delay, "tower")
end

-- Cette méthode permet de trouver la page la plus proche du château d'eau.
local function pageByTower(sim): any
	local best, least = nil, math.huge
	for _, field in sim.fields do
		local gap = Fields.distance(field, TOWER.x, TOWER.z)
		if gap < least then
			best, least = field, gap
		end
	end
	return best
end

-- Cette méthode permet de montrer tout de suite à quoi sert un décor lorsqu'il vient d'être fini : le camion sert une part, le château d'eau
-- arrose la page à ses pieds, qui devient celle du joueur s'il venait d'ailleurs.
function Perks.onFinish(sim, player, id: string)
	if id == "truck" then
		serve(player)
		player.sliceAt = sim.now + settings.truck.first
	elseif id == "tower" then
		sim:enterField(player, pageByTower(sim))
		shower(sim, player, settings.tower.first)
	end
end

-- Cette méthode permet de servir une part de pizza lorsqu'une page se tourne.
function Perks.onTurn(player)
	if Perks.has(player, "truck") then
		serve(player)
	end
end

-- Cette méthode permet de promettre une averse à la nouvelle page lorsqu'elle arrive, si le château d'eau est colorié ; `stepShower` la donne.
function Perks.onPage(player)
	player.showerOn = if Perks.has(player, "tower") then player.page else nil
end

-- Cette méthode permet de lâcher l'averse promise dès que le joueur peint : tout de suite s'il vient de finir la page d'avant ; sinon, elle
-- l'attend. Une page tournée par la troupe seule ne se peint donc pas toute seule.
local function stepShower(sim, player)
	if player.showerOn ~= player.page then
		return
	end
	-- Elle met un moment à tomber : elle ne doit pas finir plus tard que celle d'une bombe
	if sim.now - player.lastPaintAt <= Balance.page.handSeconds - settings.tower.delay then
		player.showerOn = nil
		shower(sim, player, settings.tower.delay)
	end
end

-- Cette méthode permet de donner ce qui attend le joueur : l'averse, et à la troupe les parts qui attendent lorsque le joueur passe au camion. Troupe déjà au plus vite, ou au
-- calme après une fête : elles restent au comptoir.
function Perks.step(sim, player)
	stepShower(sim, player)
	local count = player.slices
	local isReady = count > 0 and sim.now >= (player.sliceAt or 0)
	local isWaiting = isReady and player.beatStacks < Balance.beat.maxStacks and Perks.has(player, "truck")
	if isWaiting and isNear(TRUCK, player.x, player.z, settings.truck.radius) then
		if sim:addBeat(player, player.x, player.z, count, "truck") then
			player.slices = 0
			player.stats.effects.pizza += count
		end
	end
end

return table.freeze(Perks)
