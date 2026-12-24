// La suite de la collection (lot 2) : Mine, Skwiz, Radin, Boucan, Buvard, Piko, Volt. Deux poses chacun, en autocollants.
// Image 512 x 512, sol au bas de l'image (y = 488 avant le bord blanc), meme cadrage par pose.
// Chaque fonction accepte un « rendu » : autocollant (l'image) ou un bord de rarete (bords.mjs), sans rien redessiner.
import { autocollant, blob, eclat, rond, ruban, placer, f, ENCRE, TEINTE } from './style.mjs';
import { encre, plat, colorie, oeil, tube, tr, cicatrice, trombone, pinceau } from './gribouillis.mjs';
import { LANGUE, ECH, trait, gant, bras, goutte, flaque } from './collection.mjs';

const W = 512, H = 512;
const METAL = '#cfd5e4', NUIT = '#3b3550', BOIS = '#ffe2b8', CORNE = '#ffeeb8';

// --- accessoires communs ---
export const membre = (d, w = 11) => ({ trait: [{ d, w }], art: encre(d, w) });
export const main = (x, y, teinte, r = 14) => ({ plein: [rond(x, y, r)], art: colorie([rond(x, y, r)], teinte, { w: 6 }) });
export const trace = (d, couleur) => ({ trait: [{ d, w: 16 }], art: `<path d="${d}" fill="none" stroke="${ENCRE}" stroke-width="16"/><path d="${d}" fill="none" stroke="${couleur}" stroke-width="9"/>` });
export const paupiere = (x, y, r, pente, fill) => `<path d="M ${x - r - 3} ${y + pente} C ${x - r} ${f(y - r * 1.3)}, ${x + r} ${f(y - r * 1.3)}, ${x + r + 3} ${y - pente} Z" fill="${fill}" stroke="${ENCRE}" stroke-width="6"/>`;
export const oeilFerme = (x, y, r) => encre(`M ${x - r} ${y + 2} C ${f(x - r * 0.5)} ${f(y - r * 0.8)}, ${f(x + r * 0.5)} ${f(y - r * 0.8)}, ${x + r} ${y + 2}`, 7);
export const joue = (x, y, r = 16) => `<ellipse cx="${x}" cy="${y}" rx="${r}" ry="${f(r * 0.6)}" fill="#ff4f8b" opacity=".45"/>`;

const CHAUSSURE = 'M 0 0 C -4 -24, 20 -26, 27 -13 C 46 -13, 60 -6, 60 7 C 60 13, 54 16, 48 16 L 2 16 C -7 16, -7 4, 0 0 Z';
// Cette methode permet de poser une basket (talon en x, y ; semelle 16 px plus bas), tournee vers la droite ou la gauche (mx = -1).
function chaussure(x, y, mx = 1, k = 1, couleur = TEINTE.rouge.base, rot = 0) {
	return { tr: tr(x, y, rot, k, mx), plein: [CHAUSSURE],
		art: plat(CHAUSSURE, couleur, 6 / k) + `<path d="M 30 -11 C 44 -11, 56 -5, 58 4 L 34 4 Z" fill="#fff" stroke="${ENCRE}" stroke-width="${f(4 / k)}"/>` + encre('M 0 9 L 58 9', 3.5 / k) };
}
const BOTTE = 'M 0 -24 L -4 26 C -22 28, -24 40, -10 40 L 48 40 C 58 40, 58 28, 50 26 L 52 -24 Z';
const botte = (x, y = 450, k = 1) => ({ tr: tr(x, y, 0, k), plein: [BOTTE], art: plat(BOTTE, ENCRE, 7.5 / k) + `<path d="M -10 34 L 48 34" stroke="#fff" stroke-width="${f(3.5 / k)}" fill="none"/>` });

const MEGA = ['M -12 -11 L 0 -11 L 0 11 L -12 11 Z', 'M 0 -11 L 46 -36 L 46 36 L 0 11 Z', 'M 46 -39 L 57 -41 L 57 41 L 46 39 Z'];
// Cette methode permet de poser un megaphone, l'objet des Supporters : l'embout en (x, y), le pavillon vers +x avant rotation.
export function megaphone(x, y, rot, k = 1, couleur = TEINTE.rouge.base) {
	return { tr: tr(x, y, rot, k), plein: MEGA,
		art: plat(MEGA[0], couleur, 5.5 / k) + plat(MEGA[1], '#e6ecf7', 5.5 / k) + `<path d="M 4 -7 L 42 -27 L 42 -8 L 4 0 Z" fill="#fff"/>` + plat(MEGA[2], couleur, 5.5 / k) };
}
const SEAU = 'M -34 0 L 34 0 L 28 58 C 28 68, -28 68, -28 58 Z';
// Cette methode permet de poser un seau, l'objet des Porteurs : (x, y) = milieu du bord haut ; plein = dome de peinture.
export function seau(x, y, rot, teinte, plein, k = 1) {
	const dome = 'M -31 2 C -28 -22, 28 -22, 31 2 Z', anse = 'M -30 4 C -30 -40, 30 -40, 30 4';
	return { tr: tr(x, y, rot, k), plein: [SEAU, ...(plein ? [dome] : [])], trait: [{ d: anse, w: 5 }],
		art: encre(anse, 5 / k) + (plein ? plat(dome, TEINTE[teinte].base, 6 / k) : '') + plat(SEAU, '#eef1f7', 7.5 / k) +
			`<path d="M -32 18 L 32 18 L 30 40 L -30 40 Z" fill="${TEINTE[teinte].base}" stroke="${ENCRE}" stroke-width="${f(4.5 / k)}"/>` +
			`<ellipse cx="0" cy="1" rx="34" ry="7" fill="${plein ? TEINTE[teinte].base : '#cfd5e4'}" stroke="${ENCRE}" stroke-width="${f(5.5 / k)}"/>` +
			`<path d="M -22 10 L -20 52" stroke="#fff" stroke-width="5" opacity=".85" fill="none"/>` };
}

