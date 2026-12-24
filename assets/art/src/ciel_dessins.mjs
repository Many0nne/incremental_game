// Les dessins a peindre de la cite du ciel (docs/design/ciel.md) : cinq dessins de page (cerf-volant, avion en papier, montgolfiere,
// oiseau a casquette, soucoupe) et le grand dessin, un dragon-cerf-volant qui a le vertige, en 10 zones.
// Memes regles que dessins3.mjs et grands2.mjs, pour que le rempli recouvre tout le trait : pas de piece « fin » sur le bord de la
// silhouette, pas de trait « fin » dans le vide, des yeux poses sur une piece.
import { dessin, rond, ruban, eclat, placer, f } from './style.mjs';
import { anneau, miroir, rect } from './monde_kit.mjs';
import { chantier, imagesGrands } from './grands2.mjs';
import { bosses } from './ciel_vivants.mjs';

// un oeil mi-clos fait de pieces, pour que la paupiere passe dessus
const oeilLas = (x, y, k, paupiere) => [{ d: rond(x, y, k), c: 'blanc', fin: true, plat: true }, { d: rond(x, y + k * 0.32, k * 0.33), c: 'encre', fin: true, plat: true },
	{ d: `M ${f(x - k - 2)} ${f(y - k * 0.14)} C ${f(x - k)} ${f(y - k * 1.4)}, ${f(x + k)} ${f(y - k * 1.4)}, ${f(x + k + 2)} ${f(y - k * 0.14)} Z`, c: paupiere, fin: true, plat: true }];

// --- cerf-volant : il se promene tout seul, et tient sa propre laisse --------------------------------------------------
// Un delta jaune, souriant, sans dents : Kite Bully est un losange turquoise a dents, sur la meme page. On ne doit jamais hesiter.
// (premiere version, a corps bombe et ailes festonnees : elle se lisait comme un calmar)
const NOEUD_CV = 'M 0 0 C -10 -17, -27 -18, -28 -8 L -28 10 C -27 19, -10 16, 0 0 C 10 -17, 27 -18, 28 -8 L 28 10 C 27 19, 10 16, 0 0 Z';
const CERFVOLANT = {
	w: 264, h: 256, pen: 'jaune',
	pieces: [
		{ d: ruban([[126, 158], [106, 184], [120, 212], [88, 240]], 12, 11), c: 'encre', plat: true },
		{ d: placer(NOEUD_CV, { rot: -14, dx: 110, dy: 188 }), c: 'rouge' }, { d: placer(NOEUD_CV, { rot: 30, dx: 92, dy: 236, k: 0.9 }), c: 'bleu' },
		{ d: ruban([[172, 134], [184, 172], [208, 194]], 20, 17), c: 'jaune' },
		{ d: 'M 132 8 L 6 142 L 98 134 L 132 170 Z', c: 'jaune' }, { d: 'M 132 8 L 258 142 L 166 134 L 132 170 Z', c: 'orange' },
		{ d: rect(200, 170, 42, 14, 5), c: 'brun' }, { d: rect(206, 182, 30, 32, 3), c: 'rouge' }, { d: rect(200, 212, 42, 14, 5), c: 'brun' },
		{ d: rond(206, 197, 11), c: 'jaune' },
	],
	lignes: [{ d: 'M 140 162 C 144 224, 178 242, 206 224' }, { d: 'M 40 118 L 92 114 M 224 118 L 172 114', fin: true }, { d: 'M 110 124 C 118 140, 146 140, 154 124' },
		{ d: 'M 216 192 L 230 195 M 218 202 L 230 205', fin: true }, { d: 'M 112 48 L 78 84', clair: true, fin: true }],
	yeux: [[113, 92, 17], [151, 91, 15]], pupilles: [[118, 96, 7.5], [155, 95, 6.5]],
	joues: [[90, 116, 8], [174, 115, 8]],
};

