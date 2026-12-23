// La prehistoire (Dino Hill) : vert, brun, os. Son repere geant est le volcan, qui tire une langue de lave. Avec lui : la
// fougere geante, le palmier, le squelette de dinosaure, le nid, le rocher, et la devanture du Fossil Shop (porte percee).
import { rond, eclat, ruban, blob, f } from './style.mjs';
import { dents } from './gribouillis.mjs';
import { rect, poly, tourne, couleur, troue } from './monde_kit.mjs';

// Cette methode permet de tracer une fronde dentelee le long d'une courbe (p0, controle p1, pointe p2) : large au pied,
// fine a la pointe, n dents de chaque cote.
function fronde(p0, p1, p2, largeur, n = 9) {
	const G = [], D = [];
	for (let i = 0; i < n; i++) {
		const t = i / n, u = 1 - t;
		const x = u * u * p0[0] + 2 * u * t * p1[0] + t * t * p2[0], y = u * u * p0[1] + 2 * u * t * p1[1] + t * t * p2[1];
		const dx = 2 * u * (p1[0] - p0[0]) + 2 * t * (p2[0] - p1[0]), dy = 2 * u * (p1[1] - p0[1]) + 2 * t * (p2[1] - p1[1]), l = Math.hypot(dx, dy) || 1;
		const w = largeur * Math.min(1, 0.3 + t * 5) * (1 - t) ** 0.7 * (i % 2 ? 1 : 0.5);
		G.push([x - (dy / l) * w, y + (dx / l) * w]);
		D.push([x + (dy / l) * w, y - (dx / l) * w]);
	}
	return poly(...G, p2, ...D.reverse());
}
// Cette methode permet de tracer un os a plat, de x1 a x2 : une barre et deux bouts renfles.
const os = (x1, x2, y, e, b) => `M ${x1 + b} ${y - e / 2} L ${x2 - b} ${y - e / 2} C ${x2 - b} ${f(y - e / 2 - b)}, ${x2 + b} ${f(y - e / 2 - b * 0.6)}, ${f(x2 + b * 0.5)} ${y} C ${x2 + b} ${f(y + e / 2 + b * 0.6)}, ${x2 - b} ${f(y + e / 2 + b)}, ${x2 - b} ${y + e / 2} ` +
	`L ${x1 + b} ${y + e / 2} C ${x1 + b} ${f(y + e / 2 + b)}, ${x1 - b} ${f(y + e / 2 + b * 0.6)}, ${f(x1 - b * 0.5)} ${y} C ${x1 - b} ${f(y - e / 2 - b * 0.6)}, ${x1 + b} ${f(y - e / 2 - b)}, ${x1 + b} ${y - e / 2} Z`;

// --- le volcan : deux yeux furieux, une gueule, et la lave qui lui sert de langue jusqu'au sol ----------------------------------
const VOLCAN = {
	w: 480, h: 370, ancreBas: true,
	pieces: [
		{ d: 'M 196 90 C 170 86, 166 50, 194 48 C 198 24, 236 20, 248 38 C 264 22, 300 30, 296 56 C 322 58, 318 92, 290 90 Z', c: 'gris' },
		{ d: 'M 16 366 C 90 306, 150 190, 184 92 L 296 92 C 330 190, 390 306, 464 366 Z', c: 'brun' },
		{ d: 'M 180 96 C 198 76, 282 76, 300 96 C 304 122, 290 130, 284 112 C 278 102, 270 138, 258 120 C 250 106, 242 146, 230 122 C 224 106, 212 132, 204 114 C 198 102, 184 118, 180 96 Z', c: 'orange' },
		{ d: 'M 184 232 C 216 256, 272 256, 302 224 C 300 270, 272 290, 244 290 C 212 290, 188 270, 184 232 Z', c: 'encre', plat: true },
		{ d: 'M 218 270 C 216 306, 230 336, 222 366 L 292 366 C 280 334, 284 302, 274 268 C 258 280, 236 280, 218 270 Z', c: 'orange' },
		{ d: rond(248, 318, 9, 14), c: 'jaune', fin: true }, { d: rond(266, 348, 6, 9), c: 'jaune', fin: true },
		{ d: blob(96, 334, 22, 15, 3, 0.16, 9), c: 'vert', fin: true }, { d: blob(388, 338, 24, 15, 7, 0.16, 9), c: 'vert', fin: true },
	],
	lignes: [
		{ d: 'M 166 150 L 214 168 M 322 146 L 276 166' },
		{ d: 'M 120 280 L 150 250 M 70 340 L 104 318 M 372 286 L 346 258 M 412 344 L 384 322 M 150 200 L 166 180 M 332 196 L 320 178', fin: true },
		{ d: 'M 204 60 c 6 -10 22 -10 26 2 M 252 54 c 6 -10 22 -8 24 4', fin: true },
		{ d: 'M 130 260 C 152 210, 172 160, 190 110', clair: true, fin: true },
	],
	yeux: [{ x: 196, y: 190, r: 23 }, { x: 290, y: 186, r: 19 }],
	pupilles: [{ x: 202, y: 196, r: 10 }, { x: 286, y: 192, r: 8 }],
};