// Cette methode permet de tracer un corps en zigzag, aux angles vifs (un eclair) : une ligne brisee epaissie de w0 a w1.
export function zig(pts, w0, w1) {
	const n = pts.length, G = [], D = [];
	const dir = (a, b) => { const dx = b[0] - a[0], dy = b[1] - a[1], l = Math.hypot(dx, dy) || 1; return [dx / l, dy / l]; };
	pts.forEach((p, i) => {
		const w = (w0 + (w1 - w0) * (i / (n - 1))) / 2;
		const d1 = i > 0 ? dir(pts[i - 1], p) : dir(p, pts[i + 1]), d2 = i < n - 1 ? dir(p, pts[i + 1]) : d1;
		let nx = -(d1[1] + d2[1]), ny = d1[0] + d2[0];
		const l = Math.hypot(nx, ny) || 1;
		nx /= l; ny /= l;
		const m = Math.min(w / Math.max(nx * -d1[1] + ny * d1[0], 0.4), w * 2.1);
		G.push([p[0] + nx * m, p[1] + ny * m]);
		D.push([p[0] - nx * m, p[1] - ny * m]);
	});
	return 'M ' + [...G, ...D.reverse()].map((p) => `${f(p[0])} ${f(p[1])}`).join(' L ') + ' Z';
}

// =========================== MINE : le crayon de bois maniaque (Peintre) ===========================
function mine(pose, rendu = autocollant) {
	const repos = pose === 'repos';
	const CORPS = 'M 208 196 L 304 196 L 304 400 L 208 400 Z', VIROLE = 'M 206 396 L 306 396 L 306 426 L 206 426 Z';
	const GOMME = 'M 212 424 L 300 424 L 300 438 C 300 452, 212 452, 212 438 Z';
	const CONE = 'M 208 200 C 216 188, 224 206, 232 194 C 240 184, 248 206, 256 194 C 264 184, 272 206, 280 194 C 288 184, 296 204, 304 200 L 264 100 L 248 100 Z';
	const POINTE = 'M 242 128 L 256 90 L 270 128 C 262 134, 250 134, 242 128 Z';
	const facettes = `<rect x="276" y="190" width="30" height="214" fill="${TEINTE.jaune.dark}" opacity=".4"/><rect x="206" y="190" width="20" height="214" fill="#fff" opacity=".45"/>`;
	const T = repos ? '' : 'rotate(-7 256 470) ';
	const C = [];
	const K = (...cs) => { for (const c of cs) C.push({ ...c, tr: T + (c.tr || '') }); };
	if (!repos) C.push(trace('M 390 474 C 418 462, 448 462, 478 472', TEINTE.bleu.base));
	K(membre('M 238 446 L 232 470', 13), membre('M 274 446 L 282 470', 13));
	K(chaussure(238, 472, -1, 1, ENCRE), chaussure(274, 472, 1, 1, ENCRE));
	K({ plein: [GOMME], art: plat(GOMME, '#ff8fb5') });
	K({ plein: [VIROLE], art: plat(VIROLE, METAL) + encre('M 206 406 L 306 406 M 206 416 L 306 416', 4) });
	// le visage : lunettes rondes, sourcils fronces, la langue au coin des levres
	const py = repos ? 250 : 267;
	const visage = oeil(234, 258, 21, 238, py, 8) + oeil(280, 258, 21, 284, py, 8) + encre('M 213 254 L 206 250 M 301 254 L 308 250', 5) + encre('M 214 228 L 248 234 M 300 228 L 266 234', 6.5) +
		(repos ? encre('M 244 304 C 252 299, 262 299, 270 304', 6) + plat('M 257 304 C 257 318, 272 318, 272 304 Z', LANGUE, 5)
			: encre('M 240 300 C 250 312, 264 312, 274 300', 6)) + cicatrice(246, 356, 24, 34);
	if (repos) {
		// le bras qui tient son pinceau, au repos le long du corps
		K(membre('M 208 304 C 186 322, 176 344, 172 366'), pinceau(172, 374, 97, 80, 'bleu'), main(172, 370, 'jaune'));
	} else {
		K(membre('M 208 300 C 184 292, 182 270, 202 262'));
	}
	K({ plein: [CORPS], art: colorie([CORPS], 'jaune', { dessus: facettes }) + visage });
	K({ plein: [CONE], art: plat(CONE, BOIS) + encre('M 244 152 l 6 22 M 268 152 l -5 20', 3.5) });
	K({ plein: [POINTE], art: plat(POINTE, NUIT, 6) });
	K(trombone(296, 214, 0, 1.15));
	if (repos) {
		// il se retaille la tete : le taille-crayon visse sur la mine, les copeaux qui volent
		const BLOC = 'M -34 -24 L 34 -24 L 34 20 L -34 20 Z';
		const S1 = 'M 300 90 C 326 76, 346 92, 334 108 C 324 120, 308 110, 318 100', S2 = 'M 192 140 C 172 134, 162 150, 174 160 C 184 166, 192 156, 184 150';
		K({ tr: tr(254, 98, -14), plein: [BLOC], art: plat(BLOC, METAL) + encre('M -22 -12 L 22 -6', 4.5) + plat(rond(0, 8, 5), '#fff', 3.5) + `<path d="M -28 -18 L -28 14" stroke="#fff" stroke-width="4" opacity=".8" fill="none"/>` });
		K({ trait: [{ d: S1, w: 13 }, { d: S2, w: 13 }], art: tube(S1, 13, BOIS) + tube(S2, 13, BOIS) });
		K(membre('M 304 300 C 352 276, 358 180, 300 122'), main(296, 116, 'jaune'));
		K(trait('M 206 70 l -12 -14', 7), trait('M 300 50 l 8 -16', 7));
	} else {
		// il peint, penche sur son trait, une main sur ses lunettes
		K(main(206, 260, 'jaune'));
		K(membre('M 304 304 C 338 322, 358 350, 368 378'), pinceau(370, 386, 58, 78, 'bleu'), main(370, 384, 'jaune'));
	}
	return rendu(W, H, C, ECH(0.94));
}

