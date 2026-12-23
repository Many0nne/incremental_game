// L'atelier du joueur : un petit garage d'artiste noye sous un seau de peinture renverse. La peinture, le rideau, le
// cadre et le fanion prennent la couleur du joueur (image « teinte ») ; le reste garde ses couleurs (image « fixe »).
// Avec lui : la cuve a visage, la plaque du nom, les trois cases du panneau d'equipe, le disque et la fleche au sol.
import { rond, eclat, ruban } from './style.mjs';
import { goutte } from './collection.mjs';
import { rect, poly, tourne, couleur, paire, crayonne } from './monde_kit.mjs';

// --- la facade : 24 studs de large, le panneau d'equipe dans l'ouverture (7 x 4 cases), la plaque au-dessus du rideau ------
const CASE = 46;
export const PANNEAU = [79, 264, 7 * CASE, 4 * CASE];
export const PLAQUE = [124, 180, 232, 40];
const SEAU = tourne(poly([-32, -38], [32, -38], [25, 38], [-25, 38]), -70, 0, 0, 420, 50);
const FACADE = {
	w: 480, h: 470, ancreBas: true,
	pieces: [
		{ d: rect(32, 172, 416, 280), c: 'creme' },
		{ d: rect(22, 448, 436, 20, 4), c: 'acier' },
		// trois essais de couleur sur le mur, comme sur le silo
		{ d: eclat(48, 296, 12, 7, 7, 3, 0.2), c: 'rouge', fin: true }, { d: eclat(47, 334, 12, 7, 7, 5, 0.6), c: 'jaune', fin: true }, { d: eclat(49, 372, 12, 7, 7, 8, 0.1), c: 'bleu', fin: true },
		{ d: rect(64, 238, 352, 212), c: 'blanc', t: true },
		{ d: rect(76, 254, 328, 194), c: 'blanc' },
		{ d: rect(56, 222, 368, 34, 12), c: 'blanc', t: true },
		{ d: rect(224, 250, 32, 12, 4), c: 'acier', fin: true },
		// le crayon plante dans le toit, son fanion
		{ d: poly([112, 34], [164, 48], [112, 64]), c: 'blanc', t: true },
		{ d: rect(84, 34, 30, 84), c: 'jaune' }, { d: poly([84, 34], [99, 6], [114, 34]), c: 'creme', fin: true }, { d: poly([93, 17], [99, 6], [105, 17]), c: 'encre', plat: true, fin: true },
		// le toit de tole, le seau couche, puis la peinture qui en sort, nappe le toit et coule sur la facade
		{ d: 'M 14 164 L 28 108 C 30 98, 38 94, 48 94 L 428 82 C 440 82, 448 88, 450 98 L 466 158 C 468 168, 462 174, 452 174 L 28 176 C 18 176, 12 172, 14 164 Z', c: 'gris' },
		{ d: SEAU, c: 'acier' },
		{
			d: 'M 178 106 C 204 92, 270 94, 308 84 C 336 76, 342 50, 358 28 C 368 14, 388 4, 400 10 L 378 72 C 400 80, 430 82, 446 98 L 462 152 C 466 176, 464 202, 462 236 C 460 250, 446 250, 446 236 L 446 210 C 446 200, 434 200, 434 210 L 434 312 C 434 326, 418 326, 418 312 L 418 204 C 416 192, 400 192, 398 204 L 398 216 C 398 226, 384 226, 384 216 L 382 178 C 374 162, 352 170, 340 162 C 322 152, 302 166, 282 158 C 260 150, 238 162, 218 152 C 198 144, 174 152, 166 134 C 162 122, 168 112, 178 106 Z',
			c: 'blanc', t: true,
		},
		{ d: 'M 392 458 C 392 446, 420 442, 442 444 C 462 444, 478 450, 476 460 C 474 470, 396 470, 392 458 Z', c: 'blanc', t: true },
	],
	lignes: [
		{ d: 'M 62 100 L 50 172 M 108 122 L 100 174 M 150 100 L 142 170', fin: true },
		{ d: 'M 70 234 L 410 234 M 70 245 L 410 245', fin: true },
		{ d: 'M 40 196 l 16 0 M 428 384 l 14 0 M 40 418 l 12 0 M 426 416 l 16 0', fin: true },
		{ d: 'M 410 30 L 446 44 M 404 46 L 440 60', fin: true },
		{ d: 'M 226 116 C 262 106, 300 104, 336 96', clair: true, fin: true }, { d: 'M 452 170 L 454 226', clair: true, fin: true },
		{ d: 'M 92 46 L 92 108', clair: true, fin: true },
	],
	reflets: [[240, 232, 60, 2.5, 0]],
};

// --- la cuve a visage : la grosse cuve de l'atelier actuel, regard en coin, sourcils fronces, sourire de travers -----------
const CUVE = {
	w: 300, h: 304, ancreBas: true,
	pieces: [
		{ d: 'M 40 92 L 40 270 C 40 302, 260 302, 260 270 L 260 92 Z', c: 'blanc' },
		{ d: 'M 34 236 C 34 264, 266 264, 266 236 L 266 274 C 266 310, 34 310, 34 274 Z', c: 'rouge' },
		{ d: 'M 26 78 C 26 112, 274 112, 274 78 L 274 100 C 274 136, 26 136, 26 100 Z', c: 'jaune' },
		{ d: rond(150, 78, 124, 32), c: 'jaune' },
		{ d: rond(150, 76, 102, 21), c: 'bleu', fin: true },
		{ d: goutte(222, 150, 1.5), c: 'bleu', fin: true },
		{ d: 'M 196 98 C 196 122, 204 138, 222 138 C 240 138, 248 122, 248 98 C 232 104, 212 104, 196 98 Z', c: 'bleu', fin: true },
	],
	lignes: [
		{ d: 'M 78 146 L 132 160' }, { d: 'M 206 164 L 174 166' },
		{ d: 'M 100 226 C 126 244, 160 242, 186 222 M 184 212 L 192 228' },
		{ d: 'M 56 150 L 56 226', clair: true, fin: true }, { d: 'M 92 70 C 120 62, 160 60, 190 64', clair: true, fin: true },
	],
	yeux: [{ x: 108, y: 186, r: 23 }, { x: 180, y: 190, r: 20 }],
	pupilles: [{ x: 116, y: 190, r: 10 }, { x: 187, y: 194, r: 9 }],
};

