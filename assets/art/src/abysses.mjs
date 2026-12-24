// The Deep End, le fond de la mer videe : bleu, rose, rouille. Son repere geant est Moby Sick, une baleine enrhumee vue de
// face, gueule ouverte ; sa langue continue dans le jeu en page a peindre. Avec elle : la devanture du Wreck Shop, la dent, l'algue,
// le corail, le bouchon, l'ancre geante, et le leviathan, grand dessin du recif. La vanne qui ouvre la zone est dans lieux.mjs.
import { rond, eclat, ruban, placer, smooth, f, TEINTE, ENCRE } from './style.mjs';
import { rect, poly, tourne, bouge, couleur, troue, anneau } from './monde_kit.mjs';
import { chantier, imagesGrands } from './grands2.mjs';

// --- Moby Sick : le corps ne change jamais, seuls les yeux, les joues et les narines changent d'un visage a l'autre --------------
const GUEULE = 'M 98 536 C 76 452, 146 390, 284 374 C 420 356, 568 356, 704 374 C 842 390, 912 452, 890 536 Z';
const YEUX = [{ x: 366, y: 234, r: 66 }, { x: 622, y: 230, r: 60 }];
const NEZ = [494, 306];

// palais rose a plis, puis le noir de la gorge
const PALAIS = `<path d="${GUEULE}" fill="${TEINTE.rose.dark}"/><ellipse cx="494" cy="540" rx="318" ry="112" fill="${ENCRE}"/>` +
	`<g fill="none" stroke="${TEINTE.rose.base}" stroke-width="8"><path d="M 186 440 C 290 396, 698 396, 802 440"/><path d="M 150 488 C 170 462, 200 444, 230 434"/><path d="M 838 488 C 818 462, 788 444, 758 434"/></g>`;
const pois = (pts) => pts.map(([x, y, r]) => `<circle cx="${x}" cy="${y}" r="${r}" fill="#fff"/>`).join('');
const dentDe = (x, y, l, h, rot, c) => ({ d: tourne(`M ${-l / 2} ${-h * 0.4} L ${l / 2} ${-h * 0.4} L ${l / 2} ${h * 0.3} C ${l / 2} ${h * 0.72}, ${-l / 2} ${h * 0.72}, ${-l / 2} ${h * 0.3} Z`, rot, 0, 0, x, y), c, fin: true });

// le mouchoir, noue autour de la queue : dessine a part, puis pose
const auNoeud = (d) => bouge(d, 28, 44, 1.16, 806, 146);
const DERRIERE = [
	{ d: 'M 120 410 C 58 422, 12 474, 6 536 L 150 536 C 158 500, 150 456, 120 410 Z', c: 'bleu' },
	{ d: 'M 868 410 C 930 422, 976 474, 982 536 L 838 536 C 830 500, 838 456, 868 410 Z', c: 'bleu' },
	{ d: 'M 412 140 C 416 104, 408 82, 384 74 C 362 68, 346 80, 346 106 C 304 88, 306 24, 358 10 C 396 0, 428 18, 440 46 C 454 14, 494 -4, 530 14 C 578 36, 570 96, 530 106 C 532 82, 512 68, 492 76 C 470 86, 464 106, 468 140 Z', c: 'bleuClair' },
	{ d: ruban([[742, 290], [824, 196], [862, 90]], 130, 52), c: 'bleu' },
	{ d: 'M 864 126 C 806 124, 730 104, 690 22 C 756 -8, 838 6, 868 56 C 890 8, 942 -14, 986 2 C 984 82, 936 128, 864 126 Z', c: 'bleu' },
	{ d: auNoeud('M 846 142 C 874 138, 900 146, 916 166 C 896 170, 880 168, 866 162 C 878 176, 880 190, 876 204 C 854 192, 842 170, 838 150 Z'), c: 'rouge', fin: true, motif: pois([[920, 199, 6], [899, 229, 6]]) },
	{ d: auNoeud('M 774 118 L 852 142 L 842 172 L 758 146 Z'), c: 'rouge', fin: true, motif: pois([[808, 176, 7], [836, 185, 7], [861, 196, 7]]) },
	{ d: auNoeud(rond(846, 154, 15, 17)), c: 'rouge', fin: true },
];
const CORPS = [
	{ d: 'M 84 536 C 64 416, 82 286, 184 202 C 272 138, 400 118, 500 120 C 616 121, 716 142, 790 212 C 880 296, 918 420, 904 536 Z', c: 'bleu' },
	{ d: rond(226, 198, 15, 12), c: 'creme', fin: true }, { d: rond(254, 176, 11, 9), c: 'creme', fin: true }, { d: rond(198, 228, 10, 9), c: 'creme', fin: true },
	{ d: GUEULE, c: 'encre', plat: true, motif: PALAIS },
	{ d: 'M 154 536 C 168 484, 316 460, 416 470 C 460 474, 480 488, 494 490 C 508 488, 530 474, 574 470 C 674 460, 820 484, 834 536 Z', c: 'rose' },
	dentDe(226, 406, 38, 48, 16, 'os'), dentDe(330, 390, 36, 42, 6, 'os'), dentDe(660, 390, 38, 44, -6, 'os'),
	dentDe(468, 390, 52, 78, 2, 'os'), dentDe(522, 390, 52, 78, -2, 'jaune'),
	{ d: ruban([[98, 536], [92, 470], [144, 406], [284, 372], [494, 358], [704, 372], [844, 406], [896, 470], [890, 536]], 28, 28), c: 'bleu' },
	// l'ancre, en piercing dans la levre
	...[
		'M 742 414 L 758 414 L 758 470 C 776 466, 786 456, 788 440 L 804 456 C 798 484, 776 498, 750 500 C 724 498, 702 484, 696 456 L 712 440 C 714 456, 724 466, 742 470 Z',
		rect(726, 424, 48, 13, 4),
		`${rond(750, 394, 22)} M 750 384 C 744 384, 740 388, 740 394 C 740 400, 744 404, 750 404 C 756 404, 760 400, 760 394 C 760 388, 756 384, 750 384 Z`,
	].map((d) => ({ d: tourne(d, 8, 750, 394, -24, 0), c: 'gris', fin: true })),
];
// `sous` : la ligne passe dessous les pieces posees apres celle-ci (les joues gonflees la recouvrent)
const I_CORPS = DERRIERE.length, I_LANGUE = 5;
const LIGNES = [
	{ d: 'M 494 500 L 494 532', fin: true, sous: I_CORPS + I_LANGUE }, { d: 'M 222 520 l 34 -8 M 732 512 l 34 8 M 330 498 l 26 -4', fin: true, sous: I_CORPS + I_LANGUE },
	{ d: 'M 36 522 C 40 500, 50 482, 64 468', fin: true, sous: 0 }, { d: 'M 952 522 C 948 500, 938 482, 924 468', fin: true, sous: 1 },
	{ d: 'M 108 350 C 116 296, 138 258, 172 232', clair: true, fin: true, sous: I_CORPS }, { d: 'M 728 32 C 764 22, 800 30, 822 48', clair: true, fin: true },
];

