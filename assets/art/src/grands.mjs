// Les grands dessins du lot 3 : le Roi Rat sur son trone de pneus et le Gorille DJ derriere ses platines, en 10 zones a peindre.
// Meme format que le dragon (1024 x 512, 36 x 18 studs, trait + rempli + zones). Regles propres a ces deux-la :
// aucune zone sous 4 x 4 studs, deux zones qui se touchent n'ont jamais la meme couleur, et les zones sont decoupees
// « exact » (style.mjs) : empilees, elles redonnent le rempli au pixel pres. Controle : node assets/art/controle.mjs
import { dessin, blob, rond, placer, absolu, ruban, eclat, f } from './style.mjs';

const W = 1024, H = 512;
const miroir = (d) => placer(absolu(d), { miroir: true, cx: 512 });

// Cette methode permet de tracer les crans d'un pneu vu de face : n petits traits rayonnants entre deux rayons.
function crans(cx, cy, r1, r2, n, a0 = 0) {
	let d = '';
	for (let i = 0; i < n; i++) {
		const a = a0 + (i / n) * Math.PI * 2;
		d += `${i ? ' ' : ''}M ${f(cx + Math.cos(a) * r1)} ${f(cy + Math.sin(a) * r1)} L ${f(cx + Math.cos(a) * r2)} ${f(cy + Math.sin(a) * r2)}`;
	}
	return d;
}

// Cette methode permet d'ouvrir un grand dessin : elle rend de quoi empiler pieces, traits, yeux et reflets,
// chacun rattache a sa zone, qui lui donne sa couleur de peinture et sa couleur de crayon.
function chantier(zones) {
	const def = { w: W, h: H, pieces: [], lignes: [], reflets: [], yeux: [], pupilles: [] };
	const col = (z) => zones[z - 1].couleur;
	def.pen = col(1);
	return {
		def,
		P: (zone, d, o = {}) => { def.pieces.push({ d, c: o.c || col(zone), pen: col(zone), zone, ...o }); return def.pieces.length - 1; },
		L: (zone, d, o = {}) => { def.lignes.push({ d, pen: col(zone), zone, ...o }); },
		oeil: (zone, x, y, r, px, py, pr) => { def.yeux.push({ x, y, r, zone, pen: col(zone) }); def.pupilles.push({ x: px, y: py, r: pr, zone, pen: col(zone) }); },
		reflet: (zone, x, y, rx, ry, rot) => { def.reflets.push({ x, y, rx, ry, rot, zone }); },
	};
}

// =========================== LE ROI RAT sur son trone de pneus ===========================
export const ZONES_RAT = [
	{ nom: 'couronne', couleur: 'jaune' }, { nom: 'tete', couleur: 'rouge' }, { nom: 'grand pneu du dossier', couleur: 'bleu' }, { nom: 'ventre', couleur: 'bleu' },
	{ nom: 'bras au sceptre', couleur: 'rouge' }, { nom: 'bras a la pizza', couleur: 'rouge' }, { nom: 'cape', couleur: 'jaune' },
	{ nom: 'jambes', couleur: 'rouge' }, { nom: 'siege de pneus', couleur: 'bleu' }, { nom: 'queue', couleur: 'jaune' },
];