// =========================== SKWIZ : le tube de peinture chenille (Peintre) ===========================
function skwiz(pose, rendu = autocollant) {
	const repos = pose === 'repos';
	// les anneaux, de la tete a la queue : etire au repos, arque en chenille arpenteuse quand il peint
	const A = repos ? [[158, 386, 76], [250, 402, 62], [324, 412, 54], [386, 422, 46]] : [[150, 406, 72], [228, 334, 60], [308, 300, 54], [382, 338, 48], [430, 410, 42]];
	const [hx, hy] = A[0], Q = A[A.length - 1];
	const PINCE = 'M -14 -30 L 44 -52 L 52 52 L -14 30 Z';
	const fonce = { fond: TEINTE.bleu.base, couleur: TEINTE.bleu.dark };
	const C = [];
	if (!repos) {
		// il laisse sa trainee, et la peinture gicle du goulot
		C.push(trace('M 100 478 C 200 468, 340 470, 470 476', TEINTE.bleu.dark));
		const JET = 'M 82 322 C 56 340, 40 392, 50 450';
		C.push({ trait: [{ d: JET, w: 20 }], plein: [flaque(58, 468, 48, 17, 7, 61)], art: `<path d="${JET}" fill="none" stroke="${ENCRE}" stroke-width="20"/><path d="${JET}" fill="none" stroke="${TEINTE.bleu.dark}" stroke-width="11"/>` + plat(flaque(58, 468, 48, 17, 7, 61), TEINTE.bleu.dark, 6) });
	}
	// la queue : le bout pince du tube, qui serre le pinceau
	const [qx, qy, qr] = repos ? [Q[0] + 40, Q[1] - 26, -38] : [Q[0] + 30, Q[1] + 14, 8];
	C.push(pinceau(qx + 10, qy - 8, repos ? -60 : -78, 92, 'jaune'));
	C.push({ tr: tr(qx, qy, qr), plein: [PINCE], art: plat(PINCE, METAL) + encre('M 12 -40 L 12 40 M 30 -46 L 32 46', 4.5) });
	// des bottines sous les anneaux qui touchent le sol
	for (const [x, y, r] of A) if (y + r > 448) C.push(botte(x - 24, 452, 0.9));
	for (let i = A.length - 1; i >= 1; i--) {
		const [x, y, r] = A[i];
		const etiquette = i === 1 ? `<rect x="${x - 26}" y="${y - r}" width="52" height="${2 * r}" fill="#fff" opacity=".92"/><rect x="${x - 15}" y="${y - 16}" width="30" height="30" fill="${TEINTE.bleu.dark}"/>` : '';
		C.push({ plein: [rond(x, y, r)], art: colorie([rond(x, y, r)], 'bleu', i % 2 ? { dessus: etiquette } : { ...fonce, dessus: etiquette }) + (i === 2 ? cicatrice(x, y - 8, -20, 30) : '') });
	}
	// la tete : le goulot en cheminee, de gros yeux, la bouche en rond du hoquet
	const GOULOT = 'M -18 6 L 18 6 L 14 -30 L -14 -30 Z';
	C.push({ tr: tr(hx - 50, hy - 56, -38), plein: [GOULOT], art: plat(GOULOT, METAL) + encre('M -16 -8 L 16 -8 M -15 -19 L 15 -19', 4) });
	const TETE = rond(hx, hy, A[0][2]);
	C.push({
		plein: [TETE],
		art: colorie([TETE], 'bleu', { dessus: `<path d="M ${hx - 52} ${hy - 26} C ${hx - 44} ${hy - 50}, ${hx - 22} ${hy - 62}, ${hx} ${hy - 64}" fill="none" stroke="#fff" stroke-width="7" opacity=".6"/>` }) +
			(repos
				? oeil(hx - 16, hy - 12, 27, hx - 16, hy - 12, 9) + oeil(hx + 38, hy - 16, 20, hx + 38, hy - 16, 7) + encre(`M ${hx - 44} ${hy - 50} C ${hx - 30} ${hy - 60}, ${hx - 6} ${hy - 60}, ${hx + 8} ${hy - 50}`, 7) + plat(rond(hx + 14, hy + 36, 10, 12), ENCRE, 4)
				: oeil(hx - 16, hy - 12, 27, hx - 26, hy - 4, 12) + oeil(hx + 38, hy - 16, 20, hx + 30, hy - 10, 9) + paupiere(hx + 38, hy - 16, 20, 5, TEINTE.bleu.base) + encre(`M ${hx - 44} ${hy - 44} L ${hx + 4} ${hy - 54}`, 7) +
					plat(`M ${hx - 22} ${hy + 26} C ${hx - 4} ${hy + 38}, ${hx + 26} ${hy + 36}, ${hx + 44} ${hy + 20} C ${hx + 40} ${hy + 48}, ${hx - 14} ${hy + 54}, ${hx - 22} ${hy + 26} Z`, '#fff', 6) + encre(`M ${hx - 2} ${hy + 33} l 1 16 M ${hx + 20} ${hy + 31} l -1 16`, 4)) +
			joue(hx - 46, hy + 26, 15) + joue(hx + 52, hy + 16, 12),
	});
	C.push(trombone(hx + 30, hy - 78, 20, 1));
	if (repos) {
		// le hoquet : une goutte saute du goulot
		const G = goutte(78, 246, 1.1);
		C.push({ plein: [G], art: plat(G, TEINTE.bleu.dark, 5.5) });
		C.push(trait('M 44 262 l -16 -10', 7), trait('M 112 252 l 14 -12', 7), trait('M 196 296 l 8 -18', 7));
	}
	return rendu(W, H, C, ECH(0.88, repos ? -6 : 4));
}

