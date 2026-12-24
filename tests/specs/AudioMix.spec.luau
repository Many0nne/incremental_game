local fs = require("@lune/fs")

return function(T, Loader)
	local AudioMix = Loader.new():require("src/shared/AudioMix")

	-- Cette méthode permet de lire tout le code du client, dossiers compris.
	local function sources(path: string, found: { string }): { string }
		for _, name in fs.readDir(path) do
			local child = `{path}/{name}`
			if fs.isDir(child) then
				sources(child, found)
			else
				table.insert(found, fs.readFile(child))
			end
		end
		return found
	end

	-- Cette méthode permet de compter les sons entendus quand `names` sont demandés à tour de rôle, `rate` fois par seconde.
	local function heard(names: { string }, rate: number, seconds: number): (number, number)
		local memory, count, quietest = AudioMix.memory(), 0, 1
		for index = 0, math.floor(rate * seconds) do
			local gain = AudioMix.admit(memory, names[index % #names + 1], 100 + index / rate)
			if gain then
				count += 1
				quietest = math.min(quietest, gain)
			end
		end
		return count, quietest
	end

	T.describe("Sons", function()
		T.it("tout son demandé par le client existe, et chaque son sert", function()
			local used = {}
			for _, source in sources("src/client", {}) do
				for name in string.gmatch(source, 'Audio%.play%(%s*"(%a+)"') do
					used[name] = true
				end
				for name in string.gmatch(source, 'sound = "(%a+)"') do
					used[name] = true
				end
			end
			used.double = true
			for name in used do
				T.expect(AudioMix.SOUNDS[name] ~= nil, `« {name} » n'existe pas`)
			end
			for name in AudioMix.SOUNDS do
				T.expect(used[name] ~= nil, `« {name} » ne sert à rien`)
			end
		end)

		T.it("un son fréquent est toujours plus discret qu'un moment rare", function()
			local often, rare = 0, math.huge
			for name, sound in AudioMix.SOUNDS do
				T.expect(AudioMix.volume(sound) > 0 and AudioMix.volume(sound) <= 1, name)
				if sound.often then
					often = math.max(often, sound.level)
				elseif name ~= "swish" then
					rare = math.min(rare, sound.level)
				end
			end
			T.expect(often <= rare, `{often} contre {rare}`)
		end)

		T.it(
			"une équipe forte ne fait pas de mitraille : 3 sons fréquents par seconde au plus, et ils baissent",
			function()
				local names = { "pop", "double", "coin", "rise", "splash", "bass" }
				local count, quietest = heard(names, 20, 10)
				T.expect(count <= 10 * AudioMix.CROWD_PER_SECOND + AudioMix.CROWD + 1, `{count} sons en 10 s`)
				T.expect(quietest < 0.7, `{quietest}`)
				-- Un débutant, lui, entend tout
				T.expectEqual((heard({ "pop" }, 1, 10)), 11)
			end
		)

		T.it("un moment rare passe toujours, même en pleine mitraille", function()
			local memory = AudioMix.memory()
			for index = 1, 60 do
				AudioMix.admit(memory, "pop", 100 + index * 0.05)
			end
			T.expectEqual(AudioMix.admit(memory, "cheer", 103), 1)
			T.expectEqual(AudioMix.admit(memory, "cheer", 103.1), nil, "mais pas deux fois d'affilée")
			T.expectEqual(AudioMix.admit(memory, "inconnu", 104), nil)
		end)

		T.it("la hauteur reste naturelle", function()
			T.expectEqual(AudioMix.pitch(nil), 1)
			T.expectEqual(AudioMix.pitch(0.5), AudioMix.LOWEST)
			T.expectEqual(AudioMix.pitch(2.4), AudioMix.HIGHEST)
		end)
	end)
end
