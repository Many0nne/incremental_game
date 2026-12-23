-- Règles du geste de peinture : on peint tant que le bouton est maintenu. Le pinceau est toujours en main. Calcul pur, testé hors Roblox.
local PaintHold = {
	-- Un clic donné pendant que le pinceau revient compte encore ce temps-là : cliquer vite ne perd pas de coup
	BUFFER = 0.15,
}

-- Cette méthode permet de préparer la mémoire du geste lorsque le client démarre.
function PaintHold.new()
	return { isDown = false, queuedUntil = -math.huge }
end

-- Cette méthode permet de savoir si un personnage est debout : le seul cas où il ne peint pas, pour le client comme pour le serveur.
function PaintHold.isUp(character: Model?): boolean
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

-- Cette méthode permet de noter un appui ; `canPaint` : joueur debout, aucun menu ouvert. Sans cela, l'appui ne compte
-- pas : il faudra appuyer de nouveau.
function PaintHold.press(hold, now: number, canPaint: boolean)
	if canPaint then
		hold.isDown, hold.queuedUntil = true, now + PaintHold.BUFFER
	end
end

-- Cette méthode permet de noter que le bouton est relâché : un clic trop bref pour avoir déjà peint garde son coup.
function PaintHold.release(hold)
	hold.isDown = false
end

-- Cette méthode permet d'oublier l'appui en cours lorsque le bouton n'est plus sûr (fenêtre quittée, menu, mort).
function PaintHold.cancel(hold)
	hold.isDown, hold.queuedUntil = false, -math.huge
end

-- Cette méthode permet de savoir, à chaque image, si un coup part ; `isReady` : la cadence du pinceau le permet.
function PaintHold.step(hold, now: number, canPaint: boolean, isReady: boolean): boolean
	if not canPaint then
		PaintHold.cancel(hold)
		return false
	end
	if not isReady or not (hold.isDown or now <= hold.queuedUntil) then
		return false
	end
	hold.queuedUntil = -math.huge
	return true
end

return table.freeze(PaintHold)
