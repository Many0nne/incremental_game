// Les vivants de The Deep End (docs/design/abysses.md) : cinq dessins de page (trait et rempli), quatre gribouillis (Kado, Plouf, Meduz, Splaf) et leurs bords de rarete,
// le monstre Punch Fish (trois poses) et Captain Bob (deux poses). Tout en autocollants, sol au bas de l'image, centre sur x = 256.
// Les gribouillis acceptent un « rendu », comme les quatorze autres : l'autocollant, ou un bord de rarete (bordure.mjs).
import { autocollant, dessin, blob, eclat, rond, ruban, f, ENCRE, TEINTE } from './style.mjs';
import { encre, plat, colorie, oeil, tube, tr, cicatrice, trombone, pinceau, dents } from './gribouillis.mjs';
import { LANGUE, METAL, NUIT, ECH, trait, gant, bras, goutte, flaque, sourcil } from './collection.mjs';
import { membre, main, trace, paupiere, oeilFerme, joue, megaphone, seau, zig } from './collection2.mjs';
import { oeilSonne, oeilCroix, eclaboussure, etoile, gouttes } from './monstres.mjs';
import { bordRarete, MARGE } from './bordure.mjs';
import { anneau, miroir, rect } from './monde_kit.mjs';

const W = 512, H = 512;
const ROUGE = TEINTE.rouge.base, JAUNE = TEINTE.jaune.base, BLEU = TEINTE.bleu.base, VERT = TEINTE.vert.base, VIOLET = TEINTE.violet.base, ORANGE = TEINTE.orange.base;
const BOIS = '#ffe2b8', PALE = { fond: '#b5e4ff', couleur: '#8accf5' };
const reflet = (d, w = 6, op = 0.7) => `<path d="${d}" fill="none" stroke="#fff" stroke-width="${w}" opacity="${op}"/>`;
// tout un groupe de calques deplace ou penche d'un bloc
const ensemble = (T, cs) => cs.map((c) => ({ ...c, tr: `${T} ${c.tr || ''}` }));

// Cette methode permet de dessiner de l'ecume : des ronds blancs fondus en une seule forme cernee d'encre.
const ecume = (ronds) => ({ plein: ronds.map((r) => rond(...r)), art: ronds.map((r) => plat(rond(...r), '#fff', 13)).join('') + ronds.map((r) => `<path d="${rond(...r)}" fill="#fff"/>`).join('') });

// =========================== KADO : le bernard-l'ermite dans son pot a crayons (Porteur) ===========================
const crayon = (x, y, rot, L, c, k = 1) => {
	const F = ['M -14 0 L -14 ' + -L + ' L 14 ' + -L + ' L 14 0 Z', `M -14 ${-L} L 0 ${-L - 32} L 14 ${-L} Z`];
	return { tr: tr(x, y, rot, k), plein: F, art: plat(F[0], c, 6.5) + `<path d="M -5 -4 L -5 ${-L + 4}" stroke="#fff" stroke-width="4" opacity=".6"/>` + plat(F[1], BOIS, 6) + `<path d="M -6 ${-L - 19} L 0 ${-L - 32} L 6 ${-L - 19} Z" fill="${ENCRE}"/>` };
};
const regle = (x, y, rot, L) => {
	const R = `M -17 0 L -17 ${-L} L 17 ${-L} L 17 0 Z`;
	let g = '';
	for (let i = 14; i < L; i += 14) g += `M 17 ${-i} l ${i % 28 ? -10 : -17} 0 `;
	return { tr: tr(x, y, rot), plein: [R], art: plat(R, JAUNE, 6.5) + encre(g, 3.5) };
};
const pince = (x, y, rot, k = 1) => {
	const A = 'M -8 16 C -38 6, -44 -38, -16 -64 C -12 -42, -4 -26, 8 -16 Z', B = 'M 8 16 C 38 4, 38 -32, 18 -52 C 14 -36, 10 -24, 0 -12 Z', P = rond(0, 20, 23);
	return { tr: tr(x, y, rot, k), plein: [A, B, P], art: plat(A, ROUGE, 6.5) + plat(B, ROUGE, 6.5) + plat(P, ROUGE, 6.5) + reflet('M -12 13 C -8 7, -2 5, 6 7', 4.5) };
};

function kado(pose, rendu = autocollant) {
	const repos = pose === 'repos';
	const C = [];
	const TP = repos ? 'translate(10 0) rotate(17 316 340)' : 'translate(14 -4) rotate(23 316 320)';
	const POT = 'M 226 184 L 406 184 L 394 402 C 394 414, 238 414, 238 402 Z', BORD = rond(316, 184, 97, 23), FOND = rond(316, 185, 80, 14);
	const RONGE = TEINTE.rouge.dark;
	// les pattes : trois devant, deux qui poussent sous le pot
	const pattes = repos
		? ['M 128 420 L 84 424 L 70 484', 'M 160 436 L 130 452 L 122 486', 'M 226 436 L 244 456 L 238 486', 'M 268 408 L 312 442 L 308 486', 'M 336 400 L 386 436 L 392 486']
		: ['M 120 426 L 70 420 L 40 462', 'M 160 440 L 130 456 L 104 484', 'M 226 440 L 256 452 L 268 484', 'M 292 430 L 338 436 L 346 484', 'M 330 420 L 392 420 L 420 462'];
	C.push(...pattes.map((d) => ({ trait: [{ d, w: 19 }], art: tube(d, 19, RONGE) })));
	// ce qui depasse du pot : un crayon, une regle, un autre crayon
	if (repos) {
		// il fouille : un long bras contourne le pot, et la pince arrache un crayon au fond ; tout le reste degringole
		const B = 'M 340 388 C 430 392, 494 330, 490 246 C 488 206, 474 182, 462 160';
		C.push({ trait: [{ d: B, w: 27 }], art: tube(B, 27, ROUGE) });
	}
	C.push(...ensemble(TP, [{ plein: [BORD], art: plat(BORD, '#d9f0ff', 7.5) + plat(FOND, ENCRE, 4) }]));
	C.push(...ensemble(TP, [crayon(258, 214, -13, 104, VERT), regle(304, 216, -1, 142), ...(repos ? [] : [crayon(346, 216, 8, 96, VIOLET), crayon(382, 212, 20, 74, ORANGE)])]));
	C.push(...ensemble(TP, [{
		plein: [POT],
		art: colorie([POT], 'bleuClair', PALE) + plat('M 292 250 L 372 250 L 368 318 L 294 318 Z', '#fff', 5) + plat(eclat(331, 285, 24, 11, 5, 12, -1.57, 0), JAUNE, 5) +
			// la levre avant du pot, par-dessus ce qui en depasse
			`<path d="M 219 184 C 219 214, 413 214, 413 184" fill="none" stroke="${ENCRE}" stroke-width="22"/><path d="M 219 184 C 219 214, 413 214, 413 184" fill="none" stroke="#d9f0ff" stroke-width="8"/>` + cicatrice(376, 360, 76, 34),
	}, trombone(388, 200, 6, 1.1)]));
	if (repos) C.push(crayon(452, 184, -34, 74, VIOLET, 0.95), pince(454, 140, -30, 0.96));
	// la tete, qui sort par un trou perce en bas du pot
	const TROU = repos ? blob(268, 372, 36, 50, 14, 0.06, 9) : blob(262, 384, 36, 48, 14, 0.06, 9);
	C.push({ plein: [TROU], art: plat(TROU, ENCRE, 5) + encre(repos ? 'M 286 330 L 296 312 L 290 300 M 302 366 L 320 362' : 'M 284 344 L 296 328 L 292 316 M 296 380 L 314 378', 4.5) });
	const [x, y] = repos ? [186, 392] : [176, 396];
	const CORPS = blob(x, y, 98, 64, 15, 0.025, 12);
	const yeux = repos ? [[108, 232, 31], [186, 218, 24]] : [[122, 314, 30], [198, 306, 23]];
	const tiges = [`M ${x - 40} ${y - 40} C ${x - 44} ${y - 70}, ${yeux[0][0] + 4} ${yeux[0][1] + 60}, ${yeux[0][0]} ${yeux[0][1] + 20}`, `M ${x + 22} ${y - 44} C ${x + 28} ${y - 70}, ${yeux[1][0] - 2} ${yeux[1][1] + 60}, ${yeux[1][0]} ${yeux[1][1] + 14}`];
	C.push({ trait: tiges.map((d) => ({ d, w: 20 })), art: tiges.map((d) => tube(d, 20, ROUGE)).join('') });
	const bouche = repos
		? encre(`M ${x - 34} ${y + 14} C ${x - 14} ${y + 4}, ${x + 16} ${y + 6}, ${x + 32} ${y + 16}`, 7) + plat(`M ${x + 4} ${y + 9} C ${x + 6} ${y + 32}, ${x + 32} ${y + 30}, ${x + 28} ${y + 14} Z`, LANGUE, 5.5)
		: plat(`M ${x - 44} ${y + 2} C ${x - 18} ${y + 14}, ${x + 20} ${y + 12}, ${x + 44} ${y - 2} C ${x + 40} ${y + 40}, ${x - 34} ${y + 44}, ${x - 44} ${y + 2} Z`, '#fff', 6.5) + encre(`M ${x - 20} ${y + 12} l 2 20 M ${x} ${y + 12} l 0 22 M ${x + 21} ${y + 9} l -2 20`, 4);
	C.push({
		plein: [CORPS],
		art: colorie([CORPS], 'rouge', { dessus: `<ellipse cx="${x}" cy="${y + 58}" rx="66" ry="24" fill="#ffc0cc" opacity=".9"/>` }) + bouche + joue(x - 62, y + 6, 15) + joue(x + 58, y + 2, 15) + encre(`M ${x - 24} ${y - 26} l 4 6 M ${x + 6} ${y - 28} l -2 7`, 5),
	});
	C.push({
		plein: yeux.map((e) => rond(...e)),
		art: repos
			? oeil(...yeux[0], 120, 221, 11) + oeil(...yeux[1], 196, 209, 9) + encre('M 74 194 C 86 180, 112 178, 128 188 M 166 186 C 176 178, 196 178, 208 186', 6.5)
			: oeil(...yeux[0], 114, 318, 12) + oeil(...yeux[1], 191, 310, 9),
	});
	if (repos) {
		// l'autre pince garde le seau ; une gomme a deja saute du pot
		const BG = 'M 118 366 C 100 350, 80 340, 58 334';
		C.push({ trait: [{ d: BG, w: 27 }], art: tube(BG, 27, ROUGE) });
		C.push(seau(56, 372, 3, 'bleu', true, 1.12), pince(54, 314, -14, 0.92));
		const GOMME = 'M -24 -13 L 24 -13 L 24 13 L -24 13 Z';
		C.push({ tr: tr(150, 84, -28), plein: [GOMME], art: plat(GOMME, '#ff8fb5', 6) + plat('M -4 -13 L 24 -13 L 24 13 L -4 13 Z', BLEU, 5) });
		C.push(trait('M 112 58 l -14 -12', 7), trait('M 150 44 l -2 -18', 7));
	} else {
		// il livre : le seau plein porte a bout de pinces au-dessus de la tete, au trot
		const BG = 'M 96 396 C 34 370, 20 262, 56 172', BD = 'M 254 380 C 282 320, 258 236, 210 174';
		C.push({ trait: [{ d: BG, w: 27 }, { d: BD, w: 27 }], art: tube(BG, 27, ROUGE) + tube(BD, 27, ROUGE) });
		C.push(seau(132, 52, -5, 'jaune', true, 1.45), pince(66, 140, 24, 0.96), pince(202, 138, -24, 0.96));
		const G = [goutte(38, 36, 0.9), goutte(222, 8, 0.8)];
		C.push({ plein: G, art: G.map((d) => plat(d, JAUNE, 5)).join('') });
		C.push(trait('M 462 330 l 30 0', 8), trait('M 466 376 l 28 6', 8));
	}
	return rendu(W, H, C, ECH(0.9, repos ? -4 : 6));
}

