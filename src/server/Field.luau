-- État des fleurs d'un joueur (chacun a les siennes, au même endroit) : couches peintes, peinture fraîche, repousse. Règles pures, sans service Roblox.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Grid = require(Shared:WaitForChild("Grid"))

local settings = Balance.field

local Field = {}
Field.__index = Field

-- Cette méthode permet de tirer le nombre de couches d'une fleur lorsqu'elle se dessine : toujours plus que `coats`,
-- ce que le pinceau du joueur enlève d'un coup.
local function rollLayers(random: () -> number, coats: number): number
	local roll = random()
	for extra, share in settings.extraLayers do
		roll -= share
		if roll < 0 then
			return coats + extra
		end
	end
	return coats + #settings.extraLayers
end

-- Cette méthode permet de créer un champ entièrement esquissé lorsqu'un joueur arrive ; `coats` : couches enlevées par
-- son pinceau ; `random` renvoie un nombre dans [0, 1[ (injecté pour rendre les tests reproductibles).
function Field.new(random: () -> number, coats: number)
	local self = setmetatable({ random = random, coats = coats, cells = {}, changed = {} }, Field)
	for index = 1, settings.columns * settings.rows do
		self.cells[index] =
			{ alive = true, layers = rollLayers(random, coats), painted = 0, byBrush = 0, freshUntil = 0 }
	end
	return self
end

-- Cette méthode permet d'épaissir les fleurs lorsque le joueur achète un pinceau qui enlève plus de couches : celles qui
-- partiraient d'un seul coup se redessinent, plus grosses.
function Field:setCoats(coats: number)
	self.coats = coats
	for index, cell in self.cells do
		if cell.alive and cell.layers <= coats then
			cell.layers = rollLayers(self.random, coats)
			self.changed[index] = true
		end
	end
end

-- Cette méthode permet de savoir si une fleur porte de la peinture fraîche lorsqu'un gribouillis cherche du travail.
function Field:isFresh(index: number, now: number): boolean
	local cell = self.cells[index]
	return cell.alive and now < cell.freshUntil
end

-- Cette méthode permet de garder une fleur fraîche lorsqu'un gribouillis est déjà en train de la peindre :
-- arrivé à temps, il ne perd jamais le double parce que la peinture sèche sous son pinceau.
function Field:keepFresh(index: number, seconds: number, now: number)
	local cell = self.cells[index]
	if now < cell.freshUntil then
		cell.freshUntil = math.max(cell.freshUntil, now + seconds)
	end
end

-- Cette méthode permet de passer des couches sur une fleur lorsque le joueur (ou un pouvoir de sa troupe, `byTroop`) la
-- touche. Renvoie, si elle vient d'être finie (sinon nil), l'encre gagnée, si elle a payé double, et la part due aux
-- couches du pinceau (le reste vient de la troupe).
function Field:paint(index: number, coats: number, byTroop: boolean, now: number): (number?, boolean, number)
	local cell = self.cells[index]
	if not cell.alive then
		return nil, false, 0
	end
	local double = byTroop and self:isFresh(index, now)
	local added = math.min(coats, cell.layers - cell.painted)
	cell.painted += added
	if not byTroop then
		cell.byBrush += added
	end
	self.changed[index] = true

	if cell.painted < cell.layers then
		if not byTroop then
			cell.freshUntil = now + settings.freshSeconds
			cell.wasFresh = true
		end
		return nil, false, 0
	end

	cell.alive = false
	cell.freshUntil = 0
	cell.wasFresh = false
	cell.claim = nil
	cell.regrowAt = now + settings.regrowSeconds + self.random() * settings.regrowJitter
	local ink = cell.layers * settings.inkPerLayer
	local byBrush = cell.byBrush * settings.inkPerLayer
	cell.byBrush = 0
	return if double then ink * settings.freshMultiplier else ink, double, byBrush
end

-- Cette méthode permet de faire sécher et repousser les fleurs lorsque le temps avance.
function Field:step(now: number)
	for index, cell in self.cells do
		if not cell.alive then
			if now >= cell.regrowAt then
				cell.alive = true
				cell.painted = 0
				cell.layers = rollLayers(self.random, self.coats)
				self.changed[index] = true
			end
		elseif cell.wasFresh and now >= cell.freshUntil then
			cell.wasFresh = false
			self.changed[index] = true
		end
	end
end

-- Cette méthode permet de lister les fleurs vivantes à moins de `radius` d'un point, de la plus proche à la plus
-- lointaine, lorsqu'un pinceau, un gribouillis ou une éclaboussure cherche ses cibles.
function Field:near(x: number, z: number, radius: number): { { index: number, distance: number } }
	local found = {}
	for index, cell in self.cells do
		if cell.alive then
			local cx, cz = Grid.position(settings, index)
			local distance = math.sqrt((cx - x) ^ 2 + (cz - z) ^ 2)
			if distance <= radius then
				table.insert(found, { index = index, distance = distance })
			end
		end
	end
	table.sort(found, function(a, b)
		if a.distance == b.distance then
			return a.index < b.index
		end
		return a.distance < b.distance
	end)
	return found
end

-- Cette méthode permet de résumer une fleur pour le client lorsqu'elle change :
-- { numéro, vivante, couches, couches peintes, peinture fraîche }.
function Field:describe(index: number)
	local cell = self.cells[index]
	return { index, cell.alive, cell.layers, cell.painted, cell.wasFresh == true }
end

-- Cette méthode permet de décrire tout le champ lorsqu'un client vient de charger le jeu.
function Field:describeAll()
	local list = {}
	for index in self.cells do
		table.insert(list, self:describe(index))
	end
	return list
end

-- Cette méthode permet de récupérer puis d'oublier les fleurs modifiées lorsque le serveur les envoie aux clients.
function Field:drainChanges()
	local list = {}
	for index in self.changed do
		table.insert(list, self:describe(index))
	end
	table.clear(self.changed)
	return list
end

return Field
