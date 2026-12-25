// Les vivants de la cite du ciel (docs/design/ciel.md) : quatre gribouillis (Vrill, Ouate, Bizou, Flash) et leurs bords de rarete,
// l'aviatrice Loopy, le monstre Kite Bully et le mini-boss Big Grumble (trois poses chacun).
// Tout en autocollants, sol au bas de l'image, centre en largeur. Les gribouillis acceptent un « rendu » : l'autocollant, ou un bord de rarete.
import { autocollant, feutre, blob, eclat, rond, f, ENCRE, TEINTE } from './style.mjs';
import { encre, plat, colorie, oeil, tube, tr, cicatrice, trombone, pinceau, dents } from './gribouillis.mjs';
import { LANGUE, METAL, NUIT, ECH, trait, gant, goutte, flaque, sourcil } from './collection.mjs';
import { membre, main, trace, paupiere, oeilFerme, joue, megaphone } from './collection2.mjs';
import { oeilSonne, oeilCroix, eclaboussure, etoile, gouttes } from './monstres.mjs';
import { bordRarete, MARGE } from './bordure.mjs';

const W = 512, H = 512;
const ROUGE = TEINTE.rouge.base, JAUNE = TEINTE.jaune.base, BLEU = TEINTE.bleu.base, VERT = TEINTE.vert.base, VIOLET = TEINTE.violet.base, ORANGE = TEINTE.orange.base;
const BOIS = '#ffe2b8', EAU = '#8fd0ff';
const reflet = (d, w = 6, op = 0.7) => `<path d="${d}" fill="none" stroke="#fff" stroke-width="${w}" opacity="${op}"/>`;
const ensemble = (T, cs) => cs.map((c) => ({ ...c, tr: `${T} ${c.tr || ''}` }));
const poly = (pts) => 'M ' + pts.map((p) => p.join(' ')).join(' L ') + ' Z';
let _n = 0;

// Cette methode permet de tracer un contour en bosses (laine, nuage) entre des points donnes dans le sens des aiguilles d'une montre ;
// un point peut porter son propre gonflement en troisieme valeur.
export function bosses(pts, k = 0.6) {
	let d = `M ${f(pts[0][0])} ${f(pts[0][1])}`;
	pts.forEach((a, i) => {
		const b = pts[(i + 1) % pts.length], dx = b[0] - a[0], dy = b[1] - a[1], q = a[2] ?? k;
		d += ` C ${f(a[0] + dy * q)} ${f(a[1] - dx * q)}, ${f(b[0] + dy * q)} ${f(b[1] - dx * q)}, ${f(b[0])} ${f(b[1])}`;
	});
	return d + ' Z';
}

// Cette methode permet de tracer un corps courbe dont la largeur varie le long de son axe, et de savoir ou en couper une rayure.
function fuseau(pts, larg, n = 10) {
	const P = (i) => pts[Math.max(0, Math.min(pts.length - 1, i))], S = [];
	for (let s = 0; s < pts.length - 1; s++) for (let j = 0; j < n; j++) {
		const t = j / n, t2 = t * t, t3 = t2 * t, [p0, p1, p2, p3] = [P(s - 1), P(s), P(s + 1), P(s + 2)];
		S.push([0, 1].map((a) => 0.5 * (2 * p1[a] + (-p0[a] + p2[a]) * t + (2 * p0[a] - 5 * p1[a] + 4 * p2[a] - p3[a]) * t2 + (-p0[a] + 3 * p1[a] - 3 * p2[a] + p3[a]) * t3)));
	}
	S.push(pts[pts.length - 1]);
	const E = S.map((p, i) => {
		const a = S[Math.max(0, i - 1)], b = S[Math.min(S.length - 1, i + 1)], l = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1;
		const u = i / n, k = Math.min(larg.length - 2, Math.floor(u)), v = u - k, lisse = v * v * (3 - 2 * v);
		return { p, t: [(b[0] - a[0]) / l, (b[1] - a[1]) / l], w: (larg[k] + (larg[k + 1] - larg[k]) * lisse) / 2 };
	});
	const bord = (e, s, k = 1) => [e.p[0] - e.t[1] * e.w * s * k, e.p[1] + e.t[0] * e.w * s * k];
	const d = 'M ' + [...E.map((e) => bord(e, 1)), ...[...E].reverse().map((e) => bord(e, -1))].map((p) => `${f(p[0])} ${f(p[1])}`).join(' L ') + ' Z';
	const rayure = (u, creux = 0.45) => {
		const e = E[Math.round(u * (E.length - 1))], a = bord(e, 1, 1.15), b = bord(e, -1, 1.15);
		return `M ${f(a[0])} ${f(a[1])} Q ${f(e.p[0] + e.t[0] * e.w * creux * 2)} ${f(e.p[1] + e.t[1] * e.w * creux * 2)} ${f(b[0])} ${f(b[1])}`;
	};
	return { d, rayure };
}

// =========================== VRILL : la toupie qui a le tournis (Peintre) ===========================
// Sa pointe est un foret : c'est elle qui dit le coup, il file droit devant et perce tout ce qu'il croise.
const FORET = 'M 184 372 L 328 372 L 330 388 L 304 402 L 310 416 L 288 428 L 292 442 L 272 454 L 256 494 L 240 456 L 222 444 L 226 430 L 204 418 L 208 404 L 182 390 Z';
const BOL = 'M 100 232 C 104 306, 142 360, 190 382 L 322 382 C 370 360, 408 306, 412 232 Z';
const DOME = 'M 112 216 C 132 164, 190 140, 256 140 C 322 140, 380 164, 400 216 Z';
const JANTE = 'M 86 204 C 140 190, 372 190, 426 204 C 440 210, 440 244, 426 250 C 372 266, 140 266, 86 250 C 72 244, 72 210, 86 204 Z';
// Cette methode permet de monter la toupie debout, pointe en bas, sans son visage : la tige, le foret, le bol, la jante.
function toupie(tourne) {
	// la jante : des chevrons au repos, des traits files quand elle tourne
	const motif = tourne ? '<path d="M 104 220 L 230 216 M 262 238 L 408 232 M 120 242 L 196 246 M 300 214 L 372 216" fill="none" stroke="#fff" stroke-width="9"/>'
		: [128, 192, 256, 320, 384].map((x) => `<path d="M ${x - 14} 200 L ${x + 6} 200 L ${x + 14} 256 L ${x - 6} 258 Z" fill="${ROUGE}"/>`).join('');
	return [
		{ trait: [{ d: 'M 256 150 L 256 92', w: 26 }], plein: [rond(256, 84, 24, 20)], art: tube('M 256 150 L 256 92', 26, METAL) + plat(rond(256, 84, 24, 20), ROUGE, 6.5) + reflet('M 243 80 C 246 74, 252 72, 258 72', 5, 0.85) },
		{ plein: [FORET], art: plat(FORET, METAL, 7) + `<path d="M 300 378 L 322 378 L 256 484 L 262 440 Z" fill="#8e97ad" opacity=".7"/>` + encre('M 184 388 L 304 402 M 206 416 L 288 428 M 224 443 L 272 454', 5.5) + encre(FORET, 7) },
		{ plein: [BOL], art: colorie([BOL], 'bleu') },
		{ plein: [DOME], art: colorie([DOME], 'bleu', { fond: BLEU, couleur: TEINTE.bleu.dark }) + reflet('M 142 192 C 160 172, 188 160, 214 156', 8, 0.65) },
		{ plein: [JANTE], art: plat(JANTE, JAUNE, 7.5) + motif + encre(JANTE, 7.5) },
	];
}
function vrill(pose, rendu = autocollant) {
	const repos = pose === 'repos';
	const C = [];
	if (repos) {
		// il vient de s'arreter : il tangue, une main pour retenir sa tete, l'autre sur son pinceau comme sur une canne
		const T = 'rotate(-11 256 488)';
		const BG = 'M 122 316 C 62 326, 34 282, 62 236', BD = 'M 340 316 C 392 342, 436 332, 460 290';
		C.push(pinceau(462, 250, 90, 212, 'bleu'));
		C.push({ trait: [{ d: BD, w: 24 }], art: tube(BD, 24, BLEU) });
		C.push(...ensemble(T, toupie(false)));
		C.push(...ensemble(T, [{ trait: [{ d: BG, w: 24 }], art: tube(BG, 24, BLEU) }, main(70, 232, 'bleu', 19)]));
		C.push(main(462, 286, 'bleu', 19));
		const vert = (x, y, r) => `<ellipse cx="${x}" cy="${y}" rx="${r}" ry="${f(r * 0.72)}" fill="#a6ec5c" opacity=".85"/>`;
		C.push(...ensemble(T, [{ art: vert(152, 312, 24) + vert(360, 310, 24) +
			oeil(208, 292, 37, 190, 276, 11) + oeil(304, 290, 30, 318, 306, 9) + encre('M 176 334 C 188 344, 210 346, 226 340 M 288 332 C 300 336, 318 334, 330 324', 4.5) +
			plat('M 268 356 C 268 398, 306 400, 302 354 Z', LANGUE, 6) + encre('M 285 362 L 286 382', 3.5) +
			encre('M 208 358 C 220 346, 232 372, 246 358 C 260 346, 272 370, 286 356 C 294 348, 304 350, 312 356', 7.5) },
			trombone(352, 150, 38, 1.15)]));
		// le monde tourne encore autour de sa tete
		C.push(trait('M 74 120 C 60 60, 150 26, 204 44 M 74 120 L 60 98 M 74 120 L 92 100', 8));
		C.push(trait('M 300 60 C 350 60, 392 84, 396 116', 8), etoile(424, 158, 20, 12), etoile(112, 116, 17, 13));
		C.push(trait('M 170 478 C 160 470, 156 462, 156 452', 8), trait('M 346 482 C 356 474, 360 466, 360 456', 8));
	} else {
		// il file a l'horizontale, foret en avant ; le trait qu'il laisse est parfaitement droit
		const T = 'translate(-14 -14) rotate(-90 256 270)';
		C.push(trace('M 16 470 L 392 470', BLEU));
		C.push(pinceau(196, 414, 156, 128, 'bleu'));
		const GERBE = eclat(438, 256, 76, 36, 11, 33, 0.1);
		C.push({ plein: [GERBE], art: plat(GERBE, BLEU, 6.5) });
		C.push(...ensemble(T, toupie(true)));
		const BB = 'M 262 372 C 252 410, 226 424, 200 420';
		C.push({ trait: [{ d: BB, w: 24 }], art: tube(BB, 24, BLEU) }, main(196, 416, 'bleu', 19));
		C.push({ art: oeil(258, 224, 34, 272, 230, 12) + oeil(322, 226, 25, 332, 231, 9) + plat(sourcil(216, 172, 292, 202, 14), ENCRE, 4) + plat(sourcil(356, 184, 304, 204, 12), ENCRE, 4) +
			plat('M 236 278 C 268 286, 306 284, 336 270 C 336 306, 312 326, 284 326 C 256 326, 236 306, 236 278 Z', '#fff', 6.5) + encre('M 260 284 L 262 318 M 285 286 L 285 324 M 310 281 L 308 317 M 238 302 C 262 308, 308 306, 332 296', 4) });
		C.push(...ensemble(T, [trombone(382, 160, 60, 1.1)]));
		C.push(trait('M 26 150 L 74 150', 10), trait('M 12 206 L 52 206', 10), trait('M 22 330 L 74 330', 10), trait('M 14 384 L 100 384', 10));
		const G = [goutte(470, 146, 1), goutte(484, 352, 0.9)];
		C.push({ plein: G, art: G.map((d) => plat(d, BLEU, 5)).join('') });
	}
	return rendu(W, H, C, ECH(repos ? 0.92 : 0.94, repos ? -4 : 0));
}

