-- Mise en forme des nombres affichés.
local Format = {}

-- Cette méthode permet d'écrire un entier avec des virgules de milliers lorsqu'on affiche de l'encre ou des pièces.
function Format.number(value: number): string
	local text = tostring(math.floor(value))
	local count = 1
	while count > 0 do
		text, count = string.gsub(text, "^(-?%d+)(%d%d%d)", "%1,%2")
	end
	return text
end

return table.freeze(Format)