// Cette methode permet de tracer un gros oeil d'un seul tenant : blanc, pupille, reflet, et une paupiere baissee de `lid` (0 a 1).
function oeil(e, o) {
	const { x, y } = e, r = e.r * (o.k ?? 1), pr = o.pr, px = x + o.dx, py = y + o.dy;
	const bas = f(y - r + (o.lid ?? 0) * 2 * r);
	const paupiere = o.lid ? `<g transform="rotate(${o.rot ?? 0} ${x} ${y})"><rect x="${x - 2 * r}" y="${y - 3 * r}" width="${4 * r}" height="${f(bas - y + 3 * r)}" fill="${o.teinte ? TEINTE[o.teinte].light : TEINTE.bleu.dark}"/>` +
		`<path d="M ${x - 2 * r} ${bas} L ${x + 2 * r} ${bas}" stroke="${ENCRE}" stroke-width="${o.trait ?? 10}"/></g>` : '';
	return { d: rond(x, y, r), c: 'blanc', plat: true, motif: `<circle cx="${px}" cy="${py}" r="${pr}" fill="${ENCRE}"/><circle cx="${f(px - pr * 0.34)}" cy="${f(py - pr * 0.36)}" r="${f(pr * 0.32)}" fill="#fff"/>${paupiere}` };
}
const FORME_NEZ = 'M 0 -42 C 30 -42, 36 -20, 54 -14 C 90 -4, 88 40, 50 40 C 30 40, 16 30, 0 30 C -16 30, -30 40, -50 40 C -88 40, -90 -4, -54 -14 C -36 -20, -30 -42, 0 -42 Z';
// Cette methode permet de tracer le nez rouge, grossi de k, et ses deux narines penchees, larges de rx sur ry.
const nez = (k, rx, ry, dy = 0) => [
	{ d: placer(FORME_NEZ, { k, dx: NEZ[0], dy: NEZ[1] + dy }), c: 'rouge' },
	...[-1, 1].map((s) => ({ d: placer(rond(0, 0, rx, ry), { rot: s * -24, dx: NEZ[0] + s * 43 * k, dy: NEZ[1] + dy + 14 * k }), c: 'encre', plat: true, fin: true })),
];
const GOUTTE = 'M 0 -26 C 8 -10, 17 0, 17 11 C 17 22, 9 28, 0 28 C -9 28, -17 22, -17 11 C -17 0, -8 -10, 0 -26 Z';
// goutte projetee, pointe tournee vers le fond de la gueule d'ou elle vient (ou droite, si `rot` est donne)
const jetee = (x, y, k, c, rot = (Math.atan2(y - 440, x - 494) * 180) / Math.PI - 90) => ({ d: placer(GOUTTE, { k, rot, dx: x, dy: y }), c, fin: true });
// oeil ferme de force : un gros chevron, pointe vers le nez (s = 1 a gauche, -1 a droite)
const chevron = (x, y, s) => ({ d: poly([x - 54 * s, y - 56], [x + 52 * s, y - 2], [x - 54 * s, y + 52], [x - 64 * s, y + 32], [x + 2 * s, y - 2], [x - 64 * s, y - 36]), c: 'encre', plat: true });

// Cette methode permet de tracer un eclat ovale : n pointes, de l'ovale interieur (k fois plus petit) a l'ovale rx sur ry.
const eclatOvale = (cx, cy, rx, ry, k, n, rot) => poly(...Array.from({ length: n * 2 }, (_, i) => {
	const a = rot + (i / (n * 2)) * Math.PI * 2, m = i % 2 ? k : i % 4 ? 0.9 : 1;
	return [cx + Math.cos(a) * rx * m, cy + Math.sin(a) * ry * m];
}));

