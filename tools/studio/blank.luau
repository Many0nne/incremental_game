-- D'où viennent les moments sans rien à peindre dans une partie Studio : à exécuter côté Client (MCP `execute_luau`) dès le
-- début, avec `tools/studio/pilot.luau`. Même définition que `Sim:measureBlank`, à partir de ce que le serveur envoie.
-- La lancer sur la page 1, avant le premier griffonnage : elle suppose le premier grand dessin intact. Le relevé s'écrit dans l'attribut `Blank` de workspace, chaque seconde ; il s'arrête tout seul après `BlankSeconds` (240).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Balance = require(Shared.Balance)
local Drawings = require(Shared.Drawings)
local Layout = require(Shared.Layout)
local Remotes = require(Shared.Remotes)

local player = Players.LocalPlayer
local LIMIT = workspace:GetAttribute("BlankSeconds") or 240
local SLOTS = Balance.page.small + Balance.page.medium
-- Le crayon trace encore les petits dessins d'une page neuve
local ARRIVAL = 1.5

local items = {}
-- Ce qui était là avant la sonde se lit à l'écran
for _, part in workspace.Drawings:GetChildren() do
	local index = tonumber(string.match(part.Name, "^Drawing(%d+)$"))
	if index then
		items[index] = {
			alive = true,
			x = part.Position.X,
			z = part.Position.Z,
			radius = part.Size.X * Drawings.TOUCH_RATIO,
		}
	end
end
for zone, spot in Drawings.BIG_ART[Drawings.FIRST_BIG].zones do
	items[SLOTS + zone] = { alive = true, touch = spot.touch }
end

local turnedAt, arrivedAt = -100, -100
local connections = {}
table.insert(
	connections,
	Remotes.Drawings.OnClientEvent:Connect(function(list, id)
		-- Les autres pages ne comptent pas
		for _, data in if id == "first" then list else {} do
			local index, state, kind = data[1], data[2], data[3]
			local isDoodle = index > SLOTS + Drawings.BIG_ZONES
			if index > SLOTS and not isDoodle then
				items[index] = { alive = state == "alive", touch = Drawings.BIG_ART[kind].zones[index - SLOTS].touch }
			else
				local size = Drawings.CLASS_SIZE[if isDoodle then "doodle" else Drawings.KINDS[kind].class]
				items[index] =
					{ alive = state == "alive", x = data[4], z = data[5], radius = size * Drawings.TOUCH_RATIO }
			end
			if state == "gone" and os.clock() - turnedAt > 5 then
				turnedAt = os.clock()
				arrivedAt = turnedAt + Balance.page.riseSeconds + Balance.page.turnSeconds
			end
		end
	end)
)

-- Cette méthode permet de connaître la distance du joueur au bord du dessin à peindre le plus proche.
local function nearest(x: number, z: number): number
	local best = math.huge
	for _, item in items do
		if item.alive then
			for _, spot in item.touch or { item } do
				local ox, oz = if item.touch then Layout.BIG.x else 0, if item.touch then Layout.BIG.z else 0
				best = math.min(best, math.sqrt((ox + spot.x - x) ^ 2 + (oz + spot.z - z) ^ 2) - spot.radius)
			end
		end
	end
	return best
end

-- Cette méthode permet de nommer la cause d'un instant sans rien à peindre.
local function causeOf(x: number, z: number): string
	if os.clock() < arrivedAt then
		return "page qui tourne"
	elseif os.clock() - arrivedAt < ARRIVAL then
		return "page qui arrive"
	elseif workspace:GetAttribute("PilotDoing") == "trajet" then
		return "trajet (atelier, décor)"
	elseif
		math.abs(x - Layout.BIG.x) < Drawings.BIG_SIZE.x / 2
		and math.abs(z - Layout.BIG.z) < Drawings.BIG_SIZE.z / 2
	then
		return "sur le grand dessin"
	elseif not Layout.onPage(x, z, -Balance.page.handyDistance) then
		return "bord de page"
	end
	return "coin vidé"
end

local startedAt = os.clock()
local onPage, blank, run, longest, runCause, writeAt = 0, 0, 0, 0, "", 0
local seconds, most, runs = {}, {}, {}

-- Cette méthode permet de clore un passage sans rien à peindre ; ceux de plus d'une seconde sont listés.
local function close()
	if run > 1 then
		table.insert(runs, string.format("%.0fs %.1fs %s", os.clock() - startedAt, run, runCause))
	end
	run = 0
end

-- Cette méthode permet d'écrire le relevé en cours.
local function report()
	local lines = {
		string.format(
			"%.0f s de partie, %.1f s sur la page, vide %.1f %% (%.1f s), au plus %.1f s hors page qui tourne",
			os.clock() - startedAt,
			onPage,
			blank / math.max(onPage, 1) * 100,
			blank,
			longest
		),
	}
	for cause, value in seconds do
		table.insert(
			lines,
			string.format("  %s : %.1f s (%.1f %%), au plus %.1f s", cause, value, value / onPage * 100, most[cause])
		)
	end
	table.insert(lines, "  passages : " .. table.concat(runs, " | "))
	workspace:SetAttribute("Blank", table.concat(lines, "\n"))
end

table.insert(
	connections,
	RunService.Heartbeat:Connect(function(dt)
		if os.clock() - startedAt > LIMIT then
			close()
			report()
			workspace:SetAttribute("BlankDone", true)
			for _, connection in connections do
				connection:Disconnect()
			end
			return
		end
		if os.clock() > writeAt then
			writeAt = os.clock() + 1
			report()
		end
		local root = player.Character and player.Character.PrimaryPart
		if not root or not Layout.onPage(root.Position.X, root.Position.Z) then
			close()
			return
		end
		local x, z = root.Position.X, root.Position.Z
		onPage += dt
		local isTurning = os.clock() < arrivedAt
		if not isTurning and nearest(x, z) <= Balance.page.handyDistance then
			close()
			return
		end
		local cause = causeOf(x, z)
		if cause ~= runCause then
			close()
		end
		runCause = cause
		run += dt
		blank += dt
		seconds[cause] = (seconds[cause] or 0) + dt
		most[cause] = math.max(most[cause] or 0, run)
		if not isTurning then
			longest = math.max(longest, run)
		end
	end)
)
return "sonde lancée"
