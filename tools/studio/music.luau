-- Mesure des morceaux candidats, sans rien jouer, à exécuter en mode Edit (MCP `execute_luau`) après avoir rempli IDS ; à lancer, puis relire
-- `workspace:GetAttribute("MusicReport")` par un appel suivant, et effacer cet attribut à la fin.
-- Par morceau : durée, niveau moyen de l'onde (celui de AudioMix.MUSIC se prend à la sortie : tools/studio/output.luau), niveau des 0,1 s les plus
-- fortes, plus grand écart entre deux tranches de 2 s voisines (en dB), tempo estimé sur l'enveloppe (et sa régularité, de 0 à 1), secondes muettes
-- à la fin, et niveau de 12 tranches égales, en part de la moyenne.
local IDS = {}
-- Points d'onde par seconde (sons.md), pas de l'enveloppe en secondes, et secondes lues par appel
local RATE, STEP, CHUNK = 2000, 0.02, 20
-- Morceaux mesurés en même temps : l'attente est surtout celle du chargement
local LANES = 4

-- Cette méthode permet de calculer le niveau (RMS) d'une partie de l'enveloppe, faite de puissances moyennes.
local function level(powers: { number }, from: number, to: number): number
	local sum, count = 0, 0
	for at = math.max(from, 1), math.min(to, #powers) do
		sum += powers[at]
		count += 1
	end
	return math.sqrt(sum / math.max(count, 1))
end

-- Cette méthode permet d'estimer le tempo : le décalage, entre 60 et 160 à la minute, où les attaques se répètent le mieux.
local function tempo(powers: { number }): (number, number)
	local rises, mean = {}, 0
	for at = 2, #powers do
		rises[at - 1] = math.max(math.sqrt(powers[at]) - math.sqrt(powers[at - 1]), 0)
		mean += rises[at - 1] / (#powers - 1)
	end
	local best, bestScore, zero = 0, -math.huge, 0
	for _, rise in rises do
		zero += (rise - mean) ^ 2
	end
	for lag = math.ceil(60 / 160 / STEP), math.floor(1 / STEP) do
		local score = 0
		for at = 1, #rises - lag do
			score += (rises[at] - mean) * (rises[at + lag] - mean)
		end
		if score > bestScore then
			best, bestScore = lag, score
		end
	end
	return 60 / (best * STEP), bestScore / math.max(zero, 1e-12)
end

-- Cette méthode permet de mesurer un morceau.
local function measure(id: number): string
	local player = Instance.new("AudioPlayer")
	player.Asset = `rbxassetid://{id}`
	player.Parent = workspace
	local limit = os.clock() + 20
	while not player.IsReady and os.clock() < limit do
		task.wait(0.1)
	end
	if not player.IsReady then
		player:Destroy()
		return `{id} | NON CHARGÉ`
	end
	local powers, length = {}, player.TimeLength
	local group = math.round(RATE * STEP)
	for from = 0, length - 0.5, CHUNK do
		local to = math.min(from + CHUNK, length)
		local wave = player:GetWaveformAsync(NumberRange.new(from, to), math.floor((to - from) * RATE))
		for at = 1, #wave - group + 1, group do
			local sum = 0
			for index = at, at + group - 1 do
				sum += wave[index] ^ 2
			end
			table.insert(powers, sum / group)
		end
	end
	player:Destroy()
	if #powers == 0 then
		return `{id} | {length} s | ONDE VIDE`
	end
	local mean, loudest = level(powers, 1, #powers), 0
	for at = 1, #powers - 4 do
		loudest = math.max(loudest, level(powers, at, at + 4))
	end
	local slice, jump, before = math.round(2 / STEP), 0, nil
	for at = 1, #powers - slice, slice do
		local now = level(powers, at, at + slice - 1)
		-- Début et fin en fondu : un écart sous le quart de la moyenne ne s'entend pas comme un saut
		if before and math.max(before, now) > mean / 4 then
			jump = math.max(jump, math.abs(20 * math.log10(math.max(now, mean / 20) / math.max(before, mean / 20))))
		end
		before = now
	end
	local shape = {}
	for part = 0, 11 do
		local size = #powers / 12
		table.insert(
			shape,
			string.format("%.1f", level(powers, math.floor(part * size) + 1, math.floor((part + 1) * size)) / mean)
		)
	end
	local bpm, sure = tempo(powers)
	local quiet = 0
	while quiet < #powers and math.sqrt(powers[#powers - quiet]) < mean / 20 do
		quiet += 1
	end
	return string.format(
		"%d | %.0f s | moyen %.4f | fort %.3f | saut %.1f dB | %.0f bpm (%.2f) | fin muette %.1f s | %s",
		id,
		length,
		mean,
		loudest,
		jump,
		bpm,
		sure,
		quiet * STEP,
		table.concat(shape, " ")
	)
end

workspace:SetAttribute("MusicReport", "en cours")
local lines, following = {}, 0
for _ = 1, LANES do
	task.spawn(function()
		while following < #IDS do
			following += 1
			local id = IDS[following]
			local ok, line = pcall(measure, id)
			table.insert(lines, if ok then line else `{id} | ERREUR {line}`)
			workspace:SetAttribute("MusicReport", `{#lines}/{#IDS}\n{table.concat(lines, "\n")}`)
		end
	end)
end
return "mesure lancée"
