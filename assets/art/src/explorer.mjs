// Se balader (#77) : Smudge, la tache d'encre louche (manteau ferme, manteau ouvert), le trombone, et ses quatre objets de papeterie.
// Smudge : 512 x 640 comme Sket, sol au bas de l'image. Les deux manteaux partagent flaque, souliers, tete et chapeau, au meme endroit.
// « variantes » : les versions B, non retenues, dessinees pour la planche seulement (hors manifeste, hors jeu).
import { autocollant, blob, cadrage, dessin, document_, eclat, rond, ruban, f, ENCRE, TEINTE } from './style.mjs';
import { encre, plat, colorie, oeil, tube, tr } from './gribouillis.mjs';
import { goutte } from './collection.mjs';
import { bouge, couleur, poly, rect, rondInverse, tourne } from './monde_kit.mjs';

const W = 512, H = 640;
const ROUGE = TEINTE.rouge.base, OR = TEINTE.jaune.base;
const col = (ds, o) => colorie(ds, 'encre', { H, ...o });
const TACHE = { fond: '#332c47', couleur: '#282239' }, LUEUR = '#8f87ad', PAUPIERE = '#5a5275';
const BEIGE = { fond: '#f0d9a8', couleur: '#e6c78d' }, BEIGE_D = '#c79d55';
const DOUBLURE = { fond: ROUGE, couleur: '#e3264a' };
const lueur = (d, w = 7, op = 0.9) => `<path d="${d}" fill="none" stroke="${LUEUR}" stroke-width="${w}" opacity="${op}"/>`;

// =========================== LE TROMBONE ===========================
// Le fil, dans un carre de 128 : trois montants bien ecartes, pour que les vides restent ouverts a 24 px, et deux bouts droits
// (un bout qui s'enroule au milieu se lit comme une arobase).
const FIL = 'M 93 46 L 93 90 C 93 128, 35 128, 35 90 L 35 34 C 35 2, 64 2, 64 34 L 64 88';

// Cette methode permet de dessiner le trombone a ramasser : un seul fil jaune, tres epais, cerne d'encre, sur le bord blanc du butin.
function trombone() {
	const fil = (couleurFil, w, plus = '') => `<path d="${FIL}" fill="none" stroke="${couleurFil}" stroke-width="${w}"${plus}/>`;
	return document_(128, 128, `<g filter="url(#wobDoux)" stroke-linejoin="round" stroke-linecap="round"><g transform="translate(64 64) rotate(14) scale(.82) translate(-64 -64)">` +
		fil('#fff', 34) + fil(ENCRE, 21) + fil(TEINTE.jaune.dark, 11) + fil(OR, 8.5, ' transform="translate(-1.2 -1.2)"') +
		`<path d="M 34 58 L 34 34 C 34 22, 40 14, 47 12" fill="none" stroke="#fff" stroke-width="4" opacity=".9"/></g></g>`, { tremble: 4 });
}

// Cette methode permet d'accrocher ce meme trombone sur le manteau de Smudge (calque a part, avec son propre bord).
function agrafe(x, y, rot, k = 0.52) {
	const T = `translate(${x} ${y}) rotate(${rot}) scale(${k}) translate(-64 -65)`;
	return { tr: T, trait: [{ d: FIL, w: 8 }], art: encre(FIL, 21) + `<path d="${FIL}" fill="none" stroke="${OR}" stroke-width="10"/>` };
}

// =========================== LES OBJETS : la marchandise ===========================
const main = (() => {
	// une main ouverte, posee en plein sur la peinture : la paume, quatre doigts, le pouce
	const doigt = (x1, y1, x2, y2, w) => ruban([[x1, y1], [(x1 + x2) / 2, (y1 + y2) / 2], [x2, y2]], w, w * 0.86);
	const bouts = [[84, 62], [106, 48], [130, 49], [152, 64], [64, 108]];
	return { paume: rond(118, 116, 30, 27), doigts: [doigt(98, 104, 84, 62, 17), doigt(110, 96, 106, 48, 17), doigt(126, 96, 130, 49, 17), doigt(138, 104, 152, 64, 17), doigt(100, 124, 64, 108, 18)], bouts: bouts.map(([x, y]) => rond(x, y, 8)) };
})();
const MAIN = [main.paume, ...main.doigts, ...main.bouts];

