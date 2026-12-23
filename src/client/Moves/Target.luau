-- Ce que touche un coup de gribouillis : un dessin de la page, désigné par sa clé (DrawingView.key), ou un monstre, par son rang rendu négatif. Les
-- familles de coups visent et éclaboussent l'un comme l'autre, sans savoir lequel.
local Client = script.Parent.Parent
local DrawingView = require(Client:WaitForChild("DrawingView"))
local MarkView = require(Client:WaitForChild("MarkView"))
local MonsterView = require(Client:WaitForChild("MonsterView"))
local MonsterStyles = require(Client:WaitForChild("MonsterStyles"))

local Target = {}

-- Côté qu'un coup prend pour un monstre, comme s'il était un dessin (studs)
local MONSTER_SIDE = 6

-- Cette méthode permet de lister ce que touche un coup, d'après l'événement "move" : ce que le client affiche, monstres d'abord.
function Target.list(event): { number }
	local hits = {}
	for _, id in event.monsters or {} do
		if MonsterView.heart(id) then
			table.insert(hits, -id)
		end
	end
	for _, index in event.targets do
		if DrawingView.drawings[index] then
			table.insert(hits, index)
		end
	end
	return hits
end

-- Dernière place connue de chaque monstre visé : il peut mourir pendant que le coup vole
local lastHearts: { [number]: Vector3 } = {}

-- Cette méthode permet de situer le milieu de ce que vise un coup.
function Target.at(index: number): Vector3
	if index > 0 then
		return DrawingView.heart(index) + Vector3.new(0, 0.8, 0)
	end
	lastHearts[index] = MonsterView.heart(-index) or lastHearts[index] or Vector3.zero
	return lastHearts[index]
end

-- Cette méthode permet de connaître la couleur de ce que touche un coup.
function Target.color(index: number): Color3
	if index > 0 then
		return DrawingView.color(index)
	end
	return MonsterStyles[MonsterView.speciesOf(-index) or "eraser"].tint
end

-- Cette méthode permet d'éclabousser ce qu'un coup touche.
function Target.splash(index: number, color: Color3)
	if index > 0 then
		DrawingView.splash(index, color)
	else
		MonsterView.jolt(-index, color)
	end
end

-- Cette méthode permet de faire sursauter ce qu'un coup secoue.
function Target.jolt(index: number)
	if index > 0 then
		DrawingView.jolt(index)
	else
		MonsterView.jolt(-index)
	end
end

-- Cette méthode permet de laisser la marque d'un coup sur un dessin (MarkView) ; un monstre bouge trop pour en garder une.
function Target.mark(index: number, kind: string, color: Color3, delay: number)
	if index > 0 then
		MarkView.put(index, kind, color, delay)
	end
end

-- Cette méthode permet de connaître le côté de ce que touche un coup, en studs ; nil s'il n'est plus là.
function Target.sideOf(index: number): number?
	if index > 0 then
		return MarkView.sideOf(index)
	end
	return if MonsterView.heart(-index) then MONSTER_SIDE else nil
end

return table.freeze(Target)
