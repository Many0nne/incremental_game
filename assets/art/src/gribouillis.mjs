// Les 4 gribouillis du depart, en autocollants : Blot, Zippy, Grumpf, Plume. De vrais petits monstres, deux poses chacun.
// Image 512 x 512, sol au bas de l'image (y = 488 avant le bord blanc), personnage centre sur x = 256, meme cadrage par pose.
import { autocollant, feutre, eclat, rond, f, ENCRE, TEINTE } from './style.mjs';

const W = 512, H = 512, E = 7.5;
const LANGUE = '#ff6f9c';

// --- petits outils de dessin a l'encre ---
export const encre = (d, w = E) => `<path d="${d}" fill="none" stroke="${ENCRE}" stroke-width="${w}"/>`;
export const plat = (d, fill, w = E) => `<path d="${d}" fill="${fill}" stroke="${ENCRE}" stroke-width="${w}"/>`;
export const colorie = (ds, teinte, o = {}) => feutre(ds, teinte, { W, H, ...o }) + ds.map((d) => encre(d, o.w)).join('');
export const oeil = (x, y, r, px, py, pr) => `<circle cx="${x}" cy="${y}" r="${r}" fill="#fff" stroke="${ENCRE}" stroke-width="5.5"/>` +
	`<circle cx="${px}" cy="${py}" r="${pr}" fill="${ENCRE}"/><circle cx="${f(px - pr * 0.34)}" cy="${f(py - pr * 0.38)}" r="${f(pr * 0.36)}" fill="#fff"/>`;
export const tube = (d, w, couleur) => `<path d="${d}" fill="none" stroke="${ENCRE}" stroke-width="${w}"/><path d="${d}" fill="none" stroke="${couleur}" stroke-width="${w - 2 * 3.6}"/>`;
export const tr = (x, y, rot = 0, k = 1, mx = 1) => `translate(${x},${y}) rotate(${rot}) scale(${f(k * mx)},${k})`;
const ECH = (k) => ({ tr: `translate(256 488) scale(${k}) translate(-256 -488)` });

// Cette methode permet de dessiner une cicatrice de gomme : une trainee pale, recousue de quelques points.
export function cicatrice(x, y, rot, L) {
	let pts = '';
	for (let i = -1; i <= 1; i++) pts += `M ${f(i * L * 0.28)} -8 L ${f(i * L * 0.28 + 3)} 8 `;
	return `<g transform="translate(${x},${y}) rotate(${rot})"><ellipse rx="${L / 2 + 8}" ry="11" fill="#fff" opacity=".62"/>` +
		`<path d="M ${-L / 2} 0 L ${L / 2} 0" fill="none" stroke="${ENCRE}" stroke-width="4"/><path d="${pts}" fill="none" stroke="${ENCRE}" stroke-width="3.5"/></g>`;
}

// Cette methode permet d'accrocher un trombone en guise de piercing (calque a part, avec son propre bord).
export function trombone(x, y, rot, k = 1) {
	const d = 'M 0 0 L 0 20 C 0 29, 12 29, 12 20 L 12 -4 C 12 -10, 4 -10, 4 -4 L 4 14';
	return { tr: tr(x, y, rot, k), trait: [{ d, w: 7 }], art: `<path d="${d}" fill="none" stroke="${ENCRE}" stroke-width="7"/><path d="${d}" fill="none" stroke="#d7dce8" stroke-width="3"/>` };
}

// Cette methode permet de tracer une rangee de dents pointues entre deux abscisses (pointe vers le bas si h > 0).
export function dents(x1, x2, y, h, n) {
	let d = `M ${x1} ${y}`;
	const pas = (x2 - x1) / n;
	for (let i = 0; i < n; i++) d += ` L ${f(x1 + pas * (i + 0.5))} ${y + h} L ${f(x1 + pas * (i + 1))} ${y}`;
	return d + ' Z';
}

// Cette methode permet de poser un pinceau : manche du point (x, y) vers l'angle donne, pointe chargee de peinture.
export function pinceau(x, y, angle, L, teinte) {
	const manche = `M 0 0 L ${L - 40} 0`;
	const virole = `M ${L - 42} -12 L ${L - 22} -14 L ${L - 22} 14 L ${L - 42} 12 Z`;
	const pointe = `M ${L - 22} -15 C ${L - 4} -21, ${L + 16} -13, ${L + 27} -1 C ${L + 17} 13, ${L - 2} 20, ${L - 22} 15 Z`;
	return {
		tr: tr(x, y, angle), plein: [virole, pointe], trait: [{ d: manche, w: 16 }],
		art: tube(manche, 16, '#e9b26a') + plat(virole, '#cfd5e4', 5.5) + plat(pointe, TEINTE[teinte].base, 6) +
			`<path d="M ${L - 12} -8 C ${L} -11, ${L + 9} -8, ${L + 15} -3" fill="none" stroke="#fff" stroke-width="4" opacity=".8"/>`,
	};
}