// le panneau : la peinture n'etait pas seche, et quelqu'un a touche quand meme
const PANNEAU = {
	w: 240, h: 250, ancreBas: true,
	pieces: [
		{ d: poly([44, 170], [66, 170], [52, 246], [28, 246]), c: 'brun' }, { d: poly([174, 170], [196, 170], [212, 246], [188, 246]), c: 'brun' },
		{ d: 'M 22 24 L 216 16 C 224 16, 226 20, 226 28 L 220 184 C 220 192, 216 194, 208 194 L 32 198 C 24 198, 20 194, 20 186 L 14 34 C 14 26, 16 24, 22 24 Z', c: 'jaune', motif: MAIN.map((d) => `<path d="${d}" fill="${TEINTE.bleu.base}" stroke="${TEINTE.bleu.base}" stroke-width="3"/>`).join('') +
			`<path d="M 104 136 L 104 172 M 120 138 L 120 158 M 134 134 L 134 184" fill="none" stroke="${TEINTE.bleu.base}" stroke-width="10" stroke-linecap="round"/>` },
		// la peinture rouge du haut, qui coule encore
		{ d: 'M 10 30 C 8 14, 20 8, 34 10 L 208 4 C 226 2, 236 12, 230 28 C 230 46, 226 62, 217 62 C 206 62, 208 44, 204 36 C 196 30, 190 34, 188 42 C 186 50, 176 50, 174 40 C 166 30, 90 28, 66 34 C 58 38, 62 58, 52 58 C 42 58, 44 42, 38 40 C 32 40, 34 86, 23 86 C 10 86, 12 50, 10 30 Z', c: 'rouge' },
	],
	lignes: [{ d: 'M 30 18 C 80 14, 130 14, 176 12', clair: true, fin: true }, { d: 'M 172 118 c 8 -9, 12 9, 20 0 M 168 142 c 7 -9, 11 9, 18 0 c 5 -6, 8 5, 12 0 M 170 166 c 8 -8, 12 8, 20 0', fin: true }],
};

// le papier calque : la feuille du dessous montre un monstre ; le calque par-dessus le recopie, un coin se souleve
const BESTIOLE = 'M 70 176 C 58 130, 62 98, 78 84 L 74 54 L 100 72 C 112 68, 126 68, 138 72 L 162 52 L 160 84 C 178 100, 180 132, 170 176 C 160 168, 152 168, 145 178 C 136 168, 128 168, 120 178 C 112 168, 104 168, 95 178 C 88 168, 80 168, 70 176 Z';
const CALQUE = {
	w: 240, h: 240,
	pieces: [
		{ d: poly([14, 34], [200, 22], [230, 226], [36, 236]), c: 'creme', motif: `<path d="${BESTIOLE}" fill="${TEINTE.rose.base}" stroke="${ENCRE}" stroke-width="7"/>` },
		{ d: 'M 40 14 L 214 22 C 220 22, 222 26, 222 32 L 219 92 L 92 220 L 32 217 C 26 217, 24 213, 24 207 L 33 22 C 33 16, 35 14, 40 14 Z', c: 'bleuClair', motif: `<path d="${BESTIOLE}" fill="${TEINTE.rose.base}" opacity=".38"/>` },
		{ d: 'M 219 92 C 192 92, 164 104, 148 124 C 138 142, 118 190, 92 220 Z', c: 'blanc' },
		{ d: tourne(rect(88, 2, 62, 24), -5, 119, 14), c: 'jaune', fin: true },
	],
	lignes: [
		{ d: BESTIOLE.slice(0, -2), sous: 1 }, { d: 'M 90 134 C 102 146, 122 148, 138 138', sous: 1 }, { d: 'M 104 143 L 109 153 L 115 145', fin: true, sous: 1 },
		{ d: 'M 48 42 L 43 118', clair: true },
	],
	yeux: [[102, 106, 14], [138, 103, 11]], pupilles: [[106, 108, 6], [140, 105, 5]],
};