// =========================== PLOUF : le blobfish en maillot de bain (Bagarreur) ===========================
const PIED_P = 'M -16 -20 L 14 -20 L 16 -4 C 34 0, 44 8, 42 18 L -34 18 C -36 6, -26 -2, -16 -4 Z';

function plouf(pose, rendu = autocollant) {
	const repos = pose === 'repos';
	const C = [];
	const RAYE = (y0, y1, courbe) => {
		let s = `<path d="M 0 ${y0} C 160 ${y0 - courbe}, 352 ${y0 - courbe}, 512 ${y0} L 512 520 L 0 520 Z" fill="${BLEU}"/>`;
		for (let y = y0 + 27; y < y1; y += 30) s += `<path d="M 0 ${y} C 160 ${y - courbe}, 352 ${y - courbe}, 512 ${y}" fill="none" stroke="#fff" stroke-width="13"/>`;
		return s + `<path d="M 0 ${y0} C 160 ${y0 - courbe}, 352 ${y0 - courbe}, 512 ${y0}" fill="none" stroke="${ENCRE}" stroke-width="6"/>`;
	};
	const PEAU = { fond: TEINTE.jaune.light, couleur: JAUNE }, NEZ = '#ffb08a';
	if (repos) {
		// il est en garde, et il a deja l'air d'avoir perdu
		const CORPS = 'M 256 150 C 330 150, 366 196, 376 262 C 382 312, 442 346, 440 408 C 438 458, 392 470, 256 470 C 120 470, 74 458, 72 408 C 70 346, 130 312, 136 262 C 146 196, 182 150, 256 150 Z';
		const NAGEOIRE = 'M 224 160 C 214 120, 236 92, 268 88 C 262 104, 282 104, 296 96 C 292 114, 308 122, 320 120 C 304 136, 302 150, 304 166 Z';
		C.push({ tr: tr(190, 470), plein: [PIED_P], art: plat(PIED_P, ORANGE, 6.5) + encre('M -16 16 l 2 -9 M 2 16 l 0 -9 M 20 16 l -2 -9', 4) });
		C.push({ tr: tr(322, 470, 0, 1, -1), plein: [PIED_P], art: plat(PIED_P, ORANGE, 6.5) + encre('M -16 16 l 2 -9 M 2 16 l 0 -9 M 20 16 l -2 -9', 4) });
		C.push({ plein: [NAGEOIRE], art: plat(NAGEOIRE, JAUNE, 7) + encre('M 246 150 C 242 132, 248 116, 256 108 M 280 152 C 278 138, 284 126, 290 120', 4) });
		C.push(bras('M 392 344 C 420 332, 438 316, 446 296', 34, 'jaune'), bras('M 120 344 C 92 332, 74 316, 66 296', 34, 'jaune'));
		const bretelles = `<path d="M 108 420 L 146 226 M 404 420 L 366 226" fill="none" stroke="${ENCRE}" stroke-width="32"/><path d="M 108 420 L 146 226 M 404 420 L 366 226" fill="none" stroke="${BLEU}" stroke-width="20"/>`;
		const NEZ_P = 'M 256 218 C 234 218, 210 268, 204 306 C 200 346, 312 346, 308 306 C 302 268, 278 218, 256 218 Z';
		const LEVRES = 'M 158 372 C 168 322, 344 322, 354 372 C 356 384, 340 386, 330 376 C 300 354, 212 354, 182 376 C 172 386, 156 384, 158 372 Z';
		C.push({
			plein: [CORPS],
			art: colorie([CORPS], 'jaune', { ...PEAU, dessus: bretelles + RAYE(404, 480, 16) }) +
				oeil(200, 224, 21, 203, 232, 9) + oeil(312, 224, 21, 309, 232, 9) + paupiere(200, 224, 21, 7, JAUNE) + paupiere(312, 224, 21, -7, JAUNE) + encre('M 170 200 C 180 188, 198 180, 216 180 M 342 200 C 332 188, 314 180, 296 180', 7) +
				encre('M 176 256 C 186 264, 204 266, 216 262 M 336 256 C 326 264, 308 266, 296 262', 4.5) + plat(LEVRES, LANGUE, 6.5) + plat(NEZ_P, NEZ, 7) + reflet('M 228 286 C 230 268, 238 250, 248 238', 7, 0.8) + cicatrice(350, 306, 58, 34),
		});
		C.push(gant(450, 262, 112, 0.92), gant(62, 262, 68, 0.92), trombone(330, 168, 30, 1.05));
		const G = goutte(146, 150, 0.9);
		C.push({ plein: [G], art: plat(G, '#bfe6ff', 5) });
	} else {
		// le plat : il s'ecrase de tout son long, la peinture gicle en couronne, et il est enfin heureux
		const GICLE = 'M 20 470 L 34 402 L 8 362 L 62 372 L 66 296 L 112 344 L 142 262 L 176 326 L 214 268 L 256 318 L 298 268 L 336 326 L 370 262 L 400 344 L 446 296 L 450 372 L 504 362 L 478 402 L 492 470 Z';
		C.push({ plein: [GICLE], art: plat(GICLE, ROUGE, 7) + reflet('M 78 340 L 84 368 M 144 300 L 142 336 M 368 300 L 370 336', 6) });
		const PIED_H = (x, mx) => ({ tr: tr(x, 222, 180 - 14 * mx, 1.15, mx), plein: [PIED_P], art: plat(PIED_P, ORANGE, 6.5) + encre('M -16 16 l 2 -9 M 2 16 l 0 -9 M 20 16 l -2 -9', 4) });
		C.push(bras('M 214 340 C 208 300, 202 270, 196 246', 34, 'jaune'), bras('M 298 340 C 304 300, 310 270, 316 246', 34, 'jaune'), PIED_H(198, 1), PIED_H(314, -1));
		const DOS = 'M 118 440 C 124 268, 388 268, 394 440 Z';
		C.push({ plein: [DOS], art: colorie([DOS], 'jaune', { ...PEAU, dessus: RAYE(286, 440, 26) }) });
		C.push(bras('M 116 440 C 92 436, 80 434, 66 430', 34, 'jaune'), bras('M 396 440 C 420 436, 432 434, 446 430', 34, 'jaune'));
		const TETE = 'M 256 366 C 344 362, 404 386, 424 432 C 436 466, 416 484, 372 484 L 140 484 C 96 484, 76 466, 88 432 C 108 386, 168 362, 256 366 Z';
		const NEZ_P = 'M 256 404 C 226 404, 194 426, 194 444 C 194 468, 318 468, 318 444 C 318 426, 286 404, 256 404 Z';
		C.push({
			plein: [TETE],
			art: colorie([TETE], 'jaune', PEAU) + oeilFerme(172, 420, 25) + oeilFerme(340, 420, 25) + encre('M 142 392 C 154 382, 176 380, 192 386 M 370 392 C 358 382, 336 380, 320 386', 6) + joue(134, 446, 20) + joue(378, 446, 20) +
				plat('M 150 452 C 178 478, 334 478, 362 452 C 362 484, 326 486, 256 486 C 186 486, 150 484, 150 452 Z', LANGUE, 6.5) + plat(NEZ_P, NEZ, 7) + reflet('M 214 440 C 220 426, 236 418, 250 416', 6, 0.8),
		});
		C.push(gant(46, 442, 0, 0.86), gant(466, 442, 180, 0.86), trombone(300, 372, 30, 1));
		const G = [goutte(100, 236, 1), goutte(256, 214, 1.1), goutte(412, 236, 1)];
		C.push({ plein: G, art: G.map((d) => plat(d, ROUGE, 5)).join('') });
	}
	return rendu(W, H, C, ECH(repos ? 0.9 : 0.93));
}

