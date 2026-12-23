-- Donne le pinceau à chaque apparition : en main la première fois, puis comme le joueur l'avait laissé. Jamais deux.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BrushTool = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BrushTool"))

local BrushGiver = {}
-- Joueurs qui l'ont rangé eux-mêmes : on ne le leur remet pas en main
local stowed: { [Player]: boolean } = {}

-- Cette méthode permet de donner son pinceau à un personnage qui apparaît, après avoir retiré celui d'avant.
local function give(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	local backpack = player:WaitForChild("Backpack", 10)
	if not humanoid or not backpack or player.Character ~= character then
		return
	end
	for _, holder in { backpack, character } do
		local old = BrushTool.find(holder)
		if old then
			old:Destroy()
		end
	end
	local tool = BrushTool.create()
	tool.Parent = if stowed[player] then backpack else character
	tool.AncestryChanged:Connect(function()
		-- Mourir ou quitter le jeu retire aussi l'outil : seul un joueur debout le range
		if humanoid.Health > 0 and player.Character == character then
			if tool.Parent == character then
				stowed[player] = nil
			elseif tool.Parent and tool.Parent:IsA("Backpack") then
				stowed[player] = true
			end
		end
	end)
end

-- Cette méthode permet de suivre les apparitions d'un joueur lorsqu'il arrive.
local function follow(player: Player)
	player.CharacterAdded:Connect(function(character)
		give(player, character)
	end)
	if player.Character then
		give(player, player.Character)
	end
end

-- Cette méthode permet de commencer à donner les pinceaux lorsque le serveur démarre.
function BrushGiver.start()
	Players.PlayerAdded:Connect(follow)
	Players.PlayerRemoving:Connect(function(player)
		stowed[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(follow, player)
	end
end

return BrushGiver
