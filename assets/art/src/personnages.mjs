// Les personnages des lots 4 et 5, en autocollants : Pigeon le videur, Mamie Bombe la graffeuse, et la gomme a dents.
// Pigeon et Mamie : 512 x 640 comme Sket, sol au bas de l'image (y = 616 avant le bord blanc), centres sur x = 256, meme tete
// et meme echelle d'un etat a l'autre. Ce qui leur manque encore est en papier gris cerne de pointilles.
// La gomme : 512 x 512, sol a y = 488, deux corps (maigre, gonflee), chacun en « trait » (rose franc, encre noire : elle se voit
// des sa chute) et en « rempli » (barbouillee des trois peintures) : meme geometrie dans les deux versions, seuls les tons changent.
import { autocollant, feutre, eclat, rond, ruban, f, ENCRE, TEINTE } from './style.mjs';
import { encre, plat, colorie, tube, tr, dents, cicatrice, trombone } from './gribouillis.mjs';
import { LANGUE, METAL, NUIT, goutte, trait } from './collection.mjs';
import { esquisse, osEsquisse } from './sket.mjs';

const W = 512, H = 640, SOL = 616;
const ECH = (k) => ({ tr: `translate(256 ${SOL}) scale(${k}) translate(-256 -${SOL})` });
const col = (ds, teinte, o = {}) => colorie(ds, teinte, { H, ...o });
const ROUGE = TEINTE.rouge.base, JAUNE = TEINTE.jaune.base, BLEU = TEINTE.bleu.base;
const reflet = (d, w = 6, op = 0.65) => `<path d="${d}" fill="none" stroke="#fff" stroke-width="${w}" opacity="${op}"/>`;

// =========================== PIGEON : le videur qui refuse l'entree a tout le monde ===========================
const GRIS = TEINTE.acier, AILE = '#77819d', BEC = TEINTE.orange.base, EMERAUDE = '#17a35a';
const PATTE = 'M -30 0 C -37 -16, -19 -21, -10 -9 C -9 -25, 9 -25, 10 -9 C 19 -21, 37 -16, 30 0 C 34 13, -34 13, -30 0 Z';

// Cette methode permet de fondre plusieurs formes en une seule (un bras : biceps, coude, avant-bras) : un seul contour
// d'encre autour de l'ensemble, aucun trait la ou les formes se recouvrent.
function unis(ds, couleur) {
	return ds.map((d) => `<path d="${d}" fill="${ENCRE}" stroke="${ENCRE}" stroke-width="15"/>`).join('') + ds.map((d) => `<path d="${d}" fill="${couleur}"/>`).join('');
}

// Cette methode permet de tracer un rond entame de morsures : chaque morsure est un petit rond retire du grand, et une
// rangee de morsures voisines laisse des traces de dents. Le centre du grand rond doit rester hors des morsures.
function mordu(cx, cy, r, morsures, n = 240) {
	const pts = [];
	for (let i = 0; i < n; i++) {
		const a = (i / n) * Math.PI * 2, ux = Math.cos(a), uy = Math.sin(a);
		let t = r;
		for (const [bx, by, br] of morsures) {
			const px = bx - cx, py = by - cy, b = px * ux + py * uy, disc = b * b - (px * px + py * py - br * br);
			if (disc > 0 && b - Math.sqrt(disc) > 0) t = Math.min(t, b - Math.sqrt(disc));
		}
		pts.push(`${f(cx + ux * t)} ${f(cy + uy * t)}`);
	}
	return 'M ' + pts.join(' L ') + ' Z';
}

// Penchee en arriere : le menton haut
const PENCHE = 'rotate(-14 262 240)';
const TETE = 'M 262 94 C 306 94, 338 128, 338 170 C 338 212, 306 246, 262 246 C 218 246, 186 212, 186 170 C 186 128, 218 94, 262 94 Z';
const BEC_P = 'M 320 176 C 360 176, 398 196, 416 224 C 384 232, 350 234, 318 226 Z';
const LUNETTES = 'M 222 126 L 350 140 L 344 172 C 314 186, 262 182, 230 166 Z';

// Cette methode permet d'ajouter la tete de Pigeon aux calques C : sur ses epaules, ou seule quand elle s'envole (envol.mjs).
export function teteDePigeon(C) {
	const T = PENCHE;
	// la tete de profil, le menton haut : il ne vous regarde meme pas
	C.push({ tr: T, plein: [BEC_P], art: plat(BEC_P, BEC, 6.5) + encre('M 410 222 C 386 214, 352 208, 328 212 C 318 216, 312 226, 310 240', 4.5) + plat(rond(337, 181, 7.5), '#fff', 4) });
	const oreillette = 'M 212 210 C 200 220, 220 228, 208 240 C 196 252, 216 258, 204 270 L 200 284';
	const SOURCIL = 'M 212 110 C 258 100, 314 114, 358 142 L 354 154 L 220 132 Z';
	C.push({
		tr: T, plein: [TETE, LUNETTES, SOURCIL], trait: [{ d: oreillette, w: 5 }],
		art: col([TETE], 'acier', { dessus: reflet('M 212 134 C 224 112, 248 102, 272 102', 7) }) +
			encre('M 226 140 L 190 150', 8) + plat(LUNETTES, ENCRE, 6) + reflet('M 250 150 L 300 156', 6, 0.9) + reflet('M 314 158 L 328 160', 6, 0.9) + plat(SOURCIL, GRIS.dark, 5.5) +
			encre(oreillette, 4.5) + plat(rond(214, 198, 11), METAL, 5),
	});
	C.push(trait('M 434 158 l 28 -12', 7), trait('M 440 188 l 30 0', 7));
}

