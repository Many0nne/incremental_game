// Les monstres des zones, en autocollants, de face : la Gomme (la ville), le Crabe agrafeuse (les docks), le Ballon clown (la fete)
// et le Taille-crayosaure (la colline). Trois poses chacun, au meme cadrage : « repos », « attaque », « touche ».
// Image 512 x 512, sol au bas de l'image (y = 488 avant le bord blanc), monstre centre sur x = 256.
// Chacun a sa silhouette : un bloc etroit, une galette large a grosse pince, une boule a ficelle, une tete carree sur une queue.
import { autocollant, eclat, rond, ruban, f, ENCRE, TEINTE } from './style.mjs';
import { encre, plat, colorie, oeil, tube, tr, dents } from './gribouillis.mjs';
import { LANGUE, METAL, goutte, trait, sourcil } from './collection.mjs';
import { gomme, outils } from './personnages.mjs';

const W = 512, H = 512;
const ROUGE = TEINTE.rouge.base, JAUNE = TEINTE.jaune.base, BLEU = TEINTE.bleu.base, CREME = '#ffe9bd';
const ECH = (k, dx = 0, dy = 0) => ({ tr: `translate(${256 + dx} ${488 + dy}) scale(${k}) translate(-256 -488)` });
const reflet = (d, w = 6, op = 0.7) => `<path d="${d}" fill="none" stroke="#fff" stroke-width="${w}" opacity="${op}"/>`;
const AGRAFE = 'M 0 12 L 0 0 L 20 0 L 20 12';

// Cette methode permet de tracer une spirale, pour l'oeil d'un monstre sonne.
function spirale(cx, cy, r, tours = 2.1) {
	let d = '';
	for (let i = 0; i <= 30; i++) {
		const t = i / 30, a = t * tours * 2 * Math.PI;
		d += `${i ? ' L' : 'M'} ${f(cx + Math.cos(a) * r * t)} ${f(cy + Math.sin(a) * r * t)}`;
	}
	return d;
}
const globe = (x, y, r) => `<circle cx="${x}" cy="${y}" r="${r}" fill="#fff" stroke="${ENCRE}" stroke-width="5.5"/>`;
export const oeilSonne = (x, y, r) => globe(x, y, r) + encre(spirale(x, y, r * 0.74), 4.5);
export const oeilCroix = (x, y, r) => globe(x, y, r) + encre(`M ${f(x - r * 0.5)} ${f(y - r * 0.5)} L ${f(x + r * 0.5)} ${f(y + r * 0.5)} M ${f(x + r * 0.5)} ${f(y - r * 0.5)} L ${f(x - r * 0.5)} ${f(y + r * 0.5)}`, 6.5);

// Cette methode permet de poser une eclaboussure de peinture sur un monstre touche : c'est le pinceau du joueur qui l'a eu.
export function eclaboussure(x, y, R, teinte, seed) {
	const d = eclat(x, y, R, R * 0.56, 9, seed, 0.3);
	return { plein: [d], art: plat(d, TEINTE[teinte].base, 6) + reflet(`M ${f(x - R * 0.42)} ${f(y - R * 0.2)} C ${f(x - R * 0.3)} ${f(y - R * 0.46)}, ${f(x)} ${f(y - R * 0.5)}, ${f(x + R * 0.26)} ${f(y - R * 0.36)}`, 5) };
}
export const etoile = (x, y, R, seed) => { const d = eclat(x, y, R, R * 0.45, 5, seed, -1.57, 0.05); return { plein: [d], art: plat(d, JAUNE, 5) }; };
export const gouttes = (liste, couleur) => { const G = liste.map(([x, y, k]) => goutte(x, y, k)); return { plein: G, art: G.map((d) => plat(d, couleur, 4.5)).join('') }; };

// Cette methode permet de tracer une rangee de dents pointues le long d'un bord courbe : de x1 a x2, le bord descend de
// « fleche » en son milieu ; h > 0 : pointes vers le bas.
function dentsArc(x1, x2, y, fleche, h, n) {
	const bord = (x) => y + fleche * (1 - ((x - (x1 + x2) / 2) / ((x2 - x1) / 2)) ** 2);
	let d = `M ${x1} ${f(bord(x1))}`;
	const pas = (x2 - x1) / n;
	for (let i = 0; i < n; i++) {
		const xm = x1 + pas * (i + 0.5), xf = x1 + pas * (i + 1);
		d += ` L ${f(xm)} ${f(bord(xm) + h)} L ${f(xf)} ${f(bord(xf))}`;
	}
	return d + ' Z';
}

// Cette methode permet de tracer une couronne de dents autour d'un trou rond, pointes vers le centre.
function dentsRondes(cx, cy, rx, ry, h, n, a0 = 0) {
	let d = '';
	for (let i = 0; i < n; i++) {
		const a1 = a0 + (i / n) * Math.PI * 2, a2 = a0 + ((i + 1) / n) * Math.PI * 2, am = (a1 + a2) / 2;
		d += `M ${f(cx + Math.cos(a1) * rx)} ${f(cy + Math.sin(a1) * ry)} L ${f(cx + Math.cos(am) * (rx - h))} ${f(cy + Math.sin(am) * (ry - h))} L ${f(cx + Math.cos(a2) * rx)} ${f(cy + Math.sin(a2) * ry)} Z `;
	}
	return d.trim();
}

// Cette methode permet de poser une main a trois doigts ecartes autour d'un angle (gants du clown, mains de la gomme).
function main(x, y, angle, couleur, r = 12) {
	const doigts = [-40, 0, 40].map((da) => {
		const a = ((angle + da) * Math.PI) / 180;
		return `M ${f(x + Math.cos(a) * r * 0.5)} ${f(y + Math.sin(a) * r * 0.5)} L ${f(x + Math.cos(a) * r * 1.85)} ${f(y + Math.sin(a) * r * 1.85)}`;
	});
	return { plein: [rond(x, y, r)], trait: doigts.map((d) => ({ d, w: r * 0.92 })), art: doigts.map((d) => tube(d, r * 0.92, couleur)).join('') + plat(rond(x, y, r), couleur, 6) };
}

