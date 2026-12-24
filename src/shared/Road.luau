-- La route peinte dans le vide du ciel : des pastilles d'encre qui se recouvrent, posées devant qui tient son pinceau. Chacune porte un moment, craque,
-- puis tombe. Calcul pur, le même chez le joueur, qui la voit tout de suite, et sur le serveur, qui décide de l'encre et de ce qui est solide.
-- Réglages : Balance.road.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))

export type Blob = { key: string, x: number, z: number, bornAt: number }

-- Côté des cases où l'on range les pastilles : on ne regarde que celles d'à côté
local CELL = 8
-- Finesse avec laquelle on cherche, devant soi, le premier endroit à peindre
local PROBE = 0.5
-- À l'arrêt, on repeint sous soi quand il reste tant de secondes : on ne passe jamais au travers
local HOLD = 0.5

local Road = {}
Road.__index = Road

-- Les réglages du moment : ceux du jeu, ou un essai (Balance.road.trials)
local set: any = table.clone(Balance.road :: any)
Road.trial = ""

-- Cette méthode permet de connaître les réglages du moment.
function Road.settings()
	return set
end

-- Cette méthode permet de comparer des réglages en jeu : `name`, un de Balance.road.trials ; vide ou inconnu : ceux du jeu.
function Road.try(name: string?)
	local wanted = if name and (Balance.road.trials :: any)[name] then name else ""
	if wanted == Road.trial then
		return
	end
	Road.trial = wanted
	set = table.clone(Balance.road :: any)
	for field, value in (Balance.road.trials :: any)[wanted] or {} do
		set[field] = value
	end
end

-- Cette méthode permet de connaître le prix d'une pastille, en encre.
function Road.cost(): number
	return math.round(set.ink * set.gap)
end

-- Cette méthode permet de commencer une route vide.
function Road.new()
	return setmetatable({ blobs = {} :: { [string]: Blob }, cells = {}, count = 0 }, Road)
end

-- Cette méthode permet de nommer la case d'un point.
local function cellOf(x: number, z: number): number
	return math.floor(x / CELL) * 100000 + math.floor(z / CELL)
end

-- Cette méthode permet de poser une pastille ; elle remplace celle du même nom.
function Road:add(key: string, x: number, z: number, bornAt: number): Blob
	self:remove(key)
	local blob = { key = key, x = x, z = z, bornAt = bornAt }
	local id = cellOf(x, z)
	self.cells[id] = self.cells[id] or {}
	self.cells[id][key] = blob
	self.blobs[key] = blob
	self.count += 1
	return blob
end

-- Cette méthode permet d'enlever une pastille tombée, ou refusée ; sans effet si elle n'est plus là.
function Road:remove(key: string)
	local blob = self.blobs[key]
	if not blob then
		return
	end
	local id = cellOf(blob.x, blob.z)
	self.cells[id][key] = nil
	if next(self.cells[id]) == nil then
		self.cells[id] = nil
	end
	self.blobs[key] = nil
	self.count -= 1
end

-- Cette méthode permet de savoir s'il y a, à moins de `reach` studs, une pastille à qui il reste plus de `left` secondes.
function Road:near(x: number, z: number, now: number, reach: number, left: number): boolean
	local around = math.ceil(reach / CELL)
	local column, row = math.floor(x / CELL), math.floor(z / CELL)
	for i = column - around, column + around do
		for j = row - around, row + around do
			for _, blob in self.cells[i * 100000 + j] or {} do
				local isClose = (blob.x - x) ^ 2 + (blob.z - z) ^ 2 <= reach * reach
				if isClose and blob.bornAt + set.dries - now > left then
					return true
				end
			end
		end
	end
	return false
end

-- Cette méthode permet de savoir si la route porte un point ; `slack` : studs de tolérance, `late` : secondes de tolérance.
function Road:holds(x: number, z: number, now: number, slack: number?, late: number?): boolean
	return self:near(x, z, now, set.width / 2 + (slack or 0), -(late or 0))
end

-- Cette méthode permet de savoir si une pastille posée là toucherait ce qui tient déjà, sol ou route : jamais d'île flottante. `late` : tolérance, en
-- secondes, sur la route qui vient de tomber.
function Road:ties(x: number, z: number, now: number, hasFloor: (number, number) -> boolean, late: number?): boolean
	local touch = set.width / 2 + set.gap
	if self:near(x, z, now, touch, -(late or 0)) then
		return true
	end
	for side = 0, 7 do
		local turn = side * math.pi / 4
		if hasFloor(x + math.cos(turn) * touch * 0.7, z + math.sin(turn) * touch * 0.7) then
			return true
		end
	end
	return false
end

-- Cette méthode permet de lister ce qu'il reste à peindre devant un joueur en (x, z) tourné vers (dirX, dirZ), direction normalisée : de ses pieds
-- jusqu'au bout de sa portée, `most` pastilles au plus. `hasFloor` : là où il y a un vrai sol, rien. En marche (`isMoving`), il repasse sur ce qui va
-- bientôt craquer ; à l'arrêt, il ne dépense rien pour ce qui tient encore.
function Road:plan(
	x: number,
	z: number,
	dirX: number,
	dirZ: number,
	now: number,
	isMoving: boolean,
	most: number,
	hasFloor: (number, number) -> boolean
): { { x: number, z: number } }
	local list = {}
	local left = if isMoving then set.dries * set.again else HOLD
	for ahead = 0, set.reach, PROBE do
		if #list >= most then
			break
		end
		local px, pz = x + dirX * ahead, z + dirZ * ahead
		if not hasFloor(px, pz) and not self:near(px, pz, now, set.gap - 1e-3, left) then
			local last = list[#list]
			local isFree = if last
				then (last.x - px) ^ 2 + (last.z - pz) ^ 2 >= (set.gap - 1e-3) ^ 2
				else self:ties(px, pz, now, hasFloor)
			if isFree then
				table.insert(list, { x = px, z = pz })
			end
		end
	end
	return list
end

-- Cette méthode permet de retirer les pastilles tombées depuis plus de `late` secondes ; renvoie leurs noms.
function Road:sweep(now: number, late: number?): { string }
	local fallen = {}
	for key, blob in self.blobs do
		if now >= blob.bornAt + set.dries + (late or 0) then
			table.insert(fallen, key)
		end
	end
	for _, key in fallen do
		self:remove(key)
	end
	return fallen
end

return Road
