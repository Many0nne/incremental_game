// Les personnages des zones hautes, en autocollants : Zaza, voyante fantome (la fete hantee), et Rocky, tout petit dinosaure
// tres vieux (la colline). 512 x 640 comme Sket, sol au bas de l'image (y = 616 avant le bord blanc), centres sur x = 256.
// Une image chacun. « tete » (manifeste) : le cadre de leur tete dans l'image, pour le portrait du dialogue.
import { autocollant, eclat, rond, ruban, f, ENCRE, TEINTE } from './style.mjs';
import { encre, plat, colorie, oeil, tube, tr } from './gribouillis.mjs';
import { METAL, trait } from './collection.mjs';

const W = 512, H = 640;
const col = (ds, teinte, o = {}) => colorie(ds, teinte, { H, ...o });
const ROUGE = TEINTE.rouge.base, OR = TEINTE.jaune.base, VIOLET = TEINTE.violet.base, ORANGE = TEINTE.orange.base;
const reflet = (d, w = 6, op = 0.7) => `<path d="${d}" fill="none" stroke="#fff" stroke-width="${w}" opacity="${op}"/>`;
// un bijou en or : un trait d'encre, puis l'or par-dessus
const or = (d, w = 10) => `<path d="${d}" fill="none" stroke="${ENCRE}" stroke-width="${w}"/><path d="${d}" fill="none" stroke="${OR}" stroke-width="${f(w - 6)}"/>`;

// Cette methode permet d'enfiler des perles le long d'un collier qui pend entre deux epaules.
function perles(x1, x2, y, fleche, n, r, couleur) {
	let s = '';
	for (let i = 0; i <= n; i++) {
		const x = x1 + ((x2 - x1) * i) / n, yy = y + fleche * (1 - ((x - (x1 + x2) / 2) / ((x2 - x1) / 2)) ** 2);
		s += `<circle cx="${f(x)}" cy="${f(yy)}" r="${r}" fill="${couleur}" stroke="${ENCRE}" stroke-width="4"/>`;
	}
	return s;
}