// Cette methode permet de composer Pigeon dans un de ses deux etats : « sans_tete » (tete et cou en pointilles) ou « tete ».
function pigeon(etat) {
	const avecTete = etat === 'tete';
	const C = [];
	// la queue en eventail, derriere lui
	const QUEUE = 'M 176 498 L 62 538 L 108 546 L 70 586 L 126 576 L 120 610 L 204 548 Z';
	C.push({ plein: [QUEUE], art: col([QUEUE], 'acier', { fond: GRIS.base, couleur: GRIS.dark }) + encre('M 102 546 L 162 522 M 116 576 L 174 542', 4) });
	// deux pattes courtes, bien ecartees
	for (const x of [204, 308]) {
		const d = `M ${x} 534 L ${x} 592`;
		C.push({ trait: [{ d, w: 24 }], art: tube(d, 24, BEC) + encre(`M ${x - 7} 566 L ${x + 7} 566 M ${x - 7} 578 L ${x + 7} 578`, 3.5) });
		C.push({ tr: tr(x, 601, 0, 1.2), plein: [PATTE], art: plat(PATTE, BEC, 5.5) + encre('M -10 -9 L -9 3 M 10 -9 L 9 3', 3.5) });
	}
	// le torse : un tonneau plus large en haut qu'en bas
	const TORSE = 'M 256 270 C 344 262, 436 296, 442 376 C 448 446, 402 522, 340 548 C 300 562, 212 562, 172 548 C 110 522, 64 446, 70 376 C 76 296, 168 262, 256 270 Z';
	// le plastron irise du pigeon : vert, lisere violet, quelques plumes en chevron
	const plastron = `<path d="M 110 240 C 200 284, 312 284, 402 240 L 410 344 C 330 392, 182 392, 102 344 Z" fill="${EMERAUDE}"/>` +
		`<path d="M 168 318 C 200 330, 232 334, 262 334" fill="none" stroke="${TEINTE.vert.base}" stroke-width="7" opacity=".8"/><path d="M 300 322 C 322 318, 340 312, 356 304" fill="none" stroke="${TEINTE.vert.base}" stroke-width="6" opacity=".8"/>` +
		`<path d="M 102 336 C 182 382, 330 382, 410 336 L 410 366 C 330 412, 182 412, 102 366 Z" fill="${TEINTE.violet.base}"/>`;
	const plumes = encre('M 190 334 l 9 11 l 9 -11 M 238 340 l 9 11 l 9 -11 M 290 336 l 9 11 l 9 -11 M 214 362 l 9 11 l 9 -11 M 266 364 l 9 11 l 9 -11 M 318 358 l 9 11 l 9 -11', 4);
	C.push({ plein: [TORSE], art: col([TORSE], 'gris', { fond: '#e3e7f0', couleur: '#c2c9d8', dessus: plastron + `<ellipse cx="256" cy="520" rx="98" ry="42" fill="#e6eaf3" opacity=".9"/>` }) + plumes });
	const lunettesAuCol = () => {
		// sans tete : ses lunettes attendent, accrochees au col, et l'oreillette pend
		const VERRE = 'M -40 -12 L -3 -9 L -5 12 C -17 19, -33 17, -39 8 Z', VERRE_D = 'M 40 -12 L 3 -9 L 5 12 C 17 19, 33 17, 39 8 Z';
		C.push({ tr: tr(288, 366, 8, 1.8), plein: [VERRE, VERRE_D], trait: [{ d: 'M -38 -10 L -40 -28', w: 5 }],
			art: encre('M -38 -10 L -40 -28', 4) + plat(VERRE, ENCRE, 3.6) + plat(VERRE_D, ENCRE, 3.6) + encre('M -4 -6 L 4 -6', 3.6) + reflet('M -32 -4 L -14 -2 M 12 -2 L 30 -4', 3.2, 0.9) });
		const fil = 'M 204 300 C 190 308, 206 318, 194 328 C 182 338, 196 344, 188 350';
		C.push({ trait: [{ d: fil, w: 5 }], plein: [rond(186, 358, 10)], art: encre(fil, 4.5) + plat(rond(186, 358, 10), METAL, 5) });
	};
	if (!avecTete) lunettesAuCol();
	// les bras croises, en X : le bras droit passe dessous et sa main disparait sous l'aisselle gauche ; le bras gauche passe
	// devant, sa main de plumes posee sur le biceps droit. Les biceps sont plus gros que les avant-bras.
	const TOUFFES = ['M 58 444 L 22 482 L 74 472 Z', 'M 76 468 L 58 508 L 104 486 Z', 'M 454 444 L 490 482 L 438 472 Z', 'M 436 468 L 454 508 L 408 486 Z'];
	C.push({ plein: TOUFFES, art: TOUFFES.map((d) => plat(d, GRIS.dark, 6)).join('') });
	const BRAS_D = [rond(420, 396, 56, 76), rond(412, 462, 30), ruban([[412, 462], [332, 452], [242, 424], [130, 384]], 60, 46)];
	C.push({ plein: BRAS_D, art: unis(BRAS_D, AILE) + reflet('M 394 350 C 402 336, 414 328, 428 326', 6, 0.55) + cicatrice(436, 384, -36, 34) });
	const COEUR = 'M 0 20 C -18 8, -26 -8, -18 -17 C -12 -25, -2 -20, 0 -12 C 2 -20, 12 -25, 18 -17 C 26 -8, 18 8, 0 20 Z';
	const BRAS_G = [rond(92, 396, 56, 76), rond(100, 462, 30), ruban([[100, 462], [180, 452], [270, 424], [356, 388]], 60, 46), rond(356, 388, 23)];
	C.push({ plein: BRAS_G, art: unis(BRAS_G, AILE) + reflet('M 62 352 C 68 338, 80 330, 94 328', 6, 0.55) + encre('M 150 440 l 8 14 M 196 436 l 8 14', 4) +
		`<g transform="translate(84 394) rotate(-12)">${plat(COEUR, TEINTE.rose.base, 4.5)}</g>` });
	const DOIGTS = ['M 352 378 L 404 350', 'M 360 390 L 416 376', 'M 358 402 L 410 402'];
	C.push({ trait: DOIGTS.map((d) => ({ d, w: 22 })), art: DOIGTS.map((d) => tube(d, 22, GRIS.dark)).join('') });
	// le cou, puis le col de chemise et le noeud papillon, qui restent quand la tete manque
	const T = PENCHE;
	const COU = 'M 198 200 C 190 232, 180 260, 166 284 C 220 308, 292 308, 346 284 C 334 260, 330 232, 326 204 Z';
	C.push({ plein: [COU], art: avecTete ? col([COU], 'vert', { fond: TEINTE.vert.base, couleur: EMERAUDE }) : esquisse(COU) });
	const COL_G = 'M 256 292 L 198 264 L 172 300 L 230 322 Z', COL_D = 'M 256 292 L 314 264 L 340 300 L 282 322 Z';
	const NOEUD = ['M 256 306 L 220 285 L 220 329 Z', 'M 256 306 L 292 285 L 292 329 Z', rond(256, 306, 9)];
	C.push({ plein: [COL_G, COL_D, ...NOEUD], art: plat(COL_G, '#fff', 6) + plat(COL_D, '#fff', 6) + NOEUD.map((d) => plat(d, ENCRE, 5)).join('') + reflet('M 228 298 L 240 304 M 284 298 L 272 304', 3.5, 0.9) });
	if (avecTete) {
		teteDePigeon(C);
	} else {
		// sans tete : le dessin n'est pas fini, et la gomme a croque dedans (deux morsures en haut, le bout du bec en moins)
		const CROQUEE = mordu(262, 170, 76, [[292, 104, 29], [326, 124, 29], [200, 122, 27]]);
		const BEC_M = 'M 320 178 C 340 178, 358 184, 372 192 C 362 198, 366 206, 358 210 C 364 216, 358 224, 348 228 C 338 230, 328 229, 318 226 Z';
		C.push({ tr: T, plein: [BEC_M], art: esquisse(BEC_M, 5) });
		C.push({ tr: T, plein: [CROQUEE], art: esquisse(CROQUEE) });
		// les miettes de gomme : c'est elle qui a mange sa tete
		const miette = (x, y, rot) => ({ tr: tr(x, y, rot), trait: [{ d: 'M -9 0 C -4 -6, 4 6, 9 0', w: 11 }], art: tube('M -9 0 C -4 -6, 4 6, 9 0', 11, '#ff9cc8') });
		C.push(miette(300, 96, -20), miette(352, 132, 30), miette(146, 120, 40), miette(404, 190, -30), miette(196, 84, 10));
	}
	return autocollant(W, H, C, ECH(0.96));
}