// =========================== MEDUZ : la meduse electrique a crete d'eclairs (Supporter) ===========================
function meduz(pose, rendu = autocollant) {
	const repos = pose === 'repos';
	const C = [];
	const T = repos ? '' : 'rotate(-9 256 260)';
	const CLOCHE = 'M 256 146 C 356 146, 420 200, 428 272 C 430 294, 406 300, 394 286 C 380 304, 352 304, 340 288 C 326 306, 298 306, 284 290 C 270 306, 242 306, 228 290 C 214 306, 186 306, 172 288 C 160 304, 132 304, 118 286 C 106 300, 82 294, 84 272 C 92 200, 156 146, 256 146 Z';
	const PEAU = { fond: '#d6eeff', couleur: '#6cc0ff' };
	// la crete : des eclairs plantes au sommet, dresses quand le courant passe, couches par le vent quand elle hurle
	const pics = repos
		? [[[178, 176], [146, 118], [172, 112], [122, 40]], [[218, 162], [198, 96], [226, 94], [196, 6]], [[258, 158], [246, 86], [276, 88], [262, -12]], [[298, 162], [304, 94], [330, 100], [334, 6]], [[336, 176], [358, 120], [382, 128], [408, 44]]]
		: [[[190, 172], [196, 104], [224, 116], [248, 36]], [[228, 162], [252, 98], [278, 114], [322, 32]], [[266, 160], [304, 106], [324, 126], [388, 56]], [[304, 164], [350, 126], [364, 146], [438, 98]], [[338, 178], [386, 158], [394, 178], [464, 156]]];
	// les filaments : en zigzag, fins, tous de longueurs differentes ; rien ne touche le sol, elle flotte
	const fils = [[[142, 284], [122, 326], [150, 352], [126, 398]], [[196, 288], [176, 340], [208, 372], [182, 430], [200, 462]], [[256, 290], [240, 336], [272, 366], [246, 414]], [[314, 288], [298, 338], [332, 372], [306, 428], [326, 458]], [[370, 284], [360, 326], [388, 354], [368, 396]]];
	const K = (...cs) => C.push(...ensemble(T, cs));
	fils.forEach((p, i) => { const d = zig(p, 25, 11); K({ plein: [d], art: plat(d, i % 2 ? BLEU : '#8fd0ff', 6) }); });
	pics.forEach((p) => { const d = zig(p, 46, 11); K({ plein: [d], art: plat(d, JAUNE, 6.5) }); });
	if (repos) {
		const B = ruban([[96, 270], [58, 300], [48, 346], [72, 384]], 28, 15);
		K({ plein: [B], art: colorie([B], 'bleu') });
	}
	const visage = repos
		? oeil(202, 220, 33, 202, 222, 8) + oeil(306, 216, 27, 306, 218, 6.5) + encre('M 168 172 C 180 162, 206 160, 222 168 M 284 168 C 296 160, 320 160, 334 172', 7) + encre('M 212 268 L 226 258 L 240 270 L 254 258 L 268 270 L 282 258 L 294 266', 6.5)
		: oeil(212, 208, 28, 202, 212, 11) + oeil(300, 206, 23, 291, 210, 9) + encre('M 178 172 L 230 184 M 326 172 L 282 182', 8);
	K({
		plein: [CLOCHE],
		art: colorie([CLOCHE], 'bleu', { ...PEAU, dessus: `<g fill="${BLEU}" opacity=".75"><ellipse cx="372" cy="212" rx="15" ry="11"/><ellipse cx="398" cy="244" rx="9" ry="7"/><ellipse cx="348" cy="184" rx="8" ry="6"/></g><path d="M 84 268 C 180 292, 336 292, 428 268 L 428 310 L 84 310 Z" fill="${BLEU}" opacity=".85"/>` }) +
			reflet('M 118 238 C 128 206, 152 184, 180 172', 9, 0.9) + visage + joue(156, 252, 17) + joue(352, 248, 15) + cicatrice(388, 262, 40, 28),
	});
	K(trombone(408, 226, 36, 1.05));
	if (repos) {
		// elle vient de prendre le jus : tout se dresse, et le megaphone gresille au bout d'un filament
		K(megaphone(82, 382, 112, 1.35), main(74, 382, 'bleu', 15));
		const E = [eclat(56, 150, 25, 9, 4, 71, 0.3, 0), eclat(462, 160, 22, 8, 4, 72, 0.2, 0), eclat(440, 366, 20, 7, 4, 73, 0.6, 0)];
		C.push({ plein: E, art: E.map((d) => plat(d, '#fff3a3', 5)).join('') });
	} else {
		// elle hurle dans son megaphone, a deux filaments, la crete couchee en arriere
		K(megaphone(190, 262, 176, 1.7, ROUGE));
		const B1 = ruban([[116, 282], [96, 326], [130, 338], [166, 296]], 28, 15), B2 = ruban([[330, 290], [316, 344], [250, 346], [196, 284]], 28, 15);
		K({ plein: [B2], art: colorie([B2], 'bleu') }, main(192, 280, 'bleu', 16));
		void B1;
		const E = [eclat(26, 372, 21, 8, 4, 74, 0.3, 0), eclat(476, 250, 22, 8, 4, 75, 0.2, 0)];
		C.push({ plein: E, art: E.map((d) => plat(d, '#fff3a3', 5)).join('') });
		C.push(trait('M 38 214 l -26 -16', 9), trait('M 24 276 l -30 0', 9), trait('M 38 330 l -24 14', 9));
	}
	return rendu(W, H, C, ECH(0.9, repos ? 2 : 14));
}

