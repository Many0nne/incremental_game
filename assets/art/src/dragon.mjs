// Le grand dessin du Terrain vague : un enorme dragon endormi sur son tas de bombes de peinture, en 10 zones a peindre.
import { dessin, blob } from './style.mjs';

const W = 1024, H = 512;

// zones, dans l'ordre des numeros : nom et couleur de jeu
export const ZONES = [
	{ nom: 'tete', couleur: 'rouge' }, { nom: 'cou', couleur: 'jaune' }, { nom: 'poitrail', couleur: 'bleu' }, { nom: 'croupe', couleur: 'rouge' },
	{ nom: 'aile', couleur: 'jaune' }, { nom: 'queue (base)', couleur: 'bleu' }, { nom: 'queue (bout)', couleur: 'jaune' },
	{ nom: 'patte avant', couleur: 'rouge' }, { nom: 'patte arriere', couleur: 'jaune' }, { nom: 'tas de bombes', couleur: 'bleu' },
];
const col = (z) => ZONES[z - 1].couleur;

// Cette methode permet de construire le dragon : toutes les pieces dans l'ordre d'empilement, chacune avec sa zone.
function definition() {
	const pieces = [], lignes = [], reflets = [];
	const P = (zone, d, o = {}) => { pieces.push({ d, c: o.c || col(zone), pen: col(zone), zone, ...o }); return pieces.length - 1; };
	const L = (zone, d, o = {}) => lignes.push({ d, pen: col(zone), zone, ...o });

	// piquants du dos, tout au fond
	for (const d of ['M 770 214 L 802 170 L 814 226 Z', 'M 812 246 L 852 212 L 848 266 Z']) P(4, d, { c: 'os' });
	for (const d of ['M 318 268 L 320 224 L 354 254 Z', 'M 280 296 L 272 254 L 312 280 Z']) P(2, d, { c: 'os' });
	P(6, 'M 826 338 L 852 296 L 872 346 Z', { c: 'os' });
	// queue : le bout en fer de lance, puis la base
	P(7, 'M 962 196 C 984 172, 978 132, 936 110 C 934 140, 914 154, 892 158 C 910 180, 938 194, 962 196 Z');
	const q2 = P(7, 'M 916 398 C 962 396, 994 352, 992 288 C 990 238, 966 202, 946 178 L 930 192 C 946 216, 960 246, 960 288 C 960 326, 944 352, 912 360 Z');
	const q1 = P(6, 'M 760 286 C 800 318, 860 352, 928 356 L 932 398 C 850 400, 780 382, 728 352 Z');
	L(7, 'M 962 300 l 28 2', { sous: q2, fin: true }); L(7, 'M 954 250 l 28 -8', { sous: q2, fin: true }); L(7, 'M 950 330 l 24 14', { sous: q2, fin: true });
	L(6, 'M 800 318 l -14 42', { sous: q1, fin: true }); L(6, 'M 848 346 l -8 46', { sous: q1, fin: true }); L(6, 'M 892 356 l -2 42', { sous: q1, fin: true });
	// corps : croupe puis poitrail
	const croupe = P(4, blob(690, 300, 150, 112, 21, 0.03, 12));
	const poitrail = P(3, blob(470, 312, 150, 104, 22, 0.03, 12));
	for (const [x, y] of [[760, 270], [724, 246], [792, 304], [690, 276]]) L(4, `M ${x} ${y} l 12 -14 l 12 14`, { sous: croupe, fin: true });
	for (const [x, y] of [[468, 350], [522, 332], [540, 372], [582, 346]]) L(3, `M ${x} ${y} l 12 -14 l 12 14`, { sous: poitrail, fin: true });
	// cou
	const cou = P(2, 'M 372 250 C 330 262, 286 290, 252 326 L 290 424 C 322 402, 356 392, 392 392 Z');
	L(2, 'M 318 334 l 12 -14 l 12 14', { sous: cou, fin: true }); L(2, 'M 342 372 l 12 -14 l 12 14', { sous: cou, fin: true });
	// patte arriere : pied, griffes, cuisse
	P(9, 'M 716 418 C 690 418, 664 426, 648 440 C 642 452, 652 458, 664 458 L 752 458 C 770 454, 772 430, 754 424 Z');
	for (const d of ['M 652 440 L 632 448 L 654 455 Z', 'M 676 430 L 658 437 L 680 445 Z']) P(9, d, { c: 'blanc', fin: true });
	const cuisse = P(9, blob(742, 376, 84, 70, 23, 0.03, 11));
	L(9, 'M 696 352 C 724 332, 768 338, 790 366', { sous: cuisse });
	// le tas de bombes de peinture qu'il garde
	for (const [corps, bouchon] of [
		['M 484 394 L 520 394 L 520 458 L 484 458 Z', 'M 493 378 L 511 378 L 511 394 L 493 394 Z'],
		['M 526 368 L 568 368 L 568 458 L 526 458 Z', 'M 536 350 L 558 350 L 558 368 L 536 368 Z'],
		['M 574 418 L 624 418 C 634 418, 634 458, 624 458 L 574 458 Z', 'M 630 428 L 642 428 L 642 450 L 630 450 Z'],
	]) { P(10, bouchon, { c: 'acier', fin: true }); P(10, corps); }
	L(10, 'M 526 396 L 536 410 L 547 396 L 558 410 L 568 396', { clair: true }); L(10, 'M 526 426 L 568 426', { fin: true }); L(10, 'M 484 418 L 520 418 M 484 436 L 520 436', { fin: true }); L(10, 'M 592 418 L 592 458 M 608 418 L 608 458', { fin: true });
	// patte avant
	const patte = P(8, 'M 440 380 C 404 384, 366 404, 344 428 C 334 440, 340 456, 356 458 L 446 458 C 468 456, 478 430, 474 404 C 470 388, 456 380, 440 380 Z');
	for (const d of ['M 346 436 L 326 444 L 348 452 Z', 'M 366 422 L 348 430 L 368 438 Z']) P(8, d, { c: 'blanc', fin: true });
	L(8, 'M 392 440 l 6 14 M 416 438 l 4 16', { sous: patte, fin: true });
	// aile repliee sur le dos
	const aile = P(5, 'M 470 250 C 500 180, 580 100, 700 62 C 690 110, 720 150, 770 176 C 740 184, 720 204, 716 232 C 684 220, 652 228, 636 256 C 604 238, 566 244, 548 272 C 524 252, 494 246, 470 250 Z');
	L(5, 'M 476 248 C 540 196, 640 178, 764 176', { sous: aile }); L(5, 'M 476 248 C 540 218, 640 214, 714 230', { sous: aile }); L(5, 'M 476 248 C 520 240, 590 240, 636 254', { sous: aile });
	L(5, 'M 476 248 C 520 180, 600 110, 698 66', { sous: aile, fin: true });
	// tete posee au sol : cornes, crane, crocs, bouffee de fumee
	for (const d of ['M 250 318 C 268 288, 304 272, 340 274 C 318 294, 304 316, 300 342 Z', 'M 212 312 C 222 284, 246 264, 274 258 C 264 280, 258 300, 258 320 Z']) P(1, d, { c: 'os' });
	P(1, 'M 290 332 C 314 352, 318 394, 298 422 C 278 448, 232 458, 170 458 C 110 458, 52 454, 32 438 C 16 426, 20 404, 42 396 C 72 386, 98 372, 122 350 C 152 322, 202 306, 242 312 C 260 314, 278 322, 290 332 Z');
	for (const d of ['M 92 441 L 101 415 L 112 441 Z', 'M 138 441 L 146 419 L 156 443 Z']) P(1, d, { c: 'blanc', fin: true });
	P(1, 'M 38 360 C 26 348, 38 330, 54 338 C 58 322, 84 324, 84 342 C 100 342, 102 364, 86 368 L 48 368 C 42 368, 38 364, 38 360 Z', { c: 'blanc', fin: true });
	L(1, 'M 178 366 C 192 381, 216 381, 228 364'); L(1, 'M 184 375 l -6 8 M 203 379 l -1 10 M 221 373 l 6 8', { fin: true });
	L(1, 'M 164 346 C 186 334, 216 334, 238 348'); L(1, 'M 36 438 C 80 442, 130 434, 176 442 C 200 446, 222 442, 240 430');
	L(1, 'M 50 412 c 4 -7 13 -7 15 0', { fin: true }); L(1, 'M 110 390 l 22 -14 M 114 379 l 6 10 M 124 373 l 6 10', { fin: true });
	L(1, 'M 100 290 l 22 0 l -22 22 l 22 0'); L(1, 'M 136 240 l 30 0 l -30 30 l 30 0');
	reflets.push({ x: 208, y: 328, rx: 26, ry: 6, rot: -8, zone: 1 }, { x: 640, y: 214, rx: 30, ry: 7, rot: 6, zone: 4 }, { x: 590, y: 120, rx: 30, ry: 6, rot: -34, zone: 5 },
		{ x: 716, y: 328, rx: 18, ry: 5, rot: -20, zone: 9 }, { x: 534, y: 440, rx: 3, ry: 10, rot: 0, zone: 10 }, { x: 404, y: 398, rx: 18, ry: 5, rot: -24, zone: 8 });
	return { w: W, h: H, pen: 'rouge', pieces, lignes, reflets };
}

// Cette methode permet de lister les images du dragon : le trait entier, le rempli de reference et les 10 zones,
// toutes sur la meme grande image, donc superposables sans calcul.
export function images() {
	const def = definition();
	const o = { marge: 0, trait: 8, contour: 11 };
	const studs = [36, 18];
	const out = [
		{ groupe: 'dragon', nom: 'dragon_trait', W, H, svg: dessin(def, 'trait', W, H, o), studs, famille: 'dragon', version: 'trait' },
		{ groupe: 'dragon', nom: 'dragon_rempli', W, H, svg: dessin(def, 'rempli', W, H, o), studs, famille: 'dragon', version: 'rempli' },
	];
	for (let z = 1; z <= 10; z++) {
		out.push({
			groupe: 'dragon', nom: `dragon_zone_${String(z).padStart(2, '0')}`, W, H, svg: dessin(def, 'rempli', W, H, { ...o, zone: z }),
			studs, famille: 'dragon', version: 'zone', zone: z, couleur: col(z), meta: { partie: ZONES[z - 1].nom },
		});
	}
	return out;
}
