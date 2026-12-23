-- Haunted Fair, la fête foraine hantée : sa terrasse à 16 studs, sa rampe, sa falaise, sa porte « 5 » et la grande roue.
-- Squelette : l'habillage (chapiteau, stands, guirlandes, Prize Booth) reste à construire ici, une ligne de données par décor.
local ServerScriptService = game:GetService("ServerScriptService")

local Build = require(ServerScriptService:WaitForChild("Server"):WaitForChild("World"):WaitForChild("Build"))

local Fair = {}

-- Palette de assets/art/vues/ambiance_fete.png
Fair.SOIL, Fair.PATH = Color3.fromRGB(61, 47, 112), Color3.fromRGB(85, 68, 143)
local BODY = Color3.fromRGB(44, 33, 86)
local ROCKS = { Color3.fromRGB(72, 54, 128), Color3.fromRGB(61, 47, 112), Color3.fromRGB(86, 66, 150) }
local RAMP = Color3.fromRGB(176, 146, 255)

-- Cette méthode permet de bâtir la zone lorsque le serveur démarre ; `terraces` : celles de Layout, par leur nom.
function Fair.build(stage, terraces)
	local kit = stage.ground
	Build.terrace(kit, terraces.fair, 0, Fair.SOIL, BODY)
	Build.ramp(kit, terraces.fairRamp, 0, RAMP, BODY, Color3.fromRGB(255, 214, 10))
	-- Face à la ville, depuis le nord : elle s'ouvre pour l'échelle à colorier et pour la rampe
	Build.cliff(kit, { 250, -60 }, { 250, 155 }, -90, 0, 16, ROCKS, { { 43, 53 }, { 109, 131 } }, 5)
	Build.cliff(kit, { 250, -60 }, { 440, -60 }, 180, 0, 16, ROCKS, { { 57, 83 } }, 6)
	Build.gate(stage)
	-- Face à la place des ateliers. Le support fait 41,7 studs, son axe est à 33,5 du pied
	Build.landmark(stage, "wheel", -100, {
		{ image = "fete/roue_support", width = 41.7 },
		{ image = "fete/roue", width = 59, y = 33.5, hangs = true, ahead = 1.4 },
	})
end

return Fair