// --- avion en papier : le nez plie en deux, un pansement, et il y retourne ----------------------------------------------
const AVION = {
	w: 252, h: 196, pen: 'bleu',
	pieces: [
		{ d: 'M 50 92 L 230 8 L 156 100 Z', c: 'gris' },
		{ d: 'M 46 104 L 176 118 L 124 188 Z', c: 'bleu' },
		{ d: 'M 60 78 L 30 6 L 6 66 L 50 124 Z', c: 'bleu' },
		{ d: 'M 46 84 L 246 52 L 184 164 L 46 118 Z', c: 'bleuClair' },
		{ d: placer('M -27 -11 L 27 -11 L 27 11 L -27 11 Z', { rot: 74, dx: 50, dy: 98 }), c: 'creme' },
	],
	lignes: [{ d: 'M 164 84 L 224 72 M 174 106 L 212 96 M 178 128 L 198 122', fin: true }, { d: 'M 84 76 L 104 80 M 152 66 L 132 72' }, { d: 'M 92 122 C 106 134, 130 132, 144 116' }, { d: 'M 139 115 L 149 121', fin: true },
		{ d: 'M 46 92 l 7 2 M 48 104 l 7 2', fin: true }, { d: 'M 28 34 L 24 72', fin: true }, { d: 'M 108 156 L 124 166', fin: true }],
	yeux: [[102, 100, 15], [138, 95, 14]], pupilles: [[95, 102, 6.5], [131, 98, 6]],
	reflets: [[196, 70, 14, 3, -10]],
};

// --- montgolfiere : son unique passager est un herisson, et elle vient de s'en rendre compte -----------------------------
const BALLON_M = 'M 116 6 C 176 6, 210 42, 210 90 C 210 130, 178 152, 148 170 L 84 170 C 54 152, 22 130, 22 90 C 22 42, 56 6, 116 6 Z';
const MONTGOLFIERE = {
	w: 232, h: 276, pen: 'rouge',
	pieces: [
		{ d: BALLON_M, c: 'rouge' },
		{ d: 'M 116 6 C 66 16, 44 56, 46 96 C 48 130, 70 154, 92 170 L 140 170 C 162 154, 184 130, 186 96 C 188 56, 166 16, 116 6 Z', c: 'jaune' },
		{ d: 'M 116 6 C 84 24, 68 56, 68 94 C 68 130, 86 154, 102 170 L 130 170 C 146 154, 164 130, 164 94 C 164 56, 148 24, 116 6 Z', c: 'rouge' },
		{ d: 'M 82 164 L 150 164 L 146 178 L 86 178 Z', c: 'bleu' },
		{ d: eclat(116, 220, 40, 27, 13, 52, 0.12, 0.1), c: 'brun' }, { d: rond(116, 226, 23, 20), c: 'creme', fin: true },
		{ d: 'M 66 236 L 166 236 L 158 272 L 74 272 Z', c: 'brun' },
	],
	lignes: [{ d: 'M 84 178 L 74 236 M 148 178 L 158 236' }, { d: 'M 82 60 L 104 52 M 150 58 L 130 51' }, { d: 'M 92 138 C 98 128, 106 146, 114 136 C 120 128, 128 144, 140 134' },
		{ d: 'M 72 248 L 160 248 M 74 260 L 158 260 M 92 238 l 2 32 M 116 238 l 0 32 M 140 238 l -2 32', fin: true }, { d: 'M 105 218 l 1 2 M 126 218 l 1 2', sous: 5 }, { d: 'M 34 74 C 38 52, 50 36, 66 26', clair: true }],
	yeux: [[96, 92, 22], [138, 90, 19]], pupilles: [[100, 105, 8.5], [135, 102, 7.5]],
};

