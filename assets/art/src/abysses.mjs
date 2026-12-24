// The Deep End, le fond de la mer videe : bleu, rose, rouille. Son repere geant est Moby Sick, une baleine enrhumee vue de
// face, gueule ouverte ; sa langue continue dans le jeu en page a peindre. Avec elle : la devanture du Wreck Shop.
import { rond, eclat, ruban, placer, f, TEINTE, ENCRE } from './style.mjs';
import { rect, poly, tourne, bouge, couleur, troue } from './monde_kit.mjs';

// --- Moby Sick : le corps ne change jamais, seuls les yeux, les joues et les narines changent d'un visage a l'autre --------------
const GUEULE = 'M 150 536 C 138 456, 180 392, 290 374 C 420 356, 568 356, 698 374 C 808 392, 850 456, 838 536 Z';
const YEUX = [{ x: 366, y: 234, r: 66 }, { x: 622, y: 230, r: 60 }];
const NEZ = [494, 306];

// palais rose a plis, puis le noir de la gorge
const PALAIS = `<path d="${GUEULE}" fill="${TEINTE.rose.dark}"/><ellipse cx="494" cy="540" rx="286" ry="112" fill="${ENCRE}"/>` +
	`<g fill="none" stroke="${TEINTE.rose.base}" stroke-width="8"><path d="M 214 440 C 300 396, 688 396, 774 440"/><path d="M 190 486 C 210 462, 236 446, 262 436"/><path d="M 798 486 C 778 462, 752 446, 726 436"/></g>`;
const pois = (pts) => pts.map(([x, y, r]) => `<circle cx="${x}" cy="${y}" r="${r}" fill="#fff"/>`).join('');
const dentDe = (x, y, l, h, rot, c) => ({ d: tourne(`M ${-l / 2} ${-h * 0.4} L ${l / 2} ${-h * 0.4} L ${l / 2} ${h * 0.3} C ${l / 2} ${h * 0.72}, ${-l / 2} ${h * 0.72}, ${-l / 2} ${h * 0.3} Z`, rot, 0, 0, x, y), c, fin: true });

// le mouchoir, noue autour de la queue : dessine a part, puis pose
const auNoeud = (d) => bouge(d, 28, 44, 1.16, 806, 146);
const DERRIERE = [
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
	{ d: 'M 196 536 C 208 486, 326 460, 420 470 C 460 474, 480 488, 494 490 C 508 488, 530 474, 570 470 C 664 460, 782 486, 792 536 Z', c: 'rose' },
	dentDe(242, 408, 38, 48, 16, 'os'), dentDe(330, 390, 36, 42, 6, 'os'), dentDe(660, 390, 38, 44, -6, 'os'),
	dentDe(468, 390, 52, 78, 2, 'os'), dentDe(522, 390, 52, 78, -2, 'jaune'),
	{ d: ruban([[132, 478], [172, 412], [286, 374], [494, 358], [702, 374], [816, 412], [856, 478]], 36, 36), c: 'bleu' },
	{ d: 'M 120 424 C 64 432, 14 478, 6 536 L 150 536 C 158 500, 150 456, 120 424 Z', c: 'bleu' },
	{ d: 'M 868 424 C 924 432, 974 478, 982 536 L 838 536 C 830 500, 838 456, 868 424 Z', c: 'bleu' },
	// l'ancre, en piercing dans la levre
	...[
		'M 742 414 L 758 414 L 758 470 C 776 466, 786 456, 788 440 L 804 456 C 798 484, 776 498, 750 500 C 724 498, 702 484, 696 456 L 712 440 C 714 456, 724 466, 742 470 Z',
		rect(726, 424, 48, 13, 4),
		`${rond(750, 394, 22)} M 750 384 C 744 384, 740 388, 740 394 C 740 400, 744 404, 750 404 C 756 404, 760 400, 760 394 C 760 388, 756 384, 750 384 Z`,
	].map((d) => ({ d: tourne(d, 8, 750, 394, -24, 0), c: 'gris', fin: true })),
];
// `sous` : la ligne passe dessous les pieces posees apres celle-ci (les joues gonflees la recouvrent)
const I_CORPS = DERRIERE.length, I_NAGEOIRE = DERRIERE.length + 13;
const LIGNES = [
	{ d: 'M 494 500 L 494 532', fin: true }, { d: 'M 250 520 l 34 -8 M 704 512 l 34 8 M 330 498 l 26 -4', fin: true },
	{ d: 'M 40 522 C 44 500, 54 484, 70 470 M 80 526 C 82 508, 90 494, 102 482 M 948 522 C 944 500, 934 484, 918 470 M 908 526 C 906 508, 898 494, 886 482', fin: true, sous: I_NAGEOIRE },
	{ d: 'M 108 350 C 116 296, 138 258, 172 232', clair: true, fin: true, sous: I_CORPS }, { d: 'M 728 32 C 764 22, 800 30, 822 48', clair: true, fin: true },
];

