// Controle par pixels des images qui se repetent (champ `repete` du manifeste) : d'un bord a l'autre, l'ecart doit rester celui de deux colonnes voisines,
// sinon une couture se voit a chaque repetition. Lit les PNG livres (png/) et manifest.json. Aucune dependance.
// Usage : node assets/art/controle_raccord.mjs [filtre...]   (filtre = morceau de cle ; sans filtre : toutes les images « largeur » du chateau et de la cite)
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { lire } from './lire_png.mjs';

const RACINE = dirname(fileURLToPath(import.meta.url));
const manifeste = JSON.parse(readFileSync(join(RACINE, 'manifest.json'), 'utf8')).images, filtres = process.argv.slice(2);
let echec = false;

// Cette methode permet de mesurer l'ecart moyen (0 a 255, opacite comprise) entre deux lignes de pixels.
function ecart(I, a, b, n) {
	let s = 0;
	for (let i = 0; i < n; i++) { const p = a(i) * 4, q = b(i) * 4, x = I.px[p + 3] / 255, y = I.px[q + 3] / 255; for (let c = 0; c < 3; c++) s += Math.abs(I.px[p + c] * x + 255 * (1 - x) - I.px[q + c] * y - 255 * (1 - y)); }
	return s / n / 3;
}

for (const [cle, info] of Object.entries(manifeste)) {
	if (typeof info.repete !== 'string' || (filtres.length && !filtres.some((m) => cle.includes(m)))) continue;
	const I = lire(join(RACINE, info.fichier)), { W, H } = I;
	const sens = [['largeur', W, (x) => (i) => i * W + x, H], ['hauteur', H, (y) => (i) => y * W + i, W]].filter(([nom]) => info.repete.includes(nom));
	for (const [nom, long, ligne, n] of sens) {
		const bord = ecart(I, ligne(long - 1), ligne(0), n);
		// la reference : les ecarts entre lignes voisines, partout ailleurs ; une couture depasse les plus grands d'entre eux
		const autres = Array.from({ length: long - 1 }, (_, k) => ecart(I, ligne(k), ligne(k + 1), n)).sort((a, b) => a - b), haut = autres[Math.floor(autres.length * 0.99)];
		const mal = bord > haut * 1.15;
		if (mal) echec = true;
		console.log(`${cle} (${nom}) : au raccord ${bord.toFixed(2)} ; entre voisines ${autres[autres.length >> 1].toFixed(2)} au milieu, ${haut.toFixed(2)} au plus (99 %)${mal ? '   << couture visible' : ''}`);
	}
}
process.exit(echec ? 1 : 0);
