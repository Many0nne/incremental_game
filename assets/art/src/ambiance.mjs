// Les huit petits decors d'ambiance du Terrain vague, en couleur, un seul etat : poubelle qui tire la langue, pile de pneus,
// cone mordu, lampadaire tordu, plante dans une botte, canape defonce, borne d'incendie qui fuit, caddie renverse.
// A 64 pixels par stud, comme les dessins de page : le trait a la meme epaisseur. Pied au bas de l'image.
import { dessin, rond, eclat, placer, ruban } from './style.mjs';
import { goutte } from './collection.mjs';

const rect = (x, y, w, h, r = 0) => (r
	? `M ${x + r} ${y} L ${x + w - r} ${y} C ${x + w} ${y}, ${x + w} ${y}, ${x + w} ${y + r} L ${x + w} ${y + h - r} C ${x + w} ${y + h}, ${x + w} ${y + h}, ${x + w - r} ${y + h} L ${x + r} ${y + h} C ${x} ${y + h}, ${x} ${y + h}, ${x} ${y + h - r} L ${x} ${y + r} C ${x} ${y}, ${x} ${y}, ${x + r} ${y} Z`
	: `M ${x} ${y} L ${x + w} ${y} L ${x + w} ${y + h} L ${x} ${y + h} Z`);

// --- la poubelle qui tire la langue : le couvercle se souleve, deux yeux dans le noir ---------------------------------
const POUBELLE = {
	w: 200, h: 250, pen: 'bleu', ancreBas: true,
	pieces: [
		{ d: 'M 38 66 L 162 66 L 160 104 L 40 104 Z', c: 'encre', plat: true },
		{ d: 'M 42 98 L 158 98 L 148 238 C 148 248, 52 248, 52 238 Z', c: 'vert' },
		{ d: placer('M 26 74 L 30 58 C 34 30, 166 30, 170 58 L 174 74 Z', { rot: -14, cx: 174, cy: 74 }), c: 'vert' },
		{ d: placer(rect(84, 22, 32, 14, 5), { rot: -14, cx: 174, cy: 74 }), c: 'acier' },
		{ d: 'M 70 96 C 62 124, 56 158, 74 170 C 96 176, 104 138, 108 98 Z', c: 'rose', pen: 'rouge' },
	],
	lignes: [
		{ d: 'M 124 112 L 118 232 M 142 112 L 136 228', fin: true }, { d: 'M 84 110 L 82 162', pen: 'rouge', fin: true },
		{ d: 'M 56 114 C 54 150, 58 190, 62 226', clair: true, fin: true },
		{ d: 'M 16 40 l 14 8 M 8 66 l 18 0' },
	],
	yeux: [{ x: 86, y: 82, r: 11 }, { x: 122, y: 80, r: 11 }], pupilles: [{ x: 89, y: 84, r: 5 }, { x: 125, y: 82, r: 5 }],
};

// --- la pile de pneus : trois pneus de travers, une paquerette a pousse au milieu ---------------------------------------
const PNEUS = {
	w: 240, h: 240, pen: 'bleu', ancreBas: true,
	pieces: [
		{ d: rect(28, 176, 184, 58, 24), c: 'acier' }, { d: rect(44, 124, 172, 56, 24), c: 'acier' },
		{ d: placer(rond(122, 96, 82, 38), { rot: -8, cx: 122, cy: 96 }), c: 'acier' },
		{ d: placer(rond(122, 94, 44, 15), { rot: -8, cx: 122, cy: 94 }), c: 'encre', plat: true, fin: true },
		{ d: ruban([[124, 96], [120, 66], [128, 40]], 9, 7), c: 'vert', fin: true },
		{ d: eclat(130, 34, 28, 18, 7, 6, 0.2, 0.08), c: 'blanc', pen: 'jaune', fin: true }, { d: rond(130, 34, 9), c: 'jaune', pen: 'jaune', plat: true, fin: true },
	],
	lignes: [
		{ d: 'M 52 190 l 0 30 M 80 186 l 0 40 M 108 184 l 0 44 M 136 184 l 0 44 M 164 186 l 0 40 M 190 190 l 0 30', fin: true },
		{ d: 'M 68 136 l 0 32 M 96 132 l 0 40 M 124 130 l 0 44 M 152 132 l 0 40 M 180 136 l 0 32', fin: true },
		{ d: 'M 56 110 C 70 122, 100 130, 130 128', clair: true, fin: true },
	],
};

