-- L'avatar de la vidéo : un bonhomme sans visage connu, aux couleurs du jeu, à la place de celui du compte ouvert dans Studio. Le temps du tournage seulement :
-- `plateau.mjs on` copie ce fichier en `src/server/Acteur.server.luau`, `off` l'y supprime (jamais versionné là). Rien ne se sauvegarde, le compte n'est pas touché.
-- Roblox sait ne pas charger l'allure d'un joueur (StarterPlayer.LoadCharacterAppearance) : il reste un corps gris, sans vêtement ni accessoire, que l'on teinte.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")

if not RunService:IsStudio() then
	return
end

-- Tee-shirt orange : aucun héros de la vidéo ne l'est (Blot bleu, Grumpf et Krok rouges, Zippy jaune, Plume violette, la gomme rose), on ne le confond avec
-- personne, et il se détache du papier, de l'herbe et du ciel. Peau couleur carton, pantalon d'encre
local SKIN, SHIRT, PANTS = Color3.fromRGB(222, 176, 128), Color3.fromRGB(255, 138, 31), Color3.fromRGB(58, 52, 88)
local COLORS = {
	HeadColor3 = SKIN,
	LeftArmColor3 = SKIN,
	RightArmColor3 = SKIN,
	TorsoColor3 = SHIRT,
	LeftLegColor3 = PANTS,
	RightLegColor3 = PANTS,
}

-- Cette méthode permet de teinter un corps lorsqu'il apparaît.
local function dress(character: Model)
	local colors = character:FindFirstChildOfClass("BodyColors") or Instance.new("BodyColors")
	for name, color in COLORS do
		(colors :: any)[name] = color
	end
	colors.Parent = character
end

-- Cette méthode permet de suivre un joueur : chacun de ses corps est celui de l'acteur, même le premier s'il est arrivé avant ce script.
local function follow(player: Player)
	player.CanLoadCharacterAppearance = false
	player.CharacterAdded:Connect(dress)
	if player.Character then
		player:LoadCharacterAsync()
	end
end

StarterPlayer.LoadCharacterAppearance = false
Players.PlayerAdded:Connect(follow)
for _, player in Players:GetPlayers() do
	task.spawn(follow, player)
end