// =========================== BLOT : la goutte d'encre gourmande (Peintre) ===========================
function blot(pose, rendu = autocollant) {
	const CORPS = 'M 212 182 C 224 138, 258 108, 306 90 C 290 120, 298 148, 320 172 C 384 212, 416 280, 404 358 C 392 438, 330 476, 256 476 C 182 476, 120 438, 108 358 C 98 284, 146 220, 212 182 Z';
	const COULURES = ['M 118 386 C 112 420, 110 446, 121 449 C 133 447, 133 420, 132 396 Z', 'M 378 402 C 376 430, 376 452, 386 455 C 398 452, 396 428, 394 398 Z', 'M 150 430 C 147 446, 147 458, 154 460 C 162 458, 162 446, 160 434 Z'];
	const PIED_G = 'M 166 462 C 146 470, 146 490, 170 490 L 228 490 C 246 488, 244 468, 228 462 Z';
	const PIED_D = 'M 284 462 C 268 468, 266 488, 284 490 L 342 490 C 366 490, 366 470, 346 462 Z';
	const BRAS_G = 'M 124 318 C 96 332, 94 374, 122 386 C 146 392, 156 366, 148 342 C 144 328, 136 318, 124 318 Z';
	const ventre = `<ellipse cx="252" cy="410" rx="82" ry="52" fill="#dff0ff" opacity=".9"/>`;
	const meche = `<path d="M 232 176 C 244 150, 262 132, 284 120" fill="none" stroke="#fff" stroke-width="7" opacity=".75"/>`;
	const fonce = { fond: TEINTE.bleu.base, couleur: TEINTE.bleu.dark };
	const paupiere = (x, y, r, pente) => `<path d="M ${x - r - 3} ${y + pente} C ${x - r} ${y - r * 1.3}, ${x + r} ${y - r * 1.3}, ${x + r + 3} ${y - pente} Z" fill="${TEINTE.bleu.base}" stroke="${ENCRE}" stroke-width="6"/>`;
	const C = [];
	C.push({ plein: [PIED_G, PIED_D], art: colorie([PIED_G, PIED_D], 'bleu', fonce) });
	C.push({ plein: COULURES, art: colorie(COULURES, 'bleu', fonce) });
	C.push({ plein: [CORPS], art: colorie([CORPS], 'bleu', { dessus: ventre + meche }) + cicatrice(176, 250, -62, 46) });
	if (pose === 'repos') {
		// il leche son pinceau comme une glace, l'oeil mi-clos, toutes dents dehors
		const BOUCHE = 'M 204 318 C 226 328, 262 328, 288 314 C 288 350, 266 368, 242 368 C 220 368, 204 346, 204 318 Z';
		const LANGUE_D = 'M 236 350 C 256 334, 288 340, 310 322 C 322 312, 330 288, 346 286 C 362 286, 364 308, 354 326 C 336 362, 292 378, 258 370 C 244 366, 232 358, 236 350 Z';
		const BRAS_D = 'M 398 348 C 426 360, 426 404, 396 412 C 370 416, 354 396, 362 372 C 368 356, 382 346, 398 348 Z';
		C.push({
			art: oeil(214, 268, 31, 222, 280, 12) + oeil(284, 266, 23, 290, 276, 9) + paupiere(214, 268, 31, 5) + paupiere(284, 266, 23, -4) +
				plat(BOUCHE, ENCRE) + plat(dents(210, 282, 321, 15, 5), '#fff', 4) + plat(LANGUE_D, LANGUE, 6) + `<path d="M 262 356 C 292 352, 320 338, 338 310" fill="none" stroke="#d23f73" stroke-width="4"/>` +
				plat('M 222 428 c 12 -10 30 -2 24 12 c -6 12 -28 8 -24 -12 z', TEINTE.rouge.base, 5) + plat(rond(272, 444, 6), TEINTE.rouge.base, 4.5),
		});
		C.push(pinceau(374, 424, -97, 160, 'rouge'));
		C.push({ plein: [BRAS_D, BRAS_G], art: colorie([BRAS_D, BRAS_G], 'bleu') });
		C.push({ plein: [rond(388, 240, 8)], art: plat('M 388 228 C 380 240, 380 250, 388 251 C 396 250, 396 240, 388 228 Z', TEINTE.rouge.base, 5) });
	} else {
		// il peint : un oeil rond sur la pointe du pinceau, l'autre plisse, sourire de requin
		const BRAS_D = 'M 392 330 C 426 328, 448 354, 440 378 C 432 398, 402 394, 384 376 C 370 360, 376 334, 392 330 Z';
		const TRACE = 'M 392 474 C 422 462, 452 462, 480 472';
		const SOURIRE = 'M 200 314 C 226 330, 268 330, 296 308 C 294 344, 268 362, 246 362 C 222 362, 204 342, 200 314 Z';
		C.push({ trait: [{ d: TRACE, w: 16 }], art: `<path d="${TRACE}" fill="none" stroke="${ENCRE}" stroke-width="16"/><path d="${TRACE}" fill="none" stroke="${TEINTE.rouge.base}" stroke-width="9"/>` });
		C.push({
			art: oeil(212, 266, 32, 224, 278, 13) + oeil(284, 266, 22, 292, 274, 9) + paupiere(284, 266, 22, -7) + encre('M 178 226 C 194 216, 216 218, 232 230', 8) +
				plat(SOURIRE, '#fff') + encre('M 222 322 L 224 352 M 244 326 L 245 360 M 266 324 L 266 356 M 284 316 L 283 344', 4) + encre('M 204 338 C 232 346, 268 344, 292 332', 4) +
				plat('M 276 338 C 280 360, 306 360, 306 336 C 302 324, 284 324, 276 338 Z', LANGUE, 5.5) +
				plat('M 216 430 c 12 -10 30 -2 24 12 c -6 12 -28 8 -24 -12 z', TEINTE.rouge.base, 5) + plat(rond(196, 404, 6), TEINTE.rouge.base, 4.5),
		});
		C.push(pinceau(404, 348, 62, 132, 'rouge'));
		C.push({ plein: [BRAS_D, BRAS_G], art: colorie([BRAS_D, BRAS_G], 'bleu') });
	}
	C.push(trombone(318, 128, 38, 1.1));
	return rendu(W, H, C);
}

