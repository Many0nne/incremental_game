// Les lieux des lots 4 et 5 : la vanne geante du quai, le silo et sa fresque, et quatre grands decors pour l'est et l'ouest
// (panier de basket monstrueux, camion a pizzas, mur d'enceintes, chateau d'eau a tete).
// « trait » = silhouette de papier blanc au crayon, « rempli » = en couleur, a l'encre noire, au meme cadrage, pied en bas.
// Le rempli porte la meme ombre de papier que le trait (option « ombre ») : empile, il recouvre tout le trait.
import { dessin, cadrage, rond, eclat, placer, absolu, ruban, f } from './style.mjs';
import { dents } from './gribouillis.mjs';
import { goutte } from './collection.mjs';

const miroir = (d, cx) => placer(d, { miroir: true, cx });
const rect = (x, y, w, h, r = 0) => (r
	? `M ${x + r} ${y} L ${x + w - r} ${y} C ${x + w} ${y}, ${x + w} ${y}, ${x + w} ${y + r} L ${x + w} ${y + h - r} C ${x + w} ${y + h}, ${x + w} ${y + h}, ${x + w - r} ${y + h} L ${x + r} ${y + h} C ${x} ${y + h}, ${x} ${y + h}, ${x} ${y + h - r} L ${x} ${y + r} C ${x} ${y}, ${x} ${y}, ${x + r} ${y} Z`
	: `M ${x} ${y} L ${x + w} ${y} L ${x + w} ${y + h} L ${x} ${y + h} Z`);

// Cette methode permet de tracer un secteur d'anneau (un vide entre deux rayons d'un volant), angles en degres.
function secteur(cx, cy, r1, r2, a1, a2) {
	const p = (r, a) => `${f(cx + Math.cos((a * Math.PI) / 180) * r)} ${f(cy + Math.sin((a * Math.PI) / 180) * r)}`;
	return `M ${p(r2, a1)} A ${r2} ${r2} 0 0 1 ${p(r2, a2)} L ${p(r1, a2)} A ${r1} ${r1} 0 0 0 ${p(r1, a1)} Z`;
}

