// Les docks (The Docks) : bleu, jaune de chantier, rouille. Leur repere geant est la grue, qui dort debout.
// Avec elle : le conteneur (flanc et bout, blancs, a teinter : une image pour toutes les couleurs), le bateau, la caisse,
// la bouee et la bitte d'amarrage.
import { rond, ruban, blob } from './style.mjs';
import { rect, poly, tourne, couleur, paire, anneau } from './monde_kit.mjs';

// --- la grue : portique jaune, cabine rouge aux yeux clos (le volcan, visible en meme temps, a deja le regard), fleche, contrepoids, un conteneur au bout du cable -----------------------
const JAMBE = poly([150, 476], [172, 476], [200, 256], [178, 256]);
const GRUE = {
	w: 480, h: 480, ancreBas: true,
	pieces: [
		{ d: ruban([[176, 440], [262, 300]], 9, 9), c: 'jaune', fin: true }, { d: ruban([[264, 440], [178, 300]], 9, 9), c: 'jaune', fin: true },
		{ d: JAMBE, c: 'jaune' }, { d: poly([290, 476], [268, 476], [240, 256], [262, 256]), c: 'jaune' },
		{ d: rect(128, 462, 184, 16, 4), c: 'acier' },
		{ d: rect(52, 170, 60, 48, 5), c: 'acier' },
		{ d: ruban([[224, 152], [150, 172], [84, 190]], 20, 16), c: 'jaune' },
		{ d: ruban([[224, 152], [322, 112], [424, 70]], 24, 12), c: 'jaune' },
		{ d: poly([208, 196], [244, 196], [234, 50], [218, 50]), c: 'jaune' },
		{ d: rect(152, 192, 148, 70, 8), c: 'rouge' },
		{ d: rect(360, 268, 104, 46, 3), c: 'bleu' }, { d: rect(406, 242, 16, 14, 3), c: 'acier', fin: true },
		{ d: rond(226, 50, 9), c: 'rouge', fin: true },
	],
	lignes: [
		{ d: 'M 226 54 L 418 74 M 226 54 L 90 184', fin: true },
		{ d: 'M 414 78 L 414 242 M 414 256 L 368 268 M 414 256 L 458 268', fin: true },
		{ d: 'M 380 274 L 380 308 M 400 274 L 400 308 M 420 274 L 420 308 M 440 274 L 440 308', fin: true },
		{ d: 'M 252 142 L 268 134 L 276 150 L 294 124 L 304 138 L 322 112 L 334 126 L 352 100 L 366 112 L 384 88 L 396 98', fin: true },
		{ d: 'M 168 214 C 174 227, 190 227, 196 214 M 206 214 C 212 227, 228 227, 234 214' }, { d: 'M 171 220 l -5 6 M 182 224 l 0 8 M 193 220 l 5 6 M 209 220 l -5 6 M 220 224 l 0 8 M 231 220 l 5 6', fin: true },
		{ d: 'M 188 246 C 196 251, 206 251, 213 246', fin: true }, { d: 'M 60 182 l 44 0 M 60 198 l 44 0', fin: true },
		{ d: 'M 162 202 l 60 0', clair: true, fin: true }, { d: 'M 184 300 L 172 440', clair: true, fin: true },
	],
};

// --- le conteneur : tole ondulee blanche (a teinter), coins d'acier, une etiquette ; puis son bout, avec les portes ------------------
const coins = (w, h) => [[6, 8], [w - 28, 8], [6, h - 30], [w - 28, h - 30]].map(([x, y]) => ({ d: rect(x, y, 22, 22, 3), c: 'acier', fin: true }));
const CONTENEUR = {
	w: 500, h: 200,
	pieces: [
		{ d: rect(6, 8, 488, 184, 4), c: 'blanc', t: true },
		...coins(500, 200),
		{ d: rect(376, 50, 84, 52, 3), c: 'blanc', fin: true },
	],
	lignes: [
		{ d: Array.from({ length: 16 }, (_, i) => `M ${40 + i * 28} 26 L ${40 + i * 28} 174`).filter((_, i) => i < 12 || i > 14).join(' '), fin: true },
		{ d: 'M 30 20 L 470 20 M 30 180 L 470 180', fin: true },
		{ d: 'M 386 62 l 0 28 M 394 62 l 0 28 M 406 62 l 0 28 M 412 62 l 0 28 M 424 62 l 0 28 M 436 62 l 0 28 M 442 62 l 0 28 M 450 62 l 0 28', fin: true },
		{ d: 'M 40 34 L 40 150', clair: true, fin: true },
	],
};
const BOUT = {
	w: 200, h: 200,
	pieces: [
		{ d: rect(6, 8, 188, 184, 4), c: 'blanc', t: true },
		...coins(200, 200),
		...[52, 84, 116, 148].map((x) => ({ d: rect(x - 3, 20, 6, 160), c: 'acier', fin: true })),
		{ d: rect(40, 96, 30, 10, 3), c: 'acier', fin: true }, { d: rect(130, 96, 30, 10, 3), c: 'acier', fin: true },
	],
	lignes: [{ d: 'M 100 12 L 100 188', }, { d: 'M 22 40 L 22 150', clair: true, fin: true }],
};