// =========================== ZIPPY : l'etincelle a casquette (Supporter) ===========================
function zippy(pose, rendu = autocollant) {
	const CHAUSSURE = 'M 0 0 C -4 -24, 20 -26, 27 -13 C 46 -13, 60 -6, 60 7 C 60 13, 54 16, 48 16 L 2 16 C -7 16, -7 4, 0 0 Z';
	const chaussure = (x, y, rot, mx = 1) => ({
		tr: tr(x, y, rot, 1, mx), plein: [CHAUSSURE],
		art: plat(CHAUSSURE, TEINTE.rouge.base, 6) + `<path d="M 30 -11 C 44 -11, 56 -5, 58 4 L 34 4 Z" fill="#fff" stroke="${ENCRE}" stroke-width="4"/>` + encre('M 0 9 L 58 9', 3.5),
	});
	const MEGA = ['M -12 -11 L 0 -11 L 0 11 L -12 11 Z', 'M 0 -11 L 46 -36 L 46 36 L 0 11 Z', 'M 46 -39 L 57 -41 L 57 41 L 46 39 Z'];
	const megaphone = (x, y, rot, k) => ({
		tr: tr(x, y, rot, k), plein: MEGA,
		art: plat(MEGA[0], TEINTE.rouge.base, 5.5 / k) + plat(MEGA[1], '#e6ecf7', 5.5 / k) + `<path d="M 4 -7 L 42 -27 L 42 -8 L 4 0 Z" fill="#fff"/>` + plat(MEGA[2], TEINTE.rouge.base, 5.5 / k) +
			plat(eclat(28, 8, 11, 5, 5, 2, -1.57, 0), TEINTE.bleu.base, 3 / k),
	});
	const jambe = (d) => ({ trait: [{ d, w: 13 }], art: encre(d, 13) });
	const bras = (d, mx, my) => ({ trait: [{ d, w: 11 }], plein: [rond(mx, my, 14)], art: encre(d, 11) + colorie([rond(mx, my, 14)], 'jaune', { w: 6 }) });
	const CX = 256, CY = 214;
	const CORPS = eclat(CX, CY, 104, 76, 11, 5, -0.2);
	// casquette a l'envers : calotte, visiere vers l'arriere, petite ouverture du serre-tete sur le front
	const CALOTTE = 'M 190 152 C 186 96, 322 92, 322 148 C 284 136, 228 138, 190 152 Z', VISIERE = 'M 196 150 C 168 142, 140 146, 124 160 C 148 172, 176 168, 200 160 Z';
	const casquette = { plein: [CALOTTE, VISIERE], art: plat(VISIERE, TEINTE.bleu.dark) + plat(CALOTTE, TEINTE.bleu.base) + plat('M 236 141 C 242 126, 272 126, 278 140 C 264 137, 250 137, 236 141 Z', TEINTE.jaune.base, 5) +
		`<path d="M 208 128 C 228 110, 262 104, 292 110" fill="none" stroke="#fff" stroke-width="6" opacity=".6"/>` + plat(rond(256, 100, 7), TEINTE.rouge.base, 4.5) };
	const trait = (d, w = 9) => ({ trait: [{ d, w }], art: encre(d, w) });
	const visage = (ox, oy, bouche) => oeil(228 + ox, 204 + oy, 25, 236 + ox, 206 + oy, 7) + oeil(284 + ox, 202 + oy, 25, 292 + ox, 204 + oy, 7) + bouche + cicatrice(318, 246, 30, 30);
	const C = [];
	if (pose === 'repos') {
		// il court en rond : penche en avant, une jambe loin derriere, megaphone brandi
		const T = `rotate(9 ${CX} ${CY})`;
		C.push(trait('M 44 196 L 96 196'), trait('M 34 246 L 82 246'), trait('M 52 296 L 100 296'));
		const NUEE = 'M 36 478 C 22 462, 40 444, 58 452 C 64 434, 94 438, 94 456 C 112 456, 114 480, 96 482 L 46 482 C 38 482, 36 480, 36 478 Z';
		C.push({ plein: [NUEE], art: plat(NUEE, '#fff', 5.5) });
		C.push(jambe('M 242 300 C 226 336, 206 372, 188 392 C 166 404, 138 408, 116 406'), jambe('M 270 302 C 300 330, 332 360, 342 380 C 350 412, 352 442, 352 470'));
		C.push(chaussure(108, 416, -104), chaussure(338, 472, 0));
		C.push(bras('M 172 236 C 146 248, 126 270, 116 294', 114, 298));
		C.push(bras('M 344 202 C 370 190, 388 168, 396 146', 398, 140));
		C.push(megaphone(404, 126, -36, 1));
		C.push({
			tr: T, plein: [CORPS],
			art: colorie([CORPS], 'jaune') + visage(0, 0,
				plat('M 208 240 C 236 256, 282 256, 308 236 C 304 278, 278 294, 258 294 C 234 294, 212 276, 208 240 Z', '#fff') + encre('M 232 250 L 234 286 M 256 252 L 257 294 M 282 248 L 280 284', 4) +
				plat('M 240 251 L 256 252 L 256 270 L 241 268 Z', ENCRE, 3)) +
				plat('M 338 150 C 330 162, 330 172, 338 173 C 346 172, 346 162, 338 150 Z', '#bfe6ff', 4.5),
		});
		C.push({ ...casquette, tr: T });
	} else {
		// il encourage : saut, megaphone a la bouche, pompon en l'air
		C.push(trait('M 420 196 L 456 170'), trait('M 428 250 L 476 250'), trait('M 420 304 L 456 330'));
		C.push(trait('M 196 484 L 226 484', 8), trait('M 286 484 L 316 484', 8));
		C.push(jambe('M 238 302 C 212 328, 194 352, 192 374 C 200 398, 214 418, 228 434'), jambe('M 274 302 C 300 328, 318 352, 320 374 C 312 398, 298 418, 286 434'));
		C.push(chaussure(232, 438, 8, -1), chaussure(282, 438, -8));
		const POMPON = eclat(108, 84, 44, 26, 13, 21);
		C.push({ trait: [{ d: 'M 176 186 C 150 168, 130 140, 120 112', w: 11 }], art: encre('M 176 186 C 150 168, 130 140, 120 112', 11) });
		C.push({ plein: [POMPON], art: colorie([POMPON], 'rouge', { pas: 30, ep: 18, w: 6 }) });
		C.push({ plein: [CORPS], art: colorie([CORPS], 'jaune') + visage(-6, -4, plat('M 228 244 C 228 226, 276 226, 278 246 C 278 272, 228 274, 228 244 Z', ENCRE)) });
		C.push(casquette);
		C.push(megaphone(286, 250, 0, 1.95));
		C.push({ plein: [rond(322, 290, 15)], art: colorie([rond(322, 290, 15)], 'jaune', { w: 6 }) });
	}
	return rendu(W, H, C, ECH(0.94));
}