// =========================== ZAZA : la voyante fantome, sa boule de cristal felee, beaucoup trop de bijoux ===========================
// Cette methode permet de composer Zaza : elle flotte, tient sa boule a deux mains et vous a deja tout predit.
function zaza() {
	const C = [];
	const SPECTRE = { fond: '#d9f8f0', couleur: '#a6ecdb' };
	// le drap du fantome : une cloche dont l'ourlet ondule au-dessus du sol
	const DRAP = 'M 256 150 C 330 150, 372 204, 372 270 C 372 330, 384 420, 402 516 C 406 546, 386 566, 368 552 C 354 540, 338 540, 326 556 C 312 574, 290 574, 278 556 C 266 540, 250 540, 238 556 C 224 574, 200 574, 190 554 C 178 538, 160 542, 146 554 C 128 566, 106 546, 110 516 C 128 420, 140 330, 140 270 C 140 204, 182 150, 256 150 Z';
	// deux creoles enormes, et une plus petite de chaque cote
	const creoles = [[136, 316, 27, 11], [376, 316, 27, 11], [150, 352, 13, 9], [362, 352, 13, 9]];
	C.push({ trait: creoles.map(([x, y, r, w]) => ({ d: rond(x, y, r), w })), art: creoles.map(([x, y, r, w]) => or(rond(x, y, r), w)).join('') });
	// le visage : paupieres lourdes, fardees de violet, de longs cils, la bouche pincee de celle qui sait
	const paupiere = (x, y, r, pente) => `<path d="M ${x - r - 3} ${y + pente} C ${x - r} ${f(y - r * 1.35)}, ${x + r} ${f(y - r * 1.35)}, ${x + r + 3} ${y - pente} C ${x + r * 0.4} ${f(y - r * 0.5)}, ${x - r * 0.4} ${f(y - r * 0.5)}, ${x - r - 3} ${y + pente} Z" fill="${VIOLET}" stroke="${ENCRE}" stroke-width="5.5"/>`;
	const LEVRES = 'M 232 330 C 242 320, 251 324, 257 329 C 263 324, 272 320, 284 328 C 276 348, 242 350, 232 330 Z';
	const visage = oeil(210, 282, 28, 216, 288, 11) + oeil(302, 278, 22, 306, 284, 9) + paupiere(210, 282, 28, 4) + paupiere(302, 278, 22, -3) +
		encre('M 178 272 l -14 -6 M 182 260 l -12 -11 M 328 266 l 13 -7 M 324 254 l 11 -12', 4.5) + encre('M 182 236 C 198 224, 222 224, 238 236', 6) + encre('M 280 232 C 294 222, 314 222, 328 232', 6) +
		`<ellipse cx="180" cy="322" rx="19" ry="12" fill="#ff4f8b" opacity=".45"/><ellipse cx="334" cy="318" rx="18" ry="11" fill="#ff4f8b" opacity=".45"/>` +
		plat(LEVRES, ROUGE, 5) + encre('M 240 332 C 250 337, 266 337, 276 331', 3.5) + `<circle cx="296" cy="326" r="4.5" fill="${ENCRE}"/>`;
	// trois colliers l'un sur l'autre : une chaine, des perles, un gros pendentif en croissant
	const CROISSANT = 'M 256 452 C 238 452, 228 438, 232 424 C 240 438, 272 438, 280 424 C 284 438, 274 452, 256 452 Z';
	const colliers = or('M 178 368 C 204 404, 308 404, 334 368', 9) + perles(170, 342, 378, 46, 9, 8, '#fff') + or('M 164 392 C 196 452, 316 452, 348 392', 8) + plat(CROISSANT, OR, 5);
	C.push({ plein: [DRAP], art: col([DRAP], 'bleuClair', { ...SPECTRE, dessus: reflet('M 160 300 C 158 356, 150 420, 138 480', 9, 0.65) }) + visage + colliers +
		encre('M 196 548 l 0 -26 M 284 550 l 0 -24 M 352 540 l -4 -24', 4) });
	// le turban : violet, un rubis au milieu, une plume, des sequins au bord
	const TURBAN = 'M 148 240 C 132 164, 192 112, 256 112 C 320 112, 380 164, 364 240 C 332 210, 292 200, 256 200 C 220 200, 180 210, 148 240 Z';
	const PLUME = 'M 262 142 C 240 104, 248 60, 284 34 C 304 70, 300 116, 276 148 Z';
	C.push({ plein: [PLUME], art: plat(PLUME, ORANGE, 6.5) + encre('M 268 142 C 268 108, 274 76, 284 46', 4) + encre('M 262 110 l 10 -6 M 264 90 l 12 -6 M 290 100 l -12 8 M 292 80 l -12 8', 3.5) });
	const sequins = [[178, 240], [212, 222], [256, 216], [300, 222], [334, 240]];
	C.push({ plein: [TURBAN, ...sequins.map(([x, y]) => rond(x, y, 11))], art: col([TURBAN], 'violet') + encre('M 170 196 C 200 160, 232 146, 256 146 M 342 196 C 312 160, 280 146, 256 146 M 196 138 C 214 150, 232 170, 238 196 M 316 138 C 298 150, 280 170, 274 196', 4.5) +
		sequins.map(([x, y]) => plat(rond(x, y, 11), OR, 4.5)).join('') + plat(rond(256, 164, 25), OR, 5.5) + plat(rond(256, 164, 15), ROUGE, 4.5) + reflet('M 248 158 C 251 154, 256 153, 260 154', 4, 0.9) });
	// le socle et la boule de cristal : felee, rafistolee d'un bout de ruban adhesif
	const SOCLE = 'M 212 526 L 300 526 L 314 556 L 198 556 Z';
	C.push({ plein: [SOCLE], art: plat(SOCLE, OR, 6.5) + encre('M 208 541 L 304 541', 4) });
	const BOULE = rond(256, 470, 66);
	const brume = `<clipPath id="boule"><path d="${BOULE}"/></clipPath><g clip-path="url(#boule)"><circle cx="240" cy="452" r="60" fill="#e4f5ff"/>` +
		`<path d="M 196 494 C 220 470, 250 506, 278 480 C 296 464, 312 478, 326 470 L 326 540 L 196 540 Z" fill="${VIOLET}" opacity=".5"/>` +
		`<path d="M 200 512 C 226 494, 256 522, 284 502 C 300 492, 314 500, 324 496 L 324 540 L 200 540 Z" fill="${VIOLET}" opacity=".55"/></g>`;
	const fele = encre('M 234 412 L 256 440 L 244 456 L 270 478 L 262 500 L 278 516', 4.5) + encre('M 256 440 L 280 434 M 244 456 L 224 464', 3.5);
	const RUBAN = 'M -26 -10 L 26 -10 L 21 0 L 26 10 L -26 10 L -21 0 Z';
	C.push({ plein: [BOULE], art: plat(BOULE, '#b5e4ff', 7.5) + brume + fele + `<g transform="translate(252 448) rotate(-34)">${plat(RUBAN, '#f7e7a8', 4)}</g>` +
		reflet('M 206 446 C 210 426, 224 414, 240 410', 8, 0.9) + plat(eclat(292, 446, 13, 5, 4, 3, 0, 0), '#fff', 3.5) + encre(BOULE, 7.5) });
	// les bras : deux manches de drap, des bracelets jusqu'au coude, une bague a chaque doigt
	for (const m of [1, -1]) {
		const X = (x) => (m === 1 ? x : 512 - x);
		const BRAS = ruban([[X(146), 388], [X(140), 452], [X(190), 500]], 48, 36);
		const MAIN = rond(X(198), 506, 23);
		const bracelets = [[120, 414, 170, 420], [118, 434, 168, 442], [122, 456, 166, 468]].map(([x1, y1, x2, y2]) => or(`M ${X(x1)} ${y1} L ${X(x2)} ${y2}`, 11)).join('');
		C.push({ plein: [BRAS, MAIN], art: col([BRAS], 'bleuClair', SPECTRE) + bracelets + plat(MAIN, '#d9f8f0', 6.5) + encre(`M ${X(196)} 492 l ${m * 16} 8 M ${X(192)} 506 l ${m * 18} 4 M ${X(194)} 520 l ${m * 14} -2`, 4) +
			`<circle cx="${X(210)}" cy="497" r="5.5" fill="${ROUGE}" stroke="${ENCRE}" stroke-width="3.5"/><circle cx="${X(208)}" cy="511" r="5.5" fill="${OR}" stroke="${ENCRE}" stroke-width="3.5"/>` });
	}
	// la boule s'allume : deux petits eclats
	C.push({ plein: [eclat(96, 402, 17, 7, 4, 5, 0, 0), eclat(420, 396, 13, 5, 4, 6, 0, 0)], art: plat(eclat(96, 402, 17, 7, 4, 5, 0, 0), OR, 4.5) + plat(eclat(420, 396, 13, 5, 4, 6, 0, 0), OR, 4.5) });
	return autocollant(W, H, C, { tr: 'translate(0 4)' });
}

