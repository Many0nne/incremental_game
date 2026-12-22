// Le decor a colorier du Terrain vague : rampe de skate, carcasse de bus tague, pont en ferraille.
// « trait » = silhouette de papier blanc au crayon, « rempli » = en couleur, a l'encre noire.
import { dessin, rond, eclat, placer } from './style.mjs';

const miroir = (d, cx) => placer(d, { miroir: true, cx });

// --- rampe de skate (half-pipe vu de cote) -------------------------------------------------------------------------
const POTEAU_R = 'M 24 80 L 24 24 L 38 24 L 38 80 Z', POTEAU_R2 = 'M 68 80 L 68 24 L 82 24 L 82 80 Z', BARRE = 'M 14 12 L 92 12 L 92 30 L 14 30 Z';
const RAMPE = {
	w: 480, h: 290, pen: 'jaune', ancreBas: true,
	pieces: [
		{ d: POTEAU_R, c: 'acier', pen: 'bleu' }, { d: POTEAU_R2, c: 'acier', pen: 'bleu' }, { d: BARRE, c: 'rouge', pen: 'rouge' },
		{ d: miroir(POTEAU_R, 240), c: 'acier', pen: 'bleu' }, { d: miroir(POTEAU_R2, 240), c: 'acier', pen: 'bleu' }, { d: miroir(BARRE, 240), c: 'rouge', pen: 'rouge' },
		{ d: 'M 18 284 L 18 78 L 84 78 C 88 166, 152 232, 240 234 C 328 232, 392 166, 396 78 L 462 78 L 462 284 Z', c: 'creme', pen: 'jaune' },
		{ d: rond(86, 76, 10), c: 'acier', pen: 'bleu' }, { d: rond(394, 76, 10), c: 'acier', pen: 'bleu' },
		{ d: eclat(62, 148, 36, 15, 5, 1, -1.57, 0), c: 'jaune', pen: 'jaune' },
		{ d: eclat(66, 240, 28, 15, 8, 5, 0.2), c: 'rose', pen: 'rouge' },
		{ d: 'M 150 256 L 250 256 L 250 242 L 288 263 L 250 284 L 250 270 L 150 270 Z', c: 'bleu', pen: 'bleu' },
		{ d: 'M 374 198 L 366 160 L 386 178 L 400 150 L 414 178 L 434 160 L 426 198 Z', c: 'rouge', pen: 'rouge' },
		{ d: 'M 424 214 L 402 246 L 416 246 L 404 276 L 440 236 L 422 236 L 436 214 Z', c: 'vert', pen: 'bleu' },
	],
	lignes: [
		{ d: 'M 120 208 L 120 282', pen: 'jaune', fin: true }, { d: 'M 344 200 L 344 282', pen: 'jaune', fin: true },
		{ d: 'M 52 184 l 0 20 M 72 180 l 0 12', pen: 'jaune', fin: true }, { d: 'M 388 198 l 0 16 M 412 198 l 0 10', pen: 'rouge', fin: true },
		{ d: 'M 58 236 l 5 5 M 72 234 l -4 6', pen: 'rouge', fin: true }, { d: 'M 60 250 c 4 4 10 4 14 -1', pen: 'rouge', fin: true },
		{ d: 'M 28 90 l 4 0 M 28 270 l 4 0 M 448 90 l 4 0 M 448 270 l 4 0', pen: 'jaune', fin: true },
		{ d: 'M 108 96 C 118 150, 158 204, 226 218', pen: 'jaune', clair: true, fin: true },
	],
	reflets: [[53, 21, 26, 3, 0], [427, 21, 26, 3, 0]],
};

