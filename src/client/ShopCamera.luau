-- La caméra des boutiques : elle quitte le joueur, glisse d'un article à l'autre, puis revient en douceur là où il l'avait laissée, autour de lui.
-- Une seule règle : dès que quelque chose cloche (mort, personnage disparu), `cut` la rend à Roblox dans l'instant. Jamais de caméra perdue.
local ShopCamera = {}

-- Temps pour rejoindre l'étagère, pour passer d'un article au suivant, et pour revenir
local ENTER, GLIDE, LEAVE = 0.45, 0.32, 0.35

-- `offset` : la caméra du joueur, par rapport à lui ; `from`, `goal`, `age`, `seconds` : le trajet en cours ; `isLeaving` : elle rentre
local state: any = nil

-- Cette méthode permet de savoir si la caméra est hors des mains du joueur.
function ShopCamera.isOn(): boolean
	return state ~= nil
end

-- Cette méthode permet de savoir si elle est assez près de l'étagère pour que les corps des joueurs la gênent.
function ShopCamera.isClose(): boolean
	return state ~= nil and not state.isLeaving and (state.hasArrived or state.age > state.seconds * 0.4)
end

-- Cette méthode permet de commencer un trajet depuis là où elle est.
local function head(goal: CFrame?, seconds: number)
	state.from, state.goal, state.age, state.seconds = workspace.CurrentCamera.CFrame, goal, 0, seconds
end

-- Cette méthode permet de quitter le joueur pour se placer en `goal`, ou d'y glisser si elle l'a déjà quitté ; `root` : le corps du joueur ; `seconds` : durée
-- du trajet, s'il est plus long que d'habitude (la longue-vue, le réveil du château).
function ShopCamera.go(goal: CFrame, root: BasePart, seconds: number?)
	local camera = workspace.CurrentCamera
	if not state then
		state = { offset = camera.CFrame - root.Position, hasArrived = false }
		head(goal, seconds or ENTER)
	else
		-- Rappelée alors qu'elle rentrait : elle repart, sans oublier où elle doit revenir
		state.hasArrived = state.hasArrived and not state.isLeaving
		state.isLeaving = false
		head(goal, GLIDE)
	end
	camera.CameraType = Enum.CameraType.Scriptable
end

-- Cette méthode permet de changer de place sans glisser : l'écran vient de changer de taille.
function ShopCamera.fit(goal: CFrame)
	if state and not state.isLeaving then
		state.goal = goal
	end
end

-- Cette méthode permet de la ramener vers le joueur, qui a pu marcher entre-temps ; `seconds` : comme pour `go`.
function ShopCamera.leave(seconds: number?)
	if state and not state.isLeaving then
		state.isLeaving = true
		head(nil, seconds or LEAVE)
	end
end

-- Cette méthode permet de la rendre à Roblox tout de suite.
function ShopCamera.cut()
	if state then
		state = nil
		workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	end
end

-- Cette méthode permet de la conduire à chaque image, après la caméra de Roblox ; `root` : le corps du joueur, nil s'il n'en a plus.
function ShopCamera.step(dt: number, root: BasePart?)
	if not state then
		return
	elseif not root or not root.Parent then
		ShopCamera.cut()
		return
	end
	state.age += dt
	local t = math.min(state.age / state.seconds, 1)
	local eased = 1 - (1 - t) ^ 3
	local goal = if state.isLeaving then state.offset + root.Position else state.goal
	local camera = workspace.CurrentCamera
	-- Une réapparition la remet en « Custom » : on la reprend tant que la boutique est ouverte
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = state.from:Lerp(goal, eased)
	camera.Focus = goal * CFrame.new(0, 0, -6)
	if t >= 1 then
		if state.isLeaving then
			ShopCamera.cut()
		else
			state.hasArrived = true
		end
	end
end

return ShopCamera
