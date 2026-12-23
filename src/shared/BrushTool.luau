-- Le pinceau dans l'inventaire de Roblox : un Tool sans pièce, qui dit seulement si le joueur l'a en main. Son aspect est à GearView.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Art = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Art"))

local BrushTool = { NAME = "Brush" }

-- Cette méthode permet de fabriquer le pinceau lorsqu'un personnage apparaît.
function BrushTool.create(): Tool
	local tool = Instance.new("Tool")
	tool.Name = BrushTool.NAME
	tool.ToolTip = "Hold to paint"
	-- Le même dessin pour tous les paliers : l'inventaire dit « ton pinceau », la main montre lequel
	tool.TextureId = Art.id("interface/pinceau")
	-- Sans poignée : le bras reste celui de GearView, et rien ne tombe par terre
	tool.RequiresHandle = false
	tool.CanBeDropped = false
	return tool
end

-- Cette méthode permet de trouver le pinceau dans un personnage (en main) ou un sac (rangé) ; nil s'il n'y est pas.
function BrushTool.find(holder: Instance?): Tool?
	-- Par classe : son modèle (BrushModel), voisin dans le personnage, porte le même nom
	local tool = holder and holder:FindFirstChildOfClass("Tool")
	return if tool and tool.Name == BrushTool.NAME then tool else nil
end

-- Cette méthode permet de savoir si un personnage peut peindre : vivant, pinceau en main.
function BrushTool.isHeld(character: Model?): boolean
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0 and BrushTool.find(character) ~= nil
end

return table.freeze(BrushTool)