// =========================== SPLAF : la vaguelette qui se prend pour un tsunami (Peintre) ===========================
function splaf(pose, rendu = autocollant) {
	const repos = pose === 'repos';
	const C = [];
	const T = repos ? 'translate(0 -4)' : 'translate(0 -26) rotate(-13 256 440)';
	const K = (...cs) => C.push(...ensemble(T, cs));
	// la vague : un dos rond, une crete qui s'enroule vers l'avant, un creux
	const VAGUE = 'M 172 428 C 224 404, 240 356, 226 306 C 214 260, 180 238, 146 246 C 124 252, 118 272, 126 294 C 80 276, 60 212, 96 160 C 138 100, 232 78, 306 106 C 380 136, 406 212, 412 280 C 418 344, 436 396, 480 428 Z';
	const PLANCHE = 'M 34 408 C 70 430, 130 432, 256 432 C 380 432, 440 432, 486 422 C 480 452, 420 464, 256 464 C 110 464, 52 446, 34 408 Z';
	const DERIVE = 'M 404 454 L 444 488 L 446 448 Z';
	if (repos) {
		// sa vague de dix centimetres : une flaque
		const FLAQUE = blob(256, 474, 232, 19, 81, 0.05, 14);
		C.push({ plein: [FLAQUE], art: plat(FLAQUE, '#8fd0ff', 6.5) });
	} else {
		// il glisse, et la planche laisse un large trait de peinture
		const TR = 'M 34 478 C 130 468, 250 462, 330 440 C 400 420, 450 400, 504 392';
		C.push({ trait: [{ d: TR, w: 40 }], art: `<path d="${TR}" fill="none" stroke="${ENCRE}" stroke-width="40"/><path d="${TR}" fill="none" stroke="${ROUGE}" stroke-width="26"/>` + reflet('M 80 470 C 160 462, 230 456, 290 442', 5) });
	}
	K({ plein: [DERIVE], art: plat(DERIVE, ROUGE, 6.5) });
	K({ plein: [PLANCHE], art: plat(PLANCHE, JAUNE, 7.5) + `<path d="M 62 436 C 130 446, 400 448, 474 434" fill="none" stroke="${ROUGE}" stroke-width="8"/>` + encre(PLANCHE, 7.5) });
	// le bras de derriere
	if (repos) {
		// il pose : le pinceau plante comme un trident
		const B = 'M 400 300 C 426 304, 444 314, 456 326';
		K(pinceau(470, 418, -92, 246, 'rouge'), { trait: [{ d: B, w: 30 }], art: tube(B, 30, VIOLET) }, main(464, 328, 'violet', 19));
	} else {
		const B = 'M 400 280 C 440 276, 460 292, 468 322';
		K(pinceau(462, 296, 74, 146, 'rouge'));
		K({ trait: [{ d: B, w: 30 }], art: tube(B, 30, VIOLET) }, main(470, 324, 'violet', 18));
	}
	const rayures = `<g fill="none" stroke="${TEINTE.violet.dark}" stroke-width="9" opacity=".55"><path d="M 446 420 C 396 370, 400 236, 324 158"/><path d="M 404 424 C 380 396, 374 372, 374 340"/></g>` + reflet('M 176 132 C 214 112, 264 108, 306 126', 9, 0.65);
	const visage = repos
		? oeil(262, 236, 32, 251, 240, 12) + oeil(342, 232, 25, 333, 236, 10) + paupiere(262, 236, 32, -5, VIOLET) + paupiere(342, 232, 25, 5, VIOLET) + plat('M 254 298 C 280 316, 326 312, 356 286 C 354 332, 320 348, 296 346 C 272 344, 256 326, 254 298 Z', '#fff', 6.5) + encre('M 278 308 l 2 32 M 303 311 l 0 34 M 328 304 l -2 34', 4)
		: oeil(262, 234, 32, 250, 240, 13) + oeil(342, 230, 26, 331, 236, 11) + plat(sourcil(222, 190, 290, 206, 13), ENCRE, 4) + plat(sourcil(370, 188, 318, 202, 12), ENCRE, 4) + plat('M 250 288 C 282 300, 330 296, 362 278 C 364 336, 330 362, 300 360 C 268 358, 250 330, 250 288 Z', ENCRE, 6.5) + plat(dents(262, 354, 292, 17, 5), '#fff', 4) + plat('M 274 346 C 284 322, 322 320, 332 342 C 318 362, 288 364, 274 346 Z', LANGUE, 5);
	K({ plein: [VAGUE], art: colorie([VAGUE], 'violet', { dessus: rayures }) + visage + joue(238, 282, 12) + joue(380, 268, 14) + cicatrice(392, 356, 72, 34) });
	// l'ecume : une banane de rockeur au bout de la crete, des bulles au pied
	K(ecume([[132, 292, 17], [106, 262, 24], [82, 222, 27], [86, 176, 29], [118, 136, 30], [164, 108, 27], [210, 92, 22], [248, 88, 16]]));
	K(ecume([[166, 420, 18], [196, 426, 14], [478, 422, 15], [450, 420, 18], [420, 428, 13]]));
	K(trombone(352, 132, 40, 1.1));
	if (repos) {
		// l'autre poing sur la hanche ; quelques gouttes tombent de la crete
		const B = 'M 266 346 L 206 368 L 250 400';
		K({ trait: [{ d: B, w: 28 }], art: tube(B, 28, VIOLET) });
		const G = [goutte(134, 330, 0.9), goutte(96, 312, 0.7)];
		C.push({ plein: G, art: G.map((d) => plat(d, '#fff', 5)).join('') });
	} else {
		const B = 'M 252 372 C 222 384, 196 380, 172 362';
		K({ trait: [{ d: B, w: 30 }], art: tube(B, 30, VIOLET) }, main(166, 356, 'violet', 18));
		const G = [goutte(484, 224, 1), goutte(452, 176, 0.8)];
		C.push({ plein: G, art: G.map((d) => plat(d, ROUGE, 5)).join('') });
		C.push(trait('M 470 88 l 26 -8', 8), trait('M 474 126 l 30 -2', 8));
	}
	return rendu(W, H, C, ECH(repos ? 0.9 : 0.88, repos ? 6 : -2));
}

export const PERSOS = [
	{ nom: 'kado', fn: kado, famille: 'Porteur', couleur: 'rouge', rarete: 'feutre' },
	{ nom: 'plouf', fn: plouf, famille: 'Bagarreur', couleur: 'jaune', rarete: 'aquarelle' },
	{ nom: 'meduz', fn: meduz, famille: 'Supporter', couleur: 'bleu', rarete: 'aquarelle' },
	{ nom: 'splaf', fn: splaf, famille: 'Peintre', couleur: 'violet', rarete: 'neon' },
];

// =========================== PUNCH FISH : un poisson des grands fonds, une perforatrice pour machoire ===========================
const NUIT_P = { fond: '#4a5fc4', couleur: '#2c3a94' }, NUIT_F = '#1f2a70';
const CONFETTIS = [ROUGE, JAUNE, '#fff', BLEU, VERT];
const confetti = (liste, r = 10) => ({ plein: liste.map(([x, y]) => rond(x, y, r)), art: liste.map(([x, y], i) => plat(rond(x, y, r), CONFETTIS[i % 5], 4.5)).join('') });

// Cette methode permet de poser la lampe de bureau du poisson : le pied en (x, y), un coude, l'abat-jour tourne de « rot ».
function lampe(x, y, coude, tete, rot, allumee) {
	const [a, b] = [`M ${x} ${y} L ${coude[0]} ${coude[1]}`, `M ${coude[0]} ${coude[1]} L ${tete[0]} ${tete[1]}`];
	const ABAT = 'M -22 -30 L 22 -30 L 58 34 L -58 34 Z', CULOT = 'M -14 -50 L 14 -50 L 18 -28 L -18 -28 Z', AMPOULE = rond(0, 36, 23), SOCLE = `M ${x - 34} ${y + 12} C ${x - 32} ${y - 16}, ${x + 32} ${y - 16}, ${x + 34} ${y + 12} Z`;
	return [
		{ plein: [SOCLE], trait: [{ d: a, w: 16 }, { d: b, w: 16 }], art: tube(a, 16, METAL) + tube(b, 16, METAL) + plat(SOCLE, METAL, 6.5) + plat(rond(...coude, 13), JAUNE, 6) },
		{ tr: tr(tete[0], tete[1], rot), plein: [CULOT, ABAT, AMPOULE], art: plat(AMPOULE, allumee ? '#fffbe0' : '#8e97ad', 6) + plat(CULOT, METAL, 6) + plat(ABAT, JAUNE, 7.5) + reflet('M -18 -18 L -36 20', 7, 0.8) + encre('M -52 22 L 52 22', 4) },
	];
}