// =========================== RADIN : le cochon tirelire a crete (Porteur) ===========================
function radin(pose, rendu = autocollant) {
	const repos = pose === 'repos';
	const CORPS = blob(276, 338, 130, 104, 91, 0.025, 12), GROIN = rond(160, 354, 40, 33);
	const OREILLE = 'M 190 262 L 170 204 L 230 238 Z', OREILLE2 = 'M 262 244 L 282 190 L 308 242 Z';
	const CRETE = 'M 236 248 L 244 200 L 264 236 L 284 190 L 300 236 L 326 200 L 336 250 Z';
	const PATTE = 'M 0 0 L 36 0 L 34 46 L 2 46 Z', SABOT = 'M 1 30 L 35 30 L 34 46 L 2 46 Z';
	const QUEUE = 'M 400 318 C 430 304, 444 330, 426 342 C 410 350, 404 330, 420 324';
	const fonce = { fond: TEINTE.jaune.base, couleur: TEINTE.jaune.dark };
	const T = repos ? 'rotate(-7 276 440) ' : '';
	const C = [];
	const K = (...cs) => { for (const c of cs) C.push({ ...c, tr: T + (c.tr || '') }); };
	const patte = (x, rot, sombre) => ({ tr: `translate(${x},442) rotate(${rot} 18 0)`, plein: [PATTE], art: colorie([PATTE], 'jaune', sombre ? fonce : {}) + plat(SABOT, ENCRE, 5) });
	K(patte(232, repos ? 0 : -16, true), patte(344, repos ? 0 : 18, true));
	K({ trait: [{ d: QUEUE, w: 12 }], art: tube(QUEUE, 12, TEINTE.jaune.base) });
	K({ plein: [OREILLE2, CRETE], art: plat(OREILLE2, TEINTE.jaune.dark) + plat(CRETE, TEINTE.vert.base) });
	K({
		plein: [CORPS],
		art: colorie([CORPS], 'jaune', { dessus: `<ellipse cx="270" cy="404" rx="92" ry="40" fill="#fff3a3" opacity=".8"/>` }) +
			// la fente a pieces
			`<path d="M 338 252 L 382 272" fill="none" stroke="${ENCRE}" stroke-width="13"/><path d="M 342 252 L 378 268" fill="none" stroke="#6b6480" stroke-width="3"/>` +
			(repos
				? oeilFerme(200, 300, 20) + oeilFerme(250, 294, 17) + encre('M 178 396 C 198 410, 226 408, 244 392', 6)
				: oeil(200, 300, 21, 192, 308, 9) + oeil(250, 294, 18, 243, 301, 8) + encre('M 178 268 L 222 280 M 272 264 L 236 276', 7)) +
			joue(232, 340, 18) + cicatrice(322, 336, -60, 38),
	});
	K({ plein: [OREILLE], art: plat(OREILLE, TEINTE.jaune.base) + plat('M 192 250 L 182 220 L 212 238 Z', '#ffb3cf', 4) });
	K({ plein: [GROIN], art: plat(GROIN, '#fff3a3') + plat(rond(146, 352, 6, 10), ENCRE, 3) + plat(rond(172, 350, 6, 10), ENCRE, 3) });
	K(trombone(172, 218, -24, 0.9));
	K(patte(196, repos ? 0 : -22, false), patte(308, repos ? 0 : 20, false));
	if (repos) {
		// il se secoue pour s'ecouter : ca tinte, une piece saute par la fente, son seau attend par terre
		const PIECE = rond(372, 206, 19);
		K({ plein: [PIECE], art: plat(PIECE, '#ffb52e', 6) + plat(eclat(372, 206, 9, 4, 5, 96, -1.57, 0), '#fff3a3', 3) });
		C.push(trait('M 112 232 C 100 256, 100 282, 110 304', 8), trait('M 444 224 C 456 248, 456 274, 446 296', 8));
		C.push(trait('M 86 250 C 78 266, 78 282, 84 296', 7), trait('M 470 244 C 478 258, 478 274, 472 288', 7));
		C.push(trait('M 344 170 l -8 -16', 7), trait('M 400 168 l 10 -14', 7));
		C.push(seau(84, 418, -5, 'bleu', false, 0.9));
	} else {
		// il porte : l'anse du seau entre les dents, plein a ras bord, et il ne lache rien
		C.push(seau(116, 398, 10, 'rouge', true));
		K({ art: encre('M 136 384 C 150 392, 170 392, 184 384', 6) });
		const G = [goutte(74, 300, 0.8), goutte(152, 470, 0.6)];
		C.push({ plein: G, art: G.map((d) => plat(d, TEINTE.rouge.base, 5)).join('') });
		C.push(trait('M 450 300 l 28 0', 7), trait('M 456 340 l 22 6', 7));
	}
	return rendu(W, H, C, ECH(0.93, 6));
}

