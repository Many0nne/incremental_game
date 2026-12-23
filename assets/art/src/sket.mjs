// Sket, le squelette skateur vantard du Terrain vague (personnage de quete), en autocollant : trois etats, meme visage.
// Image 512 x 640, sol au bas de l'image (y = 616 avant le bord blanc), personnage centre sur x = 256, meme echelle partout.
// Ce qui lui manque encore (jambes, puis skate) est en papier blanc cerne de pointilles au crayon, comme une esquisse.
import { autocollant, rond, eclat, f, ENCRE, TEINTE } from './style.mjs';
import { encre, plat, colorie, oeil, tube, tr, cicatrice, trombone } from './gribouillis.mjs';

const W = 512, H = 640, SOL = 616;
const OS = TEINTE.os.base, MINE = '#565d7a', PAPIER = '#eaeef6';
const os = (ds, o = {}) => colorie(ds, 'os', { H, ...o });

// Cette methode permet de dessiner une partie manquante : papier blanc, contour en pointilles de crayon (deux passes).
export function esquisse(d, w = 6) {
	return `<path d="${d}" fill="${PAPIER}" stroke="${MINE}" stroke-width="${w}" stroke-dasharray="11 10"/>` +
		`<path d="${d}" fill="none" stroke="${MINE}" stroke-width="${f(w * 0.45)}" stroke-dasharray="11 10" stroke-dashoffset="3" opacity=".55" transform="translate(1.8,-1.4)"/>`;
}

// Cette methode permet de dessiner un os manquant le long d'un trace : un tube de papier dont seuls les bords sont pointilles.
export function osEsquisse(d, w = 21) {
	return `<path d="${d}" fill="none" stroke="${MINE}" stroke-width="${w}" stroke-dasharray="11 10" stroke-linecap="butt"/>` +
		`<path d="${d}" fill="none" stroke="${PAPIER}" stroke-width="${w - 11}" stroke-linecap="butt"/>`;
}

// Cette methode permet de poser un os (tube creme cerne d'encre) avec une rotule ronde a chacune de ses articulations.
function membre(d, rotules, w = 16) {
	const R = rotules.map(([x, y]) => rond(x, y, 10));
	return { trait: [{ d, w }], plein: R, art: tube(d, w, OS) + R.map((r) => plat(r, OS, 5.5)).join('') };
}

// --- la tete : la meme sur les trois etats ---
const CRANE = 'M 256 96 C 322 96, 362 140, 360 194 C 359 226, 344 246, 324 256 L 320 290 C 318 306, 300 312, 256 312 C 212 312, 194 306, 192 290 L 188 256 C 168 246, 153 226, 152 194 C 150 140, 190 96, 256 96 Z';
const ORBITE_G = 'M 184 204 C 182 176, 240 172, 246 202 C 250 230, 190 234, 184 204 Z', ORBITE_D = 'M 266 202 C 272 172, 330 176, 328 204 C 322 234, 262 230, 266 202 Z';
const BONNET = 'M 150 168 C 132 92, 196 46, 262 48 C 334 50, 388 96, 362 170 C 300 144, 212 144, 150 168 Z';
const REVERS = 'M 146 150 C 206 120, 306 120, 366 152 L 362 186 C 304 158, 208 158, 150 184 Z';
const POINTE = 'M 318 64 C 356 44, 398 60, 404 96 C 384 84, 356 86, 338 98 Z';
const SOURIRE = 'M 204 262 C 232 274, 284 272, 312 250 L 310 284 C 284 302, 232 302, 208 290 Z';