// Cette methode permet de composer Punch Fish dans une de ses trois poses : « repos », « attaque » ou « touche ».
function perfo(pose, rendu = autocollant) {
	const att = pose === 'attaque', tou = pose === 'touche';
	const C = [];
	// y du levier (la machoire du haut) : c'est lui qui monte et descend
	const L = att ? 236 : tou ? 318 : 300;
	const haut = att ? 120 : tou ? 178 : 148;
	const CORPS = `M 256 ${haut} C 366 ${haut}, 420 ${haut + 80}, 424 ${haut + 170} C 428 410, 396 456, 256 456 C 116 456, 84 410, 88 ${haut + 170} C 92 ${haut + 80}, 146 ${haut}, 256 ${haut} Z`;
	// la queue, derriere, et les nageoires en guise de bras
	const QUEUE = 'M 366 272 C 420 252, 442 212, 436 150 C 434 126, 440 104, 452 86 C 494 112, 514 152, 508 196 C 536 190, 560 198, 572 214 C 556 286, 496 342, 398 350 Z';
	C.push({ tr: `translate(0 ${att ? -34 : tou ? 16 : 0})`, plein: [QUEUE], art: plat(QUEUE, NUIT_F, 7.5) + encre('M 428 290 C 456 262, 472 214, 468 144 M 442 304 C 474 286, 498 256, 508 218 M 448 318 C 488 306, 520 282, 544 240', 5) });
	// la nageoire du dos : une voile a piquants
	const DOS = `M 122 ${haut + 84} L 92 ${haut - 6} L 134 ${haut + 14} L 134 ${haut - 48} L 176 ${haut - 14} L 192 ${haut - 72} L 238 ${haut + 14} Z`;
	C.push({ plein: [DOS], art: plat(DOS, NUIT_F, 7.5) + encre(`M 134 ${haut - 30} L 148 ${haut + 34} M 192 ${haut - 52} L 200 ${haut + 14} M 100 ${haut + 8} L 128 ${haut + 54}`, 5) });
	const N = 'M 10 16 C -34 20, -66 2, -78 -30 L -56 -22 L -62 -50 L -36 -32 L -32 -58 C -8 -44, 12 -20, 16 -4 Z';
	const nageoire = (x, y, rot, mx) => ({ tr: tr(x, y, rot, 1.05, mx), plein: [N], art: plat(N, NUIT_F, 7) + encre('M 0 2 L -40 -14 M 4 -8 L -24 -34', 4.5) });
	if (att) C.push(nageoire(104, 300, 34, 1), nageoire(408, 300, -34, -1));
	else if (tou) C.push(nageoire(102, 372, -40, 1), nageoire(410, 372, 40, -1));
	else C.push(nageoire(100, 350, 4, 1), nageoire(412, 350, -4, -1));
	const PIED = 'M -40 18 C -44 -6, -20 -22, 6 -20 C 34 -18, 44 0, 42 18 L 24 10 L 10 18 L -4 10 L -20 18 Z';
	C.push(...[[186, 1], [326, -1]].map(([x, mx]) => ({ tr: tr(x, 470, 0, 1, mx), plein: [PIED], art: plat(PIED, NUIT_F, 6.5) })));
	// la lampe : droite et allumee, braquee quand il attaque, cassee quand il est touche
	const la = att ? lampe(286, haut + 6, [392, 46], [250, -10], 14, true) : tou ? lampe(290, haut + 10, [372, 96], [300, 40], 128, false) : lampe(286, haut + 6, [378, 66], [268, 22], 18, true);
	C.push(...la);
	if (!tou) {
		const [x, y] = att ? [214, -2] : [226, 34];
		C.push(...[[-78, -26], [-84, 12]].map(([dx, dy]) => trait(`M ${x + dx * 0.6} ${y + dy * 0.6} L ${x + dx * 1.05} ${y + dy * 1.05}`, 9)));
	}
	const ey = L - 62, taches = `<g fill="#7f92ea" opacity=".6"><ellipse cx="364" cy="${haut + 62}" rx="15" ry="11"/><ellipse cx="388" cy="${haut + 96}" rx="9" ry="7"/><ellipse cx="338" cy="${haut + 38}" rx="8" ry="6"/></g>`;
	const yeux = tou ? oeilCroix(190, ey, 35) + oeilSonne(312, ey - 4, 26)
		: att ? oeil(190, ey, 37, 196, ey + 8, 8) + oeil(312, ey - 2, 27, 308, ey + 6, 6) + plat(sourcil(138, ey - 50, 236, ey - 22, 15), ENCRE, 4) + plat(sourcil(354, ey - 48, 276, ey - 22, 14), ENCRE, 4)
			: oeil(190, ey, 36, 200, ey + 6, 13) + oeil(312, ey - 2, 26, 304, ey + 4, 9) + plat(sourcil(144, ey - 40, 234, ey - 24, 14), ENCRE, 4) + plat(sourcil(350, ey - 40, 278, ey - 24, 13), ENCRE, 4);
	C.push({ plein: [CORPS], art: colorie([CORPS], 'bleu', { ...NUIT_P, dessus: taches }) + reflet(`M 116 ${haut + 128} C 124 ${haut + 84}, 146 ${haut + 50}, 178 ${haut + 32}`, 9, 0.55) + yeux });
	// la perforatrice : le fond de la gueule, les deux poincons, le levier au-dessus, le socle perce en dessous
	const TL = tou ? 'rotate(-9 256 340)' : '';
	const FOND = `M 96 ${L + 30} L 416 ${L + 30} L 426 420 L 86 420 Z`;
	const LEVIER = `M 70 ${L + 30} C 72 ${L - 6}, 104 ${L - 20}, 256 ${L - 22} C 408 ${L - 20}, 440 ${L - 6}, 442 ${L + 30} C 444 ${L + 44}, 434 ${L + 48}, 422 ${L + 48} L 90 ${L + 48} C 78 ${L + 48}, 68 ${L + 44}, 70 ${L + 30} Z`;
	const SOCLE = 'M 78 404 L 434 404 L 456 452 C 458 466, 450 470, 440 470 L 72 470 C 62 470, 54 466, 56 452 Z', DESSUS = 'M 78 404 L 434 404 L 444 426 L 68 426 Z';
	const course = att ? 74 : tou ? 30 : 34;
	const poincon = (x) => plat(`M ${x - 22} ${L + 44} L ${x + 22} ${L + 44} L ${x + 22} ${L + 50 + course} L ${x} ${L + 38 + course} L ${x - 22} ${L + 50 + course} Z`, '#edf0f6', 6.5) + encre(`M ${x + 8} ${L + 50} L ${x + 8} ${L + 34 + course}`, 4);
	C.push({ plein: [FOND], art: plat(FOND, ENCRE, 7) + (att ? plat('M 196 404 C 204 356, 308 356, 316 404 Z', LANGUE, 6) : '') });
	// les dents du bas, et les confettis coinces entre
	const bas = [dents(92, 128, 406, att ? -30 : -20, 1), dents(192, 320, 406, att ? -30 : -20, 4), dents(384, 420, 406, att ? -30 : -20, 1)];
	const hautD = [dents(98, 134, L + 48, att ? 28 : 20, 1), dents(190, 322, L + 48, att ? 30 : 20, 4), dents(378, 414, L + 48, att ? 28 : 20, 1)];
	C.push({ plein: [], art: bas.map((d) => plat(d, '#fff', 4.5)).join('') });
	C.push({ plein: [SOCLE], art: plat(SOCLE, '#8e97ad', 7.5) + plat(DESSUS, METAL, 6) + plat(rond(158, 415, 25, 8), ENCRE, 3) + plat(rond(354, 415, 25, 8), ENCRE, 3) + encre('M 92 454 l 0 10 M 116 448 l 0 16 M 140 454 l 0 10 M 372 454 l 0 10 M 396 448 l 0 16 M 420 454 l 0 10', 4) });
	C.push({ tr: TL, plein: [LEVIER], art: poincon(158) + poincon(354) + hautD.map((d) => plat(d, '#fff', 4.5)).join('') + plat(LEVIER, METAL, 7.5) + reflet(`M 104 ${L + 8} C 130 ${L - 4}, 200 ${L - 8}, 270 ${L - 8}`, 8, 0.95) + encre(`M 80 ${L + 28} L 432 ${L + 28}`, 4) + [158, 354].map((x) => plat(rond(x, L + 6, 13), '#fff', 5) + encre(`M ${x - 6} ${L + 1} L ${x + 6} ${L + 11}`, 4)).join('') });
	if (att) {
		C.push(confetti([[146, 384], [262, 338], [372, 388], [232, 384]]));
		C.push(confetti([[40, 250], [20, 180], [28, 330], [470, 372], [498, 336], [60, 100]], 10));
		C.push(trait('M 40 400 l -30 6', 9), trait('M 474 414 l 30 6', 9));
	} else if (tou) {
		// il s'est perfore la nageoire ; la lampe pend, eteinte
		C.push(confetti([[214, 388], [304, 382], [120, 396]]));
		C.push(eclaboussure(252, 194, 46, 'bleu', 23), gouttes([[256, 240, 0.9], [240, 264, 0.6]], BLEU));
		C.push(etoile(56, 160, 27, 6), etoile(24, 240, 18, 7), etoile(176, 62, 20, 8));
		C.push(confetti([[36, 306], [492, 392], [420, 40], [98, 96]], 9));
	} else {
		// la langue est une feuille de classeur, deja percee de deux trous
		const FEUILLE = 'M 196 392 L 316 392 L 322 486 L 294 480 L 262 488 L 230 480 L 200 486 Z';
		C.push({ plein: [FEUILLE], art: plat(FEUILLE, '#fffdf5', 6.5) + '<path d="M 200 412 L 314 412 M 201 430 L 316 430" fill="none" stroke="#7fb4e6" stroke-width="4"/>' + plat(rond(232, 456, 11), ENCRE, 3) + plat(rond(286, 456, 11), ENCRE, 3) });
		C.push(confetti([[138, 384], [336, 382], [180, 378]]));
		C.push(confetti([[44, 470], [474, 474], [30, 420]], 9));
	}
	return rendu(W, H, C, ECH(0.84, -26));
}

