-- La touche marquée M coupe la musique sur tous les claviers, et son étiquette dit la touche qui marche (#112).
return function(T, Loader)
	local fs = require("@lune/fs")

	-- Ce que rend GetStringForKeyCode en AZERTY, relevé sur le poste du bêta-testeur pour M et Semicolon ; le reste d'après la disposition
	local AZERTY =
		{ A = "Q", Q = "A", W = "Z", Z = "W", M = ",", Semicolon = "M", Comma = ";", Period = ":", Slash = "!" }
	local PLAIN = { Semicolon = ";", Comma = ",", Period = ".", Slash = "/" }

	-- Cette méthode permet de charger le module devant un clavier donné ; `nameOf` : ce qui est écrit sur une touche.
	local function plug(nameOf: (name: string) -> string)
		local loader = Loader.new({
			UserInputService = {
				GetStringForKeyCode = function(_, key)
					return nameOf(key.Name)
				end,
			},
		})
		return loader:require("src/client/Keys"), loader.Enum.KeyCode
	end

	T.describe("Touches", function()
		T.it("en QWERTY, M reste à sa place", function()
			local Keys, Key = plug(function(name)
				return PLAIN[name] or name
			end)
			local key, label = Keys.of("M")
			T.expect(key == Key.M and label == "M", `{key.Name}, « {label} »`)
		end)

		T.it("en AZERTY, c'est la touche marquée M, pas la virgule", function()
			local Keys, Key = plug(function(name)
				return AZERTY[name] or name
			end)
			local key, label = Keys.of("M")
			T.expect(key == Key.Semicolon and label == "M", `{key.Name}, « {label} »`)
			T.expect(Keys.of("A") == Key.Q and Keys.of("Z") == Key.W, "A et Z changent de place aussi")
			local place, written = Keys.at("Q")
			T.expect(place == Key.Q and written == "A", `à la place de Q : {place.Name}, « {written} »`)
		end)

		T.it("sans réponse du clavier, on garde M", function()
			local Keys, Key = plug(function()
				return ""
			end)
			local key, label = Keys.of("M")
			T.expect(key == Key.M and label == "M", `{key.Name}, « {label} »`)
		end)

		T.it("sur un clavier sans cette lettre, l'étiquette dit ce qui est écrit sur la touche", function()
			local Keys, Key = plug(function(name)
				return if name == "M" then "ь" else "?"
			end)
			local key, label = Keys.of("M")
			T.expect(key == Key.M and label == "ь", `{key.Name}, « {label} »`)
		end)

		T.it("aucune commande ne nomme directement A, Q, W, Z ni M", function()
			for _, file in fs.readDir("src/client") do
				if string.find(file, "%.luau$") and file ~= "Keys.luau" then
					local source = fs.readFile("src/client/" .. file)
					for letter in string.gmatch(source, "Key%.([AQWZM])%f[%W]") do
						T.expect(false, `{file} : Key.{letter}, passer par Keys.of("{letter}")`)
					end
					for letter in string.gmatch(source, "KeyCode%.([AQWZM])%f[%W]") do
						T.expect(false, `{file} : KeyCode.{letter}, passer par Keys.of("{letter}")`)
					end
				end
			end
		end)
	end)
end
