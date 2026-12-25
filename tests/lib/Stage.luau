-- Un client de théâtre : de quoi construire et faire vivre un module de src/client hors Studio. Les instances acceptent tout, connaissent leurs
-- enfants et leurs signaux ; un champ oublié ou une fonction inconnue lève donc une vraie erreur, comme en jeu.
local roblox = require("@lune/roblox")

local Loader = require("./Loader")

local Stage = {}

-- Valeurs qu'une instance neuve a déjà dans Roblox, et que le code relit
local DEFAULTS = {
	BackgroundTransparency = 0,
	ImageTransparency = 0,
	TextTransparency = 0,
	Transparency = 0,
	LocalTransparencyModifier = 0,
	Enabled = true,
	Visible = true,
	Rotation = 0,
}
local SIGNALS = {
	"Activated",
	"InputBegan",
	"InputEnded",
	"Triggered",
	"Pressed",
	"ChildAdded",
	"MouseEnter",
	"MouseLeave",
	"SelectionGained",
	"SelectionLost",
}
local PARTS = { Part = true, WedgePart = true, SpawnLocation = true }

-- Cette méthode permet d'imiter un signal : `fire` prévient ceux qui s'y sont branchés.
local function newSignal()
	local listeners = {}
	return {
		Connect = function(_, listener)
			table.insert(listeners, listener)
			return { Disconnect = function() end }
		end,
		fire = function(...)
			for _, listener in listeners do
				listener(...)
			end
		end,
	}
end

-- Cette méthode permet d'imiter une instance d'une classe quelconque.
function Stage.instance(class: string): any
	local children, changed, attributes = {}, {}, {}
	local values: { [string]: any } = { ClassName = class, Name = class }
	if PARTS[class] then
		values.CFrame, values.Position, values.Size = roblox.CFrame.new(), roblox.Vector3.zero, roblox.Vector3.one
	elseif class == "Camera" then
		values.CFrame, values.FieldOfView = roblox.CFrame.new(), 70
	end
	local instance = {}
	for _, name in SIGNALS do
		values[name] = newSignal()
	end
	function instance.GetChildren()
		return table.clone(children)
	end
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
	function instance.drop(child)
		local at = table.find(children, child)
		if at then
			table.remove(children, at)
		end
	end
	function instance.IsA(_, name)
		return name == class
			or name == "BasePart" and PARTS[class] == true
			or name == "GuiObject" and string.find(class, "^Text") ~= nil
	end
	function instance.FindFirstChild(_, name)
		for _, child in children do
			if child.Name == name then
				return child
			end
		end
		return nil
	end
	instance.WaitForChild = instance.FindFirstChild
	function instance.FindFirstChildOfClass(_, name)
		for _, child in children do
			if child.ClassName == name then
				return child
			end
		end
		return nil
	end
	function instance.IsDescendantOf(self, other)
		local up = self.Parent
		while up and up ~= other do
			up = up.Parent
		end
		return up ~= nil
	end
	function instance.GetPropertyChangedSignal(_, name)
		changed[name] = changed[name] or newSignal()
		return changed[name]
	end
	instance.GetAttributeChangedSignal = instance.GetPropertyChangedSignal
	function instance.GetAttribute(_, name)
		return attributes[name]
	end
	function instance.SetAttribute(_, name, value)
		attributes[name] = value
	end
	function instance.Destroy(self)
		self.Parent = nil
	end
	function instance.Clone()
		local copy = Stage.instance(class)
		for name, value in values do
			if name ~= "Parent" and not table.find(SIGNALS, name) then
				copy[name] = value
			end
		end
		for _, child in children do
			child:Clone().Parent = copy
		end
		return copy
	end
	return setmetatable(instance, {
		__index = function(_, name)
			local value = values[name]
			return if value == nil then DEFAULTS[name] else value
		end,
		__newindex = function(self, name, value)
			if name == "Parent" and values.Parent then
				values.Parent.drop(self)
			end
			values[name] = value
			if name == "CFrame" then
				values.Position = value.Position
			elseif name == "Position" and PARTS[class] then
				values.CFrame = roblox.CFrame.new(value)
			elseif name == "Parent" and value then
				value.adopt(self)
			end
			if changed[name] then
				changed[name].fire()
			end
		end,
	})
end

-- Cette méthode permet d'imiter un module qui ne sert pas ici : tout ce qu'on lui demande ne fait rien.
function Stage.silent()
	return setmetatable({}, {
		__index = function()
			return function() end
		end,
	})
end

-- Cette méthode permet de monter la scène : un joueur (ses `attributes`), son écran de `width` × `height` pixels, un monde. Renvoie le chargeur et ces
-- objets ; `mutes` : modules du client à faire taire.
function Stage.new(attributes: { [string]: any }, width: number, height: number, mutes: { string })
	local gui, world, player = Stage.instance("PlayerGui"), Stage.instance("Workspace"), Stage.instance("Player")
	gui.Parent = player
	player.PlayerGui, gui.Name = gui, "PlayerGui"
	player.UserId = 1
	for name, value in attributes do
		player:SetAttribute(name, value)
	end
	local camera = Stage.instance("Camera")
	camera.ViewportSize = roblox.Vector2.new(width, height)
	world.CurrentCamera = camera
	local players = Stage.instance("Players")
	players.LocalPlayer = player
	function players.GetPlayers()
		return { player }
	end
	local input = Stage.instance("UserInputService")
	local globals: { [string]: any } = {
		workspace = world,
		Instance = {
			new = function(class: string)
				local made = Stage.instance(class)
				if class == "ScreenGui" then
					made.AbsoluteSize = roblox.Vector2.new(width, height)
				end
				return made
			end,
		},
		-- `CFrame.lookAt` de Lune tourne le dos à sa cible, à l'inverse de Roblox
		CFrame = setmetatable({
			lookAt = function(at: any, target: any)
				local back = (at - target).Unit
				local side = roblox.Vector3.new(0, 1, 0):Cross(back)
				-- À la verticale, n'importe quelle droite convient, comme dans Roblox
				local right = if side.Magnitude > 1e-4 then side.Unit else roblox.Vector3.new(1, 0, 0)
				return roblox.CFrame.fromMatrix(at, right, back:Cross(right), back)
			end,
		}, { __index = roblox.CFrame }),
		Enum = setmetatable({}, {
			-- Seuls leurs noms comptent : ceux de Lune ne sont pas tous à jour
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
		globals[name] = (roblox :: any)[name]
	end
	input.PreferredInput = globals.Enum.PreferredInput.KeyboardAndMouse
	-- Un clavier QWERTY ; ici, une touche n'est que son nom
	input.GetStringForKeyCode = function(_, key)
		return string.match(key, "%w+$")
	end
	local loader = Loader.new({
		Players = players,
		UserInputService = input,
		GuiService = Stage.instance("GuiService"),
		RunService = { PreSimulation = newSignal() },
		-- Rien n'y porte d'étiquette : les toits qui s'effacent ont leurs propres tests (Roofs, CastleView)
		CollectionService = {
			AddTag = function() end,
			GetTagged = function()
				return {}
			end,
			GetInstanceAddedSignal = newSignal,
			GetInstanceRemovedSignal = newSignal,
		},
	}, globals)
	loader.globals.script = { Parent = loader.game:GetService("StarterPlayer").StarterPlayerScripts.Client }
	for _, name in mutes do
		loader.cache[`src/client/{name}.luau`] = Stage.silent()
	end
	return {
		loader = loader,
		gui = gui,
		world = world,
		player = player,
		camera = camera,
		input = input,
		enum = globals.Enum,
	}
end

return Stage
