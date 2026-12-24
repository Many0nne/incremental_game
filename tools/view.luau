-- Aperçu du décor hors Studio, première moitié : écrit en JSON tout ce qui se voit du monde bâti (décor commun, ateliers, vitres, lance-pierres).
-- `lune run tools/view.luau <sortie.json> [x,y,z de la caméra] [open | shut]` (The Deep End bâtie, vanne ouverte ou fermée), puis tools/view.py le dessine dans Blender. Une aide pour juger les masses, les couleurs et ce qui cache
-- quoi : la vraie lumière, les dessins des pages et les personnages n'y sont pas. Le rendu se juge toujours dans Studio.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local serde = require("@lune/serde")

local Built = require("../tests/lib/Built")
local Client = require("../tests/lib/Client")

local out = process.args[1]
assert(out, "usage : lune run tools/view.luau <sortie.json>")

-- Cette méthode permet de noter une couleur.
local function rgb(color: any): { number }
	return { color.R, color.G, color.B }
end

-- Cette méthode permet de relever les images et les textes d'une toile, avec leur place en parts de la face.
local function readCanvas(gui: any, face: string, list)
	local canvas = gui.CanvasSize
	-- Cette méthode permet de descendre dans la toile ; `x`, `y`, `w`, `h` : le cadre du parent, en pixels.
	local function visit(parent: any, x: number, y: number, w: number, h: number)
		for _, item in parent:GetChildren() do
			if not item:IsA("GuiObject") or not item.Visible then
				continue
			end
			local size, at, anchor = item.Size, item.Position, item.AnchorPoint
			local iw, ih = size.X.Scale * w + size.X.Offset, size.Y.Scale * h + size.Y.Offset
			local ix = x + at.X.Scale * w + at.X.Offset - anchor.X * iw
			local iy = y + at.Y.Scale * h + at.Y.Offset - anchor.Y * ih
			local rect = { ix / canvas.X, iy / canvas.Y, iw / canvas.X, ih / canvas.Y }
			if item:IsA("ImageLabel") and item.Name ~= "" then
				table.insert(list, { face = face, image = item.Name, rect = rect, order = item.ZIndex })
			elseif item:IsA("TextLabel") and item.Text ~= "" then
				table.insert(
					list,
					{ face = face, text = item.Text, rect = rect, color = rgb(item.TextColor3), order = 9 }
				)
			end
			visit(item, ix, iy, iw, ih)
		end
	end
	if gui.SizingMode.Name == "PixelsPerStud" then
		canvas = { X = 1000, Y = 1000 }
	end
	visit(gui, 0, 0, canvas.X, canvas.Y)
end

local parts = {}
-- Cette méthode permet de relever toutes les pièces d'un dossier.
local function read(folder: any)
	for _, part in folder:GetDescendants() do
		if not part:IsA("BasePart") or part:IsA("Terrain") then
			continue
		end
		local marks = {}
		local isHull = false
		for _, child in part:GetChildren() do
			if child:IsA("SpecialMesh") then
				isHull = child.MeshType.Name == "FileMesh" and string.find(part.Name, "Line$") ~= nil
					or part.Name == "Edge"
			elseif child:IsA("Texture") then
				table.insert(marks, {
					face = child.Face.Name,
					image = child.Name,
					tile = { child.StudsPerTileU, child.StudsPerTileV },
					order = 1,
				})
			elseif child:IsA("Decal") then
				table.insert(
					marks,
					{ face = child.Face.Name, image = child.Name, color = rgb(child.Color3), order = child.ZIndex }
				)
			elseif child:IsA("SurfaceGui") then
				readCanvas(child, child.Face.Name, marks)
			end
		end
		if part.Transparency >= 1 and #marks == 0 then
			continue
		end
		table.insert(parts, {
			name = part.Name,
			size = { part.Size.X, part.Size.Y, part.Size.Z },
			at = { part.CFrame:GetComponents() },
			color = rgb(part.Color),
			clear = part.Transparency,
			shape = if #part:GetChildren() > 0
					and part:FindFirstChildOfClass("SpecialMesh")
					and not isHull
				then "Ball"
				else part.Shape.Name,
			hull = isHull,
			turns = part:HasTag("Card"),
			marks = marks,
		})
	end
end

local deep = if process.args[3] then 14 else nil
local _, folder = Built.world(deep)
read(folder)
-- Les ateliers : deux pris, quatre libres ; les portes telles qu'un nouveau joueur les voit
local me = Client.newPlayer(1, "Lina_2015", {
	Workshop = 3,
	Team = "blot,zippy,grumpf,plume,krok",
	Slots = 6,
	Ink = 0,
	Found = if process.args[3] then 14 else 5,
})
local other = Client.newPlayer(
	2,
	"PiouPiou",
	{ Workshop = 4, Team = "blot,zippy,volt,megalo,tako,radin,boucan,piko", Slots = 9, Ink = 0 }
)
local loader, workspace = Client.world({ me, other })
-- `x,y,z` de la caméra, en second argument : un atelier s'efface quand elle passe derrière lui
local x, y, z = string.match(process.args[2] or "", "([^,]+),([^,]+),([^,]+)")
if x then
	(workspace :: any).CurrentCamera.CFrame = (roblox :: any).CFrame.new(tonumber(x), tonumber(y), tonumber(z))
end
loader:require("src/shared/Zones").BY_ID.deep.need = deep or loader:require("src/shared/Zones").BY_ID.deep.need
local WorkshopView = loader:require("src/client/WorkshopView")
WorkshopView.start()
WorkshopView.step(1)
loader:require("src/client/ZoneView").start()
loader:require("src/client/SlingView").start(function() end)
local QuayView = loader:require("src/client/QuayView")
QuayView.start()
QuayView.color(true)
if deep then
	local SeaView = loader:require("src/client/SeaView")
	SeaView.start()
	local show = SeaView.step(0, nil, process.args[3] == "open", "deep", true)
	-- Lune ne connaît pas toutes les propriétés d'un dégradé : ici, tout est plein ou caché
	local paper = table.clone(loader:require("src/shared/Paper"))
	paper.gradient = function()
		return {}
	end
	paper.wipe = function() end
	loader.cache["src/shared/Paper.luau"] = paper
	local SluiceView = loader:require("src/client/SluiceView")
	SluiceView.start()
	local eye = (workspace :: any).CurrentCamera.CFrame.Position
	SluiceView.step(1, eye - (roblox :: any).Vector3.new(0, 14, 24.5), show, false)
end
read(workspace)
fs.writeFile(out, serde.encode("json", parts))
print(`{#parts} pièces visibles`)