// le pochoir : une plaque verte de trousse d'ecole, le meme monstre decoupe a jour, les yeux tenus par leurs ponts, de la bombe autour.
// La decoupe tourne a l'envers de la plaque : c'est un vrai trou, on voit le fond a travers.
const DECOUPE = bouge('M 74 162 C 82 150, 90 150, 97 162 C 105 150, 113 150, 121 162 C 129 150, 137 150, 145 162 C 152 150, 160 150, 168 162 C 174 142, 176 128, 174 117 L 157 117 C 152 129, 130 127, 130 110 C 130 93, 152 91, 157 103 L 172 103 C 170 90, 164 80, 154 72 L 162 40 L 134 58 C 126 56, 116 56, 108 58 L 80 40 L 88 72 C 78 80, 72 90, 70 103 L 85 103 C 90 91, 112 93, 112 110 C 112 127, 90 129, 85 117 L 68 117 C 66 128, 68 142, 74 162 Z', 0, 0, 1.28, 121, 100);
const POCHOIR = {
	w: 240, h: 250,
	pieces: [
		{ d: `${rect(16, 10, 208, 230, 20)} ${DECOUPE} ${rondInverse(58, 212, 13)} M 109 200 L 109 225 L 134 225 L 134 200 Z M 184 198 L 168 226 L 200 226 Z`, c: 'vert', motif: `<path d="${blob(121, 104, 90, 86, 9, 0.12, 11)}" fill="${TEINTE.violet.base}"/><g fill="${TEINTE.violet.base}"><circle cx="36" cy="40" r="7"/><circle cx="208" cy="34" r="5"/><circle cx="212" cy="182" r="6"/><circle cx="32" cy="178" r="5"/></g>` },
	],
	lignes: [{ d: 'M 30 34 C 32 28, 36 26, 42 26 L 62 26', clair: true }],
};

// la moustache A : un guidon de dandy, colle par un bout de ruban adhesif
const demiGuidon = (m) => {
	const X = (x) => (m === 1 ? x : 400 - x);
	return ruban([[X(208), 92], [X(150), 76], [X(98), 124], [X(42), 126], [X(16), 78], [X(38), 42], [X(62), 62]], 108, 12, 10);
};
const MOUSTACHE_A = {
	w: 400, h: 190,
	pieces: [{ d: demiGuidon(1), c: 'brun' }, { d: demiGuidon(-1), c: 'brun' }, { d: tourne(rect(164, 66, 72, 40), -8, 200, 86), c: 'creme', fin: true }],
	lignes: [
		{ d: 'M 150 96 C 130 102, 112 122, 88 132 M 158 116 C 144 120, 130 132, 116 140', fin: true }, { d: 'M 250 96 C 270 102, 288 122, 312 132 M 242 116 C 256 120, 270 132, 284 140', fin: true },
		{ d: 'M 144 48 C 126 52, 112 66, 98 82', clair: true }, { d: 'M 256 48 C 268 50, 277 56, 285 63', clair: true },
	],
};
// la moustache B : un gros balai noir de morse, l'elastique qui pend
const MOUSTACHE_B = {
	w: 400, h: 190,
	pieces: [
		{ d: ruban([[70, 90], [36, 70], [12, 34]], 9, 9), c: 'jaune', fin: true }, { d: ruban([[330, 90], [364, 70], [388, 34]], 9, 9), c: 'jaune', fin: true },
		{ d: 'M 200 44 C 176 10, 110 16, 76 64 C 52 98, 46 134, 50 168 L 74 146 L 84 178 L 106 148 L 120 180 L 140 146 L 156 172 L 174 138 L 188 160 L 200 134 L 212 160 L 226 138 L 244 172 L 260 146 L 280 180 L 294 148 L 316 178 L 326 146 L 350 168 C 354 134, 348 98, 324 64 C 290 16, 224 10, 200 44 Z', c: 'acier' },
	],
	lignes: [{ d: 'M 200 48 L 200 100' }, { d: 'M 160 60 L 144 116 M 120 74 L 102 122 M 240 60 L 256 116 M 280 74 L 298 122', fin: true }, { d: 'M 104 54 C 118 40, 134 34, 150 34', clair: true }],
};