// =========================== LA GOMME : ses deux poses de combat (son repos est la gomme maigre) ===========================
const BLOC = 'M 204 226 L 300 196 C 312 194, 320 202, 320 214 C 310 280, 310 350, 324 420 C 326 438, 316 448, 302 448 L 210 448 C 196 448, 186 438, 188 420 C 204 350, 204 290, 192 246 C 190 236, 196 228, 204 226 Z';
const PIED_G = 'M 0 0 C -2 -15, 15 -17, 21 -9 C 33 -9, 42 -3, 42 6 C 42 10, 38 12, 34 12 L 2 12 C -5 12, -5 2, 0 0 Z';

// Cette methode permet de composer la gomme au combat : « attaque » (dressee, bras en l'air, gueule beante) ou « touche »
// (tassee, sonnee, une eclaboussure de peinture sur le coin).
function gommeCombat(pose, rendu = autocollant) {
	const att = pose === 'attaque';
	const o = outils('trait', [372, 282]);
	const FONCE = TEINTE.rose.dark;
	const C = [];
	const T = att ? 'translate(256 448) scale(1.04 1.12) translate(-256 -448)' : 'translate(256 448) rotate(-9) scale(1.14 0.84) translate(-256 -448)';
	const patte = (d, w = 11) => ({ trait: [{ d, w }], art: o.ligne(d, w) });
	const pied = (x, mx, rot = 0) => ({ tr: tr(x, 476, rot, 1, mx), plein: [PIED_G], art: o.forme(PIED_G, FONCE, 6) });
	const miette = (x, y, rot) => ({ tr: tr(x, y, rot), trait: [{ d: 'M -8 0 C -3 -6, 3 6, 8 0', w: 10 }], art: tube('M -8 0 C -3 -6, 3 6, 8 0', 10, '#ff9cc8') });
	const sale = `<path d="M 262 180 L 340 180 L 340 262 C 316 240, 290 222, 262 208 Z" fill="#737a90" opacity=".5"/>`;
	const plis = o.ligne('M 204 402 C 214 408, 226 408, 236 404 M 308 402 C 298 408, 286 408, 276 404 M 206 422 C 216 428, 226 428, 234 424 M 306 422 C 296 428, 286 428, 278 424', 4);
	if (att) {
		// elle se dresse de toute sa hauteur, les mains en griffes au-dessus de la tete : elle va tout effacer
		C.push(patte('M 228 444 C 214 454, 204 464, 198 476'), patte('M 284 444 C 298 454, 308 464, 314 476'));
		C.push(pied(202, -1, -6), pied(310, 1, 6));
		C.push(patte('M 196 300 C 160 286, 136 252, 128 206', 10), patte('M 320 292 C 356 278, 380 244, 388 198', 10));
		C.push(main(126, 194, 262, FONCE, 14), main(390, 186, -82, FONCE, 14));
		const GUEULE = 'M 200 292 C 228 276, 284 272, 312 282 C 318 352, 300 400, 256 402 C 212 402, 198 354, 200 292 Z';
		const LANGUE_P = 'M 230 384 C 240 362, 276 362, 286 382 C 282 398, 268 402, 256 402 C 244 402, 234 398, 230 384 Z';
		C.push({
			tr: T, plein: [BLOC],
			art: o.corps([BLOC], sale) + o.oeil(230, 248, 25, 232, 256, 6) + o.oeil(286, 238, 19, 286, 246, 5) + o.forme(sourcil(198, 212, 256, 236, 12), ENCRE, 4) + o.forme(sourcil(314, 200, 264, 228, 11), ENCRE, 4) +
				o.forme(GUEULE, ENCRE, 6.5) + o.forme(dents(206, 310, 290, 26, 5), '#fff', 4) + o.forme(LANGUE_P, LANGUE, 5.5) + o.forme(dents(214, 300, 392, -22, 4), '#fff', 4) + plis,
		});
		C.push(miette(120, 120, 20), miette(398, 112, -30), miette(72, 262, 60), miette(440, 250, -50), miette(256, 110, 0));
		C.push(patte('M 84 330 l -34 -8', 7), patte('M 78 372 l -36 6', 7), patte('M 428 322 l 34 -8', 7), patte('M 434 364 l 36 6', 7));
		return rendu(W, H, C, ECH(1.02));
	}
	// touchee : tassee de travers, un oeil en croix, l'autre en spirale, la langue qui pend
	C.push(patte('M 226 446 C 212 454, 200 464, 190 476'), patte('M 290 446 C 304 454, 314 464, 322 476'));
	C.push(pied(194, -1, -10), pied(318, 1, 10));
	C.push(patte('M 178 348 C 150 356, 128 376, 118 404', 10), patte('M 334 330 C 364 334, 388 352, 400 380', 10));
	C.push(main(114, 414, 110, FONCE), main(404, 390, 70, FONCE));
	const LANGUE_P = 'M 252 332 C 262 322, 286 324, 290 338 C 296 366, 290 388, 276 390 C 260 390, 254 362, 252 332 Z';
	C.push({
		tr: T, plein: [BLOC],
		art: o.corps([BLOC], sale) + oeilCroix(230, 268, 22) + oeilSonne(286, 258, 18) + o.ligne('M 204 244 C 218 232, 240 232, 254 242', 7.5) + o.ligne('M 270 232 C 282 222, 298 222, 310 230', 7.5) +
			o.ligne('M 212 322 C 224 310, 236 334, 248 322 C 260 310, 272 334, 284 322 C 292 314, 300 318, 306 324', 7.5) + o.forme(LANGUE_P, LANGUE, 5.5) + o.ligne('M 272 340 L 274 376', 3.5) + plis,
	});
	C.push(eclaboussure(318, 214, 50, 'bleu', 61));
	C.push(gouttes([[352, 262, 0.8], [300, 262, 0.6]], BLEU));
	C.push(etoile(130, 196, 26, 3), etoile(92, 268, 16, 4), etoile(412, 124, 18, 5));
	C.push(miette(150, 470, 20), miette(364, 466, -30), miette(418, 300, 40), miette(96, 330, -20));
	return rendu(W, H, C, ECH(1.06));
}

