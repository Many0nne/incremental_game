// La bulle de quete et ses cases a cocher. La bulle est vide : le jeu y pose le dessin demande et autant de cases qu'il faut.
// bulle_fond s'etire en 9 tranches : les coins (64 px) portent le tremble de la main, le milieu de chaque bord est droit.
import { document_, ENCRE, TEINTE } from './style.mjs';

const OMBRE = '#b4bccf';
const svg = (W, H, corps) => `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">\n${corps}\n</svg>\n`;

// Cette methode permet de dessiner le fond de la bulle : papier blanc, encre noire, ombre decalee, coins inegaux.
function bulleFond() {
	const d = 'M 64 12 L 192 12 C 226 12, 244 32, 244 64 L 244 192 C 244 228, 224 244, 192 244 L 64 244 C 28 244, 12 226, 12 192 L 12 64 C 12 30, 30 12, 64 12 Z';
	const mine = 'M 64 24 L 192 24 C 220 24, 232 40, 232 64 L 232 192 C 232 220, 216 232, 192 232 L 64 232 C 36 232, 24 218, 24 192 L 24 64 C 24 38, 38 24, 64 24 Z';
	return svg(256, 256, `<path d="${d}" fill="${OMBRE}" transform="translate(5,6)"/><path d="${d}" fill="#fff" stroke="${ENCRE}" stroke-width="8" stroke-linejoin="round"/>` +
		`<path d="${mine}" fill="none" stroke="${TEINTE.bleu.pen}" stroke-width="2.5" stroke-dasharray="none" opacity=".35"/>`);
}

// Cette methode permet de dessiner la pointe de la bulle, a coller sous son bord bas : le haut de l'image recouvre le bord
// (ligne d'encre a y = 10), le blanc l'efface sur la largeur de la pointe, et les deux cotes repartent de ce bord.
function bulleQueue() {
	const blanc = 'M 20 2 L 84 2 L 84 10 C 72 30, 54 52, 26 66 C 34 46, 34 26, 24 10 Z';
	const cotes = 'M 16 10 L 24 10 C 34 26, 34 46, 26 66 C 54 52, 72 30, 84 10 L 92 10';
	return svg(112, 80, `<path d="M 24 10 C 34 26, 34 46, 26 66 C 54 52, 72 30, 84 10 Z" fill="${OMBRE}" transform="translate(5,6)"/><path d="${blanc}" fill="#fff"/>` +
		`<path d="${cotes}" fill="none" stroke="${ENCRE}" stroke-width="8" stroke-linecap="butt" stroke-linejoin="round"/>`);
}

// Cette methode permet de dessiner une case a cocher : un carre trace a main levee, dont les traits depassent aux coins ;
// cochee, un grand coup de crayon vert la traverse et deborde.
function caseACocher(cochee) {
	const carre = 'M 22 26 L 100 22 L 104 100 L 26 104 Z';
	const depasse = 'M 14 27 L 22 26 M 100 22 L 101 12 M 104 100 L 112 100 M 26 104 L 25 113';
	const coche = 'M 30 62 C 40 70, 50 84, 56 96 C 68 62, 90 30, 120 8';
	let corps = `<g filter="url(#wobDoux)" stroke-linecap="round" stroke-linejoin="round"><path d="${carre}" fill="${OMBRE}" transform="translate(4,5)"/>` +
		`<path d="${carre}" fill="#fff" stroke="${ENCRE}" stroke-width="7"/><path d="${depasse}" fill="none" stroke="${ENCRE}" stroke-width="7"/></g>`;
	if (cochee) {
		corps += `<g stroke-linecap="round" stroke-linejoin="round" fill="none"><g filter="url(#wobDoux)"><path d="${coche}" stroke="${ENCRE}" stroke-width="21"/><path d="${coche}" stroke="${TEINTE.vert.base}" stroke-width="12"/>` +
			`<path d="M 36 64 C 44 72, 50 80, 55 88" stroke="#fff" stroke-width="3" opacity=".6"/></g></g>`;
	}
	return document_(128, 128, corps, { tremble: 5 });
}

// Cette methode permet de lister les images de l'interface de quete : fond etirable, pointe, case vide et case cochee.
export function images() {
	return [
		{ groupe: 'interface', nom: 'bulle_fond', W: 256, H: 256, svg: bulleFond(), meta: { tranche: [64, 64, 192, 192], usage: 'fond de bulle etirable en 9 tranches ; zone utile a 28 px des bords' } },
		{ groupe: 'interface', nom: 'bulle_queue', W: 112, H: 80, svg: bulleQueue(), meta: { usage: 'pointe a coller sous la bulle, a la meme echelle : le haut de l\'image de la pointe se pose 22 px au-dessus du bas de l\'image de la bulle' } },
		{ groupe: 'interface', nom: 'case_vide', W: 128, H: 128, svg: caseACocher(false), meta: { usage: 'case a cocher vide' } },
		{ groupe: 'interface', nom: 'case_cochee', W: 128, H: 128, svg: caseACocher(true), meta: { usage: 'case cochee, meme cadrage que case_vide : la coche deborde en haut a droite' } },
	];
}