// =========================== BOUCAN : le mur d'enceintes sur baskets (Supporter) ===========================
function boucan(pose, rendu = autocollant) {
	const repos = pose === 'repos';
	const CAISSE = 'M 150 236 L 362 236 C 370 236, 374 240, 374 248 L 374 420 C 374 428, 370 432, 362 432 L 150 432 C 142 432, 138 428, 138 420 L 138 248 C 138 240, 142 236, 150 236 Z';
	const TETE = 'M 176 156 L 336 156 C 342 156, 346 160, 346 166 L 346 240 L 166 240 L 166 166 C 166 160, 170 156, 176 156 Z';
	const POIGNEE = 'M 216 158 C 216 128, 296 128, 296 158';
	const T = repos ? '' : 'rotate(-6 256 470) ';
	const C = [];
	const K = (...cs) => { for (const c of cs) C.push({ ...c, tr: T + (c.tr || '') }); };
	K(membre('M 226 428 L 224 464', 13), membre('M 286 428 L 290 464', 13));
	K(chaussure(240, 470, -1, 1.15, '#fff'), chaussure(274, 470, 1, 1.15, '#fff'));
	K({ trait: [{ d: POIGNEE, w: 12 }], art: tube(POIGNEE, 12, NUIT) });
	if (repos) K(membre('M 140 320 C 116 330, 104 350, 102 372'), main(102, 378, 'bleu'));
	K({
		plein: [CAISSE],
		art: colorie([CAISSE], 'bleu') + plat(rond(256, 338, 74), METAL, 6) + plat(rond(256, 338, 54), ENCRE, 4) +
			// le haut-parleur fait la bouche : il chante a pleine membrane
			plat(`M 226 372 C 240 356, 272 356, 286 372 C 276 388, 236 388, 226 372 Z`, LANGUE, 5) +
			plat(rond(166, 268, 13), METAL, 5) + plat(rond(346, 268, 13), METAL, 5) + encre('M 152 250 l 2 0 M 358 250 l 2 0 M 152 418 l 2 0 M 358 418 l 2 0', 6) + cicatrice(338, 380, 70, 34),
	});
	K({
		plein: [TETE],
		art: colorie([TETE], 'bleu', { fond: TEINTE.bleu.base, couleur: TEINTE.bleu.dark }) +
			(repos ? oeilFerme(222, 196, 20) + oeilFerme(290, 196, 20) + encre('M 198 174 C 210 164, 230 164, 242 172 M 270 172 C 282 164, 302 164, 314 174', 6)
				: oeil(222, 196, 22, 214, 200, 9) + oeil(290, 196, 22, 282, 200, 9) + encre('M 196 172 L 244 182 M 316 172 L 268 182', 7.5)) +
			[188, 222, 256, 290, 324].map((x) => plat(rond(x, 228, 6), '#fff', 3.5)).join(''),
	});
	K(trombone(330, 150, 160, 1));
	if (repos) {
		// il croit chanter juste : megaphone colle a sa propre membrane, et le larsen part en zigzag
		K(megaphone(470, 322, 180, 1.2));
		K(membre('M 374 316 C 404 344, 442 350, 462 336'), main(462, 338, 'bleu'));
		const Z1 = 'M 372 96 l 14 -24 l 12 20 l 14 -26 l 12 20', Z2 = 'M 96 150 l 16 -22 l 10 20 l 16 -24', Z3 = 'M 420 190 l 20 -12 l 2 20 l 22 -14';
		C.push(trait(Z1, 8), trait(Z2, 8), trait(Z3, 8));
		const N1 = rond(80, 236, 11, 9);
		C.push({ plein: [N1], trait: [{ d: 'M 90 236 L 90 196 L 110 202', w: 6 }], art: encre('M 90 236 L 90 196 L 110 202', 6) + plat(N1, ENCRE, 3) });
	} else {
		// il rallume la peinture : megaphone braque, un poing en l'air, ca crepite partout
		K(megaphone(126, 306, 180, 1.35));
		K(membre('M 140 316 C 132 322, 126 324, 120 322'), main(124, 322, 'bleu'));
		K(membre('M 374 300 C 404 282, 422 256, 428 226'), main(430, 218, 'bleu', 17));
		const E = [eclat(60, 190, 22, 9, 4, 71, 0.3, 0), eclat(440, 130, 18, 7, 4, 72, 0.2, 0), eclat(466, 372, 16, 6, 4, 73, 0.6, 0)];
		C.push({ plein: E, art: E.map((d) => plat(d, TEINTE.jaune.base, 5)).join('') });
		C.push(trait('M 22 268 l -14 -12', 8), trait('M 16 312 l -16 0', 8), trait('M 22 356 l -14 12', 8));
	}
	return rendu(W, H, C, ECH(0.9, repos ? -14 : 22));
}