// --- le bateau : un remorqueur rouge, cheminee jaune qui fume, bouee de sauvetage, pneus de protection --------------------------------
const BATEAU = {
	w: 520, h: 330, ancreBas: true,
	pieces: [
		{ d: rond(124, 52, 21, 18), c: 'gris', fin: true }, { d: rond(98, 30, 16, 14), c: 'gris', fin: true },
		{ d: poly([112, 74], [160, 74], [166, 150], [106, 150]), c: 'jaune' }, { d: rect(108, 66, 56, 16, 4), c: 'encre', plat: true },
		{ d: rect(426, 96, 7, 114), c: 'acier', fin: true }, { d: poly([433, 98], [474, 110], [433, 124]), c: 'bleu', fin: true },
		{ d: rect(210, 66, 116, 70, 6), c: 'blanc' }, { d: rect(222, 78, 92, 34, 3), c: 'bleuClair', fin: true }, { d: rect(198, 56, 140, 14, 5), c: 'acier' },
		{ d: rect(146, 128, 214, 86, 6), c: 'blanc' },
		...[188, 252, 316].flatMap((x) => [{ d: rond(x, 168, 20), c: 'acier', fin: true }, { d: rond(x, 168, 13), c: 'bleuClair', fin: true }]),
		{ d: 'M 16 210 L 504 196 C 496 254, 474 296, 444 326 L 70 326 C 42 296, 22 254, 16 210 Z', c: 'rouge' },
		{ d: 'M 46 292 L 472 292 L 444 326 L 70 326 Z', c: 'encre', plat: true },
		{ d: anneau(390, 176, 20, 9), c: 'orange' },
		{ d: rond(110, 262, 17), c: 'encre', plat: true }, { d: rond(110, 262, 7), c: 'gris', plat: true, fin: true },
		{ d: rond(220, 266, 17), c: 'encre', plat: true }, { d: rond(220, 266, 7), c: 'gris', plat: true, fin: true },
		{ d: rond(330, 266, 17), c: 'encre', plat: true }, { d: rond(330, 266, 7), c: 'gris', plat: true, fin: true },
	],
	lignes: [
		{ d: 'M 30 232 L 492 220', clair: true, fin: true }, { d: 'M 110 216 L 110 246 M 220 214 L 220 250 M 330 210 L 330 250', fin: true },
		{ d: 'M 268 80 L 268 110', fin: true }, { d: 'M 230 86 L 242 104', clair: true, fin: true },
		{ d: 'M 118 100 L 154 100', fin: true },
	],
	pupilles: [{ x: 252, y: 96, r: 6 }, { x: 292, y: 96, r: 6 }],
};

// --- la caisse : une face de planches, a coller sur les six faces d'une boite ---------------------------------------------------------
const CAISSE = {
	w: 200, h: 200,
	pieces: [
		{ d: rect(8, 8, 184, 184, 4), c: 'brun' },
		{ d: tourne(rect(-112, -13, 224, 26), -45, 0, 0, 100, 100), c: 'creme' },
		{ d: rect(8, 8, 184, 28, 3), c: 'creme' }, { d: rect(8, 164, 184, 28, 3), c: 'creme' },
		{ d: rect(8, 8, 28, 184, 3), c: 'creme' }, { d: rect(164, 8, 28, 184, 3), c: 'creme' },
	],
	lignes: [
		{ d: 'M 22 22 l 1 0 M 178 22 l 1 0 M 22 178 l 1 0 M 178 178 l 1 0' },
		{ d: 'M 60 40 L 60 96 M 140 104 L 140 160 M 100 44 L 100 60 M 100 140 L 100 158', fin: true },
		{ d: 'M 48 20 l 60 0', clair: true, fin: true },
	],
};