// Cette methode permet de rendre la moustache avec le bord blanc des autocollants : elle se colle sur des gueules noires.
function moustache(def) {
	const S = 512, marge = 38, c = cadrage(def, S, S, marge);
	const svg = dessin(def, 'rempli', S, S, { marge, trait: 9, contour: 12 });
	const bord = (ep, teinte) => `<g fill="${teinte}" stroke="${teinte}" stroke-width="${f(ep / c.k)}" stroke-linejoin="round">${def.pieces.map((p) => `<path d="${p.d}"/>`).join('')}</g>`;
	return svg.replace('</defs>\n', `</defs>\n<g filter="url(#wob)"><g transform="${c.tr}">${bord(39, '#a9b1c6')}${bord(34, '#ffffff')}</g></g>`);
}

// Cette methode permet d'accrocher un objet en petit dans la doublure : ses vraies pieces, avec un trait a l'epaisseur du personnage.
function etalage(def, x, y, rot, k) {
	const T = `translate(${x} ${y}) rotate(${rot}) scale(${k}) translate(${-def.w / 2} ${-def.h / 2})`, w = (n) => f(n / k);
	const sil = (ep, teinte) => `<g fill="${teinte}" stroke="${teinte}" stroke-width="${w(ep)}">${def.pieces.map((p) => `<path d="${p.d}"/>`).join('')}</g>`;
	const pieces = def.pieces.map((p, i) => {
		const id = `et${Math.round(x)}_${Math.round(y)}_${i}`;
		return `<path d="${p.d}" fill="${TEINTE[p.c].base}"/>` + (p.motif ? `<clipPath id="${id}"><path d="${p.d}"/></clipPath><g clip-path="url(#${id})">${p.motif}</g>` : '') + encre(p.d, w(p.fin ? 3.2 : 4.5)) +
			def.lignes.filter((l) => l.sous === i && !l.fin).map((l) => encre(l.d, w(3.2))).join('');
	}).join('');
	const lignes = def.lignes.filter((l) => !l.fin && !l.clair && l.sous === undefined).map((l) => encre(l.d, w(3.2))).join('');
	const yeux = (def.yeux || []).map(([a, b, r]) => `<circle cx="${a}" cy="${b}" r="${r}" fill="#fff" stroke="${ENCRE}" stroke-width="${w(2.6)}"/>`).join('') + (def.pupilles || []).map(([a, b, r]) => `<circle cx="${a}" cy="${b}" r="${r}" fill="${ENCRE}"/>`).join('');
	return `<g transform="${T}">${sil(9, '#fff')}${pieces}${lignes}${yeux}</g>`;
}

// =========================== SMUDGE ===========================
const SOULIER = 'M -30 18 C -36 -6, -22 -22, 0 -20 C 14 -18, 24 -8, 42 -4 C 58 0, 62 10, 58 18 Z';
// Cette methode permet de poser les deux souliers de ville, trop grands, les pointes en dehors.
const souliers = (xg, xd) => [[xg, -1], [xd, 1]].map(([x, m]) => ({ tr: tr(x, 598, 0, 1, m), plein: [SOULIER], art: plat(SOULIER, TEINTE.brun.dark, 6.5) + plat('M 30 -8 C 50 -4, 62 4, 58 18 L 28 18 C 24 8, 24 0, 30 -8 Z', '#fff', 5) + encre('M -30 18 L 58 18', 7) }));