// Cette methode permet de construire le Roi Rat : affale face a nous sur un trone de pneus, sceptre-ventouse dans une main,
// part de pizza dans l'autre. Les pieces sont posees de l'arriere vers l'avant.
function roiRat() {
	const { def, P, L, oeil, reflet } = chantier(ZONES_RAT);
	// le dossier : un enorme pneu debout, vu de face
	const dossier = P(3, rond(512, 204, 190));
	P(3, rond(512, 204, 100), { c: 'encre', plat: true });
	L(3, crans(512, 204, 170, 187, 32, 0.05), { sous: dossier, fin: true }); L(3, rond(512, 204, 150), { sous: dossier, fin: true });
	// la queue, qui sort de derriere le siege
	const queue = P(10, ruban([[792, 446], [852, 470], [918, 452], [950, 392], [928, 332], [884, 322], [868, 352]], 46, 15));
	L(10, 'M 936 372 l 26 8 M 930 392 l 28 8', { sous: queue, fin: true }); L(10, 'M 838 452 l -4 26 M 888 452 l 8 24', { sous: queue, fin: true });
	// le siege : un pneu couche, deux petits pneus debout en accoudoirs
	const siege = P(9, 'M 236 360 L 788 360 C 832 360, 832 482, 788 482 L 236 482 C 192 482, 192 360, 236 360 Z');
	let stries = '';
	for (let x = 244; x <= 780; x += 67) stries += `M ${x} 362 l 0 18 M ${x + 30} 462 l 0 18 `;
	L(9, stries.trim(), { sous: siege, fin: true }); L(9, 'M 210 421 L 814 421', { sous: siege, fin: true });
	for (const x of [262, 762]) {
		const acc = P(9, rond(x, 318, 66));
		P(9, rond(x, 318, 28), { c: 'encre', plat: true });
		L(9, crans(x, 318, 50, 63, 14, 0.2), { sous: acc, fin: true });
	}
	// la cape, qui tombe des epaules jusqu'au sol
	const cape = P(7, 'M 408 240 L 616 240 C 654 304, 692 392, 710 476 C 664 494, 622 482, 592 492 L 432 492 C 402 482, 360 494, 314 476 C 332 392, 370 304, 408 240 Z');
	L(7, 'M 352 408 C 360 432, 360 456, 352 478', { sous: cape, fin: true }); L(7, 'M 672 408 C 664 432, 664 456, 672 478', { sous: cape, fin: true });
	L(7, 'M 384 352 l 10 -12 l 10 12 M 624 352 l 10 -12 l 10 12', { sous: cape, fin: true });
	// le ventre, la chaine et sa capsule en medaillon
	const ventre = P(4, blob(512, 340, 126, 104, 61, 0.03, 12));
	L(4, 'M 446 300 C 468 350, 556 350, 578 300', { sous: ventre });
	P(4, rond(512, 342, 21), { c: 'acier', fin: true });
	L(4, 'M 512 331 l 0 22 M 501 342 l 22 0', { fin: true });
	// les jambes : deux cuisses courtes, les pattes en l'air, plante des pieds vers nous
	P(8, blob(446, 416, 60, 46, 62, 0.03, 10)); P(8, blob(578, 416, 60, 46, 63, 0.03, 10));
	// de longs pieds de rat : trois orteils maigres au bout d'une plante etroite
	for (const [x, y, rot] of [[390, 410, -20], [416, 402, 0], [442, 410, 20], [582, 410, -20], [608, 402, 0], [634, 410, 20]]) P(8, placer(rond(x, y, 10, 15), { rot, cx: x, cy: y + 15 }), { fin: true });
	P(8, rond(416, 450, 38, 48)); P(8, rond(608, 450, 38, 48));
	L(8, 'M 404 440 C 398 456, 402 474, 416 482 M 596 440 C 590 456, 594 474, 608 482', { fin: true });
	// le bras au sceptre : une ventouse en guise de sceptre
	P(5, 'M 290 112 L 310 112 L 313 484 L 287 484 Z', { c: 'os' });
	P(5, 'M 258 112 C 254 58, 346 58, 342 112 C 352 114, 358 120, 358 128 L 242 128 C 242 120, 248 114, 258 112 Z');
	P(5, ruban([[432, 268], [372, 320], [316, 310]], 52, 44));
	P(5, rond(304, 306, 30));
	L(5, 'M 286 294 l 26 -4 M 284 308 l 28 -2 M 288 322 l 24 0', { fin: true });
	L(5, 'M 226 78 l -16 -10 M 228 106 l -20 2 M 370 74 l 14 -12', { fin: true }); L(5, 'M 270 96 C 276 80, 290 72, 304 72', { clair: true, fin: true });
	// le bras a la pizza
	P(6, ruban([[592, 268], [652, 320], [712, 300]], 52, 44));
	const part = P(6, 'M 700 300 L 768 184 C 800 198, 818 234, 814 274 Z');
	P(6, 'M 734 290 C 734 306, 740 318, 746 322 C 752 314, 754 300, 752 286 Z', { c: 'creme', fin: true }); P(6, 'M 772 282 C 772 294, 776 302, 782 304 C 788 298, 788 288, 786 278 Z', { c: 'creme', fin: true });
	P(6, 'M 762 180 C 798 194, 820 234, 816 276 L 840 272 C 846 220, 822 176, 780 154 Z', { c: 'brun' });
	P(6, rond(720, 296, 30));
	L(6, `${rond(768, 232, 11)} ${rond(788, 262, 8)} ${rond(750, 268, 8)}`, { sous: part }); L(6, 'M 790 176 l 8 -10 M 812 196 l 12 -6 M 824 226 l 12 -2', { fin: true });
	L(6, 'M 704 286 l 26 -4 M 706 300 l 28 0 M 708 314 l 22 2', { fin: true });
	L(6, 'M 846 150 c 8 -10 -8 -18 0 -28 M 868 176 c 8 -10 -8 -18 0 -28', { fin: true });
	// le col de fourrure de la cape
	const col = P(7, 'M 414 246 C 470 282, 554 282, 610 246 L 622 278 C 566 316, 458 316, 402 278 Z', { c: 'blanc' });
	L(7, 'M 436 280 l 0 9 M 474 294 l 0 9 M 550 294 l 0 9 M 588 280 l 0 9', { sous: col, fin: true });
	// la tete : oreilles, museau, dents de devant, moue de roi blase
	// (le meme museau pointu que le rat punk des dessins de page, tourne vers son sceptre)
	const T = (d) => placer(absolu(d), { k: 1.62, cx: 90, cy: 90, dx: 414, dy: 104 });
	P(2, rond(572, 112, 46)); P(2, rond(572, 114, 25), { c: 'rose', fin: true });
	P(2, rond(626, 152, 44)); P(2, rond(626, 154, 24), { c: 'rose', fin: true });
	P(2, T('M 38 115 L 58 119 L 55 140 L 40 134 Z'), { c: 'blanc', fin: true });
	const tete = P(2, T('M 64 64 C 86 44, 126 46, 146 66 C 162 84, 160 110, 142 122 C 122 134, 88 136, 62 126 C 40 118, 18 108, 8 98 C 22 86, 44 78, 64 64 Z'));
	P(2, T(rond(12, 97, 10)), { c: 'rose' });
	L(2, T('M 74 72 L 114 82')); L(2, T('M 26 109 C 42 123, 64 125, 84 112'));
	L(2, T('M 47 118 L 46 137'), { fin: true });
	L(2, T('M 34 100 L 2 78 M 32 104 L -6 104 M 36 110 L 4 130'), { fin: true });
	L(2, T('M 122 96 l 16 10 M 125 106 l 6 -10 M 132 110 l 6 -10'), { sous: tete, fin: true });
	L(2, rond(668, 168, 9), { fin: true });
	oeil(2, 508, 196, 21, 500, 201, 9.5);
	// la couronne, de travers
	const C = (d) => placer(d, { rot: -9, cx: 512, cy: 80, dx: -14, dy: 2 });
	P(1, C('M 432 126 L 420 24 L 468 64 L 512 10 L 556 64 L 604 24 L 592 126 Z'));
	P(1, C(rond(512, 94, 11)), { c: 'blanc', fin: true }); P(1, C(rond(468, 98, 7)), { c: 'blanc', fin: true }); P(1, C(rond(556, 98, 7)), { c: 'blanc', fin: true });
	L(1, C('M 436 112 L 588 112'), { fin: true }); L(1, C('M 440 70 L 444 100'), { clair: true, fin: true });
	reflet(4, 448, 334, 5, 18, 18); reflet(7, 346, 392, 5, 20, 12); reflet(9, 250, 384, 30, 5, 0); reflet(8, 396, 448, 5, 14, 20); reflet(8, 588, 448, 5, 14, 20);
	return def;
}

