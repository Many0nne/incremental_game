-- Trouver une touche par la lettre écrite dessus. Un `KeyCode` désigne une place sur un clavier QWERTY, pas une lettre : en AZERTY, `KeyCode.M` est
-- la touche « , », et la touche marquée M est `KeyCode.Semicolon` (#112).
-- Règle : A, Q, W, Z et M changent de place d'un clavier à l'autre. Une commande qui porte une de ces lettres passe par `Keys.of` (la lettre compte) ou
-- `Keys.at` (la place compte, à côté des touches qui font marcher), et son étiquette écrit ce qu'il rend. Les autres lettres du jeu (N, J, G, E, F, C, B, V, O) sont à la même place partout, les chiffres aussi. `Keys.spec` le vérifie.
local UserInputService = game:GetService("UserInputService")

local Keys = {}

-- Touches qui peuvent porter une lettre, en plus des vingt-six
local OTHERS = {
	"Semicolon",
	"Comma",
	"Period",
	"Slash",
	"Quote",
	"LeftBracket",
	"RightBracket",
	"BackSlash",
	"Backquote",
	"Minus",
	"Equals",
}

-- [lettre] = { touche, étiquette } : cherchée une fois, la touche et son étiquette disent toujours la même chose
local known: { [string]: { any } } = {}

-- Cette méthode permet de savoir ce qui est écrit sur une touche du clavier branché, en majuscule ; vide si Roblox ne le sait pas.
local function nameOf(key: Enum.KeyCode): string
	return string.upper(UserInputService:GetStringForKeyCode(key))
end

-- Cette méthode permet de chercher la touche qui porte `letter`. Sans clavier, ou sur un clavier qui n'a pas cette lettre, on garde la place QWERTY et
-- l'étiquette dit ce qui y est écrit.
local function search(letter: string): { any }
	local usual = (Enum.KeyCode :: any)[letter]
	local written = nameOf(usual)
	if written == "" or written == letter then
		return { usual, letter }
	end
	for code = string.byte("A"), string.byte("Z") do
		local key = (Enum.KeyCode :: any)[string.char(code)]
		if nameOf(key) == letter then
			return { key, letter }
		end
	end
	for _, name in OTHERS do
		local key = (Enum.KeyCode :: any)[name]
		if nameOf(key) == letter then
			return { key, letter }
		end
	end
	return { usual, written }
end

-- Cette méthode permet d'obtenir la touche marquée `letter` (majuscule) sur le clavier du joueur, et ce que son étiquette doit écrire.
function Keys.of(letter: string): (Enum.KeyCode, string)
	known[letter] = known[letter] or search(letter)
	return known[letter][1], known[letter][2]
end

-- Cette méthode permet de garder la place QWERTY de `letter`, et d'obtenir ce qui est écrit dessus sur le clavier du joueur.
function Keys.at(letter: string): (Enum.KeyCode, string)
	local key = (Enum.KeyCode :: any)[letter]
	local written = nameOf(key)
	return key, if written == "" then letter else written
end

return Keys
