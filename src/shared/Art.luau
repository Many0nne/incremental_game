-- Accès aux images du jeu par leur nom dans assets/art/ (« page/pomme_trait »). Identifiants : ArtIds.luau, généré.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArtIds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ArtIds"))

local Art = {}

-- Cette méthode permet d'obtenir l'adresse d'une image lorsqu'un élément l'affiche ; vide si elle n'est pas encore envoyée.
function Art.id(name: string): string
	local image = ArtIds[name]
	return if image and image.id ~= "" then `rbxassetid://{image.id}` else ""
end

-- Cette méthode permet de connaître la taille d'une image en pixels lorsqu'on la retourne ou qu'on garde ses proportions.
function Art.size(name: string): Vector2
	local image = ArtIds[name]
	return if image then Vector2.new(image.width, image.height) else Vector2.one
end

-- Cette méthode permet de connaître la partie vraiment dessinée d'une image, en part de sa taille (0 à 1), lorsqu'on y
-- place une zone à peindre.
function Art.box(name: string): { x: number, y: number, width: number, height: number }
	local image = ArtIds[name]
	if not image then
		return { x = 0, y = 0, width = 1, height = 1 }
	end
	local box = image.box
	return {
		x = box[1] / image.width,
		y = box[2] / image.height,
		width = box[3] / image.width,
		height = box[4] / image.height,
	}
end

-- Images qui ne servent que dans la cité du ciel (shared/Sky) : débuts de leurs noms
local SKY = {
	"chateau/",
	"cite/",
	"dragonvolant/",
	"monstres/grumble",
	"monstres/kite",
	"page/avionpapier",
	"page/cerfvolant",
	"page/montgolfiere",
	"page/oiseau_",
	"page/soucoupe",
	"personnages/loopy",
}

-- Cette méthode permet de savoir si une image ne sert que dans la cité du ciel.
function Art.isSky(name: string): boolean
	for _, start in SKY do
		if string.sub(name, 1, #start) == start then
			return true
		end
	end
	return false
end

-- Cette méthode permet de lister les images envoyées que le client charge d'avance ; `hasSky` : la cité du ciel est dans cette partie. Les bords des poses
-- de peinture n'en sont pas : rien ne les affiche encore (14 images de 640 px).
function Art.all(hasSky: boolean?): { string }
	local list = {}
	for name, image in ArtIds do
		local isUseful = not string.find(name, "_peinture_bord", 1, true) and (hasSky or not Art.isSky(name))
		if image.id ~= "" and isUseful then
			table.insert(list, Art.id(name))
		end
	end
	return list
end

return table.freeze(Art)