// =========================== GRUMPF : le gros bloc grognon (Bagarreur) ===========================
function grumpf(pose, rendu = autocollant) {
	const CORPS = 'M 138 236 C 132 172, 186 138, 270 138 C 354 138, 408 172, 402 236 C 414 318, 406 398, 384 446 C 362 470, 178 470, 156 446 C 134 398, 126 318, 138 236 Z';
	const CORNE_G = 'M 170 170 L 150 122 L 166 128 L 158 104 L 212 144 Z', CORNE_D = 'M 370 170 L 394 106 L 328 144 Z';
	const JAMBE_G = 'M 190 450 L 186 476 C 168 478, 166 490, 180 490 L 238 490 C 248 490, 248 478, 240 476 L 242 450 Z';
	const JAMBE_D = 'M 298 450 L 300 476 C 292 478, 292 490, 302 490 L 360 490 C 374 490, 372 478, 354 476 L 350 450 Z';
	const GANT = ['M 44 -28 L 70 -24 L 70 26 L 44 30 Z', 'M -50 0 C -52 -34, -22 -52, 10 -46 C 40 -42, 50 -18, 48 6 C 46 36, 20 50, -10 46 C -36 44, -50 26, -50 0 Z', 'M -14 -40 C -12 -64, 26 -66, 30 -40 C 24 -30, -6 -30, -14 -40 Z'];
	const PICS = ['M 48 -30 L 56 -46 L 64 -28 Z', 'M 48 32 L 57 48 L 66 30 Z'];
	const gant = (x, y, rot, peinture) => ({
		tr: tr(x, y, rot), plein: [...GANT, ...PICS],
		art: PICS.map((d) => plat(d, '#fff', 4.5)).join('') + plat(GANT[0], ENCRE, 5.5) + plat(GANT[1], peinture || TEINTE.violet.base) + plat(GANT[2], peinture || TEINTE.violet.base, 6) +
			`<path d="M -34 -14 C -26 -30, -6 -36, 10 -32" fill="none" stroke="#fff" stroke-width="6" opacity=".7"/>` + encre('M -22 26 C -6 34, 16 32, 30 20', 4.5) +
			`<path d="M 57 -18 L 57 20" stroke="#fff" stroke-width="4" stroke-dasharray="1 9" fill="none"/>`,
	});
	const bras = (d) => ({ trait: [{ d, w: 40 }], art: `<path d="${d}" fill="none" stroke="${ENCRE}" stroke-width="40"/><path d="${d}" fill="none" stroke="${TEINTE.rouge.base}" stroke-width="25"/>` });
	const SOURCIL = 'M 194 230 C 222 250, 250 256, 270 252 C 290 256, 318 250, 346 230 L 348 254 C 320 274, 290 280, 270 274 C 250 280, 220 274, 192 254 Z';
	const COEUR = 'M 270 446 C 250 432, 242 416, 250 406 C 257 397, 268 402, 270 411 C 272 402, 283 397, 290 406 C 298 416, 290 432, 270 446 Z';
	const PANSEMENT = 'M 304 186 L 350 172 L 355 190 L 309 204 Z';
	// machoire en avant : une rangee de dents du bas, deux crocs qui depassent
	const machoire = (dy) => plat(`M 206 ${352 + dy} C 238 ${338 + dy}, 302 ${338 + dy}, 334 ${352 + dy} L 328 ${376 + dy} C 296 ${388 + dy}, 244 ${388 + dy}, 212 ${376 + dy} Z`, '#fff', 6) +
		encre(`M 236 ${346 + dy} L 236 ${380 + dy} M 258 ${343 + dy} L 258 ${383 + dy} M 282 ${343 + dy} L 282 ${383 + dy} M 304 ${346 + dy} L 304 ${380 + dy}`, 4) +
		plat(`M 214 ${356 + dy} L 226 ${322 + dy} L 240 ${350 + dy} Z`, '#fff', 5) + plat(`M 300 ${350 + dy} L 314 ${322 + dy} L 326 ${356 + dy} Z`, '#fff', 5);
	const visage = (px, py, dy) => oeil(232, 282, 18, 232 + px, 286 + py, 7.5) + oeil(308, 282, 18, 308 + px, 286 + py, 7.5) + plat(SOURCIL, ENCRE, 5) +
		cicatrice(206, 268, 80, 70) + encre('M 258 318 l 1 3', 6.5) + encre('M 282 318 l -1 3', 6.5) + machoire(dy) +
		`<path d="${COEUR}" fill="#ffd0e0" stroke="${ENCRE}" stroke-width="4.5" stroke-dasharray="8 6"/>` +
		plat(PANSEMENT, '#ffe2b8', 5) + encre('M 322 186 l 1 3 M 334 182 l 1 3', 3.5);
	const C = [];
	C.push({ plein: [JAMBE_G, JAMBE_D], art: plat(JAMBE_G, ENCRE) + plat(JAMBE_D, ENCRE) + `<path d="M 180 484 L 238 484 M 302 484 L 360 484" stroke="#fff" stroke-width="3.5" fill="none"/>` });
	C.push({ plein: [CORNE_G, CORNE_D], art: plat(CORNE_G, '#ffeeb8') + plat(CORNE_D, '#ffeeb8') });
	C.push(trombone(366, 118, 150, 1.15));
	if (pose === 'repos') {
		// il boxe le vide : direct du gauche, garde haute, furieux pour rien
		C.push(bras('M 160 300 C 140 292, 124 284, 108 278'));
		C.push({ plein: [CORPS], art: colorie([CORPS], 'rouge') + visage(-3, 2, 0) });
		C.push(gant(74, 270, 4));
		C.push(gant(414, 300, 200));
		const A = 'M 34 190 C 54 180, 80 178, 102 186', B = 'M 32 352 C 54 362, 80 362, 102 354';
		C.push({ trait: [{ d: A, w: 8 }, { d: B, w: 8 }], art: encre(A, 8) + encre(B, 8) });
		const BOUFFEE = 'M 404 196 C 396 182, 410 170, 424 176 C 430 164, 452 168, 452 182 C 466 184, 466 204, 452 206 L 414 206 C 406 206, 402 202, 404 196 Z';
		C.push({ plein: [BOUFFEE], art: plat(BOUFFEE, '#fff', 5.5) });
	} else {
		// il peint a coups de poing : le gant trempe dans la peinture s'ecrase, et il en est presque content
		const TACHE = eclat(428, 430, 52, 30, 10, 33, 0.3);
		C.push({ plein: [TACHE], art: plat(TACHE, TEINTE.jaune.base, 6) });
		C.push(bras('M 164 262 C 150 244, 138 226, 126 210'));
		C.push(gant(108, 186, 52));
		C.push({ plein: [CORPS], art: colorie([CORPS], 'rouge') + visage(5, 4, -4) });
		C.push(bras('M 388 318 C 398 338, 404 356, 410 374'));
		C.push(gant(414, 404, 236, TEINTE.jaune.base));
		C.push({ plein: [rond(486, 392, 7), rond(366, 478, 6)], art: plat(rond(486, 392, 7), TEINTE.jaune.base, 4.5) + plat(rond(366, 478, 6), TEINTE.jaune.base, 4.5) });
	}
	return rendu(W, H, C, ECH(0.95));
}