// Cette methode permet de tracer un gros oeil d'un seul tenant : blanc, pupille, reflet, et une paupiere baissee de `lid` (0 a 1).
function oeil(e, o) {
	const { x, y } = e, r = e.r * (o.k ?? 1), pr = o.pr, px = x + o.dx, py = y + o.dy;
	const bas = f(y - r + (o.lid ?? 0) * 2 * r);
	const paupiere = o.lid ? `<g transform="rotate(${o.rot ?? 0} ${x} ${y})"><rect x="${x - 2 * r}" y="${y - 3 * r}" width="${4 * r}" height="${f(bas - y + 3 * r)}" fill="${TEINTE.bleu.dark}"/>` +
		`<path d="M ${x - 2 * r} ${bas} L ${x + 2 * r} ${bas}" stroke="${ENCRE}" stroke-width="10"/></g>` : '';
	return { d: rond(x, y, r), c: 'blanc', plat: true, motif: `<circle cx="${px}" cy="${py}" r="${pr}" fill="${ENCRE}"/><circle cx="${f(px - pr * 0.34)}" cy="${f(py - pr * 0.36)}" r="${f(pr * 0.32)}" fill="#fff"/>${paupiere}` };
}
const FORME_NEZ = 'M 0 -42 C 30 -42, 36 -20, 54 -14 C 90 -4, 88 40, 50 40 C 30 40, 16 30, 0 30 C -16 30, -30 40, -50 40 C -88 40, -90 -4, -54 -14 C -36 -20, -30 -42, 0 -42 Z';
// Cette methode permet de tracer le nez rouge, grossi de k, et ses deux narines penchees, larges de rx sur ry.
const nez = (k, rx, ry, dy = 0) => [
	{ d: placer(FORME_NEZ, { k, dx: NEZ[0], dy: NEZ[1] + dy }), c: 'rouge' },
	...[-1, 1].map((s) => ({ d: placer(rond(0, 0, rx, ry), { rot: s * -24, dx: NEZ[0] + s * 43 * k, dy: NEZ[1] + dy + 14 * k }), c: 'encre', plat: true, fin: true })),
];
const GOUTTE = 'M 0 -26 C 8 -10, 17 0, 17 11 C 17 22, 9 28, 0 28 C -9 28, -17 22, -17 11 C -17 0, -8 -10, 0 -26 Z';
// goutte projetee, pointe tournee vers le nez d'ou elle vient
const jetee = (x, y, k, c) => ({ d: placer(GOUTTE, { k, rot: (Math.atan2(y - NEZ[1], x - NEZ[0]) * 180) / Math.PI - 90, dx: x, dy: y }), c, fin: true });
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
	// TCHOUM : les yeux fermes de force, tout part par le nez, vers la langue
	tchoum: {
		pieces: [
			chevron(YEUX[0].x - 6, YEUX[0].y - 8, 1), chevron(YEUX[1].x + 6, YEUX[1].y - 8, -1),
			{ d: eclatOvale(494, 396, 214, 100, 0.62, 13, 0.12), c: 'bleuClair' },
			{ d: eclatOvale(494, 390, 132, 62, 0.62, 11, 0.4), c: 'blanc', plat: true, fin: true },
			...nez(1.06, 24, 19),
			jetee(256, 392, 1.5, 'bleuClair'), jetee(196, 446, 1.1, 'vert'), jetee(300, 470, 1.4, 'vert'), jetee(412, 500, 1.1, 'bleuClair'),
			jetee(560, 502, 1.1, 'vert'), jetee(640, 480, 1.3, 'bleuClair'), jetee(806, 396, 1.3, 'bleuClair'), jetee(150, 384, 1.2, 'bleuClair'), jetee(852, 454, 1.1, 'vert'),
		],
		lignes: [],
		joues: JOUES.map(([x, y, r]) => [x, y - 30, r]),
	},
};

// Cette methode permet de composer un visage : le corps commun, puis les seules pieces qui changent.
const baleine = (v) => ({
	w: 988, h: 540, ancreBas: true,
	pieces: [...DERRIERE, ...CORPS, ...v.pieces], lignes: [...LIGNES, ...v.lignes], joues: v.joues, reflets: v.reflets,
});

// --- la devanture du Wreck Shop : une coque de bateau retournee, quille en l'air, son nom a l'envers ; memes reperes que le Fossil Shop -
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
		// « OOPS », le nom du bateau, a l'envers
		{ d: tourne('M 286 270 C 278 270, 278 298, 286 298 C 296 298, 296 270, 286 270 M 310 270 C 302 270, 302 298, 310 298 C 320 298, 320 270, 310 270 M 332 299 L 332 270 C 348 268, 348 286, 333 285 M 370 272 C 356 266, 352 280, 362 284 C 374 288, 368 302, 354 296', 180, 326, 284), clair: true },
		{ d: 'M 148 124 L 234 119', clair: true, fin: true },
	],
	yeux: [{ x: 94, y: 284, r: 12 }], pupilles: [{ x: 98, y: 286, r: 5 }],
};

// Cette methode permet de lister les images de The Deep End, avec les reperes dont le jeu a besoin (gueule, yeux, nez, porte, enseigne).
export function images() {
	const reperes = (px) => ({ gueule: px.boite(150, 356, 688, 180), oeilGauche: px.pt(YEUX[0].x, YEUX[0].y), oeilDroit: px.pt(YEUX[1].x, YEUX[1].y), nez: px.pt(...NEZ), event: px.pt(440, 122) });
	return [
		...Object.entries(VISAGES).flatMap(([nom, v]) => couleur('abysses', { nom: `baleine_${nom}`, famille: 'baleine', def: baleine(v), W: 1024, H: 576, studs: [110, 62], reperes, meta: { pose: nom } })),
		...couleur('abysses', { nom: 'wreckshop_devanture', def: EPAVE, W: 1024, H: 880, studs: [26, 22.3], reperes: (px) => ({ porte: px.boite(...PORTE_EPAVE), texte: px.boite(...ENSEIGNE_EPAVE) }), meta: { note: 'porte percee (transparente) ; enseigne en planche, vierge : le jeu ecrit « WRECK SHOP »' } }),
	];
}
