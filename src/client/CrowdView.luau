-- Les autres joueurs que le nôtre ne doit pas voir : ceux qui passent de la ville à la cité, ou l'inverse, le temps que leur corps glisse d'un lieu à l'autre
-- (client/LiftView) ; et, caméra en ville, ceux de la cité : leur île est éteinte, ils flotteraient dans un ciel vide. Leur troupe : TroopView ; leur
-- route : RoadView.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Loft = require(Shared:WaitForChild("Loft"))
local Sky = require(Shared:WaitForChild("Sky"))

local LiftView = require(script.Parent:WaitForChild("LiftView"))

local CrowdView = {}

-- Caché, un joueur est revu toutes les tant de secondes : ce qui lui arrive entre-temps (d'autres pots) s'éteint aussi
local LOOK = 0.4

-- [joueur] = { character, items : ce qu'on a éteint sur lui, age : depuis la dernière revue }
local hidden: { [Player]: any } = {}

-- Cette méthode permet d'éteindre un joueur et tout ce qu'il porte.
local function hide(view)
	for _, item in view.character:GetDescendants() do
		if item:IsA("BasePart") or item:IsA("Decal") then
			(item :: any).LocalTransparencyModifier = 1
			view.items[item] = true
		elseif item:IsA("LayerCollector") and item.Enabled then
			item.Enabled = false
			view.items[item] = true
		end
	end
end

-- Cette méthode permet de rendre à la vue tout ce qu'on avait éteint sur un joueur.
local function reveal(player: Player)
	for item in hidden[player].items do
		if item:IsA("LayerCollector") then
			item.Enabled = true
		else
			(item :: any).LocalTransparencyModifier = 0
		end
	end
	hidden[player] = nil
end

-- Cette méthode permet d'oublier un joueur qui quitte le serveur.
function CrowdView.remove(player: Player)
	hidden[player] = nil
end

-- Cette méthode permet de cacher ou de montrer les autres joueurs, à chaque image, une fois la caméra et les voyageurs à leur place.
function CrowdView.step(dt: number)
	if not Sky.isOn() then
		return
	end
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local isAway = player ~= Players.LocalPlayer
			and root ~= nil
			and (Loft.isGone(eye, root.Position) or LiftView.isCrossing(player.UserId))
		local view = hidden[player]
		if view and (not isAway or view.character ~= character) then
			reveal(player)
			view = nil
		end
		if isAway then
			if not view then
				view = { character = character, items = {}, age = math.huge }
				hidden[player] = view
			end
			view.age += dt
			if view.age >= LOOK then
				view.age = 0
				hide(view)
			end
		end
	end
end

return CrowdView