// =========================== OUATE : le mouton-nuage detrempe (Supporter) ===========================
const PEAU_M = '#4a4168';
const laine = (d, dessus = '') => ({ plein: [d], art: colorie([d], 'violet', { dessus }) });
const boucle = (x, y, r, w = 5) => encre(`M ${x - r} ${y} C ${x - r} ${f(y - r * 1.3)}, ${x + r} ${f(y - r * 1.3)}, ${x + r} ${y} C ${x + r} ${f(y + r * 0.8)}, ${f(x - r * 0.2)} ${f(y + r * 0.8)}, ${f(x - r * 0.1)} ${y}`, w);
function ouate(pose, rendu = autocollant) {
	const repos = pose === 'repos';
	const C = [];
	const OREILLE = 'M 0 0 C 14 -16, 58 -14, 74 12 C 82 28, 60 38, 40 32 C 20 28, 2 18, 0 0 Z';
	const oreille = (x, y, rot, mx) => ({ tr: tr(x, y, rot, 1, mx), plein: [OREILLE], art: plat(OREILLE, PEAU_M, 6.5) + `<path d="M 18 4 C 34 0, 52 6, 60 18 C 48 24, 30 20, 18 4 Z" fill="${LANGUE}"/>` });
	const sabot = (x, y, rot = 0, k = 1) => ({ tr: tr(x, y, rot, k), plein: ['M -22 -14 C -24 -26, 24 -26, 22 -14 L 26 16 L -26 16 Z'], art: plat('M -22 -14 C -24 -26, 24 -26, 22 -14 L 26 16 L -26 16 Z', PEAU_M, 6.5) + encre('M 0 0 L 0 16', 4.5) });
	if (repos) {
		// affalee dans sa flaque, elle s'essore elle-meme ; son megaphone lui sert de chapeau de pluie
		const FL = blob(258, 470, 236, 24, 61, 0.05, 14);
		C.push({ plein: [FL], art: plat(FL, EAU, 6.5) + reflet('M 60 470 C 76 462, 96 462, 110 468 M 402 476 C 420 468, 440 468, 456 474', 5, 0.9) });
		// une touffe tordue comme une serpilliere, a bout de bras, loin du corps pour que sa silhouette se lise
		const M = 'M 312 246 C 344 190, 392 166, 436 170';
		C.push({ trait: [{ d: M, w: 50 }], art: tube(M, 50, VIOLET) + encre('M 330 188 L 362 222 M 356 164 L 382 204 M 386 150 L 404 194', 5.5) });
		C.push(laine(bosses([[424, 140], [462, 130], [488, 158], [480, 196], [444, 206], [416, 178]], 0.55)));
		// la laine pend : grosses bosses molles en haut, meches qui coulent en bas
		const CORPS = bosses([[92, 300, 0.5], [116, 232, 0.5], [180, 196, 0.45], [252, 196, 0.45], [318, 226, 0.5], [352, 290, 0.5], [366, 364, 0.42], [364, 430, 0.75], [306, 442, 0.7], [250, 446, 0.62], [190, 446, 0.7], [130, 442, 0.75], [76, 430, 0.42], [72, 362, 0.5]]);
		C.push(laine(CORPS, reflet('M 122 252 C 134 230, 154 218, 176 214', 8, 0.7)));
		C.push({ art: boucle(318, 262, 13) + boucle(332, 372, 14) + boucle(104, 378, 13) + boucle(300, 418, 11) + cicatrice(104, 318, 74, 30) });
		C.push(sabot(150, 462, 12), sabot(272, 462, -12));
		// la tete : longue, sombre, la frange trempee devant un oeil
		C.push(oreille(152, 274, 152, 1), oreille(284, 274, 28, 1));
		const TETE = 'M 218 222 C 268 222, 290 258, 288 302 C 286 350, 262 408, 218 408 C 174 408, 150 350, 148 302 C 146 258, 168 222, 218 222 Z';
		C.push({ plein: [TETE], art: plat(TETE, PEAU_M, 7.5) + `<ellipse cx="218" cy="372" rx="38" ry="27" fill="#7a6d9e"/>` + oeil(186, 302, 27, 192, 314, 10) + oeil(250, 300, 22, 246, 312, 8) + paupiere(186, 302, 27, 4, '#7a6d9e') + paupiere(250, 300, 22, -5, '#7a6d9e') +
			plat('M 202 350 C 210 344, 226 344, 234 350 C 232 362, 204 362, 202 350 Z', LANGUE, 5) + encre('M 196 388 C 206 376, 230 376, 240 386', 6) });
		const FRANGE = 'M 144 262 C 134 214, 176 190, 218 192 C 266 190, 304 216, 292 262 C 284 280, 272 274, 270 256 C 266 282, 250 284, 244 260 C 238 288, 222 292, 214 264 C 212 306, 186 320, 180 268 C 172 288, 148 286, 144 262 Z';
		C.push(laine(FRANGE));
		C.push({ ...megaphone(132, 94, 62, 1.9) });
		// la patte qui essore
		const PATTE = 'M 340 372 C 408 392, 466 330, 452 236';
		C.push({ trait: [{ d: PATTE, w: 27 }], art: tube(PATTE, 27, PEAU_M) }, sabot(448, 206, -6, 1));
		C.push(trombone(140, 210, -34, 1.1));
		const G = [goutte(218, 414, 0.8), goutte(74, 188, 0.9), goutte(404, 226, 0.9), goutte(396, 284, 1), goutte(490, 230, 0.9), goutte(488, 300, 0.8)];
		C.push({ plein: G, art: G.map((d) => plat(d, EAU, 4.5)).join('') });
	} else {
		// gonflee d'eau, sur la pointe des sabots : elle bele, et le megaphone brumise tout
		const jambe = (x1, x2, y1 = 392, y2 = 462) => { const d = `M ${x1} ${y1} L ${x2} ${y2}`; return { trait: [{ d, w: 26 }], art: tube(d, 26, PEAU_M) }; };
		C.push(jambe(262, 256), sabot(254, 474, 0, 0.86), jambe(400, 412), sabot(414, 474, 0, 0.86));
		const QUEUE = bosses([[432, 262], [466, 246], [492, 274], [474, 306], [438, 306]], 0.55);
		C.push(laine(QUEUE));
		const CORPS = bosses([[196, 296, 0.5], [202, 222, 0.5], [256, 172, 0.5], [326, 156, 0.5], [394, 184, 0.5], [440, 240, 0.5], [450, 310, 0.5], [418, 372, 0.5], [354, 402, 0.5], [282, 402, 0.5], [222, 366, 0.5]]);
		C.push(laine(CORPS, reflet('M 268 176 C 290 158, 318 150, 346 156', 9, 0.7)));
		C.push({ art: boucle(376, 238, 16) + boucle(402, 318, 15) + boucle(318, 350, 15) + boucle(300, 222, 13) + cicatrice(352, 292, 20, 34) });
		C.push(jambe(292, 290, 398, 466), sabot(288, 478), jambe(368, 374, 398, 466), sabot(376, 478));
		// ce qui sort du megaphone : une bouffee de brume, et la pluie fine qui garde tout frais
		const BRUME = bosses([[24, 254], [32, 206], [78, 190], [106, 222], [110, 268], [86, 302], [42, 298]], 0.55);
		C.push({ plein: [BRUME], art: plat(BRUME, '#e4f5ff', 6.5) + boucle(58, 246, 13, 4.5) });
		const G = [[34, 330, 0.9], [72, 344, 1.1], [112, 326, 0.9], [26, 392, 1], [62, 412, 0.9], [100, 392, 1.1], [138, 380, 0.8], [40, 452, 0.8], [88, 452, 1], [130, 440, 0.9]].map((g) => goutte(...g));
		C.push({ plein: G, art: G.map((d) => plat(d, EAU, 4.5)).join('') });
		C.push(oreille(278, 214, 18, 1));
		const TETE = 'M 236 156 C 284 160, 300 206, 286 252 C 272 296, 240 316, 206 306 C 170 296, 154 262, 164 222 C 172 184, 196 154, 236 156 Z';
		C.push({ plein: [TETE], art: plat(TETE, PEAU_M, 7.5) + oeilFerme(206, 218, 18) + oeilFerme(258, 222, 15) + plat('M 178 256 C 200 246, 236 252, 250 264 C 246 292, 216 300, 194 292 C 180 286, 174 270, 178 256 Z', ENCRE, 6) + plat('M 196 286 C 202 268, 228 270, 236 284 C 224 296, 206 296, 196 286 Z', LANGUE, 4) + joue(272, 254, 14) });
		const FRANGE = bosses([[172, 206, 0.4], [178, 160, 0.5], [216, 130, 0.5], [264, 136, 0.5], [296, 172, 0.5], [296, 214, 0.6], [262, 196, 0.6], [228, 186, 0.6], [198, 190, 0.6]]);
		C.push(laine(FRANGE), megaphone(178, 274, 186, 1.2));
		const B = 'M 236 330 C 216 334, 196 324, 184 304';
		C.push({ trait: [{ d: B, w: 26 }], art: tube(B, 26, PEAU_M) }, sabot(182, 298, -34, 0.8));
		C.push(trombone(286, 140, 40, 1.1), trait('M 470 170 l 22 -16', 8), trait('M 444 138 l 12 -22', 8));
	}
	return rendu(W, H, C, ECH(repos ? 0.94 : 0.93, repos ? -8 : 0));
}