// Cette methode permet de composer Smudge A, trapu, noye dans un impermeable trop large ; « ouvert » : il ecarte les deux pans.
function smudgeA(ouvert) {
	const C = [];
	const FLAQUE = 'M 84 604 C 78 586, 118 582, 150 584 C 210 574, 310 574, 366 584 C 404 580, 440 590, 430 604 C 428 620, 384 616, 356 618 L 150 618 C 118 620, 88 618, 84 604 Z';
	C.push({ plein: [FLAQUE], art: col([FLAQUE], TACHE) + lueur('M 104 600 C 112 594, 124 592, 136 592', 5) });
	C.push(...souliers(204, 308));
	// le col releve, derriere la tete
	const COLS = ['M 206 392 L 118 330 L 126 262 C 160 276, 196 310, 214 344 Z', 'M 306 392 L 394 330 L 386 262 C 352 276, 316 310, 298 344 Z'];
	if (!ouvert) {
		const MANTEAU = 'M 174 334 C 136 346, 120 396, 110 464 C 104 506, 94 540, 90 566 C 140 584, 200 588, 256 584 C 316 588, 372 584, 422 566 C 418 540, 408 506, 402 464 C 392 396, 376 346, 338 334 Z';
		// les pans baillent entre les trombones : on voit l'encre
		const BAILLE = ['M 262 392 C 276 404, 278 416, 266 430 C 256 416, 254 404, 262 392 Z', 'M 266 438 C 282 452, 282 466, 268 480 C 256 466, 256 452, 266 438 Z', 'M 268 488 C 286 502, 286 518, 272 532 C 258 518, 258 502, 268 488 Z', 'M 272 540 C 286 552, 294 570, 296 586 L 260 586 C 260 570, 262 554, 272 540 Z'];
		C.push({ plein: [MANTEAU], art: col([MANTEAU], BEIGE) + BAILLE.map((d) => plat(d, TACHE.fond, 5)).join('') +
			encre('M 244 446 l -20 -6 M 244 494 l -22 -2 M 246 540 l -20 4 M 296 440 l 20 -8 M 300 490 l 22 -4 M 304 540 l 20 2', 4) + `<path d="M 104 552 C 150 568, 206 572, 250 569 M 304 570 C 340 571, 376 566, 408 552" fill="none" stroke="${BEIGE_D}" stroke-width="5"/>` });
		// les bras : les deux mains au fond des poches, l'air de rien
		for (const m of [1, -1]) {
			const X = (x) => (m === 1 ? x : 512 - x);
			const MANCHE = ruban([[X(196), 340], [X(134), 388], [X(106), 456], [X(160), 502]], 50, 48);
			C.push({ plein: [MANCHE], art: col([MANCHE], BEIGE) + encre(`M ${X(98)} 448 l ${m * 18} -4 M ${X(100)} 466 l ${m * 18} -8`, 4) });
			const POCHE = `M ${X(144)} 484 L ${X(204)} 498 L ${X(198)} 544 L ${X(140)} 532 Z`;
			C.push({ art: plat(POCHE, BEIGE.fond, 6) + encre(`M ${X(144)} 496 L ${X(202)} 510`, 4) });
		}
		C.push(agrafe(268, 434, 80), agrafe(270, 484, 98), agrafe(272, 536, 82));
	} else {
		// le dos du manteau, puis la tache elle-meme, qui goutte entre les souliers
		const DOS = 'M 176 340 L 336 340 L 372 572 C 320 582, 192 582, 140 572 Z';
		const TRONC = 'M 194 340 C 176 410, 168 470, 170 530 C 172 554, 190 556, 194 540 C 200 528, 212 530, 214 546 C 216 580, 236 580, 238 550 C 242 536, 256 536, 260 556 C 262 598, 284 598, 286 554 C 290 536, 302 534, 306 546 C 312 566, 334 562, 338 534 C 344 470, 336 410, 318 340 Z';
		C.push({ plein: [DOS], art: plat(DOS, TEINTE.rouge.dark, 6.5) });
		C.push({ plein: [TRONC], art: col([TRONC], TACHE) + lueur('M 198 430 C 192 460, 190 484, 192 506', 8) });
		for (const m of [1, -1]) {
			const X = (x) => (m === 1 ? x : 512 - x);
			const MANCHE = ruban([[X(172), 366], [X(112), 362], [X(56), 392]], 56, 42);
			C.push({ plein: [MANCHE], art: col([MANCHE], BEIGE) });
			// le pan : l'etoffe beige, et la doublure rouge ou pend la marchandise
			const PAN = `M ${X(190)} 372 C ${X(140)} 376, ${X(90)} 382, ${X(48)} 392 C ${X(36)} 450, ${X(30)} 510, ${X(30)} 560 C ${X(76)} 584, ${X(130)} 588, ${X(172)} 576 C ${X(172)} 500, ${X(178)} 430, ${X(190)} 372 Z`;
			const SOIE = `M ${X(180)} 384 C ${X(140)} 386, ${X(100)} 392, ${X(64)} 402 C ${X(54)} 456, ${X(48)} 506, ${X(47)} 550 C ${X(84)} 568, ${X(126)} 572, ${X(162)} 564 C ${X(162)} 500, ${X(168)} 436, ${X(180)} 384 Z`;
			C.push({ plein: [PAN], art: col([PAN], BEIGE) + col([SOIE], { ...DOUBLURE, w: 5 }) + (m === 1
				? etalage(CALQUE, 116, 438, -6, 0.3) + etalage(POCHOIR, 104, 522, 7, 0.29)
				: etalage(PANNEAU, 392, 438, 5, 0.3) + etalage(MOUSTACHE_A, 394, 524, -6, 0.22)) });
			// la main d'encre, qui tient le bord du pan
			const POING = rond(X(50), 396, 23);
			C.push({ plein: [POING], art: plat(POING, TACHE.fond, 6.5) + lueur(`M ${X(40)} 388 l ${m * 18} 4 M ${X(38)} 400 l ${m * 18} 3`, 4) });
		}
		// deux trombones ont lache avec le pan, le dernier tient encore au bord
		C.push(agrafe(468, 446, 80, 0.44), agrafe(470, 494, 98, 0.44), agrafe(471, 541, 82, 0.44));
	}
	C.push({ plein: COLS, art: col(COLS, BEIGE) + encre('M 134 318 L 186 360 M 378 318 L 326 360', 4) });
	// la tete : une tache qui coule par-dessus son col
	const TETE = 'M 142 206 C 140 156, 190 128, 256 128 C 322 128, 372 156, 372 208 C 372 238, 386 262, 382 292 C 379 314, 360 314, 356 296 C 350 312, 342 330, 336 352 C 332 376, 310 376, 308 354 C 302 340, 292 342, 288 354 C 288 384, 280 404, 268 404 C 254 404, 250 382, 248 356 C 240 340, 226 342, 220 356 C 217 380, 196 380, 192 356 C 184 336, 168 326, 160 304 C 152 322, 132 314, 134 292 C 132 262, 144 238, 142 206 Z';
	C.push({ plein: [TETE], art: col([TETE], TACHE) + lueur('M 158 262 C 156 276, 160 290, 168 302', 8) + lueur('M 268 372 L 268 386 M 205 350 L 205 360 M 322 346 L 322 356', 6) + visageA() });
	C.push(chapeau('translate(0 6) rotate(-4 256 170)', TEINTE.brun.base, ROUGE));
	// une goutte qui part de travers : il laisse des traces partout
	const G = [goutte(442, 300, 1), goutte(66, 262, 0.8)];
	C.push({ plein: G, art: G.map((d) => plat(d, TACHE.fond, 5)).join('') });
	return autocollant(W, H, C);
}

