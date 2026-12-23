-- Le décor à colorier, construit puis affiché une image sans Studio : un champ oublié sur un seul élément arrêtait tout l'affichage du client (#73).
return function(T, Loader)
	local roblox = require("@lune/roblox")

	-- Valeurs qu'un élément neuf a déjà dans Roblox, et que le code relit
	local DEFAULTS = { BackgroundTransparency = 0, ImageTransparency = 0, TextTransparency = 0, Transparency = 0 }

	-- Cette méthode permet d'imiter une instance : celles de Lune refusent les propriétés récentes. Elle accepte tout, et connaît ses enfants.
	local function newInstance(class: string): any
		local children, values = {}, { ClassName = class }
		local instance = {}
		function instance.GetDescendants()
			local list = {}
			for _, child in children do
				table.insert(list, child)
				for _, other in child:GetDescendants() do
					table.insert(list, other)
				end
			end
			return list
		end
		function instance.adopt(child)
			table.insert(children, child)
		end
		return setmetatable(instance, {
			__index = function(_, name)
				local value = values[name]
				return if value == nil then DEFAULTS[name] else value
			end,
			__newindex = function(self, name, value)
				values[name] = value
				if name == "CFrame" then
					values.Position = value.Position
				end
				if name == "Parent" and value then
					value.adopt(self)
				end
			end,
		})
	end

	-- Cette méthode permet d'imiter un module qui ne sert pas ici : tout ce qu'on lui demande ne fait rien.
	local function silent()
		return setmetatable({}, {
			__index = function()
				return function() end
			end,
		})
	end

	T.describe("Décor à colorier", function()
		T.it("chaque élément, dressé ou à plat, passe ses premières images", function()
			local gui, world = newInstance("PlayerGui"), newInstance("Workspace")
			world.CurrentCamera = {
				ViewportSize = roblox.Vector2.new(1280, 720),
				CFrame = roblox.CFrame.new(0, 20, 30),
				FieldOfView = 70,
			}
			local globals: { [string]: any } = {
				workspace = world,
				Instance = { new = newInstance },
				script = {
					Parent = {
						WaitForChild = function(_, name: string)
							return "src/client/" .. name
						end,
					},
				},
				-- Seuls leurs noms comptent : ceux de Lune ne sont pas tous à jour
				Enum = setmetatable({}, {
					__index = function(_, enum)
						return setmetatable({}, {
							__index = function(_, item)
								return `{enum}.{item}`
							end,
						})
					end,
				}),
			}
			for _, name in { "NumberSequence", "NumberSequenceKeypoint", "UDim", "UDim2", "Vector2" } do
				globals[name] = roblox[name]
			end
			local player = {
				WaitForChild = function()
					return gui
				end,
				GetAttribute = function() end,
			}
			local loader = Loader.new({ Players = { LocalPlayer = player } }, globals)
			loader.cache["src/client/Audio.luau"], loader.cache["src/client/Effects.luau"] = silent(), silent()
			local Layout = loader:require("src/shared/Layout")
			local SceneryView = loader:require("src/client/SceneryView")
			SceneryView.start()
			local flat = 0
			for _, spot in Layout.SCENERY do
				flat += if spot.flat then 1 else 0
			end
			T.expect(flat > 0 and flat < #Layout.SCENERY, "il faut des deux sortes pour que ce test serve")
			SceneryView.step(1 / 60, nil, 0)
			SceneryView.step(1 / 60, roblox.Vector3.new(0, 3, 0), 0)
		end)
	end)
end