// --- la vanne geante du quai : porte d'ecluse, gros volant, 14 cases (2 x 7) que le jeu remplira, une par gribouillis -------
const PILIER = 'M 16 356 L 16 104 C 16 90, 26 82, 40 82 L 96 82 C 110 82, 120 90, 120 104 L 120 356 Z';
export const CASES = Array.from({ length: 14 }, (_, i) => [f(142.2 + 39.27 * (i % 7)), i < 7 ? 232 : 292]);
export const RAYON_CASE = 16;
const VOLANT = [260, 96, 74];
const VANNE = {
	w: 520, h: 360, pen: 'bleu', ancreBas: true,
	pieces: [
		{ d: PILIER, c: 'gris' }, { d: miroir(PILIER, 260), c: 'gris' },
		{ d: rect(8, 68, 120, 20, 5), c: 'acier' }, { d: rect(392, 68, 120, 20, 5), c: 'acier' },
		{ d: rect(248, 84, 24, 76), c: 'acier' },
		{ d: rect(112, 132, 296, 224), c: 'bleu' },
		{ d: 'M 112 356 L 112 344 C 140 330, 168 348, 204 338 C 250 326, 292 350, 340 338 C 368 330, 392 340, 408 344 L 408 356 Z', c: 'encre', plat: true },
		{ d: rect(50, 44, 420, 48, 6), c: 'jaune', pen: 'jaune' },
		{ d: rond(316.7, 48.4, 12), c: 'jaune', pen: 'jaune' },
		{ d: rond(...VOLANT), c: 'rouge', pen: 'rouge' },
		...[0, 72, 144, 216, 288].map((a) => ({ d: secteur(VOLANT[0], VOLANT[1], 24, 56, a - 6, a + 42), c: 'gris', pen: 'rouge', plat: true, fin: true })),
		{ d: rond(VOLANT[0], VOLANT[1], 14), c: 'jaune', pen: 'jaune', fin: true },
		...CASES.map(([x, y]) => ({ d: rond(x, y, RAYON_CASE), c: 'blanc', plat: true, fin: true })),
		{ d: 'M 40 170 L 32 134 L 52 152 L 68 126 L 84 152 L 104 134 L 96 170 Z', c: 'rouge', pen: 'rouge' },
		{ d: eclat(452, 150, 30, 13, 5, 6, -1.57, 0), c: 'jaune', pen: 'jaune' },
		// la fuite : deux pansements en croix n'y font rien, l'encre gicle par le joint
		{ d: placer(rect(350, 176, 56, 16, 4), { rot: 28, cx: 378, cy: 184 }), c: 'creme', pen: 'jaune', fin: true },
		{ d: placer(rect(350, 176, 56, 16, 4), { rot: -28, cx: 378, cy: 184 }), c: 'creme', pen: 'jaune', fin: true },
		{ d: ruban([[398, 186], [436, 178], [468, 210], [482, 290], [484, 340]], 12, 28), c: 'encre', plat: true },
		{ d: eclat(484, 340, 30, 15, 8, 14, 0.2), c: 'encre', plat: true },
	],
	lignes: [
		{ d: 'M 186 150 L 186 206 M 186 318 L 186 336 M 260 170 L 260 206 M 334 150 L 334 206 M 334 318 L 334 336', fin: true },
		{ d: 'M 128 146 l 1 0 M 160 146 l 1 0 M 360 146 l 1 0 M 392 146 l 1 0 M 128 326 l 1 0 M 392 326 l 1 0', pen: 'bleu' },
		{ d: 'M 74 68 l 1 0 M 104 68 l 1 0 M 140 68 l 1 0 M 380 68 l 1 0 M 416 68 l 1 0 M 446 68 l 1 0', pen: 'jaune' },
		{ d: 'M 30 210 l 0 60 M 44 300 l 0 36 M 486 110 l 0 30', fin: true },
		{ d: 'M 212 62 C 226 40, 256 32, 284 38', pen: 'rouge', clair: true, fin: true },
		{ d: 'M 124 262 L 396 262', fin: true },
	],
	reflets: [[90, 56, 26, 3, 0], [420, 56, 26, 3, 0]],
};

// --- le silo : haut et large, et la fresque de Mamie Bombe au meme cadrage, a poser par-dessus ----------------------
const SILO = {
	w: 400, h: 420, pen: 'bleu', ancreBas: true,
	pieces: [
		{ d: 'M 28 404 L 28 152 C 28 124, 44 112, 70 112 L 70 134 C 58 134, 50 140, 50 152 L 50 404 Z', c: 'jaune', pen: 'jaune' },
		{ d: rect(346, 92, 40, 316, 4), c: 'acier' },
		{ d: rect(182, 14, 36, 34, 4), c: 'acier' }, { d: 'M 168 20 L 232 20 L 224 6 L 176 6 Z', c: 'rouge', pen: 'rouge' },
		{ d: 'M 60 112 L 340 112 L 340 398 C 340 410, 60 410, 60 398 Z', c: 'gris' },
		{ d: 'M 34 394 L 366 394 L 374 416 L 26 416 Z', c: 'acier' },
		{ d: 'M 40 116 C 90 66, 150 44, 200 40 C 250 44, 310 66, 360 116 C 300 128, 100 128, 40 116 Z', c: 'rouge', pen: 'rouge' },
		{ d: eclat(96, 366, 15, 8, 7, 3, 0.2), c: 'rouge', pen: 'rouge', fin: true }, { d: eclat(132, 370, 13, 7, 7, 5, 0.5), c: 'jaune', pen: 'jaune', fin: true }, { d: eclat(164, 366, 14, 7, 7, 8, 0.1), c: 'bleu', fin: true },
	],
	lignes: [
		{ d: 'M 62 196 L 338 196 M 62 268 L 338 268 M 62 340 L 338 340', fin: true },
		{ d: 'M 354 124 L 378 124 M 354 156 L 378 156 M 354 188 L 378 188 M 354 220 L 378 220 M 354 252 L 378 252 M 354 284 L 378 284 M 354 316 L 378 316 M 354 348 L 378 348 M 354 380 L 378 380' },
		{ d: 'M 76 146 l 1 0 M 120 146 l 1 0 M 164 146 l 1 0 M 236 146 l 1 0 M 280 146 l 1 0 M 324 146 l 1 0' },
		{ d: 'M 80 164 L 80 148 L 96 148 M 320 164 L 320 148 L 304 148 M 80 312 L 80 328 L 96 328 M 320 312 L 320 328 L 304 328', pen: 'rouge', fin: true },
		{ d: 'M 186 232 L 214 232 M 200 218 L 200 246', pen: 'rouge', fin: true },
		{ d: 'M 96 84 C 130 62, 164 52, 196 50', pen: 'rouge', clair: true, fin: true },
		{ d: 'M 39 180 l 0 40 M 39 260 l 0 80', pen: 'jaune', clair: true, fin: true },
	],
	reflets: [[200, 12, 14, 2.5, 0]],
};