// --- le cone mordu : quelqu'un a croque dedans, des miettes orange en sont tombees ---------------------------------------
const CONE = {
	w: 170, h: 220, pen: 'rouge', ancreBas: true,
	pieces: [
		{ d: rect(8, 186, 150, 26, 7), c: 'orange' },
		{ d: 'M 64 14 L 100 14 L 110 62 C 96 64, 88 78, 98 88 C 84 92, 82 110, 96 118 C 88 128, 96 142, 112 140 L 126 138 L 136 192 L 28 192 Z', c: 'orange' },
		{ d: 'M 48 96 L 86 96 C 84 104, 86 114, 94 118 C 90 122, 90 128, 92 132 L 40 132 Z', c: 'blanc', plat: true, fin: true },
		{ d: rond(142, 150, 6), c: 'orange', plat: true }, { d: rond(152, 174, 5), c: 'orange', plat: true }, { d: rond(128, 168, 4), c: 'orange', plat: true },
	],
	lignes: [{ d: 'M 66 28 L 48 180', clair: true, fin: true }, { d: 'M 122 84 l 16 -8 M 126 104 l 18 0' }],
};

// --- le lampadaire tordu : il s'est plie en S et regarde par terre -----------------------------------------------------
const LAMPADAIRE = {
	w: 200, h: 500, pen: 'bleu', ancreBas: true,
	pieces: [
		{ d: ruban([[100, 480], [100, 400], [84, 330], [120, 266], [142, 200], [112, 130], [90, 84], [112, 46], [150, 40]], 30, 22), c: 'acier' },
		{ d: rect(74, 462, 52, 24, 5), c: 'acier' }, { d: rect(62, 482, 76, 12, 4), c: 'acier' },
		{ d: placer('M 150 70 C 152 104, 190 104, 192 72 Z', { k: 1.4, cx: 150, cy: 52 }), c: 'jaune', pen: 'jaune' },
		{ d: placer('M 140 26 L 194 32 C 200 34, 200 76, 194 78 L 148 76 C 140 74, 136 60, 140 26 Z', { k: 1.4, cx: 150, cy: 52 }), c: 'acier' },
	],
	lignes: [
		{ d: 'M 160 140 l -8 18 M 186 144 l 0 20 M 212 140 l 8 18', pen: 'jaune' },
		{ d: 'M 94 470 L 94 420', clair: true, fin: true }, { d: 'M 128 250 l 14 6 M 96 140 l -14 6', fin: true },
		{ d: 'M 152 34 L 200 40', clair: true, fin: true },
	],
};

// --- la plante dans une botte : une botte en caoutchouc rapiecee, une fleur qui pousse dedans -----------------------------
const BOTTE = {
	w: 200, h: 250, pen: 'jaune', ancreBas: true,
	pieces: [
		{ d: ruban([[92, 118], [86, 80], [96, 44]], 10, 8), c: 'vert', pen: 'bleu', fin: true },
		{ d: 'M 88 96 C 60 96, 44 78, 42 60 C 64 58, 84 72, 88 96 Z', c: 'vert', pen: 'bleu' }, { d: 'M 92 84 C 116 82, 134 66, 136 48 C 114 48, 96 62, 92 84 Z', c: 'vert', pen: 'bleu' },
		{ d: eclat(98, 38, 32, 21, 7, 4, 0.3, 0.08), c: 'rose', pen: 'rouge', fin: true }, { d: rond(98, 38, 10), c: 'jaune', plat: true, fin: true },
		{ d: 'M 58 114 L 124 114 L 126 190 C 164 190, 186 204, 186 226 L 186 238 L 54 238 Z', c: 'jaune' },
		{ d: rect(52, 106, 78, 18, 6), c: 'jaune' },
		{ d: rect(48, 232, 144, 14, 5), c: 'encre', plat: true },
		{ d: placer(rect(72, 150, 34, 26, 3), { rot: -10, cx: 89, cy: 163 }), c: 'creme', pen: 'rouge', plat: true, fin: true },
	],
	lignes: [
		{ d: 'M 78 152 l 4 6 M 96 148 l 4 6 M 80 172 l 4 6 M 98 168 l 4 6', pen: 'rouge', fin: true },
		{ d: 'M 66 130 L 64 222', clair: true, fin: true }, { d: 'M 140 200 C 156 202, 170 210, 176 222', clair: true, fin: true },
	],
};