// --- la plaque du nom : un bout de carton tenu par deux adhesifs, vierge (le jeu ecrit le nom), etirable en largeur --------
const PLAQUE_NOM = {
	w: 300, h: 72,
	pieces: [
		{ d: 'M 12 14 L 150 10 L 288 13 L 290 58 L 150 62 L 10 59 Z', c: 'os' },
		{ d: tourne(rect(-22, -8, 44, 16, 2), -32, 0, 0, 24, 18), c: 'creme', fin: true },
		{ d: tourne(rect(-22, -8, 44, 16, 2), 28, 0, 0, 278, 18), c: 'creme', fin: true },
	],
	lignes: [],
};

// --- les trois cases du panneau d'equipe : vide (a toi, personne dedans), prise (le fond sous un gribouillis), a debloquer --
const CARRE = rect(8, 8, 84, 84, 14);
const CASE_VIDE = {
	w: 100, h: 100,
	pieces: [{ d: CARRE, c: 'blanc', fin: true }],
};
const CASE_PRISE = {
	w: 100, h: 100,
	pieces: [
		{ d: CARRE, c: 'creme', fin: true },
		{ d: tourne(rect(-15, -5, 30, 10, 2), -38, 0, 0, 14, 15), c: 'jaune', fin: true },
		{ d: tourne(rect(-15, -5, 30, 10, 2), 38, 0, 0, 86, 15), c: 'jaune', fin: true },
	],
};
// a debloquer : un fantome de case, au crayon gris sur papier, pour ne pas peser a cote des cases prises
const CASE_VERROU = {
	w: 100, h: 100, pen: 'gris',
	pieces: [
		{ d: CARRE, c: 'blanc' },
		{ d: ruban([[40, 50], [40, 39], [50, 32], [60, 39], [60, 50]], 5, 5), c: 'gris' },
		{ d: rect(34, 48, 32, 24, 5), c: 'gris' },
	],
	lignes: [{ d: 'M 50 57 L 50 63' }],
};

// --- le disque au sol : blanc, cercle de la couleur de ce qui s'utilise (code unique du jeu), et la fleche qui y mene -------
const DISQUE = {
	w: 200, h: 200,
	pieces: [{ d: rond(100, 100, 94), c: 'blanc', t: true }, { d: rond(100, 100, 68), c: 'blanc' }],
};
const FLECHE = {
	w: 100, h: 100,
	pieces: [{ d: poly([50, 10], [90, 52], [70, 52], [70, 90], [30, 90], [30, 52], [10, 52]), c: 'blanc' }],
};

// Cette methode permet de lister les images de l'atelier, avec dans le manifeste la place du panneau et de la plaque.
export function images() {
	const facade = paire('atelier', {
		nom: 'facade', def: FACADE, W: 1024, H: 1004, studs: [24, 23.5],
		meta: { cases: [7, 4], couleurs: 'voir COULEURS (monde_kit.mjs) : une par atelier, dans l\'ordre du rang' },
		reperes: (px) => ({ panneau: px.boite(...PANNEAU), casePx: Math.round(CASE * px.k), plaque: px.boite(...PLAQUE) }),
	});
	return [
		...facade,
		...couleur('atelier', { nom: 'cuve', def: CUVE, W: 512, H: 520, studs: [11, 11.2], contour: 11 }),
		...couleur('atelier', { nom: 'plaque_nom', def: PLAQUE_NOM, W: 512, H: 128, studs: [11.3, 2.8], marge: 4, contour: 8, trait: 6, usage: 'calque', meta: { tranche: [96, 32, 416, 96] } }),
		...couleur('atelier', { nom: 'case_vide', def: CASE_VIDE, W: 256, H: 256, studs: [2.2, 2.2], marge: 2, contour: 9, trait: 7, usage: 'calque' }),
		...couleur('atelier', { nom: 'case_prise', def: CASE_PRISE, W: 256, H: 256, studs: [2.2, 2.2], marge: 2, contour: 9, trait: 7, usage: 'calque' }),
		...crayonne('atelier', { nom: 'case_verrou', def: CASE_VERROU, W: 256, H: 256, studs: [2.2, 2.2], marge: 2, trait: 6, usage: 'calque' }),
		...paire('monde', { nom: 'disque', def: DISQUE, W: 512, H: 512, studs: [8, 8], marge: 10, contour: 11, usage: 'sol', meta: { code: 'disque blanc cercle de couleur : tout ce qui s\'utilise' } }),
		...couleur('monde', { nom: 'fleche_sol', def: FLECHE, W: 256, H: 256, studs: [3, 3], marge: 8, contour: 11, usage: 'sol', meta: { teinte: 'blanche : prend la couleur donnee par le jeu' } }),
	];
}