// =========================== BIZOU : le moustique pirate, qui embrasse avec sa trompe (Bagarreur) ===========================
// Pas de rayures ni de fourrure : ce n'est pas une abeille. Un corps mince, de longues pattes pliees, un ventre rond plein de peinture.
const AILE_B = 'M 0 0 C -28 -40, -36 -126, 0 -150 C 38 -130, 34 -46, 0 0 Z';
const aileB = (x, y, rot, k = 1, mx = 1) => ({ tr: tr(x, y, rot, k, mx), plein: [AILE_B], art: plat(AILE_B, '#dff3ff', 6.5 / k) + encre('M 0 -22 C 0 -60, 2 -94, 2 -124 M 0 -58 L -16 -92 M 1 -58 L 18 -92', 4 / k) });
const patteB = (d) => ({ trait: [{ d, w: 14 }], art: tube(d, 14, '#6a6188') });
// Cette methode permet de poser son ventre : une outre translucide, ou l'on voit le niveau de la peinture.
function outre(x, y, rx, ry, rot, niveau) {
	const d = blob(x, y, rx, ry, 45, 0.02, 12), id = `cvV${++_n}`, n = y + niveau;
	const NIV = `M ${x - 200} ${n} C ${x - 110} ${n - 16}, ${x - 60} ${n + 16}, ${x} ${n} C ${x + 60} ${n - 16}, ${x + 110} ${n + 14}, ${x + 200} ${n} L ${x + 200} ${y + 200} L ${x - 200} ${y + 200} Z`;
	return { tr: `rotate(${rot} ${x} ${y})`, plein: [d], art: `<clipPath id="${id}"><path d="${d}"/></clipPath><g clip-path="url(#${id})"><path d="${d}" fill="${TEINTE.rouge.light}"/>${plat(NIV, ROUGE, 6)}</g>` + encre(d) +
		plat(rond(x - rx * 0.1, n + ry * 0.4, 7), '#ff8aa0', 3.5) + plat(rond(x + rx * 0.32, n + ry * 0.62, 10), '#ff8aa0', 3.5) + reflet(`M ${f(x + rx * 0.3)} ${f(y - ry * 0.72)} C ${f(x + rx * 0.56)} ${f(y - ry * 0.56)}, ${f(x + rx * 0.72)} ${f(y - ry * 0.3)}, ${f(x + rx * 0.76)} ${f(y - ry * 0.04)}`, 9, 0.9) };
}
// Cette methode permet de monter sa tete, centree sur (0, 0) : le bandana a pois, le bandeau sur l'oeil, les antennes.
function teteBizou(x, y, rot, visage) {
	const TETE = blob(0, 0, 78, 72, 44, 0.02, 12);
	const BANDANA = 'M -80 -10 C -84 -66, -44 -90, 0 -88 C 46 -88, 84 -62, 80 -8 C 44 -34, -42 -36, -80 -10 Z';
	const NOEUD = ['M 70 -28 C 100 -50, 124 -48, 128 -34 C 116 -28, 108 -16, 80 -12 Z', 'M 72 -20 C 102 -16, 116 0, 112 16 C 100 14, 84 4, 70 -6 Z'];
	const ANT = ['M -30 -78 C -44 -112, -70 -120, -84 -104', 'M 24 -80 C 24 -116, 50 -132, 70 -118'];
	const BOUTS = [rond(-86, -100, 11), rond(74, -114, 11)];
	const pois = [[-46, -46], [-12, -64], [28, -48], [54, -34], [-62, -24], [-14, -40], [30, -74]].map(([a, b]) => `<circle cx="${a}" cy="${b}" r="6.5" fill="#fff"/>`).join('');
	const id = `cvB${++_n}`;
	return ensemble(tr(x, y, rot), [
		{ trait: ANT.map((d) => ({ d, w: 9 })), plein: BOUTS, art: ANT.map((d) => encre(d, 9)).join('') + BOUTS.map((d) => plat(d, ROUGE, 6)).join('') },
		{ plein: NOEUD, art: NOEUD.map((d) => plat(d, BLEU, 6.5)).join('') },
		{ plein: [TETE], art: `<g transform="translate(-256 -256)">${colorie([TETE].map((d) => d.replace(/(-?\d+(?:\.\d+)?) (-?\d+(?:\.\d+)?)/g, (_, a, b) => `${f(+a + 256)} ${f(+b + 256)}`)), 'rouge')}</g>` + visage },
		{ plein: [BANDANA], art: plat(BANDANA, BLEU, 7) + `<clipPath id="${id}"><path d="${BANDANA}"/></clipPath><g clip-path="url(#${id})">${pois}</g>` + encre(BANDANA, 7) + plat(rond(76, -20, 11), BLEU, 6) },
	]);
}
const cacheOeil = (x, y) => encre(`M ${x - 92} ${y - 22} L ${x + 50} ${y + 4}`, 6) + plat(`M ${x - 26} ${y - 16} C ${x - 10} ${y - 24}, ${x + 14} ${y - 22}, ${x + 26} ${y - 12} C ${x + 28} ${y + 16}, ${x + 12} ${y + 28}, ${x - 2} ${y + 28} C ${x - 18} ${y + 26}, ${x - 28} ${y + 8}, ${x - 26} ${y - 16} Z`, ENCRE, 4) + reflet(`M ${x - 14} ${y - 6} C ${x - 6} ${y - 11}, ${x + 2} ${y - 11}, ${x + 8} ${y - 9}`, 4, 0.5);
const COEUR = 'M 0 12 C -30 -8, -24 -32, -8 -30 C -2 -30, 0 -24, 0 -20 C 0 -24, 4 -30, 10 -30 C 26 -30, 28 -8, 0 12 Z';
const coeur = (x, y, rot, k) => ({ tr: tr(x, y, rot, k), plein: [COEUR], art: plat(COEUR, LANGUE, 5.5) });
function bizou(pose, rendu = autocollant) {
	const repos = pose === 'repos';
	const C = [];
	if (repos) {
		// plein a craquer, assis sur son ventre, il envoie un baiser du bout de la trompe
		C.push(aileB(300, 268, 22, 1.24), aileB(306, 276, 58, 1.1));
		C.push(patteB('M 296 288 L 440 206 L 486 484'), patteB('M 262 300 L 168 338 L 126 484'));
		C.push(outre(366, 384, 92, 96, -8, -34));
		const THORAX = fuseau([[214, 236], [262, 282], [318, 318]], [52, 66, 40]).d;
		C.push({ plein: [THORAX], art: plat(THORAX, NUIT, 7.5) + reflet('M 250 254 C 264 262, 276 270, 288 282', 6, 0.35) });
		C.push(patteB('M 304 304 L 420 262 L 442 486'), patteB('M 268 308 L 226 372 L 204 486'));
		const TROMPE = 'M 146 196 L 158 232 L 52 296 L 44 284 Z';
		C.push({ plein: [TROMPE], art: plat(TROMPE, METAL, 6.5) + encre('M 128 212 L 138 238 M 108 226 L 116 250', 4.5) });
		const visage = oeilFerme(-34, 8, 20) + encre('M -55 8 l -9 5 M -49 16 l -7 8', 4.5) + cacheOeil(32, 6) + joue(-8, 44, 15) + encre('M 4 50 C 14 58, 28 56, 36 46', 6);
		C.push(...teteBizou(204, 180, -8, visage));
		// la bouche en coeur, tout au bout
		C.push({ plein: [rond(44, 274, 18, 14), rond(56, 302, 17, 13)], art: plat(rond(44, 274, 18, 14), LANGUE, 6) + plat(rond(56, 302, 17, 13), LANGUE, 6) });
		C.push(coeur(66, 206, -14, 1.2), coeur(32, 160, 12, 0.8));
		const BR = 'M 262 292 C 272 330, 290 350, 312 360';
		C.push({ trait: [{ d: BR, w: 22 }], art: tube(BR, 22, NUIT) }, { ...gant(0, 0, 0, 0.72), tr: tr(334, 374, 26, 0.72, -1) });
		C.push(trombone(262, 118, 30, 1.1));
	} else {
		// il pique : cinq trous dans la page, la trompe plantee dans le cinquieme
		const TACHES = [flaque(50, 474, 32, 14, 8, 21), flaque(122, 480, 34, 14, 8, 22), flaque(392, 480, 34, 14, 8, 23), flaque(464, 474, 32, 14, 8, 24), flaque(256, 474, 84, 24, 11, 25)];
		C.push({ plein: TACHES, art: TACHES.map((d) => plat(d, ROUGE, 5.5)).join('') + [[50, 473], [122, 479], [392, 479], [464, 473]].map(([x, y]) => plat(rond(x, y, 8, 5), ENCRE, 2)).join('') });
		for (const d of ['M 56 452 C 66 424, 104 424, 116 456', 'M 132 456 C 150 420, 190 420, 206 452', 'M 398 456 C 410 424, 448 424, 458 452', 'M 306 452 C 322 420, 362 420, 382 456']) C.push({ trait: [{ d, w: 7 }], art: `<path d="${d}" fill="none" stroke="${ENCRE}" stroke-width="7" stroke-dasharray="1 14"/>` });
		C.push(aileB(278, 210, -64, 1.14), aileB(272, 220, -96, 0.94), aileB(306, 214, 78, 1.1));
		C.push(patteB('M 300 196 L 424 210 L 446 330'), patteB('M 276 214 L 166 236 L 142 338'));
		C.push(outre(338, 96, 74, 78, 28, -20));
		const THORAX = fuseau([[262, 268], [284, 206], [312, 150]], [50, 62, 40]).d;
		C.push({ plein: [THORAX], art: plat(THORAX, NUIT, 7.5) });
		const BD = 'M 304 214 C 356 226, 380 268, 398 304', BG = 'M 262 232 C 216 236, 176 272, 154 306';
		C.push(patteB('M 306 182 L 446 146 L 488 250'));
		C.push({ trait: [{ d: BG, w: 22 }, { d: BD, w: 22 }], art: tube(BG, 22, NUIT) + tube(BD, 22, NUIT) }, gant(140, 334, -58, 0.76), { ...gant(0, 0, 0, 0.76), tr: tr(412, 332, 58, 0.76, -1) });
		const TROMPE = 'M 234 338 L 278 338 L 263 474 L 256 486 L 249 474 Z';
		C.push({ plein: [TROMPE], art: plat(TROMPE, METAL, 6.5) + encre('M 238 366 L 274 366 M 242 392 L 270 392', 4.5) });
		const visage = oeil(-32, 8, 25, -26, 18, 9) + plat(sourcil(-64, -30, -10, -10, 11), ENCRE, 4) + cacheOeil(34, 6) + joue(-50, 42, 13) + joue(48, 44, 13) + encre('M -30 42 C -18 56, 12 56, 32 38', 6.5) + encre('M 27 36 L 37 42', 5);
		C.push(...teteBizou(256, 286, 0, visage));
		C.push(trombone(312, 224, 34, 1.1));
	}
	return rendu(W, H, C, ECH(repos ? 0.94 : 0.93, repos ? -4 : 0));
}