// =========================== BUVARD : le fantome de papier tache (Porteur) ===========================
function buvard(pose, rendu = autocollant) {
	const repos = pose === 'repos';
	const DRAP = 'M 256 124 C 334 124, 376 186, 378 262 L 384 438 L 352 468 L 322 438 L 290 470 L 256 440 L 222 470 L 190 438 L 160 468 L 128 438 L 134 262 C 136 186, 178 124, 256 124 Z';
	const COIN = 'M 318 138 L 364 196 L 318 190 Z';
	const papier = { fond: '#efe6ff', couleur: '#cdb6ff' };
	const taches = `<g fill="${TEINTE.violet.base}" opacity=".6"><ellipse cx="322" cy="330" rx="26" ry="18"/><ellipse cx="350" cy="352" rx="9" ry="7"/><ellipse cx="170" cy="396" rx="18" ry="24"/><ellipse cx="196" cy="168" rx="16" ry="11"/><ellipse cx="300" cy="420" rx="12" ry="9"/></g>` +
		`<path d="M 150 300 L 366 284 M 146 372 L 372 362" fill="none" stroke="#b9a4f0" stroke-width="3" opacity=".7"/>`;
	const C = [];
	if (!repos) {
		// il porte : un seau au bout de chaque bras, bien droit pour ne rien renverser
		C.push(seau(84, 370, 3, 'rouge', true, 0.95), seau(428, 370, -3, 'jaune', true, 0.95));
		const BG = 'M 140 296 C 116 300, 96 316, 86 338', BD = 'M 372 296 C 396 300, 416 316, 426 338';
		C.push({ trait: [{ d: BG, w: 28 }, { d: BD, w: 28 }], art: tube(BG, 28, '#e3d6ff') + tube(BD, 28, '#e3d6ff') });
	}
	C.push({
		plein: [DRAP],
		art: colorie([DRAP], 'violet', { ...papier, dessus: taches }) + plat(COIN, '#fff', 5) +
			(repos
				? oeil(222, 228, 24, 226, 238, 10) + oeil(292, 226, 24, 296, 236, 10) + encre('M 196 196 C 208 186, 228 186, 240 194 M 274 192 C 286 184, 306 184, 318 194', 6)
				: oeil(222, 250, 24, 222, 260, 10) + oeil(292, 248, 24, 292, 258, 10) + encre('M 240 304 C 250 314, 264 314, 274 302', 6) + joue(188, 290, 18) + joue(326, 288, 18)) +
			cicatrice(190, 330, 70, 34),
	});
	C.push(trombone(350, 180, 30, 1));
	if (repos) {
		// il se cache derriere sa feuille : on ne voit que ses yeux ; son seau est pose a cote
		const FEUILLE = 'M 104 268 L 404 250 L 414 404 L 116 420 Z';
		C.push({
			plein: [FEUILLE],
			art: plat(FEUILLE, '#fffdf5') + `<g fill="none" stroke="#7fb4e6" stroke-width="3" opacity=".8"><path d="M 110 300 L 406 282"/><path d="M 112 330 L 408 312"/><path d="M 114 360 L 410 342"/><path d="M 116 390 L 412 372"/></g>` +
				`<path d="M 150 266 L 160 418" fill="none" stroke="#ff7a93" stroke-width="3"/>` +
				// un petit dessin rate, gribouille dans un coin
				encre('M 306 372 c 8 -14 26 -10 22 4 c -4 12 -24 10 -20 -6 c 4 -14 30 -14 34 4', 4) + `<path d="M 200 316 C 226 306, 250 326, 278 312" fill="none" stroke="${TEINTE.violet.base}" stroke-width="6" opacity=".7"/>`,
		});
		C.push(main(168, 272, 'violet', 17), main(346, 258, 'violet', 17));
		C.push({ art: joue(190, 252, 16) + joue(326, 248, 16) });
		C.push(seau(450, 424, 4, 'jaune', false, 0.86));
		C.push(trait('M 96 204 l -18 -8', 7), trait('M 420 190 l 16 -10', 7));
	} else {
		C.push(main(86, 340, 'violet', 16), main(426, 340, 'violet', 16));
		const G = goutte(366, 204, 0.8);
		C.push({ plein: [G], art: plat(G, '#bfe6ff', 4.5) });
	}
	return rendu(W, H, C, ECH(0.94));
}

