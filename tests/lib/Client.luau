-- Le client dans un monde simulé, hors Roblox : un joueur, ses attributs, un workspace et une caméra, et les modules d'effets remplacés par des compteurs.
local roblox = require("@lune/roblox")

local Loader = require("./Loader")

local V = roblox.Vector3.new

local Client = {}
local hasEvents = false

-- Cette méthode permet de fabriquer un signal qu'on déclenche à la main.
local function signal()
	local list = {}
	return {
		Connect = function(_, run)
			table.insert(list, run)
		end,
		fire = function(...)
			for _, run in list do
				run(...)
			end
		end,
	}
end

-- Cette méthode permet de simuler un joueur : ses attributs, et son corps posé en (x, z).
function Client.newPlayer(id: number, name: string, attributes)
	local changed = {}
	local root =
		{ Position = V(0, 3, 0), Parent = nil :: any, Size = V(2, 2, 1), AssemblyLinearVelocity = V(0, 0, -20) }
	local humanoid = { Health = 100, HipHeight = 2, PlatformStand = false, Parent = true }
	local character = {
		FindFirstChild = function(_, child: string)
			return if child == "HumanoidRootPart" then root else nil
		end,
		FindFirstChildOfClass = function()
			return humanoid
		end,
	}
	root.Parent = character
	local gui = roblox.Instance.new("Folder")
	local player = { UserId = id, DisplayName = name, Character = character, root = root, humanoid = humanoid }
	function player.GetAttribute(_, key: string)
		return attributes[key]
	end
	function player.set(key: string, value: any)
		attributes[key] = value
		if changed[key] then
			changed[key].fire()
		end
	end
	function player.GetAttributeChangedSignal(_, key: string)
		changed[key] = changed[key] or signal()
		return changed[key]
	end
	function player.WaitForChild()
		return gui
	end
	return player
end

-- Cette méthode permet de charger les modules du client avec des services simulés ; `players` : le premier est le nôtre.
function Client.world(players)
	if not hasEvents then
		-- Les événements n'existent pas sous Lune : ceux dont ces modules ont besoin. Jamais pendant un require : Lune s'y fige
		hasEvents = true
		(roblox :: any).implementProperty("ProximityPrompt", "Triggered", signal);
		-- Plus récent que Lune
		(roblox :: any).implementProperty("Atmosphere", "StartDistance", function()
			return 0
		end, function() end);
		(roblox :: any).implementProperty("UICorner", "TopLeftRadius", function()
			return roblox.UDim.new(0, 0)
		end, function() end)
		for _, class in { "Part", "Decal", "Texture" } do
			(roblox :: any).implementProperty(class, "LocalTransparencyModifier", function(item)
				return item:GetAttribute("LocalTransparencyModifier") or 0
			end, function(item, value)
				item:SetAttribute("LocalTransparencyModifier", value)
			end)
		end
		-- Déplacer plusieurs pièces d'un coup
		(roblox :: any).implementMethod("Workspace", "BulkMoveTo", function(_, parts, frames)
			for index, part in parts do
				part.CFrame = frames[index]
			end
		end)
		-- Le cadrage d'une image, retenu pour que les tests le relisent
		for _, class in { "Decal", "Texture" } do
			for name, default in { UVScale = roblox.Vector2.one, UVOffset = roblox.Vector2.zero } :: any do
				(roblox :: any).implementProperty(class, name, function(print)
					return print:GetAttribute(name) or default
				end, function(print, value)
					print:SetAttribute(name, value)
				end)
			end
		end
	end
	local workspace = roblox.Instance.new("Workspace") :: any
	local camera = roblox.Instance.new("Camera")
	camera.CFrame = roblox.CFrame.new(0, 16, 112)
	camera.ViewportSize = roblox.Vector2.new(1280, 720)
	workspace.CurrentCamera = camera
	local terrain = roblox.Instance.new("Folder")
	terrain.Name = "Terrain"
	terrain.Parent = workspace
	local before = signal()
	local globals: { [string]: any } = {
		workspace = workspace,
		script = {
			Parent = {
				WaitForChild = function(_, name: string)
					return "src/client/" .. name
				end,
			},
		},
		Random = {
			new = function()
				return {
					NextNumber = function(_, from: number?, to: number?)
						return ((from or 0) + (to or 1)) / 2
					end,
					NextInteger = function(_, from: number, to: number)
						return (from + to) // 2
					end,
				}
			end,
		},
	}
	for _, name in { "UDim2", "UDim", "Vector2", "NumberSequence", "NumberSequenceKeypoint" } do
		globals[name] = (roblox :: any)[name]
	end
	local lighting = roblox.Instance.new("Lighting") :: any
	lighting.ClockTime = 12
	local loader = Loader.new({
		Players = {
			LocalPlayer = players[1],
			GetPlayers = function()
				return players
			end,
			GetPlayerByUserId = function(_, id: number)
				for _, player in players do
					if player.UserId == id then
						return player
					end
				end
				return nil
			end,
		},
		Lighting = lighting,
		RunService = { PreSimulation = before },
		CollectionService = { AddTag = function() end },
	}, globals)
	local calls = { drops = 0, rides = 0, sounds = {} }
	loader.cache["src/client/Effects.luau"] = {
		drop = function()
			calls.drops += 1
		end,
		ring = function() end,
		burst = function() end,
	}
	loader.cache["src/client/GearView.luau"] = {
		potTop = function()
			return V(0, 4, 0)
		end,
	}
	loader.cache["src/client/Audio.luau"] = {
		play = function(name: string)
			table.insert(calls.sounds, name)
		end,
	}
	loader.cache["src/client/TroopView.luau"] = {
		ride = function()
			calls.rides += 1
		end,
	}
	return loader, workspace, lighting, calls, before
end

return Client