// =========================== FLASH : l'eclair en baskets, incapable d'attendre le depart (Peintre) ===========================
const BASKET = 'M 2 -34 C -10 -30, -14 -8, -12 14 L 74 14 C 82 14, 84 -4, 70 -10 C 54 -14, 44 -22, 34 -36 C 24 -28, 12 -28, 2 -34 Z';
// Cette methode permet de poser une grosse basket montante : la cheville en (x, y), la pointe vers la droite ou la gauche (mx = -1).
const basket = (x, y, rot = 0, mx = 1, k = 1) => ({ tr: tr(x, y, rot, k, mx), plein: [BASKET, 'M -14 12 L 78 12 L 76 26 L -12 26 Z'],
	art: plat(BASKET, ROUGE, 6.5) + plat('M 50 -13 C 66 -10, 80 -4, 76 12 L 46 12 C 44 0, 46 -8, 50 -13 Z', '#fff', 5) + plat('M -14 12 L 78 12 L 76 26 L -12 26 Z', '#fff', 6) + encre('M 22 -22 L 36 -16 M 28 -30 L 42 -22', 4.5) });
const jambeF = (d) => ({ trait: [{ d, w: 22 }], art: tube(d, 22, JAUNE) });
function flash(pose, rendu = autocollant) {
	const repos = pose === 'repos';
	const C = [];
	if (repos) {
		// a vos marques : il tremble deja, et ses deux lacets sont noues ensemble
		const CORPS = poly([[34, 246], [292, 96], [276, 208], [482, 150], [196, 414], [206, 326], [48, 376]]);
		C.push(jambeF('M 392 200 C 452 262, 470 330, 420 368 C 398 386, 420 420, 432 440'), basket(434, 462, 0, -1));
		C.push(jambeF('M 300 262 C 368 312, 368 362, 324 384 C 300 398, 312 424, 316 440'), basket(318, 462, 0, -1));
		C.push(pinceau(196, 466, 180, 152, 'jaune'));
		C.push(jambeF('M 164 320 C 188 380, 192 430, 188 456'), main(188, 464, 'jaune', 17), jambeF('M 96 330 C 82 380, 84 420, 92 456'), main(94, 464, 'jaune', 17));
		C.push({ plein: [CORPS], art: colorie([CORPS], 'jaune', { dessus: `<path d="M 482 150 L 196 414 L 200 372 L 420 180 Z" fill="${TEINTE.jaune.dark}" opacity=".5"/>` + reflet('M 70 246 L 236 148', 9, 0.8) }) });
		const LACET = 'M 296 440 C 318 482, 372 492, 408 438';
		C.push({ trait: [{ d: LACET, w: 9 }], art: tube(LACET, 12, '#fff') + plat('M 354 474 C 330 452, 322 474, 354 478 C 384 484, 384 456, 354 474 Z', '#fff', 5) });
		const BANDEAU = poly([[82, 212], [262, 106], [278, 142], [92, 252]]);
		C.push({ plein: [BANDEAU], art: plat(BANDEAU, ROUGE, 6.5) + `<path d="M 92 234 L 268 126" fill="none" stroke="#fff" stroke-width="8"/>` });
		C.push({ art: oeil(132, 258, 30, 122, 264, 6) + oeil(200, 232, 34, 190, 239, 7) +
			plat('M 104 312 C 138 316, 186 300, 224 276 C 232 296, 214 318, 178 330 C 142 342, 108 338, 104 312 Z', '#fff', 6) + encre('M 128 314 L 132 336 M 154 311 L 160 334 M 180 301 L 188 325 M 204 289 L 212 310', 4) + cicatrice(262, 236, 62, 30) });
		C.push(trombone(420, 158, -44, 1.1));
		C.push(trait('M 20 300 C 10 310, 24 320, 14 330', 7), trait('M 360 120 C 374 112, 366 100, 380 92', 7), trait('M 398 112 C 412 104, 404 92, 418 84', 7));
		const G = [goutte(56, 172, 1), goutte(104, 132, 0.8)];
		C.push({ plein: G, art: G.map((d) => plat(d, EAU, 4.5)).join('') });
	} else {
		// parti : le grand ecart en l'air, un zigzag de peinture derriere lui
		const Z = 'M 500 408 L 452 470 L 404 430 L 350 480 L 296 446 L 238 482';
		C.push({ trait: [{ d: Z, w: 30 }], art: `<path d="${Z}" fill="none" stroke="${ENCRE}" stroke-width="30" stroke-linejoin="miter"/><path d="${Z}" fill="none" stroke="${JAUNE}" stroke-width="17" stroke-linejoin="miter"/>` });
		const T = 'translate(4 -34) rotate(-12 256 256)';
		C.push(pinceau(440, 212, 76, 190, 'jaune'));
		C.push(jambeF('M 216 320 C 280 380, 326 340, 366 366'), basket(372, 366, 48, -1, 0.98));
		C.push(jambeF('M 340 190 C 390 186, 426 190, 442 222'), main(444, 230, 'jaune', 17));
		C.push(jambeF('M 216 310 C 158 300, 112 330, 84 372'), basket(82, 386, 14, -1, 0.98));
		C.push(jambeF('M 170 226 C 110 250, 74 224, 84 184'), main(84, 176, 'jaune', 17));
		const CORPS = poly([[306, 34], [118, 262], [226, 278], [178, 446], [416, 208], [310, 192], [424, 52]]);
		C.push(...ensemble(T, [{ plein: [CORPS], art: colorie([CORPS], 'jaune', { dessus: `<path d="M 416 208 L 178 446 L 200 366 L 356 200 Z" fill="${TEINTE.jaune.dark}" opacity=".5"/>` + reflet('M 300 62 L 262 108', 9, 0.8) }) }]));
		C.push(...ensemble(T, [
			{ plein: ['M 356 120 L 448 104 L 424 128 L 456 150 L 354 146 Z'], art: plat('M 356 120 L 448 104 L 424 128 L 456 150 L 354 146 Z', ROUGE, 6) },
			{ plein: [poly([[252, 90], [382, 104], [348, 150], [214, 136]])], art: plat(poly([[252, 90], [382, 104], [348, 150], [214, 136]]), ROUGE, 6.5) + '<path d="M 238 116 L 364 130" fill="none" stroke="#fff" stroke-width="8"/>' },
			{ art: oeil(222, 184, 31, 211, 188, 7) + oeil(288, 188, 27, 277, 192, 6) +
				plat('M 178 232 C 214 240, 270 242, 314 230 C 312 262, 278 276, 240 272 C 204 268, 180 256, 178 232 Z', ENCRE, 6) + plat(dents(188, 306, 239, 13, 6), '#fff', 4) + plat('M 210 264 C 222 248, 262 250, 272 270 C 250 276, 226 274, 210 264 Z', LANGUE, 4) + cicatrice(338, 232, -36, 30) },
			trombone(396, 48, 40, 1.1),
		]));
		C.push(trait('M 470 90 L 420 108', 9), trait('M 494 160 L 452 168', 9), trait('M 120 120 L 146 92', 8), trait('M 90 96 L 108 76', 8));
	}
	return rendu(W, H, C, ECH(repos ? 0.93 : 0.9, repos ? 0 : -4));
}

export const PERSOS = [
	{ nom: 'vrill', fn: vrill, famille: 'Peintre', couleur: 'bleu', rarete: 'feutre' },
	{ nom: 'ouate', fn: ouate, famille: 'Supporter', couleur: 'violet', rarete: 'aquarelle' },
	{ nom: 'bizou', fn: bizou, famille: 'Bagarreur', couleur: 'rouge', rarete: 'aquarelle' },
	{ nom: 'flash', fn: flash, famille: 'Peintre', couleur: 'jaune', rarete: 'neon' },
];