// =========================== LE CRABE AGRAFEUSE : une galette orange, une pince de bureau ===========================
const ORANGE = TEINTE.orange.base, ORANGE_D = TEINTE.orange.dark;
// l'agrafeuse, charniere a l'origine, bec vers +x : le socle, puis le bras qui se leve
const AG_SOCLE = 'M -6 6 L 150 6 C 162 6, 166 16, 162 26 L 160 34 L -2 34 C -14 34, -16 12, -6 6 Z';
const AG_BRAS = 'M -10 -28 C 30 -46, 100 -48, 148 -38 C 164 -34, 170 -18, 164 -6 L 160 4 L -4 4 C -18 4, -20 -18, -10 -28 Z';
const AG_CHARGEUR = 'M 4 -9 L 161 -9 L 159 4 L 6 4 Z';

// Cette methode permet de poser l'agrafeuse du crabe : sa charniere en (x, y), tournee de « rot », le bras leve de « ouverture » degres.
function agrafeuse(x, y, rot, k, ouverture) {
	const T = tr(x, y, rot, k), w = (n) => f(n / k), bras = `${T} rotate(${-ouverture})`;
	const DENTS = dents(20, 152, 2, 19, 6);
	return [
		{ tr: T, plein: [AG_SOCLE], art: plat(AG_SOCLE, BLEU, w(7)) + `<path d="M 4 27 L 158 27" stroke="${TEINTE.bleu.dark}" stroke-width="${w(7)}" fill="none"/>` + plat('M 100 0 L 140 0 L 140 10 L 100 10 Z', METAL, w(4.5)) + encre(AG_SOCLE, w(7)) },
		{ tr: bras, plein: [DENTS], art: plat(DENTS, '#fff', w(4.5)) },
		{ tr: bras, plein: [AG_BRAS], art: plat(AG_BRAS, BLEU, w(7)) + plat(AG_CHARGEUR, METAL, w(5)) + reflet('M 14 -30 C 50 -38, 96 -38, 132 -32', w(6)) + encre('M 30 -3 l 2 0 M 70 -3 l 2 0 M 110 -3 l 2 0 M 146 -3 l 2 0', w(4.5)) },
		{ tr: T, plein: [rond(0, 0, 15)], art: plat(rond(0, 0, 15), METAL, w(5.5)) + encre('M -6 -6 L 6 6', w(4)) },
	];
}