const JOUES = [[214, 326, 44], [784, 322, 44]];
const VISAGES = {
	// malade, a moitie endormie, la goutte au nez
	repos: {
		pieces: [
			oeil(YEUX[0], { dx: 8, dy: 22, pr: 27, lid: 0.5, rot: 9 }), oeil(YEUX[1], { dx: -6, dy: 22, pr: 24, lid: 0.54, rot: -11 }),
			{ d: 'M 441 318 C 439 344, 429 356, 431 374 C 433 394, 459 394, 461 374 C 463 356, 455 344, 457 318 Z', c: 'vert', fin: true },
			...nez(1, 13, 9),
		],
		lignes: [{ d: 'M 322 314 C 346 326, 380 326, 402 316 M 594 304 C 614 312, 640 312, 662 300', fin: true }],
		joues: JOUES,
	},
	// ca chatouille : elle louche sur son nez, un sourcil plus haut que l'autre
	louche: {
		pieces: [
			oeil(YEUX[0], { dx: 34, dy: 18, pr: 25 }), oeil(YEUX[1], { dx: -30, dy: 18, pr: 23 }),
			...nez(1, 20, 9, -5),
		],
		lignes: [{ d: 'M 304 162 C 324 144, 356 136, 388 144' }, { d: 'M 590 150 C 616 138, 650 142, 676 162' }, { d: 'M 392 334 l -18 8 M 596 332 l 18 8 M 398 350 l -12 10 M 590 350 l 12 10', fin: true }],
		joues: JOUES,
	},
	// elle retient tout : deux ballons roses, les narines grandes ouvertes
	gonfle: {
		pieces: [
			{ d: rond(112, 366, 104, 100), c: 'rose' }, { d: rond(876, 366, 104, 100), c: 'rose' },
			oeil(YEUX[0], { dx: 0, dy: -14, pr: 13, k: 1.06 }), oeil(YEUX[1], { dx: 0, dy: -14, pr: 12, k: 1.06 }),
			...nez(1.16, 24, 23, -4),
		],
		lignes: [{ d: 'M 292 168 L 352 140' }, { d: 'M 636 138 L 694 166' }, { d: 'M 60 432 C 80 448, 108 452, 132 448 M 928 432 C 908 448, 880 452, 856 448', fin: true }],
		reflets: [[72, 322, 26, 14, -40], [836, 322, 26, 14, -40]],
	},
	// TCHOUM : les yeux fermes de force ; ca sort de la gueule, derriere les dents, et deux gouttes tombent du nez
	tchoum: {
		souffle: [
			{ d: eclatOvale(494, 456, 162, 76, 0.62, 13, 0.12), c: 'bleuClair' },
			{ d: eclatOvale(494, 452, 100, 46, 0.62, 11, 0.4), c: 'blanc', plat: true, fin: true },
		],
		pieces: [
			chevron(YEUX[0].x - 6, YEUX[0].y - 8, 1), chevron(YEUX[1].x + 6, YEUX[1].y - 8, -1),
			...nez(1.06, 24, 19),
			jetee(448, 372, 0.9, 'vert', 0), jetee(540, 374, 0.9, 'bleuClair', 0),
			jetee(276, 456, 1.4, 'bleuClair'), jetee(198, 466, 1.1, 'vert'), jetee(300, 506, 1.1, 'vert'), jetee(146, 398, 1.2, 'bleuClair'), jetee(222, 508, 0.9, 'bleuClair'),
			jetee(664, 508, 1.1, 'vert'), jetee(812, 470, 1.3, 'bleuClair'), jetee(752, 516, 0.8, 'bleuClair'), jetee(850, 402, 1.1, 'vert'),
		],
		lignes: [],
		joues: JOUES.map(([x, y, r]) => [x, y - 30, r]),
	},
};

// Cette methode permet de composer un visage : le corps commun (joues roses posees dans son aplat, souffle glisse entre la
// langue et les dents), puis les seules pieces qui changent.
const baleine = (v) => ({
	w: 988, h: 540, ancreBas: true,
	pieces: [
		...DERRIERE,
		{ ...CORPS[0], motif: (v.joues || []).map(([x, y, r]) => `<ellipse cx="${x}" cy="${y}" rx="${r}" ry="${f(r * 0.62)}" fill="${TEINTE.rose.base}"/>`).join('') },
		...CORPS.slice(1, I_LANGUE + 1), ...(v.souffle || []), ...CORPS.slice(I_LANGUE + 1), ...v.pieces,
	],
	lignes: [...LIGNES, ...v.lignes], reflets: v.reflets,
});

