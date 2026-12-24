// Controle par pixels des images des lieux du monde ouvert. Lit les PNG livres (png/) et manifest.json. Aucune dependance.
// 1. Paires « teinte / fixe » : meme taille, aucun pixel plein dans les deux images a la fois (sinon la teinte bave sur le fixe).
// 2. Calques repetables (« repete » dans le manifeste) : rien de dessine sur les bords ou ils se raccordent.
// 3. Images posees au sol ou dressees : le pied touche bien le bas de l'image, a la marge pres.
// Usage : node assets/art/controle_monde.mjs
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { lire } from './lire_png.mjs';

const RACINE = dirname(fileURLToPath(import.meta.url));
const GROUPES = ['atelier', 'porte', 'ville', 'fete', 'prehistoire', 'docks', 'objets', 'monde', 'abysses'];
const manifeste = JSON.parse(readFileSync(join(RACINE, 'manifest.json'), 'utf8')).images;
const miennes = Object.keys(manifeste).filter((k) => GROUPES.includes(k.split('/')[0]));
const image = (cle) => lire(join(RACINE, manifeste[cle].fichier));
let echec = false;

// Cette methode permet de compter les pixels pleins (opacite superieure a 50 %) d'une bande de l'image.
function pleins(I, x0, y0, x1, y1) {
	let n = 0;
	for (let y = y0; y < y1; y++) for (let x = x0; x < x1; x++) if (I.px[(y * I.W + x) * 4 + 3] > 128) n++;
	return n;
}

for (const cle of miennes.filter((k) => manifeste[k].version === 'teinte')) {
	const T = image(cle), F = image(cle.replace(/_teinte$/, '_fixe'));
	let commun = 0, aucun = 0, tout = 0;
	if (T.W !== F.W || T.H !== F.H) { console.log(`${cle} : tailles differentes`); echec = true; continue; }
	for (let i = 0; i < T.W * T.H; i++) {
		const a = T.px[i * 4 + 3], b = F.px[i * 4 + 3];
		if (a > 128 && b > 128) commun++;
		if (a > 128 || b > 128) tout++;
		// trou : pixel a moitie couvert par chacune, plein dans aucune (une fente visible entre les deux)
		if (a > 40 && b > 40 && a <= 128 && b <= 128) aucun++;
	}
	if (commun || aucun) echec = true;
	console.log(`${cle} + fixe : ${T.W} x ${T.H}, ${tout} px pleins, ${commun} px communs, ${aucun} px de fente`);
}

for (const cle of miennes.filter((k) => manifeste[k].repete && !manifeste[k].repete.startsWith('non'))) {
	const I = image(cle), r = manifeste[cle].repete;
	// un calque repete en hauteur ne dessine rien en haut ni en bas ; un calque dont le fil va d'un bord a l'autre est exempte en largeur
	const hautBas = r.includes('hauteur') ? pleins(I, 0, 0, I.W, 2) + pleins(I, 0, I.H - 2, I.W, I.H) : 0;
	const cotes = r.includes('fil') ? 0 : pleins(I, 0, 0, 2, I.H) + pleins(I, I.W - 2, 0, I.W, I.H);
	if (hautBas || cotes) echec = true;
	console.log(`${cle} : repete ${r.split(':')[0].trim()} ; ${hautBas} px pleins en haut et en bas, ${cotes} px sur les cotes`);
}

let flottantes = 0;
for (const cle of miennes.filter((k) => manifeste[k].usage === 'silhouette' && manifeste[k].version !== 'teinte' && manifeste[k].version !== 'vitre' && manifeste[k].pied !== false)) {
	const [, y, , h] = manifeste[cle].boite, H = manifeste[cle].px[1], vide = H - (y + h);
	if (vide > 26) { console.log(`${cle} : le pied est a ${vide} px du bas de l'image`); flottantes++; echec = true; }
}
console.log(`pied des silhouettes : ${flottantes} image(s) flottante(s)`);
console.log(`${miennes.length} images controlees dans ${GROUPES.join(', ')}`);
process.exit(echec ? 1 : 0);