// =========================== MAMIE BOMBE : la graffeuse qui insulte les gommes ===========================
const PEAU = '#ffd9b3', PEAU_O = '#f7b98c', LILAS = { fond: '#efe6ff', couleur: '#c3aeff' }, BOIS = '#c98a52';
const BASKET = 'M 0 0 C -4 -26, 22 -28, 29 -14 C 50 -14, 66 -6, 66 8 L 66 14 L -6 14 C -8 8, -6 2, 0 0 Z';
const SEMELLE = 'M -8 14 L 68 14 C 72 14, 72 32, 66 32 L -6 32 C -12 32, -12 14, -8 14 Z';
const CORPS_B = 'M -20 -30 L 20 -30 L 20 36 C 20 43, -20 43, -20 36 Z', DOME_B = 'M -20 -30 C -20 -47, 20 -47, 20 -30 Z', BUSE_B = 'M -9 -59 L 9 -59 L 9 -45 L -9 -45 Z';

// Cette methode permet de poser une bombe de peinture (aerosol : buse blanche, dome en metal, corps rouge) ; « manque » la
// laisse en papier gris pointille.
function bombe(x, y, rot, manque, k = 1.3) {
	const base = { tr: tr(x, y, rot, k), plein: [CORPS_B, DOME_B, BUSE_B] };
	if (manque) return { ...base, art: esquisse(BUSE_B, 4.5 / k) + esquisse(DOME_B, 4.5 / k) + esquisse(CORPS_B, 5.5 / k) };
	return { ...base,
		art: plat(BUSE_B, '#fff', 5 / k) + plat(DOME_B, METAL, 5.5 / k) + plat(CORPS_B, ROUGE, 6.5 / k) + `<path d="M -20 -10 L 20 -10 L 20 12 L -20 12 Z" fill="#fff" stroke="${ENCRE}" stroke-width="${f(4 / k)}"/>` +
			plat(eclat(0, 1, 9, 4, 5, 3, -1.57, 0), JAUNE, 3 / k) + reflet('M -12 -24 L -12 30', 4.5, 0.75) };
}

