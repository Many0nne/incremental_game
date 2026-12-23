-- Dessins touchés par un coup de pinceau : règles pures, sans service Roblox.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))

local Brush = {}

-- Cette méthode permet de situer la pointe du pinceau lorsque le joueur est en (x, z) et regarde vers (dirX, dirZ).
function Brush.tip(x: number, z: number, dirX: number, dirZ: number): (number, number)
	return x + dirX * Balance.stroke.offset, z + dirZ * Balance.stroke.offset
end

-- Cette méthode permet de lister les dessins touchés par un coup, direction normalisée. Seuls les dessins à peindre
-- comptent : un coup ne se perd pas sur un dessin fini.
function Brush.targets(page, tier: number, x: number, z: number, dirX: number, dirZ: number): { number }
	local brush = Balance.brushes[tier]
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
		for _, near in page:near(tipX, tipZ, brush.width) do
			-- Une bande touche un dessin dès qu'elle mord sur un de ses disques
			for _, disk in page.disks(page.items[near.index]) do
				local forward = (disk.x - tipX) * dirX + (disk.z - tipZ) * dirZ
				local side = (disk.x - tipX) * -dirZ + (disk.z - tipZ) * dirX
				local gapForward = math.max(math.abs(forward) - brush.depth / 2, 0)
				local gapSide = math.max(math.abs(side) - brush.width / 2, 0)
				if gapForward ^ 2 + gapSide ^ 2 <= disk.radius ^ 2 then
					table.insert(targets, near.index)
					break
				end
			end
		end
	end
	return targets
end

return table.freeze(Brush)