// la fresque : un pavillon de pirate a la facon de Mamie. Sa propre tete, couronnee, la langue tiree, sur deux bombes croisees,
// dans un panneau bleu a rayons qui coule par le bas. Toutes les pieces tiennent dans le corps du silo.
const PANNEAU_F = 'M 86 130 L 314 130 C 322 130, 328 136, 328 144 L 328 366 C 328 374, 322 380, 314 380 L 304 380 L 304 392 C 304 400, 290 400, 290 392 L 290 380 L 236 380 L 236 398 C 236 406, 222 406, 222 398 L 222 380 L 136 380 L 136 390 C 136 398, 122 398, 122 390 L 122 380 L 86 380 C 78 380, 72 374, 72 366 L 72 144 C 72 136, 78 130, 86 130 Z';
const rayons = Array.from({ length: 9 }, (_, i) => {
	const p = (a) => `${f(200 + Math.cos((a * Math.PI) / 180) * 320)} ${f(262 + Math.sin((a * Math.PI) / 180) * 320)}`;
	return `<path d="M 200 262 L ${p(i * 40 - 10)} L ${p(i * 40 + 10)} Z" fill="#b5e4ff" opacity=".55"/>`;
}).join('');
const BOMBE_F = [rect(-20, -122, 40, 258, 6), 'M -20 -122 C -20 -141, 20 -141, 20 -122 Z', rect(-8, -153, 16, 15), rect(-20, -108, 40, 24), rect(-20, 86, 40, 24)];
const croisee = (rot, teinte) => {
	const pose = (d) => placer(d, { rot, cx: 0, cy: 0, dx: 200, dy: 262 });
	return [
		{ d: pose(BOMBE_F[2]), c: 'blanc', fin: true }, { d: pose(BOMBE_F[1]), c: 'acier' }, { d: pose(BOMBE_F[0]), c: teinte },
		{ d: pose(BOMBE_F[3]), c: 'blanc', plat: true, fin: true }, { d: pose(BOMBE_F[4]), c: 'blanc', plat: true, fin: true },
	];
};
const T8 = (d) => placer(absolu(d), { dy: 8 });
const VERRE_F = T8('M 132 222 L 196 238 C 198 262, 188 282, 168 282 C 148 282, 138 264, 142 244 Z');
const FRESQUE = {
	w: 400, h: 420, pen: 'rouge', ancreBas: true,
	pieces: [
		{ d: PANNEAU_F, c: 'bleu', motif: rayons },
		{ d: eclat(200, 262, 120, 90, 14, 5, 0.1, 0.1), c: 'jaune' },
		...croisee(-45, 'rouge'), ...croisee(45, 'vert'),
		{ d: eclat(96, 262, 17, 7.5, 5, 2, -1.57, 0), c: 'blanc' }, { d: eclat(304, 262, 17, 7.5, 5, 4, -1.57, 0), c: 'blanc' },
		{ d: rond(200, 266, 90, 94), c: 'blanc', plat: true },
		// la tete : oreilles a anneaux, visage, bouche grande ouverte, une dent, la langue qui pend
		{ d: rond(131, 298, 13), c: 'jaune' }, { d: rond(269, 298, 13), c: 'jaune' },
		{ d: T8('M 200 190 C 246 190, 270 220, 268 256 C 270 300, 240 326, 200 326 C 160 326, 130 300, 132 256 C 130 220, 154 190, 200 190 Z'), c: 'creme' },
		{ d: T8('M 160 292 C 184 302, 220 302, 242 288 C 244 310, 226 322, 202 322 C 180 322, 162 310, 160 292 Z'), c: 'encre', plat: true, fin: true },
		{ d: T8('M 176 297 L 192 299 L 192 311 L 177 309 Z'), c: 'blanc', plat: true, fin: true },
		{ d: T8('M 192 310 C 198 300, 224 300, 228 312 C 234 338, 228 360, 211 362 C 194 362, 188 336, 192 310 Z'), c: 'rose' },
		// les lunettes papillon
		{ d: VERRE_F, c: 'rouge' }, { d: miroir(VERRE_F, 200), c: 'rouge' },
		{ d: placer(VERRE_F, { k: 0.6, cx: 168, cy: 264 }), c: 'blanc', plat: true, fin: true }, { d: miroir(placer(VERRE_F, { k: 0.6, cx: 168, cy: 264 }), 200), c: 'blanc', plat: true, fin: true },
		// les boucles violettes et la couronne
		{ d: T8('M 130 252 C 110 238, 112 206, 134 200 C 128 176, 156 160, 176 172 C 186 156, 214 156, 224 172 C 244 160, 272 176, 266 200 C 288 206, 290 238, 270 252 C 266 228, 246 214, 200 212 C 154 214, 134 228, 130 252 Z'), c: 'violet' },
		{ d: T8('M 162 182 L 152 138 L 180 160 L 200 130 L 220 160 L 248 138 L 238 182 Z'), c: 'orange' },
		{ d: rond(200, 174, 6), c: 'blanc', plat: true, fin: true },
	],
	lignes: [
		{ d: T8('M 196 246 C 199 241, 201 241, 204 246') }, { d: T8('M 200 262 C 192 276, 194 286, 204 286'), fin: true },
		{ d: T8('M 152 250 L 186 258 M 248 250 L 214 258'), fin: true },
		{ d: T8('M 208 318 L 213 348'), fin: true },
		{ d: T8('M 150 196 c 6 -8 16 -8 20 0 M 190 182 c 6 -8 16 -8 20 0 M 232 194 c 6 -8 16 -8 20 0'), fin: true },
		{ d: T8('M 152 304 c 4 6 4 10 0 14 M 250 302 c -4 6 -4 10 0 14'), fin: true },
		{ d: 'M 106 166 L 132 192 M 294 166 L 268 192', clair: true, fin: true },
	],
	pupilles: [{ x: 172, y: 270, r: 6 }, { x: 228, y: 270, r: 6 }],
	joues: [[150, 302, 11], [252, 300, 11]],
};