// =========================== PIKO : le cactus rond qui veut un calin (Bagarreur) ===========================
function piko(pose, rendu = autocollant) {
	const repos = pose === 'repos';
	const CX = 256, CY = 322, RX = 126, RY = 120;
	const CORPS = blob(CX, CY, RX, RY, 94, 0.02, 12);
	// Cette methode permet de planter un piquant sur le pourtour (angle en degres, 0 = a droite), ou de le lancer plus loin.
	const piquant = (a, r0 = 0, L = 30) => {
		const t = (a * Math.PI) / 180, ux = Math.cos(t), uy = Math.sin(t);
		const p = (r, s) => `${f(CX + ux * (RX + r) - uy * s)} ${f(CY + uy * (RY + r) + ux * s)}`;
		return `M ${p(r0 - 8, -8)} L ${p(r0 + L, 0)} L ${p(r0 - 8, 8)} Z`;
	};
	const angles = [-168, -146, -124, -102, -78, -56, -34, -12, 14, 38, 142, 166, 192];
	const PIQUANTS = (repos ? angles : angles.filter((_, i) => i % 2 === 0)).map((a) => piquant(a));
	const FLEUR = eclat(CX + 10, CY - RY - 4, 34, 17, 6, 95, 0.3, 0.1);
	const cotes = `<g fill="none" stroke="${TEINTE.rouge.dark}" stroke-width="6" opacity=".55"><path d="M 256 206 C 250 280, 250 370, 256 438"/><path d="M 200 220 C 176 290, 176 360, 200 426"/><path d="M 312 220 C 336 290, 336 360, 312 426"/></g>`;
	const C = [];
	C.push(botte(196, 450), botte(270, 450));
	C.push({ plein: PIQUANTS, art: PIQUANTS.map((d) => plat(d, CORNE, 5)).join('') });
	if (repos) {
		// il tend les bras, plein d'espoir : personne n'ose
		C.push(bras('M 140 300 C 112 292, 90 280, 72 264'), bras('M 372 300 C 400 292, 422 280, 440 264'));
	}
	C.push({
		plein: [CORPS],
		art: colorie([CORPS], 'rouge', { dessus: cotes }) +
			(repos
				? oeil(214, 300, 29, 218, 304, 14) + oeil(298, 300, 29, 294, 304, 14) + `<circle cx="226" cy="312" r="4" fill="#fff"/><circle cx="302" cy="312" r="4" fill="#fff"/>` +
					encre('M 190 262 C 202 252, 222 252, 234 258 M 278 258 C 290 252, 310 252, 322 262', 6) + plat('M 226 350 C 244 362, 268 362, 286 350 C 282 376, 230 376, 226 350 Z', '#fff', 6) + encre('M 256 357 l 0 14', 4)
				: oeilFerme(214, 300, 24) + oeilFerme(298, 300, 24) + plat('M 220 340 C 242 356, 270 356, 292 340 C 290 380, 222 380, 220 340 Z', ENCRE, 6) + plat('M 238 364 C 248 354, 264 354, 274 364 C 266 374, 246 374, 238 364 Z', LANGUE, 4)) +
			joue(178, 338, 18) + joue(334, 338, 18) + cicatrice(322, 250, 40, 34),
	});
	C.push({ plein: [FLEUR], art: plat(FLEUR, TEINTE.rose.base, 6) + plat(rond(CX + 10, CY - RY - 4, 10), TEINTE.jaune.base, 4.5) });
	C.push(trombone(196, 214, -30, 1));
	if (repos) {
		C.push(gant(48, 244, 38, 0.8), gant(464, 244, 142, 0.8));
		const COEUR = 'M 420 150 C 404 138, 398 124, 404 116 C 410 109, 418 113, 420 120 C 422 113, 430 109, 436 116 C 442 124, 436 138, 420 150 Z';
		C.push({ plein: [COEUR], art: `<path d="${COEUR}" fill="#ffd0e0" stroke="${ENCRE}" stroke-width="4.5" stroke-dasharray="8 6"/>` });
	} else {
		// il se serre tres fort tout seul : ses piquants partent dans tous les sens, de la peinture au bout
		const VOL = [-160, -118, -74, -30, 12, 168].map((a) => piquant(a, 44, 34));
		C.push({ plein: VOL, art: VOL.map((d) => plat(d, CORNE, 5)).join('') });
		const POINTS = [[-160, 0], [-118, 1], [-74, 0], [-30, 1], [12, 0], [168, 1]].map(([a, i]) => {
			const t = (a * Math.PI) / 180;
			return [rond(f(CX + Math.cos(t) * (RX + 86)), f(CY + Math.sin(t) * (RY + 86)), 9), i];
		});
		C.push({ plein: POINTS.map((p) => p[0]), art: POINTS.map(([d, i]) => plat(d, i ? TEINTE.jaune.base : TEINTE.bleu.base, 4.5)).join('') });
		C.push(bras('M 144 330 C 160 366, 190 388, 222 394'), bras('M 368 330 C 352 366, 322 388, 290 394'));
		C.push(gant(232, 400, 200, 0.74), gant(280, 400, -20, 0.74, TEINTE.jaune.base));
	}
	return rendu(W, H, C, ECH(repos ? 0.9 : 0.84));
}