// --- la bouee : une balise rouge et blanche, sa lanterne, une mouette posee dessus -------------------------------------------------------
const BOUEE = {
	w: 220, h: 320, ancreBas: true,
	pieces: [
		{ d: poly([84, 270], [136, 270], [124, 120], [96, 120]), c: 'rouge', motif: '<path d="M 60 170 L 160 170 L 160 214 L 60 214 Z" fill="#ffffff"/>' },
		{ d: 'M 30 316 C 26 262, 194 262, 190 316 Z', c: 'rouge' },
		{ d: rect(94, 92, 32, 30, 4), c: 'acier' }, { d: rond(110, 80, 15), c: 'jaune' },
		// la mouette
		{ d: 'M 142 52 C 142 36, 176 34, 186 46 L 206 42 L 190 58 C 180 68, 150 68, 142 52 Z', c: 'blanc', fin: true },
		{ d: rond(146, 40, 11), c: 'blanc', fin: true }, { d: poly([136, 38], [122, 42], [136, 46]), c: 'orange', fin: true },
		{ d: rect(160, 62, 4, 12), c: 'orange', fin: true },
	],
	lignes: [
		{ d: 'M 14 306 c 10 -8 20 -8 30 0 M 176 308 c 10 -8 20 -8 30 0', fin: true },
		{ d: 'M 100 140 L 96 250', clair: true, fin: true }, { d: 'M 160 50 C 168 54, 176 54, 182 50', fin: true },
	],
	pupilles: [{ x: 144, y: 38, r: 2.6 }],
};

// --- la bitte d'amarrage : un champignon de fonte jaune, trois tours de corde ----------------------------------------------------------
const BITTE = {
	w: 220, h: 200, ancreBas: true,
	pieces: [
		{ d: rect(34, 170, 132, 26, 6), c: 'acier' },
		{ d: poly([66, 174], [72, 70], [128, 70], [134, 174]), c: 'acier' },
		{ d: ruban([[140, 140], [176, 150], [200, 176], [214, 196]], 12, 10), c: 'creme' },
		{ d: rect(54, 96, 92, 18, 9), c: 'creme' }, { d: rect(52, 114, 96, 18, 9), c: 'creme' }, { d: rect(54, 132, 92, 18, 9), c: 'creme' },
		{ d: 'M 40 72 C 40 26, 160 26, 160 72 C 160 88, 40 88, 40 72 Z', c: 'jaune' },
	],
	lignes: [
		{ d: 'M 70 100 l 8 10 M 96 100 l 8 10 M 122 100 l 8 10 M 68 118 l 8 10 M 94 118 l 8 10 M 120 118 l 8 10 M 70 136 l 8 10 M 96 136 l 8 10 M 122 136 l 8 10', fin: true },
		{ d: 'M 60 56 C 72 42, 92 36, 112 38', clair: true, fin: true },
	],
};

// Cette methode permet de lister les images des docks : la grue, le conteneur a teinter (flanc et bout), et le reste du quai.
export function images() {
	const teinte = { couleurs: 'trois couleurs par la teinte : rouge, bleu, jaune (ou toute autre)' };
	return [
		...couleur('docks', { nom: 'grue', def: GRUE, W: 1024, H: 1024, studs: [70, 70] }),
		...paire('docks', { nom: 'conteneur', def: CONTENEUR, W: 1024, H: 410, studs: [20, 8], marge: 0, contour: 11, usage: 'face', meta: teinte }),
		...paire('docks', { nom: 'conteneur_bout', def: BOUT, W: 410, H: 410, studs: [8, 8], marge: 0, contour: 11, usage: 'face', meta: teinte }),
		...couleur('docks', { nom: 'bateau', def: BATEAU, W: 1024, H: 660, studs: [44, 28.4] }),
		...couleur('docks', { nom: 'caisse', def: CAISSE, W: 512, H: 512, studs: [5, 5], marge: 0, contour: 11, usage: 'face' }),
		...couleur('docks', { nom: 'bouee', def: BOUEE, W: 512, H: 730, studs: [7, 10] }),
		...couleur('docks', { nom: 'bitte', def: BITTE, W: 512, H: 470, studs: [5, 4.6], contour: 11 }),
	];
}