// =========================== LOOPY : une taupe aviatrice dans un avion en papier, morte de peur a trente centimetres du sol ===========================
const HL = 640;
function loopy() {
	const C = [];
	const POIL = { fond: '#a39ac4', couleur: '#7f76a6' }, CUIR = TEINTE.brun.base, NEZ = '#ff8fb0', PATTE = '#ffb3c6';
	const LIGNES = '#7fb4e6';
	// la corde : elle n'a aucune intention de decoller
	const PIQUET = 'M 462 548 L 486 548 L 480 616 L 470 616 Z', CORDE = 'M 404 500 C 420 548, 444 566, 470 566';
	C.push({ trait: [{ d: CORDE, w: 12 }], plein: [PIQUET], art: plat(PIQUET, BOIS, 6) + tube(CORDE, 13, '#e9c98f') + encre('M 462 560 L 484 564 M 462 570 L 484 574', 4.5) });
	// l'aile du fond et l'echarpe
	const AILE_F = 'M 24 452 L 372 344 L 474 372 L 300 462 Z';
	C.push({ plein: [AILE_F], art: plat(AILE_F, '#dfe6f2', 7.5) + `<path d="M 120 430 L 404 354 M 180 432 L 438 363" fill="none" stroke="${LIGNES}" stroke-width="4"/>` + encre(AILE_F, 7.5) });
	const PAN = 'M 330 330 C 372 316, 400 340, 432 318 C 452 306, 470 306, 484 314 L 470 332 L 486 346 C 462 346, 452 362, 426 366 C 396 370, 372 356, 336 368 Z';
	C.push({ plein: [PAN], art: plat(PAN, ROUGE, 7) + encre('M 372 334 C 390 342, 404 346, 420 340', 4.5) });
	// la bouee, par-dessus un petit corps rond
	const CORPS = 'M 256 300 C 316 300, 344 350, 344 410 L 344 470 L 168 470 L 168 410 C 168 350, 196 300, 256 300 Z';
	C.push({ plein: [CORPS], art: colorie([CORPS], 'violet', { ...POIL, H: HL }) });
	const BOUEE = 'M 142 402 C 142 362, 370 362, 370 402 C 370 446, 142 446, 142 402 Z', id = `cvL${++_n}`;
	C.push({ plein: [BOUEE], art: plat(BOUEE, '#fff', 7.5) + `<clipPath id="${id}"><path d="${BOUEE}"/></clipPath><g clip-path="url(#${id})" fill="${ORANGE}"><path d="M 164 350 L 206 350 L 214 450 L 170 450 Z M 236 350 L 278 350 L 278 450 L 236 450 Z M 308 350 L 350 350 L 344 450 L 300 450 Z"/></g>` + encre(BOUEE, 7.5) });
	// le train d'atterrissage : deux boutons sur des trombones
	const roue = (x, y, r) => ({ plein: [rond(x, y, r)], art: plat(rond(x, y, r), ROUGE, 7) + encre(rond(x, y, r * 0.66), 4) + [[-6, -6], [6, -6], [-6, 6], [6, 6]].map(([a, b]) => `<circle cx="${x + a}" cy="${y + b}" r="3.2" fill="${ENCRE}"/>`).join('') });
	const JAMBES = ['M 196 500 L 176 588', 'M 340 540 L 352 588'];
	C.push({ trait: JAMBES.map((d) => ({ d, w: 14 })), art: JAMBES.map((d) => tube(d, 14, METAL)).join('') });
	// la quille, puis l'aile de devant : une copie a grands carreaux, pliee
	const QUILLE = 'M 24 452 L 424 452 L 372 566 Z', AILE = 'M 24 452 L 500 420 L 404 520 Z';
	C.push({ plein: [QUILLE], art: plat(QUILLE, '#cfd9ea', 7.5) + encre('M 250 506 L 286 494 M 300 520 L 344 508', 4) });
	C.push(roue(174, 590, 25), roue(354, 590, 25));
	C.push({ plein: [AILE], art: plat(AILE, '#fff', 7.5) + `<path d="M 150 456 L 470 436 M 196 472 L 454 452 M 260 488 L 438 470 M 330 502 L 420 490" fill="none" stroke="${LIGNES}" stroke-width="4"/><path d="M 118 446 L 144 474" fill="none" stroke="${ROUGE}" stroke-width="5"/>` + encre(AILE, 7.5) +
		'' });
	// deux grosses pattes de fouisseuse, les griffes plantees dans le papier
	const GRIFFE = (x, y) => `M ${x - 7} ${y} L ${x + 7} ${y} L ${x + 1} ${y + 26} Z`;
	const patte = (x, y, rot, mx) => { const P = 'M -40 4 C -46 -30, -20 -44, 6 -42 C 34 -40, 48 -20, 42 6 C 36 18, -34 18, -40 4 Z', g4 = [-28, -9, 10, 29].map((a) => GRIFFE(a, 8));
		return { tr: tr(x, y, rot, 1, mx), plein: [P, ...g4], art: g4.map((d) => plat(d, '#fff', 5)).join('') + plat(P, PATTE, 6.5) + encre('M -18 10 L -18 -6 M 1 12 L 1 -6 M 20 10 L 20 -6', 4.5) }; };
	const BRAS = ['M 190 344 C 150 356, 130 386, 124 420', 'M 322 344 C 368 356, 392 380, 396 410'];
	C.push({ trait: BRAS.map((d) => ({ d, w: 44 })), art: BRAS.map((d) => tube(d, 44, POIL.couleur)).join('') });
	C.push(patte(122, 434, -6, 1), patte(398, 420, 4, -1));
	// le tour de cou, puis la tete : un museau immense, un casque de cuir, des lunettes d'aviateur
	const COL = 'M 172 312 C 200 340, 312 340, 342 310 C 356 326, 352 350, 334 358 C 296 374, 216 374, 180 358 C 162 350, 158 328, 172 312 Z';
	C.push({ plein: [COL], art: plat(COL, ROUGE, 7) + encre('M 196 342 C 226 352, 270 354, 300 346', 4.5) });
	const TETE = 'M 256 88 C 336 88, 378 142, 374 212 C 372 284, 326 332, 256 332 C 186 332, 140 284, 138 212 C 134 142, 176 88, 256 88 Z';
	C.push({ plein: [TETE], art: colorie([TETE], 'violet', { ...POIL, H: HL }) });
	const CASQUE = 'M 130 214 C 122 120, 176 72, 256 72 C 336 72, 390 120, 382 214 C 340 156, 172 156, 130 214 Z', RABATS = ['M 132 196 C 112 220, 104 268, 122 300 C 132 314, 152 306, 158 288 C 164 260, 158 226, 150 204 Z', 'M 380 196 C 400 220, 408 268, 390 300 C 380 314, 360 306, 354 288 C 348 260, 354 226, 362 204 Z'];
	C.push({ plein: [CASQUE, ...RABATS], art: RABATS.map((d) => plat(d, CUIR, 7)).join('') + plat(CASQUE, CUIR, 7.5) + `<path d="M 256 76 L 256 156 M 150 170 C 200 132, 312 132, 362 170" fill="none" stroke="${TEINTE.brun.dark}" stroke-width="6" stroke-dasharray="12 9"/>` + reflet('M 168 130 C 182 108, 204 96, 226 92', 8, 0.55) + plat(rond(130, 286, 6), JAUNE, 4) + plat(rond(382, 286, 6), JAUNE, 4) });
	// les yeux ecarquilles, minuscules pupilles tournees vers le vide
	const VERRES = [rond(202, 196, 50, 48), rond(312, 194, 46, 44)];
	C.push({ plein: VERRES, art: encre('M 128 186 L 156 190 M 358 188 L 384 182', 15) + VERRES.map((d) => `<path d="${d}" fill="#eef8ff" stroke="${ENCRE}" stroke-width="20"/><path d="${d}" fill="#eef8ff" stroke="${JAUNE}" stroke-width="9"/>`).join('') + encre('M 250 188 C 256 182, 262 182, 268 188', 10) +
		`<circle cx="200" cy="218" r="10" fill="${ENCRE}"/><circle cx="310" cy="215" r="8.5" fill="${ENCRE}"/><circle cx="197" cy="214" r="3.4" fill="#fff"/><circle cx="307" cy="212" r="3" fill="#fff"/>` + reflet('M 172 178 C 178 166, 188 160, 200 158', 7, 0.95) + reflet('M 286 176 C 292 164, 302 160, 312 158', 6, 0.95) });
	// le museau : une grosse truffe rose, les dents qui claquent
	const BOUCHE = 'M 196 288 C 214 276, 236 296, 256 284 C 276 296, 298 276, 316 288 C 322 316, 300 326, 256 326 C 212 326, 190 316, 196 288 Z', TRUFFE = 'M 256 226 C 284 226, 304 240, 302 260 C 300 280, 278 288, 256 288 C 234 288, 212 280, 210 260 C 208 240, 228 226, 256 226 Z';
	C.push({ plein: [TRUFFE], art: plat(BOUCHE, '#fff', 6.5) + encre('M 216 286 L 218 322 M 238 290 L 238 325 M 256 288 L 256 326 M 275 290 L 275 325 M 296 286 L 294 322', 4) + plat(TRUFFE, NEZ, 7) + `<ellipse cx="240" cy="266" rx="6" ry="4.5" fill="${ENCRE}"/><ellipse cx="272" cy="266" rx="6" ry="4.5" fill="${ENCRE}"/>` + reflet('M 228 246 C 234 238, 244 235, 254 235', 6, 0.9) + encre('M 190 262 L 170 256 M 190 276 L 172 280 M 322 262 L 342 256 M 322 276 L 340 280', 4) });
	const G = [goutte(98, 126, 1.2), goutte(70, 184, 0.9), goutte(420, 122, 1.1), goutte(448, 184, 0.8)];
	C.push({ plein: G, art: G.map((d) => plat(d, EAU, 5)).join('') });
	C.push(trait('M 34 372 C 22 382, 38 392, 26 404', 7), trait('M 60 348 C 48 358, 64 368, 52 380', 7));
	return autocollant(W, HL, C, { tr: 'translate(256 616) scale(0.96) translate(-256 -616)' });
}
const TETE_LOOPY = [96, 72, 320, 320];