// Cette methode permet de dessiner un verre de lunettes papillon : monture rouge, paupiere fardee, pupille dessous.
function lunette(id, d, paupiere, px, py) {
	return `<path d="${d}" fill="#fff" stroke="${ENCRE}" stroke-width="13"/><clipPath id="${id}"><path d="${d}"/></clipPath>` +
		`<g clip-path="url(#${id})"><circle cx="${px}" cy="${py}" r="9" fill="${ENCRE}"/><circle cx="${f(px - 3)}" cy="${f(py - 3.4)}" r="3.2" fill="#fff"/>` +
		`<path d="${paupiere}" fill="#63cfe0" stroke="${ENCRE}" stroke-width="5"/></g><path d="${d}" fill="none" stroke="${ROUGE}" stroke-width="6"/>`;
}

// Cette methode permet de composer Mamie Bombe dans un de ses deux etats : « un_bras » (le second bras et sa bombe en
// pointilles, elle rale) ou « deux_bras » (elle tague et ricane).
function mamie(etat) {
	const deux = etat === 'deux_bras';
	const C = [];
	// le chignon, traverse par deux aiguilles a tricoter
	const A1 = 'M 196 168 L 322 92', A2 = 'M 300 172 L 224 86', CAPUCHON = 'M 317 84 L 327 100', CHIGNON = rond(256, 134, 37);
	C.push({ trait: [{ d: A1, w: 10 }, { d: A2, w: 10 }, { d: CAPUCHON, w: 13 }], art: tube(A2, 10, METAL) + tube(A1, 10, METAL) + tube(CAPUCHON, 13, ROUGE) });
	C.push({ plein: [CHIGNON], art: col([CHIGNON], 'violet', LILAS) + encre('M 236 120 C 246 112, 262 112, 272 122 M 242 140 C 250 134, 262 134, 270 142', 4) });
	// la canne, rafistolee au ruban adhesif de couleur
	const CANNE = 'M 118 604 L 124 398 C 124 364, 166 364, 164 396', EMBOUT = 'M 106 592 L 130 592 L 132 616 L 104 616 Z';
	const ruban = (y, c) => `<g stroke-linecap="butt">${tube(`M ${f(118 + (604 - y) * 0.029)} ${y} L ${f(118 + (604 - y + 20) * 0.029)} ${y - 20}`, 18, c)}</g>`;
	C.push({ trait: [{ d: CANNE, w: 15 }], plein: [EMBOUT], art: tube(CANNE, 15, BOIS) + ruban(560, ROUGE) + ruban(520, JAUNE) + ruban(480, BLEU) + plat(EMBOUT, ENCRE, 5) });
	// les jambes en bas de contention, et de grosses baskets a semelle
	for (const [x, mx] of [[236, -1], [278, 1]]) {
		const d = `M ${x} 538 L ${x + mx * 2} 584`;
		C.push({ trait: [{ d, w: 17 }], art: tube(d, 17, '#f3cfa6') + encre(`M ${x - 5} 566 l 10 2 M ${x - 5} 575 l 10 2`, 3) });
		C.push({ tr: tr(x - mx * 8, 584, 0, 1, mx), plein: [BASKET, SEMELLE],
			art: plat(SEMELLE, '#fff', 5.5) + plat(BASKET, TEINTE.orange.base, 6) + `<path d="M 34 -11 C 50 -11, 62 -4, 64 6 L 38 6 Z" fill="#fff" stroke="${ENCRE}" stroke-width="4"/>` + encre('M 10 -12 l 12 4 M 9 -4 l 13 4', 3.5) + encre('M 4 23 L 60 23', 3) });
	}
	// la jupe a pois
	const JUPE = 'M 196 430 L 316 430 C 334 470, 344 510, 348 546 C 300 560, 212 560, 164 546 C 168 510, 178 470, 196 430 Z';
	const pois = [[206, 486, JAUNE], [250, 470, '#fff'], [296, 492, JAUNE], [228, 528, '#fff'], [272, 524, JAUNE], [316, 532, '#fff'], [190, 528, JAUNE]].map(([x, y, c]) => `<circle cx="${x}" cy="${y}" r="7" fill="${c}"/>`).join('');
	C.push({ plein: [JUPE], art: plat(JUPE, NUIT) + pois + encre('M 214 452 L 204 540 M 298 452 L 308 540', 3.5) });
	// le sweat a capuche, tache de peinture
	const CAPUCHE = rond(256, 324, 98, 34);
	C.push({ plein: [CAPUCHE], art: col([CAPUCHE], 'vert', { fond: TEINTE.vert.base, couleur: TEINTE.vert.dark }) });
	const CORPS = 'M 256 304 C 318 304, 352 342, 350 396 C 349 434, 332 452, 256 452 C 180 452, 163 434, 162 396 C 160 342, 194 304, 256 304 Z';
	const POCHE = 'M 214 392 L 298 392 L 312 430 L 200 430 Z';
	C.push({ plein: [CORPS], art: col([CORPS], 'vert') + encre(POCHE, 4.5) + encre('M 170 426 C 220 440, 292 440, 342 426', 4) +
		plat(eclat(318, 368, 15, 7, 7, 9, 0.4), ROUGE, 4) + plat(rond(194, 374, 6), JAUNE, 4) + plat(rond(206, 360, 4), JAUNE, 3.5) });
	// le bras a la canne
	const MANCHE_G = 'M 180 356 C 152 364, 134 382, 130 402';
	C.push({ trait: [{ d: MANCHE_G, w: 38 }], plein: [rond(126, 410, 18)], art: tube(MANCHE_G, 38, TEINTE.vert.base) + plat(rond(126, 410, 18), PEAU, 6) + encre('M 118 404 l 0 10 M 126 403 l 0 11 M 134 404 l 0 10', 3.5) });
	// le second bras et sa bombe : en pointilles tant qu'elle ne les a pas retrouves
	const MANCHE_D = 'M 334 356 C 360 356, 378 340, 384 314 C 387 298, 388 286, 389 274', MANCHE_P = 'M 350 352 C 368 346, 380 334, 384 314 C 387 298, 388 286, 389 274';
	const MAIN_D = rond(390, 258, 19);
	if (deux) {
		const NUAGE = eclat(444, 148, 35, 18, 9, 7, 0.2);
		const G = [goutte(432, 184, 0.9), goutte(458, 190, 0.65)];
		C.push({ plein: [NUAGE, ...G], art: plat(NUAGE, ROUGE, 6.5) + G.map((d) => plat(d, ROUGE, 5)).join('') + reflet('M 430 137 C 436 129, 446 127, 454 129', 5, 0.7) });
		C.push({ trait: [{ d: MANCHE_D, w: 38 }], art: tube(MANCHE_D, 38, TEINTE.vert.base) });
		C.push(bombe(399, 226, -10));
		C.push({ plein: [MAIN_D], art: plat(MAIN_D, PEAU, 6) + encre('M 381 252 l 0 11 M 390 251 l 0 12 M 399 252 l 0 11', 3.5) });
		C.push(trait('M 414 98 l 5 -22', 7), trait('M 468 100 l 12 -14', 7));
	} else {
		C.push({ trait: [{ d: MANCHE_P, w: 38 }], art: osEsquisse(MANCHE_P, 38) });
		C.push({ plein: [MAIN_D], art: esquisse(MAIN_D, 5) });
		C.push(bombe(399, 226, -10, true));
	}
	// le foulard de bandit, baisse sous le menton
	const FOULARD = 'M 190 318 C 226 350, 286 350, 322 318 C 318 348, 294 378, 258 398 C 228 378, 196 350, 190 318 Z';
	C.push({ plein: [FOULARD], art: plat(FOULARD, ROUGE) + [[226, 356], [258, 372], [290, 354], [258, 350]].map(([x, y]) => `<circle cx="${x}" cy="${y}" r="5" fill="#fff"/>`).join('') });
	// la tete : la meme sur les deux etats, seule l'humeur change
	const TETE = 'M 256 186 C 306 186, 338 214, 336 254 C 340 266, 342 282, 336 298 C 324 330, 290 342, 256 342 C 222 342, 188 330, 176 298 C 170 282, 172 266, 176 254 C 174 214, 206 186, 256 186 Z';
	const OREILLES = [rond(176, 268, 13), rond(336, 268, 13)];
	const anneau = (x, y) => ({ trait: [{ d: rond(x, y, 15), w: 10 }], art: `<path d="${rond(x, y, 15)}" fill="none" stroke="${ENCRE}" stroke-width="10"/><path d="${rond(x, y, 15)}" fill="none" stroke="${JAUNE}" stroke-width="4"/>` });
	C.push(anneau(170, 298), anneau(342, 298));
	C.push({ plein: OREILLES, art: OREILLES.map((d) => plat(d, PEAU_O, 6)).join('') });
	const VERRE_G = 'M 184 226 L 248 240 C 250 264, 240 282, 220 282 C 202 282, 192 264, 196 246 Z', VERRE_D = 'M 328 226 L 264 240 C 262 264, 272 282, 292 282 C 310 282, 320 264, 316 246 Z';
	const regard = deux ? [[224, 268], [288, 268]] : [[230, 270], [300, 270]];
	const lunettes = lunette('lg', VERRE_G, 'M 176 216 L 256 234 L 254 258 L 180 252 Z', ...regard[0]) + lunette('ld', VERRE_D, 'M 336 216 L 256 234 L 258 258 L 332 252 Z', ...regard[1]) +
		`<path d="M 248 246 C 253 240, 259 240, 264 246" fill="none" stroke="${ENCRE}" stroke-width="11"/><path d="M 248 246 C 253 240, 259 240, 264 246" fill="none" stroke="${ROUGE}" stroke-width="5"/>`;
	const sourcils = deux ? encre('M 188 212 C 204 200, 226 202, 242 216 M 270 216 C 286 202, 308 200, 324 212', 6.5) : encre('M 186 204 L 244 224 M 268 222 C 286 204, 310 200, 328 208', 6.5);
	const bouche = deux
		? plat('M 212 300 C 236 312, 282 310, 304 294 C 304 322, 284 336, 258 336 C 234 336, 214 322, 212 300 Z', ENCRE, 6.5) + plat('M 240 307 L 256 308 L 256 322 L 241 321 Z', '#fff', 4) +
			plat('M 258 324 C 264 314, 290 312, 294 326 C 296 344, 268 350, 258 338 Z', LANGUE, 5.5) + `<path d="M 272 322 L 278 340" fill="none" stroke="#d23f73" stroke-width="3.5"/>`
		: encre('M 220 322 C 238 306, 274 304, 296 316', 7) + plat('M 262 310 L 263 296 L 276 296 L 276 311 Z', '#fff', 4.5) + encre('M 216 314 l 6 12 M 300 308 l -4 12', 4);
	const rides = encre('M 232 204 C 246 200, 266 200, 280 204', 3.5) + encre('M 196 296 c 5 6 5 12 1 18 M 316 296 c -5 6 -5 12 -1 18', 3.5) +
		`<ellipse cx="204" cy="300" rx="15" ry="9" fill="#ff4f8b" opacity=".5"/><ellipse cx="310" cy="298" rx="15" ry="9" fill="#ff4f8b" opacity=".5"/>` + `<circle cx="304" cy="318" r="4" fill="${ENCRE}"/>`;
	C.push({ plein: [TETE, VERRE_G, VERRE_D], art: plat(TETE, PEAU) + rides + lunettes + sourcils + plat(rond(256, 286, 14, 12), PEAU_O, 5.5) + bouche });
	// les cheveux mauves, en boucles serrees tout autour du front
	const BOUCLES = 'M 172 256 C 148 240, 150 204, 176 198 C 168 170, 200 150, 226 164 C 236 144, 276 144, 286 164 C 312 150, 344 170, 336 198 C 362 204, 364 240, 340 256 C 338 226, 314 210, 256 208 C 198 210, 174 226, 172 256 Z';
	C.push({ plein: [BOUCLES], art: col([BOUCLES], 'violet', LILAS) + encre('M 196 190 c 8 -8 18 -6 22 2 M 238 176 c 8 -8 20 -8 26 0 M 288 184 c 8 -8 20 -6 24 4', 4) });
	C.push(trombone(338, 204, 24, 1));
	if (!deux) {
		// elle rale : un gribouillis au-dessus d'elle, et son pied tape
		const RALE = 'M 60 222 C 66 204, 82 204, 80 220 C 78 234, 96 234, 98 218 C 100 202, 116 204, 114 220 C 112 236, 130 234, 134 220';
		C.push(trait(RALE, 7), trait('M 356 588 l 24 -8', 7), trait('M 362 604 l 26 0', 7));
	}
	return autocollant(W, H, C, ECH(0.98));
}