// Cette methode permet de dessiner son visage : l'oeil qui surveille la rue, les paupieres mefiantes, un sourire crispe de coupable.
function visageA() {
	const paupiere = (x, y, r, a, b) => `<path d="M ${x - r - 3} ${y + a} C ${x - r} ${f(y - r * 1.4)}, ${x + r} ${f(y - r * 1.4)}, ${x + r + 3} ${y + b} Z" fill="${PAUPIERE}" stroke="${ENCRE}" stroke-width="5.5"/>`;
	const DENTS = 'M 208 306 C 232 296, 284 294, 312 300 C 318 318, 304 328, 262 330 C 224 330, 202 324, 208 306 Z';
	return oeil(208, 250, 34, 226, 258, 12) + oeil(300, 248, 29, 316, 256, 10) + paupiere(208, 250, 34, -12, 2) + paupiere(300, 248, 29, 3, -9) +
		plat(DENTS, '#fff', 5.5) + encre('M 230 301 L 231 328 M 250 298 L 251 330 M 271 297 L 271 330 M 292 298 L 291 326', 4) + lueur('M 196 300 C 192 306, 192 312, 196 318 M 324 294 C 328 300, 328 306, 325 312', 5);
}

// Cette methode permet de poser le chapeau mou : calotte pincee, ruban, grand bord qui retombe.
function chapeau(T, feutrine, ruban_) {
	const CALOTTE = 'M 160 170 C 148 116, 166 66, 204 54 C 226 48, 240 72, 258 72 C 278 70, 296 44, 322 56 C 352 74, 362 122, 354 170 Z';
	const BANDE = 'M 157 138 C 210 122, 306 122, 357 138 L 355 172 L 159 172 Z';
	const BORD = 'M 84 204 C 96 170, 176 154, 256 154 C 336 154, 412 166, 428 196 C 436 214, 416 226, 392 216 C 344 198, 300 194, 256 194 C 204 194, 160 202, 124 220 C 100 230, 76 224, 84 204 Z';
	return { tr: T, plein: [CALOTTE, BORD], art: plat(CALOTTE, feutrine) + encre('M 258 74 C 250 88, 248 100, 252 114', 5) + `<path d="M 180 116 C 182 96, 190 82, 204 74" fill="none" stroke="#fff" stroke-width="7" opacity=".55"/>` + plat(BANDE, ruban_, 6) +
		plat(BORD, feutrine) + `<path d="M 108 200 C 130 182, 180 174, 226 171" fill="none" stroke="#fff" stroke-width="6" opacity=".5"/>` };
}