// =========================== KITE BULLY : le cerf-volant voyou, sa queue est un tableau de chasse (monstre) ===========================
const TOILE = { fond: '#6fe6d6', couleur: '#17bfae' }, TOILE_F = { fond: '#17a59d', couleur: '#0c7f83' };
const NOEUD_K = 'M 0 0 C -14 -24, -40 -26, -42 -12 L -42 14 C -40 26, -14 22, 0 0 C 14 -24, 40 -26, 42 -12 L 42 14 C 40 26, 14 22, 0 0 Z';
const noeudK = (x, y, rot, c, k = 1) => ({ tr: tr(x, y, rot, k), plein: [NOEUD_K], art: plat(NOEUD_K, c, 6) + plat(rond(0, 0, 9, 11), c, 5) });
// une chaussette et une casquette, volees a des plus petits que lui
const CHAUSSETTE = 'M -14 -30 L 14 -30 L 14 6 C 30 10, 42 18, 38 30 C 34 38, 6 36, -8 32 C -18 26, -14 6, -14 -30 Z';
const chaussette = (x, y, rot, k = 1) => ({ tr: tr(x, y, rot, k), plein: [CHAUSSETTE], art: plat(CHAUSSETTE, '#fff', 6) + `<path d="M -11 -16 L 11 -16 M -11 -2 L 11 -2" fill="none" stroke="${ROUGE}" stroke-width="7"/>` });
const CASQUETTE = ['M -28 8 C -30 -26, 26 -28, 28 6 Z', 'M -30 6 C -48 4, -60 12, -58 20 L -8 14 Z'];
const casquette = (x, y, rot, k = 1) => ({ tr: tr(x, y, rot, k), plein: CASQUETTE, art: plat(CASQUETTE[1], '#c79600', 5.5) + plat(CASQUETTE[0], JAUNE, 6) + plat(rond(0, -20, 5), ROUGE, 3.5) });
const ficelle = (d) => ({ trait: [{ d, w: 10 }], art: encre(d, 8) });
const baguette = (d) => ({ trait: [{ d, w: 18 }], art: tube(d, 18, '#e9b26a') });
const houppe = (x, y, rot, k = 1) => { const L = ['M -10 6 C -46 -14, -56 -44, -50 -70 C -32 -58, -22 -56, -16 -48 Z', 'M -14 4 C -28 -34, -20 -74, 0 -96 C 18 -72, 24 -34, 14 4 Z', 'M 10 6 C 46 -14, 58 -40, 54 -68 C 36 -58, 24 -56, 16 -48 Z']; return { tr: tr(x, y, rot, k), plein: L, art: [L[0], L[2], L[1]].map((d) => plat(d, ROUGE, 6.5)).join('') }; };
const piece = (x, y, rot) => `<g transform="translate(${x} ${y}) rotate(${rot})">${plat('M -24 -16 L 24 -16 L 24 16 L -24 16 Z', BOIS, 5)}${encre('M -30 -8 l 12 0 M -30 6 l 12 0 M 18 -8 l 12 0 M 18 6 l 12 0', 4)}</g>`;

// Cette methode permet de composer Kite Bully dans une de ses trois poses : « repos », « attaque » ou « touche ».
function kite(pose, rendu = autocollant) {
	const C = [];
	if (pose === 'repos') {
		// il plane en ricanant, un sourcil plus haut que l'autre ; sa queue porte ce qu'il a vole
		C.push(ficelle('M 276 396 C 268 430, 356 408, 366 438 C 372 470, 262 472, 200 460 C 150 450, 112 456, 88 476'));
		C.push(noeudK(330, 420, 12, ROUGE, 0.92), casquette(266, 458, 6, 1.05), chaussette(158, 442, 14, 1), noeudK(92, 474, -24, JAUNE, 0.7));
		const T = 'translate(0 34) rotate(-7 256 210) translate(256 210) scale(0.96) translate(-256 -210)', K = (...cs) => C.push(...ensemble(T, cs));
		K(houppe(256, 56, 0, 0.92), baguette('M 256 60 L 256 26'), baguette('M 84 178 L 428 178'));
		const HG = 'M 256 40 C 214 96, 164 142, 100 178 L 256 186 Z', HD = 'M 256 40 C 298 96, 348 142, 412 178 L 256 186 Z', BG = 'M 100 178 C 158 232, 216 312, 256 388 L 256 180 Z', BD = 'M 412 178 C 354 232, 296 312, 256 388 L 256 180 Z';
		K({ plein: [HG, HD, BG, BD], art: colorie([HG], 'bleu', TOILE) + colorie([BD], 'bleu', TOILE) + colorie([HD], 'bleu', TOILE_F) + colorie([BG], 'bleu', TOILE_F) + reflet('M 146 162 C 180 140, 208 114, 230 88', 8, 0.6) });
		const G = 'M 146 218 C 196 244, 316 244, 368 214 C 348 268, 304 322, 258 326 C 212 324, 168 272, 146 218 Z';
		K({ art: oeil(208, 162, 34, 220, 172, 12) + oeil(304, 160, 27, 312, 169, 10) + plat('M 168 128 L 252 150 L 250 168 L 166 146 Z', ENCRE, 4) + plat('M 276 134 L 336 108 L 342 122 L 280 150 Z', ENCRE, 4) +
			plat(G, ENCRE, 7) + plat('M 158 228 L 178 262 L 196 239 L 216 276 L 236 243 L 256 280 L 276 243 L 296 276 L 314 239 L 334 260 L 354 226 C 310 242, 200 242, 158 228 Z', '#fff', 4.5) + plat('M 236 243 L 256 280 L 276 243 Z', JAUNE, 4.5) + plat('M 216 314 L 232 292 L 246 318 L 262 294 L 276 318 L 292 306 C 276 324, 240 330, 216 314 Z', '#fff', 4.5) + piece(158, 178, -34) });
	} else if (pose === 'attaque') {
		// il pique : la toile s'ouvre en deux le long de la baguette, tout le cerf-volant devient une gueule
		const T = 'translate(-52 40) rotate(26 256 256) translate(256 256) scale(0.88) translate(-256 -256)', K = (...cs) => C.push(...ensemble(T, cs));
		C.push(ficelle('M 300 380 C 380 400, 440 372, 436 322 C 432 276, 482 262, 484 214 C 486 170, 444 156, 460 112'));
		C.push(noeudK(420, 356, -40, ROUGE, 0.92), casquette(452, 272, -24, 1.05), chaussette(482, 196, 200, 0.95), noeudK(460, 108, -70, JAUNE, 0.72));
		const FOND = 'M 82 176 L 430 176 L 360 330 L 256 404 L 152 330 Z';
		K({ plein: [FOND], art: plat(FOND, ENCRE, 7) + plat('M 178 336 C 178 280, 240 264, 262 296 C 288 262, 342 282, 336 334 L 256 396 Z', LANGUE, 6) + encre('M 260 300 L 257 362', 4.5) });
		K(houppe(256, 40, 0, 0.98), baguette('M 256 40 L 256 4'));
		const MACH = 'M 78 262 C 150 296, 206 336, 256 380 C 306 336, 362 296, 434 262 C 380 330, 310 390, 256 440 C 202 390, 132 330, 78 262 Z';
		K({ plein: ['M 104 274 L 114 226 L 146 296 L 164 246 L 190 322 L 214 276 L 236 356 L 256 306 L 276 356 L 298 276 L 322 322 L 348 246 L 366 296 L 398 226 L 408 274 L 256 396 Z'], art: plat('M 104 278 L 114 226 L 146 296 L 164 246 L 190 322 L 214 276 L 236 356 L 256 306 L 276 356 L 298 276 L 322 322 L 348 246 L 366 296 L 398 226 L 408 278 L 256 396 Z', '#fff', 4.5) });
		K({ plein: [MACH], art: colorie([MACH], 'bleu', TOILE) + `<clipPath id="cvK${++_n}"><path d="${MACH}"/></clipPath><g clip-path="url(#cvK${_n})"><rect x="40" y="240" width="216" height="220" fill="${TOILE_F.couleur}"/></g>` + encre('M 256 380 L 256 440', 7) + encre(MACH, 7.5) });
		const HG = 'M 256 22 C 210 84, 154 132, 78 178 L 256 190 Z', HD = 'M 256 22 C 302 84, 358 132, 434 178 L 256 190 Z';
		K({ art: plat('M 88 176 L 116 238 L 142 182 L 168 250 L 198 184 L 226 258 L 256 186 L 286 258 L 314 184 L 344 250 L 370 182 L 396 238 L 424 176 Z', '#fff', 4.5) + plat('M 198 184 L 226 258 L 256 186 Z', JAUNE, 4.5) });
		K(baguette('M 60 180 L 452 180'), { plein: [HG, HD], art: colorie([HG], 'bleu', TOILE) + colorie([HD], 'bleu', TOILE_F) + reflet('M 128 160 C 170 134, 204 102, 230 70', 8, 0.6) + oeil(206, 138, 34, 200, 150, 9) + oeil(304, 138, 28, 296, 149, 7) + plat(sourcil(150, 92, 244, 122, 16), ENCRE, 4) + plat(sourcil(358, 94, 272, 122, 15), ENCRE, 4) + piece(388, 160, 30) });
		C.push(trait('M 392 34 L 372 64', 10), trait('M 414 130 L 390 160', 10), trait('M 210 56 L 190 84', 10));
	} else {
		// la grande baguette a casse net : ses deux bouts se croisent par-dessus lui, et la toile pend
		C.push(ficelle('M 258 432 C 262 470, 214 476, 176 470 C 138 464, 110 474, 78 480'));
		C.push(noeudK(212, 472, 8, ROUGE, 0.86), chaussette(120, 452, 16, 0.9));
		C.push(houppe(252, 150, -4, 0.92));
		const TG = 'M 256 146 C 196 196, 128 256, 66 338 C 96 334, 118 344, 134 366 C 152 346, 176 340, 198 350 C 214 384, 234 414, 258 442 Z', TD = 'M 256 146 C 316 192, 386 246, 448 322 C 418 322, 396 334, 382 356 C 364 338, 340 334, 318 346 C 302 382, 282 414, 258 442 Z';
		C.push({ plein: [TG, TD], art: colorie([TG], 'bleu', TOILE) + colorie([TD], 'bleu', TOILE_F) + reflet('M 128 280 C 156 246, 186 218, 214 196', 8, 0.6) + piece(152, 306, -46) });
		// deux gros morceaux de bois, eclates du bout
		const bois = (d, eclats) => ({ trait: [{ d, w: 26 }], plein: [eclats], art: tube(d, 26, '#e9b26a') + plat(eclats, '#ffe2b8', 6) });
		C.push(bois('M 60 334 L 300 116', 'M 287 113 L 306 70 L 311 89 L 338 54 L 326 97 L 344 92 L 305 131 Z'));
		C.push(bois('M 452 318 L 214 122', 'M 225 117 L 208 76 L 202 95 L 176 60 L 187 103 L 170 98 L 208 136 Z'));
		C.push({ art: oeilCroix(212, 262, 33) + oeilSonne(304, 260, 27) + encre('M 190 326 C 204 310, 218 344, 234 326 C 250 310, 266 344, 282 326 C 296 312, 306 334, 322 322', 8.5) + plat('M 220 330 L 232 354 L 244 328 Z', '#fff', 4.5) + plat('M 268 336 C 266 372, 300 374, 298 328 Z', LANGUE, 6) });
		C.push(eclaboussure(372, 284, 38, 'jaune', 27), gouttes([[392, 372, 0.9]], JAUNE));
		C.push(etoile(68, 196, 26, 6), etoile(444, 190, 24, 7));
	}
	return rendu(W, H, C, ECH(0.94, 0));
}