// =========================== LA GOMME : rose, a dents et petites pattes, elle mange les dessins ===========================
const WG = 512, SOLG = 488;
const ECHG = (k) => ({ tr: `translate(256 ${SOLG}) scale(${k}) translate(-256 -${SOLG})` });

// Cette methode permet de barbouiller la gomme des trois peintures du jeu, des pieds a la tete : bleu, jaune, puis rouge. Le bleu
// d'abord : c'est lui qui tranche le plus sur le rose, le premier coup de pinceau se voit donc tout de suite.
// hauts : la hauteur ou finit le bleu, puis le jaune.
function bandes([bleu, jaune]) {
	const vague = (y, couleur) => `<path d="M -20 ${y} C 40 ${y - 16}, 90 ${y + 18}, 150 ${y + 2} C 200 ${y - 12}, 240 ${y + 16}, 290 ${y} C 340 ${y - 16}, 390 ${y + 16}, 440 ${y} C 480 ${y - 12}, 510 ${y + 6}, 540 ${y} L 540 540 L -20 540 Z" fill="${couleur}" stroke="#fff" stroke-width="5"/>`;
	const coups = [];
	for (let y = 170; y < 480; y += 34) coups.push(`M 60 ${y + 22} C 190 ${y + 4}, 330 ${y + 10}, 460 ${y - 14}`);
	return `<rect x="-20" y="-20" width="560" height="560" fill="${ROUGE}"/>` + vague(jaune, JAUNE) + vague(bleu, BLEU) +
		`<path d="${coups.join(' ')}" fill="none" stroke="#fff" stroke-width="4" opacity=".32"/>`;
}