// --- la devanture du Wreck Shop : une coque de bateau retournee, quille en l'air, une arete pour blason ; memes reperes que le Fossil Shop -
const PORTE_EPAVE = [162, 206, 96, 150];
const ENSEIGNE_EPAVE = [116, 34, 188, 44];
const COQUE = 'M 44 356 C 26 300, 14 240, 14 186 C 14 156, 34 140, 66 138 L 236 128 C 316 126, 384 214, 416 356 Z';
const algue = (pts) => ({ d: ruban(pts, 15, 4), c: 'vert', fin: true });
const EPAVE = {
	w: 420, h: 360, ancreBas: true,
	pieces: [
		{ d: rect(130, 70, 11, 64), c: 'brun', fin: true }, { d: rect(279, 70, 11, 76), c: 'brun', fin: true },
		// gouvernail et helice, en l'air puisque tout est a l'envers
		{ d: 'M 18 146 L 4 70 C 14 60, 32 58, 42 64 L 52 144 Z', c: 'brun' },
		{ d: rect(46, 98, 34, 11), c: 'acier', fin: true },
		{ d: rond(82, 80, 11, 22), c: 'jaune', fin: true }, { d: rond(82, 127, 11, 22), c: 'jaune', fin: true }, { d: rond(82, 103, 9), c: 'jaune', fin: true },
		{ d: troue(COQUE, ...PORTE_EPAVE), c: 'bleu', motif: `<path d="M 0 100 L 420 100 L 420 212 C 280 222, 120 222, 0 208 Z" fill="${TEINTE.rouge.base}"/><path d="M 0 208 C 120 222, 280 222, 420 212 L 420 230 C 280 240, 120 240, 0 226 Z" fill="#fff"/>` },
		// la quille : une poutre qui court sur le dos puis redescend le long de l'etrave
		{ d: 'M 44 144 L 44 122 L 238 112 C 330 108, 396 206, 417 340 L 398 340 C 376 222, 316 128, 238 132 Z', c: 'brun' },
		{ d: 'M 36 332 L 162 332 L 162 356 L 42 356 Z', c: 'brun', fin: true }, { d: 'M 258 332 L 410 332 L 416 356 L 258 356 Z', c: 'brun', fin: true },
		// hublot, et quelqu'un derriere
		{ d: rond(94, 280, 34), c: 'jaune' }, { d: rond(94, 280, 23), c: 'bleuClair', fin: true },
		// trou bouche a la va-vite, etoile de mer, algues qui pendent
		{ d: tourne(rect(-32, -9, 64, 18, 2), -16, 0, 0, 318, 186), c: 'creme', fin: true }, { d: tourne(rect(-32, -9, 64, 18, 2), 20, 0, 0, 318, 186), c: 'creme', fin: true },
		{ d: eclat(60, 182, 22, 10, 5, 4, -1.4, 0.1), c: 'orange', fin: true },
		algue([[112, 126], [108, 150], [116, 170], [108, 196]]), algue([[128, 124], [132, 142], [126, 160], [131, 176]]),
		// encadrement : deux bouts de mat et une planche
		{ d: rect(146, 204, 17, 152, 3), c: 'brun' }, { d: rect(257, 204, 17, 152, 3), c: 'brun' },
		{ d: poly([134, 188], [288, 184], [284, 208], [138, 210]), c: 'creme' },
		// enseigne : une planche arrachee
		{ d: poly([104, 32], [326, 26], [318, 42], [334, 52], [320, 66], [330, 84], [106, 86], [112, 70], [100, 58], [110, 46]), c: 'creme' },
	],
	lignes: [
		{ d: 'M 160 168 C 210 168, 250 166, 280 164 M 150 146 L 236 142', fin: true },
		{ d: 'M 114 40 l 1 0 M 314 36 l 1 0 M 118 78 l 1 0 M 316 76 l 1 0 M 146 199 l 1 0 M 276 196 l 1 0' },
		// une arete de poisson, en guise de blason : aucun mot n'est dessine
		{ d: 'M 306 284 C 304 270, 292 266, 282 274 L 290 283 L 281 291 C 290 301, 304 298, 306 284 M 306 284 L 362 284 M 317 274 L 321 284 L 317 294 M 329 271 L 333 284 L 329 297 M 341 274 L 345 284 L 341 294 M 372 272 L 361 284 L 372 296 M 293 274 L 299 280 M 299 274 L 293 280', clair: true },
		{ d: 'M 148 124 L 234 119', clair: true, fin: true },
	],
	yeux: [{ x: 94, y: 284, r: 12 }], pupilles: [{ x: 98, y: 286, r: 5 }],
};

// --- la dent basse : une molaire ebrechee, plantee dans sa gencive, au bord de la langue ------------------------------------------
const DENT = {
	w: 200, h: 200, ancreBas: true,
	pieces: [
		{ d: 'M 32 192 C 20 130, 20 66, 42 42 C 60 22, 88 40, 102 42 L 114 70 L 130 48 L 142 66 C 168 64, 184 118, 170 192 Z', c: 'os' },
		{ d: 'M 6 198 C 4 166, 34 150, 58 168 C 78 150, 118 150, 138 168 C 162 150, 196 164, 194 198 Z', c: 'rose' },
	],
	lignes: [{ d: 'M 114 74 L 106 96 L 120 112 L 112 130', fin: true }, { d: 'M 46 126 C 42 100, 44 76, 54 62', clair: true, fin: true }],
};