// --- le panier de basket monstrueux : le panneau est sa tete, le cercle sa levre, il a gobe le ballon -------------------
// Cette methode permet de decaler tout un dessin en largeur (pieces, traits, yeux, reflets), pour le recadrer sans vide.
function decale(def, dx) {
	const d = (s) => placer(absolu(s), { dx });
	const pt = (e) => (Array.isArray(e) ? [e[0] + dx, ...e.slice(1)] : { ...e, x: e.x + dx });
	return { ...def, pieces: def.pieces.map((p) => ({ ...p, d: d(p.d) })), lignes: (def.lignes || []).map((l) => ({ ...l, d: d(l.d) })),
		yeux: (def.yeux || []).map(pt), pupilles: (def.pupilles || []).map(pt), reflets: (def.reflets || []).map(pt) };
}
const PIECES_PANIER = [
	{ d: 'M 376 316 L 376 290 C 376 280, 384 274, 394 274 L 486 274 C 496 274, 504 280, 504 290 L 504 316 Z', c: 'acier', pen: 'bleu' },
	{ d: 'M 426 278 L 426 152 C 426 108, 400 84, 356 84 L 336 84 L 336 110 L 356 110 C 384 110, 400 126, 400 152 L 400 278 Z', c: 'bleu', pen: 'bleu' },
	{ d: 'M 156 34 L 142 4 L 186 28 Z', c: 'creme', pen: 'jaune' }, { d: 'M 334 34 L 348 4 L 304 28 Z', c: 'creme', pen: 'jaune' },
	{ d: rect(140, 24, 210, 150, 16), c: 'violet', pen: 'bleu' },
	{ d: 'M 174 276 L 316 276 L 298 312 L 192 312 Z', c: 'blanc', pen: 'bleu' },
	{ d: 'M 162 166 L 328 166 L 322 266 L 168 266 Z', c: 'encre', plat: true },
	// le ballon, coince dans la gueule : les dents du haut mordent dedans, la levre du bas le retient
	{ d: rond(245, 220, 61), c: 'orange', pen: 'rouge', ballon: true },
	{ d: dents(170, 320, 170, 21, 5), c: 'blanc', plat: true, fin: true },
	{ d: rond(245, 269, 88, 14), c: 'rouge', pen: 'rouge' },
	{ d: 'M 192 258 C 170 250, 146 262, 138 286 C 132 308, 154 314, 168 300 C 180 286, 204 280, 226 276 L 226 260 Z', c: 'rose', pen: 'rouge' },
];
const BALLON = PIECES_PANIER.findIndex((p) => p.ballon);
const PANIER = decale({
	w: 404, h: 320, pen: 'rouge', ancreBas: true,
	pieces: PIECES_PANIER,
	lignes: [
		{ d: 'M 186 224 C 216 212, 274 212, 304 224', pen: 'rouge', fin: true, sous: BALLON }, { d: 'M 245 186 C 231 206, 231 240, 245 258', pen: 'rouge', fin: true, sous: BALLON },
		{ d: 'M 172 50 L 236 70 M 318 52 L 262 70', pen: 'bleu' },
		{ d: 'M 192 284 L 208 310 M 228 284 L 238 310 M 262 284 L 258 310 M 298 284 L 284 310 M 192 298 L 298 298', pen: 'bleu', fin: true },
		{ d: 'M 152 276 C 150 288, 154 296, 162 298', pen: 'rouge', fin: true },
		{ d: 'M 320 120 l 12 10 l -10 8 l 10 10', pen: 'bleu', fin: true }, { d: 'M 412 150 L 412 262', pen: 'bleu', clair: true, fin: true },
		{ d: 'M 392 296 l 96 0', pen: 'bleu', fin: true },
	],
	yeux: [{ x: 206, y: 98, r: 25, pen: 'bleu' }, { x: 284, y: 98, r: 20, pen: 'bleu' }],
	pupilles: [{ x: 212, y: 110, r: 10, pen: 'bleu' }, { x: 280, y: 108, r: 8, pen: 'bleu' }],
	reflets: [[168, 44, 3, 12, 0], [216, 206, 12, 4.5, -30]],
}, -116);