// =========================== ROCKY : un dinosaure minuscule et tres vieux, dentier, canne en os, lunettes ===========================
const VIEUX = { fond: '#b9d67a', couleur: '#9cc257' }, VIEUX_D = '#7c9c3e', PEAU = '#b9d67a';
const LAINE = TEINTE.brun.base, GENCIVE = '#ff8fb0';
const CHARENTAISE = 'M -44 14 C -48 -14, -18 -30, 12 -26 C 40 -22, 54 -6, 52 14 Z';

// le dentier : trop grand, trop blanc, de travers, il depasse des deux cotes
const DENTIER = 'M 150 286 C 196 304, 316 304, 362 286 C 370 322, 334 352, 256 352 C 178 352, 142 322, 150 286 Z';
const DENTS_H = 'M 164 296 C 204 312, 308 312, 348 296 L 344 320 C 308 332, 204 332, 168 320 Z';
const dentier = `<g transform="rotate(-4 256 320)">${plat(DENTIER, GENCIVE, 6.5)}${plat(DENTS_H, '#fff', 5)}` +
	encre('M 168 320 C 206 334, 306 334, 344 320', 4) + encre('M 190 304 L 192 327 M 212 308 L 213 330 M 234 311 L 235 332 M 256 312 L 256 333 M 278 311 L 277 332 M 300 308 L 299 330 M 322 304 L 320 327', 4) +
	plat('M 180 328 C 208 340, 304 340, 332 328 C 326 344, 300 346, 256 346 C 212 346, 186 344, 180 328 Z', '#fff', 4.5) + encre('M 216 337 l 0 8 M 242 339 l 0 8 M 270 339 l 0 8 M 296 337 l 0 8', 3.5) + '</g>';
