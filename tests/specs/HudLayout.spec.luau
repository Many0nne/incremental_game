return function(T, Loader)
	local HudLayout = Loader.new():require("src/shared/HudLayout")

	-- Cette méthode permet de calculer l'échelle de l'interface comme le fait Hud.
	local function scaleOf(width: number, height: number): number
		return math.clamp(math.min(height / 720, width / 1060), 0.58, 1.25)
	end

	-- Écrans relevés au simulateur de Studio : largeur et hauteur hors encoche, puis début et largeur de la place libre du bandeau. Les
	-- boutons de Roblox en prennent 208 px à gauche, sur tous les appareils
	local SCREENS = {
		{ name = "Galaxy A06", 705, 338, 208, 497 },
		{ name = "iPhone 7", 666, 374, 208, 458 },
		{ name = "iPad 9", 1080, 810, 208, 872 },
		{ name = "PC", 1920, 1080, 208, 1712 },
		{ name = "fenêtre très large", 1530, 548, 208, 1322 },
	}

	T.describe("Encre et pièces dans le bandeau de Roblox", function()
		T.it("tiennent sur une ligne, sans se toucher ni sortir de la place libre", function()
			for _, screen in SCREENS do
				local free = { x = screen[3], width = screen[4], height = 58 }
				local band = HudLayout.band(free, screen[1], scaleOf(screen[1], screen[2]))
				T.expect(not band.isBelow, screen.name)
				T.expect(band.ink.x >= -0.01, `{screen.name} : l'encre sort à gauche`)
				T.expect(band.coins.x >= band.ink.x + band.ink.width, `{screen.name} : les pièces touchent l'encre`)
				local last = band.coins.x + band.coins.width
				T.expect(last <= free.width + 0.01, `{screen.name} : dépasse à droite ({last} sur {free.width})`)
				-- Le compte d'encre fait 34 unités dans une image de 440 de large
				local text = 34 * band.ink.width / HudLayout.INK_WIDE
				T.expect(text >= 15, `{screen.name} : compte d'encre de {text} px`)
			end
		end)

		T.it("la traînée garde ses proportions et ne sort pas par le haut de l'écran", function()
			for _, screen in SCREENS do
				local band = HudLayout.band(
					{ x = screen[3], width = screen[4], height = 58 },
					screen[1],
					scaleOf(screen[1], screen[2])
				)
				T.expectNear(band.tall / band.ink.width, HudLayout.INK_TALL / HudLayout.INK_WIDE, 0.001)
				-- Sa marge vide peut dépasser en haut, pas la traînée
				local body = band.top + band.tall * HudLayout.INK_TOP / HudLayout.INK_TALL
				T.expect(body >= 1.9, `{screen.name} : traînée à {body} px du haut`)
				-- Elle déborde sous le bandeau de moins d'un tiers de sa hauteur : l'horizon reste libre
				local bottom = body + band.tall * HudLayout.INK_BODY / HudLayout.INK_TALL
				T.expect(bottom <= 58 + 24, `{screen.name} : traînée jusqu'à {bottom} px`)
			end
		end)

		T.it("sur un Galaxy A06, la traînée tient tout entière dans le bandeau", function()
			local band = HudLayout.band({ x = 208, width = 497, height = 58 }, 705, scaleOf(705, 338))
			local body = band.top + band.tall * HudLayout.INK_TOP / HudLayout.INK_TALL
			T.expect(body + band.tall * HudLayout.INK_BODY / HudLayout.INK_TALL <= 58, "elle dépasse du bandeau")
			T.expect(band.ink.width >= 250, `{band.ink.width} px de large`)
		end)

		T.it("l'encre et les pièces sont au milieu de l'écran quand il est large", function()
			local band = HudLayout.band({ x = 208, width = 1712, height = 58 }, 1920, 1.25)
			local middle = 208 + (band.ink.x + band.coins.x + band.coins.width) / 2
			T.expectNear(middle, 960, 1)
		end)

		T.it(
			"les effets restent à droite, touchables, sans couvrir ni les pièces ni les boutons de gauche",
			function()
				for _, screen in SCREENS do
					local scale = scaleOf(screen[1], screen[2])
					local band = HudLayout.band({ x = screen[3], width = screen[4], height = 58 }, screen[1], scale)
					local grid = HudLayout.buffs(6, screen[1] / scale, scale)
					T.expect(grid.side * scale >= 44, `{screen.name} : carré de {grid.side * scale} px`)
					T.expectEqual(#grid.places, 6)
					for index, place in grid.places do
						local left = screen[1] - (HudLayout.BUFF_EDGE + place.x + grid.side) * scale
						T.expect(left >= screen[1] * 0.45, `{screen.name} : le carré {index} va jusqu'à {left} px`)
					end
					-- Le bas des pièces, depuis le bandeau, contre le haut des carrés
					local coins = band.top + (HudLayout.INK_TOP + HudLayout.INK_BODY / 2 + 24) * band.scale - 58
					T.expect(
						HudLayout.BUFF_TOP * scale >= coins,
						`{screen.name} : les pièces descendent à {coins} px`
					)
				end
			end
		)

		T.it("un écran étroit passe les effets à la ligne, sans rangée vide", function()
			local grid = HudLayout.buffs(5, 620, 0.58)
			local rows = {}
			for _, place in grid.places do
				rows[place.y] = (rows[place.y] or 0) + 1
			end
			T.expectEqual(rows[0], 3)
			T.expect(grid.tall > grid.side * 2)
			T.expectEqual(HudLayout.buffs(0, 1060, 1).tall, 0)
		end)

		T.it("sans place dans le bandeau (téléphone debout), la ligne passe dessous, sur toute la largeur", function()
			for _, free in { { x = 208, width = 152, height = 58 }, { x = 0, width = 0, height = 0 } } do
				local band = HudLayout.band(free, 360, 0.58)
				T.expect(band.isBelow)
				T.expect(band.scale > 0.4, `{band.scale}`)
				T.expect(
					band.ink.x >= 0 and band.coins.x + band.coins.width <= 360.01,
					"debout : la ligne sort de l'écran"
				)
			end
		end)

		T.it(
			"un bouton de gauche fait au moins 44 px sur tous les écrans, et ne grossit pas sur les grands",
			function()
				for _, screen in SCREENS do
					local scale = scaleOf(screen[1], screen[2])
					local side = HudLayout.thumb(76, scale) * scale
					T.expect(side >= 44, `{screen.name} : bouton de {side} px`)
				end
				T.expectNear(HudLayout.thumb(76, 1.25), 76, 0.001)
			end
		)
	end)

	T.describe("Barre d'objets", function()
		T.it("au milieu, des cases au pouce, sans toucher le bouton de peinture ni celui du saut", function()
			for _, screen in SCREENS do
				local width, height = screen[1], screen[2]
				local scale = scaleOf(width, height)
				local bar = HudLayout.bar(3, scale)
				T.expect(bar.side * scale >= 44, `{screen.name} : case de {bar.side * scale} px`)
				local right = width / 2 + bar.wide * scale / 2
				-- Le bouton de peinture (Hud.layout) et le saut de Roblox, dans le coin
				local small = math.min(width, height) <= 500
				local paint = width - (if small then 112 else 186) - 136 * scale
				T.expect(
					right < paint - 8,
					`{screen.name} : la barre va jusqu'à {right} px, le bouton commence à {paint}`
				)
				-- Elle reste sous le milieu de l'écran, où est le personnage
				T.expect(height - bar.top * scale > height * 0.7, `{screen.name} : elle monte trop`)
			end
		end)
	end)
end