// =========================== VOLT : l'anguille en zigzag (Supporter) ===========================
function volt(pose, rendu = autocollant) {
	const repos = pose === 'repos';
	// dressee sur sa queue au repos, lancee en eclair quand elle crie
	const PTS = repos ? [[318, 474], [214, 404], [324, 322], [210, 240], [286, 170]] : [[452, 470], [352, 404], [420, 334], [296, 292], [232, 232]];
	const CORPS = zig(PTS, 26, 68);
	const [hx, hy] = repos ? [300, 134] : [196, 204];
	const TETE = blob(hx, hy, 68, 54, 97, 0.03, 11);
	const NAGEOIRE = repos ? 'M 330 96 L 372 64 L 360 110 L 398 104 L 362 148 Z' : 'M 232 166 L 280 144 L 262 184 L 302 186 L 258 222 Z';
	const C = [];
	C.push({ plein: [NAGEOIRE], art: plat(NAGEOIRE, TEINTE.orange.base) });
	C.push({ plein: [CORPS], art: colorie([CORPS], 'jaune', { dessus: `<path d="M ${PTS.map((p) => `${p[0]} ${p[1]}`).join(' L ')}" fill="none" stroke="${TEINTE.jaune.dark}" stroke-width="7" stroke-dasharray="3 22" opacity=".8"/>` }) });
	if (repos) {
		// insolente : megaphone au bout de la nageoire, l'autre claque, et l'ampoule saute
		C.push(megaphone(150, 330, 118, 1.05));
		C.push(membre('M 232 300 C 204 300, 178 308, 160 320'), main(160, 322, 'jaune', 13));
		const HALO = eclat(120, 118, 70, 40, 9, 98, 0.2, 0.15), VERRE = rond(120, 112, 34), CULOT = 'M 106 142 L 134 142 L 130 166 L 110 166 Z';
		C.push({ plein: [HALO], art: plat(HALO, '#fff3a3', 5.5) });
		C.push({ plein: [VERRE, CULOT], art: plat(CULOT, METAL, 5.5) + plat(VERRE, '#fff', 6) + encre('M 104 96 l 14 16 l -8 10 l 16 14', 4.5) });
		C.push(membre('M 268 226 C 238 218, 214 200, 198 180'), main(194, 174, 'jaune', 13));
		C.push(trait('M 30 60 l 14 12', 7), trait('M 196 50 l -10 16', 7), trait('M 40 180 l 16 -8', 7));
	} else {
		// elle crie, et c'est un eclair qui sort du megaphone
		const ECLAIR = 'M 110 250 L 34 290 L 70 302 L 14 360 L 100 318 L 64 302 L 124 276 Z';
		C.push({ plein: [ECLAIR], art: plat(ECLAIR, '#fff3a3', 6) });
		C.push(megaphone(160, 250, 168, 1.2));
		C.push(membre('M 262 262 C 232 272, 206 274, 184 266'), main(184, 266, 'jaune', 13));
		C.push(trait('M 470 396 l 24 -8', 7), trait('M 460 350 l 22 -14', 7));
	}
	const L = repos ? 1 : -1;
	C.push({
		plein: [TETE],
		art: colorie([TETE], 'jaune') + oeil(hx - 22, hy - 8, 20, hx - 28, hy - 2, 8) + oeil(hx + 24, hy - 10, 17, hx + 18, hy - 4, 7) +
			paupiere(hx - 22, hy - 8, 20, -5, TEINTE.jaune.base) + paupiere(hx + 24, hy - 10, 17, 5, TEINTE.jaune.base) +
			(repos
				? plat(`M ${hx - 36} ${hy + 18} C ${hx - 14} ${hy + 30}, ${hx + 16} ${hy + 28}, ${hx + 38} ${hy + 10} C ${hx + 34} ${hy + 34}, ${hx - 20} ${hy + 44}, ${hx - 36} ${hy + 18} Z`, '#fff', 6) + encre(`M ${hx - 14} ${hy + 25} l 2 13 M ${hx + 8} ${hy + 24} l 0 14`, 4) +
					plat(`M ${hx + 14} ${hy + 26} C ${hx + 16} ${hy + 50}, ${hx + 40} ${hy + 48}, ${hx + 36} ${hy + 22} Z`, LANGUE, 5.5)
				: plat(`M ${hx - 44} ${hy + 14} C ${hx - 30} ${hy + 4}, ${hx - 8} ${hy + 6}, ${hx + 2} ${hy + 18} C ${hx - 6} ${hy + 40}, ${hx - 38} ${hy + 40}, ${hx - 44} ${hy + 14} Z`, ENCRE, 6)) +
			cicatrice(hx + 40, hy + 10, 70, 26) + `<path d="M ${hx - 40} ${hy - 30} C ${hx - 24} ${hy - 44}, ${hx} ${hy - 48}, ${hx + 20} ${hy - 44}" fill="none" stroke="#fff" stroke-width="6" opacity=".6"/>`,
	});
	C.push(trombone(hx + 44 * L, hy - 50, 30 * L, 0.95));
	return rendu(W, H, C, ECH(0.92, repos ? 16 : 10));
}

export const PERSOS = [
	{ nom: 'mine', fn: mine, famille: 'Peintre', couleur: 'jaune', rarete: 'crayon' },
	{ nom: 'skwiz', fn: skwiz, famille: 'Peintre', couleur: 'bleu', rarete: 'feutre' },
	{ nom: 'radin', fn: radin, famille: 'Porteur', couleur: 'jaune', rarete: 'feutre' },
	{ nom: 'boucan', fn: boucan, famille: 'Supporter', couleur: 'bleu', rarete: 'feutre' },
	{ nom: 'buvard', fn: buvard, famille: 'Porteur', couleur: 'violet', rarete: 'aquarelle' },
	{ nom: 'piko', fn: piko, famille: 'Bagarreur', couleur: 'rouge', rarete: 'aquarelle' },
	{ nom: 'volt', fn: volt, famille: 'Supporter', couleur: 'jaune', rarete: 'neon' },
];

// Cette methode permet de lister les images de ces gribouillis : deux poses par personnage, au meme cadrage.
export function images() {
	const out = [];
	for (const p of PERSOS) {
		for (const pose of ['repos', 'peinture']) {
			out.push({ groupe: 'gribouillis', nom: `${p.nom}_${pose}`, W, H, svg: p.fn(pose), studs: [3.4, 3.4], famille: p.nom, pose, couleur: p.couleur, meta: { role: p.famille, rarete: p.rarete } });
		}
	}
	return out;
}