// =========================== BIG GRUMBLE : l'orage au ventre qui gronde (mini-boss) ===========================
// C'est le nuage gris de l'image d'ambiance de la cite, qui a plu : memes gris, memes volutes, memes yeux vexes, le meme eclair en bas a droite.
const WG = 768, HG = 640, HO = 500, GRIS = '#8d93b8', OMBRE = '#5e6490';
const volute = (x, y, t, w = 5) => encre(`M ${x} ${y} C ${f(x + t * 0.2)} ${f(y - t)}, ${f(x + t * 1.6)} ${f(y - t)}, ${f(x + t * 1.8)} ${y} C ${f(x + t * 1.8)} ${f(y + t * 0.8)}, ${f(x + t * 0.8)} ${f(y + t * 0.8)}, ${f(x + t * 0.8)} ${f(y + t * 0.1)}`, w);
// Cette methode permet de remplir une nuee : gris au feutre, et une ombre qui suit ses bosses par en dessous.
function nuee(d, o = {}) {
	const id = `cvN${++_n}`, haut = o.haut ?? 34;
	return { plein: [d], art: `<clipPath id="${id}"><path d="${d}"/></clipPath><g clip-path="url(#${id})"><path d="${d}" fill="${o.ombre || OMBRE}"/><g transform="translate(-5 ${-haut})">${feutre([d], 'gris', { W: WG, H: HG, fond: '#a9aed0', couleur: o.teinte || GRIS })}</g></g>` + encre(d, 8.5) };
}
const ECLAIR = 'M -22 -64 L 30 -64 L 8 -18 L 38 -20 L -30 74 L -10 12 L -40 14 Z';
const eclair = (x, y, rot, k = 1, mx = 1) => ({ tr: tr(x, y, rot, k, mx), plein: [ECLAIR], art: plat(ECLAIR, JAUNE, 7.5 / k) + `<path d="M -10 -52 L 8 -52 L -8 -12" fill="none" stroke="#fff" stroke-width="${f(6 / k)}" opacity=".8"/>` });
const pluie = (liste, L = 34) => { const D = liste.map(([x, y]) => `M ${x} ${y} l ${f(-L * 0.35)} ${L}`); return { trait: D.map((d) => ({ d, w: 9 })), art: D.map((d) => `<path d="${d}" fill="none" stroke="#5f7fd0" stroke-width="9"/>`).join('') }; };
// Cette methode permet de composer Big Grumble dans une de ses trois poses : « repos », « attaque » ou « touche » ; et, avant qu'il se pose sur la page,
// en orage au-dessus de la route : « guet » (il cherche qui passe) et « tonne » (quelqu'un est dessous). Sans jambes : la pluie est au jeu.
function grumble(pose, rendu = autocollant) {
	const C = [];
	// ses jambes sont deux eclairs plantes dans le sol
	const jambe = (x, mx, d) => ({ tr: tr(x, 0, 0, 1, mx), plein: [d], art: plat(d, JAUNE, 8) });
	const JAMBE = 'M -34 440 L 38 440 L 14 508 L 46 510 L -28 612 L -8 540 L -44 540 Z';
	const VENTRE = bosses([[58, 344, 0.55], [86, 254, 0.5], [172, 200, 0.45], [262, 164, 0.55], [384, 150, 0.45], [486, 156, 0.5], [592, 196, 0.45], [680, 252, 0.5], [708, 344, 0.55], [654, 420, 0.5], [566, 458, 0.5], [466, 478, 0.45], [372, 480, 0.5], [276, 474, 0.45], [186, 454, 0.5], [104, 412, 0.5]]);
	if (pose === 'guet' || pose === 'tonne') {
		const noir = pose === 'tonne' ? { teinte: '#767ca6', ombre: '#4a4f78' } : {};
		if (pose === 'tonne') C.push(eclair(282, 500, 8, 1.15, -1), eclair(500, 500, -8, 1.15));
		C.push(nuee(VENTRE, noir));
		C.push({ art: volute(150, 256, 20) + volute(566, 236, 24) + volute(616, 306, 17) + volute(372, 186, 17) });
		if (pose === 'guet') {
			// les yeux au sol, penche sur la route, les poings au bord comme a une fenetre
			C.push({ art: plat('M 208 236 L 330 268 L 325 292 L 203 260 Z', ENCRE, 5) + plat('M 526 224 L 414 264 L 420 287 L 532 248 Z', ENCRE, 5) + oeil(276, 316, 42, 292, 338, 17) + oeil(466, 312, 36, 452, 332, 15) + encre('M 334 402 C 354 380, 398 380, 418 400', 11) + encre('M 322 408 L 334 396 M 418 394 L 430 406', 7) });
			for (const mx of [1, -1]) C.push({ ...nuee(bosses([[150, 420, 0.5], [190, 404, 0.5], [232, 420, 0.6], [244, 456, 0.6], [212, 482, 0.5], [170, 482, 0.5], [138, 456, 0.6]], 0.5), { haut: 14 }), ...(mx < 0 ? { tr: `translate(${WG} 0) scale(-1 1)` } : {}) });
		} else {
			const GUEULE = 'M 214 336 C 290 362, 476 362, 552 332 C 562 412, 496 456, 384 456 C 272 456, 206 414, 214 336 Z', id = `cvG${++_n}`;
			C.push({ art: plat('M 206 206 L 336 254 L 330 280 L 200 234 Z', ENCRE, 5) + plat('M 560 202 L 430 252 L 437 278 L 568 230 Z', ENCRE, 5) + oeil(282, 290, 38, 290, 304, 10) + oeil(478, 288, 33, 470, 302, 9) +
				plat(GUEULE, ENCRE, 9) + `<clipPath id="${id}"><path d="${GUEULE}"/></clipPath><g clip-path="url(#${id})">${plat('M 290 470 C 296 410, 374 402, 388 428 C 404 400, 478 410, 482 470 Z', LANGUE, 7)}` +
				plat('M 206 326 L 250 396 L 272 350 L 312 402 L 338 356 L 384 412 L 428 356 L 456 402 L 494 350 L 518 394 L 562 322 Z', JAUNE, 6.5) + '</g>' + encre(GUEULE, 9) });
		}
	} else if (pose === 'repos') {
		// il boude, une main sur son ventre qui gargouille
		C.push(pluie([[250, 490], [300, 520], [350, 500], [400, 524], [200, 470], [270, 560], [380, 566], [540, 480], [590, 470]]));
		C.push(jambe(300, -1, JAMBE), jambe(462, 1, JAMBE));
		C.push(nuee(VENTRE));
		C.push({ art: volute(150, 256, 20) + volute(566, 236, 24) + volute(616, 306, 17) + volute(372, 186, 17) });
		// le ventre qui gronde
		C.push({ art: encre('M 380 424 l 16 -15 l 14 20 l 16 -19 l 14 19 l 16 -17', 8) + encre('M 388 454 l 13 -11 l 12 15 l 13 -15 l 13 13', 7) });
		C.push({ art: plat('M 214 208 L 330 254 L 326 278 L 208 232 Z', ENCRE, 5) + plat('M 520 196 L 414 250 L 420 273 L 528 220 Z', ENCRE, 5) + oeil(278, 294, 42, 266, 304, 17) + oeil(466, 290, 36, 452, 300, 15) + encre('M 322 370 C 346 334, 412 334, 438 366', 11) + encre('M 308 378 L 322 364 M 438 360 L 452 374', 7) });
		// deux bras de nuage : l'un sur le ventre, l'autre serre un eclair
		const BG = bosses([[74, 366, 0.4], [130, 364, 0.35], [192, 392, 0.35], [252, 410, 0.45], [308, 408, 0.6], [344, 438, 0.7], [314, 472, 0.6], [252, 476, 0.35], [180, 460, 0.35], [108, 428, 0.4]], 0.5);
		C.push(nuee(BG, { haut: 16 }));
		C.push(eclair(676, 486, -14, 1.4));
		const BD = bosses([[592, 342, 0.4], [650, 346, 0.4], [698, 376, 0.6], [712, 420, 0.6], [672, 446, 0.6], [628, 424, 0.4], [586, 394, 0.4]], 0.5);
		C.push(nuee(BD, { haut: 16 }));
		C.push(trait('M 78 178 l -24 -20', 10), trait('M 120 140 l -14 -26', 10), trait('M 690 176 l 24 -20', 10), trait('M 648 138 l 14 -26', 10));
	} else if (pose === 'attaque') {
		// il explose : le noir monte, la gueule s'ouvre sur des dents en eclair
		C.push(pluie([[240, 520], [292, 540], [430, 530], [492, 538], [350, 560], [190, 506], [562, 512]], 42));
		C.push(jambe(286, -1, JAMBE), jambe(482, 1, JAMBE));
		C.push(eclair(68, 124, 14, 1.4, -1), eclair(700, 124, -14, 1.4));
		const bras = (mx) => { const d = bosses([[44, 196, 0.6], [92, 188, 0.6], [124, 226, 0.4], [176, 270, 0.4], [196, 330, 0.4], [136, 344, 0.4], [76, 304, 0.4], [32, 250, 0.6]].map(([x, y, q]) => [x, y, q])); return { ...nuee(d, { teinte: '#767ca6', ombre: '#4a4f78', haut: 16 }), ...(mx < 0 ? { tr: `translate(${WG} 0) scale(-1 1)` } : {}) }; };
		C.push(bras(1), bras(-1));
		const CORPS = bosses([[150, 336, 0.55], [140, 238, 0.5], [196, 148, 0.5], [290, 98, 0.5], [392, 84, 0.5], [494, 104, 0.5], [580, 156, 0.5], [630, 242, 0.5], [622, 340, 0.55], [596, 424, 0.5], [520, 482, 0.5], [428, 508, 0.45], [330, 508, 0.5], [240, 484, 0.5], [172, 424, 0.5]]);
		C.push(nuee(CORPS, { teinte: '#767ca6', ombre: '#4a4f78' }));
		C.push({ art: volute(176, 226, 20) + volute(570, 236, 18) + volute(372, 122, 18) + volute(560, 440, 16) });
		const GUEULE = 'M 198 300 C 282 332, 490 332, 574 296 C 590 404, 508 470, 388 470 C 264 470, 182 406, 198 300 Z', id = `cvG${++_n}`;
		C.push({ art: plat('M 206 158 L 336 214 L 330 240 L 200 186 Z', ENCRE, 5) + plat('M 560 154 L 430 212 L 437 238 L 568 182 Z', ENCRE, 5) + oeil(280, 246, 42, 284, 258, 10) + oeil(486, 244, 36, 480, 256, 9) +
			plat(GUEULE, ENCRE, 9) + `<clipPath id="${id}"><path d="${GUEULE}"/></clipPath><g clip-path="url(#${id})">${plat('M 270 480 C 276 404, 370 392, 390 424 C 412 390, 508 404, 510 480 Z', LANGUE, 7)}` +
			plat('M 190 288 L 238 384 L 262 318 L 306 388 L 334 326 L 384 402 L 430 326 L 460 388 L 504 318 L 530 380 L 584 286 Z', JAUNE, 6.5) + plat('M 196 392 L 232 346 L 256 408 L 286 366 L 306 470 L 200 470 Z M 576 384 L 544 344 L 520 408 L 490 364 L 470 470 L 576 470 Z', JAUNE, 6.5) + '</g>' + encre(GUEULE, 9) });
		C.push(trait('M 206 72 l -14 -26', 10), trait('M 566 74 l 14 -26', 10), trait('M 388 40 l 0 -26', 10));
	} else {
		// vide de sa pluie, tout degonfle ; le comble : un arc-en-ciel lui sort de la tete
		const FL = blob(384, 594, 320, 32, 19, 0.05, 16);
		C.push({ plein: [FL], art: plat(FL, EAU, 8) + reflet('M 110 592 C 136 582, 164 582, 186 590 M 580 602 C 604 592, 630 592, 650 600', 7, 0.9) });
		const ARC = 'M 200 330 C 190 40, 520 30, 530 300', bandes = [[118, ENCRE], [102, ROUGE], [82, ORANGE], [62, JAUNE], [42, VERT], [22, BLEU]];
		C.push({ trait: [{ d: ARC, w: 118 }], art: bandes.map(([w, c]) => `<path d="${ARC}" fill="none" stroke="${c}" stroke-width="${w}"/>`).join('') + encre('M 0 0', 1) });
		const MOU = 'M -34 470 C -20 500, -60 520, -48 556 C -30 590, 20 580, 70 588 C 40 560, 10 556, 14 534 C 20 516, 44 500, 38 470 Z';
		C.push(jambe(250, -1, MOU), jambe(520, 1, MOU));
		const CORPS = bosses([[84, 420, 0.55], [112, 344, 0.42], [186, 300, 0.36], [286, 276, 0.34], [388, 272, 0.34], [490, 282, 0.36], [586, 312, 0.42], [660, 360, 0.5], [682, 434, 0.55], [636, 500, 0.5], [552, 528, 0.55], [464, 538, 0.6], [376, 540, 0.6], [288, 536, 0.55], [200, 524, 0.5], [122, 490, 0.5]]);
		C.push(nuee(CORPS, { teinte: '#a4a9ca', ombre: '#7a80aa', haut: 28 }));
		C.push({ art: volute(150, 388, 18) + volute(586, 382, 20) + volute(604, 472, 15) + volute(180, 476, 14) });
		C.push({ art: oeilCroix(292, 386, 42) + oeilSonne(468, 384, 35) + encre('M 224 336 C 248 318, 284 312, 312 322', 10) + encre('M 446 318 C 474 310, 506 318, 526 334', 10) +
			encre('M 304 466 C 322 446, 340 486, 360 464 C 380 444, 398 486, 418 464 C 434 446, 448 474, 464 462', 11) + plat('M 392 474 C 390 524, 440 526, 438 470 Z', LANGUE, 7) });
		C.push(eclaboussure(566, 268, 56, 'rouge', 23), gouttes([[566, 326, 1.2], [590, 344, 0.8]], ROUGE));
		C.push(etoile(84, 238, 32, 6), etoile(690, 200, 28, 7), etoile(642, 118, 20, 8), etoile(126, 150, 20, 9));
		// il fuit par les coutures
		for (const d of ['M 84 396 C 44 386, 24 410, 22 446', 'M 688 416 C 728 404, 746 430, 748 464']) C.push({ trait: [{ d, w: 20 }], art: `<path d="${d}" fill="none" stroke="${ENCRE}" stroke-width="20"/><path d="${d}" fill="none" stroke="${EAU}" stroke-width="8"/>` });
		C.push(gouttes([[22, 470, 1.1], [748, 488, 1.1], [30, 524, 0.8]], EAU));
	}
	if (pose === 'guet' || pose === 'tonne') return rendu(WG, HO, C, { tr: 'translate(384 0) scale(0.95) translate(-384 -88)' });
	return rendu(WG, HG, C, { tr: 'translate(384 616) scale(0.95) translate(-384 -616)' });
}