// --- l'algue a meches : une tignasse de varech, une barrette, et deux yeux qui regardent entre les meches ------------------------
// Cette methode permet de tracer une meche ondulee : etroite au pied, large au tiers, pointue au bout.
function meche(pts, large, n = 26) {
	const G = [], D = [], P = (i) => pts[Math.max(0, Math.min(pts.length - 1, i))];
	const en = (u) => {
		const s = Math.min(pts.length - 2, Math.floor(u)), t = u - s, [p0, p1, p2, p3] = [P(s - 1), P(s), P(s + 1), P(s + 2)];
		return [0, 1].map((a) => 0.5 * (2 * p1[a] + (p2[a] - p0[a]) * t + (2 * p0[a] - 5 * p1[a] + 4 * p2[a] - p3[a]) * t * t + (3 * p1[a] - p0[a] - 3 * p2[a] + p3[a]) * t * t * t));
	};
	for (let i = 0; i < n; i++) {
		const t = i / n, u = t * (pts.length - 1), a = en(Math.max(0, u - 0.05)), b = en(Math.min(pts.length - 1, u + 0.05)), c = en(u);
		const l = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1, w = (large / 2) * Math.sin(Math.PI * (0.24 + 0.76 * t));
		G.push([c[0] - ((b[1] - a[1]) / l) * w, c[1] + ((b[0] - a[0]) / l) * w]);
		D.push([c[0] + ((b[1] - a[1]) / l) * w, c[1] - ((b[0] - a[0]) / l) * w]);
	}
	return poly(...G, pts[pts.length - 1], ...D.reverse());
}
const ALGUE = {
	w: 320, h: 330, ancreBas: true,
	pieces: [
		{ d: meche([[120, 312], [66, 250], [104, 176], [52, 108], [76, 34]], 58), c: 'vert' },
		{ d: meche([[202, 312], [258, 250], [218, 178], [272, 108], [246, 36]], 58), c: 'vert' },
		{ d: meche([[104, 308], [40, 282], [52, 226], [10, 176]], 44), c: 'vert' },
		{ d: meche([[218, 308], [286, 280], [272, 226], [312, 182]], 44), c: 'vert' },
		{ d: meche([[162, 312], [134, 236], [182, 156], [138, 84], [170, 6]], 66), c: 'vert' },
		{ d: 'M 112 258 C 112 224, 210 224, 210 258 C 210 288, 112 288, 112 258 Z', c: 'encre', plat: true },
		{ d: meche([[134, 314], [96, 266], [124, 216], [100, 176]], 40), c: 'vert' },
		{ d: meche([[188, 314], [228, 266], [198, 216], [222, 172]], 40), c: 'vert' },
		{ d: tourne(rect(-46, -11, 92, 22, 9), -24, 0, 0, 170, 172), c: 'rose', fin: true },
		{ d: 'M 60 328 C 66 292, 118 298, 160 290 C 206 296, 258 292, 264 328 Z', c: 'creme' },
	],
	lignes: [
		{ d: 'M 170 142 C 170 130, 166 118, 158 106 M 84 220 C 90 200, 90 180, 80 156 M 238 220 C 232 200, 234 180, 246 156', fin: true },
		{ d: 'M 146 92 C 144 76, 150 60, 156 48', clair: true, fin: true }, { d: 'M 110 318 l 1 0 M 150 314 l 1 0 M 206 318 l 1 0' },
	],
	yeux: [{ x: 146, y: 256, r: 13 }, { x: 180, y: 254, r: 12 }], pupilles: [{ x: 150, y: 258, r: 5.5 }, { x: 183, y: 256, r: 5 }],
};

// --- le corail : une main en branches qui fait le signe rock (index et petit doigt leves, pouce replie dessus) ------------------
const CORAIL = {
	w: 320, h: 336, ancreBas: true,
	pieces: [
		{
			d: smooth([[106, 330], [122, 286], [104, 264], [66, 262], [34, 240], [38, 214], [62, 214], [86, 226], [86, 190], [78, 146], [44, 126], [28, 100], [46, 88], [76, 100], [76, 60], [80, 24], [98, 10], [116, 24], [120, 78], [128, 118],
				[140, 102], [158, 98], [174, 112], [190, 100], [208, 100], [220, 112], [226, 80], [232, 40], [240, 18], [258, 8], [274, 24], [270, 66], [292, 52], [310, 62], [304, 84], [272, 108], [262, 160], [250, 214], [280, 204], [304, 190], [316, 210], [298, 238], [256, 254], [222, 284], [236, 330]]),
			c: 'orange',
		},
		{ d: rond(98, 170, 7), c: 'creme', fin: true }, { d: rond(236, 150, 7), c: 'creme', fin: true }, { d: rond(146, 254, 8), c: 'creme', fin: true }, { d: rond(204, 244, 6), c: 'creme', fin: true }, { d: rond(174, 284, 6), c: 'creme', fin: true },
		{ d: 'M 58 332 C 60 300, 106 296, 132 310 C 160 296, 206 298, 222 310 C 250 298, 280 310, 282 332 Z', c: 'gris' },
	],
	lignes: [
		{ d: 'M 176 118 L 176 160', fin: true }, { d: 'M 92 206 C 122 200, 152 182, 188 172 C 212 168, 216 202, 194 208 C 168 214, 140 224, 116 236' },
		{ d: 'M 98 56 l 1 0 M 100 92 l 1 0 M 252 50 l 1 0 M 248 88 l 1 0 M 152 132 l 1 0 M 200 130 l 1 0 M 60 238 l 1 0 M 288 218 l 1 0' },
		{ d: 'M 88 42 C 88 32, 92 26, 98 24', clair: true, fin: true }, { d: 'M 140 200 C 156 194, 170 188, 184 186', clair: true, fin: true },
	],
};