// Cette methode permet de composer Smudge B, le non retenu : long, etroit, le chapeau sur un oeil ; il n'ouvre qu'un seul pan.
function smudgeB(ouvert) {
	const C = [];
	const FLAQUE = 'M 132 604 C 128 588, 170 584, 206 586 C 256 578, 320 582, 356 588 C 388 588, 392 604, 384 612 C 340 620, 170 620, 140 616 C 134 612, 132 608, 132 604 Z';
	C.push({ plein: [FLAQUE], art: col([FLAQUE], TACHE) }, ...souliers(226, 288));
	const COLS = ['M 226 372 L 158 322 L 164 262 C 192 276, 218 304, 230 334 Z', 'M 286 372 L 354 322 L 348 262 C 320 276, 294 304, 282 334 Z'];
	const MANTEAU = 'M 200 326 C 170 338, 160 390, 156 450 L 146 570 C 210 586, 302 586, 366 570 L 356 450 C 352 390, 342 338, 312 326 Z';
	C.push({ plein: [MANTEAU], art: col([MANTEAU], BEIGE) + encre('M 262 380 C 266 440, 268 520, 270 582', 6) });
	const G = ruban([[186, 362], [150, 420], [152, 470], [196, 490]], 46, 38);
	C.push({ plein: [G], art: col([G], BEIGE) + plat('M 178 472 L 232 484 L 228 526 L 176 516 Z', BEIGE.fond, 6) });
	if (ouvert) {
		const TRONC = 'M 262 376 C 300 376, 330 392, 340 440 L 352 572 C 324 580, 296 582, 270 582 Z';
		C.push({ plein: [TRONC], art: plat(TRONC, TACHE.fond, 6) });
		const M = ruban([[322, 362], [390, 356], [452, 384]], 50, 38), PAN = 'M 318 372 C 370 372, 420 376, 462 386 C 476 440, 482 510, 484 566 C 440 588, 380 588, 338 578 C 336 500, 330 430, 318 372 Z', SOIE = 'M 332 384 C 374 384, 414 388, 450 396 C 460 446, 466 506, 467 556 C 430 572, 386 574, 350 566 C 348 500, 342 436, 332 384 Z';
		C.push({ plein: [M], art: col([M], BEIGE) });
		C.push({ plein: [PAN], art: col([PAN], BEIGE) + col([SOIE], { ...DOUBLURE, w: 5 }) + etalage(CALQUE, 368, 424, -6, 0.22) + etalage(PANNEAU, 426, 432, 5, 0.22) + etalage(POCHOIR, 380, 492, 5, 0.22) + etalage(MOUSTACHE_A, 410, 546, -4, 0.2) });
		C.push({ plein: [rond(464, 390, 20)], art: plat(rond(464, 390, 20), TACHE.fond, 6.5) }, agrafe(476, 446, 80, 0.4), agrafe(480, 496, 98, 0.4), agrafe(482, 542, 82, 0.4));
	} else {
		const D = ruban([[326, 362], [362, 420], [360, 470], [316, 490]], 46, 38);
		C.push({ plein: [D], art: col([D], BEIGE) + plat('M 334 472 L 280 484 L 284 526 L 336 516 Z', BEIGE.fond, 6) });
		C.push(agrafe(264, 420, 80, 0.46), agrafe(266, 466, 98, 0.46), agrafe(270, 548, 82, 0.46));
	}
	C.push({ plein: COLS, art: col(COLS, BEIGE) });
	const TETE = 'M 172 200 C 172 150, 210 130, 256 130 C 304 130, 342 150, 342 200 C 342 250, 344 290, 326 326 C 322 350, 304 350, 302 332 C 296 324, 288 328, 286 344 C 284 376, 262 376, 260 344 C 254 326, 240 328, 236 344 C 232 360, 214 358, 210 336 C 186 312, 172 260, 172 200 Z';
	const lid = `<path d="M 188 246 C 192 206, 252 206, 256 250 Z" fill="${PAUPIERE}" stroke="${ENCRE}" stroke-width="5.5"/>`;
	C.push({ plein: [TETE], art: col([TETE], TACHE) + oeil(222, 250, 31, 238, 258, 11) + lid + oeil(302, 246, 25, 316, 252, 8) + `<path d="M 232 306 C 252 316, 284 314, 306 296" fill="none" stroke="#fff" stroke-width="7"/>` });
	C.push(chapeau('translate(46 16) rotate(9 256 170) scale(.82 .96)', TEINTE.acier.base, ENCRE));
	return autocollant(W, H, C);
}

