-- Le toit d'une boutique s'efface quand il cacherait le joueur ou la salle, revient quand il sort, et ne clignote jamais (#113).
return function(T, Loader)
	local roblox = require("@lune/roblox")
	local V = roblox.Vector3.new
	local STEP = 1 / 60

	-- Une pièce de toit : ce que RoofView règle, et rien d'autre.
	local function newItem(class: string, name: string)
		return {
			Name = name,
			LocalTransparencyModifier = 0,
			TextTransparency = 0,
			IsA = function(_, wanted)
				return wanted == class
			end,
		}
	end

	-- Cette méthode permet d'installer un toit chez le joueur ; renvoie de quoi le placer, avancer le temps, et lire le toit. `shop` : sa boutique.
	local function setup(shop: string)
		local camera = { CFrame = roblox.CFrame.new(0, 0, 0) }
		local slope, line, words =
			newItem("BasePart", "Slope"), newItem("BasePart", "Edge"), newItem("TextLabel", "Label")
		local model = {
			DescendantAdded = { Connect = function() end },
			GetAttribute = function()
				return shop
			end,
			GetDescendants = function()
				return { slope, line, words }
			end,
		}
		local signal = { Connect = function() end }
		local loader = Loader.new({
			CollectionService = {
				GetInstanceAddedSignal = function()
					return signal
				end,
				GetInstanceRemovedSignal = function()
					return signal
				end,
				GetTagged = function()
					return { model }
				end,
			},
		}, { workspace = { CurrentCamera = camera } })
		local Roofs, RoofView = loader:require("src/shared/Roofs"), loader:require("src/client/RoofView")
		local frame = loader:require("src/shared/Shelves").frame(shop)
		RoofView.start()
		-- Cette méthode permet de vivre une image : le joueur en (x, z) dans le repère de la boutique, sa caméra à `back` studs vers +Z, à `up` du sol.
		local function step(x: number, z: number, back: number?, up: number?, isGone: boolean?)
			camera.CFrame = roblox.CFrame.new(frame * V(x, up or 16.5, z + (back or 24.5)))
			RoofView.step(STEP, if isGone then nil else frame * V(x, 3, z))
			return slope.LocalTransparencyModifier
		end
		return step, { slope = slope, line = line, words = words }, Roofs, frame
	end

	T.describe("Toits des boutiques", function()
		T.it("plein pour qui est dans la rue, effacé pour qui est dedans, à tous les zooms", function()
			for _, shop in { "art", "prize", "fossil", "wreck" } do
				local _, _, Roofs, frame = setup(shop)
				for _, zoom in { 8, 15, 27, 60 } do
					for _, tilt in { 0.15, 0.45, 0.9, 1.3 } do
						for turn = 0, 7 do
							local angle = turn * math.pi / 4
							local arm = V(
								math.sin(angle) * math.cos(tilt),
								math.sin(tilt),
								math.cos(angle) * math.cos(tilt)
							) * zoom
							for _, spot in { V(0, 3, 9), V(-11, 3, 0), V(11, 3, -6), V(0, 3, -6) } do
								T.expect(
									Roofs.isAway(shop, frame * (spot + arm), frame * spot, false),
									`{shop} : plein, dedans`
								)
							end
						end
						-- Dans la rue, face à la boutique : la caméra est derrière lui
						local eye = V(0, 3 + math.sin(tilt) * zoom, 22 + math.cos(tilt) * zoom)
						T.expect(
							not Roofs.isAway(shop, frame * eye, frame * V(0, 3, 22), true),
							`{shop} : effacé, de la rue`
						)
					end
				end
			end
		end)

		T.it(
			"s'efface aussi quand il passe entre la caméra et lui, ou qu'on regarde une étagère depuis le seuil",
			function()
				local _, _, Roofs, frame = setup("art")
				-- Derrière la boutique, la caméra par-dessus ; puis le long de son flanc, sans rien devant lui
				T.expect(
					Roofs.isAway("art", frame * V(0, 16.5, 9), frame * V(0, 3, -15.5), false),
					"derrière, il le cache"
				)
				T.expect(
					not Roofs.isAway("art", frame * V(18, 16.5, 24), frame * V(18, 3, 0), false),
					"le long du flanc"
				)
				T.expect(
					Roofs.isAway("art", frame * V(4, 6, 0), frame * V(0, 3, 15.4), false),
					"caméra à l'étagère"
				)
			end
		)

		T.it("un pas en avant, un pas en arrière sur le seuil : il ne clignote pas", function()
			for _, shop in { "art", "prize", "fossil", "wreck" } do
				local step, _, Roofs = setup(shop)
				local door = Roofs.BOX[shop].door
				for _ = 1, 60 do
					step(0, door + 6)
				end
				local changes, last = 0, step(0, door + 6)
				local way = 0
				for frame = 1, 600 do
					-- Une oscillation d'un stud et demi de part et d'autre du seuil, une fois par seconde
					local now = step(0, door + 1.5 * math.sin(frame / 60 * 2 * math.pi))
					local side = math.sign(now - last)
					if side ~= 0 and side ~= way then
						way, changes = side, changes + 1
					end
					last = now
				end
				T.expect(changes == 1 and last == 1, `{shop} : {changes} changements de sens, fini à {last}`)
			end
		end)

		T.it(
			"on entre et on ressort : parti avant de le cacher, revenu une seule fois, sans saut d'une image à l'autre",
			function()
				for _, shop in { "art", "prize", "fossil", "wreck" } do
					-- La marche du jeu, puis avec les bottes-fusées
					for _, speed in { 20, 28 } do
						local step, items, Roofs, frame = setup(shop)
						local z, last, biggest, turns, way = 26, 0, 0, 0, 0
						for _ = 1, 30 do
							step(0, z)
						end
						T.expect(
							last == 0 and items.slope.LocalTransparencyModifier == 0,
							`{shop} : pas plein de la rue`
						)
						for index = 1, 60 * 6 do
							z = if index < 180 then math.max(z - speed * STEP, -5) else math.min(z + speed * STEP, 60)
							local now = step(0, z)
							local side = math.sign(now - last)
							if side ~= 0 and side ~= way then
								way, turns = side, turns + 1
							end
							biggest, last = math.max(biggest, math.abs(now - last)), now
							-- Entre la caméra et sa tête, le toit doit être presque parti
							local eye, head = frame * V(0, 16.5, z + 24.5), frame * V(0, 3, z)
							if
								index < 180
								and z < Roofs.BOX[shop].door - 6
								and Roofs.isAway(shop, eye, head, false)
							then
								T.expect(now > 0.9, `{shop} à {speed} : encore à {now} en {z}`)
							end
						end
						T.expect(turns == 2, `{shop} : {turns} changements de sens`)
						T.expect(last == 0, `{shop} : pas revenu ({last})`)
						T.expect(biggest < 0.2, `{shop} : un saut de {biggest} en une image`)
					end
				end
			end
		)

		T.it("un toit chargé avant que le joueur ait un corps s'efface quand il apparaît dedans", function()
			local step = setup("art")
			step(0, 0, nil, nil, true)
			T.expect(step(0, 0) == 1, "resté plein au-dessus de lui")
		end)

		T.it("mort dans la boutique, le toit reste comme il était ; il efface traits et texte avec lui", function()
			local step, items = setup("art")
			local last
			for _ = 1, 40 do
				last = step(0, 0)
			end
			T.expect(last == 1, "pas effacé")
			for _ = 1, 60 do
				last = step(0, 40, nil, nil, true)
			end
			T.expect(last == 1, "revenu pendant qu'il n'a plus de corps")
			T.expect(
				items.line.LocalTransparencyModifier == 1 and items.words.TextTransparency == 1,
				"traits ou texte restés"
			)
		end)
	end)
end
