-- Un faux client, pour construire puis animer hors de Studio ce que l'écran montre : un champ oublié sur un seul élément arrête tout
-- l'affichage du vrai (#73). Rien n'y est dessiné : seules les erreurs comptent, et les propriétés qu'on relit.
local roblox = require("@lune/roblox")

local FakeClient = {}

-- Un signal que rien ne déclenche
local SIGNAL = { Connect = function() end }
-- Valeurs qu'un élément neuf a déjà dans Roblox, et que le code relit
local DEFAULTS: { [string]: any } = {
	BackgroundTransparency = 0,
	ImageTransparency = 0,
	TextTransparency = 0,
	Transparency = 0,
	AbsoluteSize = roblox.Vector2.new(839, 378),
	Activated = SIGNAL,
	-- Une image est déjà là, sauf si le test dit le contraire
	IsLoaded = true,
}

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
	function instance.GetPropertyChangedSignal()
		return SIGNAL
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

-- Cette méthode permet d'ouvrir un chargeur de modules où `workspace`, `Instance.new` et le joueur sont imités ; renvoie aussi ce `workspace`
-- et le dossier des interfaces du joueur.
function FakeClient.new(Loader)
	local gui, world = newInstance("PlayerGui"), newInstance("Workspace")
	world.CurrentCamera = {
		ViewportSize = roblox.Vector2.new(1280, 720),
		CFrame = roblox.CFrame.new(0, 20, 30),
		FieldOfView = 70,
		-- Tout est derrière elle : une étiquette se montre, mais ne se place pas
		WorldToScreenPoint = function()
			return roblox.Vector3.new(0, 0, -1), false
		end,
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
	local services = {
		Players = { LocalPlayer = player },
		GuiService = {},
		UserInputService = {
			PreferredInput = "PreferredInput.Touch",
			-- Aucun clavier
			GetStringForKeyCode = function()
				return ""
			end,
		},
	}
	local loader = Loader.new(services, globals)
	loader.cache["src/client/Audio.luau"], loader.cache["src/client/Effects.luau"] = silent(), silent()
	return loader, world, gui
end

return FakeClient