// --- le camion a pizzas : une part geante plantee dans le toit, dont le fromage degouline sur le guichet -----------------
const rayures = [92, 164, 236].map((x) => `<path d="M ${x} 100 L ${x + 36} 100 L ${x + 36} 190 L ${x} 190 Z" fill="#4be04b"/>`).join('');
const CAMION = {
	w: 520, h: 320, pen: 'rouge', ancreBas: true,
	pieces: [
		{ d: 'M 204 126 L 124 36 C 168 6, 246 6, 288 38 Z', c: 'jaune', pen: 'jaune' },
		{ d: 'M 116 40 C 164 0, 252 0, 296 42 L 284 54 C 244 24, 168 24, 128 52 Z', c: 'brun', pen: 'jaune' },
		{ d: rond(180, 60, 12), c: 'rouge', fin: true }, { d: rond(232, 64, 11), c: 'rouge', fin: true }, { d: rond(206, 96, 9), c: 'rouge', fin: true },
		{ d: rect(42, 92, 28, 34), c: 'acier', pen: 'bleu' },
		{ d: 'M 36 94 C 22 88, 24 68, 42 68 C 44 52, 70 52, 72 70 C 88 70, 90 92, 76 94 Z', c: 'blanc', pen: 'bleu' },
		{ d: 'M 28 266 L 28 136 C 28 124, 36 116, 48 116 L 352 116 L 352 266 Z', c: 'rouge' },
		{ d: 'M 352 152 L 426 152 C 452 154, 478 186, 488 224 L 492 266 L 352 266 Z', c: 'orange' },
		{ d: 'M 366 166 L 422 166 C 440 170, 458 192, 466 216 L 366 216 Z', c: 'bleuClair', pen: 'bleu', fin: true },
		{ d: rect(466, 248, 46, 20, 4), c: 'acier', pen: 'bleu' }, { d: rond(482, 232, 9), c: 'jaune', pen: 'jaune', fin: true },
		{ d: rect(84, 150, 200, 76), c: 'encre', plat: true },
		{ d: rect(74, 220, 220, 16, 3), c: 'creme', pen: 'jaune' },
		{ d: 'M 76 118 L 292 118 L 308 158 C 296 170, 284 170, 272 158 C 260 170, 248 170, 236 158 C 224 170, 212 170, 200 158 C 188 170, 176 170, 164 158 C 152 170, 140 170, 128 158 C 116 170, 104 170, 92 158 C 80 170, 68 170, 60 158 Z', c: 'blanc', pen: 'bleu', motif: rayures },
		{ d: 'M 154 116 C 156 142, 160 152, 167 152 C 174 152, 174 138, 181 138 C 189 138, 187 180, 195 182 C 203 182, 203 142, 211 142 C 219 142, 217 166, 225 166 C 233 166, 233 134, 241 132 C 249 134, 247 152, 253 150 C 259 148, 260 132, 260 116 Z', c: 'jaune', pen: 'jaune' },
		{ d: rond(126, 278, 38), c: 'encre', plat: true }, { d: rond(398, 278, 38), c: 'encre', plat: true },
		{ d: rond(126, 278, 15), c: 'gris', pen: 'bleu', fin: true }, { d: rond(398, 278, 15), c: 'gris', pen: 'bleu', fin: true },
	],
	lignes: [
		{ d: 'M 30 248 L 350 248', fin: true }, { d: 'M 352 152 L 352 264', fin: true }, { d: 'M 376 232 l 18 0', fin: true },
		{ d: 'M 150 40 C 176 24, 232 22, 262 40', pen: 'jaune', clair: true, fin: true },
		{ d: 'M 378 176 L 404 204', pen: 'bleu', clair: true, fin: true },
		{ d: 'M 48 80 c 4 -6 12 -6 16 0', pen: 'bleu', fin: true },
		{ d: 'M 312 196 l 0 26 M 326 204 l 0 14', fin: true },
	],
	reflets: [[60, 128, 22, 3, 0]],
};

