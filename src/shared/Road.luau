-- La route peinte dans le vide du ciel : des pastilles d'encre qui se recouvrent, posées devant qui tient son pinceau. Chacune porte un moment, craque,
-- puis tombe ; plus vite sous l'orage. Quand les pots se vident, elle se rétrécit. Calcul pur, le même chez le joueur, qui la voit tout de suite, et sur le
-- serveur, qui décide de l'encre et de ce qui est solide. Réglages : Balance.road.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))

local set = Balance.road

-- `fallsAt` : l'instant où elle tombe, que l'orage avance ; `radius` : jusqu'où elle porte
export type Blob = { key: string, x: number, z: number, radius: number, fallsAt: number }

-- Côté des cases où l'on range les pastilles : on ne regarde que celles d'à côté
local CELL = 8
-- Finesse avec laquelle on cherche, devant soi, le premier endroit à peindre
local PROBE = 0.5
-- À l'arrêt, on repeint sous soi quand il reste tant de secondes : on ne passe jamais au travers
local HOLD = 0.5

local Road = {}
Road.__index = Road

-- Cette méthode permet de connaître le prix d'une pastille, en encre entière, selon le palier des pots : une part de leur contenance, sans les feuilles de
-- Buvard. De plus grands pots ne rendent donc jamais la route gratuite. Client et serveur la calculent ici, et nulle part ailleurs.
function Road.costFor(potTier: number): number
	return math.max(math.round(Balance.pots[potTier].capacity * set.share * set.gap), 1)
end

-- Cette méthode permet de connaître la largeur de la route selon ce qui reste dans les pots : entière, puis de plus en plus étroite sous `low`. Cela se
-- voit là où l'on regarde, bien avant la panne.
function Road.widthFor(ink: number, capacity: number): number
	local share = math.clamp(ink / math.max(capacity * set.low, 1), 0, 1)
	return set.narrow + (set.width - set.narrow) * share
end

-- Cette méthode permet de commencer une route vide.
function Road.new()
	return setmetatable({ blobs = {} :: { [string]: Blob }, cells = {}, count = 0 }, Road)
end

-- Cette méthode permet de nommer la case d'un point.
local function cellOf(x: number, z: number): number
	return math.floor(x / CELL) * 100000 + math.floor(z / CELL)
end

-- Cette méthode permet de poser à l'instant `now` une pastille large de `wide` (la largeur entière sinon) ; elle remplace celle du même nom.
function Road:add(key: string, x: number, z: number, now: number, wide: number?): Blob
	self:remove(key)
	local blob = { key = key, x = x, z = z, radius = (wide or set.width) / 2, fallsAt = now + set.dries }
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

-- Cette méthode permet de savoir s'il y a, à moins de `reach` studs, une pastille à qui il reste plus de `left` secondes ; `isEdge` : la distance se
-- compte depuis son bord, et non depuis son milieu.
function Road:near(x: number, z: number, now: number, reach: number, left: number, isEdge: boolean?): boolean
	local around = math.ceil((reach + if isEdge then set.width / 2 else 0) / CELL)
	local column, row = math.floor(x / CELL), math.floor(z / CELL)
	for i = column - around, column + around do
		for j = row - around, row + around do
			for _, blob in self.cells[i * 100000 + j] or {} do
				local most = reach + if isEdge then blob.radius else 0
				if (blob.x - x) ^ 2 + (blob.z - z) ^ 2 <= most * most and blob.fallsAt - now > left then
					return true
				end
			end
		end
	end
	return false
end

-- Cette méthode permet de savoir si la route porte un point ; `slack` : studs de tolérance, `late` : secondes de tolérance.
function Road:holds(x: number, z: number, now: number, slack: number?, late: number?): boolean
	return self:near(x, z, now, slack or 0, -(late or 0), true)
end

-- Cette méthode permet de savoir si une pastille posée là toucherait ce qui tient déjà, sol ou route : jamais d'île flottante. `late` : tolérance, en
-- secondes, sur la route qui vient de tomber.
function Road:ties(x: number, z: number, now: number, hasFloor: (number, number) -> boolean, late: number?): boolean
	if self:near(x, z, now, set.gap, -(late or 0), true) then
		return true
	end
	local touch = (set.width / 2 + set.gap) * 0.7
	for side = 0, 7 do
		local turn = side * math.pi / 4
		if hasFloor(x + math.cos(turn) * touch, z + math.sin(turn) * touch) then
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

-- Cette méthode permet de faire vieillir plus vite ce que l'orage, en (x, z), couvre pendant `dt` secondes ; `isCalm(nom)` : les pastilles qu'il épargne.
function Road:weather(x: number, z: number, dt: number, isCalm: ((key: string) -> boolean)?)
	local extra, radius = dt * (set.storm.pace - 1), set.storm.radius
	for _, blob in self.blobs do
		if (blob.x - x) ^ 2 + (blob.z - z) ^ 2 <= radius * radius and not (isCalm and isCalm(blob.key)) then
			blob.fallsAt -= extra
		end
	end
end

-- Cette méthode permet de retirer les pastilles tombées depuis plus de `late` secondes ; renvoie leurs noms.
function Road:sweep(now: number, late: number?): { string }
	local fallen = {}
	for key, blob in self.blobs do
		if now >= blob.fallsAt + (late or 0) then
			table.insert(fallen, key)
		end
	end
	for _, key in fallen do
		self:remove(key)
	end
	return fallen
end

return Road
