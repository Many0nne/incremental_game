// Les gribouillis de la collection (lot 2), en autocollants : Krok, Tako, Megalo. Deux poses chacun, comme les quatre du depart.
// Image 512 x 512, sol au bas de l'image (y = 488 avant le bord blanc), personnage centre sur x = 256, meme cadrage par pose.
// La famille se lit a l'objet tenu : pinceau (Peintre), gants (Bagarreur). La rarete n'est pas dessinee ici : c'est un bord a part.
import { autocollant, blob, eclat, rond, ruban, placer, f, ENCRE, TEINTE } from './style.mjs';
import { encre, plat, colorie, oeil, tr, cicatrice, trombone, dents, pinceau } from './gribouillis.mjs';

const W = 512, H = 512;
export const LANGUE = '#ff6f9c', CORNE = '#ffeeb8', METAL = '#cfd5e4', NUIT = '#3b3550';
export const ECH = (k, dx = 0) => ({ tr: `translate(${256 + dx} 488) scale(${k}) translate(-256 -488)` });
export const trait = (d, w = 8) => ({ trait: [{ d, w }], art: encre(d, w) });
export const tourne = (x, y, a, cx, cy) => {
	const r = (a * Math.PI) / 180, dx = x - cx, dy = y - cy;
	return `${f(cx + dx * Math.cos(r) - dy * Math.sin(r))} ${f(cy + dx * Math.sin(r) + dy * Math.cos(r))}`;
};

// Cette methode permet de poser un gant de boxe cloute, l'objet des Bagarreurs : le poing frappe vers -x, le poignet est en +x.
const GANT = ['M 44 -28 L 70 -24 L 70 26 L 44 30 Z', 'M -50 0 C -52 -34, -22 -52, 10 -46 C 40 -42, 50 -18, 48 6 C 46 36, 20 50, -10 46 C -36 44, -50 26, -50 0 Z', 'M -14 -40 C -12 -64, 26 -66, 30 -40 C 24 -30, -6 -30, -14 -40 Z'];
const PICS = ['M 48 -30 L 56 -46 L 64 -28 Z', 'M 48 32 L 57 48 L 66 30 Z'];
export function gant(x, y, rot, k = 1, peinture) {
	const c = peinture || TEINTE.violet.base;
	return {
		tr: tr(x, y, rot, k), plein: [...GANT, ...PICS],
		art: PICS.map((d) => plat(d, '#fff', 4.5 / k)).join('') + plat(GANT[0], ENCRE, 5.5 / k) + plat(GANT[1], c, 7.5 / k) + plat(GANT[2], c, 6 / k) +
			`<path d="M -34 -14 C -26 -30, -6 -36, 10 -32" fill="none" stroke="#fff" stroke-width="${f(6 / k)}" opacity=".7"/>` + encre('M -22 26 C -6 34, 16 32, 30 20', 4.5 / k),
	};
}
export const bras = (d, w = 30, teinte = 'rouge') => ({ trait: [{ d, w }], art: `<path d="${d}" fill="none" stroke="${ENCRE}" stroke-width="${w}"/><path d="${d}" fill="none" stroke="${TEINTE[teinte].base}" stroke-width="${w - 15}"/>` });
export const goutte = (x, y, k = 1) => `M ${x} ${y} C ${f(x - 9 * k)} ${f(y + 13 * k)}, ${f(x - 10 * k)} ${f(y + 24 * k)}, ${x} ${f(y + 26 * k)} C ${f(x + 10 * k)} ${f(y + 24 * k)}, ${f(x + 9 * k)} ${f(y + 13 * k)}, ${x} ${y} Z`;
// Cette methode permet de tracer une flaque etalee au sol : une eclaboussure plus large que haute.
export function flaque(cx, cy, rx, ry, n, seed) {
	const g = eclat(0, 0, 100, 68, n, seed, 0.1).match(/-?\d+(\.\d+)?/g).map(Number);
	let d = '';
	for (let i = 0; i < g.length; i += 2) d += `${i ? ' L' : 'M'} ${f(cx + (g[i] / 100) * rx)} ${f(cy + (g[i + 1] / 100) * ry)}`;
	return d + ' Z';
}
export const sourcil = (x1, y1, x2, y2, e = 13) => `M ${x1} ${y1} L ${x2} ${y2} L ${x2} ${y2 + e} L ${x1} ${y1 + e} Z`;