// Cette methode permet de dessiner la tete de Sket : bonnet, orbites noires, paupieres lourdes, sourire en coin et dent en or.
function tete(T) {
	const paupiere = (x, y, r, pente) => `<path d="M ${x - r - 3} ${y + pente} C ${x - r} ${y - r * 1.35}, ${x + r} ${y - r * 1.35}, ${x + r + 3} ${y - pente} Z" fill="${OS}" stroke="${ENCRE}" stroke-width="5.5"/>`;
	const visage = plat(ORBITE_G, ENCRE, 5) + plat(ORBITE_D, ENCRE, 5) +
		oeil(216, 205, 18, 222, 209, 8) + oeil(297, 205, 18, 303, 209, 8) + paupiere(216, 205, 18, -5) + paupiere(297, 205, 18, 4) +
		encre('M 186 172 C 202 154, 230 154, 246 170', 8) + encre('M 268 180 C 286 170, 308 170, 326 180', 8) +
		plat('M 256 228 C 246 238, 242 248, 250 250 L 256 244 L 262 250 C 270 248, 266 238, 256 228 Z', ENCRE, 4) +
		plat(SOURIRE, '#fff', 6) + plat('M 276 270 L 294 263 L 294 293 L 277 297 Z', TEINTE.jaune.base, 4) +
		encre('M 224 271 L 225 297 M 242 274 L 242 300 M 259 274 L 259 300 M 276 271 L 277 297 M 294 263 L 294 293', 4) +
		`<path d="M 282 270 l 6 -2" stroke="#fff" stroke-width="3.5" fill="none"/>` +
		encre('M 330 232 l -12 8 l 10 8 l -8 10', 4.5) + cicatrice(176, 250, 74, 30);
	const bonnet = plat(POINTE, TEINTE.orange.dark) + colorie([BONNET], 'orange', { H, pas: 34, ep: 20 }) + plat(REVERS, TEINTE.orange.dark) +
		encre('M 182 143 L 184 172 M 214 133 L 216 162 M 248 128 L 249 158 M 282 129 L 282 159 M 314 135 L 312 164 M 342 146 L 338 175', 4) +
		plat(eclat(214, 96, 20, 9, 5, 4, -1.57, 0), TEINTE.jaune.base, 4.5) +
		`<path d="M 262 66 C 296 66, 326 80, 344 104" fill="none" stroke="#fff" stroke-width="6" opacity=".6"/>`;
	const tb = trombone(372, 150, 24, 1);
	return [
		{ tr: T, plein: [CRANE], art: os([CRANE]) + visage },
		{ tr: T, plein: [BONNET, REVERS, POINTE], art: bonnet },
		{ ...tb, tr: `${T} ${tb.tr}` },
	];
}

// --- le tronc : colonne, bassin, cage thoracique ---
const CAGE = 'M 256 326 C 302 326, 324 348, 322 382 C 320 412, 298 428, 256 428 C 214 428, 192 412, 190 382 C 188 348, 210 326, 256 326 Z';
const BASSIN = 'M 204 450 C 226 440, 286 440, 308 450 C 318 472, 298 492, 256 494 C 214 492, 194 472, 204 450 Z';
const COTE = (y, l) => `M ${256 - l} ${y} C ${256 - l + 10} ${y + 9}, ${246} ${y + 9}, 248 ${y + 2} L 264 ${y + 2} C 266 ${y + 9}, ${256 + l - 10} ${y + 9}, ${256 + l} ${y} C ${256 + l - 8} ${y + 20}, ${264} ${y + 20}, 256 ${y + 13} C 248 ${y + 20}, ${256 - l + 8} ${y + 20}, ${256 - l} ${y} Z`;

// Cette methode permet de dessiner le tronc de Sket (colonne, bassin, cotes en creux) dans un repere tourne ou deplace.
function tronc(T) {
	const COLONNE = 'M 256 300 L 256 462';
	return [
		{ tr: T, trait: [{ d: COLONNE, w: 18 }], art: tube(COLONNE, 18, OS) + encre('M 249 438 L 263 438 M 249 318 L 263 318', 4) },
		{ tr: T, plein: [BASSIN], art: os([BASSIN]) + plat(rond(236, 466, 7, 9), ENCRE, 3) + plat(rond(276, 466, 7, 9), ENCRE, 3) },
		{ tr: T, plein: [CAGE], art: os([CAGE]) + [350, 374, 398].map((y, i) => plat(COTE(y, 44 - i * 5), ENCRE, 3)).join('') },
	];
}

// --- mains, chaussures, skate ---
// Cette methode permet de poser un poing ; avec « pouce » (angle en degres), c'est un pouce leve : doigts replies en travers,
// pouce court et epais qui part du bord du poing (cote = -1 ou 1 choisit ce bord).
function poing(x, y, pouce, cote = 1) {
	const P = rond(x, y, 17);
	if (pouce === undefined) return { plein: [P], art: plat(P, OS, 6) + encre(`M ${x - 7} ${y - 4} l 0 9 M ${x} ${y - 5} l 0 10 M ${x + 7} ${y - 4} l 0 9`, 3.5) };
	const a = (pouce * Math.PI) / 180, ux = Math.cos(a), uy = Math.sin(a), vx = -uy * cote, vy = ux * cote;
	const pt = (u, v) => `${f(x + ux * u + vx * v)} ${f(y + uy * u + vy * v)}`;
	const d = `M ${pt(-2, 9)} L ${pt(27, 11)}`;
	const plis = [-7, 0, 7].map((u) => `M ${pt(u, -12)} L ${pt(u, 2)}`).join(' ');
	return { plein: [P], trait: [{ d, w: 16 }], art: tube(d, 16, OS) + plat(P, OS, 6) + encre(plis, 3.5) + `<path d="M ${pt(-2, 9)} L ${pt(13, 10)}" fill="none" stroke="${OS}" stroke-width="8.8"/>` };
}