// =========================== CAPTAIN BOB : un canard en plastique sous un chapeau de pirate, dans sa baignoire ===========================
const HB = 640;
// Cette methode permet de composer Bob : « sec » (vexe, sa baignoire vide) ou « flotte » (ravi, une flaque sous sa baignoire).
function bob(flotte) {
	const C = [];
	const TB = flotte ? 'translate(0 -14) rotate(-5 256 600)' : '';
	const K = (...cs) => C.push(...ensemble(TB, cs));
	const EMAIL = '#f4f7fd', OR = JAUNE;
	if (flotte) {
		const F = blob(256, 594, 238, 26, 31, 0.05, 14);
		C.push({ plein: [F], art: plat(F, '#5db8ff', 7.5) + reflet('M 70 594 C 90 586, 110 586, 130 594 M 380 604 C 400 596, 420 596, 440 602', 6, 0.9) });
	}
	// les pieds de la baignoire, en pattes de lion dorees
	const PATTE = 'M -26 -30 L 22 -30 C 20 -8, 34 0, 34 14 C 34 24, 26 24, 18 24 L -26 24 C -38 24, -38 6, -24 0 Z';
	if (!flotte) K(...[[150, -1], [362, 1]].map(([x, mx]) => ({ tr: tr(x, 590, 0, 1, mx), plein: [PATTE], art: plat(PATTE, OR, 6.5) + encre('M 4 22 l 0 -10 M 18 22 l 0 -10', 4) })));
	// le robinet
	const ROB = 'M 430 412 L 430 352 C 430 316, 376 316, 376 350 L 376 362';
	K({ trait: [{ d: ROB, w: 28 }], plein: [rond(430, 322, 15)], art: plat(rond(430, 316, 15), ROUGE, 6) + tube(ROB, 28, METAL) });
	// Bob : une boule de plastique, un bec, un ventre ; tout le reste est chapeau
	const CORPS = 'M 200 440 C 188 388, 214 360, 256 360 C 300 360, 324 390, 312 440 Z', TETE = rond(256, 330, 47, 44);
	const BEC = flotte ? 'M 222 336 C 236 326, 274 326, 288 336 C 296 344, 282 350, 256 350 C 230 350, 214 344, 222 336 Z' : 'M 216 344 C 232 328, 278 328, 294 344 C 298 356, 276 352, 255 352 C 234 352, 212 356, 216 344 Z';
	const JAUNE_C = { fond: TEINTE.jaune.light, couleur: JAUNE };
	const col = (ds, o = {}) => colorie(ds, 'jaune', { ...JAUNE_C, H: HB, ...o });
	const AILE = 'M 0 0 C -20 -22, -58 -26, -78 -6 C -64 0, -70 10, -62 14 C -52 14, -52 22, -42 24 C -22 26, -4 18, 0 0 Z';
	const aile = (x, y, rot, mx) => ({ tr: tr(x, y, rot, 1, mx), plein: [AILE], art: plat(AILE, JAUNE, 6.5) + encre('M -48 2 L -30 4', 4) });
	K(aile(210, 404, flotte ? 44 : 8, 1));
	if (flotte) K(aile(302, 404, -44, -1));
	K({ plein: [CORPS], art: col([CORPS]) });
	const visage = flotte
		? encre('M 224 322 C 230 310, 242 310, 248 322 M 266 322 C 272 310, 284 310, 290 322', 6.5) + plat('M 230 342 C 232 372, 280 372, 282 342 Z', LANGUE, 6) + plat(BEC, ORANGE, 6) + joue(216, 344, 10) + joue(297, 344, 10)
		: oeil(234, 318, 17, 236, 322, 7) + `<path d="M 256 306 L 300 300" stroke="${ENCRE}" stroke-width="5"/>` + plat(rond(280, 318, 16, 15), ENCRE, 3) + plat(BEC, ORANGE, 6) + encre('M 222 347 C 238 340, 272 340, 288 347', 4);
	K({ plein: [TETE], art: col([TETE]) + visage });
	// le chapeau : trois fois plus large que lui, galon dore, une tete de mort a bec de canard
	const TH = flotte ? 'translate(14 -40) rotate(6 256 280)' : 'translate(0 -20) rotate(-3 256 280)';
	const CHAPEAU = 'M 12 206 C 62 236, 100 190, 134 136 C 166 86, 206 60, 256 54 C 306 60, 346 86, 378 136 C 412 190, 450 236, 500 206 C 504 280, 424 318, 256 312 C 88 318, 8 280, 12 206 Z';
	const GALON = 'M 12 206 C 8 280, 88 318, 256 312 C 424 318, 504 280, 500 206';
	const PLUME = 'M 372 160 C 356 104, 392 40, 470 10 C 490 30, 492 58, 482 80 L 464 78 L 472 98 C 462 118, 446 134, 430 146 L 416 136 L 414 156 C 402 164, 388 166, 372 160 Z';
	const CRANE = 'M 256 122 C 296 122, 312 150, 308 176 C 306 192, 294 196, 290 210 L 222 210 C 218 196, 206 192, 204 176 C 200 150, 216 122, 256 122 Z';
	const OS = ['M 176 206 L 336 252', 'M 336 206 L 176 252'];
	const boutsOs = [[176, 206], [336, 252], [336, 206], [176, 252]].flatMap(([x, y]) => [[x - 4, y - 8], [x + 4, y + 8]]);
	K(...ensemble(TH, [
		{ plein: [PLUME], art: plat(PLUME, ROUGE, 7) + encre('M 380 152 C 398 104, 426 64, 462 32', 4.5) },
		{ plein: [CHAPEAU], art: plat(CHAPEAU, NUIT, 8) + reflet('M 128 186 C 154 132, 184 100, 220 86', 9, 0.35) + `<path d="${GALON}" fill="none" stroke="${ENCRE}" stroke-width="26"/><path d="${GALON}" fill="none" stroke="${OR}" stroke-width="13"/>` +
			boutsOs.map(([x, y]) => plat(rond(x, y, 10), '#fff', 5.5)).join('') + OS.map((d) => tube(d, 19, '#fff')).join('') + boutsOs.map(([x, y]) => `<path d="${rond(x, y, 7.5)}" fill="#fff"/>`).join('') +
			plat(CRANE, '#fff', 6.5) + plat(rond(234, 164, 13, 15), ENCRE, 3) + plat(rond(280, 164, 13, 15), ENCRE, 3) + plat('M 226 194 C 238 182, 274 182, 286 194 C 296 206, 280 212, 256 212 C 232 212, 216 206, 226 194 Z', ORANGE, 5.5) },
	]));
	// la brosse a dents : un sabre quand il est vexe, une rame quand il croit voguer
	const brosse = (x, y, rot) => {
		const M = 'M 0 -7 L 118 -7 C 130 -7, 130 9, 118 9 L 0 9 C -10 9, -10 -7, 0 -7 Z', P = 'M 86 -7 L 86 -30 L 122 -30 L 122 -7 Z';
		return { tr: tr(x, y, rot), plein: [M, P], art: plat(P, '#fff', 6) + encre('M 98 -28 L 98 -10 M 110 -28 L 110 -10', 3.5) + plat(M, '#3ddc9a', 6.5) };
	};
	if (!flotte) K(brosse(338, 398, -58), aile(296, 398, -14, -1));
	// la baignoire, par-dessus : email ebreche, un hublot en rustine
	const CUVE = 'M 82 426 C 84 520, 118 582, 190 586 L 322 586 C 394 582, 428 520, 430 426 Z', REBORD = 'M 70 406 L 442 406 C 460 406, 460 438, 442 438 L 70 438 C 52 438, 52 406, 70 406 Z';
	const HUBLOT = rond(256, 510, 36);
	K({ plein: [CUVE, REBORD], art: plat(CUVE, EMAIL, 8) + `<path d="M 100 520 C 116 566, 150 582, 190 584 L 322 584 C 380 580, 410 540, 424 470 C 396 540, 330 560, 256 560 C 180 560, 130 548, 100 520 Z" fill="#c3cde2"/>` + encre(CUVE, 8) +
		plat(REBORD, '#fff', 7.5) + `<path d="M 84 430 L 430 430" stroke="#c3cde2" stroke-width="6"/>` + plat(HUBLOT, OR, 6.5) + plat(rond(256, 510, 23), '#8fd0ff', 5) + reflet('M 243 506 C 245 498, 252 494, 258 494', 5, 0.95) +
		encre('M 140 440 L 152 466 L 142 482 L 156 506', 5) + `<g transform="translate(372 500) rotate(-24)">${plat('M -24 -10 L 24 -10 L 24 10 L -24 10 Z', BOIS, 5)}${encre('M -5 -3 l 0 6 M 5 -3 l 0 6', 3.5)}</g>` });
	if (flotte) {
		const V = ecume([[92, 588, 15], [122, 596, 17], [392, 594, 17], [422, 584, 14]]);
		C.push(V, brosse(452, 460, 112));
		const G = [goutte(44, 520, 1.1), goutte(478, 520, 1), goutte(66, 470, 0.8)];
		C.push({ plein: G, art: G.map((d) => plat(d, '#5db8ff', 5)).join('') });
	} else {
		// la bonde pend au bout de sa chaine : c'est par la que tout est parti ; une derniere goutte
		const CH = 'M 96 440 C 74 480, 66 510, 62 540';
		K({ trait: [{ d: CH, w: 9 }], plein: ['M 40 542 L 84 542 L 78 566 L 46 566 Z'], art: encre(CH, 9) + `<path d="${CH}" fill="none" stroke="#fff" stroke-width="4" stroke-dasharray="1 8"/>` + plat('M 40 542 L 84 542 L 78 566 L 46 566 Z', NUIT, 6) });
		const G = goutte(376, 372, 0.85);
		K({ plein: [G], art: plat(G, '#5db8ff', 5) });
	}
	return autocollant(W, HB, C, { tr: 'translate(256 616) scale(0.89) translate(-256 -616)' });
}

