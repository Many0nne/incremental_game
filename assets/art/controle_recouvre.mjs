// Controle par pixels des paires « trait » / « rempli » : empilees au meme cadrage, le rempli doit recouvrir tout le trait
// (aucun pixel du trait ne doit depasser du rempli), sinon le dessin colorie laisse voir son crayon sur les bords.
// Lit les PNG livres (png/) et manifest.json. Aucune dependance.
// Usage : node assets/art/controle_recouvre.mjs [filtre...]   (filtre = morceau de cle, ex. « gomme » ; sans filtre : toutes les paires)
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { lire } from './lire_png.mjs';

const RACINE = dirname(fileURLToPath(import.meta.url));
const manifeste = JSON.parse(readFileSync(join(RACINE, 'manifest.json'), 'utf8')).images;
const filtres = process.argv.slice(2);
const paires = Object.keys(manifeste).filter((k) => k.endsWith('_trait') && manifeste[k.replace(/_trait$/, '_rempli')])
	.filter((k) => !filtres.length || filtres.some((m) => k.includes(m)));
let echec = false;

for (const cle of paires) {
	const autre = cle.replace(/_trait$/, '_rempli');
	const T = lire(join(RACINE, manifeste[cle].fichier)), R = lire(join(RACINE, manifeste[autre].fichier));
	if (T.W !== R.W || T.H !== R.H) { console.log(`${cle} : tailles differentes (${T.W} x ${T.H} et ${R.W} x ${R.H})`); echec = true; continue; }
	// decouvert : pixel franchement visible dans le trait (> 50 %) et franchement absent du rempli (< 50 %)
	// frange : pixel ou le trait est plus opaque que le rempli de plus de 16 / 255 (bord adouci qui depasse)
	let traits = 0, decouverts = 0, frange = 0, pire = 0;
	for (let i = 0; i < T.W * T.H; i++) {
		const at = T.px[i * 4 + 3], ar = R.px[i * 4 + 3];
		if (at > 16) traits++;
		if (at > 128 && ar < 128) decouverts++;
		if (at - ar > 16) frange++;
		if (at - ar > pire) pire = at - ar;
	}
	if (decouverts) echec = true;
	console.log(`${cle.replace(/_trait$/, '')} : ${T.W} x ${T.H}, ${traits} px de trait ; a decouvert ${decouverts} px ; frange qui depasse ${frange} px ; pire ecart d'opacite ${pire} / 255${decouverts ? '   << le rempli ne recouvre pas le trait' : ''}`);
}
if (!paires.length) { console.log('aucune paire trait / rempli pour ce filtre'); echec = true; }
process.exit(echec ? 1 : 0);
