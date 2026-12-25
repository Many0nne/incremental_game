-- Les carrés d'effets, construits et affichés pour de vrai sans Studio (Stage) : le voile, les crans, et la bulle à la souris, au doigt, à la manette.
return function(T)
	local Stage = require("../lib/Stage")

	-- Cette méthode permet de monter la rangée d'effets d'un joueur ; renvoie la scène, un carré par son nom, et de quoi faire passer le temps.
	local function setup(attributes: { [string]: any }, device: string?)
		local stage: any = Stage.new(attributes, 1280, 720, { "Audio" })
		if device then
			stage.input.PreferredInput = stage.enum.PreferredInput[device]
		end
		local BuffView = stage.loader:require("src/client/BuffView")
		local root = Stage.instance("Frame")
		BuffView.start(root)
		BuffView.layout(1280, 1)
		local holder = root:FindFirstChild("Buffs")
		local function pass(seconds: number, isHidden: boolean?)
			for _ = 1, math.max(math.round(seconds * 30), 1) do
				BuffView.step(1 / 30, function(name)
					return stage.player:GetAttribute(name)
				end, isHidden == true)
			end
		end
		pass(0)
		return stage, holder, pass
	end

	-- Cette méthode permet de lire la part du temps passé que montre le voile d'un carré, de 0 à 1.
	local function passed(square): number
		return (square:FindFirstChild("Veil"):FindFirstChildOfClass("UIGradient").Offset.Y + 0.52) / 1.04
	end

	-- Cette méthode permet de lire les crans écrits dans le coin d'un carré ; rien s'ils sont cachés.
	local function stacks(square): string?
		local label = square:FindFirstChildOfClass("TextLabel")
		return if label.Visible then label.Text else nil
	end

	T.describe("Effets à l'écran", function()
		T.it("rien sans effet ; la boombox pose son carré, ses crans, et son voile descend sans à-coup", function()
			local stage, holder, pass = setup({})
			T.expectEqual(holder:FindFirstChild("party"), nil)
			stage.player:SetAttribute("BeatLeft", 15)
			stage.player:SetAttribute("BeatStacks", 1)
			pass(0)
			local square = holder:FindFirstChild("party")
			T.expect(square.Visible)
			T.expectEqual(stacks(square), nil, "un seul cran ne s'écrit pas")
			local last = passed(square)
			T.expect(last < 0.01, `{last}`)
			for second = 14, 8, -1 do
				for _ = 1, 30 do
					pass(0)
					local now = passed(square)
					T.expect(now >= last - 1e-6 and now - last < 0.01, `saut de {last} à {now}`)
					last = now
				end
				stage.player:SetAttribute("BeatLeft", second)
			end
			T.expect(math.abs(last - 7 / 15) < 0.02, `{last}`)
			stage.player:SetAttribute("BeatStacks", 3)
			pass(0)
			T.expectEqual(stacks(square), "x3")
			stage.player:SetAttribute("BeatLeft", 0)
			pass(0)
			T.expect(not square.Visible, "fini, il disparaît")
		end)

		T.it("Big Grumble se pose pendant qu'on lit sa bulle : elle dit aussitôt où il est", function()
			local stage, holder, pass = setup({ GrumbleNews = "warn" })
			holder:FindFirstChild("grumble").MouseEnter.fire()
			pass(0)
			-- Cette méthode permet de savoir si un mot est écrit dans la bulle.
			local function says(word: string): boolean
				for _, item in holder:FindFirstChild("Bubble"):GetDescendants() do
					if item.ClassName == "TextLabel" and string.find(item.Text, word, 1, true) then
						return true
					end
				end
				return false
			end
			T.expect(says("soon"))
			stage.player:SetAttribute("GrumbleNews", "court")
			pass(0)
			T.expect(says("yard") and not says("soon"))
		end)

		T.it("à la souris et à la manette, la bulle suit le carré visé ; elle se ferme avec l'effet", function()
			local stage, holder, pass = setup({ BeatLeft = 9, BeatStacks = 2, Loud = true })
			local party, loud, bubble =
				holder:FindFirstChild("party"), holder:FindFirstChild("loud"), holder:FindFirstChild("Bubble")
			T.expect(not bubble.Visible)
			party.MouseEnter.fire()
			pass(0)
			T.expect(bubble.Visible)
			local lines = {}
			for _, line in bubble:GetChildren() do
				if line.ClassName == "TextLabel" then
					table.insert(lines, line)
				end
			end
			T.expectEqual(lines[1].Text, "Boombox party")
			T.expectEqual(lines[3].Text, "9 s left")
			-- La souris passe de l'un à l'autre : l'entrée peut arriver avant la sortie
			loud.MouseEnter.fire()
			party.MouseLeave.fire()
			pass(0)
			T.expectEqual(lines[1].Text, "Wall of sound")
			T.expect(not lines[3].Visible, "pas de durée à écrire")
			loud.MouseLeave.fire()
			pass(0)
			T.expect(not bubble.Visible)
			party.SelectionGained.fire()
			pass(0)
			T.expect(bubble.Visible)
			stage.player:SetAttribute("BeatLeft", 0)
			pass(0)
			T.expect(not bubble.Visible, "l'effet est fini")
			T.expect(loud.Visible)
		end)

		T.it(
			"au doigt, un appui ouvre, un autre ferme, et elle se ferme seule ; un écran ouvert cache tout",
			function()
				local _, holder, pass = setup({ BeatLeft = 9, BeatStacks = 1 }, "Touch")
				local party, bubble = holder:FindFirstChild("party"), holder:FindFirstChild("Bubble")
				-- Roblox annonce l'entrée du doigt avant l'appui
				local function tap()
					party.MouseEnter.fire()
					party.MouseLeave.fire()
					party.Activated.fire()
					pass(0)
				end
				tap()
				T.expect(bubble.Visible, "un appui l'ouvre")
				tap()
				T.expect(not bubble.Visible, "un autre la ferme")
				tap()
				pass(6)
				T.expect(not bubble.Visible, "elle se ferme seule")
				tap()
				pass(0, true)
				T.expect(not holder.Visible)
				pass(0)
				T.expect(holder.Visible and not bubble.Visible)
			end
		)
	end)
end
