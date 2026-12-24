-- La caméra ne finit jamais dans le trait d'un mur. Roblox l'arrête au ras de la pierre, or nos murs portent un contour noir qui en dépasse :
-- vue de l'intérieur, cette coque remplit tout l'écran. On la ramène donc un peu vers le joueur, juste assez pour voir le trait de dehors.
local RunService = game:GetService("RunService")

local CameraGuard = {}

-- Distance gardée avec un mur (le trait des immeubles fait 0,3)
local MARGIN = 0.6
-- Au-delà, Roblox voit au travers et n'arrête pas la caméra : nous non plus
local CLEAR = 0.25

local overlap: OverlapParams

-- Cette méthode permet de savoir si une pièce arrête la caméra : pleine, visible, et qui n'est pas le corps d'un joueur.
function CameraGuard.isWall(part): boolean
	-- Une façade effacée pour ce joueur (RoofView) ne compte plus, comme pour la caméra de Roblox
	local through = 1 - (1 - part.Transparency) * (1 - part.LocalTransparencyModifier)
	if not part.CanCollide or through >= CLEAR then
		return false
	end
	local model = part:FindFirstAncestorWhichIsA("Model")
	return not (model and model:FindFirstChildOfClass("Humanoid"))
end

-- Cette méthode permet de donner la place de la caméra, ramenée vers `focus` lorsque `walls`, les murs tout près d'elle, la touchent.
-- `cast` : lance une boule d'un point selon un vecteur, et rend la distance parcourue avant ces murs, ou nil.
function CameraGuard.hold(focus: Vector3, at: Vector3, walls: { any }, cast): Vector3
	local away = at - focus
	if #walls == 0 or away.Magnitude < MARGIN then
		return at
	end
	local free = cast(focus, away, walls)
	return if free then focus + away.Unit * free else at
end

-- Cette méthode permet de lancer la boule contre ces seuls murs.
local function cast(from: Vector3, way: Vector3, walls: { any }): number?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = walls
	local hit = workspace:Spherecast(from, MARGIN, way, params)
	return hit and hit.Distance
end

-- Cette méthode permet de corriger la caméra à chaque image, juste après que Roblox l'a placée ; celle des boutiques et des scènes n'est pas touchée.
local function step()
	local camera = workspace.CurrentCamera
	if camera.CameraType ~= Enum.CameraType.Custom then
		return
	end
	local at = camera.CFrame.Position
	local walls = {}
	for _, part in workspace:GetPartBoundsInRadius(at, MARGIN, overlap) do
		if CameraGuard.isWall(part) then
			table.insert(walls, part)
		end
	end
	local held = CameraGuard.hold(camera.Focus.Position, at, walls, cast)
	if held ~= at then
		camera.CFrame = camera.CFrame.Rotation + held
	end
end

-- Cette méthode permet de garder la caméra hors des murs lorsque le client démarre.
function CameraGuard.start()
	overlap = OverlapParams.new()
	overlap.RespectCanCollide = true
	RunService:BindToRenderStep("CameraGuard", Enum.RenderPriority.Camera.Value + 1, step)
end

return CameraGuard
