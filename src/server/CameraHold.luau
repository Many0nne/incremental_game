-- Pourquoi la caméra d'un joueur est tenue : un KO, un vol soufflé par la baleine, parfois les deux à la fois. Elle ne lui est rendue qu'une fois la
-- dernière raison partie. Calcul pur, testé hors Roblox ; server/init règle la caméra.
local CameraHold = {}

-- Cette méthode permet de commencer à compter les raisons de tenir une caméra.
function CameraHold.new()
	return { marks = {} :: { [string]: number }, last = 0 }
end

-- Cette méthode permet de tenir la caméra pour `reason` ("ko", "flight") ; reprise pour la même raison, la fin de la précédente ne compte plus.
function CameraHold.take(hold, reason: string)
	hold.last += 1
	hold.marks[reason] = hold.last
end

-- Cette méthode permet de lire la marque d'une raison lorsqu'elle va finir, à redonner à `free` ; nil si elle ne tient rien.
function CameraHold.mark(hold, reason: string): number?
	return hold.marks[reason]
end

-- Cette méthode permet de lever une raison, si elle n'a pas été reprise depuis `mark` ; vrai si plus rien ne tient la caméra.
function CameraHold.free(hold, reason: string, mark: number?): boolean
	if hold.marks[reason] == mark then
		hold.marks[reason] = nil
	end
	return next(hold.marks) == nil
end

return table.freeze(CameraHold)