// la bouche sans lui : un trou fripe, deux gencives, plus une dent
const BOUCHE = 'M 204 304 C 224 288, 288 288, 308 304 C 304 332, 208 332, 204 304 Z';
const bouche = plat(BOUCHE, ENCRE, 6.5) + plat('M 218 300 C 236 292, 276 292, 294 300 C 276 307, 236 307, 218 300 Z', GENCIVE, 3) + plat('M 224 320 C 240 313, 272 313, 288 320 C 272 327, 240 327, 224 320 Z', GENCIVE, 3) +
	encre('M 196 292 C 190 300, 190 308, 196 316 M 316 292 C 322 300, 322 308, 316 316 M 232 338 l 4 7 M 256 340 l 0 7 M 280 338 l -4 7', 4);

// Cette methode permet de composer Rocky : voute sur sa canne en os, une main dans le dos, un dentier trop grand pour lui ;
// « sansDents » : il vient de le perdre.
function rocky(sansDents) {
	const C = [];
	// la queue, qui traine, un pansement dessus
	const QUEUE = ruban([[300, 520], [372, 566], [430, 596], [478, 604]], 64, 12);
	const DOS_Q = ['M 352 540 L 372 508 L 388 556 Z', 'M 402 570 L 424 544 L 436 588 Z'];
	C.push({ plein: DOS_Q, art: DOS_Q.map((d) => plat(d, VIEUX_D, 6)).join('') });
	C.push({ plein: [QUEUE], art: col([QUEUE], 'vert', { ...VIEUX, fond: '#9cc257', couleur: VIEUX_D }) + `<g transform="translate(388 572) rotate(28)">${plat('M -18 -8 L 18 -8 L 18 8 L -18 8 Z', '#ffe2b8', 4.5)}${encre('M -5 -3 l 0 6 M 5 -3 l 0 6', 3)}</g>` });
	// deux jambes courtes, des charentaises a carreaux
	for (const [x, mx] of [[212, -1], [300, 1]]) {
		const d = `M ${x} 540 L ${x + mx * 2} 590`;
		C.push({ trait: [{ d, w: 30 }], art: tube(d, 30, PEAU) + encre(`M ${x - 9} 566 l 18 3 M ${x - 9} 578 l 18 3`, 3.5) });
		C.push({ tr: tr(x + mx * 8, 600, 0, 1, mx), plein: [CHARENTAISE, rond(12, -22, 11)], art: plat(CHARENTAISE, ROUGE, 6.5) + `<path d="M -30 -6 L 44 -6 M -6 -24 L -8 12 M 24 -22 L 22 12" fill="none" stroke="${TEINTE.rouge.dark}" stroke-width="4.5"/>` +
			`<path d="M -42 9 L 50 9" fill="none" stroke="#fff" stroke-width="4"/>` + encre(CHARENTAISE, 6.5) + plat(rond(12, -22, 11), '#fff', 4.5) });
	}
	// la canne : un os plus grand que lui
	const OS = 'M 112 372 L 98 598', bouts = [[98, 362], [124, 366], [86, 600], [112, 604]];
	C.push({ trait: [{ d: OS, w: 22 }], plein: bouts.map(([x, y]) => rond(x, y, 16)), art: bouts.map(([x, y]) => plat(rond(x, y, 16), '#f7f2e4', 6)).join('') + tube(OS, 22, '#f7f2e4') + bouts.map(([x, y]) => `<circle cx="${x}" cy="${y}" r="12.5" fill="#f7f2e4"/>`).join('') + encre('M 104 470 l 10 2 M 102 500 l 8 2', 3.5) });
	// le bras dans le dos : le coude qui pointe
	const DOS = 'M 334 404 C 378 414, 392 458, 352 486';
	C.push({ trait: [{ d: DOS, w: 40 }], art: tube(DOS, 40, LAINE) + plat(rond(390, 444, 11), TEINTE.brun.dark, 4.5) });
	// le corps, dans son gilet de laine boutonne de travers
	const CORPS = 'M 256 326 C 318 326, 352 378, 350 450 C 348 522, 320 566, 256 566 C 192 566, 164 522, 162 450 C 160 378, 194 326, 256 326 Z';
	const ventre = `<path d="M 226 330 L 256 430 L 286 330 Z" fill="#fff7e2"/><path d="M 236 560 L 256 496 L 276 560 Z" fill="${PEAU}"/>`;
	C.push({ plein: [CORPS], art: col([CORPS], 'brun', { dessus: ventre }) + encre('M 226 330 L 256 430 L 286 330', 5) + encre('M 256 430 L 256 498 M 236 562 L 256 496 L 276 562', 5) +
		[[246, 448], [248, 476]].map(([x, y]) => plat(rond(x, y, 7), OR, 4)).join('') + encre('M 180 500 C 200 510, 220 512, 236 508 M 276 508 C 294 512, 314 510, 332 500', 4) + encre('M 186 520 l 0 22 M 200 524 l 0 24 M 312 524 l 0 24 M 326 520 l 0 22', 3.5) });
	// le bras a la canne : la manche, la main crispee sur l'os
	const MANCHE = 'M 184 400 C 152 404, 130 418, 118 440';
	const MAIN = rond(110, 448, 21);
	C.push({ trait: [{ d: MANCHE, w: 40 }], plein: [MAIN], art: tube(MANCHE, 40, LAINE) + plat(MAIN, PEAU, 6.5) + encre('M 96 438 l 26 4 M 94 450 l 28 4 M 96 462 l 24 2', 4) });
	// la tete : enorme pour ce petit corps, penchee en avant
	const TETE = 'M 256 92 C 342 92, 396 146, 396 220 C 396 262, 376 292, 346 312 C 322 350, 190 350, 166 312 C 136 292, 116 262, 116 220 C 116 146, 170 92, 256 92 Z';
	const taches = `<g fill="${VIEUX_D}" opacity=".55"><ellipse cx="150" cy="170" rx="13" ry="9"/><ellipse cx="172" cy="142" rx="7" ry="5"/><ellipse cx="362" cy="164" rx="12" ry="8"/><ellipse cx="338" cy="132" rx="6" ry="5"/><ellipse cx="256" cy="112" rx="9" ry="5"/></g>`;
	// trois cheveux blancs, des sourcils en broussaille
	const PLAQUES = ['M 150 150 L 132 96 L 190 118 Z', 'M 196 114 L 196 58 L 214 76 L 222 60 L 244 100 Z', 'M 270 100 L 300 50 L 324 110 Z', 'M 326 116 L 376 92 L 364 150 Z'];
	C.push({ plein: PLAQUES, art: PLAQUES.map((d) => plat(d, VIEUX_D, 6.5)).join('') + encre('M 152 118 l 10 12 M 296 76 l 4 16 M 356 112 l -6 14', 3.5) });
	const CHEVEUX = ['M 248 96 C 240 70, 246 48, 262 40', 'M 262 96 C 268 72, 278 62, 290 62'];
	C.push({ trait: CHEVEUX.map((d) => ({ d, w: 9 })), art: CHEVEUX.map((d) => tube(d, 9, '#fff')).join('') });
	// les lunettes : deux hublots, un oeil enorme derriere l'un, un tout petit derriere l'autre
	const VERRE_G = rond(200, 206, 55), VERRE_D = rond(314, 204, 50);
	const lunettes = `<path d="${VERRE_G}" fill="#eef8ff" stroke="${ENCRE}" stroke-width="13"/><path d="${VERRE_D}" fill="#eef8ff" stroke="${ENCRE}" stroke-width="13"/>` +
		`<circle cx="206" cy="212" r="27" fill="${ENCRE}"/><circle cx="196" cy="201" r="9.5" fill="#fff"/><circle cx="316" cy="208" r="8" fill="${ENCRE}"/><circle cx="313" cy="205" r="2.8" fill="#fff"/>` +
		reflet('M 164 178 C 172 164, 186 158, 200 158', 7, 0.9) + reflet('M 284 178 C 290 166, 302 160, 314 160', 6, 0.9) +
		encre('M 254 202 C 258 194, 262 194, 266 202', 11) + encre('M 146 196 L 120 186 M 363 194 L 392 184', 9);
	const SOURCILS = ['M 136 158 C 150 122, 214 112, 252 140 L 246 158 C 222 142, 176 146, 152 174 Z', 'M 376 156 C 364 124, 306 116, 270 140 L 276 158 C 298 144, 340 148, 360 172 Z'];
	const rides = encre('M 150 252 C 160 262, 170 266, 182 266 M 330 266 C 344 266, 354 262, 362 252', 4) + encre('M 236 276 l 4 4 M 276 276 l -4 4', 5.5) + encre('M 222 122 C 240 116, 272 116, 290 122', 3.5);
	C.push({ plein: [TETE, VERRE_G, VERRE_D, ...SOURCILS], art: col([TETE], 'vert', { ...VIEUX, dessus: taches }) + rides + (sansDents ? bouche : dentier) + lunettes + SOURCILS.map((d) => plat(d, '#fff', 5.5)).join('') + encre('M 166 142 l -6 14 M 190 132 l -4 14 M 216 130 l 0 14 M 346 140 l 6 14 M 322 132 l 4 14 M 298 130 l 0 14', 3.5) });
	// il tremble : la canne et les genoux
	C.push(trait('M 58 430 C 50 440, 62 450, 54 460', 7), trait('M 60 500 C 52 510, 64 520, 56 530', 7), trait('M 410 476 l 22 -8', 7), trait('M 414 500 l 24 2', 7));
	return autocollant(W, H, C, { tr: 'translate(8 0)' });
}

