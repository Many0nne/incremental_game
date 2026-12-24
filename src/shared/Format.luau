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

-- Cette méthode permet d'écrire un nombre en cinq signes au plus lorsque la place manque : « 9999 », puis « 12.5k ». Arrondi vers le bas : un
-- bocal presque plein ne se dit jamais plein.
function Format.short(value: number): string
	if value < 10000 then
		return tostring(math.floor(value))
	end
	local tenths = math.floor(value / 100)
	return if tenths % 10 == 0 then `{tenths // 10}k` else `{tenths // 10}.{tenths % 10}k`
end

return table.freeze(Format)