// --- le canape defonce : un coussin affaisse, un ressort qui sort, la bourre qui s'echappe ---------------------------------
const CANAPE = {
	w: 400, h: 250, pen: 'bleu', ancreBas: true,
	pieces: [
		{ d: rect(66, 218, 20, 28, 3), c: 'brun' }, { d: rect(314, 218, 20, 28, 3), c: 'brun' },
		{ d: 'M 40 176 L 40 62 C 40 46, 54 36, 70 36 L 330 36 C 346 36, 360 46, 360 62 L 360 176 Z', c: 'violet' },
		{ d: 'M 280 52 C 270 40, 284 24, 298 32 C 304 18, 328 22, 328 38 C 344 38, 346 60, 330 64 C 322 76, 300 74, 296 64 C 284 68, 276 60, 280 52 Z', c: 'blanc' },
		{ d: rect(58, 190, 284, 34, 6), c: 'violet' },
		{ d: rect(74, 148, 128, 50, 10), c: 'rose', pen: 'rouge' },
		{ d: 'M 208 148 L 320 148 C 328 148, 332 154, 332 162 L 332 190 C 300 212, 236 212, 204 190 L 204 152 C 204 150, 206 148, 208 148 Z', c: 'rose', pen: 'rouge' },
		{ d: rect(14, 98, 62, 126, 22), c: 'violet' }, { d: rect(324, 98, 62, 126, 22), c: 'violet' },
		{ d: placer(rect(108, 78, 46, 30, 3), { rot: 8, cx: 131, cy: 93 }), c: 'creme', pen: 'jaune', plat: true, fin: true },
	],
	lignes: [
		{ d: 'M 268 176 C 244 166, 296 158, 268 146 C 244 136, 296 128, 270 116 C 252 108, 280 100, 276 90' },
		{ d: 'M 116 82 l 4 8 M 134 84 l 4 8 M 118 100 l 4 8 M 138 100 l 4 8', pen: 'jaune', fin: true },
		{ d: 'M 60 70 C 60 56, 70 50, 84 50', clair: true, fin: true }, { d: 'M 90 160 L 186 160', clair: true, fin: true },
		{ d: 'M 200 60 L 200 140', fin: true }, { d: 'M 30 120 l 0 60 M 370 120 l 0 60', clair: true, fin: true },
	],
};

// --- la borne d'incendie qui fuit : un jet part de travers et fait une flaque -------------------------------------------------
const BORNE = {
	w: 260, h: 250, pen: 'rouge', ancreBas: true,
	pieces: [
		{ d: 'M 196 240 C 196 224, 256 222, 256 240 C 256 248, 196 248, 196 240 Z', c: 'bleu', pen: 'bleu' },
		{ d: ruban([[168, 142], [204, 122], [230, 148], [236, 236]], 14, 30), c: 'bleu', pen: 'bleu' },
		{ d: rect(34, 126, 30, 36, 6), c: 'rouge' }, { d: rect(146, 126, 30, 36, 6), c: 'rouge' },
		{ d: rect(92, 26, 26, 30, 5), c: 'acier', pen: 'bleu' },
		{ d: 'M 60 232 L 60 110 C 60 76, 80 52, 105 52 C 130 52, 150 76, 150 110 L 150 232 Z', c: 'rouge' },
		{ d: rect(46, 224, 118, 22, 6), c: 'rouge' }, { d: rect(52, 96, 106, 16, 6), c: 'rouge' },
		{ d: rond(105, 150, 15), c: 'jaune', pen: 'jaune', fin: true },
		{ d: goutte(214, 76, 0.9), c: 'bleu', pen: 'bleu', fin: true }, { d: goutte(244, 104, 0.7), c: 'bleu', pen: 'bleu', fin: true },
	],
	lignes: [
		{ d: 'M 76 122 C 74 156, 76 190, 78 220', clair: true, fin: true }, { d: 'M 98 144 L 112 156 M 112 144 L 98 156', pen: 'jaune', fin: true },
		{ d: 'M 198 140 C 212 134, 222 146, 226 166', pen: 'bleu', clair: true, fin: true },
		{ d: 'M 124 184 l 14 0 M 124 200 l 14 0', fin: true },
	],
};