// --- le bouchon : la bonde de la mer, sa chaine cassee, et l'air de celui qui n'a rien fait --------------------------------------
const perles = [[196, 40], [220, 26], [246, 24], [270, 34], [288, 54], [300, 78], [308, 104], [312, 132], [314, 160], [314, 188], [312, 216], [310, 244], [306, 272], [294, 294]];
const BOUCHON = {
	w: 334, h: 308, ancreBas: true,
	pieces: [
		{ d: anneau(158, 50, 38, 21), c: 'jaune' },
		...perles.map(([x, y]) => ({ d: rond(x, y, 13), c: 'jaune', fin: true })),
		{ d: 'M 140 78 L 176 78 L 182 124 L 134 124 Z', c: 'jaune' },
		{ d: 'M 62 160 C 66 92, 250 92, 254 160 Z', c: 'rouge' },
		{ d: 'M 40 196 L 62 292 C 108 308, 208 308, 254 292 L 276 196 Z', c: 'rouge' },
		{ d: rect(12, 150, 292, 56, 26), c: 'rouge' },
		{ d: 'M 234 220 C 244 236, 250 244, 250 256 C 250 268, 242 274, 234 274 C 226 274, 218 268, 218 256 C 218 244, 224 236, 234 220 Z', c: 'bleuClair', fin: true },
	],
	lignes: [
		{ d: 'M 96 222 C 104 217, 112 216, 120 218 M 174 216 C 182 213, 192 215, 198 220' },
		{ d: 'M 128 290 C 134 282, 142 296, 150 288 C 156 282, 162 294, 172 284' },
		{ d: 'M 34 168 C 60 164, 100 162, 140 162', clair: true, fin: true },
	],
	yeux: [{ x: 122, y: 252, r: 20 }, { x: 172, y: 250, r: 17 }], pupilles: [{ x: 113, y: 245, r: 8 }, { x: 164, y: 243, r: 7 }],
	joues: [[92, 278, 12], [200, 276, 12]],
};

// --- l'ancre geante : plantee de travers, un oeil au milieu, qui en a vu d'autres -----------------------------------------------
const pencher = (d) => tourne(d, 14, 176, 330);
const OEIL_ANCRE = [176, 286];
const ROUILLE = [[214, 176, 20, 13], [196, 214, 10, 9], [70, 268, 18, 26], [96, 306, 14, 12], [300, 268, 26, 12], [334, 214, 12, 18]].map(([x, y, rx, ry]) => `<ellipse cx="${x}" cy="${y}" rx="${rx}" ry="${ry}" fill="${TEINTE.orange.base}"/>`).join('');
const ANCRE = {
	w: 370, h: 384, ancreBas: true,
	pieces: [
		...[anneau(176, 52, 40, 21), 'M 154 88 L 198 88 L 198 282 C 246 274, 278 244, 288 206 L 264 214 L 306 144 L 342 220 L 316 214 C 304 294, 252 344, 176 350 C 100 344, 48 294, 36 214 L 10 220 L 46 144 L 88 214 L 64 206 C 74 244, 106 274, 154 282 Z'].map((d) => ({ d: pencher(d), c: 'acier', motif: ROUILLE })),
		{ d: meche([[158, 104], [136, 150], [160, 192], [138, 240]], 26), c: 'vert', fin: true }, { d: meche([[182, 108], [172, 140], [186, 166], [176, 196]], 20), c: 'vert', fin: true },
		{ d: pencher(rect(82, 104, 188, 36, 10)), c: 'brun' },
		{ d: pencher(rond(176, 290, 46)), c: 'acier' },
		{ d: 'M 26 380 C 34 334, 100 318, 160 336 C 214 322, 312 330, 330 380 Z', c: 'creme' },
	],
	lignes: [
		{ d: pencher('M 110 122 L 128 122 M 214 122 L 244 122'), fin: true }, { d: pencher('M 166 100 C 166 130, 166 150, 166 160'), clair: true, fin: true, sous: 1 },
		{ d: 'M 84 362 l 1 0 M 138 354 l 1 0 M 206 362 l 1 0 M 268 356 l 1 0' },
	],
};
{
	// l'oeil est une piece a part entiere, sa paupiere tombe : elle s'ennuie
	const [x, y] = pencher(`M ${OEIL_ANCRE[0]} ${OEIL_ANCRE[1]}`).match(/-?[\d.]+/g).map(Number);
	ANCRE.pieces.splice(6, 0, oeil({ x, y, r: 31 }, { dx: 6, dy: 9, pr: 13, lid: 0.46, rot: 8, teinte: 'acier', trait: 8 }));
}