// --- la fougere geante : trois frondes dentelees et une crosse qui se deroule ------------------------------------------------------
const FOUGERE = {
	w: 320, h: 330, ancreBas: true,
	pieces: [
		{ d: fronde([150, 326], [40, 250], [20, 110], 40), c: 'vert' },
		{ d: fronde([170, 326], [290, 240], [300, 120], 40), c: 'vert' },
		{ d: fronde([160, 326], [150, 170], [176, 16], 46, 11), c: 'vert' },
		{ d: ruban([[196, 326], [226, 280], [250, 250], [262, 222], [250, 204], [234, 214], [240, 230]], 13, 6), c: 'vert' },
		{ d: 'M 110 326 C 120 300, 200 300, 214 326 Z', c: 'brun' },
	],
	lignes: [
		{ d: 'M 160 310 C 154 220, 158 120, 172 50', fin: true }, { d: 'M 146 310 C 80 260, 50 200, 32 136', fin: true }, { d: 'M 176 310 C 244 256, 280 200, 292 144', fin: true },
		{ d: 'M 136 200 C 132 150, 140 100, 152 70', clair: true, fin: true },
	],
};

// --- le palmier : tronc a ecailles, cinq palmes, deux noix -----------------------------------------------------------------------
const PALMIER = {
	w: 320, h: 370, ancreBas: true,
	pieces: [
		{ d: fronde([160, 96], [80, 40], [14, 96], 30), c: 'vert' }, { d: fronde([164, 96], [250, 40], [308, 104], 30), c: 'vert' },
		{ d: ruban([[150, 366], [138, 280], [150, 190], [162, 96]], 40, 24), c: 'brun' },
		{ d: fronde([158, 100], [70, 110], [40, 196], 30), c: 'vert' }, { d: fronde([166, 100], [250, 112], [284, 200], 30), c: 'vert' },
		{ d: fronde([162, 104], [170, 40], [130, 6], 28, 7), c: 'vert' },
		{ d: rond(146, 112, 14), c: 'brun', fin: true }, { d: rond(176, 114, 14), c: 'brun', fin: true },
	],
	lignes: [
		{ d: 'M 128 330 L 150 340 L 170 328 M 126 280 L 144 292 L 162 280 M 132 230 L 148 242 L 164 230 M 138 180 L 154 192 L 168 180 M 146 140 L 160 152 L 172 140', fin: true },
		{ d: 'M 140 350 L 142 300', clair: true, fin: true },
	],
};