// --- le mur d'enceintes de la fete sauvage : l'enceinte du milieu hurle, tweeters plisses, langue dehors ----------------
const hp = (x, y, r) => [{ d: rond(x, y, r), c: 'acier', pen: 'bleu' }, { d: rond(x, y, r * 0.68), c: 'encre', pen: 'bleu', plat: true, fin: true }, { d: rond(x, y, r * 0.22), c: 'gris', pen: 'bleu', plat: true, fin: true }];
const ENCEINTES = {
	w: 520, h: 320, pen: 'bleu', ancreBas: true,
	pieces: [
		{ d: rect(36, 180, 136, 136, 6), c: 'bleu' }, ...hp(104, 250, 48),
		{ d: rect(56, 100, 110, 82, 6), c: 'rouge', pen: 'rouge' }, ...hp(88, 142, 24), ...hp(136, 142, 24),
		{ d: rect(348, 156, 140, 160, 6), c: 'rouge', pen: 'rouge' }, ...hp(418, 240, 52),
		{ d: 'M 398 80 L 412 30 L 428 30 L 442 80 Z', c: 'orange', pen: 'rouge' }, { d: 'M 407 50 L 433 50 L 437 64 L 403 64 Z', c: 'blanc', pen: 'rouge', plat: true, fin: true },
		{ d: rect(360, 78, 112, 80, 6), c: 'bleu' },
		{ d: 'M 380 96 L 452 96 L 440 140 L 392 140 Z', c: 'jaune', pen: 'jaune' }, { d: 'M 396 106 L 436 106 L 430 130 L 402 130 Z', c: 'encre', pen: 'jaune', plat: true, fin: true },
		{ d: rect(196, 34, 128, 60, 6), c: 'jaune', pen: 'jaune' },
		{ d: rond(226, 64, 15), c: 'encre', pen: 'jaune', plat: true, fin: true }, { d: rond(260, 64, 15), c: 'encre', pen: 'jaune', plat: true, fin: true }, { d: rond(294, 64, 15), c: 'encre', pen: 'jaune', plat: true, fin: true },
		{ d: rect(168, 92, 184, 224, 8), c: 'violet' },
		{ d: rond(218, 134, 25), c: 'gris' }, { d: rond(302, 134, 25), c: 'gris' },
		{ d: rond(260, 236, 74), c: 'acier' }, { d: rond(260, 236, 59), c: 'encre', plat: true, fin: true },
		{ d: 'M 252 180 C 250 198, 254 208, 260 208 C 266 208, 270 198, 268 180 Z', c: 'rose', pen: 'rouge', fin: true },
		{ d: 'M 222 262 C 232 240, 288 240, 298 262 C 304 286, 284 302, 260 302 C 236 302, 216 286, 222 262 Z', c: 'rose', pen: 'rouge', fin: true },
	],
	lignes: [
		{ d: 'M 202 120 L 232 134 L 202 148' }, { d: 'M 318 120 L 288 134 L 318 148' },
		{ d: 'M 260 250 L 260 292', pen: 'rouge', fin: true },
		{ d: 'M 22 204 C 8 232, 8 268, 22 296', pen: 'rouge' }, { d: 'M 498 190 C 514 222, 514 264, 498 296', pen: 'rouge' },
		{ d: 'M 150 62 l 14 12 l -14 10 l 14 12', pen: 'rouge' }, { d: 'M 346 44 l -12 14 l 14 8 l -10 14', pen: 'rouge' },
		{ d: 'M 46 190 l 1 0 M 162 190 l 1 0 M 46 306 l 1 0 M 162 306 l 1 0 M 358 166 l 1 0 M 478 166 l 1 0 M 358 306 l 1 0 M 478 306 l 1 0 M 178 102 l 1 0 M 342 102 l 1 0' },
		{ d: 'M 180 300 l 0 6 M 340 300 l 0 6', fin: true },
	],
	reflets: [[80, 110, 16, 3, 0], [384, 88, 16, 3, 0], [214, 44, 16, 3, 0]],
};