// =========================== KROK : l'agrafeuse a gueule de crocodile (Bagarreur) ===========================
function krok(pose, rendu = autocollant) {
	const repos = pose === 'repos';
	const A = repos ? 22 : 4, PX = 392, PY = 352, R = `rotate(${A} ${PX} ${PY})`;
	const HAUT = 'M 92 296 C 120 282, 180 280, 250 284 C 300 286, 350 280, 392 284 C 420 286, 432 306, 430 328 C 428 346, 416 356, 398 356 L 96 356 C 72 356, 64 338, 68 322 C 70 308, 78 300, 92 296 Z';
	const CHARGEUR = 'M 76 334 L 402 334 C 416 336, 414 356, 398 356 L 96 356 C 80 356, 72 346, 76 334 Z';
	const BASE = 'M 96 372 L 380 360 C 404 360, 416 376, 414 396 L 410 420 C 408 432, 398 438, 386 438 L 104 438 C 84 438, 76 424, 78 404 C 80 386, 84 374, 96 372 Z';
	const QUEUE = ruban([[392, 398], [434, 402], [466, 428], [482, 470]], 62, 12);
	const PIQUANTS = ['M 420 380 L 436 352 L 446 388 Z', 'M 450 400 L 472 380 L 472 418 Z'];
	const BOTTE = 'M 0 -24 L -4 26 C -22 28, -24 40, -10 40 L 48 40 C 58 40, 58 28, 50 26 L 52 -24 Z';
	const botte = (x) => ({ tr: tr(x, 450), plein: [BOTTE], art: plat(BOTTE, ENCRE) + `<path d="M -10 34 L 48 34" stroke="#fff" stroke-width="3.5" fill="none"/>` });
	const DENTS_H = dents(104, 344, 348, 27, 8), DENTS_B = dents(120, 352, 376, -40, 7);
	const GUEULE = `M ${PX} ${PY} L ${tourne(100, 340, A, PX, PY)} L 100 392 Z`;
	const BOSSE_L = rond(352, 276, 27), BOSSE_P = rond(296, 284, 33);
	const C = [];
	if (!repos) {
		// il croque : la peinture gicle entre ses dents
		const GICLE = eclat(78, 366, 70, 36, 10, 41, 0.2);
		C.push({ plein: [GICLE], art: plat(GICLE, TEINTE.jaune.base, 6.5) });
	}
	C.push({ plein: [QUEUE, ...PIQUANTS], art: PIQUANTS.map((d) => plat(d, CORNE, 6)).join('') + colorie([QUEUE], 'rouge', { fond: TEINTE.rouge.base, couleur: TEINTE.rouge.dark }) });
	C.push(botte(300), botte(170));
	// le bras du fond, poing leve
	C.push(bras(repos ? 'M 408 346 C 422 338, 434 328, 444 316' : 'M 408 336 C 430 320, 448 298, 458 276'));
	C.push(gant(repos ? 472 : 440, repos ? 288 : 240, repos ? 135 : 62, 0.7, repos ? undefined : TEINTE.jaune.base));
	C.push({ plein: [GUEULE], art: plat(GUEULE, ENCRE, 4) });
	if (repos) C.push({ plein: [DENTS_B], art: plat(DENTS_B, '#fff', 4.5) });
	C.push({ plein: [BASE], art: colorie([BASE], 'rouge', { fond: TEINTE.rouge.base, couleur: TEINTE.rouge.dark }) + encre('M 96 424 L 400 424', 4.5) });
	if (repos) {
		const LANG = 'M 200 372 C 168 356, 122 358, 100 374 C 82 388, 82 410, 96 416 C 110 420, 120 406, 122 394 C 142 386, 172 384, 200 386 Z';
		C.push({ plein: [LANG], art: plat(LANG, LANGUE, 6) + encre('M 112 384 C 136 374, 162 372, 186 376', 4) });
	}
	// la machoire du haut : le bras de l'agrafeuse, son chargeur d'agrafes, les yeux de crocodile
	C.push({ tr: R, plein: [BOSSE_L, DENTS_H], art: colorie([BOSSE_L], 'rouge') + oeil(352, 274, 19, 344, 279, 8) + plat(DENTS_H, '#fff', 4.5) });
	C.push({
		tr: R, plein: [HAUT, BOSSE_P],
		art: colorie([HAUT], 'rouge') + plat(CHARGEUR, METAL, 6) + encre('M 120 345 l 2 0 M 190 345 l 2 0 M 260 345 l 2 0 M 330 345 l 2 0', 5) +
			`<path d="M 110 300 C 160 292, 220 292, 262 296" fill="none" stroke="#fff" stroke-width="7" opacity=".7"/>` +
			encre('M 84 312 l 4 6 M 102 306 l 4 6', 6) + cicatrice(196, 312, -8, 44) +
			colorie([BOSSE_P], 'rouge') + oeil(296, 284, 24, repos ? 286 : 284, repos ? 290 : 294, 10) +
			plat(sourcil(262, 254, 326, 268), ENCRE, 4) + plat(sourcil(330, 258, 376, 250, 10), ENCRE, 4),
	});
	const tb = trombone(404, 300, 150, 1);
	C.push({ ...tb, tr: `${R} ${tb.tr}` });
	C.push({ plein: [rond(PX, PY, 15)], art: plat(rond(PX, PY, 15), METAL, 6) + encre(`M ${PX - 6} ${PY - 6} L ${PX + 6} ${PY + 6}`, 4) });
	// le bras de devant, en garde
	C.push(bras(repos ? 'M 236 414 C 206 428, 176 438, 146 444' : 'M 236 414 C 204 424, 170 428, 140 426'));
	C.push(gant(repos ? 96 : 90, repos ? 452 : 424, repos ? -6 : 8, 0.72));
	if (repos) {
		// il claque des dents : deux coups secs, et une agrafe qui saute
		const AGRAFE = 'M 0 12 L 0 0 L 20 0 L 20 12';
		C.push(trait('M 62 168 L 84 186', 8), trait('M 96 144 L 108 168', 8), trait('M 34 206 L 60 214', 8));
		C.push({ tr: tr(150, 132, -24), trait: [{ d: AGRAFE, w: 8 }], art: encre(AGRAFE, 8) + `<path d="${AGRAFE}" fill="none" stroke="${METAL}" stroke-width="3.5"/>` });
	} else {
		const G = [goutte(30, 296, 0.9), goutte(140, 462, 0.7)];
		C.push({ plein: [...G, rond(26, 438, 7)], art: G.map((d) => plat(d, TEINTE.jaune.base, 5)).join('') + plat(rond(26, 438, 7), TEINTE.jaune.base, 4.5) });
	}
	return rendu(W, H, C, ECH(0.9, repos ? -10 : 2));
}