const POSES = ['repos', 'attaque', 'touche'];

// Cette methode permet de lister les images de ce module : gribouillis, bords calcules, personnage, monstre et mini-boss.
export function images() {
	const out = [], T = 512 + 2 * MARGE, lieu = 'Sky City';
	for (const p of PERSOS) for (const pose of ['repos', 'peinture']) {
		out.push({ groupe: 'gribouillis', nom: `${p.nom}_${pose}`, W, H, svg: p.fn(pose), studs: [3.4, 3.4], famille: p.nom, pose, couleur: p.couleur, meta: { role: p.famille, rarete: p.rarete } });
	}
	for (const p of PERSOS) for (const pose of ['repos', 'peinture']) {
		out.push({ groupe: 'bords', nom: `${p.nom}_${pose}_bord`, W: T, H: T, svg: p.fn(pose, bordRarete(p.rarete)), studs: [4.25, 4.25], famille: p.nom, pose, version: 'bord',
			meta: { rarete: p.rarete, pour: `gribouillis/${p.nom}_${pose}`, usage: 'a poser derriere l\'image, meme centre, taille multipliee par 1,25' } });
	}
	out.push({ groupe: 'personnages', nom: 'loopy', W, H: HL, svg: loopy(), studs: [5.6, 7], famille: 'loopy', meta: { role: 'quete', lieu, quand: 'par défaut : cramponnée à son avion, qui n\'a pas quitté le sol', tete: TETE_LOOPY } });
	for (const pose of POSES) out.push({ groupe: 'monstres', nom: `kite_${pose}`, W, H, svg: kite(pose), studs: [8, 8], famille: 'kite', pose, meta: { role: 'monstre', anglais: 'Kite Bully', lieu } });
	for (const pose of POSES) out.push({ groupe: 'monstres', nom: `grumble_${pose}`, W: WG, H: HG, svg: grumble(pose), studs: [14.4, 12], famille: 'grumble', pose, meta: { role: 'mini-boss', anglais: 'Big Grumble', lieu } });
	return out;
}

// Cette methode permet de lister les deux images de l'orage. A part : elles viennent d'un autre lot que les vivants, et se rangent apres eux.
export function orage() {
	return ['guet', 'tonne'].map((pose) => ({
		groupe: 'cite', nom: `orage_${pose}`, W: WG, H: HO, svg: grumble(pose), studs: [40, 26], famille: 'orage', pose,
		meta: { usage: 'silhouette', pied: false, quoi: pose === 'guet' ? 'Big Grumble, en orage au-dessus de la route' : 'le meme, quand un joueur est dessous' },
	}));
}
