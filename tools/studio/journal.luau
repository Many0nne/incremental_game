-- Journal des consignes d'une partie Studio, et part de l'écran que couvre l'interface. À copier le temps de l'essai en
-- `src/client/Journal.client.luau`, puis à supprimer (jamais versionné là). Se lit depuis le MCP, côté Client :
-- `workspace.Journal.Value` : une ligne par consigne, « début, durée, lieu, texte », et par passage de la flèche au sol, « FLÈCHE vers … » ; `workspace.JournalCover:Invoke()` : couverture de
-- l'écran en %, en tout et sous le bandeau de Roblox, et boutons trop petits ou qui se chevauchent. `workspace.JournalSigns:Invoke()` : chaque
-- texte et chaque signe vus dans le monde (étiquettes, mots, « ! » et « ? », anneaux), combien de fois, combien de temps, et de quelle distance au plus loin.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Layout = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Layout")) :: any
local player = Players.LocalPlayer
local gui = player:WaitForChild("PlayerGui")
local hud = gui:WaitForChild("Hud")

local journal = Instance.new("StringValue")
journal.Name = "Journal"
journal.Parent = workspace

-- Cette méthode permet de reconnaître la consigne : le seul cadre penché de l'interface qui suit la largeur de son texte.
local function findObjective(): Frame
	for _, item in hud:GetDescendants() do
		if item:IsA("Frame") and item.AutomaticSize == Enum.AutomaticSize.X and item.Rotation == -1 then
			return item
		end
	end
	error("consigne introuvable")
end

-- Cette méthode permet de nommer l'endroit où se trouve le joueur, pour juger si la consigne y a un sens.
local function place(): string
	local root = player.Character and player.Character.PrimaryPart
	if not root then
		return "?"
	end
	local x, z = root.Position.X, root.Position.Z
	if Layout.onPage(x, z) then
		return "page"
	elseif Layout.atHome(x, z, game.Players.LocalPlayer:GetAttribute("Workshop")) then
		return "atelier"
	end
	local sket = Layout.CHARACTERS.sket
	return if (x - sket.x) ^ 2 + (z - sket.z) ^ 2 < 24 ^ 2 then "Sket" else "ailleurs"
end

local objective = findObjective()
local label = objective:FindFirstChildOfClass("TextLabel") :: TextLabel
local start = os.clock()
local text, since, where = "", start, "?"
RunService.RenderStepped:Connect(function()
	local now = if objective.Visible then label.Text else ""
	if now ~= text then
		local clock = os.clock()
		if text ~= "" then
			journal.Value ..= string.format("%.1f\t%.1f\t%s\t%s\n", since - start, clock - since, where, text)
		end
		text, since, where = now, clock, place()
	end
end)

-- Cette méthode permet de nommer ce que montre le chemin de points : le lieu connu le plus proche de son dernier point.
local function pointed(): string
	local root = player.Character and player.Character.PrimaryPart
	local last, far = nil, 0
	for _, item in workspace:GetChildren() do
		if root and item.Name == "TrailDot" and (item.Position - root.Position).Magnitude > far then
			last, far = item.Position, (item.Position - root.Position).Magnitude
		end
	end
	if not last then
		return "tout près"
	end
	local places =
		{ cuve = Layout.WORKSHOPS[4], crane = Layout.welcomeAt(4), grand_dessin = Layout.BIG, distributeur = Layout.DISPENSER }
	for name, shop in Layout.SHOPS do
		places[name] = shop.counter
	end
	for name, spot in Layout.CHARACTERS do
		places[name] = spot
	end
	for _, spot in Layout.SCENERY do
		places[spot.id] = spot
	end
	local best, gap = "?", math.huge
	for name, spot in places do
		local distance = math.sqrt((spot.x - last.X) ^ 2 + (spot.z - last.Z) ^ 2)
		if distance < gap then
			best, gap = name, distance
		end
	end
	return best
end

local arrowSince: number?, arrowGoal, arrowPlace = nil, "", ""
RunService.RenderStepped:Connect(function()
	local isShown = workspace:FindFirstChild("TrailArrow") ~= nil
	local goal = if isShown then pointed() else ""
	-- « tout près » : les points s'effacent avant la flèche, c'est encore le même passage
	local isSame = isShown and (goal == arrowGoal or goal == "tout près")
	if arrowSince and not isSame then
		journal.Value ..= string.format(
			"%.1f\t%.1f\t%s\tFLÈCHE vers %s\n",
			arrowSince - start,
			os.clock() - arrowSince,
			arrowPlace,
			arrowGoal
		)
		arrowSince = nil
	end
	if isShown and not arrowSince then
		arrowSince, arrowGoal, arrowPlace = os.clock(), goal, place()
	end
end)

-- Cette méthode permet de lister les cadres opaques affichés de l'interface, en pixels depuis le haut de l'écran.
local function frames()
	local list = {}
	local inset = GuiService:GetGuiInset()
	-- Cette méthode permet de descendre jusqu'au premier cadre peint : ce qu'il contient ne couvre rien de plus.
	local function visit(item: Instance)
		for _, child in item:GetChildren() do
			if child:IsA("GuiObject") and child.Visible then
				if child.BackgroundTransparency < 0.9 then
					local at, size = child.AbsolutePosition + inset, child.AbsoluteSize
					table.insert(list, { x = at.X, y = at.Y, w = size.X, h = size.Y, item = child })
				else
					visit(child)
				end
			end
		end
	end
	visit(hud)
	local top = gui:FindFirstChild("HudTop")
	if top then
		visit(top)
	end
	return list
end