// =========================== LE GORILLE DJ derriere ses platines ===========================
export const ZONES_GORILLE = [
	{ nom: 'tete', couleur: 'rouge' }, { nom: 'casque audio', couleur: 'jaune' }, { nom: 'torse', couleur: 'bleu' }, { nom: 'bras leve', couleur: 'rouge' },
	{ nom: 'bras au disque', couleur: 'rouge' }, { nom: 'platine gauche', couleur: 'jaune' }, { nom: 'platine droite', couleur: 'jaune' },
	{ nom: 'table de mixage', couleur: 'rouge' }, { nom: 'enceinte gauche', couleur: 'bleu' }, { nom: 'enceinte droite', couleur: 'bleu' },
];

// Cette methode permet de construire le Gorille DJ : torse derriere la table, un poing en l'air, l'autre main sur le disque,
// casque sur les oreilles, une enceinte de chaque cote. Les pieces sont posees de l'arriere vers l'avant.
function gorilleDJ() {
	const { def, P, L, oeil, reflet } = chantier(ZONES_GORILLE);
	// les deux enceintes
	const CAISSE = 'M 34 150 L 206 150 C 214 150, 218 156, 218 164 L 218 488 C 218 494, 214 498, 206 498 L 34 498 C 26 498, 22 494, 22 488 L 22 164 C 22 156, 26 150, 34 150 Z';
	for (const [zone, m] of [[9, (d) => d], [10, miroir]]) {
		const caisse = P(zone, m(CAISSE));
		P(zone, m(rond(120, 404, 68)), { c: 'acier' }); P(zone, m(rond(120, 404, 43)), { c: 'encre', plat: true }); P(zone, m(rond(120, 404, 15)), { c: 'acier', fin: true });
		P(zone, m(rond(120, 232, 43)), { c: 'acier' }); P(zone, m(rond(120, 232, 20)), { c: 'encre', plat: true });
		L(zone, m('M 40 168 l 2 0 M 198 168 l 2 0 M 40 480 l 2 0 M 198 480 l 2 0'), { sous: caisse });
		L(zone, m('M 44 300 L 196 300'), { sous: caisse, fin: true }); L(zone, m(eclat(58, 318, 13, 6, 5, 81, -1.57, 0)), { sous: caisse, fin: true });
		// le son qui sort : une double croche, quelques traits
		L(zone, m(`M 72 112 L 72 60 L 108 50 L 108 102 ${rond(60, 114, 12, 9)} ${rond(96, 104, 12, 9)}`));
		L(zone, m('M 152 108 l 10 -24 M 180 124 l 24 -18 M 34 88 l -14 -14'), { fin: true });
		reflet(zone, zone === 9 ? 70 : 954, 172, 28, 4, 0);
	}
	// le torse, la chaine et son medaillon
	const torse = P(3, 'M 380 168 C 420 140, 604 140, 644 168 C 676 230, 668 300, 648 350 L 376 350 C 356 300, 348 230, 380 168 Z');
	L(3, 'M 450 220 C 474 276, 550 276, 574 220', { sous: torse });
	P(3, rond(512, 268, 18), { c: 'acier', fin: true });
	L(3, 'M 512 258 l -7 12 l 10 0 l -5 10', { fin: true });
	// le bras leve : poing en l'air, bracelet de force
	const brasG = P(4, ruban([[398, 212], [328, 180], [292, 112]], 72, 62));
	P(4, 'M 325 102 L 335 122 L 275 154 L 265 134 Z', { c: 'encre', plat: true });
	P(4, blob(286, 74, 46, 42, 71, 0.04, 10));
	L(4, 'M 282 136 l 2 0 M 300 127 l 2 0 M 318 117 l 2 0', { clair: true });
	L(4, 'M 262 62 l 4 18 M 280 56 l 2 20 M 298 56 l -1 20', { fin: true }); L(4, 'M 344 176 l 10 -8 l 4 12 l 10 -8', { sous: brasG, fin: true });
	L(4, 'M 222 46 l -20 -12 M 226 92 l -24 2 M 262 24 l -6 -14', { fin: true });
	// l'arceau du casque, derriere la tete
	P(2, 'M 400 138 C 392 54, 454 10, 512 10 C 570 10, 632 54, 624 138 L 600 138 C 606 74, 562 36, 512 36 C 462 36, 418 74, 424 138 Z');
	// la tete : front bas, gros museau, sourire a pleines dents
	const tete = P(1, 'M 512 40 C 568 40, 604 80, 604 130 C 604 184, 568 222, 512 222 C 456 222, 420 184, 420 130 C 420 80, 456 40, 512 40 Z');
	P(1, 'M 440 106 C 480 92, 544 92, 584 106 L 588 128 C 548 114, 476 114, 436 128 Z', { c: 'encre', plat: true });
	P(1, 'M 512 156 C 556 156, 582 172, 578 194 C 572 214, 542 224, 512 224 C 482 224, 452 214, 446 194 C 442 172, 468 156, 512 156 Z', { c: 'os' });
	P(1, 'M 474 190 C 498 200, 526 200, 550 188 C 548 208, 530 214, 512 214 C 494 214, 478 208, 474 190 Z', { c: 'blanc', fin: true });
	L(1, 'M 494 197 l 1 15 M 512 199 l 0 15 M 530 197 l -1 15', { fin: true }); L(1, 'M 498 168 l -4 7 M 526 168 l 4 7');
	L(1, 'M 538 60 l 26 14 M 544 76 l 8 -12 M 554 82 l 8 -12', { sous: tete, fin: true });
	oeil(1, 482, 143, 14, 486, 147, 6.5); oeil(1, 542, 143, 14, 546, 147, 6.5);
	// les ecouteurs
	P(2, rond(412, 144, 34, 48)); P(2, rond(612, 144, 34, 48));
	P(2, rond(408, 144, 13, 26), { c: 'acier', fin: true }); P(2, rond(616, 144, 13, 26), { c: 'acier', fin: true });
	// la table : le devant couvert de gribouillages, la console de mixage au milieu
	P(8, 'M 190 412 L 834 412 L 822 500 L 202 500 Z');
	L(8, eclat(512, 456, 30, 13, 5, 82, -1.57, 0), { fin: true }); L(8, 'M 230 444 l 20 20 l 20 -20 l 20 20 l 20 -20', { fin: true });
	L(8, 'M 714 470 l 20 -20 l 20 20 l 20 -20 l 20 20', { fin: true }); L(8, 'M 612 440 l 30 30 M 642 440 l -30 30', { fin: true });
	L(8, `${rond(390, 456, 18)} M 382 450 l 2 0 M 396 450 l 2 0 M 382 462 c 5 5 11 5 16 0`, { fin: true });
	// les deux platines
	const PLATINE = 'M 222 286 L 428 286 C 436 286, 440 292, 440 300 L 440 412 L 206 412 L 206 300 C 206 292, 212 286, 222 286 Z';
	for (const [zone, m] of [[6, (d) => d], [7, miroir]]) {
		P(zone, m(PLATINE));
		P(zone, m(rond(312, 350, 52)), { c: 'encre', plat: true }); P(zone, m(rond(312, 350, 18)), { c: 'blanc', plat: true, fin: true });
		P(zone, m('M 404 300 L 418 302 L 398 368 L 384 364 Z'), { c: 'acier', fin: true }); P(zone, m(rond(412, 302, 11)), { c: 'acier', fin: true });
		L(zone, m('M 280 350 C 280 332, 294 318, 312 318'), { clair: true, fin: true }); L(zone, m('M 222 398 l 14 0 M 246 398 l 14 0'), { fin: true });
	}
	// la console
	P(8, 'M 444 296 L 580 296 L 586 412 L 438 412 Z');
	for (const x of [470, 512, 554]) P(8, rond(x, 320, 9), { c: 'blanc', fin: true });
	L(8, 'M 470 344 L 470 398 M 512 344 L 512 398 M 554 344 L 554 398', { fin: true });
	for (const [x, y] of [[470, 362], [512, 384], [554, 354]]) P(8, `M ${x - 11} ${y - 6} L ${x + 11} ${y - 6} L ${x + 11} ${y + 6} L ${x - 11} ${y + 6} Z`, { c: 'acier', fin: true });
	// le bras au disque : la main a plat sur le vinyle
	P(5, ruban([[626, 212], [694, 266], [708, 334]], 72, 58));
	P(5, 'M 732 290 L 736 309 L 674 322 L 670 303 Z', { c: 'encre', plat: true });
	P(5, blob(710, 352, 38, 30, 72, 0.04, 10));
	L(5, 'M 684 310 l 2 0 M 702 306 l 2 0 M 720 302 l 2 0', { clair: true });
	L(5, 'M 692 364 l 2 12 M 708 368 l 0 12 M 724 364 l -2 12', { fin: true });
	L(5, 'M 762 332 c 10 10 10 26 0 36 M 660 374 c -10 -10 -10 -26 0 -36', { fin: true });
	reflet(1, 474, 66, 22, 6, -28); reflet(3, 396, 250, 5, 22, 8); reflet(6, 232, 300, 22, 4, 0); reflet(7, 792, 300, 22, 4, 0); reflet(4, 268, 60, 14, 5, -30);
	return def;
}

