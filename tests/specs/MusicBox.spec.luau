-- La musique : une ambiance par zone, des fondus sans à-coup, des silences, et le bouton qui la coupe.
return function(T, Loader)
	local Stage = require("../lib/Stage")
	local loader = Loader.new()
	local AudioMix = loader:require("src/shared/AudioMix")
	local Layout = loader:require("src/shared/Layout")
	local MusicBox = loader:require("src/shared/MusicBox")
	local Zones = loader:require("src/shared/Zones")
	local MUSIC = AudioMix.MUSIC
	local FRAME = 1 / 60

	-- Cette méthode permet de faire passer le temps dans une zone ; `ready` : les morceaux se chargent ; `paints` : le joueur peint. Renvoie le plus
	-- grand saut de force vu.
	local function pass(box, seconds: number, zone: string?, isOn: boolean?, ready: boolean?, paints: boolean?): number
		local jump = 0
		for _ = 1, math.round(seconds / FRAME) do
			local before = table.clone(box.gains)
			MusicBox.step(box, FRAME, zone, isOn ~= false, function()
				return ready ~= false
			end, paints)
			for name, gain in box.gains do
				jump = math.max(jump, math.abs(gain - (before[name] or 0)))
			end
		end
		return jump
	end

	-- Cette méthode permet de trouver deux zones voisines qui n'ont pas le même premier morceau.
	local function twoZones(): (string, string)
		for zone, list in MUSIC.ZONES do
			if zone ~= "downtown" and list.calm[1] ~= MUSIC.ZONES.downtown.calm[1] then
				return "downtown", zone
			end
		end
		error("toutes les zones ont le même morceau")
	end

	T.describe("Musique", function()
		T.it("chaque zone du monde a ses morceaux, tous servent, et tous restent sous les sons", function()
			local used = {}
			for zone in Layout.ZONES do
				for _, mood in { "calm", "lively" } do
					local list = (MUSIC.ZONES[zone] or {})[mood] or {}
					T.expect(
						#list >= 2 and list[1] ~= list[2],
						`{zone}, {mood} : deux morceaux au moins, à tour de rôle`
					)
				end
			end
			for zone, moods in MUSIC.ZONES do
				T.expect(Layout.ZONES[zone] ~= nil, zone)
				for mood, list in moods do
					T.expect(mood == "calm" or mood == "lively", `{zone} : {mood}`)
					for _, name in list do
						T.expect(MUSIC.TRACKS[name] ~= nil, name)
						-- Une zone en chantier emprunte, en attendant ses morceaux à elle
						if not Zones.isComing(zone) then
							T.expect(used[name] == nil, `« {name} » sert deux fois`)
							used[name] = true
						end
					end
				end
			end
			for name in MUSIC.TRACKS do
				T.expect(used[name] ~= nil, `« {name} » ne sert à rien`)
				local volume = MusicBox.volume(name, 1)
				T.expect(volume > 0 and volume <= 1, `{name} : volume {volume}`)
			end
			for name, sound in AudioMix.SOUNDS do
				T.expect(MUSIC.level < sound.level, name)
			end
		end)

		T.it("la première zone lance son morceau, qui monte en deux secondes sans à-coup", function()
			local box = MusicBox.new()
			pass(box, 1, nil)
			T.expectEqual(box.current, nil, "pas encore de personnage : rien")
			local jump = pass(box, 1, "downtown")
			local name = MUSIC.ZONES.downtown.calm[1]
			T.expectEqual(box.current, name)
			T.expectNear(box.gains[name], 0.5, 0.02)
			pass(box, 1.1, "downtown")
			T.expectEqual(box.gains[name], 1)
			T.expect(jump <= FRAME / MUSIC.fade + 1e-6, `saut de {jump}`)
		end)

		T.it(
			"un KO loin de l'atelier : elle continue pendant la chute et la réapparition, puis passe en fondu à celle de la ville",
			function()
				local _, there = twoZones()
				local old, new = MUSIC.ZONES[there].calm[1], MUSIC.ZONES.downtown.calm[1]
				-- Secondes sans personnage : aucune pour un KO, deux pour une vraie mort
				for _, gone in { 0, 2 } do
					local box = MusicBox.new()
					pass(box, 5, there)
					local jump = pass(box, 1.7, there)
					jump = math.max(jump, pass(box, gone, nil))
					T.expectEqual(box.gains[old], 1, "la chute ne la coupe pas")
					for _ = 1, 60 * (MUSIC.settle + MUSIC.fade + 1) do
						jump = math.max(jump, pass(box, FRAME, "downtown"))
						-- Les deux forces se croisent : jamais de trou
						local power = MusicBox.volume(old, box.gains[old]) / MusicBox.volume(old, 1)
						local other = MusicBox.volume(new, box.gains[new] or 0) / MusicBox.volume(new, 1)
						T.expect(power ^ 2 + other ^ 2 > 0.98, `trou : {power}, {other}`)
					end
					T.expect(jump <= FRAME / MUSIC.fade + 1e-6, `saut de {jump}`)
					T.expectEqual(box.current, new)
				end
			end
		)

		T.it("changer de zone croise les deux morceaux ; un aller-retour au bord ne change rien", function()
			local here, there = twoZones()
			local old, new = MUSIC.ZONES[here].calm[1], MUSIC.ZONES[there].calm[1]
			local box = MusicBox.new()
			pass(box, 5, here)
			for _ = 1, 10 do
				pass(box, MUSIC.settle - 0.5, there)
				pass(box, 0.5, here)
			end
			T.expectEqual(box.current, old)
			T.expectEqual(box.gains[old], 1)
			local jump = pass(box, MUSIC.settle + 1, there)
			T.expectEqual(box.current, new)
			T.expectNear(box.gains[old], 0.5, 0.03)
			T.expectNear(box.gains[new], 0.5, 0.03)
			T.expect(jump <= FRAME / MUSIC.fade + 1e-6, `saut de {jump}`)
			pass(box, 2, there)
			T.expectEqual(box.gains[old], 0)
			T.expectEqual(box.gains[new], 1)
			-- Le pont n'est la zone de personne
			pass(box, 20, nil)
			T.expectEqual(box.current, new)
		end)

		T.it(
			"en se promenant : un silence au bout d'un morceau, puis l'autre calme de la ville, jamais un entraînant",
			function()
				local box = MusicBox.new()
				local list = MUSIC.ZONES.downtown.calm
				pass(box, 5, "downtown")
				MusicBox.ended(box, list[1])
				pass(box, MUSIC.rest - 0.5, "downtown")
				T.expectEqual(box.current, nil)
				T.expectEqual(box.gains[list[1]], 0)
				pass(box, 1, "downtown")
				T.expectEqual(box.current, list[2])
				MusicBox.ended(box, list[2])
				pass(box, MUSIC.rest + 0.5, "downtown")
				T.expectEqual(box.current, list[2 % #list + 1])
			end
		)

		T.it("en peignant, calme et entraînant alternent, et les quatre morceaux de la zone passent", function()
			for zone, moods in MUSIC.ZONES do
				local box = MusicBox.new()
				local expected = { moods.calm[1], moods.lively[1], moods.calm[2], moods.lively[2], moods.calm[1] }
				for turn, name in expected do
					pass(box, MUSIC.ease + 5, zone, true, true, true)
					T.expectEqual(box.current, name, `{zone}, morceau {turn}`)
					MusicBox.ended(box, name)
					pass(box, MUSIC.rest + 0.1, zone, true, true, true)
				end
			end
		end)

		T.it("peindre ou s'arrêter ne coupe jamais le morceau en cours", function()
			local box = MusicBox.new()
			pass(box, 5, "downtown")
			local name = box.current
			for _ = 1, 4 do
				local jump = pass(box, 40, "downtown", true, true, true)
				jump = math.max(jump, pass(box, 40, "downtown"))
				T.expectEqual(box.current, name)
				T.expectEqual(box.gains[name], 1)
				T.expectEqual(jump, 0)
			end
		end)

		T.it(
			"un coup de pinceau par-ci par-là n'appelle pas un entraînant ; peindre et marcher tour à tour, si",
			function()
				-- Cette méthode permet de savoir si le deuxième morceau est entraînant ; `on`, `off` : secondes à peindre, puis à marcher, en boucle
				local function second(on: number, off: number): boolean
					local box, clock = MusicBox.new(), 0
					local function live(seconds: number)
						for _ = 1, math.round(seconds / FRAME) do
							clock += FRAME
							pass(box, FRAME, "downtown", true, true, clock % (on + off) < on)
						end
					end
					live(90)
					MusicBox.ended(box, box.current)
					live(MUSIC.rest + 1)
					return table.find(MUSIC.ZONES.downtown.lively, box.current) ~= nil
				end
				T.expect(not second(0, 5), "il se promène")
				T.expect(not second(2, 10), "un coup au passage")
				T.expect(second(4, 3), "il peint, il marche")
				T.expect(second(5, 0), "il ne fait que peindre")
			end
		)

		T.it(
			"d'une zone à l'autre en peignant : assez de calme avant chaque entraînant, et chacune reprend le morceau entamé",
			function()
				local box = MusicBox.new()
				local town, docks = MUSIC.ZONES.downtown, MUSIC.ZONES.docks
				pass(box, MUSIC.ease + 1, "downtown", true, true, true)
				T.expectEqual(box.current, town.calm[1])
				pass(box, 60, "docks", true, true, true)
				T.expectEqual(box.current, docks.lively[1], "assez de calme, et il peint")
				pass(box, 15, "fair", true, true, true)
				T.expectEqual(box.current, MUSIC.ZONES.fair.calm[1], "un entraînant vient de jouer")
				pass(box, 15, "hill", true, true, true)
				T.expectEqual(box.current, MUSIC.ZONES.hill.calm[1], "trop peu de calme depuis")
				pass(box, 10, "docks")
				T.expectEqual(box.current, docks.lively[1], "entamé : il reprend")
				MusicBox.ended(box, docks.lively[1])
				pass(box, MUSIC.rest + 1, "docks")
				T.expectEqual(box.current, docks.calm[1])
			end
		)

		T.it("les entraînants d'une zone retirés par Roblox : le calme prend leur tour, sans long silence", function()
			local box = MusicBox.new()
			local calm = MUSIC.ZONES.downtown.calm
			local function play(seconds: number)
				for _ = 1, math.round(seconds / FRAME) do
					MusicBox.step(box, FRAME, "downtown", true, function(name)
						return table.find(calm, name) ~= nil
					end, true)
				end
			end
			play(MUSIC.ease + 1)
			MusicBox.ended(box, calm[1])
			play(MUSIC.rest + 2 * 10 + 3)
			T.expectEqual(box.current, calm[2])
			T.expectEqual(box.gains[calm[2]], 1)
		end)

		T.it("coupée, elle se tait vite et ne charge rien ; remise, elle reprend le même morceau", function()
			local box = MusicBox.new()
			pass(box, 5, "downtown")
			local name = box.current
			pass(box, MUSIC.hush + 0.05, "downtown", false)
			T.expectEqual(box.gains[name], 0)
			pass(box, 60, "downtown", false)
			T.expectEqual(box.current, name)
			pass(box, MUSIC.fade + 0.1, "downtown")
			T.expectEqual(box.gains[name], 1)
		end)

		T.it("un morceau retiré par Roblox est sauté, et l'autre calme joue seul", function()
			local box = MusicBox.new()
			local list = MUSIC.ZONES.downtown.calm
			local function play(seconds: number)
				for _ = 1, math.round(seconds / FRAME) do
					MusicBox.step(box, FRAME, "downtown", true, function(name)
						return name ~= list[1]
					end)
				end
			end
			play(9)
			T.expectEqual(box.gains[list[1]], 0, "rien ne monte tant qu'il n'est pas chargé")
			play(4)
			T.expectEqual(box.gains[list[2]], 1)
			MusicBox.ended(box, list[2])
			play(MUSIC.rest + 3)
			T.expect(box.current ~= list[1], "on ne l'attend pas une deuxième fois")
			T.expectEqual(box.gains[box.current], 1)
		end)

		T.it("tous retirés : silence, sans erreur, et on ne regarde qu'une fois par minute", function()
			local box = MusicBox.new()
			local list = MUSIC.ZONES.downtown.calm
			local asked, silent = 0, 0
			for _ = 1, 600 / FRAME do
				MusicBox.step(box, FRAME, "downtown", true, function()
					asked += 1
					return false
				end)
				silent += if box.current then 0 else FRAME
				for name, gain in box.gains do
					T.expectEqual(gain, 0, name)
				end
			end
			T.expect(silent > 600 * 60 / (60 + 10 * 2 * #list) - 61, `{silent} s de silence sur 600`)
			-- S'ils reviennent, la musique aussi
			pass(box, 75, "downtown")
			T.expectEqual(box.gains[box.current], 1)
		end)
	end)

	T.describe("Bouton de la musique", function()
		-- Cette méthode permet de monter le bouton d'un joueur ; renvoie la vue, le bouton, le joueur et ce qui a été envoyé.
		local function setup(attributes: { [string]: any })
			local stage: any = Stage.new(attributes, 1280, 720, {})
			local MusicView = stage.loader:require("src/client/MusicView")
			local root, sent = Stage.instance("Frame"), {}
			MusicView.start(root, function(isOff: boolean)
				table.insert(sent, isOff)
			end)
			MusicView.layout(12, 200, 50, "M")
			MusicView.step(FRAME, false)
			return MusicView, root:FindFirstChild("MusicButton"), stage.player, sent
		end

		T.it("elle joue d'office ; un appui la coupe, et le choix part une fois confirmé une seule fois", function()
			local view, button, player, sent = setup({ MusicOff = false })
			T.expect(view.isOn())
			button.Activated.fire()
			T.expect(not view.isOn(), "tout de suite, sans attendre le serveur")
			view.step(FRAME, false)
			view.step(FRAME, false)
			T.expectEqual(#sent, 1)
			T.expectEqual(sent[1], true)
			player:SetAttribute("MusicOff", true)
			view.step(5, false)
			T.expectEqual(#sent, 1)
		end)

		T.it("la sauvegarde la garde coupée ; un choix fait avant qu'elle arrive l'emporte", function()
			T.expect(not setup({ MusicOff = true }).isOn())
			local view, _, player, sent = setup({})
			T.expect(view.isOn())
			view.toggle()
			view.step(FRAME, false)
			T.expectEqual(#sent, 0, "nulle part où le noter")
			player:SetAttribute("MusicOff", false)
			view.step(FRAME, false)
			T.expect(not view.isOn())
			T.expectEqual(sent[1], true)
		end)
	end)

	T.describe("Musique dans la sauvegarde", function()
		T.it("un ancien joueur l'entend, une valeur abîmée aussi, et seul un vrai choix la coupe", function()
			local SaveFormat = loader:require("src/server/SaveFormat")
			T.expectEqual(SaveFormat.read({}).isMusicOff, false)
			T.expectEqual(SaveFormat.read({ version = 1, coins = 50 }).isMusicOff, false)
			T.expectEqual(SaveFormat.read({ version = 3, musicOff = "yes" }).isMusicOff, false)
			T.expectEqual(SaveFormat.read({ version = 3, musicOff = true }).isMusicOff, true)
		end)

		T.it(
			"la demande du client ne passe que si c'est un oui ou un non, et revient après un aller-retour",
			function()
				local SaveFormat = loader:require("src/server/SaveFormat")
				local Sim = loader:require("src/server/Sim")
				local sim = Sim.new(function()
					return 0.5
				end)
				local state = sim:addPlayer(1)
				sim:request(1, "music", "oui")
				T.expect(not state.isMusicOff)
				T.expectEqual(sim:request(1, "music", true), true)
				local progress = SaveFormat.read(SaveFormat.write(select(2, SaveFormat.read({})), state))
				T.expectEqual(progress.isMusicOff, true)
			end
		)
	end)
end