// Cette methode permet d'obtenir les outils de dessin d'une version de la gomme : rose (« trait ») ou barbouillee (« rempli »). Les
// formes et l'encre sont les memes, donc les deux images s'empilent.
export function outils(version, hauts) {
	const R = version === 'rempli';
	const ligne = (d, w = 7.5, extra = '') => `<path d="${d}" fill="none" stroke="${ENCRE}" stroke-width="${w}"${extra}/>`;
	const forme = (d, fill, w = 7.5) => `<path d="${d}" fill="${fill}"/>` + ligne(d, w);
	const corps = (ds, dessus) => feutre(ds, 'rose', { W: WG, H: WG, dessus: (R ? bandes(hauts) : '') + dessus }) + ds.map((d) => ligne(d)).join('');
	const oeil = (x, y, r, px, py, pr) => `<circle cx="${x}" cy="${y}" r="${r}" fill="#fff"/>` + ligne(rond(x, y, r), 5.5) +
		`<circle cx="${px}" cy="${py}" r="${pr}" fill="${ENCRE}"/><circle cx="${f(px - pr * 0.34)}" cy="${f(py - pr * 0.38)}" r="${f(pr * 0.36)}" fill="#fff"/>`;
	const FONCE = TEINTE.rose.dark;
	return { R, ligne, forme, boyau: tube, corps, oeil, PIED: R ? BLEU : FONCE, MAIN: R ? JAUNE : FONCE };
}

const PIED = 'M 0 0 C -2 -15, 15 -17, 21 -9 C 33 -9, 42 -3, 42 6 C 42 10, 38 12, 34 12 L 2 12 C -5 12, -5 2, 0 0 Z';