// --- le squelette de dinosaure : un grand carnassier, debout, tous ses os d'un seul tenant ------------------------------------------
const cote = (x, l) => ({ d: ruban([[x, 150], [x - 12, 150 + l * 0.6], [x - 2, 150 + l]], 9, 5), c: 'os', fin: true });
const SQUELETTE = {
	w: 540, h: 330, ancreBas: true,
	pieces: [
		{ d: ruban([[372, 182], [404, 240], [392, 290], [402, 318]], 17, 12), c: 'os' }, { d: 'M 380 326 L 432 326 L 426 310 L 392 310 Z', c: 'os' },
		{ d: ruban([[222, 172], [198, 200], [182, 192]], 9, 5), c: 'os', fin: true },
		cote(246, 84), cote(268, 92), cote(290, 92), cote(312, 82), cote(334, 66),
		{ d: ruban([[158, 92], [196, 118], [216, 150]], 24, 28), c: 'os' },
		{ d: ruban([[210, 148], [282, 134], [352, 152], [430, 196], [524, 262]], 26, 6), c: 'os' },
		{ d: rond(356, 172, 26, 20), c: 'os' },
		{ d: ruban([[352, 178], [330, 240], [354, 286], [344, 318]], 19, 13), c: 'os' }, { d: 'M 316 326 L 372 326 L 366 310 L 336 310 Z', c: 'os' },
		{ d: 'M 62 112 L 152 108 L 164 128 C 132 142, 92 142, 66 132 Z', c: 'os' },
		{ d: dents(58, 150, 102, 13, 7), c: 'blanc', plat: true, fin: true },
		{ d: 'M 36 70 C 36 38, 78 24, 120 28 C 152 30, 170 50, 168 80 L 152 104 L 58 106 C 42 102, 36 88, 36 70 Z', c: 'os' },
		{ d: rond(128, 62, 14), c: 'encre', plat: true, fin: true }, { d: rond(62, 62, 5), c: 'encre', plat: true, fin: true },
	],
	lignes: [
		{ d: 'M 238 126 l 2 -12 M 262 122 l 2 -12 M 286 122 l 0 -12 M 310 124 l -2 -12 M 334 130 l -4 -12 M 396 166 l 6 -10 M 440 192 l 6 -10 M 480 220 l 6 -10', fin: true },
		{ d: 'M 60 50 C 76 38, 100 34, 118 36', clair: true, fin: true },
	],
};

// --- le nid : trois gros oeufs, celui du milieu se fend et quelqu'un regarde dehors ----------------------------------------------
const NID = {
	w: 320, h: 240, ancreBas: true,
	pieces: [
		{ d: rond(98, 118, 40, 54), c: 'creme' }, { d: rond(238, 122, 38, 50), c: 'bleuClair' },
		{ d: rond(168, 100, 46, 62), c: 'creme' },
		{ d: 'M 126 96 L 142 82 L 156 98 L 170 80 L 184 98 L 198 84 L 212 100 L 210 116 L 126 114 Z', c: 'encre', plat: true, fin: true },
		{ d: rond(86, 96, 7), c: 'orange', fin: true }, { d: rond(112, 124, 6), c: 'orange', fin: true }, { d: rond(244, 100, 7), c: 'vert', fin: true }, { d: rond(226, 126, 5), c: 'vert', fin: true },
		{ d: tourne(rect(-34, -6, 68, 12, 5), -24, 0, 0, 36, 148), c: 'brun', fin: true }, { d: tourne(rect(-34, -6, 68, 12, 5), 20, 0, 0, 286, 146), c: 'brun', fin: true },
		{ d: 'M 20 158 C 20 128, 300 128, 300 158 C 300 216, 250 236, 160 236 C 70 236, 20 216, 20 158 Z', c: 'brun' },
	],
	lignes: [
		{ d: 'M 50 170 L 110 186 M 90 206 L 160 190 M 150 218 L 230 204 M 200 176 L 270 184 M 120 164 L 190 172 M 230 218 L 272 196', fin: true },
		{ d: 'M 40 160 C 80 146, 130 142, 170 142', clair: true, fin: true },
	],
	yeux: [{ x: 156, y: 104, r: 7, fond: '#ffd60a' }, { x: 182, y: 104, r: 7, fond: '#ffd60a' }], pupilles: [{ x: 157, y: 105, r: 3 }, { x: 183, y: 105, r: 3 }],
};

// --- le rocher : de la mousse dessus, une ammonite dans la pierre ------------------------------------------------------------------
const ROCHER = {
	w: 300, h: 220, ancreBas: true,
	pieces: [
		{ d: 'M 14 216 C 8 160, 40 92, 96 62 C 130 32, 200 36, 232 72 C 272 102, 292 170, 286 216 Z', c: 'gris' },
		{ d: 'M 60 96 C 84 50, 150 38, 196 56 C 180 76, 156 66, 140 84 C 122 102, 92 82, 60 96 Z', c: 'vert' },
	],
	lignes: [
		{ d: 'M 196 156 c 0 -18 28 -18 28 0 c 0 26 -42 26 -42 -4 c 0 -34 58 -34 58 6 c 0 24 -18 36 -36 38', fin: true },
		{ d: 'M 60 150 L 84 170 L 76 196 M 120 130 L 132 150', fin: true },
		{ d: 'M 36 180 C 40 140, 60 112, 84 98', clair: true, fin: true },
	],
};

