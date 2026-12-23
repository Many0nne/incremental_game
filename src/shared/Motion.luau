-- Les mouvements discrets du décor : la grande roue et ses nacelles, le bateau qui tangue, la fumée du volcan. Le serveur pose et étiquette les
-- pièces (Motion.mark) ; client/MotionView les anime. Lents, sans fin, sans rien demander au joueur.
local CollectionService = game:GetService("CollectionService")

local Motion = {
	TAG = "Motion",
	-- Attributs d'une pièce : son mouvement, ce autour de quoi elle bouge, son décalage dans le temps (radians)
	KIND = "MotionKind",
	PIVOT = "MotionPivot",
	PHASE = "MotionPhase",
	-- Un tour de grande roue, en secondes
	TURN_SECONDS = 48,
}

-- Cette méthode permet de confier une pièce au client ; `kind` : "spin" (tourne), "ride" (tourne en restant droite), "sail" (tangue) ou "smoke".
-- `pivot` : l'axe, dont le Z est celui de la rotation.
function Motion.mark(part: BasePart, kind: string, pivot: CFrame, phase: number?)
	part:SetAttribute(Motion.KIND, kind)
	part:SetAttribute(Motion.PIVOT, pivot)
	part:SetAttribute(Motion.PHASE, phase or 0)
	CollectionService:AddTag(part, Motion.TAG)
end

-- Cette méthode permet de situer une pièce au bout de `clock` secondes ; `home` : là où le serveur l'a posée.
function Motion.pose(kind: string, pivot: CFrame, home: CFrame, clock: number, phase: number): CFrame
	local offset = pivot:Inverse() * home
	if kind == "spin" then
		return pivot * CFrame.Angles(0, 0, -clock * 2 * math.pi / Motion.TURN_SECONDS) * offset
	elseif kind == "ride" then
		local at = pivot * CFrame.Angles(0, 0, -clock * 2 * math.pi / Motion.TURN_SECONDS) * offset
		return CFrame.new(at.Position) * home.Rotation
	elseif kind == "sail" then
		local beat = clock * 0.9 + phase
		return pivot
			* CFrame.new(0, math.sin(beat) * 0.35, 0)
			* CFrame.Angles(0, 0, math.sin(beat * 0.7) * 0.022)
			* offset
	end
	-- Une bouffée flotte au-dessus du cratère sans jamais s'en détacher
	local beat = clock * 0.55 + phase
	return home + Vector3.new(math.sin(beat * 0.6) * 1.6, math.sin(beat) * 1.3, 0)
end

return table.freeze(Motion)
