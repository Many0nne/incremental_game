-- Correspondance entre les cases du champ et le plan (x, z), champ centré sur l'origine.
local Grid = {}

-- Cette méthode permet d'obtenir le centre d'une case lorsqu'on connaît son numéro (1 à colonnes × lignes).
function Grid.position(field, index: number): (number, number)
	local column = (index - 1) % field.columns
	local row = (index - 1) // field.columns
	return (column - (field.columns - 1) / 2) * field.cellSize, (row - (field.rows - 1) / 2) * field.cellSize
end

-- Cette méthode permet de connaître les demi-dimensions du champ lorsqu'on trace ses bords.
function Grid.halfSize(field): (number, number)
	return field.columns * field.cellSize / 2, field.rows * field.cellSize / 2
end

-- Cette méthode permet de savoir si un point est sur le champ, à une marge près, lorsque le joueur ou sa pointe bouge.
function Grid.contains(field, x: number, z: number, margin: number?): boolean
	local halfX, halfZ = Grid.halfSize(field)
	local extra = margin or 0
	return math.abs(x) <= halfX + extra and math.abs(z) <= halfZ + extra
end

return table.freeze(Grid)
