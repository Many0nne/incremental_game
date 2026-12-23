-- Sons du prototype : uniquement ceux livrés avec Roblox, joués à des hauteurs différentes. Aucun fichier publié.
local SoundService = game:GetService("SoundService")

local VOICES = 4
local SOUNDS = {
	stroke = { asset = "rbxasset://sounds/action_jump_land.mp3", speed = 2.3, volume = 0.16 },
	pop = { asset = "rbxasset://sounds/volume_slider.ogg", speed = 1.15, volume = 0.5 },
	double = { asset = "rbxasset://sounds/volume_slider.ogg", speed = 1.9, volume = 0.8 },
	coin = { asset = "rbxasset://sounds/volume_slider.ogg", speed = 2.5, volume = 0.4 },
	splash = { asset = "rbxasset://sounds/impact_water.mp3", speed = 1.25, volume = 0.6 },
	cheer = { asset = "rbxasset://sounds/action_jump.mp3", speed = 1.7, volume = 0.7 },
	bass = { asset = "rbxasset://sounds/action_jump_land.mp3", speed = 0.5, volume = 1 },
	rise = { asset = "rbxasset://sounds/action_jump.mp3", speed = 1.25, volume = 0.7 },
	page = { asset = "rbxasset://sounds/action_swim.mp3", speed = 1.4, volume = 0.7 },
	buy = { asset = "rbxasset://sounds/impact_water.mp3", speed = 1.9, volume = 0.7 },
	deny = { asset = "rbxasset://sounds/action_jump_land.mp3", speed = 0.8, volume = 0.6 },
}

local Audio = {}
local pools = {}

-- Cette méthode permet de préparer les lecteurs et leur câblage vers la sortie lorsque le client démarre.
function Audio.start()
	local folder = Instance.new("Folder")
	folder.Name = "GameAudio"
	local output = Instance.new("AudioDeviceOutput")
	output.Parent = folder
	for name, sound in SOUNDS do
		local voices = {}
		for index = 1, VOICES do
			local player = Instance.new("AudioPlayer")
			player.Name = name
			player.Asset = sound.asset
			player.Volume = sound.volume
			player.Parent = folder
			local wire = Instance.new("Wire")
			wire.SourceInstance = player
			wire.TargetInstance = output
			wire.Parent = player
			voices[index] = player
		end
		pools[name] = { voices = voices, cursor = 0, speed = sound.speed, playedAt = 0 }
	end
	folder.Parent = SoundService
end

-- Cette méthode permet de jouer un son ; `pitch` monte la note. Deux sons identiques à moins de 40 ms n'en font qu'un.
function Audio.play(name: string, pitch: number?)
	local pool = pools[name]
	if not pool or os.clock() - pool.playedAt < 0.04 then
		return
	end
	pool.playedAt = os.clock()
	pool.cursor = pool.cursor % VOICES + 1
	local voice = pool.voices[pool.cursor]
	voice.PlaybackSpeed = pool.speed * (pitch or 1)
	voice.TimePosition = 0
	voice:Play()
end

return Audio
