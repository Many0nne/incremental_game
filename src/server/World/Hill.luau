-- Dino Hill, la préhistoire : sa terrasse à 36 studs, le nid et sa passerelle, la grande rampe depuis la fête, sa porte « 8 » et le volcan.
-- Squelette : l'habillage (palmiers, squelette, fougères, Fossil Shop) reste à construire ici, une ligne de données par décor.
local ServerScriptService = game:GetService("ServerScriptService")

local Build = require(ServerScriptService:WaitForChild("Server"):WaitForChild("World"):WaitForChild("Build"))

local Hill = {}

-- Palette de assets/art/vues/ambiance_prehistoire.png
Hill.SOIL = Color3.fromRGB(147, 214, 124)
local BODY = Color3.fromRGB(150, 92, 46)
local ROCKS = { Color3.fromRGB(184, 115, 58), Color3.fromRGB(166, 101, 50), Color3.fromRGB(200, 134, 76) }
local RAMP = Color3.fromRGB(255, 226, 150)

-- Cette méthode permet de bâtir la zone lorsque le serveur démarre ; `terraces` : celles de Layout, par leur nom.
function Hill.build(stage, terraces)
	local kit = stage.ground
	Build.terrace(kit, terraces.hill, 0, Hill.SOIL, BODY)
	Build.terrace(kit, terraces.nest, 36, Hill.SOIL, BODY)
	Build.ramp(kit, terraces.nestWalk, 36, RAMP, BODY, Color3.fromRGB(75, 224, 75))
	Build.ramp(kit, terraces.hillRamp, 0, RAMP, BODY, Color3.fromRGB(75, 224, 75))
	-- Face à la ville, puis aux quais ; le grand passage est au bout de la rampe
	Build.cliff(kit, { 175, -130 }, { 440, -130 }, 0, 0, 36, ROCKS, { { 131, 159 } }, 7)
	Build.cliff(kit, { 175, -335 }, { 175, -130 }, -90, 0, 36, ROCKS, nil, 8)
	Build.gate(stage)
	Build.landmark(stage, "volcano", -31, { { image = "prehistoire/volcan", width = 90 } })
end

return Hill