// « tete » : le cadre du portrait dans l'image, le meme pour les deux poses
const TETE_BOB = [131, 243, 250, 250];
const BOBS = [
	{ nom: 'bob', flotte: false, quand: 'à sec : le joueur a vidé sa mer, il est vexé' },
	{ nom: 'bob_flotte', flotte: true, quand: 'dernière quête rendue : une flaque sous sa baignoire, il est persuadé que c\'est l\'océan' },
];

// =========================== LES DESSINS DE PAGE : huitre, meduse, diodon, scaphandre, sous-marin ===========================
// Memes regles que dessins3.mjs, pour que le rempli recouvre tout le trait : pas de piece « fin » sur le bord de la silhouette,
// pas de trait « fin » dans le vide, des yeux poses sur une piece.

// --- huitre avare : une dent en or, et sa perle serree a deux bras ; personne n'y touche ---------------------------
const BRAS_H = ruban([[38, 172], [50, 148], [78, 146]], 21, 17), MAIN_H = rond(85, 146, 13);
const HUITRE = {
	w: 232, h: 204, pen: 'rouge',
	pieces: [
		{ d: 'M 16 108 C 4 82, 16 62, 36 58 C 36 32, 62 20, 80 30 C 92 8, 134 6, 148 28 C 168 18, 194 32, 196 56 C 216 60, 228 82, 216 108 Z', c: 'rouge' },
		{ d: 'M 20 102 L 212 102 C 220 132, 206 156, 184 160 L 48 160 C 26 156, 12 132, 20 102 Z', c: 'encre' , plat: true },
		{ d: 'M 34 106 L 45 126 L 56 106 Z', c: 'blanc', plat: true, fin: true }, { d: 'M 60 106 L 71 126 L 82 106 Z', c: 'blanc', plat: true, fin: true },
		{ d: 'M 150 106 L 163 132 L 176 106 Z', c: 'jaune', plat: true, fin: true }, { d: 'M 180 106 L 190 124 L 200 106 Z', c: 'blanc', plat: true, fin: true },
		{ d: 'M 8 134 C 40 156, 78 162, 116 162 C 154 162, 192 156, 224 134 C 232 164, 210 180, 194 182 C 182 198, 160 200, 148 192 C 132 204, 100 204, 84 192 C 72 200, 50 198, 38 182 C 22 180, 0 164, 8 134 Z', c: 'rouge' },
		{ d: rond(116, 142, 34), c: 'blanc' },
		{ d: BRAS_H, c: 'rouge' }, { d: miroir(BRAS_H, 116), c: 'rouge' }, { d: MAIN_H, c: 'rouge' }, { d: miroir(MAIN_H, 116), c: 'rouge' },
	],
	lignes: [{ d: 'M 62 44 L 100 60' }, { d: 'M 168 42 L 134 58' }, { d: 'M 40 70 l 10 8 M 192 68 l -10 8 M 116 18 l 0 14', fin: true }, { d: 'M 62 178 l 4 10 M 98 186 l 2 8 M 134 186 l -2 8 M 170 178 l -4 10', fin: true }],
	yeux: [[84, 78, 16], [148, 76, 14]], pupilles: [[92, 82, 7], [141, 80, 6]],
	reflets: [[106, 124, 5, 9, 50], [46, 84, 4, 9, 20]],
};

// --- meduse au casque : la musique a fond, elle ne vous a pas entendu et ne fera pas repeter ------------------------
// (un dome haut et lisse, des rubans mous, aucun eclair : rien de Meduz) ; les yeux sont des pieces, pour que la paupiere passe dessus
const oeilBlase = (x, y, k) => [{ d: rond(x, y, k), c: 'blanc', fin: true, plat: true }, { d: rond(x - 2, y + k * 0.4, k * 0.36), c: 'encre', fin: true, plat: true }, { d: `M ${f(x - k - 3)} ${f(y + 2)} C ${f(x - k - 1)} ${f(y - k * 1.45)}, ${f(x + k + 1)} ${f(y - k * 1.45)}, ${f(x + k + 3)} ${f(y + 2)} Z`, c: 'bleuClair', fin: true, plat: true }];
const MEDUSE = {
	w: 212, h: 240, pen: 'bleu',
	pieces: [
		{ d: ruban([[54, 128], [36, 160], [60, 190], [38, 226]], 24, 13), c: 'bleuClair' }, { d: ruban([[158, 128], [176, 160], [152, 190], [174, 226]], 24, 13), c: 'bleuClair' },
		{ d: ruban([[90, 132], [78, 170], [100, 200], [86, 234]], 24, 13), c: 'bleuClair' }, { d: ruban([[124, 132], [138, 170], [114, 200], [130, 234]], 24, 13), c: 'bleuClair' },
		{ d: 'M 106 26 C 162 26, 186 76, 184 124 C 184 142, 164 146, 156 132 C 146 148, 126 148, 116 134 C 110 146, 102 146, 96 134 C 86 148, 66 148, 56 132 C 48 146, 28 142, 28 124 C 26 76, 50 26, 106 26 Z', c: 'bleu' },
		{ d: 'M 12 92 C 8 -26, 204 -26, 200 92 L 182 92 C 184 0, 28 0, 30 92 Z', c: 'rouge' },
		{ d: rond(24, 96, 19, 27), c: 'jaune' }, { d: rond(188, 96, 19, 27), c: 'jaune' },
		...oeilBlase(80, 84, 19), ...oeilBlase(134, 82, 16),
	],
	lignes: [{ d: 'M 96 120 L 124 116' }, { d: 'M 62 50 C 72 42, 84 40, 94 42', clair: true, fin: true }, { d: 'M 24 84 l 0 24 M 188 84 l 0 24', fin: true }],
	joues: [[62, 112, 9], [152, 108, 8]],
};

// --- diodon : il compte jusqu'a dix ; les joues pleines, des lunettes noires pour cacher ses yeux ---------------------
// (premiere version, ronde a grands rayons orange : elle se lisait comme un soleil) ; les epines sont courtes, espacees, couleur d'os
const CX_D = 106, CY_D = 118, EPINES = [-140, -52, -26, 40, 65, 90, 115, 140].map((deg) => {
	const a = (deg * Math.PI) / 180, p = (k, d) => `${f(CX_D + Math.cos(a + d) * 86 * k)} ${f(CY_D + Math.sin(a + d) * 74 * k)}`;
	return { d: `M ${p(0.94, -0.18)} L ${p(1.31, 0)} L ${p(0.94, 0.18)} Z`, c: 'creme' };
});
const DIODON = {
	w: 248, h: 220, pen: 'jaune',
	pieces: [
		{ d: 'M 176 116 C 196 108, 208 92, 214 60 C 234 70, 244 90, 238 112 C 246 134, 238 158, 218 170 C 210 144, 198 130, 176 126 Z', c: 'bleu' },
		{ d: 'M 68 62 C 70 32, 92 10, 126 8 C 118 22, 126 40, 144 62 Z', c: 'bleu' },
		...EPINES,
		{ d: rond(CX_D, CY_D, 86, 74), c: 'jaune' },
		{ d: 'M 30 146 C 66 158, 146 158, 182 146 C 168 176, 142 186, 106 186 C 70 186, 44 176, 30 146 Z', c: 'creme', plat: true, fin: true },
		{ d: rond(48, 130, 19), c: 'rose', fin: true }, { d: rond(146, 128, 18), c: 'rose', fin: true },
		{ d: 'M 158 118 C 182 104, 204 112, 208 130 C 196 128, 200 140, 190 142 C 190 150, 178 152, 170 146 C 160 140, 154 128, 158 118 Z', c: 'bleu' },
		{ d: 'M 28 82 L 158 78 L 158 92 C 154 114, 140 120, 127 118 C 112 116, 105 104, 101 94 L 88 95 C 86 108, 77 120, 62 121 C 45 122, 28 112, 28 96 Z', c: 'encre', plat: true },
		{ d: rond(96, 142, 23, 14), c: 'rouge', fin: true }, { d: 'M 82 142 C 90 138, 102 138, 110 142 C 102 146, 90 146, 82 142 Z', c: 'encre', plat: true, fin: true },
	],
	lignes: [{ d: 'M 48 60 L 80 70' }, { d: 'M 142 58 L 112 69' }, { d: 'M 40 92 l 16 -3 M 44 104 l 26 -6 M 116 91 l 14 -3 M 120 103 l 24 -6', clair: true, fin: true },
		{ d: 'M 212 88 L 206 108 M 224 104 L 208 118 M 224 134 L 208 128', fin: true }, { d: 'M 92 54 L 104 28 M 108 54 L 114 36', fin: true, sous: 1 }, { d: 'M 172 126 l 14 -4 M 174 136 l 12 0', fin: true },
		{ d: 'M 60 164 l 5 9 l 5 -9 M 100 168 l 5 9 l 5 -9 M 140 164 l 5 9 l 5 -9', fin: true }],
};

