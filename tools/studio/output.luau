-- Niveau réel et timbre des morceaux, à exécuter en mode Edit (MCP `execute_luau`) après avoir rempli IDS. Rien ne s'entend : chaque lecteur n'est relié
-- qu'à son analyseur. À lancer, puis relire `workspace:GetAttribute("OutputReport")` par un appel suivant, et effacer cet attribut à la fin.
-- `mean` de AudioMix.MUSIC se prend ici : l'onde de tools/studio/music.luau se trompe de -16 à +59 % selon les morceaux. Chacun est lu en entier, par
-- PARTS tronçons simultanés (un morceau de deux minutes : quinze secondes).
-- Par morceau : niveau moyen à la sortie, puis part de l'énergie sous 150 Hz (muette sur un téléphone), de 150 Hz à 2 kHz, de 2 à 5 kHz (là où
-- l'oreille est la plus sensible) et au-dessus (sifflant).
local IDS = {}
local PARTS = 8
-- Morceaux lus en même temps : le spectre coûte cher
local LANES = 4
-- Bornes des bandes, en hertz ; le spectre va de 0 à TOP
local BANDS, TOP = { 150, 2000, 5000 }, 24000

local folder = Instance.new("Folder")
folder.Name = "OutputProbe"
folder.Parent = workspace

-- Cette méthode permet de lire un tronçon d'un morceau sans le faire entendre ; ajoute ses niveaux à `sums`. Renvoie faux s'il ne se charge pas.
local function listen(id: number, part: number, sums): boolean
	local player, analyzer, wire = Instance.new("AudioPlayer"), Instance.new("AudioAnalyzer"), Instance.new("Wire")
	player.Asset = `rbxassetid://{id}`
	analyzer.WindowSize = Enum.AudioWindowSize.Small
	wire.SourceInstance, wire.TargetInstance = player, analyzer
	player.Parent, analyzer.Parent, wire.Parent = folder, folder, folder
	local limit = os.clock() + 15
	while not player.IsReady and os.clock() < limit do
		task.wait(0.1)
	end
	if not player.IsReady then
		return false
	end
	local length = player.TimeLength / PARTS
	player.TimePosition = (part - 1) * length
	player:Play()
	-- Le temps que l'analyseur reçoive le son
	task.wait(0.1)
	local start = os.clock()
	while os.clock() - start < length - 0.2 do
		task.wait()
		sums.energy += analyzer.RmsLevel ^ 2
		sums.reads += 1
		local spectrum = analyzer:GetSpectrum()
		for at, level in spectrum do
			local hertz, band = (at - 0.5) * TOP / #spectrum, 1
			while BANDS[band] and hertz >= BANDS[band] do
				band += 1
			end
			sums.bands[band] += level * level
			sums.total += level * level
		end
	end
	player:Destroy()
	analyzer:Destroy()
	wire:Destroy()
	return true
end

-- Cette méthode permet de mesurer un morceau entier, ses tronçons lus ensemble.
local function measure(id: number): string
	local sums, open, isLoaded = { energy = 0, reads = 0, total = 0, bands = { 0, 0, 0, 0 } }, PARTS, true
	for part = 1, PARTS do
		task.spawn(function()
			local ok, isRead = pcall(listen, id, part, sums)
			isLoaded = isLoaded and ok and isRead
			open -= 1
		end)
	end
	while open > 0 do
		task.wait(0.1)
	end
	if not isLoaded or sums.total == 0 then
		return `{id} | NON LU`
	end
	return string.format(
		"%d | sortie %.4f | <150 Hz %.0f %% | 150 Hz-2 kHz %.0f %% | 2-5 kHz %.0f %% | >5 kHz %.0f %%",
		id,
		math.sqrt(sums.energy / sums.reads),
		100 * sums.bands[1] / sums.total,
		100 * sums.bands[2] / sums.total,
		100 * sums.bands[3] / sums.total,
		100 * sums.bands[4] / sums.total
	)
end

workspace:SetAttribute("OutputReport", "en cours")
local lines, following = {}, 0
for _ = 1, LANES do
	task.spawn(function()
		while following < #IDS do
			following += 1
			table.insert(lines, measure(IDS[following]))
			workspace:SetAttribute("OutputReport", `{#lines}/{#IDS}\n{table.concat(lines, "\n")}`)
			if #lines == #IDS then
				folder:Destroy()
			end
		end
	end)
end
return "mesure lancée"
