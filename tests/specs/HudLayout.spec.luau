return function(T, Loader)
	local HudLayout = Loader.new():require("src/shared/HudLayout")
	local ORDER = { "page", "ink", "coins", "next" }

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

	-- Cette méthode permet de vérifier que les jauges se suivent sans se toucher, dans `room` pixels.
	local function expectLine(band, room: number, name: string)
		local edge = HudLayout.EDGE * band.scale
		local last = 0
		for _, gauge in ORDER do
			local spot = band[gauge]
			T.expect(spot.x - edge >= last - 0.01, `{name} : {gauge} touche la précédente`)
			last = spot.x + spot.width + edge
		end
		T.expect(last <= room + 0.01, `{name} : dépasse à droite ({last} sur {room})`)
	end

	T.describe("Jauges dans le bandeau de Roblox", function()
		T.it("tiennent sur une ligne, sans se toucher ni sortir de la place libre", function()
			for _, screen in SCREENS do
				local free = { x = screen[3], width = screen[4], height = 58 }
				local band = HudLayout.band(free, screen[1], scaleOf(screen[1], screen[2]))
				T.expect(not band.isBelow, screen.name)
				expectLine(band, free.width, screen.name)
				local tall = (HudLayout.HEIGHT + HudLayout.EDGE * 2) * band.scale
				T.expect(tall <= free.height, `{screen.name} : {tall} px de haut`)
				-- Le plus petit texte de la ligne fait 19 unités
				T.expect(19 * band.scale >= 11, `{screen.name} : texte de {19 * band.scale} px`)
			end
		end)

		T.it("l'encre et les pièces sont au milieu de l'écran quand il est large", function()
			local band = HudLayout.band({ x = 208, width = 1712, height = 58 }, 1920, 1.25)
			local middle = 208 + (band.ink.x + band.coins.x + band.coins.width) / 2
			T.expectNear(middle, 960, 1)
		end)

		T.it("sans place dans le bandeau (téléphone debout), la ligne passe dessous, sur toute la largeur", function()
			for _, free in { { x = 208, width = 152, height = 58 }, { x = 0, width = 0, height = 0 } } do
				local band = HudLayout.band(free, 360, 0.58)
				T.expect(band.isBelow)
				T.expect(band.scale > 0.4, `{band.scale}`)
				expectLine(band, 360, "debout")
			end
		end)

		T.it("la consigne passe au-dessus de la barre d'inventaire, sur tous les écrans", function()
			for _, screen in SCREENS do
				local scale = scaleOf(screen[1], screen[2])
				local gap = HudLayout.aboveInventory(scale) * scale - HudLayout.INVENTORY
				T.expect(gap >= 6 and gap <= 16, `{screen.name} : {gap} px au-dessus de la barre`)
				-- Ses 42 unités de haut restent dans la moitié basse
				T.expect((HudLayout.aboveInventory(scale) + 42) * scale < screen[2] / 2, screen.name)
			end
		end)
	end)
end