// Cette methode permet de composer le crabe agrafeuse dans une de ses trois poses.
function crabe(pose, rendu = autocollant) {
	const att = pose === 'attaque', tou = pose === 'touche';
	const C = [];
	const dy = att ? -30 : tou ? 22 : 0;
	const B = tou ? 'translate(256 432) scale(1.1 0.86) translate(-256 -432) translate(0 14)' : `translate(0 ${dy})`;
	const sym = (x) => 512 - x;
	// six pattes en zigzag : les pieds restent au sol, les genoux suivent le corps
	const PATTES = [[[156, 394], [104, 404], [90, 484]], [[140, 368], [78, 366], [50, 468]], [[178, 416], [140, 442], [134, 486]]];
	for (const [a, g, p] of PATTES) {
		for (const m of [false, true]) {
			const X = (x) => (m ? sym(x) : x), ecart = tou ? (m ? 12 : -12) : 0;
			const d = `M ${X(a[0])} ${a[1] + dy} L ${X(g[0]) + ecart} ${g[1] + dy * (tou ? 1.4 : 0.6)} L ${X(p[0]) + ecart * 1.6} ${p[1]}`;
			C.push({ trait: [{ d, w: 15 }], art: tube(d, 15, ORANGE_D) });
		}
	}
	// la petite pince, une pince de crabe ordinaire
	const DOIGT_A = 'M -8 16 C -36 6, -42 -36, -16 -62 C -12 -40, -4 -24, 8 -14 Z', DOIGT_B = 'M 8 16 C 36 4, 36 -30, 18 -50 C 14 -34, 10 -22, 0 -10 Z';
	const pince = (x, y, rot) => ({ tr: tr(x, y, rot, 1.1), plein: [DOIGT_A, DOIGT_B, rond(0, 20, 23)], art: plat(DOIGT_A, ORANGE, 6.5) + plat(DOIGT_B, ORANGE, 6.5) + plat(rond(0, 20, 23), ORANGE, 6.5) + reflet('M -12 12 C -8 6, -2 4, 6 6', 4.5) });
	const bras = (d) => ({ trait: [{ d, w: 22 }], art: tube(d, 22, ORANGE) });
	if (att) { C.push(bras('M 136 318 C 112 300, 96 276, 90 250'), pince(82, 214, -14)); }
	else if (tou) { C.push(bras('M 128 372 C 104 376, 86 386, 74 400'), pince(62, 414, 150)); }
	else { C.push(bras('M 132 348 C 110 340, 92 326, 82 308'), pince(72, 276, -20)); }
	// les yeux au bout de leurs tiges
	const Y = att ? { g: [202, 162, 31], d: [296, 170, 24], pg: [208, 172, 7], pd: [300, 178, 5.5] }
		: tou ? { g: [170, 262, 28], d: [330, 250, 22] }
			: { g: [204, 198, 30], d: [308, 190, 23], pg: [214, 200, 12], pd: [316, 190, 9] };
	const tiges = [`M ${tou ? 216 : 218} ${tou ? 330 : 290 + dy} C ${Y.g[0] + 12} ${Y.g[1] + 60}, ${Y.g[0]} ${Y.g[1] + 44}, ${Y.g[0]} ${Y.g[1] + 20}`, `M ${tou ? 298 : 296} ${tou ? 328 : 288 + dy} C ${Y.d[0] - 10} ${Y.d[1] + 60}, ${Y.d[0]} ${Y.d[1] + 44}, ${Y.d[0]} ${Y.d[1] + 16}`];
	C.push({ trait: tiges.map((d) => ({ d, w: 20 })), art: tiges.map((d) => tube(d, 20, ORANGE)).join('') });
	// la carapace : plus large que haute, deux pointes sur les cotes, le ventre clair
	const CARAPACE = 'M 256 270 C 342 270, 398 306, 402 358 C 404 402, 352 434, 256 434 C 160 434, 108 402, 110 358 C 114 306, 170 270, 256 270 Z';
	const POINTES = ['M 132 320 L 92 296 L 144 296 Z', 'M 380 320 L 420 296 L 368 296 Z'];
	const ventre = `<ellipse cx="256" cy="430" rx="112" ry="34" fill="#ffd6a8" opacity=".92"/>` + reflet('M 150 318 C 172 296, 206 284, 240 282', 8, 0.6) +
		`<g fill="${ORANGE_D}" opacity=".5"><circle cx="346" cy="316" r="9"/><circle cx="366" cy="340" r="6"/><circle cx="330" cy="296" r="5"/></g>`;
	// il s'est agrafe la carapace : deux agrafes en guise de points de suture
	const suture = [[180, 312, -24], [198, 300, -24]].map(([x, y, rot]) => `<g transform="translate(${x} ${y}) rotate(${rot})"><path d="M 0 0 L 22 0" fill="none" stroke="${ENCRE}" stroke-width="9"/><path d="M 0 0 L 22 0" fill="none" stroke="${METAL}" stroke-width="4"/></g>`).join('') + encre('M 172 322 L 214 296', 3.5);
	let face;
	if (att) {
		const GUEULE = 'M 184 346 C 214 362, 298 362, 328 346 C 332 398, 300 422, 256 422 C 212 422, 180 398, 184 346 Z';
		face = plat(GUEULE, ENCRE, 6.5) + plat(dentsArc(190, 322, 349, 11, 20, 7), '#fff', 4) + plat('M 228 418 C 234 398, 278 398, 284 418 C 270 424, 242 424, 228 418 Z', LANGUE, 5) + plat(dentsArc(204, 308, 414, 6, -18, 5), '#fff', 4);
	} else if (tou) {
		face = encre('M 184 366 C 200 348, 216 384, 232 366 C 248 348, 264 384, 280 366 C 296 348, 312 384, 330 362', 8.5) + plat('M 262 372 C 266 402, 302 402, 302 372 C 296 360, 268 360, 262 372 Z', LANGUE, 5.5) + encre('M 282 374 L 283 392', 3.5);
	} else {
		const BOUCHE = 'M 190 356 C 220 370, 292 370, 322 356 C 320 394, 292 410, 256 410 C 220 410, 192 394, 190 356 Z';
		face = plat(BOUCHE, ENCRE, 6.5) + plat(dentsArc(196, 316, 359, 10, 17, 6), '#fff', 4) + plat('M 214 400 L 224 378 L 236 404 Z', '#fff', 4) + plat('M 276 404 L 288 378 L 298 400 Z', '#fff', 4);
	}
	C.push({ tr: B, plein: POINTES, art: POINTES.map((d) => plat(d, '#ffeeb8', 6)).join('') });
	C.push({ tr: B, plein: [CARAPACE], art: colorie([CARAPACE], 'orange', { dessus: ventre }) + suture + face });
	// les globes, poses par-dessus la carapace
	if (tou) {
		C.push({ plein: [rond(...Y.g), rond(...Y.d)], art: oeilCroix(...Y.g) + oeilSonne(...Y.d) });
	} else {
		const sg = att ? sourcil(166, 122, 234, 150, 13) : sourcil(168, 166, 236, 184, 12), sd = att ? sourcil(326, 138, 272, 158, 12) : sourcil(338, 164, 284, 178, 11);
		C.push({ plein: [rond(...Y.g), rond(...Y.d), sg, sd], art: oeil(...Y.g, ...Y.pg) + oeil(...Y.d, ...Y.pd) + plat(sg, ENCRE, 4) + plat(sd, ENCRE, 4) });
	}
	// la grosse pince : une agrafeuse de bureau, dressee comme une pince de crabe
	if (att) {
		C.push(bras('M 384 318 C 404 304, 420 288, 432 270'));
		C.push(...agrafeuse(440, 258, -74, 1.04, 44));
		const vole = (x, y, rot) => ({ tr: tr(x, y, rot, 1.2), trait: [{ d: AGRAFE, w: 8 }], art: encre(AGRAFE, 8) + `<path d="${AGRAFE}" fill="none" stroke="${METAL}" stroke-width="3.5"/>` });
		C.push(vole(326, 66, -30), vole(250, 84, 18), vole(388, 40, 50));
		C.push(trait('M 60 132 l -22 -20', 8), trait('M 44 182 l -30 -6', 8), trait('M 122 118 l -10 -28', 8));
	} else if (tou) {
		C.push(bras('M 388 366 C 404 362, 416 354, 424 342'));
		C.push(...agrafeuse(430, 330, 96, 0.9, 5));
		C.push(eclaboussure(300, 300, 52, 'bleu', 23));
		C.push(gouttes([[334, 350, 0.8], [282, 352, 0.6]], BLEU));
		C.push(etoile(120, 220, 24, 6), etoile(402, 196, 18, 7), etoile(250, 196, 15, 8));
		const tordue = 'M 0 12 L 4 0 L 20 6 L 26 -6';
		C.push({ tr: tr(408, 300, 20, 1.2), trait: [{ d: tordue, w: 8 }], art: encre(tordue, 8) + `<path d="${tordue}" fill="none" stroke="${METAL}" stroke-width="3.5"/>` });
	} else {
		C.push(bras('M 384 346 C 402 340, 416 332, 428 322'));
		C.push(...agrafeuse(436, 314, -78, 1.04, 17));
		C.push(trait('M 356 150 l -22 -14', 7), trait('M 346 190 l -26 0', 7));
	}
	return rendu(W, H, C, ECH(0.86, -8));
}