// --- la devanture du Fossil Shop : une hutte de pierre au toit de feuilles, porte encadree d'os, enseigne en os vierge ----------------
const PORTE_FOSSILE = [162, 206, 96, 150];
const ENSEIGNE_FOSSILE = [116, 34, 188, 44];
const FOSSIL = {
	w: 420, h: 360, ancreBas: true,
	pieces: [
		{ d: rect(124, 76, 10, 60), c: 'brun', fin: true }, { d: rect(286, 76, 10, 60), c: 'brun', fin: true },
		{ d: troue('M 34 356 L 34 170 C 34 140, 386 140, 386 170 L 386 356 Z', ...PORTE_FOSSILE), c: 'gris' },
		{ d: rond(92, 262, 36), c: 'creme' }, { d: rond(328, 262, 36), c: 'creme' },
		{ d: 'M 316 282 C 310 270, 316 258, 328 258 C 340 258, 346 270, 340 282 Z', c: 'vert', fin: true },
		{ d: rond(314, 250, 5, 8), c: 'vert', fin: true }, { d: rond(328, 244, 5, 8), c: 'vert', fin: true }, { d: rond(342, 250, 5, 8), c: 'vert', fin: true },
		{ d: tourne(os(-74, 74, 0, 18, 11), 90, 0, 0, 154, 282), c: 'os' }, { d: tourne(os(-74, 74, 0, 18, 11), 90, 0, 0, 266, 282), c: 'os' },
		{ d: os(136, 284, 198, 20, 12), c: 'os' },
		{ d: `M 10 176 C 70 96, 350 96, 410 176 L 386 164 L 372 188 L 346 162 L 326 188 L 300 160 L 278 186 L 254 158 L 232 186 L 210 158 L 188 186 L 166 158 L 142 186 L 120 160 L 94 188 L 74 162 L 48 188 L 34 164 Z`, c: 'vert' },
		{ d: os(86, 334, 56, 50, 26), c: 'os' },
	],
	lignes: [
		{ d: 'M 92 252 c 0 -12 18 -12 18 0 c 0 18 -30 18 -30 -2 c 0 -24 42 -24 42 4', fin: true },
		{ d: 'M 40 220 l 30 0 M 46 320 l 40 0 M 350 210 l 30 0 M 300 330 l 60 0 M 120 320 l 20 0', fin: true },
		{ d: 'M 110 130 C 150 110, 190 104, 230 104', clair: true, fin: true },
	],
};

// Cette methode permet de lister les images de la prehistoire, avec la porte et l'enseigne du Fossil Shop dans le manifeste.
export function images() {
	return [
		...couleur('prehistoire', { nom: 'volcan', def: VOLCAN, W: 1024, H: 800, studs: [90, 70] }),
		...couleur('prehistoire', { nom: 'fougere', def: FOUGERE, W: 640, H: 660, studs: [14, 14.4] }),
		...couleur('prehistoire', { nom: 'palmier', def: PALMIER, W: 640, H: 740, studs: [16, 18.5] }),
		...couleur('prehistoire', { nom: 'squelette', def: SQUELETTE, W: 1024, H: 640, studs: [40, 25] }),
		...couleur('prehistoire', { nom: 'nid', def: NID, W: 640, H: 490, studs: [12, 9.2] }),
		...couleur('prehistoire', { nom: 'rocher', def: ROCHER, W: 640, H: 480, studs: [10, 7.5] }),
		...couleur('prehistoire', { nom: 'fossilshop_devanture', def: FOSSIL, W: 1024, H: 880, studs: [26, 22.3], reperes: (px) => ({ porte: px.boite(...PORTE_FOSSILE), texte: px.boite(...ENSEIGNE_FOSSILE) }), meta: { note: 'porte percee (transparente) ; enseigne en os, vierge : le jeu ecrit « FOSSIL SHOP »' } }),
	];
}
