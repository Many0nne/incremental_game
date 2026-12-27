-- La visite d'une boutique : « E » au comptoir, la caméra se place devant un article, deux flèches passent au suivant, un bouton achète. On sort par
-- la même touche, en s'éloignant, ou à la mort. Ne décide de rien : le serveur vend (Sim), et répond par un événement.
-- Articles posés : ShelfView ; caméra : ShopCamera ; écran : ShopPanel ; places et mots : Shelves et ShopCard.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Album = require(Shared:WaitForChild("Album"))
local Layout = require(Shared:WaitForChild("Layout"))
local ModelKit = require(Shared:WaitForChild("ModelKit"))
local Odds = require(Shared:WaitForChild("Odds"))
local Premium = require(Shared:WaitForChild("Premium"))
local Rarity = require(Shared:WaitForChild("Rarity"))
local Shelves = require(Shared:WaitForChild("Shelves"))
local ShopCard = require(Shared:WaitForChild("ShopCard"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Zones = require(Shared:WaitForChild("Zones"))

local Audio = require(script.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local OddsView = require(script.Parent:WaitForChild("OddsView"))
local ShelfView = require(script.Parent:WaitForChild("ShelfView"))
local ShopCamera = require(script.Parent:WaitForChild("ShopCamera"))
local ShopPanel = require(script.Parent:WaitForChild("ShopPanel"))
local TroopView = require(script.Parent:WaitForChild("TroopView"))

local ShopView = { isOpen = false }

local WHITE = Color3.new(1, 1, 1)
-- L'appui qui ouvre ne compte ni pour sortir, ni pour acheter ; celui qui ferme ne rouvre pas
local DEAF, REST = 0.25, 0.4
-- Les corps des joueurs sont cachés de nouveau à ce rythme : ils changent de matériel, d'autres arrivent
local VEIL_EVERY = 0.1

local player = Players.LocalPlayer
local tierOf = Upgrades.reader(player)
local ask: any = nil
-- [boutique] = son invite
local prompts: { [string]: ProximityPrompt } = {}
-- La visite : boutique, articles dans l'ordre des étagères, celui qu'on regarde (sa clé, puis son rang)
local shop, list, at = "", {} :: { any }, 1
local clock, openedAt, closedAt = 0, 0, -10
local knownCopies: { [string]: number } = {}
local knownScreen = Vector2.zero
-- [pièce ou toile] = vrai : ce que la visite a caché chez les joueurs qui gênent
local veiled: { [Instance]: boolean } = {}
local veilAt = 0

-- Cette méthode permet de nommer la place d'un article sur son étagère : elle reste la même quand il change de rang (crans, cases vides).
local function keyOf(article): string
	local place = Shelves.place(shop, article.kind, article.tier)
	return `{article.kind} {math.round(place.x * 10)}`
end

-- Cette méthode permet de relire l'état des étagères du joueur.
local function restock()
	list = Shelves.sort(shop, Upgrades.shelf(shop, tierOf, knownCopies))
end

-- Cette méthode permet de calculer la place de la caméra devant l'article regardé, à l'écran du moment.
local function viewpoint(): CFrame
	local camera, article = workspace.CurrentCamera, list[at]
	local screen = camera.ViewportSize
	return Shelves.view(shop, article.kind, article.tier, camera.FieldOfView, screen.X / math.max(screen.Y, 1))
end

-- Cette méthode permet de trouver le corps du joueur, s'il est debout.
local function bodyOf(): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Cette méthode permet de remettre à la vue tout ce que la visite avait caché.
local function unveil()
	for item in veiled do
		if item:IsA("SurfaceGui") then
			item.Enabled = true
		else
			(item :: any).LocalTransparencyModifier = 0
		end
	end
	table.clear(veiled)
	TroopView.veil = nil
end

-- Cette méthode permet de cacher, pour ce joueur seulement, ceux qui se tiennent entre la caméra et l'étagère, lui compris : à deux au même
-- comptoir, chacun voit les articles.
local function veil()
	local counter = Layout.SHOPS[shop].counter
	local around = { x = counter.x, z = counter.z, radius = counter.radius + 6 }
	TroopView.veil = around
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if character and root and Layout.inside(around, root.Position.X, root.Position.Z) then
			for _, item in character:GetDescendants() do
				if item:IsA("BasePart") or item:IsA("Decal") then
					(item :: any).LocalTransparencyModifier = 1
					veiled[item] = true
				elseif item:IsA("SurfaceGui") and item.Enabled then
					item.Enabled = false
					veiled[item] = true
				end
			end
		end
	end
end

-- Cette méthode permet d'entrer en visite dans la boutique `id`, devant le premier article à vendre ; `budget` : voir Shelves.first.
function ShopView.open(id: string, budget: number?)
	local root = bodyOf()
	if ShopView.isOpen or not root or clock - closedAt < REST then
		return
	end
	shop = id
	restock()
	at = Shelves.first(list, budget)
	ShopView.isOpen, openedAt, veilAt = true, clock, 0
	ShopCamera.go(viewpoint(), root)
	ShopPanel.setShown(true)
	Audio.play("page", 1.3)
end

-- Cette méthode permet de sortir : la caméra revient en douceur vers le joueur, ou d'un coup s'il est mort (`isCut`).
function ShopView.close(isCut: boolean?)
	if isCut then
		ShopCamera.cut()
	end
	if not ShopView.isOpen then
		return
	end
	ShopView.isOpen, closedAt = false, clock
	OddsView.close()
	ShopPanel.setShown(false)
	unveil()
	ShopCamera.leave()
	Audio.play("page", 1.6)
end

-- Cette méthode permet de répondre à la touche de sortie, sans compter l'appui qui vient d'ouvrir.
function ShopView.leave()
	if OddsView.isOpen then
		-- D'abord les chances, posées par-dessus
		OddsView.close()
	elseif ShopView.isOpen and clock - openedAt > DEAF then
		ShopView.close()
	end
end

-- Cette méthode permet de glisser à l'article voisin (`side` : 1 le suivant, -1 le précédent) ; après le dernier, le premier.
function ShopView.turn(side: number)
	local root = bodyOf()
	if not ShopView.isOpen or not root or #list == 0 or OddsView.isOpen then
		return
	end
	at = (at - 1 + side) % #list + 1
	ShopCamera.go(viewpoint(), root)
	Audio.play("coin", 0.7)
end

-- Cette méthode permet de presser le bouton : demander l'achat, ou refuser d'un tremblement ce qui ne peut pas l'être.
function ShopView.buy()
	local article = list[at]
	if not ShopView.isOpen or not article or clock - openedAt < DEAF or OddsView.isOpen then
		return
	end
	local _, mood = ShopCard.button(article, player:GetAttribute("Coins") or 0)
	if mood == "buy" then
		ask(ShopCard.order(article))
	elseif mood ~= "mine" then
		ShopPanel.refuse()
		Audio.play("deny")
	end
end

-- Cette méthode permet d'ouvrir ou de fermer les chances de la boulette, lorsqu'on est devant elle.
function ShopView.odds()
	local article = list[at]
	if OddsView.isOpen or ShopView.isOpen and article and article.kind == "ball" then
		OddsView.toggle()
	end
end

-- Cette méthode permet de connaître ce que les grands bocaux de la boutique en Robux ajoutent aux pots de notre joueur.
local function jarShare(): number
	local view = Premium.read(function(name: string): any
		return player:GetAttribute(name)
	end)
	return if view.owned.jars then Premium.jars.share else 0
end

-- Cette méthode permet d'écrire les chances de la prochaine boulette, par rareté, garanties comprises.
local function chancesOf(album): { string }
	local texts = {}
	for rank, tier in Odds.of(album).tiers do
		texts[rank] = Rarity.percent(tier.odds)
	end
	return texts
end

-- Cette méthode permet de fêter un achat accepté par le serveur : l'article saute vers son joueur, qui le porte déjà. `kind`, `tier` : lequel ;
-- `words` : ce que le bouton en dit un instant.
function ShopView.confirm(kind: string, tier: number, words: string?)
	Audio.play("buy")
	TroopView.cheer(player.UserId, 1.8)
	if not ShopView.isOpen then
		return
	end
	local where = ShelfView.middle(shop, kind, tier)
	Effects.burst(where, { ModelKit.GOLD, ModelKit.PAINTS[1], ModelKit.PAINTS[2], WHITE }, 26, 6)
	ShelfView.take(shop, kind, tier, function()
		-- Juste sous la caméra : c'est de là que le joueur regarde
		return (workspace.CurrentCamera.CFrame * CFrame.new(0, -4.5, 1)).Position
	end)
	ShopPanel.cheer(words)
end

-- Cette méthode permet d'expliquer un refus du serveur, sur le bouton.
function ShopView.refuse(reason: string?)
	if ShopView.isOpen then
		-- Trop cher : le bouton rouge le dit déjà
		ShopPanel.refuse(if reason == "poor" then nil else Album.why(reason))
		Audio.play("deny")
	end
end

-- Cette méthode permet d'ouvrir ou de fermer une boutique qui n'est pas toujours là : ses étagères, et son invite.
function ShopView.setShown(id: string, isShown: boolean)
	ShelfView.setShown(id, isShown)
	local prompt = prompts[id]
	if prompt and prompt.Enabled ~= isShown then
		prompt.Enabled = isShown
	end
end

-- Cette méthode permet de poser l'invite « E » au comptoir de chaque boutique.
local function addPrompts(onTalk: (shop: string) -> ())
	for id, place in Layout.SHOPS do
		if Zones.isShopComing(id) then
			continue
		end
		local spot = Instance.new("Part")
		spot.Name = "Counter_" .. id
		spot.Size = Vector3.one
		spot.Transparency = 1
		spot.Anchored = true
		spot.CanCollide, spot.CanTouch, spot.CanQuery = false, false, false
		spot.Position =
			Vector3.new(place.counter.x, Layout.floorAt(place.counter.x, place.counter.z) + 4, place.counter.z)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ObjectText = Zones.SHOPS[id]
		prompt.ActionText = "Shop"
		-- Un peu moins loin que le serveur n'accepte : au kiosque, l'invite répond aussi devant le distributeur
		prompt.MaxActivationDistance = place.counter.radius - 3
		prompt.RequiresLineOfSight = false
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
		prompt.Triggered:Connect(function()
			onTalk(id)
		end)
		prompt.Parent = spot
		spot.Parent = workspace
		prompts[id] = prompt
	end
end

-- Cette méthode permet de garnir les boutiques et de poser leurs invites lorsque le client démarre. `request` envoie une demande au serveur ;
-- `onTalk` est appelée quand le joueur presse « E » à un comptoir.
function ShopView.start(request: (action: string, a: any, b: any) -> boolean, onTalk: (shop: string) -> ())
	ask = request
	ShelfView.start(tierOf)
	OddsView.start()
	ShopPanel.start({
		previous = function()
			ShopView.turn(-1)
		end,
		next = function()
			ShopView.turn(1)
		end,
		buy = ShopView.buy,
		leave = ShopView.leave,
		odds = ShopView.odds,
	})
	addPrompts(onTalk)
end

-- Cette méthode permet de faire vivre la visite à chaque image. `album` : le carnet lu (Album.read), `coins` : ses pièces, `isCovered` : une
-- boulette s'ouvre par-dessus.
function ShopView.step(dt: number, album, coins: number, isCovered: boolean)
	clock += dt
	local root = bodyOf()
	if not root and (ShopView.isOpen or ShopCamera.isOn()) then
		ShopView.close(true)
	elseif root and ShopView.isOpen and not Shelves.isNear(shop, root.Position.X, root.Position.Z, Shelves.LEAVE) then
		ShopView.close()
	end
	if ShopView.isOpen then
		knownCopies = album.copies
		local key = keyOf(list[at])
		restock()
		for index, article in list do
			if keyOf(article) == key then
				at = index
			end
		end
		local screen = workspace.CurrentCamera.ViewportSize
		if screen ~= knownScreen then
			knownScreen = screen
			ShopCamera.fit(viewpoint())
		end
		local article = list[at]
		local words, mood = ShopCard.button(article, coins)
		ShopPanel.setShown(not isCovered)
		ShopPanel.step(dt, {
			article = article,
			key = `{shop} {key}`,
			effect = ShopCard.effect(article, tierOf, jarShare()),
			button = words,
			mood = mood,
			pity = album.pity,
			chances = if article.kind == "ball" then chancesOf(album) else nil,
			promise = Album.promise(album),
			picture = function()
				return Shelves.place(shop, article.kind, article.tier),
					ShelfView.copy(shop, article.kind, article.tier),
					Shelves.stand(shop, article.kind, article.tier)
			end,
		})
		OddsView.step(album)
		if ShopCamera.isClose() and clock >= veilAt then
			veilAt = clock + VEIL_EVERY
			veil()
		end
	end
	ShopCamera.step(dt, root)
	ShelfView.step(dt)
end

return ShopView
