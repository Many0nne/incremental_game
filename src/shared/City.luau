-- La cité du ciel (docs/design/ciel.md) : ce qu'un joueur y a peint, ce que cela lui donne, et où il a le droit de monter. Une seule règle pour le haricot,
-- le moulin, le phare, le beffroi et le château : un étage demande de l'encre, versée en autant de voyages qu'on veut ; plein, il est à lui pour toujours.
-- Prix et statistiques : Balance.city ; places et gradins : shared/Sky. Calcul pur, le même pour le serveur, qui décide, et pour l'écran.
--
-- L'état d'un joueur : { [bâtiment] = { floors = étages finis, spent = encre déjà versée dans le suivant } }.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Sky = require(Shared:WaitForChild("Sky"))

export type Building = { floors: number, spent: number }
export type State = { [string]: Building }

local BUILDINGS = Balance.city.buildings

local City = {
	-- Dans l'ordre où l'attribut `City` les écrit
	LIST = { "bean", "mill", "light", "bell", "castle" },
}

-- Cette méthode permet de commencer une cité toute blanche.
function City.new(): State
	local state = {}
	for _, id in City.LIST do
		state[id] = { floors = 0, spent = 0 }
	end
	return state
end

-- Cette méthode permet de connaître l'étage en cours d'un bâtiment et l'encre qu'il demande en tout ; nil : il est fini.
function City.next(state: State, id: string): (number?, number?)
	local floor = state[id].floors + 1
	local entry = BUILDINGS[id].floors[floor]
	if not entry then
		return nil, nil
	end
	return floor, entry.ink
end

-- Cette méthode permet de savoir si un bâtiment est entièrement peint.
function City.isDone(state: State, id: string): boolean
	return state[id].floors >= #BUILDINGS[id].floors
end

-- Cette méthode permet de faire la somme de ce que donnent les étages finis, pour une statistique de Balance.city : "crew", "gold", "neon" ou "sell".
function City.bonus(state: State, stat: string): number
	local sum = 0
	for id, building in state do
		for floor = 1, building.floors do
			local entry: any = BUILDINGS[id].floors[floor]
			sum += entry and entry[stat] or 0
		end
	end
	return sum
end

-- Cette méthode permet de dire, sur sa pancarte et sa plaque, à quoi sert un étage : une ligne de 28 signes au plus, avec les chiffres de Balance.city.
function City.gift(id: string, floor: number): string
	local entry: any = BUILDINGS[id].floors[floor]
	-- Cette méthode permet d'écrire une part en pourcentage, sans zéros inutiles.
	local function percent(part: number): string
		return string.format("%g%%", part * 100)
	end
	if id == "bean" then
		return "Grows up to the sky city"
	elseif entry.crew then
		return `Your crew paints {percent(entry.crew)} faster`
	elseif entry.gold then
		return `+{percent(entry.gold)} drawings that pay x{Balance.city.goldTimes}`
	elseif entry.neon then
		return `+{percent(entry.neon)} neon in paper balls`
	end
	-- Le château : la vente d'encre, puis ce que chaque salle apporte
	local coins = entry.sell and `+{percent(entry.sell)} coins`
	return ({
		"Loopy's plane flies you up",
		`{coins} for your ink`,
		"Opens the Cloud Shop",
		"Bouncy bed, hidden clips",
		`{coins} and a telescope`,
		"Fill up, slide down, sell!",
	})[floor]
end

-- Cette méthode permet de savoir si le haricot mène un joueur dans la cité : sa porte est ouverte, et la plante a fini de pousser.
function City.canClimb(state: State, zones: { [string]: boolean }): boolean
	return zones[Sky.ID] == true and City.isDone(state, "bean")
end

-- Cette méthode permet de savoir si les étages d'un joueur le portent en (x, z), règle sœur de Zones.allows. Hors de la cité, toujours ; dedans, il faut
-- le haricot, et sur un gradin du château ou son escalier, l'étage peint.
function City.allows(state: State, x: number, z: number): boolean
	if not Sky.covers(x, z) then
		return true
	end
	return City.isDone(state, "bean") and state.castle.floors >= (Sky.storeyAt(x, z) or 0)
end

-- Cette méthode permet de trouver ce que peint un joueur en (x, z), pointe du pinceau en (tipX, tipZ) : le bâtiment dont l'étage en cours est à portée ;
-- nil : aucun. Au château, on le peint du gradin juste au-dessous.
function City.siteAt(state: State, x: number, z: number, tipX: number, tipZ: number): string?
	if not Sky.isOn() then
		return nil
	end
	for _, id in City.LIST do
		local floor = City.next(state, id)
		local site = floor and Sky.site(id, floor)
		if site and (site.from == nil or site.from == Sky.storeyAt(x, z)) then
			local dx = math.max(math.abs(tipX - site.x) - site.halfX, 0)
			local dz = math.max(math.abs(tipZ - site.z) - site.halfZ, 0)
			if dx * dx + dz * dz <= (site.reach or Balance.sceneryReach) ^ 2 then
				return id
			end
		end
	end
	return nil
end

-- Cette méthode permet de résumer la cité d'un joueur en un attribut, que lisent tous les écrans : « bean=3:0,mill=1:1200 », étages finis puis encre versée
-- dans le suivant.
function City.describe(state: State): string
	local list = {}
	for _, id in City.LIST do
		table.insert(list, `{id}={state[id].floors}:{state[id].spent}`)
	end
	return table.concat(list, ",")
end

-- Cette méthode permet de relire ce résumé chez le client ; nil (sauvegarde pas encore là) : tout est blanc.
function City.read(text: string?): State
	local state = City.new()
	for id, floors, spent in string.gmatch(text or "", "(%a+)=(%d+):(%d+)") do
		if state[id] then
			state[id] = { floors = tonumber(floors) :: number, spent = tonumber(spent) :: number }
		end
	end
	return state
end

-- Cette méthode permet d'ajouter la cité d'un joueur à son carnet de quêtes, chez le client : elle dit où est Loopy (Story.place). Carnet vide (sauvegarde pas
-- encore là) : il le reste.
function City.join(text: string?, book: any)
	if next(book) then
		book.city = City.read(text)
	end
end

return table.freeze(City)