// =========================== LE BALLON CLOWN : une baudruche a sourire trop large, sa ficelle traine ===========================
const BALLON = 'M 256 70 C 338 70, 394 130, 394 204 C 394 270, 334 322, 274 346 L 238 346 C 178 322, 118 270, 118 204 C 118 130, 174 70, 256 70 Z';
const PALE = { fond: '#b5e4ff', couleur: '#8accf5' };
const losange = (x, y, rx, ry) => `M ${x} ${y - ry} L ${x + rx} ${y} L ${x} ${y + ry} L ${x - rx} ${y} Z`;

// Cette methode permet de composer le ballon clown dans une de ses trois poses.
function clown(pose, rendu = autocollant) {
	const att = pose === 'attaque', tou = pose === 'touche';
	const C = [];
	const T = att ? 'translate(256 346) rotate(6) scale(1.1) translate(-256 -346)' : tou ? 'translate(256 346) rotate(-13) scale(1.08 0.86) translate(-256 -346)' : 'rotate(-4 256 346)';
	// la ficelle : elle pend de la collerette et traine par terre
	const FICELLE = att ? 'M 256 386 C 236 408, 280 424, 258 448 C 244 464, 266 478, 304 476 C 340 474, 362 484, 398 478'
		: tou ? 'M 256 386 C 280 404, 226 420, 250 440 C 274 458, 220 468, 196 474 C 164 482, 136 472, 108 480'
			: 'M 256 386 C 250 410, 214 426, 182 430 C 152 436, 152 462, 192 470 C 242 480, 302 468, 374 478';
	C.push({ trait: [{ d: FICELLE, w: 8 }], art: encre(FICELLE, 6) });
	// deux touffes de cheveux sur les cotes, un chapeau pointu trop petit
	const TOUFFES = [eclat(118, 178, 52, 30, 9, 51, 0.2), eclat(394, 174, 50, 29, 9, 52, 0.5)];
	C.push({ tr: T, plein: TOUFFES, art: TOUFFES.map((d) => plat(d, ORANGE, 6.5)).join('') + encre('M 96 170 l 22 8 M 104 196 l 20 -4 M 416 166 l -22 8 M 410 192 l -20 -4', 4) });
	const CHAPEAU = 'M 222 92 L 262 24 L 302 86 C 276 98, 248 100, 222 92 Z';
	const TC = tou ? `${T} rotate(24 262 90) translate(26 4)` : T;
	C.push({ tr: TC, plein: [CHAPEAU, rond(262, 24, 13)], art: plat(CHAPEAU, JAUNE, 6.5) + `<path d="M 238 68 L 284 62 M 248 48 L 276 44" fill="none" stroke="${ROUGE}" stroke-width="7"/>` + encre(CHAPEAU, 6.5) + plat(rond(262, 24, 13), ROUGE, 5.5) });
	// les bras : deux fils, des gants blancs
	const brasFil = (d) => ({ trait: [{ d, w: 10 }], art: encre(d, 8) });
	if (att) {
		C.push(brasFil('M 214 366 C 170 366, 132 350, 108 322'), brasFil('M 298 366 C 342 366, 380 350, 404 322'));
		C.push(main(100, 308, 232, '#fff', 15), main(412, 308, -52, '#fff', 15));
	} else if (tou) {
		C.push(brasFil('M 214 368 C 180 372, 152 388, 136 412'), brasFil('M 298 368 C 334 366, 364 352, 386 332'));
		C.push(main(130, 422, 120, '#fff', 13), main(394, 324, -40, '#fff', 13));
	} else {
		C.push(brasFil('M 214 368 C 196 378, 186 398, 184 418'), brasFil('M 298 368 C 330 372, 350 390, 358 412'));
		C.push(main(360, 422, 70, '#fff', 13));
	}
	// le ballon et son maquillage
	const brillant = reflet('M 156 160 C 164 124, 190 100, 222 92', 10, 0.75) + `<circle cx="150" cy="188" r="6" fill="#fff" opacity=".75"/>`;
	const joues = `<ellipse cx="160" cy="226" rx="20" ry="13" fill="#ff4f8b" opacity=".5"/><ellipse cx="352" cy="226" rx="20" ry="13" fill="#ff4f8b" opacity=".5"/>`;
	const nez = plat(rond(256, 206, 22), ROUGE, 6) + reflet('M 244 198 C 248 192, 254 190, 260 190', 5, 0.85);
	const maquillage = (xg, yg, xd, yd) => plat(losange(xg, yg, 21, 52), BLEU, 5) + plat(losange(xd, yd, 17, 44), BLEU, 5);
	let face;
	if (att) {
		// la gueule s'ouvre jusqu'aux oreilles : deux rangees de dents pointues
		const GUEULE = 'M 150 222 C 196 246, 316 246, 362 222 C 372 300, 320 336, 256 336 C 192 336, 140 300, 150 222 Z';
		face = maquillage(204, 158, 308, 156) + oeil(204, 158, 31, 206, 166, 5.5) + oeil(308, 156, 24, 308, 164, 4.5) + plat(sourcil(160, 106, 238, 132, 12), ENCRE, 4) + plat(sourcil(352, 108, 280, 130, 11), ENCRE, 4) +
			`<path d="${GUEULE}" fill="${ENCRE}" stroke="${ENCRE}" stroke-width="19"/><path d="${GUEULE}" fill="${ENCRE}" stroke="${ROUGE}" stroke-width="8"/>` +
			plat(dentsArc(160, 352, 229, 16, 26, 9), '#fff', 4) + plat('M 214 326 C 224 298, 288 298, 298 326 C 284 334, 228 334, 214 326 Z', LANGUE, 5) + plat(dentsArc(180, 332, 322, 8, -24, 7), '#fff', 4) + nez;
	} else if (tou) {
		const MOUE = 'M 172 270 C 188 252, 204 286, 220 268 C 236 250, 252 286, 268 268 C 284 250, 300 286, 340 262';
		face = maquillage(204, 162, 306, 160) + oeilCroix(204, 162, 27) + oeilSonne(306, 160, 21) + encre('M 176 112 C 192 102, 218 104, 234 116', 6.5) + encre('M 280 112 C 294 100, 318 100, 334 110', 6.5) +
			`<path d="${MOUE}" fill="none" stroke="${ENCRE}" stroke-width="17"/><path d="${MOUE}" fill="none" stroke="${ROUGE}" stroke-width="7"/>` + nez + joues;
	} else {
		// le sourire trop large, dents serrees, d'une oreille a l'autre
		const SOURIRE = 'M 146 228 C 190 258, 322 258, 366 228 C 362 292, 314 320, 256 320 C 198 320, 150 292, 146 228 Z';
		const DENTS_S = 'M 160 244 C 200 268, 312 268, 352 244 C 348 276, 316 300, 256 300 C 196 300, 164 276, 160 244 Z';
		face = maquillage(206, 164, 306, 160) + oeil(206, 164, 27, 212, 170, 7) + oeil(306, 160, 20, 310, 166, 5.5) + encre('M 178 112 C 194 98, 220 98, 238 112', 6.5) + encre('M 282 108 C 296 96, 318 96, 332 108', 6.5) +
			`<path d="${SOURIRE}" fill="${ENCRE}" stroke="${ENCRE}" stroke-width="19"/><path d="${SOURIRE}" fill="${ENCRE}" stroke="${ROUGE}" stroke-width="8"/>` + plat(DENTS_S, '#fff', 4.5) +
			encre('M 166 264 C 204 286, 308 286, 346 264', 4) + encre('M 190 258 L 192 284 M 212 263 L 214 293 M 234 266 L 235 298 M 256 267 L 256 300 M 278 266 L 277 298 M 300 263 L 298 293 M 322 258 L 320 284', 4) + nez + joues;
	}
	C.push({ tr: T, plein: [BALLON], art: colorie([BALLON], 'bleuClair', { ...PALE, dessus: brillant }) + face });
	// la collerette, par-dessus le noeud du ballon
	const COL = 'M 198 354 L 220 336 L 238 356 L 256 336 L 274 356 L 292 336 L 314 354 L 300 388 L 212 388 Z';
	C.push({ plein: [COL], art: plat(COL, JAUNE, 6.5) + [[228, 368], [256, 372], [284, 368]].map(([x, y]) => `<circle cx="${x}" cy="${y}" r="6" fill="${ROUGE}"/>`).join('') });
	if (att) {
		C.push(trait('M 70 196 l -30 -10', 8), trait('M 66 244 l -34 4', 8), trait('M 444 190 l 30 -12', 8), trait('M 450 238 l 34 2', 8));
	} else if (tou) {
		// il se degonfle : une rustine qui se decolle, l'air qui file
		const RUSTINE = ['M -24 -8 L 24 -8 L 24 8 L -24 8 Z', 'M -8 -24 L 8 -24 L 8 24 L -8 24 Z'];
		C.push({ tr: `${T} translate(352 108) rotate(30)`, plein: RUSTINE, art: RUSTINE.map((d) => plat(d, '#ffe2b8', 4.5)).join('') + `<path d="${RUSTINE[0]}" fill="#ffe2b8"/>` });
		C.push(trait('M 420 84 C 436 76, 440 62, 432 50', 7), trait('M 440 116 C 458 112, 468 98, 466 84', 7), trait('M 396 60 C 404 50, 402 38, 394 30', 7));
		C.push(eclaboussure(178, 124, 46, 'jaune', 37));
		C.push(gouttes([[150, 168, 0.8], [200, 172, 0.6]], JAUNE));
		C.push(etoile(74, 330, 22, 9), etoile(440, 250, 17, 10));
	} else {
		// il tient sa propre ficelle, comme un enfant tient son ballon
		C.push(main(182, 428, 150, '#fff', 13));
		C.push(trait('M 450 150 l 22 -12', 7), trait('M 456 196 l 26 2', 7));
	}
	return rendu(W, H, C, ECH(0.9, 0));
}