// =========================== PLUME : la grande reveuse au casque (Porteur) ===========================
function plume(pose, rendu = autocollant) {
	const CORPS = 'M 252 250 C 300 250, 340 296, 338 346 C 336 396, 300 420, 254 420 C 208 420, 172 396, 170 346 C 168 296, 204 250, 252 250 Z';
	const COU = 'M 232 280 C 224 230, 244 198, 256 160 L 300 172 C 290 208, 276 238, 286 284 Z';
	const TETE = 'M 288 80 C 318 78, 340 100, 338 128 C 336 156, 312 174, 284 172 C 256 170, 236 150, 238 122 C 240 98, 262 82, 288 80 Z';
	const BEC = 'M 328 104 L 380 82 L 340 138 Z';
	// crete en pics, teinte en rose : plus iroquoise que plumeau
	const CRETE = ['M 252 104 L 176 84 L 232 78 L 190 40 L 252 66 L 238 14 L 280 62 L 292 18 L 302 82 Z'];
	const QUEUE = ['M 182 366 L 110 400 L 150 372 L 96 362 L 156 348 L 112 322 L 182 334 Z'];
	const AILE_G = 'M 190 326 C 168 304, 174 272, 198 256 C 210 268, 212 302, 206 328 Z', AILE_D = 'M 320 322 C 342 300, 336 268, 312 252 C 300 264, 298 298, 304 324 Z';
	const BOTTE = 'M -12 -34 L 12 -34 L 13 -8 C 34 -8, 40 2, 38 12 L -14 12 Z';
	const botte = (x, y, mx = 1) => ({ tr: tr(x, y, 0, 1, mx), plein: [BOTTE], art: plat(BOTTE, ENCRE) + `<path d="M -14 9 L 38 9" stroke="#d7dce8" stroke-width="5" fill="none"/><path d="M -6 -22 L 6 -22 M -6 -12 L 6 -12" stroke="#fff" stroke-width="3" fill="none"/>` });
	// collants rayes
	const jambe = (d) => ({ trait: [{ d, w: 14 }], art: tube(d, 14, '#fff') + `<path d="${d}" fill="none" stroke="${ENCRE}" stroke-width="7" stroke-dasharray="7 9" stroke-linecap="butt"/>` });
	const SEAU = 'M -34 0 L 34 0 L 28 58 C 28 68, -28 68, -28 58 Z';
	// seau : (x, y) = milieu du bord haut ; plein = dome de peinture ; rot = balancement
	const seau = (x, y, rot, teinte, plein) => {
		const dome = 'M -31 2 C -28 -22, 28 -22, 31 2 Z', anse = 'M -30 4 C -30 -40, 30 -40, 30 4';
		return {
			tr: tr(x, y, rot), plein: [SEAU, ...(plein ? [dome] : [])], trait: [{ d: anse, w: 5 }, { d: 'M 0 -30 L 0 -58', w: 5 }],
			art: encre('M 0 -30 L 0 -58', 5) + encre(anse, 5) + (plein ? plat(dome, TEINTE[teinte].base, 6) : '') + plat(SEAU, '#eef1f7') +
				`<path d="M -32 18 L 32 18 L 30 40 L -30 40 Z" fill="${TEINTE[teinte].base}" stroke="${ENCRE}" stroke-width="4.5"/>` +
				`<ellipse cx="0" cy="1" rx="34" ry="7" fill="${plein ? TEINTE[teinte].base : '#cfd5e4'}" stroke="${ENCRE}" stroke-width="5.5"/>` +
				`<path d="M -22 10 L -20 52" stroke="#fff" stroke-width="5" opacity=".85" fill="none"/>`,
		};
	};
	const goutteD = (x, y, k = 1) => `M ${x} ${y} C ${x - 9 * k} ${y + 13 * k}, ${x - 10 * k} ${y + 24 * k}, ${x} ${y + 26 * k} C ${x + 10 * k} ${y + 24 * k}, ${x + 9 * k} ${y + 13 * k}, ${x} ${y} Z`;
	const C = [];
	const reveuse = pose === 'repos';
	// la tete : tres en l'air quand elle reve, droit devant quand elle porte
	const T_HAUT = reveuse ? 'rotate(7 256 420)' : '';
	const T_TETE = `${T_HAUT} rotate(${reveuse ? -10 : 20} 268 176)`;
	if (reveuse) {
		// la musique a fond, le nez en l'air : elle s'emmele les bottes et renverse un seau
		C.push(jambe('M 236 412 C 250 428, 276 444, 296 456'), jambe('M 280 412 C 262 428, 240 444, 222 456'));
		C.push(botte(296, 478, -1), botte(222, 478));
	} else {
		// elle porte ses seaux pleins, a grands pas, sans en perdre une goutte
		C.push(jambe('M 236 412 C 228 428, 216 444, 206 456'), jambe('M 278 412 C 288 428, 298 444, 308 456'));
		C.push(botte(206, 478), botte(308, 478, -1));
	}
	C.push({ tr: T_HAUT, plein: QUEUE, art: QUEUE.map((d) => plat(d, TEINTE.rose.base, 6)).join('') });
	C.push({ tr: T_HAUT, plein: [CORPS], art: colorie([CORPS], 'violet', { dessus: `<ellipse cx="256" cy="372" rx="50" ry="36" fill="#f1e9ff" opacity=".9"/>` }) + cicatrice(300, 318, -30, 34) });
	C.push({ tr: T_TETE, plein: [COU], art: colorie([COU], 'violet') + encre('M 240 236 L 284 246 M 246 214 L 288 224', 5) });
	// la palanche et ses seaux
	const PERCHE = reveuse ? 'M 46 236 C 160 244, 352 262, 466 300' : 'M 48 268 C 160 254, 352 252, 464 264';
	C.push({ tr: T_HAUT, trait: [{ d: PERCHE, w: 17 }], art: tube(PERCHE, 17, '#c98a52') });
	if (reveuse) {
		C.push({ tr: T_HAUT, ...seau(58, 296, 14, 'rouge', true) });
		const s = seau(452, 356, -38, 'jaune', false);
		C.push({ tr: `${T_HAUT} ${s.tr}`, plein: s.plein, trait: s.trait, art: s.art });
		const COULEE = 'M 430 348 C 404 356, 392 380, 398 406 C 410 400, 424 384, 440 366 Z';
		const G = [goutteD(388, 420), goutteD(412, 440, 0.8), goutteD(372, 452, 0.7)];
		C.push({ tr: T_HAUT, plein: [COULEE, ...G], art: plat(COULEE, TEINTE.jaune.base, 5.5) + G.map((d) => plat(d, TEINTE.jaune.base, 5)).join('') });
	} else {
		C.push(seau(62, 326, 4, 'rouge', true), seau(450, 322, -4, 'bleu', true));
	}
	C.push({ tr: T_HAUT, plein: [AILE_G, AILE_D], art: colorie([AILE_G, AILE_D], 'violet', { fond: TEINTE.violet.base, couleur: TEINTE.violet.dark }) });
	// la tete : crete, bec perce d'un trombone, oeil charbonneux, casque sur les oreilles
	const oeilP = reveuse ? oeil(302, 122, 19, 306, 114, 8) : oeil(302, 122, 19, 309, 124, 8.5);
	const paupiere = reveuse
		? `<path d="M 281 123 C 283 94, 323 94, 323 121 C 310 113, 294 114, 281 123 Z" fill="${TEINTE.violet.dark}" stroke="${ENCRE}" stroke-width="6"/>`
		: `<path d="M 281 116 C 286 96, 318 94, 323 114 C 310 106, 294 107, 281 116 Z" fill="${TEINTE.violet.dark}" stroke="${ENCRE}" stroke-width="6"/>`;
	const ARCEAU = 'M 244 146 C 222 96, 262 62, 300 70';
	C.push({ tr: T_TETE, plein: [...CRETE, BEC], art: CRETE.map((d) => plat(d, TEINTE.rose.base, 6)).join('') + plat(BEC, TEINTE.jaune.base) + encre('M 336 122 L 362 104', 4) });
	C.push({
		tr: T_TETE, plein: [TETE, rond(250, 142, 22)], trait: [{ d: ARCEAU, w: 12 }],
		art: colorie([TETE], 'violet') + oeilP + paupiere + encre('M 322 116 l 14 -7', 6) +
			encre(reveuse ? 'M 318 150 C 324 157, 334 155, 338 147' : 'M 316 148 C 324 153, 334 151, 340 143', 5.5) +
			tube(ARCEAU, 12, '#3b3550') + plat(rond(250, 142, 22), TEINTE.rouge.base) + plat(rond(250, 142, 10), ENCRE, 3),
	});
	const tb = trombone(352, 104, -64, 0.95);
	C.push({ ...tb, tr: `${T_TETE} ${tb.tr}` });
	if (reveuse) {
		// notes de musique qui s'echappent du casque
		const N1 = rond(402, 92, 9), N2 = rond(438, 60, 8), N3 = rond(458, 52, 8);
		C.push({ plein: [N1, N2, N3], trait: [{ d: 'M 410 92 L 410 56 L 424 60', w: 6 }, { d: 'M 445 60 L 445 26 L 465 20 L 465 52', w: 6 }],
			art: encre('M 410 92 L 410 56 L 424 60', 6) + encre('M 445 60 L 445 26 L 465 20 L 465 52', 6) + plat(N1, ENCRE, 3) + plat(N2, ENCRE, 3) + plat(N3, ENCRE, 3) });
	}
	return rendu(W, H, C, ECH(0.93));
}

export const PERSOS = [
	{ nom: 'blot', fn: blot, famille: 'Peintre', couleur: 'bleu', rarete: 'crayon' },
	{ nom: 'zippy', fn: zippy, famille: 'Supporter', couleur: 'jaune', rarete: 'crayon' },
	{ nom: 'grumpf', fn: grumpf, famille: 'Bagarreur', couleur: 'rouge', rarete: 'crayon' },
	{ nom: 'plume', fn: plume, famille: 'Porteur', couleur: 'violet', rarete: 'crayon' },
];

// Cette methode permet de lister les images des gribouillis : deux poses par personnage, au meme cadrage.
export function images() {
	const out = [];
	for (const p of PERSOS) {
		for (const pose of ['repos', 'peinture']) {
			out.push({ groupe: 'gribouillis', nom: `${p.nom}_${pose}`, W, H, svg: p.fn(pose), studs: [3.4, 3.4], famille: p.nom, pose, couleur: p.couleur, meta: { role: p.famille, rarete: p.rarete } });
		}
	}
	return out;
}
