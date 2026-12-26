-- L'opérateur : filme un plan de plans.luau dans une partie Studio, avec la même caméra que la prévisualisation. Il tourne côté Client,
-- le temps du tournage : `plateau.mjs on` l'assemble avec camera.luau et plans.luau dans `src/client/Film.client.luau`, `off` l'y supprime. Il ne touche qu'à la caméra, au trajet du joueur et à
-- l'interface de cet écran : rien de ce qu'on voit n'est ajouté. Marche à suivre complète : docs/design/video.md.
-- Attributs de workspace : `Film` = "05" lance la prise du plan 05, "stop" rend la caméra ; `FilmSays` : où il en est, puis le compte rendu de la prise.
-- `FilmTry` : du JSON qui remplace des champs d'un plan le temps d'un essai, { "05": { "fov": 30 } } : on règle un cadre sans relancer la partie, puis on le recopie dans plans.luau.
-- Chaque prise commence et finit par un clap, l'écran magenta un court instant : montage.mjs y coupe tout seul.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Camera = require("./camera")
local Plans = require("./plans")

local CLAP = 0.15
-- Assez fluide pour servir : images par seconde au moins, plus longue image en secondes au plus. Mêmes seuils que enregistrer.mjs
local ENOUGH, STALL = 40, 0.09
-- Marge filmée après la fin du plan, pour choisir la coupe
local TAIL = 0.8
-- Sans son signal au bout de tant de secondes, la prise est abandonnée
local PATIENCE = 25
local MAGENTA = Color3.fromRGB(255, 0, 255)
-- Là où le jeu range ce qui donne le signal : client/MonsterView, client/PuffView, client/PageView
local CUES = { monster = "Monsters", rise = "Puffs", page = "TurningPage" }
-- Ce que le serveur annonce d'un monstre (server/Monsters) : il arme son coup, il éclate
local ACTS = { windup = true, dead = true }
-- Le grand crayon se pose, lui, tout droit dans workspace (client/PencilView)
local PENCIL = "GiantPencil"
-- L'atelier pour lequel les plans `home` sont écrits, et l'écart d'un atelier au suivant (Layout.WORKSHOPS)
local HOME, STEP = 3, 30

local player = Players.LocalPlayer
local gui = player:WaitForChild("PlayerGui")
-- La prise en cours : { plan, since : depuis le clap, cueAt, follow, frames, filmed : secondes sans les claps, worst, hidden, link }
local take: any = nil

-- Cette méthode permet de dire où en est le tournage à qui le pilote.
local function say(words: string)
	workspace:SetAttribute("FilmSays", words)
end

-- Le clap : un écran plein, par-dessus tout
local clap = Instance.new("ScreenGui")
clap.Name, clap.IgnoreGuiInset, clap.DisplayOrder, clap.ResetOnSpawn = "FilmClap", true, 1000, false
clap.Enabled = false
local sheet = Instance.new("Frame")
sheet.Size, sheet.BackgroundColor3, sheet.BorderSizePixel = UDim2.fromScale(1, 1), MAGENTA, 0
sheet.Parent = clap
clap.Parent = gui

-- Cette méthode permet de cacher ou de rendre l'interface du jeu et celle de Roblox, sauf pour un plan qui la montre (`hud`).
local function dress(isBare: boolean)
	-- La flèche de la souris est dessinée par le jeu : l'enregistreur ne peut pas l'enlever
	UserInputService.MouseIconEnabled = not isBare
	pcall(function()
		StarterGui:SetCore("TopbarEnabled", not isBare)
	end)
	if isBare then
		for _, screen in gui:GetChildren() do
			if screen:IsA("ScreenGui") and screen ~= clap and screen.Enabled then
				screen.Enabled = false
				table.insert(take.hidden, screen)
			end
		end
	else
		for _, screen in if take then take.hidden else {} do
			screen.Enabled = true
		end
	end