export const GRANDS = [
	{ nom: 'roirat', titre: 'le Roi Rat sur son trone de pneus', zones: ZONES_RAT, def: roiRat },
	{ nom: 'gorille', titre: 'le Gorille DJ derriere ses platines', zones: ZONES_GORILLE, def: gorilleDJ },
];

// Cette methode permet de lister les images des grands dessins : pour chacun le trait entier, le rempli de reference et
// ses 10 zones, toutes au meme cadrage, donc superposables sans calcul.
export function images() {
	const out = [];
	const o = { marge: 0, trait: 8, contour: 11 };
	const studs = [36, 18];
	for (const G of GRANDS) {
		const def = G.def();
		out.push({ groupe: G.nom, nom: `${G.nom}_trait`, W, H, svg: dessin(def, 'trait', W, H, o), studs, famille: G.nom, version: 'trait' });
		out.push({ groupe: G.nom, nom: `${G.nom}_rempli`, W, H, svg: dessin(def, 'rempli', W, H, o), studs, famille: G.nom, version: 'rempli' });
		for (let z = 1; z <= G.zones.length; z++) {
			out.push({
				groupe: G.nom, nom: `${G.nom}_zone_${String(z).padStart(2, '0')}`, W, H, svg: dessin(def, 'rempli', W, H, { ...o, zone: z, exact: true }),
				studs, famille: G.nom, version: 'zone', zone: z, couleur: G.zones[z - 1].couleur, meta: { partie: G.zones[z - 1].nom },
			});
		}
	}
	return out;
}
