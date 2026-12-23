-- Niveau et densité des sons dans une partie Studio, à exécuter côté Client (MCP `execute_luau`). Mesure ce qui part vers la sortie, volume
-- général compris. `workspace.AudioReport:Invoke()` : niveau moyen (RMS), crête, et pour chaque son, combien de fois par minute.
-- `AudioReport:Invoke(true)` remet les compteurs à zéro après lecture.
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local folder = SoundService:WaitForChild("GameAudio")
local analyzer = Instance.new("AudioAnalyzer")
analyzer.SpectrumEnabled = false
analyzer.Parent = SoundService

local counts: { [string]: number } = {}
local since, frames, energy, loud, peak = os.clock(), 0, 0, 0, 0

for _, item in folder:GetDescendants() do
	if item:IsA("Wire") and item.TargetInstance and item.TargetInstance:IsA("AudioDeviceOutput") then
		local tap = Instance.new("Wire")
		tap.SourceInstance, tap.TargetInstance = item.SourceInstance, analyzer
		tap.Parent = analyzer
	elseif item:IsA("AudioPlayer") then
		item:GetPropertyChangedSignal("IsPlaying"):Connect(function()
			if item.IsPlaying then
				counts[item.Name] = (counts[item.Name] or 0) + 1
			end
		end)
	end
end

RunService.RenderStepped:Connect(function()
	local level = analyzer.RmsLevel
	frames += 1
	energy += level * level
	loud = math.max(loud, level)
	peak = math.max(peak, analyzer.PeakLevel)
end)

local report = Instance.new("BindableFunction")
report.Name = "AudioReport"
report.OnInvoke = function(reset: boolean?): string
	local minutes = (os.clock() - since) / 60
	local lines = {
		string.format(
			"%.1f min | RMS moyen %.4f, plus fort %.3f, crête %.3f",
			minutes,
			math.sqrt(energy / math.max(frames, 1)),
			loud,
			peak
		),
	}
	for name, count in counts do
		table.insert(lines, string.format("%s %.1f/min", name, count / minutes))
	end
	table.sort(lines)
	if reset then
		table.clear(counts)
		since, frames, energy, loud, peak = os.clock(), 0, 0, 0, 0
	end
	return table.concat(lines, "\n")
end
report.Parent = workspace
return "mesure lancée"