// --- le chateau d'eau : quelqu'un lui a dessine une tete, de travers, qui tire la langue ----------------------------------
const PIED_C = 'M 52 456 L 90 236 L 112 236 L 78 456 Z';
const CHATEAU = {
	w: 300, h: 460, pen: 'bleu', ancreBas: true,
	pieces: [
		{ d: rect(144, 22, 12, 40), c: 'acier' }, { d: rond(150, 20, 10), c: 'jaune', pen: 'jaune' },
		{ d: rect(139, 236, 22, 220), c: 'bleu' },
		{ d: PIED_C, c: 'acier' }, { d: miroir(PIED_C, 150), c: 'acier' },
		{ d: ruban([[96, 328], [204, 394]], 8, 8), c: 'acier', fin: true }, { d: ruban([[204, 328], [96, 394]], 8, 8), c: 'acier', fin: true },
		{ d: rect(74, 318, 152, 13, 3), c: 'acier' }, { d: rect(62, 392, 176, 13, 3), c: 'acier' },
		{ d: goutte(174, 286, 1.1), c: 'bleu', fin: true },
		{ d: 'M 24 150 C 24 92, 78 62, 150 62 C 222 62, 276 92, 276 150 C 276 198, 250 242, 150 246 C 50 242, 24 198, 24 150 Z', c: 'bleuClair' },
		{ d: 'M 40 104 C 72 44, 228 44, 260 104 C 220 86, 80 86, 40 104 Z', c: 'rouge', pen: 'rouge' },
		{ d: 'M 80 178 C 118 198, 182 198, 220 174 C 218 216, 188 232, 152 232 C 116 232, 84 216, 80 178 Z', c: 'blanc', pen: 'rouge' },
		{ d: 'M 168 214 C 174 204, 200 204, 204 216 C 210 244, 206 268, 188 270 C 172 270, 164 240, 168 214 Z', c: 'rose', pen: 'rouge' },
		{ d: rect(28, 238, 244, 14, 5), c: 'acier' },
	],
	lignes: [
		{ d: 'M 112 184 L 114 222 M 140 190 L 141 230 M 168 190 L 168 212 M 196 182 L 195 206', pen: 'rouge', fin: true },
		{ d: 'M 66 110 L 126 124 M 234 106 L 186 122', pen: 'rouge' },
		{ d: 'M 96 170 l 0 16 M 104 168 l 0 10', pen: 'rouge', fin: true }, { d: 'M 186 222 L 190 256', pen: 'rouge', fin: true },
		{ d: 'M 44 154 C 44 116, 70 92, 104 82', clair: true, fin: true },
		{ d: 'M 34 245 l 1 0 M 80 245 l 1 0 M 126 245 l 1 0 M 172 245 l 1 0 M 218 245 l 1 0 M 264 245 l 1 0' },
	],
	yeux: [{ x: 102, y: 142, r: 25, pen: 'rouge' }, { x: 196, y: 138, r: 19, pen: 'rouge' }],
	pupilles: [{ x: 108, y: 146, r: 10, pen: 'rouge' }, { x: 192, y: 142, r: 7.5, pen: 'rouge' }],
	joues: [[62, 176, 13], [238, 170, 12]],
	reflets: [[150, 76, 30, 3, 0]],
};