const TETE = [96, 40, 330, 330];

// Cette methode permet de lister les sept images de l'exploration.
export function images() {
	const smudge = (nom, svg, quand) => ({ groupe: 'personnages', nom, W, H, svg, studs: [6.4, 8], famille: 'smudge', meta: { role: 'quete', lieu: 'Downtown', quand, tete: TETE } });
	const objet = (nom, def, studs, bonus) => couleur('objets', { nom, def, W: 512, H: 512, studs, contour: 11, usage: 'objet', meta: { bonus } });
	return [
		smudge('smudge', smudgeA(false), 'la tache louche de la ruelle, manteau fermé par ses trombones'),
		smudge('smudge_ouvert', smudgeA(true), 'il montre sa marchandise : même cadrage, mêmes pieds, même tête'),
		{ groupe: 'butin', nom: 'trombone', W: 128, H: 128, svg: trombone(), studs: [2, 2], meta: { usage: 'monnaie de Smudge : à ramasser, et dans l\'interface' } },
		...objet('calque', CALQUE, [3, 3], 'papier calque : un gribouillis se recopie'),
		...objet('panneau', PANNEAU, [4, 4], 'panneau « peinture fraîche » : posé sur la page'),
		...objet('pochoir', POCHOIR, [3, 3], 'pochoir : le crayon redessine le dernier dessin'),
		{ groupe: 'objets', nom: 'moustache', W: 512, H: 512, svg: moustache(MOUSTACHE_A), studs: [3, 3], famille: 'moustache', meta: { usage: 'objet', bonus: 'fausse moustache : collée sur un monstre', pied: false } },
	];
}

// Cette methode permet de rendre les versions B, pour la planche de comparaison seulement.
export function variantes() {
	return [
		{ nom: 'smudge_B', W, H, svg: smudgeB(false) }, { nom: 'smudge_ouvert_B', W, H, svg: smudgeB(true) },
		{ nom: 'moustache_B', W: 512, H: 512, svg: moustache(MOUSTACHE_B) },
	];
}
