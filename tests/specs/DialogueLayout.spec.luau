-- La boîte de dialogue : lisible, hors des pouces, et jamais sur celui qui parle.
return function(T, Loader)
	local DialogueLayout = Loader.new():require("src/shared/DialogueLayout")

	-- Écrans relevés : Galaxy A06 couché et debout, iPad, PC
	local SCREENS = {
		{ name = "A06", x = 705, y = 338, isTouch = true },
		{ name = "A06 debout", x = 338, y = 705, isTouch = true },
		{ name = "iPad", x = 1024, y = 768, isTouch = true },
		{ name = "PC", x = 1920, y = 1080, isTouch = false },
	}

	-- Cette méthode permet de décrire la place d'un personnage à l'écran.
	local function body(middle: number, top: number, bottom: number)
		return { left = middle - 20, right = middle + 20, top = top, bottom = bottom }
	end

	T.describe("Boîte de dialogue", function()
		T.it("tient dans l'écran, sous le milieu où se tient le joueur, et laisse les pouces libres", function()
			for _, screen in SCREENS do
				local fit = DialogueLayout.fit(screen.x, screen.y, screen.isTouch)
				T.expect(fit.width <= screen.x - fit.margin * 2 + 0.01, screen.name)
				T.expect(screen.y - fit.tall - fit.margin > screen.y * 0.58, `{screen.name} : {fit.tall} px de haut`)
				-- 26 unités de texte
				T.expect(26 * fit.scale >= 17, `{screen.name} : texte de {26 * fit.scale} px`)
				if screen.isTouch and screen.x > screen.y then
					T.expect((screen.x - fit.width) / 2 >= 140, `{screen.name} : manche et saut`)
				end
			end
		end)

		T.it("change de côté quand elle couvre celui qui parle, et seulement alors", function()
			for _, screen in SCREENS do
				local fit = DialogueLayout.fit(screen.x, screen.y, screen.isTouch)
				local middle, floor, roof = screen.x / 2, screen.y - fit.margin - fit.tall, 40
				-- Cette méthode permet de demander son côté pour un personnage au milieu, entre deux hauteurs.
				local function isTop(was: boolean, top: number, bottom: number): boolean
					return DialogueLayout.isTop(was, body(middle, top, bottom), fit, screen.x, screen.y, roof)
				end
				T.expect(not isTop(false, floor - 80, floor - 2), `{screen.name} : au-dessus d'elle`)
				T.expect(isTop(false, floor + 10, screen.y - 10), `{screen.name} : derrière elle`)
				T.expect(
					not isTop(false, roof, screen.y),
					`{screen.name} : il prend tout l'écran, autant rester en bas`
				)
				-- Revenue en haut, elle ne redescend pas pour un rien
				T.expect(isTop(true, floor - 90, floor - 5), screen.name)
				T.expect(not isTop(true, floor - 110, floor - 20), screen.name)
				local aside = body(-60, floor + 10, screen.y)
				T.expect(not DialogueLayout.isTop(true, aside, fit, screen.x, screen.y, roof), "hors de l'écran")
			end
		end)
	end)
end
