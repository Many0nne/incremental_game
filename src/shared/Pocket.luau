-- La poche : les trois objets de Smudge qu'on utilise au bon moment (docs/design/explorer.md). Rien que des données ; les règles sont dans
-- server/Pocket. Aucun ne peint, aucun ne vend d'encre : ils changent ce que rapporte, ou ce que devient, le travail du joueur.
--
-- `id` : son nom dans la sauvegarde, à ne jamais changer ; `price` : en trombones ; `words` : sa phrase, dans le manteau et dans la poche.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClipArt = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ClipArt"))

local Pocket = {
	-- Exemplaires de chacun qu'on peut garder : on les utilise, on ne les stocke pas
	most = 3,
	-- Panneau « peinture fraîche » : à moins de `radius` studs de lui, ce qui aurait payé double paie `times`, pendant `seconds` ; puis `wait` secondes,
	-- comptées depuis qu'on l'a posé, avant de pouvoir en poser un autre
	sign = { seconds = 30, radius = 25, times = 4, wait = 180 },
	-- Pochoir : les `count` prochains dessins sans effet de cette taille que le crayon retrace
	stencil = { count = 8 },
	-- Moustache : portée, à partir du bord du monstre ; niveaux de vie en plus ; coup plus fort d'autant ; jetons en plus (1 : le double) ; chance qu'une boulette tombe
	mustache = { reach = 20, levels = 2, hit = 1.3, loot = 1, boulette = 0.15 },
}

-- `words` : dans la liste de la poche ; `short` : sur la fiche du manteau, une seule ligne
Pocket.LIST = {
	{
		id = "sign",
		name = "Wet Paint Sign",
		words = "30 seconds: x2 drawings around it pay x4!",
		short = "30 s: drawings here pay x4",
		price = 1,
		image = ClipArt.sign,
	},
	{
		id = "stencil",
		name = "Stencil",
		words = "The pencil draws your last drawing 8 more times!",
		short = "8 copies of your last drawing",
		price = 1,
		image = ClipArt.stencil,
	},
	{
		id = "mustache",
		name = "Fake Mustache",
		words = "Stick it on a monster: it gets ANGRY and drops double!",
		short = "Angry monster, double loot",
		price = 2,
		image = ClipArt.mustache,
	},
}

Pocket.BY_ID = {} :: { [string]: any }
for _, item in Pocket.LIST do
	Pocket.BY_ID[item.id] = item
end

-- Cette méthode permet de lire chez le client ce que publie le serveur (attribut `Pocket`, « sign=2,stencil=0,mustache=1 ») : [objet] = combien, et
-- le total.
function Pocket.read(text: string?): ({ [string]: number }, number)
	local counts, total = {}, 0
	for _, item in Pocket.LIST do
		local found = string.match(text or "", item.id .. "=(%d+)")
		local count = if found then tonumber(found) or 0 else 0
		counts[item.id] = count
		total += count
	end
	return counts, total
end

return table.freeze(Pocket)
