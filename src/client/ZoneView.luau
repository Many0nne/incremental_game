-- La vitre des zones fermées, vue de leur seul joueur : quatre pans autour de chacune, qui l'arrêtent sans cacher ce qui l'attend derrière. Elle
-- tombe quand le serveur ouvre la zone (attribut Zones) ; c'est lui qui refuse tout ce qu'on y ferait. Le chiffre de la porte est dans World.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Zones = require(Shared:WaitForChild("Zones"))

-- Épaisseur, hauteur et transparence d'un pan ; assez haut pour arrêter le plus grand saut
local THICK, TALL, CLEAR = 0.4, 90, 0.86

local ZoneView = {}
local player = Players.LocalPlayer
-- [zone] = ses pans, tant qu'elle est fermée
local panes: { [string]: Folder } = {}
local folder = Instance.new("Folder")
folder.Name = "ZonePanes"

-- Cette méthode permet de dresser un pan de vitre, d'un coin à l'autre.
local function addPane(parent: Instance, x1: number, x2: number, z1: number, z2: number)
	local part = Instance.new("Part")
	part.Name = "Pane"
	part.Size = Vector3.new(math.max(x2 - x1, THICK), TALL, math.max(z2 - z1, THICK))
	part.Position = Vector3.new((x1 + x2) / 2, TALL / 2, (z1 + z2) / 2)
	part.Color = ModelKit.RIVER
	part.Material = Enum.Material.SmoothPlastic
	part.Transparency = CLEAR
	part.Anchored = true
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = parent
end

-- Cette méthode permet de connaître les zones ouvertes du joueur, pour ce qui en dépend ailleurs (sauts par-dessus la rivière).
function ZoneView.open(): { [string]: boolean }
	return Zones.read(player:GetAttribute("Zones"))
end

-- Cette méthode permet de fermer ce qui l'est, et de laisser tomber la vitre de ce qui vient de s'ouvrir.
local function refresh()
	local open = ZoneView.open()
	for _, zone in Zones.LIST do
		local pane = panes[zone.id]
		if open[zone.id] and pane then
			pane:Destroy()
			panes[zone.id] = nil
		elseif not open[zone.id] and not pane then
			local area = Layout.ZONES[zone.id]
			local own = Instance.new("Folder")
			own.Name = zone.id
			addPane(own, area.minX, area.maxX, area.maxZ, area.maxZ)
			addPane(own, area.minX, area.maxX, area.minZ, area.minZ)
			addPane(own, area.minX, area.minX, area.minZ, area.maxZ)
			addPane(own, area.maxX, area.maxX, area.minZ, area.maxZ)
			own.Parent = folder
			panes[zone.id] = own
		end
	end
end

-- Cette méthode permet de suivre l'ouverture des zones lorsque le client démarre.
function ZoneView.start()
	folder.Parent = workspace
	refresh()
	player:GetAttributeChangedSignal("Zones"):Connect(refresh)
end

return ZoneView
