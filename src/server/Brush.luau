-- Dessins touchés par un coup de pinceau : règles pures, sans service Roblox.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))

local Brush = {}

-- Cette méthode permet de connaître le pinceau que tient un joueur ; `isWide` : Méduz vient de le rendre géant (Balance.moves.meduz).
function Brush.held(tier: number, isWide: boolean?): any
	local brush = Balance.brushes[tier]
	if not isWide then
		return brush
	end
	local set = Balance.moves.meduz
	local giant: any = table.clone(brush :: any)
	giant.work = brush.work * set.layers
	if brush.shape == "nearest" then
		giant.count, giant.reach = math.ceil(giant.count * set.wide), giant.reach * set.wide
	else
		giant.width *= set.wide
	end
	return giant
end

-- Cette méthode permet de situer la pointe du pinceau lorsque le joueur est en (x, z) et regarde vers (dirX, dirZ).
function Brush.tip(x: number, z: number, dirX: number, dirZ: number): (number, number)
	return x + dirX * Balance.stroke.offset, z + dirZ * Balance.stroke.offset
end

-- Cette méthode permet de savoir si une bande posée devant la pointe mord sur un disque { x, z, radius }.
local function isInBand(brush, tipX: number, tipZ: number, dirX: number, dirZ: number, disk): boolean
	local forward = (disk.x - tipX) * dirX + (disk.z - tipZ) * dirZ
	local side = (disk.x - tipX) * -dirZ + (disk.z - tipZ) * dirX
	local gapForward = math.max(math.abs(forward) - brush.depth / 2, 0)
	local gapSide = math.max(math.abs(side) - brush.width / 2, 0)
	return gapForward ^ 2 + gapSide ^ 2 <= disk.radius ^ 2
end

-- Cette méthode permet de savoir si un coup touche un monstre : debout sur la page, il ne prend la place d'aucun dessin. `isWide` : voir Brush.held.
function Brush.touches(
	tier: number,
	x: number,
	z: number,
	dirX: number,
	dirZ: number,
	monster,
	isWide: boolean?
): boolean
	local brush = Brush.held(tier, isWide)
	local tipX, tipZ = Brush.tip(x, z, dirX, dirZ)
	if brush.shape == "nearest" then
		return (monster.x - tipX) ^ 2 + (monster.z - tipZ) ^ 2 <= (monster.radius + brush.reach) ^ 2
	end
	return isInBand(brush, tipX, tipZ, dirX, dirZ, monster)
end

-- Cette méthode permet de lister les dessins touchés par un coup, direction normalisée. Seuls les dessins à peindre
-- comptent : un coup ne se perd pas sur un dessin fini. `isWide` : voir Brush.held.
function Brush.targets(
	page,
	tier: number,
	x: number,
	z: number,
	dirX: number,
	dirZ: number,
	isWide: boolean?
): { number }
	local brush = Brush.held(tier, isWide)
	local tipX, tipZ = Brush.tip(x, z, dirX, dirZ)
	local targets = {}
	if brush.shape == "nearest" then
		for _, near in page:near(tipX, tipZ, brush.reach) do
			table.insert(targets, near.index)
			if #targets == brush.count then
				break
			end
		end
	else
		-- La bande de l'Airbrush est plus longue que large : son bout compte aussi
		for _, near in page:near(tipX, tipZ, math.max(brush.width, brush.depth)) do
			-- Une bande touche un dessin dès qu'elle mord sur un de ses disques
			for _, disk in page.disks(page.items[near.index]) do
				if isInBand(brush, tipX, tipZ, dirX, dirZ, disk) then
					table.insert(targets, near.index)
					break
				end
			end
		end
	end
	return targets
end

return table.freeze(Brush)