// --- le caddie renverse : couche sur le flanc, une roue qui tourne encore ------------------------------------------------------
const CADDIE = {
	w: 350, h: 250, pen: 'bleu', ancreBas: true,
	pieces: [
		{ d: 'M 30 232 L 40 78 L 58 76 L 48 234 Z', c: 'rouge', pen: 'rouge' },
		{ d: 'M 232 84 L 300 66 L 304 84 L 236 104 Z', c: 'acier' }, { d: 'M 240 206 L 300 222 L 296 240 L 238 226 Z', c: 'acier' },
		{ d: 'M 52 92 L 238 66 C 248 66, 252 72, 252 80 L 258 222 C 258 232, 252 238, 244 238 L 56 240 Z', c: 'gris' },
		{ d: rond(310, 72, 22), c: 'encre', plat: true }, { d: rond(310, 72, 8), c: 'gris', plat: true, fin: true },
		{ d: rond(306, 228, 20), c: 'encre', plat: true }, { d: rond(306, 228, 7), c: 'gris', plat: true, fin: true },
		{ d: placer(rect(86, 196, 40, 52, 6), { rot: -74, cx: 106, cy: 222 }), c: 'acier' },
		{ d: placer(rect(86, 212, 40, 18), { rot: -74, cx: 106, cy: 222 }), c: 'rouge', pen: 'rouge', plat: true, fin: true },
	],
	lignes: [
		{ d: 'M 96 88 L 100 198 M 140 82 L 146 238 M 184 76 L 192 238 M 226 70 L 236 238', fin: true },
		{ d: 'M 54 130 L 254 112 M 54 170 L 256 160 M 56 206 L 258 204', fin: true },
		{ d: 'M 284 40 C 296 30, 316 28, 330 36 M 340 56 C 346 68, 346 82, 340 94' },
		{ d: 'M 44 96 L 38 200', pen: 'rouge', clair: true, fin: true },
	],
};

export const AMBIANCE = [
	{ nom: 'poubelle', def: POUBELLE, W: 256, H: 320, studs: [4, 5] },
	{ nom: 'pneus', def: PNEUS, W: 320, H: 320, studs: [5, 5] },
	{ nom: 'cone', def: CONE, W: 224, H: 288, studs: [3.5, 4.5] },
	{ nom: 'lampadaire', def: { ...LAMPADAIRE, w: 240 }, W: 288, H: 640, studs: [4.5, 10] },
	{ nom: 'botte', def: BOTTE, W: 256, H: 320, studs: [4, 5] },
	{ nom: 'canape', def: CANAPE, W: 512, H: 320, studs: [8, 5] },
	{ nom: 'borne', def: BORNE, W: 336, H: 320, studs: [5.25, 5] },
	{ nom: 'caddie', def: CADDIE, W: 448, H: 320, studs: [7, 5] },
];

// Cette methode permet de lister les images des petits decors d'ambiance : une seule image en couleur par decor.
export function images() {
	return AMBIANCE.map((D) => ({ groupe: 'ambiance', nom: D.nom, W: D.W, H: D.H, studs: D.studs, famille: D.nom, svg: dessin(D.def, 'rempli', D.W, D.H, { marge: 18 }) }));
}