// =========================== TAKO : le poulpe artiste, un pinceau par bras (Peintre) ===========================
function tako(pose, rendu = autocollant) {
	const repos = pose === 'repos';
	const TETE = 'M 256 104 C 344 104, 396 166, 392 240 C 390 292, 352 322, 256 322 C 160 322, 122 292, 120 240 C 116 166, 168 104, 256 104 Z';
	const BERET = 'M 168 146 C 146 98, 234 58, 312 76 C 368 88, 394 130, 368 156 C 312 126, 232 124, 168 146 Z';
	const TIGE = 'M 264 70 C 262 56, 270 46, 282 44';
	const T = repos ? 'rotate(-11 256 322)' : 'translate(0,36)';
	const fonce = { fond: TEINTE.bleu.base, couleur: TEINTE.bleu.dark };
	const tentacule = (pts, w0 = 40, w1 = 13, o) => { const d = ruban(pts, w0, w1); return { plein: [d], art: colorie([d], 'bleu', o) }; };
	const paupiere = (x, y, r, pente) => `<path d="M ${x - r - 3} ${y + pente} C ${x - r} ${f(y - r * 1.3)}, ${x + r} ${f(y - r * 1.3)}, ${x + r + 3} ${y - pente} Z" fill="${TEINTE.bleu.base}" stroke="${ENCRE}" stroke-width="6"/>`;
	const taches = `<g fill="${TEINTE.bleu.dark}" opacity=".45"><ellipse cx="348" cy="180" rx="20" ry="14"/><ellipse cx="322" cy="150" rx="11" ry="8"/><ellipse cx="366" cy="222" rx="9" ry="7"/><ellipse cx="150" cy="210" rx="12" ry="9"/></g>` +
		`<path d="M 150 200 C 152 170, 170 146, 196 132" fill="none" stroke="#fff" stroke-width="7" opacity=".6"/>`;
	const C = [];
	if (repos) {
		// il juge : tete penchee, un pinceau tendu pour prendre la mesure, la moue de celui qu'on n'a pas compris
		C.push(pinceau(96, 462, -120, 66, 'vert'), pinceau(420, 462, -58, 66, 'rose'));
		C.push(tentacule([[196, 296], [176, 380], [150, 440], [112, 474], [84, 462]], 44, 14, fonce), tentacule([[316, 296], [336, 380], [362, 440], [400, 474], [428, 462]], 44, 14, fonce));
		C.push(tentacule([[236, 310], [230, 400], [216, 458], [188, 478]]), tentacule([[276, 310], [284, 400], [298, 458], [326, 478]]));
		C.push(pinceau(438, 180, -90, 96, 'rouge'), pinceau(124, 356, -140, 104, 'jaune'));
		C.push(tentacule([[356, 262], [414, 264], [444, 216], [438, 160]], 40, 14), tentacule([[156, 268], [104, 290], [92, 340], [128, 366]], 40, 14));
		C.push({
			tr: T, plein: [TETE],
			art: colorie([TETE], 'bleu', { dessus: taches }) + oeil(212, 228, 30, 222, 238, 12) + oeil(300, 224, 24, 308, 234, 10) + paupiere(212, 228, 30, -7) + paupiere(300, 224, 24, 6) +
				encre('M 274 186 C 288 174, 310 174, 326 186', 8) + encre('M 234 284 C 244 272, 262 272, 274 286', 7) + encre('M 246 298 l 14 0', 5) +
				`<ellipse cx="170" cy="266" rx="17" ry="10" fill="#ff4f8b" opacity=".45"/><ellipse cx="342" cy="262" rx="15" ry="9" fill="#ff4f8b" opacity=".45"/>` + cicatrice(338, 208, 62, 34),
		});
		C.push(trait('M 470 96 l 14 -14', 7), trait('M 480 126 l 20 -4', 7));
	} else {
		// il peint : deux pinceaux au sol, deux en l'air, la langue tiree par l'effort
		const TG = 'M 16 474 C 42 462, 72 462, 100 474', TD = 'M 412 474 C 440 462, 470 462, 496 474';
		C.push({ trait: [{ d: TG, w: 16 }, { d: TD, w: 16 }], art: `<path d="${TG}" fill="none" stroke="${ENCRE}" stroke-width="16"/><path d="${TG}" fill="none" stroke="${TEINTE.rouge.base}" stroke-width="9"/>` +
			`<path d="${TD}" fill="none" stroke="${ENCRE}" stroke-width="16"/><path d="${TD}" fill="none" stroke="${TEINTE.rose.base}" stroke-width="9"/>` });
		C.push(pinceau(74, 392, 100, 64, 'rouge'), pinceau(438, 392, 80, 64, 'rose'), pinceau(84, 150, -78, 84, 'jaune'), pinceau(428, 150, -102, 84, 'vert'));
		C.push(tentacule([[160, 256], [102, 234], [72, 184], [84, 134]], 40, 14, fonce), tentacule([[352, 256], [410, 234], [440, 184], [428, 134]], 40, 14, fonce));
		C.push(tentacule([[226, 330], [216, 400], [200, 458], [166, 478]]), tentacule([[286, 330], [296, 400], [312, 458], [346, 478]]));
		C.push(tentacule([[150, 316], [96, 326], [66, 362], [72, 406]], 40, 14), tentacule([[362, 316], [416, 326], [446, 362], [440, 406]], 40, 14));
		C.push({
			tr: T, plein: [TETE],
			art: colorie([TETE], 'bleu', { dessus: taches }) + oeil(212, 226, 30, 206, 238, 13) + oeil(300, 222, 25, 296, 234, 11) + paupiere(300, 222, 25, 5) +
				encre('M 180 190 C 196 178, 222 178, 240 190', 8) + encre('M 228 280 C 244 292, 268 292, 284 276', 7) +
				plat('M 266 284 C 270 306, 296 306, 296 282 C 292 270, 274 272, 266 284 Z', LANGUE, 5.5) +
				`<ellipse cx="170" cy="266" rx="17" ry="10" fill="#ff4f8b" opacity=".45"/><ellipse cx="342" cy="262" rx="15" ry="9" fill="#ff4f8b" opacity=".45"/>` + cicatrice(338, 208, 62, 34),
		});
		const G = [goutte(60, 30, 0.9), goutte(452, 34, 0.9)];
		C.push({ plein: G, art: plat(G[0], TEINTE.jaune.base, 5) + plat(G[1], TEINTE.vert.base, 5) });
	}
	// le beret d'artiste, enfonce de travers
	C.push({ tr: T, plein: [BERET], trait: [{ d: TIGE, w: 9 }], art: encre(TIGE, 9) + plat(BERET, NUIT) + `<path d="M 204 110 C 236 88, 284 82, 326 94" fill="none" stroke="#fff" stroke-width="6" opacity=".45"/>` });
	const tb = trombone(372, 118, 30, 1);
	C.push({ ...tb, tr: `${T} ${tb.tr}` });
	return rendu(W, H, C, ECH(repos ? 0.9 : 0.92));
}