end

-- Cette méthode permet de trouver l'acteur que suit le plan ; nil s'il n'est pas à l'image.
local function anchorOf(on: string): Vector3?
	local root = player.Character and player.Character.PrimaryPart
	if on == "player" then
		return root and root.Position
	end
	local folder = workspace:FindFirstChild(if on == "monster" then "Monsters" else "Scribbles")
	for _, part in if folder then folder:GetChildren() else {} do
		if part.Name == "Sticker" then
			for _, image in if on == "monster" then {} else part:GetDescendants() do
				if string.find(image.Name, `{on}_`, 1, true) then
					return part.Position
				end
			end
			if on == "monster" then
				return part.Position
			end
		end
	end
	return nil
end

-- Cette méthode permet de savoir de combien décaler un plan `home` pour qu'il tombe devant l'atelier du joueur.
local function shiftOf(plan: any): number
	return if plan.home then ((player:GetAttribute("Workshop") or HOME) - HOME) * STEP else 0
end

-- Cette méthode permet de savoir si une pièce porte une image dont le nom contient `word`.
local function carries(part: Instance, word: string): boolean
	for _, image in part:GetDescendants() do
		if string.find(image.Name, word, 1, true) then
			return true
		end
	end
	return false
end

-- Cette méthode permet de rendre la caméra et l'interface au jeu.
local function release()
	if take then
		dress(false)
		if take.counter then
			take.counter.Enabled = true
		end
		if take.link then
			take.link:Disconnect()
		end
	end
	take, clap.Enabled = nil, false
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	workspace.CurrentCamera.FieldOfView = 70
end

-- Cette méthode permet de préparer une prise : le joueur à sa marque, l'interface cachée, l'oreille tendue vers le signal du plan.
local function begin(plan: any)
	release()
	take = { plan = plan, since = -CLAP, cueAt = nil, follow = {}, frames = 0, filmed = 0, worst = 0, hidden = {} }
	if not plan.hud then
		dress(true)
	end
	local character = player.Character
	if #plan.walk > 0 and character and character.PrimaryPart then
		local x, z = Camera.walk(plan.walk, 0)
		local mark = Vector3.new(x + shiftOf(plan), character.PrimaryPart.Position.Y, z)
		-- Tourné vers ce qu'il peint (`face`) : son pinceau l'atteint de là, comme en jeu
		local face = plan.face
		character:PivotTo(
			if face
				then CFrame.lookAt(mark, Vector3.new(face[1] + shiftOf(plan), mark.Y, face[2]))
				else CFrame.new(mark)
		)
	end
	if ACTS[plan.cue] then
		local own = take
		own.link = ReplicatedStorage:WaitForChild("Remotes").Events.OnClientEvent:Connect(function(events)
			for _, event in events do
				if event.type == "monster" and event.act == plan.cue and own.since > 0 and not own.cueAt then
					own.cueAt = own.since
					say(`{plan.id} : signal`)
				end
			end
		end)
	elseif plan.cue then
		local own = take
		local isPencil = plan.cue == "pencil"
		local folder = if isPencil then workspace else workspace:FindFirstChild(CUES[plan.cue])
		if not folder then
			release()
			say(`{plan.id} : dossier {CUES[plan.cue]} introuvable, le jeu a changé`)
			return
		end
		own.link = folder.ChildAdded:Connect(function(child: Instance)
			if isPencil and child.Name ~= PENCIL then
				return
			elseif plan.only and not carries(child, plan.only) then
				-- Un autre dessin se lève : ce n'est pas le bon
				return
			end
			if own.since > 0 and not own.cueAt then
				own.cueAt = own.since
				say(`{plan.id} : signal`)
			end
		end)
	else
		take.cueAt = 0
	end
	local size = workspace.CurrentCamera.ViewportSize
	local shape = if math.abs(size.X / size.Y - 16 / 9) > 0.01 then ", PAS EN 16:9" else ""
	say(`{plan.id} : {if plan.paint then "tenir F, " else ""}ça tourne en {size.X} x {size.Y}{shape}`)