export const LIEUX = [
	{ nom: 'vanne', def: VANNE, W: 1024, H: 720, studs: [32, 22.5] },
	{ nom: 'silo', def: SILO, W: 1024, H: 1024, studs: [40, 40] },
	{ nom: 'fresque', def: FRESQUE, W: 1024, H: 1024, studs: [40, 40], nu: true, meta: { pour: 'decor/silo_rempli', usage: 'a poser sur le silo colorie, meme taille, meme position' } },
	{ nom: 'panier', def: PANIER, W: 800, H: 640, studs: [20, 16], meta: { idee: 'cible : y envoyer une boulette ou y sauter donne un bonus d\'encre' } },
	{ nom: 'camion', def: CAMION, W: 1024, H: 640, studs: [28, 17.5], meta: { idee: 'comptoir : echanger des pieces contre une part qui accelere la troupe un moment' } },
	{ nom: 'enceintes', def: ENCEINTES, W: 1024, H: 640, studs: [28, 17.5], meta: { idee: 'zone de fete : la troupe peint plus vite tant que le joueur reste a portee du son' } },
	{ nom: 'chateau', def: CHATEAU, W: 672, H: 1024, studs: [21, 32], meta: { idee: 'reserve : remplit d\'un coup les pots du joueur, une fois par page' } },
];
const MARGE = 30;

// Cette methode permet de lister les images des lieux : silhouette de papier (trait) et version en couleur (rempli) de chacun.
// La fresque n'a pas de papier (elle se pose sur le silo). Le manifeste porte les 14 cases de la vanne, en pixels de l'image.
export function images() {
	const out = [];
	for (const D of LIEUX) {
		const meta = { ...(D.meta || {}) };
		if (D.nom === 'vanne') {
			const c = cadrage(D.def, D.W, D.H, MARGE);
			const px = (x, y) => [Math.round(c.tx + x * c.k), Math.round(c.ty + y * c.k)];
			meta.reperes = { cases: CASES.map(([x, y]) => px(x, y)), rayonCase: Math.round(RAYON_CASE * c.k), volant: [...px(VOLANT[0], VOLANT[1]), Math.round(VOLANT[2] * c.k)] };
		}
		for (const version of ['trait', 'rempli']) {
			out.push({
				groupe: 'decor', nom: `${D.nom}_${version}`, W: D.W, H: D.H, studs: D.studs, famille: D.nom, version, meta,
				svg: dessin(D.def, version, D.W, D.H, { marge: MARGE, papier: version === 'trait' && !D.nu, ombre: !D.nu, trait: 9, contour: 12 }),
			});
		}
	}
	return out;
}
