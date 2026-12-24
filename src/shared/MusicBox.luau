-- Quel morceau joue, et avec quelle force : un par zone, fondus, silences entre deux morceaux. Morceaux et durées : AudioMix.MUSIC.
-- Calme (`calm`) d'abord ; après assez de calme, un morceau entraînant (`lively`) si le joueur peint pour de bon. Jamais de morceau coupé pour en
-- changer : on ne choisit qu'à l'entrée d'une zone, ou au bout d'un silence.
-- Calcul pur, testé hors Roblox ; client/Audio le joue.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AudioMix = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("AudioMix"))

local MusicBox = {}

-- Roblox peut retirer un morceau sans prévenir : non chargé en `PATIENCE` secondes, il est écarté. Plus aucun dans la zone : silence, et on ne
-- regarde de nouveau qu'après `RETRY` secondes
local PATIENCE, RETRY = 10, 60

-- Cette méthode permet de préparer la musique lorsque le client démarre : rien ne joue avant la première zone.
-- `gains[nom]` : force de chaque morceau déjà entendu, de 0 à 1 ; `opened[zone]` : morceau entamé, à reprendre au retour ; `turns[zone .. humeur]` :
-- rang du dernier joué ; `missing[nom]` : morceaux écartés ; `eased` : secondes de calme entendues depuis le dernier entraînant ; `busy` : part du
-- temps passée à peindre, ces derniers instants.
function MusicBox.new()
	return {
		zone = nil :: string?,
		current = nil :: string?,
		gains = {} :: { [string]: number },
		opened = {} :: { [string]: { name: string, mood: string } },
		turns = {} :: { [string]: number },
		missing = {} :: { [string]: boolean },
		eased = 0,
		busy = 0,
		heading = nil :: string?,
		since = 0,
		rest = 0,
		waited = 0,
	}
end

-- Cette méthode permet de trouver le prochain morceau d'une humeur dans la zone, à tour de rôle, en sautant ceux qui sont écartés ; nil : aucun.
local function pick(box, mood: string)
	local list, key = AudioMix.MUSIC.ZONES[box.zone][mood], box.zone .. mood
	for step = 1, #list do
		local at = ((box.turns[key] or 0) + step - 1) % #list + 1
		if not box.missing[list[at]] then
			box.turns[key] = at
			return { name = list[at], mood = mood }
		end
	end
	return nil
end

-- Cette méthode permet de mettre un morceau de la zone : celui qu'on y avait entamé, là où il s'était arrêté, sinon un nouveau, de l'humeur du
-- moment. S'il n'en reste aucun, elle se tait un long moment.
local function start(box)
	local track = box.opened[box.zone]
	if not track or box.missing[track.name] then
		local wantsLively = box.eased >= AudioMix.MUSIC.ease and box.busy >= AudioMix.MUSIC.busy
		local mood, other = "calm", "lively"
		if wantsLively then
			mood, other = other, mood
		end
		track = pick(box, mood) or pick(box, other)
	end
	box.opened[box.zone], box.current, box.waited = track, track and track.name, 0
	if track then
		box.rest = 0
		box.gains[track.name] = box.gains[track.name] or 0
		return
	end
	box.rest = RETRY
	for _, list in AudioMix.MUSIC.ZONES[box.zone] do
		for _, name in list do
			box.missing[name] = nil
		end
	end
end

-- Cette méthode permet de noter qu'un morceau est arrivé au bout : un silence, puis un autre de la zone.
function MusicBox.ended(box, name: string)
	box.gains[name] = 0
	for zone, track in box.opened do
		if track.name == name then
			box.opened[zone] = nil
		end
	end
	if name == box.current then
		box.current, box.rest = nil, AudioMix.MUSIC.rest
	end
end

-- Cette méthode permet de changer de zone lorsque le joueur y est resté assez longtemps : un aller-retour au bord ne relance rien. Hors de
-- toute zone (le pont, un chemin), la musique d'avant continue.
local function follow(box, dt: number, zone: string?)
	if not zone or zone == box.zone or not AudioMix.MUSIC.ZONES[zone] then
		box.heading, box.since = nil, 0
		return
	end
	if zone ~= box.heading then
		box.heading, box.since = zone, 0
	end
	box.since += dt
	if box.zone == nil or box.since >= AudioMix.MUSIC.settle then
		box.zone, box.heading = zone, nil
		start(box)
	end
end

-- Cette méthode permet de faire avancer la musique à chaque image, dans `box.gains`. `isOn` : le joueur ne l'a pas coupée ; `isReady(nom)` : ce
-- morceau est chargé ; `isPainting` : le joueur peint une page en ce moment. Coupée, elle s'arrête où elle en est et reprend au même endroit.
function MusicBox.step(
	box,
	dt: number,
	zone: string?,
	isOn: boolean,
	isReady: (string) -> boolean,
	isPainting: boolean?
)
	box.busy += ((if isPainting then 1 else 0) - box.busy) * math.min(dt / AudioMix.MUSIC.habit, 1)
	follow(box, dt, zone)
	if isOn and box.zone and not box.current then
		box.rest -= dt
		if box.rest <= 0 then
			start(box)
		end
	end
	local current = box.current
	if isOn and current and not isReady(current) then
		box.waited += dt
		if box.waited > PATIENCE then
			box.missing[current] = true
			start(box)
		end
	end
	for name, gain in box.gains do
		if isOn and name == box.current then
			if isReady(name) then
				box.eased = if box.opened[box.zone].mood == "calm" then box.eased + dt else 0
				box.gains[name] = math.min(gain + dt / AudioMix.MUSIC.fade, 1)
			end
		else
			box.gains[name] = math.max(gain - dt / (if isOn then AudioMix.MUSIC.fade else AudioMix.MUSIC.hush), 0)
		end
	end
end

-- Cette méthode permet de connaître le volume du lecteur d'un morceau. Pendant un fondu, les deux forces se croisent sans creux au milieu.
function MusicBox.volume(name: string, gain: number): number
	return AudioMix.MUSIC.level / AudioMix.MUSIC.TRACKS[name].mean * math.sin(gain * math.pi / 2)
end

return table.freeze(MusicBox)