// =========================== LE TAILLE-CRAYOSAURE : une tete de taille-crayon sur un petit corps de dinosaure ===========================
const TETE_T = 'M 148 92 L 364 82 C 380 82, 388 90, 388 106 L 392 252 C 392 268, 384 276, 368 276 L 146 280 C 130 280, 122 272, 122 256 L 126 116 C 126 100, 134 92, 148 92 Z';
const LAME = 'M 158 100 L 354 91 L 356 126 L 160 135 Z';
const PATTE_T = 'M -44 12 C -48 -26, 44 -26, 44 12 Z';
const GRIFFES = ['M -36 8 L -26 24 L -16 8 Z', 'M -10 8 L 0 26 L 10 8 Z', 'M 16 8 L 26 24 L 36 8 Z'];

// Cette methode permet de tracer un copeau de crayon : un eventail de bois au bord festonne, lisere de la couleur du crayon.
function copeau(x, y, rot, k, couleur) {
	const FORME = 'M 0 0 L -46 62 C -36 82, -18 80, -12 66 C -4 84, 16 84, 20 68 C 32 82, 50 76, 50 58 Z';
	const LISERE = 'M -44 58 C -36 74, -18 72, -12 58 C -4 76, 16 76, 20 60 C 32 74, 48 68, 48 52';
	return { tr: tr(x, y, rot, k), plein: [FORME], art: plat(FORME, CREME, f(6 / k)) + `<path d="${LISERE}" fill="none" stroke="${couleur}" stroke-width="${f(7 / k)}"/>` + encre('M -2 12 L -22 52 M 2 12 L 4 58 M 6 10 L 30 50', f(3.5 / k)) + encre(FORME, f(6 / k)) };
}