// Cette methode permet de poser une main ouverte, paume vers le haut, trois doigts ecartes autour de l'angle donne.
function paume(x, y, angle) {
	const P = rond(x, y, 16);
	const doigts = [-36, 0, 36].map((da) => {
		const a = ((angle + da) * Math.PI) / 180;
		return `M ${f(x + Math.cos(a) * 9)} ${f(y + Math.sin(a) * 9)} L ${f(x + Math.cos(a) * 31)} ${f(y + Math.sin(a) * 31)}`;
	});
	return { plein: [P], trait: doigts.map((d) => ({ d, w: 12 })), art: doigts.map((d) => tube(d, 12, OS)).join('') + plat(P, OS, 6) };
}

const CHAUSSURE = 'M 0 0 C -4 -26, 22 -28, 29 -14 C 50 -14, 66 -6, 66 8 C 66 14, 60 18, 52 18 L 2 18 C -8 18, -8 4, 0 0 Z';
const LANGUETTE = 'M 4 -16 C 2 -36, 26 -38, 28 -18 Z';
// Cette methode permet de poser une grosse chaussure de skate (pointe vers +x, mx = -1 pour la retourner).
function chaussure(x, y, rot, mx = 1, manque = false) {
	if (manque) return { tr: tr(x, y, rot, 1, mx), plein: [CHAUSSURE, LANGUETTE], art: esquisse(LANGUETTE, 4.5) + esquisse(CHAUSSURE) };
	return {
		tr: tr(x, y, rot, 1, mx), plein: [CHAUSSURE, LANGUETTE],
		art: plat(LANGUETTE, '#fff', 5) + plat(CHAUSSURE, TEINTE.bleu.base, 6) + `<path d="M 34 -11 C 50 -11, 62 -4, 64 6 L 38 6 Z" fill="#fff" stroke="${ENCRE}" stroke-width="4"/>` +
			`<path d="M -4 11 L 64 11" stroke="#fff" stroke-width="5" fill="none"/>` + encre('M -5 8 L 65 8', 3.5) + encre('M 10 -12 l 12 4 M 9 -4 l 13 4', 3.5),
	};
}

const PLANCHE = 'M -152 -14 C -142 2, -128 4, -112 4 L 112 4 C 128 4, 142 2, 152 -14';
// Cette methode permet de poser le skate de profil : plateau releve aux deux bouts, deux roues ; (x, y) = roue arriere.
function skate(x, y, rot, manque = false) {
	const T = `translate(${x},${y}) rotate(${rot}) translate(88,-22)`;
	const roues = [rond(-88, 22, 15), rond(88, 22, 15)], axes = ['M -88 8 L -88 16', 'M 88 8 L 88 16'];
	if (manque) {
		return { tr: T, plein: roues, trait: [{ d: PLANCHE, w: 17 }],
			art: osEsquisse(PLANCHE, 17) + roues.map((r) => esquisse(r, 4.5)).join('') };
	}
	return {
		tr: T, plein: roues, trait: [{ d: PLANCHE, w: 17 }, ...axes.map((d) => ({ d, w: 12 }))],
		art: axes.map((d) => tube(d, 12, '#cfd5e4')).join('') + tube(PLANCHE, 17, TEINTE.rouge.base) +
			`<path d="M -96 0 L 96 0" stroke="${TEINTE.jaune.base}" stroke-width="4" stroke-dasharray="16 12" fill="none"/>` +
			roues.map((r) => plat(r, TEINTE.vert.base, 6)).join('') + plat(rond(-88, 22, 5), '#fff', 3.5) + plat(rond(88, 22, 5), '#fff', 3.5),
	};
}

const trait = (d, w = 8) => ({ trait: [{ d, w }], art: encre(d, w) });
const ECH = { tr: `translate(256 ${SOL}) scale(0.92) translate(-256 -${SOL})` };