// Cette methode permet de composer son dentier tout seul, tombe de sa bouche : meme echelle que dans la sienne.
const seul = () => autocollant(272, 128, [{ plein: [DENTIER], art: dentier }], { tr: 'translate(-120 -255)' });

export const PERSONNAGES = [
	{ nom: 'zaza', fn: zaza, studs: [6.4, 8], lieu: 'Haunted Fair', quand: 'la voyante fantôme de la fête : sa boule de cristal est fêlée', tete: [106, 88, 300, 300] },
	{ nom: 'rocky', fn: rocky, studs: [4, 5], lieu: 'Dino Hill', quand: 'le doyen de la colline : dentier, lunettes, canne en os', tete: [102, 30, 324, 324] },
];

// Cette methode permet de lister les images des personnages des zones hautes, avec le cadre de leur tete.
export function images() {
	// le tic de Rocky : lui sans son dentier, au meme cadrage, et le dentier a part
	const tic = [
		{ groupe: 'personnages', nom: 'rocky_bouche', W, H, svg: rocky(true), studs: [4, 5], famille: 'rocky', meta: { role: 'tic', lieu: 'Dino Hill', quand: 'son dentier vient de tomber' } },
		{ groupe: 'personnages', nom: 'rocky_dentier', W: 272, H: 128, svg: seul(), studs: [2.125, 1], famille: 'rocky', meta: { role: 'tic', lieu: 'Dino Hill', quand: 'le dentier, par terre' } },
	];
	return PERSONNAGES.map((p) => ({ groupe: 'personnages', nom: p.nom, W, H, svg: p.fn(), studs: p.studs, famille: p.nom, meta: { role: 'quete', lieu: p.lieu, quand: p.quand, tete: p.tete } })).concat(tic);
}