// Cette methode permet de tourner et deplacer un trace droit (le crayon machonne), pour l'ajouter a la silhouette de la tete.
function placerCrayon(d, x, y, rot) {
	const a = (rot * Math.PI) / 180, nb = d.match(/-?\d+(\.\d+)?/g).map(Number);
	let i = 0;
	return d.replace(/-?\d+(\.\d+)?/g, () => { const p = i - (i % 2), X = nb[p], Y = nb[p + 1]; return f(i++ % 2 === 0 ? x + X * Math.cos(a) - Y * Math.sin(a) : y + X * Math.sin(a) + Y * Math.cos(a)); });
}

// Cette methode permet de composer le taille-crayosaure dans une de ses trois poses.
function crayosaure(pose, rendu = autocollant) {
	const att = pose === 'attaque', tou = pose === 'touche';
	const C = [];
	const fonce = { fond: TEINTE.vert.base, couleur: TEINTE.vert.dark };
	// la queue, herissee de mines de crayon
	const Q = att ? [[330, 416], [404, 436], [458, 398], [470, 332], [450, 282]] : tou ? [[330, 424], [392, 456], [440, 452], [468, 420], [470, 384]] : [[330, 420], [400, 448], [454, 424], [472, 366], [458, 318]];
	const QUEUE = ruban(Q, 70, 18);
	const mine = (x, y, rot, k = 1) => ({ tr: tr(x, y, rot, k), plein: ['M -15 0 L 0 -36 L 15 0 Z'], art: plat('M -15 0 L 0 -36 L 15 0 Z', CREME, 6) + `<path d="M -5.5 -23 L 0 -36 L 5.5 -23 Z" fill="${ENCRE}"/>` });
	const [qa, qb, qc] = [Q[1], Q[2], Q[3]];
	C.push(mine(qa[0] + 6, qa[1] + 26, 172, 0.9), mine(qb[0] + 22, qb[1] + 16, 120, 0.9), mine(qc[0] + 24, qc[1] + 4, 84, 0.8));
	C.push({ plein: [QUEUE], art: colorie([QUEUE], 'vert', fonce) });
	// deux grosses pattes griffues
	const patte = (x, rot = 0) => ({ tr: tr(x, 466, rot), plein: [PATTE_T, ...GRIFFES], art: GRIFFES.map((d) => plat(d, '#fff', 4.5)).join('') + plat(PATTE_T, TEINTE.vert.dark, 6.5) });
	C.push(patte(196, tou ? -8 : 0), patte(318, tou ? 8 : 0));
	// le corps, ventre clair a rayures
	const CORPS = 'M 206 262 C 150 296, 128 372, 150 432 C 168 468, 344 468, 362 432 C 384 372, 362 296, 306 262 Z';
	const ventre = `<ellipse cx="256" cy="396" rx="72" ry="66" fill="#fff3a3" opacity=".95"/>`;
	C.push({ plein: [CORPS], art: colorie([CORPS], 'vert', { dessus: ventre }) + encre('M 206 372 C 236 380, 276 380, 306 372 M 200 400 C 234 410, 278 410, 312 400 M 206 428 C 236 436, 276 436, 306 428', 4) });
	// deux bras minuscules, deux griffes chacun
	const bras = (d, x, y, a) => {
		const g = [-24, 24].map((da) => { const r = ((a + da) * Math.PI) / 180; return `M ${x} ${y} L ${f(x + Math.cos(r) * 20)} ${f(y + Math.sin(r) * 20)}`; });
		return { trait: [{ d, w: 21 }, ...g.map((l) => ({ d: l, w: 11 }))], art: g.map((l) => tube(l, 11, '#fff')).join('') + tube(d, 21, TEINTE.vert.base) };
	};
	if (att) { C.push(bras('M 158 326 C 132 312, 112 290, 104 264', 102, 256, 254), bras('M 354 326 C 380 312, 400 290, 408 264', 410, 256, -74)); }
	else if (tou) { C.push(bras('M 158 334 C 132 340, 112 354, 102 374', 98, 382, 118), bras('M 354 334 C 382 334, 404 322, 418 302', 424, 294, -52)); }
	else { C.push(bras('M 158 334 C 138 340, 124 350, 116 364', 112, 372, 116), bras('M 354 334 C 374 340, 388 350, 396 364', 400, 372, 64)); }
	// la tete : un taille-crayon. La lame vissee sur le front, le trou du crayon en guise de gueule, des dents tout autour
	const TH = att ? 'translate(256 276) rotate(-5) scale(1.13) translate(-256 -276)' : tou ? 'translate(256 276) rotate(13) translate(-246 -270)' : 'rotate(-3 256 276)';
	const R = att ? [72, 68] : tou ? [40, 34] : [58, 54];
	const cx = 258, cy = tou ? 214 : 206;
	const TROU = rond(cx, cy, R[0], R[1]);
	const stries = encre('M 138 196 l 0 54 M 150 198 l 0 50 M 376 190 l 0 54 M 364 192 l 0 50', 4);
	const vis = plat(rond(258, 113, 11), '#fff', 4.5) + encre('M 251 108 L 265 118', 4);
	const lame = plat(LAME, METAL, 6) + reflet('M 172 122 L 344 114', 5, 0.9) + `<path d="M 162 131 L 354 122" fill="none" stroke="#8e97ad" stroke-width="4"/>`;
	let yeux;
	if (tou) yeux = oeilCroix(170, 170, 23) + oeilSonne(348, 164, 18);
	else if (att) yeux = oeil(162, 162, 22, 168, 168, 6) + oeil(354, 156, 17, 350, 162, 5) + plat(sourcil(134, 132, 190, 150, 12), ENCRE, 4) + plat(sourcil(380, 126, 330, 146, 11), ENCRE, 4);
	else yeux = oeil(168, 170, 24, 176, 176, 9.5) + oeil(350, 164, 18, 344, 170, 7.5) + plat(sourcil(140, 146, 196, 158, 12), ENCRE, 4) + plat(sourcil(376, 142, 326, 154, 11), ENCRE, 4);
	const crocs = plat(dentsRondes(cx, cy, R[0] - 2, R[1] - 2, tou ? 12 : 20, tou ? 9 : 11, 0.15), '#fff', 4);
	// au repos, il machonne un crayon, gomme au bout : les dents repassent par-dessus
	const CRAYON = ['M 0 -17 L 112 -17 L 112 17 L 0 17 Z', 'M 112 -18 L 132 -18 L 132 18 L 112 18 Z', 'M 132 -17 L 148 -17 C 159 -17, 159 17, 148 17 L 132 17 Z'];
	const crayon = `<g transform="${tr(cx + 6, cy + 4, 40)}">${plat(CRAYON[0], JAUNE, 6)}<path d="M 6 -6 L 110 -6" fill="none" stroke="#fff3a3" stroke-width="7"/><path d="M 6 8 L 110 8" fill="none" stroke="${TEINTE.jaune.dark}" stroke-width="5"/>${plat(CRAYON[1], METAL, 5.5)}${encre('M 118 -16 L 118 16 M 126 -16 L 126 16', 3)}${plat(CRAYON[2], '#ff8fc0', 6)}</g>`;
	const gueule = plat(TROU, ENCRE, 7) + (att || tou ? '' : crayon) + crocs;
	// les copeaux coinces entre les dents
	const copeaux = att ? [copeau(cx - 30, cy + 34, 20, 1.15, ROUGE)] : tou ? [copeau(cx - 6, cy + 16, 8, 0.9, ROUGE)] : [copeau(cx - 30, cy + 26, 26, 1.05, JAUNE)];
	const CRAYON_T = 'M 0 -20 L 150 -20 C 164 -20, 164 20, 150 20 L 0 20 Z';
	C.push({ tr: TH, plein: att || tou ? [TETE_T] : [TETE_T, placerCrayon(CRAYON_T, cx + 6, cy + 4, 40)], art: colorie([TETE_T], 'vert', { dessus: reflet('M 140 150 L 140 118 C 140 110, 146 106, 154 106', 8, 0.6) }) + stries + (tou ? '' : lame + vis) + yeux + gueule });
	for (const c of copeaux) C.push({ ...c, tr: `${TH} ${c.tr}` });
	if (att) {
		// il rugit : les copeaux volent, le sol tremble
		C.push(copeau(84, 96, -30, 0.8, JAUNE), copeau(438, 70, 38, 0.75, ROUGE));
		C.push(trait('M 70 206 l -34 -8', 8), trait('M 74 252 l -36 8', 8), trait('M 442 200 l 34 -10', 8), trait('M 444 246 l 36 6', 8));
		C.push(trait('M 120 486 l -30 0', 7), trait('M 400 486 l 30 0', 7));
	} else if (tou) {
		// la lame a saute : elle pend par un coin, la vis s'envole
		C.push({ tr: `${TH} rotate(24 160 118) translate(-8 6)`, plein: [LAME], art: lame });
		C.push({ tr: tr(408, 64, 20), plein: [rond(0, 0, 13)], art: plat(rond(0, 0, 13), '#fff', 4.5) + encre('M -7 -5 L 7 5', 4) });
		C.push(trait('M 388 92 l -10 12', 6), trait('M 430 90 l 14 -12', 6));
		C.push(eclaboussure(300, 150, 50, 'rouge', 45));
		C.push(gouttes([[330, 198, 0.8], [282, 200, 0.6]], ROUGE));
		C.push(etoile(96, 128, 24, 11), etoile(60, 210, 16, 12), etoile(180, 60, 16, 13));
		C.push({ tr: tr(120, 300, -30), plein: ['M -9 0 L 0 -22 L 9 0 Z'], art: plat('M -9 0 L 0 -22 L 9 0 Z', '#fff', 4.5) });
	} else {
		// il mache : deux petits traits pres de la machoire, un copeau tombe par terre
		C.push(copeau(100, 418, 4, 0.7, ROUGE));
		C.push(trait('M 96 220 l -24 -10', 7), trait('M 92 262 l -26 4', 7));
	}
	return rendu(W, H, C, ECH(0.9, -10));
}

export const MONSTRES = [
	{ nom: 'gomme', anglais: 'Eraser', lieu: 'Downtown', fn: (pose, rendu) => (pose === 'repos' ? gomme('maigre', 'trait') : gommeCombat(pose, rendu)) },
	{ nom: 'crabe', anglais: 'Stapler Crab', lieu: 'The Docks', fn: crabe },
	{ nom: 'clown', anglais: 'Balloon Clown', lieu: 'Haunted Fair', fn: clown },
	{ nom: 'crayosaure', anglais: 'Sharpenosaur', lieu: 'Dino Hill', fn: crayosaure },
];
export const POSES = ['repos', 'attaque', 'touche'];

// Cette methode permet de lister les images des monstres : trois poses par espece, au meme cadrage.
export function images() {
	const out = [];
	for (const m of MONSTRES) {
		for (const pose of POSES) {
			out.push({ groupe: 'monstres', nom: `${m.nom}_${pose}`, W, H, svg: m.fn(pose), studs: [8, 8], famille: m.nom, pose, meta: { role: 'monstre', anglais: m.anglais, lieu: m.lieu } });
		}
	}
	return out;
}