// --- le leviathan : un serpent de mer qui a peur de l'eau. Masque, tuba, bouee canard, brassards. En 10 zones a peindre -----------
export const ZONES_LEVIATHAN = [
	{ nom: 'tete', couleur: 'rouge' }, { nom: 'crete', couleur: 'jaune' }, { nom: 'masque et tuba', couleur: 'bleu' }, { nom: 'cou', couleur: 'bleu' },
	{ nom: 'bouee canard', couleur: 'jaune' }, { nom: 'boucle 1', couleur: 'rouge' }, { nom: 'boucle 2', couleur: 'jaune' }, { nom: 'brassards', couleur: 'rouge' },
	{ nom: 'queue', couleur: 'rouge' }, { nom: 'eclaboussures', couleur: 'bleu' },
];
// Cette methode permet de tracer une boucle du serpent hors de l'eau : une arche de x1 a x2, large de ep, ouverte dessous.
function arche(x1, x2, haut, ep, bas) {
	const m = (x1 + x2) / 2, a = x1 + ep, b = x2 - ep, h = haut + ep, k = (x2 - x1) * 0.28, j = (b - a) * 0.28;
	return `M ${x1} ${bas} L ${x1} ${haut + k * 1.9} C ${x1} ${f(haut + k * 0.6)}, ${f(m - k)} ${haut}, ${m} ${haut} C ${f(m + k)} ${haut}, ${x2} ${f(haut + k * 0.6)}, ${x2} ${haut + k * 1.9} L ${x2} ${bas} L ${b} ${bas} ` +
		`L ${b} ${f(h + j * 1.9)} C ${b} ${f(h + j * 0.6)}, ${f(m + j)} ${h}, ${m} ${h} C ${f(m - j)} ${h}, ${a} ${f(h + j * 0.6)}, ${a} ${f(h + j * 1.9)} L ${a} ${bas} Z`;
}
// Cette methode permet de construire le leviathan : il nage vers la gauche, les bras en l'air. De l'arriere vers l'avant.
function leviathan() {
	const { def, P, L, oeil: yeux, reflet } = chantier(ZONES_LEVIATHAN);
	// la queue, dressee, et sa nageoire en coeur
	const queue = P(9, ruban([[912, 486], [904, 400], [934, 320], [908, 236]], 74, 34));
	P(9, 'M 906 246 C 856 236, 822 190, 838 134 C 868 134, 894 150, 906 178 C 920 146, 950 132, 984 136 C 992 192, 958 240, 906 246 Z');
	L(9, 'M 892 392 l 20 5 M 906 348 l 20 8 M 912 300 l 18 5', { sous: queue, fin: true });
	// la seconde boucle, puis la premiere, qui passe devant
	const ecailles = (pts) => pts.map(([x, y]) => `M ${x - 11} ${y - 5} C ${x - 9} ${y + 9}, ${x + 9} ${y + 9}, ${x + 11} ${y - 5}`).join(' ');
	const b2 = P(7, arche(700, 892, 272, 72, 490));
	L(7, ecailles([[768, 316], [804, 304], [838, 328], [736, 376], [856, 372]]), { sous: b2, fin: true });
	for (const [x, y, rot] of [[530, 236, -34], [596, 214, 0], [672, 242, 40]]) P(6, placer('M -32 26 L 0 -42 L 32 26 Z', { rot, dx: x, dy: y }), { c: 'creme' });
	const b1 = P(6, arche(476, 716, 216, 86, 490));
	L(6, 'M 500 344 C 508 296, 536 256, 576 242', { sous: b1, clair: true, fin: true });
	L(6, ecailles([[600, 268], [572, 288], [520, 372], [674, 372], [690, 410]]), { sous: b1, fin: true });
	P(6, placer('M -26 -10 L 26 -10 L 26 10 L -26 10 Z', { rot: 44, dx: 648, dy: 298 }), { c: 'creme', fin: true });
	// la crete, en punk, derriere la tete et le cou
	P(2, 'M 178 92 L 166 18 L 214 54 L 238 8 L 264 52 L 310 14 L 314 70 L 366 54 L 346 108 L 392 116 L 356 150 L 376 186 L 330 190 L 300 120 Z');
	// l'arriere de la bouee, le cou, les bras en l'air
	P(5, rond(326, 372, 132, 44));
	const main = 'M -15 28 C -30 8, -48 -2, -46 -22 C -38 -32, -26 -20, -17 -13 C -19 -36, -13 -50, 0 -50 C 13 -50, 19 -36, 17 -13 C 26 -20, 38 -32, 46 -22 C 48 -2, 30 8, 15 28 Z';
	for (const [pts, x, y, rot] of [[[[318, 316], [250, 324], [190, 308], [148, 278]], 132, 268, -62], [[[340, 306], [404, 288], [444, 236], [458, 168]], 462, 146, 8]]) {
		P(4, ruban(pts, 44, 34));
		P(4, placer(main, { rot, dx: x, dy: y }));
	}
	const cou = P(4, ruban([[262, 160], [322, 232], [334, 312], [324, 404]], 104, 122));
	L(4, 'M 284 236 C 304 250, 326 250, 346 240 M 288 330 C 310 342, 340 342, 366 330', { sous: cou, fin: true });
	// les brassards, gonfles a bloc
	for (const [x, y, rot] of [[212, 312, 20], [426, 252, -62]]) {
		const b = P(8, placer(rond(0, 0, 34, 44), { rot, dx: x, dy: y }));
		L(8, placer('M -8 -34 C -16 -12, -16 12, -8 34', { rot, dx: x, dy: y }), { sous: b, fin: true });
		L(8, placer('M 12 -22 C 16 -8, 16 4, 14 14', { rot, dx: x, dy: y }), { sous: b, clair: true, fin: true });
	}
	// la tete, le museau vers la gauche
	const tete = P(1, 'M 330 132 C 332 72, 276 40, 214 46 C 166 50, 138 74, 122 104 C 96 114, 62 128, 54 160 C 46 194, 78 216, 122 216 C 176 222, 248 230, 292 206 C 318 190, 328 164, 330 132 Z');
	L(1, 'M 76 150 l 8 8 M 96 142 l 8 8', { sous: tete });
	// les dents qui claquent
	P(1, 'M 116 184 C 140 174, 176 190, 214 180 C 226 180, 230 200, 218 206 C 180 214, 142 200, 120 210 C 106 208, 104 190, 116 184 Z', { c: 'blanc', fin: true });
	L(1, 'M 110 197 L 126 192 L 142 198 L 158 192 L 174 198 L 190 192 L 206 197 L 224 192 M 134 184 l 0 20 M 158 186 l 0 20 M 182 188 l 0 20 M 204 184 l 0 20', { fin: true });
	// le masque de plongee et son tuba, qui passe devant
	P(3, ruban([[276, 104], [326, 122]], 26, 24));
	P(3, 'M 112 108 C 112 70, 150 58, 194 60 C 244 58, 286 68, 286 108 C 288 148, 256 164, 222 160 C 206 158, 204 144, 194 144 C 184 144, 182 160, 164 160 C 130 162, 112 142, 112 108 Z');
	P(3, 'M 128 108 C 128 82, 158 74, 194 76 C 236 74, 270 82, 270 108 C 272 136, 246 148, 226 144 C 212 142, 208 128, 194 128 C 180 128, 178 144, 162 144 C 140 144, 128 130, 128 108 Z', { c: 'bleuClair', fin: true });
	yeux(3, 164, 108, 24, 162, 120, 7); yeux(3, 226, 106, 22, 222, 118, 6.5);
	P(3, ruban([[104, 196], [58, 214], [32, 180], [30, 110], [38, 34]], 26, 26));
	P(3, 'M 18 46 L 24 14 L 60 18 L 56 50 Z', { c: 'jaune' });
	// la bouee canard : l'avant du boudin, puis la tete du canard, ravie
	P(5, 'M 190 372 C 190 352, 214 350, 222 368 C 246 400, 404 402, 430 368 C 438 350, 462 352, 462 372 C 462 478, 190 480, 190 372 Z');
	P(5, 'M 122 352 L 84 350 C 78 364, 96 376, 128 374 Z', { c: 'orange' });
	P(5, rond(162, 356, 44, 42));
	L(5, 'M 88 362 L 122 362', { fin: true });
	yeux(5, 150, 346, 11, 147, 348, 5);
	reflet(5, 300, 420, 40, 6, 4);
	// l'eau, sur tout le bas : des vagues pointues et trois gerbes
	const eau = P(10, 'M 96 504 C 76 470, 86 432, 118 424 C 114 444, 124 452, 138 452 C 146 420, 178 408, 208 414 C 194 430, 202 448, 220 452 C 236 424, 270 418, 298 428 C 284 440, 290 456, 308 458 C 330 428, 366 420, 396 432 C 384 444, 392 456, 408 456 ' +
		'C 416 408, 446 384, 486 384 C 464 408, 470 440, 492 452 C 512 424, 548 416, 578 426 C 566 440, 574 454, 592 454 C 610 424, 646 414, 676 422 C 664 438, 672 452, 688 452 C 694 404, 672 384, 652 376 C 696 366, 734 398, 734 452 ' +
		'C 754 424, 790 418, 816 428 C 804 440, 812 454, 830 454 C 846 428, 876 420, 904 428 C 894 442, 902 452, 916 452 C 922 418, 950 404, 978 410 C 958 432, 992 470, 970 504 Z');
	L(10, 'M 140 480 C 160 470, 184 470, 204 480 M 330 482 C 352 472, 380 472, 402 482 M 540 480 C 562 470, 590 470, 612 480 M 760 482 C 782 472, 808 472, 830 482', { sous: eau, fin: true });
	L(10, 'M 112 456 C 120 466, 130 468, 140 466 M 430 440 C 432 424, 438 412, 448 404', { sous: eau, clair: true, fin: true });
	return def;
}

