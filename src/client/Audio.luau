-- Joue les sons et la musique du jeu. Fichiers, niveaux et densité : AudioMix, et docs/design/sons.md ; quel morceau, quand : MusicBox.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioMix = require(Shared:WaitForChild("AudioMix"))
local MusicBox = require(Shared:WaitForChild("MusicBox"))

-- Un même son peut se chevaucher autant de fois
local VOICES = 3

local Audio = {}
local pools = {}
local memory = AudioMix.memory()
local water: AudioPlayer
local flow, wasPouring = 0, false
local output: AudioFader
local box = MusicBox.new()
-- [nom] = lecteur d'un morceau, créé la première fois qu'il sert : les autres ne se chargent pas pour rien
local tracks: { [string]: { player: AudioPlayer, isPlaying: boolean } } = {}

-- Cette méthode permet de relier deux objets audio.
local function wire(from: Instance, to: Instance)
	local link = Instance.new("Wire")
	link.SourceInstance, link.TargetInstance = from, to
	link.Parent = from
end

-- Cette méthode permet de préparer un lecteur branché sur le volume général.
local function newPlayer(name: string, id: number, master: AudioFader): AudioPlayer
	local player = Instance.new("AudioPlayer")
	player.Name = name
	player.Asset = `rbxassetid://{id}`
	player.Parent = master.Parent
	wire(player, master)
	return player
end

-- Cette méthode permet de préparer les lecteurs et leur câblage vers la sortie lorsque le client démarre.
function Audio.start()
	local folder = Instance.new("Folder")
	folder.Name = "GameAudio"
	local device = Instance.new("AudioDeviceOutput")
	device.Parent = folder
	local master = Instance.new("AudioFader")
	master.Name = "Master"
	master.Volume = AudioMix.MASTER
	master.Parent = folder
	wire(master, device)
	output = master
	for name, sound in AudioMix.SOUNDS do
		local voices = {}
		for index = 1, VOICES do
			voices[index] = newPlayer(name, sound.id, master)
		end
		pools[name] = { voices = voices, cursor = 0, volume = AudioMix.volume(sound) }
	end
	water = newPlayer("pour", AudioMix.POUR.id, master)
	water.Looping = true
	water.Volume = 0
	folder.Parent = SoundService
end

-- Cette méthode permet de jouer un son ; `pitch` monte la note. Trop de sons fréquents à la fois : il baisse, puis se tait.
function Audio.play(name: string, pitch: number?)
	local pool = pools[name]
	local gain = pool and AudioMix.admit(memory, name, os.clock())
	if not gain then
		return
	end
	pool.cursor = pool.cursor % VOICES + 1
	local voice = pool.voices[pool.cursor]
	voice.PlaybackSpeed = AudioMix.pitch(pitch)
	voice.Volume = pool.volume * gain
	voice.TimePosition = 0
	voice:Play()
end

-- Cette méthode permet de faire couler l'encre à l'oreille, à chaque image ; `left` : part des pots encore pleine, nil si le joueur ne
-- verse pas. Le son monte un peu à mesure que la cuve se remplit, et s'arrête net avec l'encre.
function Audio.pour(dt: number, left: number?)
	local settings = AudioMix.POUR
	if left and not wasPouring then
		water.TimePosition = 0
		water:Play()
	end
	wasPouring = left ~= nil
	flow = if left then math.min(flow + dt / settings.rise, 1) else math.max(flow - dt / settings.fall, 0)
	water.Volume = AudioMix.volume(settings) * flow
	if left then
		water.PlaybackSpeed = 1.25 - 0.25 * math.clamp(left, 0, 1)
	elseif flow == 0 and water.IsPlaying then
		water:Stop()
	end
end

-- Cette méthode permet d'obtenir le lecteur d'un morceau ; son fichier commence à se charger au premier appel.
local function trackOf(name: string)
	local track = tracks[name]
	if not track then
		track = { player = newPlayer("music_" .. name, AudioMix.MUSIC.TRACKS[name].id, output), isPlaying = false }
		track.player.Volume = 0
		track.player.Ended:Connect(function()
			track.isPlaying = false
			track.player.TimePosition = 0
			MusicBox.ended(box, name)
		end)
		tracks[name] = track
	end
	return track
end

-- Cette méthode permet de savoir si un morceau est chargé.
local function isReady(name: string): boolean
	return trackOf(name).player.IsReady
end

-- Cette méthode permet de faire vivre la musique à chaque image ; `zone` : celle du joueur (Layout.zoneAt), `isOn` : il ne l'a pas coupée ;
-- `isPainting` : il peint une page.
function Audio.music(dt: number, zone: string?, isOn: boolean, isPainting: boolean)
	MusicBox.step(box, dt, zone, isOn, isReady, isPainting)
	for name, gain in box.gains do
		-- Coupée depuis le début : aucun fichier à charger
		local track = if gain > 0 then trackOf(name) else tracks[name]
		if track then
			track.player.Volume = MusicBox.volume(name, gain)
			-- Notre propre témoin : `IsPlaying` retombe avant l'annonce de la fin, et le morceau repartirait aussitôt
			if gain > 0 and not track.isPlaying then
				track.isPlaying = true
				track.player:Play()
			elseif gain == 0 and track.isPlaying then
				track.isPlaying = false
				track.player:Stop()
			end
		end
	end
end

return Audio
