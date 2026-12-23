-- Mesure de fluidité dans une partie Studio, à exécuter côté Client (MCP `execute_luau`, ou barre de commande en Play).
-- Compare la vue normale à la caméra tournée vers le ciel (monde vide), en alternance rapide : le rapport résiste au bruit
-- du poste. Les images/s, elles, en dépendent (le même code a donné de 20 à 60 à quelques minutes d'écart).
-- Ne dépend pas de la forme du champ. À lancer en pleine partie, pinceau allumé et personnage en marche.
-- Ne pas masquer le monde pour obtenir la référence : remettre des milliers de pièces ralentit les images suivantes et
-- fausse la mesure. Une variante retire donc ses pièces une seule fois, puis attend avant de mesurer.
local CYCLES, WINDOW, SETTLE = 9, 0.4, 1.2

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats") :: any

local camera = workspace.CurrentCamera
local SKY = CFrame.lookAt(Vector3.new(0, 4000, 0), Vector3.new(0, 5000, 1))

-- Variantes : { nom, dossiers de workspace retirés, réglage optionnel, remise en état }. En ajouter pour chercher un coupable.
local variants = {
	{ "complet", {} },
	{ "sans dessins", { "Drawings" } },
	{ "sans gribouillis", { "Scribbles" } },
	{ "sans décor à colorier", { "Scenery" } },
	{ "sans Sket, son coin ni le mur", { "Sket", "SketCorner", "Wall" } },
	{ "sans Mamie Bombe, son silo ni la cuve du bus", { "Mamie Bombe", "MamieCorner", "Silo", "BusVat" } },
	{ "sans le quai, la vanne ni l'entrée de Pigeon", { "Quay", "Sluice", "Pigeon", "PigeonCorner" } },
	{
		"avec ombres",
		{},
		function()
			Lighting.GlobalShadows = true
		end,
		function()
			Lighting.GlobalShadows = false
		end,
	},
}

-- Cette méthode permet de mesurer la durée moyenne d'une image (ms) pendant une fenêtre, après deux images d'attente.
local function measure(): number
	RunService.RenderStepped:Wait()
	RunService.RenderStepped:Wait()
	local start, frames = os.clock(), 0
	while os.clock() - start < WINDOW do
		RunService.RenderStepped:Wait()
		frames += 1
	end
	return (os.clock() - start) / frames * 1000
end

-- Cette méthode permet de mesurer le monde vide lorsqu'il faut une référence proche dans le temps.
local function measureSky(): number
	local held = camera.CFrame
	RunService:BindToRenderStep("PerfSky", Enum.RenderPriority.Last.Value, function()
		camera.CFrame = SKY
	end)
	local ms = measure()
	RunService:UnbindFromRenderStep("PerfSky")
	camera.CFrame = held
	return ms
end

-- Cette méthode permet de prendre la valeur centrale d'une liste, insensible aux à-coups.
local function median(list: { number }): number
	table.sort(list)
	return list[(#list + 1) // 2]
end

local lines = {}
for _, variant in variants do
	local removed = {}
	for _, name in variant[2] do
		local folder = workspace:FindFirstChild(name)
		if folder then
			folder.Parent = nil
			table.insert(removed, folder)
		end
	end
	if variant[3] then
		variant[3]()
	end
	task.wait(SETTLE)
	local ratios, full, sky, triangles = {}, {}, {}, 0
	local before = measureSky()
	for _ = 1, CYCLES do
		local ms = measure()
		triangles = Stats.SceneTriangleCount
		local after = measureSky()
		table.insert(ratios, (before + after) / 2 / ms)
		table.insert(full, ms)
		table.insert(sky, after)
		before = after
	end
	for _, folder in removed do
		folder.Parent = workspace
	end
	if variant[4] then
		variant[4]()
	end
	task.wait(SETTLE)
	table.insert(
		lines,
		string.format(
			"%s : %.0f %% du monde vide (%.0f contre %.0f images/s), %d k triangles",
			variant[1],
			median(ratios) * 100,
			1000 / median(full),
			1000 / median(sky),
			triangles / 1000
		)
	)
end
return table.concat(lines, "\n")