// --- oiseau a casquette : les ailes derriere la tete, c'est l'helice de sa casquette qui travaille ------------------------
// (premiere version ronde, rouge et bougonne : elle rappelait les oiseaux d'un autre jeu) ; bleu, en poire, parfaitement detendu
const PALE = 'M 112 22 C 88 0, 30 0, 18 16 C 28 36, 88 40, 112 22 Z', AILE_O = ruban([[62, 160], [18, 138], [30, 100], [74, 92]], 26, 20);
const PATTE_O = 'M 84 206 L 98 206 L 98 226 L 110 238 L 94 234 L 90 244 L 84 234 L 70 238 L 84 226 Z';
const OISEAU = {
	w: 224, h: 248, pen: 'bleu',
	pieces: [
		{ d: AILE_O, c: 'bleu' }, { d: miroir(AILE_O, 112), c: 'bleu' },
		{ d: PATTE_O, c: 'orange' }, { d: miroir(PATTE_O, 112), c: 'orange' },
		{ d: 'M 112 66 C 150 66, 158 96, 160 126 C 180 152, 180 214, 112 214 C 44 214, 44 152, 64 126 C 66 96, 74 66, 112 66 Z', c: 'bleu' },
		{ d: rond(112, 180, 38, 25), c: 'bleuClair', fin: true, plat: true },
		...oeilLas(90, 108, 20, 'bleu'), ...oeilLas(133, 107, 18, 'bleu'),
		{ d: 'M 94 128 C 104 120, 124 120, 134 127 C 134 142, 122 152, 112 152 C 102 152, 94 142, 94 128 Z', c: 'orange' },
		{ d: 'M 105 20 L 119 20 L 119 48 L 105 48 Z', c: 'acier' },
		{ d: PALE, c: 'jaune' }, { d: miroir(PALE, 112), c: 'jaune' }, { d: rond(112, 22, 9), c: 'rouge' },
		{ d: 'M 62 86 C 62 34, 162 34, 162 86 Z', c: 'rouge' },
		{ d: 'M 148 74 C 182 66, 210 76, 214 92 C 192 96, 160 94, 134 88 Z', c: 'rouge' },
	],
	lignes: [{ d: 'M 96 134 C 106 140, 120 140, 133 131', fin: true }, { d: 'M 112 46 C 110 58, 110 72, 112 84', fin: true }, { d: 'M 76 70 C 80 58, 88 52, 98 50', clair: true, fin: true }, { d: 'M 98 174 l 6 7 l 6 -7 M 116 184 l 6 7 l 6 -7', fin: true }],
};

// --- soucoupe volante : elle est venue de tres loin, pour un beignet ----------------------------------------------------
const SOUCOUPE = {
	w: 252, h: 244, pen: 'rouge',
	pieces: [
		{ d: 'M 92 156 L 160 156 L 206 238 L 46 238 Z', c: 'creme' },
		{ d: anneau(126, 206, 26, 10), c: 'rose' },
		{ d: 'M 54 112 C 54 -22, 198 -22, 198 112 Z', c: 'bleuClair' },
		{ d: ruban([[104, 44], [94, 34], [84, 34]], 10, 9), c: 'vert', fin: true }, { d: ruban([[148, 44], [158, 34], [168, 36]], 10, 9), c: 'vert', fin: true },
		{ d: 'M 126 34 C 162 34, 172 62, 166 92 C 162 112, 90 112, 86 92 C 80 62, 90 34, 126 34 Z', c: 'vert' },
		{ d: 'M 8 126 C 16 104, 70 102, 126 102 C 182 102, 236 104, 244 126 C 246 152, 186 164, 126 164 C 66 164, 6 152, 8 126 Z', c: 'rouge' },
		{ d: rond(44, 132, 9), c: 'jaune', fin: true }, { d: rond(98, 142, 10), c: 'blanc', fin: true }, { d: rond(154, 142, 10), c: 'jaune', fin: true }, { d: rond(208, 132, 9), c: 'blanc', fin: true },
	],
	lignes: [{ d: 'M 112 88 C 118 95, 134 95, 140 88', sous: 5 }, { d: 'M 112 190 l 6 -3 M 134 188 l 6 5 M 142 212 l -4 6 M 113 221 l -5 -5', fin: true }, { d: 'M 72 90 C 70 66, 78 44, 92 30', clair: true, fin: true, sous: 2 }, { d: 'M 34 118 C 62 110, 90 108, 120 108', clair: true, fin: true },
		{ d: 'M 68 224 L 80 202 M 184 224 L 172 202', fin: true }],
	yeux: [[126, 64, 18]], pupilles: [[129, 72, 8]],
};

