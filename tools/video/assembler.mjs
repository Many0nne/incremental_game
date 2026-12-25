// Assemble l'opérateur (tournage.luau) et ce qu'il emploie (camera.luau, plans.luau) en un seul texte, à donner au MCP Studio (`execute_luau`, côté Client) :
// il ne sait pas charger un fichier du dépôt. Usage : node tools/video/assembler.mjs [sortie]   (sans sortie : à l'écran)
import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const ICI = dirname(fileURLToPath(import.meta.url));

// Cette methode permet de remplacer chaque `require("./nom")` par le contenu du fichier, dans une fonction appelee sur place.
function assembler(nom) {
	return readFileSync(join(ICI, `${nom}.luau`), 'utf8').replace(/require\("\.\/(\w+)"\)/g, (_, autre) => `(function()\n${assembler(autre)}\nend)()`);
}

const texte = assembler('tournage');
if (process.argv[2]) {
	writeFileSync(process.argv[2], texte);
	console.log(`${process.argv[2]} : ${texte.length} caractères`);
} else {
	process.stdout.write(texte);
}
