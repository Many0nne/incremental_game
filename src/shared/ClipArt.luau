-- Les images de Smudge, des trombones et de ses objets (#77), sous leur nom définitif de assets/art. Tant qu'une image n'est pas envoyée sur Roblox
-- (ArtIds), une image du jeu la remplace : dès qu'elle y est, elle apparaît sans rien changer ici.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Art = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Art"))

-- { nom définitif, remplaçante }
local NAMES = {
	smudge = { "personnages/smudge", "gribouillis/blot_repos" },
	smudgeOpen = { "personnages/smudge_ouvert", "gribouillis/blot_peinture" },
	clip = { "butin/trombone", "page/banane_rempli" },
	sheet = { "objets/calque", "boulettes/boulette_ouverte" },
}

local ClipArt: { [string]: string } = {}
for key, names in NAMES do
	ClipArt[key] = if Art.id(names[1]) ~= "" then names[1] else names[2]
end

return table.freeze(ClipArt)