// Cette methode permet de composer la gomme : corps « maigre » (affamee, gueule ouverte) ou « gonflee » (pleine de peinture
// volee, pres d'eclater), dans la version « trait » ou « rempli ».
export function gomme(corps, version) {
	const o = outils(version, corps === 'maigre' ? [372, 282] : [366, 262]);
	const C = [];
	const pied = (x, mx, rot = 0) => ({ tr: tr(x, 476, rot, 1, mx), plein: [PIED], art: o.forme(PIED, o.PIED, 6) });
	const patte = (d, w = 11) => ({ trait: [{ d, w }], art: o.ligne(d, w) });
	// une main a trois doigts ecartes autour de l'angle donne
	const main = (x, y, angle) => {
		const doigts = [-40, 0, 40].map((da) => {
			const a = ((angle + da) * Math.PI) / 180;
			return `M ${f(x + Math.cos(a) * 6)} ${f(y + Math.sin(a) * 6)} L ${f(x + Math.cos(a) * 22)} ${f(y + Math.sin(a) * 22)}`;
		});
		return { plein: [rond(x, y, 12)], trait: doigts.map((d) => ({ d, w: 11 })), art: doigts.map((d) => o.boyau(d, 11, o.MAIN)).join('') + o.forme(rond(x, y, 12), o.MAIN, 6) };
	};
	const miette = (x, y, rot) => ({ tr: tr(x, y, rot), trait: [{ d: 'M -8 0 C -3 -6, 3 6, 8 0', w: 10 }], art: o.boyau('M -8 0 C -3 -6, 3 6, 8 0', 10, '#ff9cc8') });
	if (corps === 'maigre') {
		// affamee : un bloc de gomme tout en hauteur, la taille creusee, la gueule grande ouverte, les mains en avant
		const BLOC = 'M 204 226 L 300 196 C 312 194, 320 202, 320 214 C 310 280, 310 350, 324 420 C 326 438, 316 448, 302 448 L 210 448 C 196 448, 186 438, 188 420 C 204 350, 204 290, 192 246 C 190 236, 196 228, 204 226 Z';
		C.push(patte('M 232 444 C 228 456, 224 466, 222 476'), patte('M 280 444 C 284 456, 288 466, 290 476'));
		C.push(pied(226, -1), pied(286, 1));
		C.push(patte('M 200 322 C 174 322, 152 310, 140 292', 10), patte('M 316 322 C 342 322, 364 310, 376 292', 10));
		C.push(main(136, 284, 236), main(380, 284, -56));
		const sale = `<path d="M 262 180 L 340 180 L 340 262 C 316 240, 290 222, 262 208 Z" fill="#737a90" opacity=".5"/>`;
		const GUEULE = 'M 204 300 C 230 288, 282 286, 308 294 C 310 334, 296 362, 256 364 C 218 364, 204 336, 204 300 Z';
		const LANGUE_P = 'M 238 350 C 246 334, 274 334, 282 348 C 290 376, 286 402, 268 404 C 250 404, 244 376, 238 350 Z';
		C.push({
			plein: [BLOC],
			art: o.corps([BLOC], sale) + o.oeil(232, 264, 22, 226, 270, 7) + o.oeil(284, 254, 16, 280, 260, 5.5) + o.ligne('M 204 236 L 256 250', 8.5) + o.ligne('M 308 222 L 266 242', 8.5) +
				o.forme(GUEULE, ENCRE, 6.5) + o.forme(dents(210, 304, 296, 22, 5), '#fff', 4) + o.forme(dents(220, 296, 362, -18, 4), '#fff', 4) +
				o.forme(LANGUE_P, LANGUE, 5.5) + o.ligne('M 262 356 L 265 392', 3.5) +
				o.ligne('M 204 402 C 214 408, 226 408, 236 404 M 308 402 C 298 408, 286 408, 276 404 M 206 422 C 216 428, 226 428, 234 424 M 306 422 C 296 428, 286 428, 278 424', 4),
		});
		const BAVE = goutte(300, 366, 0.75);
		C.push({ plein: [BAVE], art: o.forme(BAVE, '#bfe6ff', 4.5) });
		C.push(miette(150, 470, 20), miette(356, 462, -30), miette(376, 480, 10));
		// le ventre qui gargouille
		C.push(patte('M 346 396 C 356 402, 356 414, 346 420', 6.5), patte('M 362 386 C 378 398, 378 418, 362 430', 6.5));
		return autocollant(WG, WG, C, ECHG(1.08));
	}
	// gonflee : un ballon. Le dessus en biseau de la gomme est toujours la, le reste a pris la forme de ce qu'elle a avale
	const BALLON = 'M 172 186 L 306 150 C 330 146, 348 156, 356 172 C 410 200, 440 262, 436 330 C 432 410, 356 464, 256 464 C 156 464, 80 410, 76 330 C 72 262, 104 208, 152 190 C 158 188, 164 187, 172 186 Z';
	C.push(patte('M 212 456 L 206 474'), patte('M 300 456 L 306 474'));
	C.push(pied(210, -1, 6), pied(302, 1, -6));
	C.push(patte('M 88 300 C 70 306, 60 318, 58 332', 10), patte('M 426 292 C 444 298, 454 310, 456 324', 10));
	C.push(main(56, 340, 110), main(458, 332, 70));
	// le ventre tendu laisse voir la peinture volee : trois couches qui clapotent, des bulles
	const HUBLOT = rond(256, 388, 122, 60);
	const peinture = `<clipPath id="hublot"><path d="${HUBLOT}"/></clipPath><g clip-path="url(#hublot)"><rect x="120" y="320" width="280" height="140" fill="${ROUGE}"/>` +
		`<path d="M 120 384 C 160 366, 200 400, 256 384 C 300 370, 350 400, 392 380 L 392 460 L 120 460 Z" fill="${JAUNE}"/>` +
		`<path d="M 120 416 C 170 402, 210 430, 262 414 C 310 402, 350 428, 392 412 L 392 460 L 120 460 Z" fill="${BLEU}"/>` +
		[[206, 366, 8], [294, 360, 5], [332, 398, 6], [186, 406, 4], [246, 430, 5]].map(([x, y, r]) => `<circle cx="${x}" cy="${y}" r="${r}" fill="#fff" opacity=".85"/>`).join('') +
		`<path d="M 156 366 C 186 342, 226 334, 262 336" fill="none" stroke="#fff" stroke-width="7" opacity=".7"/></g>`;
	const sale = `<path d="M 290 130 L 372 130 L 372 214 C 350 190, 322 172, 290 160 Z" fill="#737a90" opacity=".5"/>`;
	const DENTS_S = 'M 188 292 C 230 306, 300 302, 338 280 L 340 306 C 300 328, 230 332, 190 318 Z';
	const BAVURES = [['M 204 318 C 198 334, 198 346, 206 348 C 214 346, 214 334, 210 320 Z', ROUGE], ['M 318 310 C 314 328, 314 344, 323 346 C 332 344, 330 326, 326 308 Z', BLEU], ['M 262 324 C 258 336, 258 344, 264 345 C 270 344, 270 336, 268 324 Z', JAUNE]];
	const RUSTINE = ['M -22 -7 L 22 -7 L 22 7 L -22 7 Z', 'M -7 -22 L 7 -22 L 7 22 L -7 22 Z'];
	C.push({
		plein: [BALLON],
		art: o.corps([BALLON], sale + `<ellipse cx="150" cy="282" rx="24" ry="15" fill="#ff4f8b" opacity="${o.R ? 0 : 0.55}"/><ellipse cx="366" cy="266" rx="22" ry="14" fill="#ff4f8b" opacity="${o.R ? 0 : 0.55}"/>`) +
			peinture + o.ligne(HUBLOT, 5) + o.ligne('M 118 352 l -16 -8 M 112 382 l -18 0 M 394 348 l 16 -8 M 400 378 l 18 0', 4.5) +
			o.oeil(214, 236, 25, 216, 230, 6.5) + o.oeil(292, 220, 19, 294, 215, 5) + o.ligne('M 184 202 C 198 190, 222 190, 238 200', 7.5) + o.ligne('M 270 186 C 284 176, 304 176, 316 186', 7.5) +
			o.forme(DENTS_S, '#fff', 6) + o.ligne('M 214 300 L 215 324 M 240 303 L 241 328 M 266 303 L 266 328 M 292 299 L 292 324 M 316 291 L 317 315', 4) +
			BAVURES.map(([d, c]) => o.forme(d, c, 4.5)).join('') +
			`<g transform="translate(388 238) rotate(28)">${RUSTINE.map((d) => o.forme(d, '#ffe2b8', 4.5)).join('')}<path d="${RUSTINE[0]}" fill="#ffe2b8"/></g>`,
	});
	const SUEUR = [goutte(410, 150, 0.85), goutte(438, 184, 0.6)];
	C.push({ plein: SUEUR, art: SUEUR.map((d) => o.forme(d, '#bfe6ff', 4.5)).join('') });
	C.push(patte('M 100 190 l -24 -16', 7), patte('M 72 236 l -28 -6', 7));
	return autocollant(WG, WG, C, ECHG(0.94));
}