// --- scaphandre : un vieux casque de cuivre ; dedans, un poisson rouge a la barre ------------------------------------
const HUBLOT_S = rond(28, 100, 17, 26);
const SCAPHANDRE = {
	w: 240, h: 244, pen: 'jaune',
	pieces: [
		{ d: 'M 98 24 L 142 24 L 142 40 L 98 40 Z', c: 'acier' }, { d: rect(84, 4, 72, 20, 6), c: 'rouge' },
		{ d: HUBLOT_S, c: 'jaune' }, { d: miroir(HUBLOT_S, 120), c: 'jaune' },
		{ d: 'M 46 176 L 194 176 C 220 184, 236 206, 236 238 L 4 238 C 4 206, 20 184, 46 176 Z', c: 'brun' },
		{ d: rond(120, 104, 84), c: 'orange' },
		{ d: rect(36, 168, 168, 22, 7), c: 'jaune' },
		{ d: rond(120, 102, 60), c: 'jaune' }, { d: rond(120, 102, 46), c: 'bleuClair' },
		{ d: 'M 136 98 L 162 78 L 158 100 L 163 124 Z', c: 'rouge', fin: true },
		{ d: 'M 88 98 C 94 76, 130 74, 144 98 C 132 124, 96 124, 88 98 Z', c: 'rouge', fin: true },
		{ d: anneau(94, 124, 16, 9), c: 'brun', fin: true },
	],
	lignes: [{ d: 'M 94 109 L 94 139 M 79 124 L 109 124', fin: true }, { d: 'M 116 108 L 106 118' }, { d: 'M 92 100 L 102 102', fin: true }, { d: 'M 96 82 L 114 86', fin: true },
		{ d: 'M 56 179 l 2 0 M 88 179 l 2 0 M 120 179 l 2 0 M 152 179 l 2 0 M 184 179 l 2 0' }, { d: 'M 120 47 l 0 3 M 120 154 l 0 3 M 65 102 l 3 0 M 172 102 l 3 0 M 82 64 l 2 2 M 158 64 l -2 2 M 82 140 l 2 -2 M 158 140 l -2 -2' },
		{ d: 'M 60 206 C 60 220, 60 226, 60 232 M 180 206 C 180 220, 180 226, 180 232 M 96 214 L 144 214', fin: true }, { d: 'M 52 70 C 58 56, 68 46, 80 38', clair: true }, { d: 'M 138 66 C 146 70, 152 76, 156 82', clair: true, fin: true }],
	yeux: [[108, 95, 8.5]], pupilles: [[106, 97, 4]],
};

// --- sous-marin en boite de conserve : couvercle mal ouvert, dents de sardine, un periscope qui louche ----------------
const SOUSMARIN = {
	w: 262, h: 214, pen: 'rouge',
	pieces: [
		{ d: 'M 232 132 C 222 104, 246 92, 256 108 C 260 120, 250 132, 242 138 C 254 144, 262 158, 254 170 C 242 184, 222 170, 232 144 Z', c: 'jaune' },
		{ d: 'M 170 96 C 200 92, 226 76, 224 38 C 214 44, 204 34, 192 42 C 194 62, 182 76, 160 82 Z', c: 'acier' }, { d: anneau(214, 26, 17, 8), c: 'jaune' },
		{ d: 'M 108 96 L 108 40 L 134 40 L 134 96 Z', c: 'acier' },
		{ d: 'M 68 6 L 142 6 C 156 6, 156 54, 142 54 L 68 54 C 54 54, 54 6, 68 6 Z', c: 'rouge' },
		{ d: 'M 40 88 L 212 88 C 232 88, 232 200, 212 200 L 40 200 Z', c: 'rouge' },
		{ d: 'M 82 88 L 188 88 L 188 200 L 82 200 Z', c: 'creme', plat: true },
		{ d: 'M 40 82 C 58 82, 66 108, 66 144 C 66 180, 58 206, 40 206 C 18 206, 6 178, 6 144 C 6 110, 18 82, 40 82 Z', c: 'gris' },
		{ d: rond(35, 144, 17, 40), c: 'acier', fin: true },
		{ d: 'M 92 126 C 116 134, 154 134, 178 126 C 178 164, 158 180, 135 180 C 112 180, 92 164, 92 126 Z', c: 'encre', plat: true },
		{ d: 'M 98 129 L 108 146 L 118 132 L 127 148 L 136 132 L 145 148 L 154 132 L 163 146 L 172 129 C 154 134, 116 134, 98 129 Z', c: 'blanc', plat: true, fin: true },
		{ d: 'M 114 170 C 120 156, 150 156, 156 170 C 146 178, 124 178, 114 170 Z', c: 'rose', plat: true, fin: true },
	],
	lignes: [{ d: 'M 202 98 C 208 120, 208 168, 202 190', fin: true }, { d: 'M 92 108 l 14 -6 M 178 108 l -14 -6', fin: true }, { d: 'M 114 64 l 14 0 M 114 76 l 14 0', fin: true }, { d: 'M 212 100 C 218 120, 218 140, 216 154', clair: true, fin: true }],
	yeux: [[86, 30, 17], [124, 30, 15]], pupilles: [[95, 33, 7], [116, 33, 6]],
};

const DESSINS = [
	{ nom: 'huitre', def: HUITRE, px: 384, studs: 6, taille: 'petit', couleur: 'rouge' },
	{ nom: 'meduse', def: MEDUSE, px: 384, studs: 6, taille: 'petit', couleur: 'bleu' },
	{ nom: 'diodon', def: DIODON, px: 384, studs: 6, taille: 'petit', couleur: 'jaune' },
	{ nom: 'scaphandre', def: SCAPHANDRE, px: 512, studs: 8, taille: 'moyen', couleur: 'jaune' },
	{ nom: 'sousmarin', def: SOUSMARIN, px: 512, studs: 8, taille: 'moyen', couleur: 'rouge' },
];

// Cette methode permet de lister les images de ce module : gribouillis, bords calcules, monstre, personnage, dessins de page.
export function images() {
	const out = [], T = 512 + 2 * MARGE;
	for (const p of PERSOS) for (const pose of ['repos', 'peinture']) {
		out.push({ groupe: 'gribouillis', nom: `${p.nom}_${pose}`, W, H, svg: p.fn(pose), studs: [3.4, 3.4], famille: p.nom, pose, couleur: p.couleur, meta: { role: p.famille, rarete: p.rarete } });
	}
	for (const p of PERSOS) for (const pose of ['repos', 'peinture']) {
		out.push({ groupe: 'bords', nom: `${p.nom}_${pose}_bord`, W: T, H: T, svg: p.fn(pose, bordRarete(p.rarete)), studs: [4.25, 4.25], famille: p.nom, pose, version: 'bord',
			meta: { rarete: p.rarete, pour: `gribouillis/${p.nom}_${pose}`, usage: 'a poser derriere l\'image, meme centre, taille multipliee par 1,25' } });
	}
	for (const pose of ['repos', 'attaque', 'touche']) out.push({ groupe: 'monstres', nom: `perfo_${pose}`, W, H, svg: perfo(pose), studs: [8, 8], famille: 'perfo', pose, meta: { role: 'monstre', anglais: 'Punch Fish', lieu: 'The Deep End' } });
	for (const b of BOBS) out.push({ groupe: 'personnages', nom: b.nom, W, H: HB, svg: bob(b.flotte), studs: [5.6, 7], famille: 'bob', meta: { role: 'quete', lieu: 'The Deep End', quand: b.quand, tete: TETE_BOB } });
	for (const D of DESSINS) for (const version of ['trait', 'rempli']) {
		out.push({ groupe: 'page', nom: `${D.nom}_${version}`, W: D.px, H: D.px, svg: dessin(D.def, version, D.px, D.px, { marge: D.px * 0.07 }), studs: [D.studs, D.studs], famille: D.nom, version, taille: D.taille, couleur: D.couleur, meta: { lieu: 'deep' } });
	}
	return out;
}