// --- carcasse de bus tague -----------------------------------------------------------------------------------------
const fenetre = (x) => `M ${x} 86 L ${x + 60} 86 L ${x + 60} 140 L ${x} 140 Z`;
const BUS = {
	w: 520, h: 300, pen: 'jaune', ancreBas: true,
	pieces: [
		{ d: 'M 200 56 C 194 40, 198 28, 208 22 C 214 34, 212 46, 210 56 Z', c: 'vert', pen: 'bleu', fin: true }, { d: 'M 214 56 C 216 42, 226 34, 236 34 C 236 44, 228 52, 222 56 Z', c: 'vert', pen: 'bleu', fin: true },
		{ d: 'M 128 56 L 141 16 L 151 16 L 164 56 Z', c: 'orange', pen: 'rouge' },
		{ d: 'M 88 296 L 88 262 L 152 262 L 152 296 Z', c: 'gris', pen: 'bleu' }, { d: 'M 358 296 L 358 262 L 422 262 L 422 296 Z', c: 'gris', pen: 'bleu' },
		{ d: 'M 22 264 L 22 98 C 22 70, 42 54, 70 54 L 420 54 C 462 54, 494 84, 500 128 L 506 232 C 508 252, 498 264, 482 264 Z', c: 'jaune', pen: 'jaune' },
		{ d: 'M 84 264 C 84 214, 156 214, 156 264 Z', c: 'encre', pen: 'jaune', plat: true }, { d: 'M 354 264 C 354 214, 426 214, 426 264 Z', c: 'encre', pen: 'jaune', plat: true },
		{ d: fenetre(44), c: 'bleuClair', pen: 'bleu', fin: true }, { d: fenetre(118), c: 'bleuClair', pen: 'bleu', fin: true }, { d: fenetre(192), c: 'brun', pen: 'bleu', fin: true },
		{ d: fenetre(266), c: 'bleuClair', pen: 'bleu', fin: true }, { d: fenetre(340), c: 'bleuClair', pen: 'bleu', fin: true },
		{ d: 'M 414 86 L 452 86 C 470 90, 484 108, 486 140 L 414 140 Z', c: 'bleuClair', pen: 'bleu', fin: true },
		{ d: eclat(296, 112, 20, 9, 6, 9), c: 'encre', pen: 'bleu', plat: true, fin: true },
		{ d: 'M 22 156 L 502 156 L 503 172 L 22 172 Z', c: 'rouge', pen: 'rouge', fin: true },
		{ d: rond(486, 202, 14), c: 'blanc', pen: 'jaune', fin: true },
		{ d: 'M 468 238 L 514 238 L 514 258 L 468 258 Z', c: 'acier', pen: 'bleu' },
		{ d: 'M 176 246 C 158 232, 164 196, 190 190 C 196 174, 228 174, 234 192 C 252 180, 278 196, 270 220 C 288 230, 278 254, 258 254 L 190 254 C 184 254, 180 250, 176 246 Z', c: 'rose', pen: 'rouge' },
		{ d: 'M 196 228 L 204 240 L 212 228 L 220 240 L 228 228 L 236 240 L 244 228 L 250 228 L 250 222 L 196 222 Z', c: 'blanc', pen: 'rouge', plat: true, fin: true },
		{ d: eclat(318, 214, 28, 12, 5, 3, -1.57, 0), c: 'bleu', pen: 'bleu' },
		{ d: 'M 36 198 L 36 222 L 58 222 L 58 238 L 80 210 L 58 182 L 58 198 Z', c: 'vert', pen: 'bleu' },
	],
	lignes: [
		{ d: 'M 192 104 L 252 100 M 192 122 L 252 126', pen: 'bleu', fin: true }, { d: 'M 204 92 l 0 6 M 240 128 l 0 6', pen: 'bleu', fin: true },
		{ d: 'M 56 96 l 14 18 l -6 10 l 12 12', pen: 'bleu', fin: true }, { d: 'M 356 132 l 12 -20 l 10 8 l 10 -22', pen: 'bleu', fin: true },
		{ d: 'M 130 126 c 10 -22 34 -22 36 -4 c 2 14 -22 16 -22 2 c 0 -8 10 -10 12 -4', pen: 'bleu', fin: true },
		{ d: 'M 478 194 l 16 16 M 494 194 l -16 16', pen: 'jaune' }, { d: 'M 140 30 L 153 30 M 135 44 L 158 44', pen: 'rouge', clair: true, fin: true },
		{ d: 'M 96 278 l 48 0 M 366 278 l 48 0', pen: 'bleu', fin: true }, { d: 'M 60 172 l 0 14 M 300 172 l 0 10 M 440 172 l 0 18', pen: 'rouge', fin: true },
		{ d: 'M 430 100 L 462 132', pen: 'bleu', clair: true, fin: true },
	],
	yeux: [{ x: 206, y: 206, r: 9, pen: 'rouge' }, { x: 238, y: 206, r: 9, pen: 'rouge' }], pupilles: [{ x: 208, y: 208, r: 4, pen: 'rouge' }, { x: 240, y: 208, r: 4, pen: 'rouge' }],
	reflets: [[80, 68, 40, 4, 0], [330, 68, 50, 4, 0]],
};

