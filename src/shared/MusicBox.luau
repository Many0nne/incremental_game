-- Quel morceau joue, et avec quelle force : un par zone, fondus, silences entre deux morceaux. Morceaux et durées : AudioMix.MUSIC.
-- Calcul pur, testé hors Roblox ; client/Audio le joue.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AudioMix = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("AudioMix"))

local MusicBox = {}

-- Roblox peut retirer un morceau sans prévenir : non chargé en `PATIENCE` secondes, il est écarté. Plus aucun dans la zone : silence, et on ne
-- regarde de nouveau qu'après `RETRY` secondes
local PATIENCE, RETRY = 10, 60

-- Cette méthode permet de préparer la musique lorsque le client démarre : rien ne joue avant la première zone.
-- `gains[nom]` : force de chaque morceau déjà entendu, de 0 à 1 ; `turns[zone]` : rang du morceau où en est chaque zone ;
-- `missing[nom]` : morceaux écartés.
function MusicBox.new()
	return {
		zone = nil :: string?,
		current = nil :: string?,
		gains = {} :: { [string]: number },
		turns = {} :: { [string]: number },
		missing = {} :: { [string]: boolean },
		heading = nil :: string?,
		since = 0,
		rest = 0,
		waited = 0,
	}
end

-- Cette méthode permet de mettre le morceau de la zone, là où il s'était arrêté, en sautant ceux qui sont écartés ; s'il n'en reste aucun, elle se
-- tait un long moment.
local function start(box)
	local list = AudioMix.MUSIC.ZONES[box.zone]
	local turn = box.turns[box.zone] or 1
	box.current, box.waited = nil, 0
	for step = 0, #list - 1 do
		local at = (turn + step - 1) % #list + 1
		if not box.missing[list[at]] then
			box.turns[box.zone], box.current, box.rest = at, list[at], 0
			box.gains[list[at]] = box.gains[list[at]] or 0
			return
		end
	end
	box.rest = RETRY
	for _, name in list do
		box.missing[name] = nil
	end
end

-- Cette méthode permet de noter qu'un morceau est arrivé au bout : un silence, puis le suivant de la zone.
function MusicBox.ended(box, name: string)
	box.gains[name] = 0
	if name == box.current then
		local list = AudioMix.MUSIC.ZONES[box.zone]
		box.turns[box.zone] = (box.turns[box.zone] or 1) % #list + 1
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
-- morceau est chargé. Coupée, elle s'arrête où elle en est et reprend au même endroit.
function MusicBox.step(box, dt: number, zone: string?, isOn: boolean, isReady: (string) -> boolean)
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