// Cette methode permet de lister les images de The Deep End, avec les reperes dont le jeu a besoin (gueule, yeux, nez, porte, enseigne).
export function images() {
	const reperes = (px) => ({ gueule: px.boite(114, 356, 760, 180), oeilGauche: px.pt(YEUX[0].x, YEUX[0].y), oeilDroit: px.pt(YEUX[1].x, YEUX[1].y), nez: px.pt(...NEZ), event: px.pt(440, 122) });
	return [
		...Object.entries(VISAGES).flatMap(([nom, v]) => couleur('abysses', { nom: `baleine_${nom}`, famille: 'baleine', def: baleine(v), W: 1024, H: 576, studs: [110, 62], reperes, meta: { pose: nom } })),
		...couleur('abysses', { nom: 'dent', def: DENT, W: 256, H: 256, studs: [4, 4], marge: 10, trait: 8, contour: 10.5 }),
		...couleur('abysses', { nom: 'algue', def: ALGUE, W: 640, H: 660, studs: [14, 14.4] }),
		...couleur('abysses', { nom: 'corail', def: CORAIL, W: 640, H: 660, studs: [14, 14.4] }),
		...couleur('abysses', { nom: 'bouchon', def: BOUCHON, W: 640, H: 640, studs: [12, 12] }),
		...couleur('abysses', { nom: 'ancre_geante', def: ANCRE, W: 640, H: 740, studs: [18, 20.8] }),
		...couleur('abysses', { nom: 'wreckshop_devanture', def: EPAVE, W: 1024, H: 880, studs: [26, 22.3], reperes: (px) => ({ porte: px.boite(...PORTE_EPAVE), texte: px.boite(...ENSEIGNE_EPAVE) }), meta: { note: 'porte percee (transparente) ; enseigne en planche, vierge : le jeu ecrit « WRECK SHOP »' } }),
		...imagesGrands([{ nom: 'leviathan', zones: ZONES_LEVIATHAN, def: leviathan }]),
	];
}