// Cette methode permet de composer Sket dans un de ses trois etats : « assis » (sans jambes), « debout », « skate ».
function sket(etat) {
	const C = [];
	if (etat === 'assis') {
		// pose au sol, il frime quand meme : le pouce vers lui, l'autre main qui presente sa rampe ; ses jambes ne sont qu'esquissees
		const T = 'translate(0,122)';
		const JG = 'M 228 600 L 122 600', JD = 'M 284 600 L 390 600';
		C.push({ trait: [{ d: JG, w: 21 }, { d: JD, w: 21 }], art: osEsquisse(JG) + osEsquisse(JD) });
		C.push(chaussure(100, 608, 90, -1, true), chaussure(412, 608, -90, 1, true));
		C.push(...tronc(T));
		C.push(...tete(`${T} rotate(-5 256 312)`));
		C.push({ tr: T, ...membre('M 200 350 C 178 362, 160 374, 146 388 C 144 372, 146 356, 150 342', [[200, 350], [146, 388]]) });
		C.push({ tr: T, ...poing(154, 324, -28, 1) });
		C.push({ tr: T, ...membre('M 312 350 C 334 362, 350 372, 364 378 C 380 372, 394 364, 408 354', [[312, 350], [364, 378]]) });
		C.push({ tr: T, ...paume(420, 344, -48) });
		C.push(trait('M 440 408 l 28 -8', 7), trait('M 448 436 l 28 0', 7));
	} else if (etat === 'debout') {
		// ses jambes sont revenues : il gonfle un biceps qu'il n'a pas, l'autre poing sur la hanche ; son skate n'est encore qu'esquisse
		C.push(membre('M 238 484 C 232 510, 228 530, 226 548 C 222 560, 218 570, 216 578', [[238, 484], [226, 540]]));
		C.push(membre('M 274 484 C 280 510, 284 530, 286 548 C 290 560, 294 570, 296 578', [[274, 484], [286, 540]]));
		C.push(chaussure(230, 584, 0, -1), chaussure(282, 584, 0));
		C.push(skate(168, 601, 0, true));
		C.push(...tronc(''));
		C.push(...tete('rotate(-5 256 312)'));
		C.push(membre('M 200 350 C 176 354, 152 356, 130 354 C 124 334, 120 316, 118 300', [[200, 350], [130, 354]]));
		C.push(poing(116, 282));
		C.push(membre('M 312 350 C 332 366, 348 384, 358 400 C 342 418, 326 434, 312 448', [[312, 350], [358, 400]]));
		C.push(poing(302, 456));
		C.push(trait('M 62 262 l 22 10', 7), trait('M 56 298 l 24 0', 7), trait('M 84 228 l 14 20', 7));
	} else {
		// en equilibre sur les roues arriere, bras en balancier : il a tout ce qu'il voulait, et il le montre
		const T = 'translate(14,-36) rotate(-7 256 470)';
		C.push(trait('M 52 548 L 100 548', 8), trait('M 42 580 L 84 580', 8));
		C.push(skate(194, 600, -12));
		C.push(membre('M 254 442 C 236 462, 220 482, 210 500 C 208 516, 208 530, 210 544', [[254, 442], [210, 500]]));
		C.push(membre('M 290 442 C 310 456, 326 470, 336 484 C 340 496, 342 506, 344 516', [[290, 442], [336, 484]]));
		C.push(chaussure(180, 552, -12), chaussure(316, 522, -12));
		C.push(...tronc(T));
		C.push(...tete(`${T} rotate(-3 256 312)`));
		C.push({ tr: T, ...membre('M 200 350 C 178 344, 160 334, 146 322 C 130 314, 116 304, 104 294', [[200, 350], [146, 322]]) });
		C.push({ tr: T, ...paume(92, 284, 214) });
		C.push({ tr: T, ...membre('M 312 350 C 334 356, 352 358, 368 356 C 384 346, 398 334, 410 322', [[312, 350], [368, 356]]) });
		C.push({ tr: T, ...poing(420, 306, -78, -1) });
	}
	return autocollant(W, H, C, ECH);
}

export const ETATS = [
	{ nom: 'assis', quand: 'avant la quête 1 : sans jambes' },
	{ nom: 'debout', quand: 'après la quête 1 : jambes revenues, pas encore de skate' },
	{ nom: 'skate', quand: 'après la quête 2 : en équilibre sur son skate' },
];

// Cette methode permet de lister les images de Sket : un autocollant par etat, au meme cadrage et a la meme echelle.
export function images() {
	return ETATS.map((e) => ({
		groupe: 'personnages', nom: `sket_${e.nom}`, W, H, svg: sket(e.nom), studs: [5.6, 7], famille: 'sket', pose: e.nom, meta: { role: 'quete', quand: e.quand },
	}));
}
