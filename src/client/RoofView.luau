-- Les toits des boutiques, et leur façade : pleins vus de la rue, ils s'effacent en douceur pour ce joueur seulement quand ils lui cacheraient la salle
-- ou lui-même (shared/Roofs). Bâtis par le serveur (Scenes.roof, Scenes.shop) ; effacés, la caméra de Roblox ne bondit pas devant eux. Le barrage du
-- quai s'efface de la même façon (RoofView.watch).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Roofs = require(Shared:WaitForChild("Roofs"))

local RoofView = {
	-- Nom de la carte qui porte un texte : elle s'efface avec lui
	CARD = "RoofCard",
}

-- Temps pour s'effacer, plus court que celui de passer la porte ; puis pour attendre, et pour revenir
local GO, REST, COME = 0.2, 0.3, 0.4
-- Les traits partent plus vite que les aplats : au travers d'un toit à demi effacé, leur coque noire salirait la vue
local LINE_RUSH = 2.5

-- [modèle ou nom] = { items, isHiding, isAway, clear : de 0 (plein) à 1 (effacé), rest : depuis quand il pourrait revenir, isStale : à repeindre }
local roofs: { [Instance]: any } = {}

-- Cette méthode permet de suivre ce qui doit s'effacer : `items` donne ses pièces du moment, `isHiding` (caméra, joueur, déjà effacé) dit quand. `isOut`
-- (caméra) : on est dans l'autre lieu, d'où on ne le voit jamais ; il part et revient alors d'un coup, sans attente ni fondu (la ville et la cité).
function RoofView.watch(
	key: any,
	items: () -> { Instance },
	isHiding: (Vector3, Vector3, boolean) -> boolean,
	isOut: ((Vector3) -> boolean)?
)
	local roof = {
		items = items,
		isHiding = isHiding,
		isOut = isOut,
		wasOut = false,
		isAway = false,
		clear = 0,
		rest = math.huge,
		isStale = true,
		isNew = true,
		-- À changer pour un modèle dont la coque noire, plus grosse, se verrait quand même
		rush = LINE_RUSH,
	}
	roofs[key] = roof
	return roof
end

-- Cette méthode permet de prendre en charge un toit qui arrive chez ce joueur ; ses pièces peuvent arriver après lui.
local function add(model: Instance)
	local shop = model:GetAttribute(Roofs.SHOP) :: string
	local roof = RoofView.watch(model, function()
		return model:GetDescendants()
	end, function(eye, body, wasAway)
		return Roofs.isAway(shop, eye, body, wasAway)
	end)
	model.DescendantAdded:Connect(function()
		roof.isStale = true
	end)
end

-- Cette méthode permet de rendre transparent, pour ce joueur, tout ce qui fait un toit : pièces, images et texte ; `rush` : de combien ses traits
-- partent plus vite.
local function paint(items: { Instance }, clear: number, rush: number)
	-- Départ et arrivée en douceur
	local eased = clear * clear * (3 - 2 * clear)
	for _, item in items do
		if item:IsA("BasePart") or item:IsA("Decal") then
			local isLine = item.Name == "Edge" or string.find(item.Name, "Line$") ~= nil
			(item :: any).LocalTransparencyModifier = if isLine then math.min(eased * rush, 1) else eased
		elseif item:IsA("TextLabel") then
			item.TextTransparency = eased
		elseif item:IsA("Frame") and item.Name == RoofView.CARD then
			-- La carte derrière un texte, et son trait : restée pleine, elle faisait un panneau blanc et vide
			item.BackgroundTransparency = eased
		elseif item:IsA("UIStroke") then
			item.Transparency = math.min(eased * rush, 1)
		end
	end
end

-- Cette méthode permet de suivre les toits lorsque le client démarre.
function RoofView.start()
	CollectionService:GetInstanceAddedSignal(Roofs.TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Roofs.TAG):Connect(function(model)
		roofs[model] = nil
	end)
	for _, model in CollectionService:GetTagged(Roofs.TAG) do
		add(model)
	end
end

-- Cette méthode permet d'effacer ou de remettre chaque toit, une fois la caméra posée ; `body` : le joueur, nil s'il n'a plus de corps : rien ne change alors.
function RoofView.step(dt: number, body: Vector3?)
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, roof in roofs do
		local isOut = roof.isOut ~= nil and roof.isOut(eye)
		local isCut = isOut ~= roof.wasOut
		roof.wasOut = isOut
		if isCut then
			roof.isAway, roof.rest = isOut, math.huge
		end
		if body and not isOut then
			local mustGo = roof.isHiding(eye, body, roof.isAway)
			roof.rest = if mustGo then 0 else roof.rest + dt
			roof.isAway = mustGo or roof.rest < REST
		end
		local goal = if roof.isAway then 1 else 0
		if roof.isNew and body then
			-- Il arrive alors qu'on est déjà dedans : pas de fondu
			roof.clear, roof.isNew, roof.isStale = goal, false, true
		end
		if isCut then
			roof.clear, roof.isStale = goal, true
		end
		if roof.clear ~= goal or roof.isStale then
			roof.clear = if goal == 1 then math.min(roof.clear + dt / GO, 1) else math.max(roof.clear - dt / COME, 0)
			roof.isStale = false
			paint(roof.items(), roof.clear, roof.rush)
		end
	end
end

return RoofView