const DESSINS = [
	{ nom: 'cerfvolant', def: CERFVOLANT, px: 512, studs: 8, taille: 'moyen', couleur: 'jaune' },
	{ nom: 'montgolfiere', def: MONTGOLFIERE, px: 512, studs: 8, taille: 'moyen', couleur: 'rouge' },
	{ nom: 'avionpapier', def: AVION, px: 384, studs: 6, taille: 'petit', couleur: 'bleu' },
	{ nom: 'oiseau', def: OISEAU, px: 384, studs: 6, taille: 'petit', couleur: 'bleu' },
	{ nom: 'soucoupe', def: SOUCOUPE, px: 384, studs: 6, taille: 'petit', couleur: 'rouge' },
];

// --- le dragon-cerf-volant : un long corps de toile tendu sur des baguettes, et le vertige. En 10 zones a peindre -----------
// (premiere version : des losanges enfiles, qui se lisaient comme des perles, et une criniere jaune, comme un soleil)
export const ZONES_DRAGONVOLANT = [
	{ nom: 'tete', couleur: 'rouge' }, { nom: 'criniere', couleur: 'bleu' }, { nom: 'poitrine et bras', couleur: 'jaune' }, { nom: 'toile 1', couleur: 'rouge' },
	{ nom: 'toile 2', couleur: 'bleu' }, { nom: 'toile 3', couleur: 'jaune' }, { nom: 'toile 4', couleur: 'rouge' }, { nom: 'queue', couleur: 'bleu' },
	{ nom: 'aile', couleur: 'jaune' }, { nom: 'nuage', couleur: 'bleu' },
];
// Cette methode permet de decouper un long corps en troncons : l'axe souple passe par des points, sa largeur va de w0 a w1.
function corps(pts, w0, w1) {
	const P = (i) => pts[Math.max(0, Math.min(pts.length - 1, i))], S = [], n = 10;
	for (let s = 0; s < pts.length - 1; s++) for (let j = 0; j < n; j++) {
		const t = j / n, t2 = t * t, t3 = t2 * t, [a, b, c, d] = [P(s - 1), P(s), P(s + 1), P(s + 2)];
		S.push([0, 1].map((k) => 0.5 * (2 * b[k] + (-a[k] + c[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t2 + (-a[k] + 3 * b[k] - 3 * c[k] + d[k]) * t3)));
	}
	S.push(pts[pts.length - 1]);
	const N = S.length - 1;
	// en(u, c) : le point a la part u du corps, ecarte de c demi-largeurs (vers le haut si c > 0) ; angle de l'axe en degres
	const en = (u, c = 0) => {
		const i = Math.round(u * N), a = S[Math.max(0, i - 1)], b = S[Math.min(N, i + 1)], l = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1, w = (w0 + (w1 - w0) * u) / 2;
		return { x: S[i][0] + ((b[1] - a[1]) / l) * w * c, y: S[i][1] - ((b[0] - a[0]) / l) * w * c, rot: (Math.atan2(b[1] - a[1], b[0] - a[0]) * 180) / Math.PI };
	};
	const troncon = (u0, u1) => { const i0 = Math.round(u0 * N), i1 = Math.round(u1 * N), us = Array.from({ length: i1 - i0 + 1 }, (_, i) => (i0 + i) / N); return 'M ' + [...us.map((u) => en(u, 1)), ...us.reverse().map((u) => en(u, -1))].map((p) => `${f(p.x)} ${f(p.y)}`).join(' L ') + ' Z'; };
	return { en, troncon };
}

// Cette methode permet de construire le dragon-cerf-volant : une patte sur un oeil, l'autre cramponnee au nuage, il regarde
// quand meme en bas. De l'arriere vers l'avant.
function dragonvolant() {
	const { def, P, L, oeil: yeux, reflet } = chantier(ZONES_DRAGONVOLANT);
	const B = corps([[222, 408], [318, 352], [388, 262], [468, 196], [560, 202], [632, 282], [704, 356], [784, 336], [838, 254], [896, 200]], 152, 84);
	// la queue : un ruban et ses deux noeuds
	const queue = P(8, ruban([[884, 208], [952, 170], [976, 246], [918, 318], [972, 400], [940, 480]], 38, 22));
	const NOEUD = 'M 0 0 C -16 -28, -42 -30, -44 -14 L -44 16 C -42 30, -16 26, 0 0 C 16 -28, 42 -30, 44 -14 L 44 16 C 42 30, 16 26, 0 0 Z';
	for (const [x, y, rot] of [[928, 312, -24], [960, 410, 20]]) { P(8, placer(NOEUD, { rot, dx: x, dy: y }), { c: 'bleuClair' }); P(8, rond(x, y, 11)); }
	L(8, 'M 958 194 l 14 -8 M 968 250 l 17 3', { sous: queue, fin: true });
	// l'aile, bien trop petite, tendue sur ses baguettes
	const aile = P(9, 'M 446 190 L 396 84 C 426 78, 442 54, 444 16 C 478 38, 520 38, 556 10 C 554 56, 572 90, 600 108 C 574 122, 560 146, 552 186 Z');
	L(9, 'M 470 150 L 450 44 M 502 146 L 548 34', { sous: aile, fin: true });
	// les quatre toiles, de la queue vers la tete ; sur le dos, des fanions ; a chaque couture, une baguette qui depasse
	const T = [[7, 0.76, 1], [6, 0.53, 0.78], [5, 0.29, 0.55], [4, 0, 0.31]];
	const FANION = 'M -20 10 L 2 -38 L 20 10 Z';
	for (const [z, u0, u1] of T) {
		for (const k of { 4: [0.2, 0.27], 5: [0.36, 0.43, 0.5], 6: [0.6, 0.67], 7: [0.83, 0.9] }[z]) { const p = B.en(k, 1); P(z, placer(FANION, { rot: p.rot, dx: p.x, dy: p.y }), { c: 'creme' }); }
		const t = P(z, B.troncon(u0, u1));
		// un losange cousu au milieu de la toile : la croix du cerf-volant
		const m = B.en(z === 4 ? 0.2 : (u0 + u1) / 2), g = z === 7 ? 0.8 : 1;
		P(z, placer('M 0 -38 L 34 0 L 0 38 L -34 0 Z', { rot: m.rot, dx: m.x, dy: m.y, k: g }), { c: { 4: 'jaune', 5: 'bleuClair', 6: 'rouge', 7: 'creme' }[z], fin: true });
		L(z, placer('M 0 -32 L 0 32 M -28 0 L 28 0', { rot: m.rot, dx: m.x, dy: m.y, k: g }), { sous: t + 1, fin: true });
	}
	for (const [z, u] of [[6, 0.77], [5, 0.54], [4, 0.3]]) {
		const p = B.en(u), h = ((152 + (84 - 152) * u) / 2) + 24;
		P(z, placer(`M -7 ${f(-h)} L 7 ${f(-h)} L 7 ${f(h)} L -7 ${f(h)} Z`, { rot: p.rot, dx: p.x, dy: p.y }), { c: 'brun' });
	}
	// le nuage, juste en dessous, que le spectacle amuse beaucoup
	const nuage = P(10, bosses([[404, 458], [426, 420, 0.45], [472, 398], [530, 386], [588, 398, 0.45], [628, 424], [644, 462], [606, 484, 0.26], [556, 488, 0.26], [500, 488, 0.26], [444, 484, 0.26]], 0.5), { c: 'bleuClair' });
	L(10, 'M 532 434 C 538 424, 550 424, 556 434 M 590 436 C 596 426, 606 426, 612 436', { sous: nuage });
	P(10, 'M 544 452 C 560 458, 588 458, 604 452 C 600 480, 548 480, 544 452 Z', { c: 'encre', plat: true, fin: true });
	// la poitrine et son ventre a bandes
	const poitrine = P(3, 'M 196 286 C 254 286, 286 332, 282 396 C 280 462, 248 500, 194 500 C 140 500, 108 462, 106 396 C 104 332, 138 286, 196 286 Z');
	P(3, 'M 194 330 C 228 330, 242 364, 240 406 C 238 450, 222 476, 194 476 C 166 476, 150 450, 148 406 C 146 364, 160 330, 194 330 Z', { c: 'creme', fin: true });
	L(3, 'M 158 380 C 178 388, 210 388, 232 380 M 154 412 C 176 420, 212 420, 236 412 M 160 444 C 180 452, 208 452, 230 444', { sous: poitrine + 1, fin: true });
	// la criniere, en meches, puis les cornes et la tete
	P(2, 'M 112 276 L 72 316 L 76 270 L 24 278 L 54 230 L 12 208 L 56 180 L 22 140 L 74 132 L 60 84 L 112 96 L 196 60 L 280 96 L 332 84 L 318 132 L 366 140 L 334 180 L 368 210 L 332 230 L 350 276 L 310 270 L 312 312 L 276 280 L 240 318 L 196 348 L 152 318 Z');
	for (const m of [0, 1]) { const c = 'M 148 104 C 118 96, 96 74, 100 44 L 118 56 C 116 34, 124 18, 138 8 C 138 34, 156 64, 184 90 Z'; P(1, m ? miroir(c, 196) : c, { c: 'creme' }); }
	const tete = P(1, 'M 196 78 C 254 78, 288 104, 288 146 C 290 180, 302 196, 306 224 C 310 268, 268 292, 196 292 C 124 292, 82 268, 86 224 C 90 196, 102 180, 104 146 C 104 104, 138 78, 196 78 Z');
	// les joues vertes : il a deja mal au coeur ; le museau, large, et ses deux naseaux
	P(1, rond(276, 214, 17, 13), { c: 'vert', fin: true, plat: true });
	P(1, rond(178, 206, 9, 7), { c: 'encre', fin: true, plat: true }); P(1, rond(216, 206, 9, 7), { c: 'encre', fin: true, plat: true });
	L(1, 'M 152 196 C 160 186, 172 184, 184 190 M 210 190 C 222 184, 234 186, 242 196', { sous: tete, fin: true });
	P(1, 'M 126 236 C 150 224, 172 242, 196 232 C 220 242, 242 224, 266 236 C 272 266, 242 276, 196 276 C 150 276, 120 266, 126 236 Z', { c: 'blanc', fin: true });
	L(1, 'M 124 254 L 146 248 L 170 256 L 196 249 L 222 256 L 246 248 L 268 254 M 152 234 L 152 270 M 180 238 L 180 275 M 210 238 L 210 275 M 240 234 L 240 270', { fin: true });
	yeux(1, 236, 142, 33, 242, 160, 9.5);
	L(1, 'M 206 100 C 224 88, 250 90, 266 102', { sous: tete });
	// une patte plaquee sur un oeil, l'autre cramponnee au nuage
	const MAIN = 'M -20 34 C -40 20, -58 6, -54 -14 C -46 -26, -34 -14, -26 -8 C -34 -34, -32 -56, -16 -58 C -4 -58, -4 -40, -2 -30 C 2 -42, 6 -60, 20 -56 C 34 -50, 28 -26, 24 -8 C 34 -20, 48 -26, 54 -14 C 58 4, 40 22, 20 34 Z';
	P(3, ruban([[138, 396], [60, 378], [60, 268], [126, 176]], 50, 42)); P(3, placer(MAIN, { rot: 26, dx: 146, dy: 146 }));
	P(3, ruban([[250, 372], [330, 366], [396, 390], [428, 424]], 50, 42)); P(3, placer(MAIN, { rot: 128, dx: 450, dy: 440 }));
	reflet(7, 850, 214, 5, 14, 40);
	return def;
}

// Cette methode permet de lister les images de ce module : les cinq dessins de page, au trait et en couleur, puis le grand dessin et ses zones.
export function images() {
	const out = [];
	for (const D of DESSINS) for (const version of ['trait', 'rempli']) {
		out.push({ groupe: 'page', nom: `${D.nom}_${version}`, W: D.px, H: D.px, svg: dessin(D.def, version, D.px, D.px, { marge: D.px * 0.07 }), studs: [D.studs, D.studs], famille: D.nom, version, taille: D.taille, couleur: D.couleur, meta: { lieu: 'ciel' } });
	}
	return [...out, ...imagesGrands([{ nom: 'dragonvolant', zones: ZONES_DRAGONVOLANT, def: dragonvolant }])];
}
