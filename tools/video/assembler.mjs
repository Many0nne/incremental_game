// Assemble l'opérateur (tournage.luau) et ce qu'il emploie (camera.luau, plans.luau) en un seul script de Studio : posé dans src/, il ne trouverait pas ses voisins.
// Appelé par plateau.mjs. Usage : node tools/video/assembler.mjs [sortie]   (sans sortie : à l'écran)
import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const ICI = dirname(fileURLToPath(import.meta.url));

// Cette methode permet de remplacer chaque `require("./nom")` par le contenu du fichier, dans une fonction appelee sur place.
export function assembler(nom) {
	return readFileSync(join(ICI, `${nom}.luau`), 'utf8').replace(/require\("\.\/(\w+)"\)/g, (_, autre) => `(function()\n${assembler(autre)}\nend)()`);
}

const seul = process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1];
const texte = seul ? assembler('tournage') : '';
if (seul && process.argv[2]) {
	writeFileSync(process.argv[2], texte);
	console.log(`${process.argv[2]} : ${texte.length} caractères`);
} else if (seul) {
	process.stdout.write(texte);
}