end

-- Cette méthode permet de conclure une prise : ce que montage.mjs doit savoir, et si elle est assez fluide pour servir.
local function finish()
	local plan, own = take.plan, take
	local rate = own.frames / own.filmed
	local isSmooth = rate >= ENOUGH and own.worst <= STALL
	release()
	say(
		string.format(
			"%s : %s, signal %.2f, %.0f images/s, pire image %.0f ms",
			plan.id,
			if isSmooth then "bonne" else "à refaire",
			own.cueAt,
			rate,
			own.worst * 1000
		)
	)
end

-- Cette méthode permet de conduire la prise à chaque image, après tout ce que le jeu fait de la caméra.
local function step(dt: number)
	if not take then
		return
	end
	local own, plan = take, take.plan
	own.since += dt
	local camera = workspace.CurrentCamera
	local since = if own.cueAt then own.since - own.cueAt else 0
	local time = Camera.clock(plan, since)
	if not plan.free then
		local anchor = if plan.on then anchorOf(plan.on) else nil
		-- Un acteur sorti du champ : le cadre reste où il était
		anchor = anchor or own.follow.at
		local at = if anchor then Camera.follow(own.follow, anchor, dt, plan.lag) else nil
		local eye, look, fov = Camera.frame(plan, time, at)
		local shift = Vector3.new(shiftOf(plan), 0, 0)
		eye, look = eye + shift, look + shift
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(eye, look)
		camera.Focus = CFrame.new(look)
		camera.FieldOfView = fov
	end
	local length = Camera.length(plan)
	local tail = plan.tail or TAIL
	local isOver = own.cueAt ~= nil and since > length + tail
	clap.Enabled = own.since < 0 or isOver
	if own.since > 0 and not isOver then
		own.frames += 1
		own.filmed += dt
		own.worst = math.max(own.worst, dt)
	end
	local character = player.Character
	-- Le compte d'encre collé aux pots (client/GearView) est énorme vu de près : le jeu le rallume, on le cache à chaque image. La jauge du haut, elle, reste dans les plans `hud`
	local counter = if character then character:FindFirstChild("InkCount") else nil
	for _, screen in if counter then counter:GetChildren() else {} do
		if screen:IsA("SurfaceGui") then
			screen.Enabled = false
			own.counter = screen
		end
	end
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if #plan.walk > 1 and humanoid then
		-- Un peu en avance sur sa marque, sinon il s'arrête à chaque image
		local x, z = Camera.walk(plan.walk, time + 0.12)
		humanoid:MoveTo(Vector3.new(x + shiftOf(plan), 0, z))
	end
	if isOver and since > length + tail + CLAP then
		finish()
	elseif not own.cueAt and own.since > PATIENCE then
		release()
		say(`{plan.id} : le signal n'est jamais venu, prise abandonnée`)
	end
end

RunService:BindToRenderStep("Film", Enum.RenderPriority.Last.Value + 1, step)
workspace:GetAttributeChangedSignal("Film"):Connect(function()
	local wanted = workspace:GetAttribute("Film")
	if not wanted or wanted == "" then
		return
	end
	-- Remis à vide : la même prise peut se redemander
	workspace:SetAttribute("Film", "")
	if wanted == "stop" then
		release()
		say("caméra rendue")
		return
	end
	for _, plan in Plans do
		if plan.id == wanted then
			local try = workspace:GetAttribute("FilmTry")
			local trial = table.clone(plan)
			for field, value in if try and try ~= "" then HttpService:JSONDecode(try)[plan.id] or {} else {} do
				trial[field] = value
			end
			begin(trial)
			return
		end
	end
	say(`plan {wanted} inconnu`)
end)
say("opérateur prêt")