export const PIGEON = [
	{ nom: 'sans_tete', quand: 'avant la quête 5 : la gomme a mangé sa tête' },
	{ nom: 'tete', quand: 'après la quête 5 : sa tête est revenue' },
];
export const MAMIE = [
	{ nom: 'un_bras', quand: 'avant la quête 7 : un seul bras, pas de bombe' },
	{ nom: 'deux_bras', quand: 'après la quête 7 : son bras et sa bombe sont revenus' },
];
export const GOMMES = [
	{ nom: 'maigre', quand: 'à son entrée : elle n\'a encore rien avalé' },
	{ nom: 'gonflee', quand: 'le ventre plein de peinture volée' },
];

// Cette methode permet de lister les images des personnages des lots 4 et 5 : Pigeon et Mamie Bombe (un autocollant par
// etat), puis la gomme (deux corps, chacun en trait et en rempli, au meme cadrage).
export function images() {
	const out = [];
	for (const e of PIGEON) out.push({ groupe: 'personnages', nom: `pigeon_${e.nom}`, W, H, svg: pigeon(e.nom), studs: [6.4, 8], famille: 'pigeon', pose: e.nom, meta: { role: 'quete', quand: e.quand } });
	for (const e of MAMIE) out.push({ groupe: 'personnages', nom: `mamie_${e.nom}`, W, H, svg: mamie(e.nom), studs: [4.8, 6], famille: 'mamie', pose: e.nom, meta: { role: 'quete', quand: e.quand } });
	for (const e of GOMMES) {
		for (const version of ['trait', 'rempli']) {
			out.push({ groupe: 'gommes', nom: `gomme_${e.nom}_${version}`, W: WG, H: WG, svg: gomme(e.nom, version), studs: [3.4, 3.4], famille: 'gomme', pose: e.nom, version, meta: { role: 'gomme', quand: e.quand } });
		}
	}
	return out;
}