// --- pont en ferraille ---------------------------------------------------------------------------------------------
const poteau = (x, y1) => `M ${x - 9} ${y1} L ${x + 9} ${y1} L ${x + 9} 182 L ${x - 9} 182 Z`;
const BASKET = 'M 286 236 C 284 224, 299 222, 301 231 C 311 231, 318 235, 318 242 L 288 244 Z';
const PONT = {
	w: 480, h: 270, pen: 'bleu', ancreBas: true,
	pieces: [
		{ d: BASKET, c: 'rouge', pen: 'rouge', fin: true }, { d: placer(BASKET, { dx: 26, dy: 14 }), c: 'rouge', pen: 'rouge', fin: true },
		{ d: 'M 18 266 L 18 214 C 18 204, 80 204, 80 214 L 80 266 Z', c: 'rouge', pen: 'rouge' }, { d: 'M 400 266 L 400 214 C 400 204, 462 204, 462 214 L 462 266 Z', c: 'jaune', pen: 'jaune' },
		{ d: poteau(108, 124), c: 'acier' }, { d: poteau(172, 104), c: 'acier' }, { d: poteau(240, 98), c: 'acier' }, { d: poteau(308, 104), c: 'acier' }, { d: poteau(372, 124), c: 'acier' },
		{ d: 'M 26 186 C 106 56, 374 56, 454 186 L 430 186 C 360 86, 120 86, 50 186 Z', c: 'bleu', pen: 'bleu' },
		{ d: 'M 6 180 L 474 180 L 474 208 L 6 208 Z', c: 'orange', pen: 'rouge' },
		{ d: 'M 208 62 L 264 58 L 266 86 L 210 90 Z', c: 'gris', pen: 'bleu', fin: true },
		{ d: 'M 416 150 L 440 124 L 464 150 L 440 176 Z', c: 'jaune', pen: 'jaune' },
	],
	lignes: [
		{ d: 'M 118 180 L 164 112', fin: true }, { d: 'M 182 180 L 232 104', fin: true }, { d: 'M 248 104 L 298 180', fin: true }, { d: 'M 316 112 L 362 180', fin: true },
		{ d: 'M 30 194 l 1 0 M 70 194 l 1 0 M 110 194 l 1 0 M 150 194 l 1 0 M 190 194 l 1 0 M 230 194 l 1 0 M 270 194 l 1 0 M 310 194 l 1 0 M 350 194 l 1 0 M 390 194 l 1 0 M 430 194 l 1 0 M 460 194 l 1 0', pen: 'rouge' },
		{ d: 'M 216 68 l 1 0 M 256 65 l 1 0 M 218 82 l 1 0 M 258 79 l 1 0', fin: true },
		{ d: 'M 440 136 L 440 154 M 440 163 l 0 2', pen: 'jaune' },
		{ d: 'M 294 208 L 293 228', pen: 'rouge', fin: true }, { d: 'M 316 208 L 318 242', pen: 'rouge', fin: true },
		{ d: 'M 18 230 C 38 236, 60 236, 80 230 M 18 250 C 38 256, 60 256, 80 250', pen: 'rouge', fin: true }, { d: 'M 400 230 C 420 236, 442 236, 462 230 M 400 250 C 420 256, 442 256, 462 250', pen: 'jaune', fin: true },
		{ d: 'M 90 132 C 130 92, 180 76, 226 72', clair: true, fin: true },
	],
	reflets: [[30, 222, 4, 12, 0], [412, 222, 4, 12, 0]],
};

export const DECORS = [
	{ nom: 'rampe', def: RAMPE, W: 1024, H: 640, studs: [24, 15] },
	{ nom: 'bus', def: BUS, W: 1024, H: 620, studs: [28, 17] },
	{ nom: 'pont', def: PONT, W: 1024, H: 600, studs: [24, 14] },
];

// Cette methode permet de lister les images du decor : la silhouette de papier (trait) et sa version en couleur (rempli).
export function images() {
	const out = [];
	for (const D of DECORS) {
		for (const version of ['trait', 'rempli']) {
			out.push({
				groupe: 'decor', nom: `${D.nom}_${version}`, W: D.W, H: D.H, studs: D.studs, famille: D.nom, version,
				svg: dessin(D.def, version, D.W, D.H, { marge: 30, papier: version === 'trait', trait: 9, contour: 12 }),
			});
		}
	}
	return out;
}