-- Ce qui s'est vu dans le monde, par texte (ses chiffres remplacés par « # ») : fois, secondes, distance la plus grande
local signs: { [string]: any } = {}
local boards: { [BillboardGui]: boolean } = {}

-- Cette méthode permet de noter qu'un signe se voit à cet instant, à `far` studs du joueur.
local function see(name: string, far: number, dt: number)
	local sign = signs[name]
	if not sign then
		sign = { times = 0, seconds = 0, far = 0, last = -math.huge }
		signs[name] = sign
	end
	local now = os.clock()
	if now - sign.last > 0.5 then
		sign.times += 1
	end
	sign.last = now
	sign.seconds += dt
	sign.far = math.max(sign.far, far)
end

-- Cette méthode permet de lire une étiquette : ses textes affichés, chiffres effacés.
local function wordsOf(board: Instance): string
	local words = {}
	for _, item in board:GetDescendants() do
		if item:IsA("TextLabel") and item.Visible and item.Text ~= "" then
			table.insert(words, item.Text)
		end
	end
	return (string.gsub(table.concat(words, " / "), "%d[%d.,]*", "#"))
end

-- Cette méthode permet de suivre les étiquettes du monde et les anneaux qui apparaissent.
local function watch(item: Instance)
	if item:IsA("BillboardGui") then
		boards[item] = true
	elseif item.Name == "Ring" and item:IsA("BasePart") then
		local root = player.Character and player.Character.PrimaryPart
		task.defer(function()
			local gold = if item.Color.R > 0.9
					and item.Color.G > 0.7
					and item.Color.B < 0.4
				then "doré"
				else "de couleur"
			see(`anneau {gold}`, if root then (item.Position - root.Position).Magnitude else 0, 0.45)
		end)
	end
end
for _, place in { gui, workspace } do
	for _, item in place:GetDescendants() do
		watch(item)
	end
	place.DescendantAdded:Connect(watch)
end

RunService.RenderStepped:Connect(function(dt: number)
	local root = player.Character and player.Character.PrimaryPart
	local camera = workspace.CurrentCamera
	if not root then
		return
	end
	for board in boards do
		local at = board.Adornee :: BasePart?
		if board.Enabled and at and at:IsA("BasePart") and board:IsDescendantOf(game) then
			local place = at.CFrame * board.StudsOffsetWorldSpace
			local _, isOnScreen = camera:WorldToViewportPoint(place)
			local gap = (place - camera.CFrame.Position).Magnitude
			if isOnScreen and (board.MaxDistance <= 0 or board.MaxDistance == math.huge or gap < board.MaxDistance) then
				see(wordsOf(board), (at.Position - root.Position).Magnitude, dt)
			end
		end
	end
	local talk = gui:FindFirstChild("Talk")
	for _, mark in if talk then talk:GetChildren() else {} do
		if mark:IsA("GuiObject") and mark.Visible then
			see(`signe {wordsOf(mark)}`, 0, dt)
		end
	end
end)

local listing = Instance.new("BindableFunction")
listing.Name = "JournalSigns"
listing.OnInvoke = function(): string
	local lines = {}
	for name, sign in signs do
		table.insert(
			lines,
			{
				seconds = sign.seconds,
				text = string.format("%.0f s\t%d fois\t%.0f studs\t%s", sign.seconds, sign.times, sign.far, name),
			}
		)
	end
	table.sort(lines, function(a, b)
		return a.seconds > b.seconds
	end)
	for index, line in lines do
		lines[index] = line.text
	end
	return string.format("%.0f s de partie\n", os.clock() - start) .. table.concat(lines, "\n")
end
listing.Parent = workspace

local cover = Instance.new("BindableFunction")
cover.Name = "JournalCover"
cover.OnInvoke = function(): string
	local screen = workspace.CurrentCamera.ViewportSize
	local list, inset = frames(), GuiService:GetGuiInset().Y
	local all, under, total = 0, 0, 0
	for x = 1, screen.X, 3 do
		for y = 1, screen.Y, 3 do
			total += 1
			for _, frame in list do
				if x >= frame.x and x < frame.x + frame.w and y >= frame.y and y < frame.y + frame.h then
					all += 1
					under += if y > inset then 1 else 0
					break
				end
			end
		end
	end
	local out = {
		string.format("%dx%d, bandeau %d px", screen.X, screen.Y, inset),
		`libre {GuiService.TopbarInset}`,
		string.format("couvert %.1f %%, dont sous le bandeau %.1f %%", all / total * 100, under / total * 100),
	}
	-- Les commandes tactiles de Roblox comptent comme des boutons
	local touch = gui:FindFirstChild("TouchGui")
	if touch then
		for _, name in { "JumpButton", "ThumbstickStart", "ThumbstickFrame" } do
			local item = touch:FindFirstChild(name, true) :: GuiObject?
			if item and item.Visible then
				local at, size = item.AbsolutePosition + GuiService:GetGuiInset(), item.AbsoluteSize
				table.insert(out, string.format("%s %d,%d %dx%d", name, at.X, at.Y, size.X, size.Y))
			end
		end
	end
	for index, a in list do
		if a.item:IsA("GuiButton") then
			table.insert(out, string.format("%s %d,%d %dx%d", a.item.Name, a.x, a.y, a.w, a.h))
			if math.min(a.w, a.h) < 44 then
				table.insert(out, `TROP PETIT : {a.item.Name}`)
			end
		end
		for other = index + 1, #list do
			local b = list[other]
			if a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h then
				table.insert(out, `SE CHEVAUCHENT : {a.item.Name} et {b.item.Name}`)
			end
		end
	end
	return table.concat(out, "\n")
end
cover.Parent = workspace