/////// =========================== MEGALO : le mini-dinosaure qui se croit enorme (Bagarreur) ===========================
function megalo(pose, rendu = autocollant) {
	const repos = pose === 'repos';
	const PX = 320, PY = 290;
	// repos : il rugit, bien droit ; peinture : tete rejetee en arriere, gueule grande ouverte, tout le haut du corps bascule
	const AH = repos ? 16 : 30, AM = repos ? -11 : 3;
	const BASC = repos ? '' : 'rotate(8 300 440) ';
	const CRANE = 'M 306 180 C 342 186, 362 222, 354 262 C 350 286, 332 298, 308 298 L 170 292 C 142 290, 126 272, 134 250 C 140 232, 160 224, 186 222 C 206 198, 254 176, 306 180 Z';
	const MACHOIRE = 'M 178 292 L 322 296 C 334 318, 320 342, 292 344 L 200 340 C 176 338, 164 314, 178 292 Z';
	const COURONNE = 'M 262 192 L 248 118 L 284 152 L 308 98 L 330 152 L 368 122 L 358 198 Z';
	const CORPS = blob(288, 392, 72, 80, 31, 0.03, 12);
	const QUEUE = ruban([[326, 420], [392, 442], [440, 426], [470, 384]], 62, 10);
	const PIQUANTS = ['M 380 418 L 392 388 L 408 424 Z', 'M 424 414 L 444 388 L 450 422 Z'];
	const PIED = 'M 262 462 C 244 462, 224 468, 216 480 C 212 490, 220 492, 228 492 L 304 492 C 314 492, 316 474, 306 466 Z';
	const GRIFFES = ['M 220 476 L 202 482 L 222 490 Z', 'M 240 466 L 224 472 L 244 480 Z'];
	const CUISSE = blob(300, 432, 42, 38, 32, 0.03, 10);
	const CAPE = repos
		? 'M 258 310 C 310 288, 374 282, 436 252 C 444 292, 466 332, 456 384 L 428 368 L 414 404 L 386 382 L 370 418 L 346 394 C 330 362, 300 342, 262 338 Z'
		: 'M 258 310 C 316 276, 386 248, 452 196 C 456 240, 482 276, 478 328 L 448 314 L 438 352 L 408 334 L 396 372 L 368 352 C 340 344, 300 340, 262 338 Z';
	const COL = 'M 232 318 C 262 304, 312 304, 340 324 L 334 344 C 306 328, 262 328, 238 340 Z';
	const fonce = { fond: TEINTE.rouge.base, couleur: TEINTE.rouge.dark };
	const C = [];
	// tout ce qui tient au buste bascule avec lui ; les pattes et la queue restent d'aplomb
	const haut = (...cs) => { for (const c of cs) C.push({ ...c, tr: BASC + (c.tr || '') }); };
	if (!repos) {
		// il pietine : la flaque attend sous sa patte levee
		const FLAQUE = flaque(212, 472, 106, 22, 9, 44);
		C.push({ plein: [FLAQUE], art: plat(FLAQUE, TEINTE.jaune.base, 6.5) });
	}
	haut({ plein: [CAPE], art: plat(CAPE, NUIT) + `<path d="M 300 316 C 350 304, 400 290, 430 274" fill="none" stroke="#fff" stroke-width="6" opacity=".35"/>` +
		[[400, 320], [436, 342], [382, 358]].map(([x, y], i) => plat(eclat(x + (repos ? 0 : 20), y - (repos ? 0 : 62), 11, 5, 5, 50 + i, -1.57, 0), TEINTE.jaune.base, 3.5)).join('') });
	C.push({ plein: [QUEUE, ...PIQUANTS], art: PIQUANTS.map((d) => plat(d, CORNE, 6)).join('') + colorie([QUEUE], 'rouge', fonce) });
	// la patte du fond, puis le corps
	C.push({ tr: 'translate(52,-2)', plein: [PIED], art: colorie([PIED], 'rouge', fonce) });
	if (!repos) haut(bras('M 336 384 C 350 380, 362 374, 372 368', 24), gant(398, 358, 165, 0.46));
	haut({ plein: [CORPS], art: colorie([CORPS], 'rouge', { dessus: `<ellipse cx="252" cy="404" rx="40" ry="58" fill="#ffe2b8" opacity=".95"/>` }) + encre('M 232 380 l 26 0 M 230 404 l 30 0 M 234 428 l 26 0', 4) });
	// la patte de devant : posee au repos, levee haut pour pietiner
	if (repos) {
		C.push({ plein: [PIED, ...GRIFFES, CUISSE], art: GRIFFES.map((d) => plat(d, '#fff', 5)).join('') + colorie([PIED], 'rouge') + colorie([CUISSE], 'rouge') + encre('M 272 420 C 290 404, 318 406, 332 424', 5) });
	} else {
		// cuisse a l'horizontale, tibia a la verticale, le pied a plat au-dessus de la flaque
		const TIBIA = ruban([[224, 350], [212, 374], [206, 398]], 48, 42), CUISSE_L = placer(rond(260, 390, 60, 35), { rot: 46, cx: 260, cy: 390 });
		C.push({ plein: [TIBIA], art: colorie([TIBIA], 'rouge') });
		// (un pied enorme, grossi une fois et demie : c'est l'instant ou il se croit geant)
		C.push({ tr: 'translate(224,386) scale(1.5) translate(-310,-470)', plein: [PIED, ...GRIFFES], art: GRIFFES.map((d) => plat(d, '#fff', 3.4)).join('') + colorie([PIED], 'rouge', { w: 5 }) });
		C.push({ plein: [CUISSE_L], art: colorie([CUISSE_L], 'rouge') + encre('M 222 362 C 236 366, 252 378, 262 394', 5) });
	}
	// le col de la cape, ferme par une etoile
	haut({ plein: [COL], art: plat(COL, NUIT) + plat(eclat(250, 330, 15, 7, 5, 53, -1.57, 0), TEINTE.jaune.base, 4) });
	// la tete : gueule ouverte, crocs dehors
	const TH = `rotate(${AH} ${PX} ${PY})`, TM = `rotate(${AM} ${PX} ${PY})`;
	const GUEULE = `M ${PX} ${PY} L ${tourne(160, 284, AH, PX, PY)} L ${tourne(180, 300, AM, PX, PY)} Z`;
	const DENTS_H = dents(150, 292, 288, 22, 7), DENTS_B = dents(190, 296, 300, -20, 5);
	const LANG = 'M 306 306 C 280 286, 236 284, 204 300 C 232 312, 276 316, 306 312 Z';
	haut({ plein: [GUEULE], art: plat(GUEULE, ENCRE, 4) });
	haut({ tr: TM, plein: [LANG, DENTS_B], art: plat(LANG, LANGUE, 5.5) + plat(DENTS_B, '#fff', 4.5) });
	haut({ tr: TM, plein: [MACHOIRE], art: colorie([MACHOIRE], 'rouge') + encre('M 212 326 C 240 332, 270 332, 296 328', 4.5) });
	haut({ tr: TH, plein: [DENTS_H], art: plat(DENTS_H, '#fff', 4.5) });
	haut({
		tr: TH, plein: [CRANE],
		art: colorie([CRANE], 'rouge') + oeil(288, 240, 26, repos ? 278 : 280, repos ? 242 : 236, 11) + plat(sourcil(246, 220, 320, 198, 15), ENCRE, 4) +
			encre('M 150 252 l 6 5 M 168 246 l 5 5', 6) + cicatrice(222, 256, -14, 34),
	});
	// la couronne, trop grande, qui lui tombe sur l'oeil
	haut({ tr: `${TH} rotate(-9 310 190)`, plein: [COURONNE],
		art: plat(COURONNE, TEINTE.jaune.base) + encre('M 264 176 L 358 180', 5) + plat(rond(308, 160, 8), TEINTE.bleu.base, 4) + plat(rond(280, 168, 5), TEINTE.rouge.base, 3.5) + plat(rond(338, 166, 5), TEINTE.rouge.base, 3.5) +
			`<path d="M 300 118 L 292 140" stroke="#fff" stroke-width="5" opacity=".8" fill="none"/>` });
	const tb = trombone(366, 240, 20, 0.95);
	haut({ ...tb, tr: `${TH} ${tb.tr}` });
	if (repos) {
		// ses tout petits bras, et des gants bien trop serieux ; il rugit, et ca ne fait pas grand bruit
		C.push(bras('M 246 392 C 232 396, 220 398, 208 398', 24), gant(184, 398, -6, 0.5));
		C.push(bras('M 240 366 C 226 362, 212 358, 200 352', 24), gant(178, 344, 14, 0.5));
		C.push(trait('M 96 186 l -22 -16', 7), trait('M 84 226 l -28 -2', 7), trait('M 96 266 l -22 14', 7));
		C.push({ plein: [goutte(120, 318, 0.7)], art: plat(goutte(120, 318, 0.7), '#bfe6ff', 4.5) });
	} else {
		// le poing de devant arme en arriere, loin du museau (l'autre depasse deja derriere son dos)
		haut(bras('M 262 376 C 280 374, 296 368, 310 360', 24), gant(336, 350, 160, 0.5));
		const G = [goutte(338, 446, 0.6)];
		C.push({ plein: G, art: G.map((d) => plat(d, TEINTE.jaune.base, 5)).join('') });
		C.push(trait('M 150 432 l 0 16', 7), trait('M 188 430 l 0 18', 7));
		C.push(trait('M 150 132 l -16 -22', 7), trait('M 112 176 l -28 -10', 7), trait('M 196 104 l -4 -28', 7));
	}
	return rendu(W, H, C, ECH(0.84, -30));
}

export const PERSOS = [
	{ nom: 'krok', fn: krok, famille: 'Bagarreur', couleur: 'rouge', rarete: 'feutre' },
	{ nom: 'tako', fn: tako, famille: 'Peintre', couleur: 'bleu', rarete: 'aquarelle' },
	{ nom: 'megalo', fn: megalo, famille: 'Bagarreur', couleur: 'rouge', rarete: 'neon' },
];

// Cette methode permet de lister les images des gribouillis de la collection : deux poses par personnage, au meme cadrage.
export function images() {
	const out = [];
	for (const p of PERSOS) {
		for (const pose of ['repos', 'peinture']) {
			out.push({ groupe: 'gribouillis', nom: `${p.nom}_${pose}`, W, H, svg: p.fn(pose), studs: [3.4, 3.4], famille: p.nom, pose, couleur: p.couleur, meta: { role: p.famille, rarete: p.rarete } });
		}
	}
	return out;
}
