-- Les quatre raretés telles qu'on les montre : nom, couleur du bord (assets/art/README.md) et chance écrite. L'ordre et les
-- chances viennent de Balance : elles ne sont recopiées nulle part.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Balance"))

local STYLES = {
	crayon = { name = "Pencil", color = Color3.fromRGB(138, 138, 153) },
	feutre = { name = "Marker", color = Color3.fromRGB(61, 220, 85) },
	aquarelle = { name = "Watercolor", color = Color3.fromRGB(47, 201, 186) },
	neon = { name = "Neon", color = Color3.fromRGB(255, 61, 242) },
}

-- `LIST` : de la plus courante à la plus rare
local Rarity = { LIST = {}, BY_ID = {} }

-- Cette méthode permet d'écrire une chance en pour cent, avec une décimale seulement si elle en a besoin.
function Rarity.percent(odds: number): string
	local tenths = math.round(odds * 1000)
	return if tenths % 10 == 0 then `{tenths // 10}%` else `{tenths / 10}%`
end

-- Cette méthode permet de connaître la chance de la rareté de rang `rank` pour un joueur ; `neon` : ce que son beffroi ajoute à la plus rare, pris sur la
-- plus courante. Le tirage (Collection.open) et ce qui est écrit au kiosque la lisent ici.
function Rarity.oddsOf(rank: number, neon: number?): number
	local list = Balance.boulettes.rarities
	local more = neon or 0
	return list[rank].odds + (if rank == #list then more elseif rank == 1 then -more else 0)
end

-- Cette méthode permet d'écrire cette chance.
function Rarity.chanceOf(rank: number, neon: number?): string
	return Rarity.percent(Rarity.oddsOf(rank, neon))
end

for rank, rarity in Balance.boulettes.rarities do
	local style = STYLES[rarity.id]
	local entry = {
		id = rarity.id,
		rank = rank,
		name = style.name,
		color = style.color,
		odds = rarity.odds,
		chance = Rarity.percent(rarity.odds),
	}
	Rarity.LIST[rank], Rarity.BY_ID[rarity.id] = entry, entry
end

return table.freeze(Rarity)
