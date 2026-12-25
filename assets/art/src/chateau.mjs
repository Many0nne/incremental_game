// Le chateau du ciel (docs/design/ciel.md, partie 2) : le mur de chaque marche, le visage de la facade, le bonnet de nuit et les toits des tours.
// Les volumes sont dans shared/Castle ; ces images les habillent, a leurs mesures. Le chateau dort : la porte est sa bouche ouverte.
// - Les six murs de marche se repetent en largeur (28 studs sur 12, trois fois par marche). Ton sur ton, encre comprise : ils restent derriere les
//   gribouillis qui y grimpent et ce qui y est ecrit. Deux salles par image, l'une au-dessus de l'autre (`reperes`).
// - Le visage tient dans une image : un oeil ferme (blanc, a teinter de la couleur de la facade), un oeil ouvert, une joue, deux rangs de dents.
import { rond, blob, eclat, ruban, smooth, rng, dessin, nuances, melange, f, TEINTE, ENCRE } from './style.mjs';
import { rect, poly, tourne, bouge, miroir } from './monde_kit.mjs';

// Castle.TINTS, au chiffre pres : le ciel du jeu decale les images comme les pieces (mesure sur les captures), la salle reste donc d'accord avec son
// escalier et ses murs. La mine du crayon annonce la couleur a venir
const ENCRES = {
	hangar: nuances('hangar', '#ff8a1f', '#ee7410'),
	tresor: nuances('tresor', '#ffac00', '#e09600'),
	nuages: nuances('nuages', '#ff5eae', '#f04a9a'),
	chambre: nuances('chambre', '#8f5bff', '#7c48f0'),
	observatoire: nuances('observatoire', '#3080ff', '#1a7fee'),
	terrasse: nuances('terrasse', '#ff4d5e', '#f02a4f'),
};

// --- outils ----------------------------------------------------------------------------------------------------------------------------
const LARGE = 560, HAUT = 244.4;

// Cette methode permet de connaitre l'etendue en largeur d'un trace en commandes absolues.
function etendue(d) {
	const x = d.match(/-?\d+(\.\d+)?/g).filter((_, i) => i % 2 === 0).map(Number);
	return [Math.min(...x), Math.max(...x)];
}

// Cette methode permet de rendre un mur qui se raccorde : ce qui approche d'un bord est aussi dessine de l'autre cote.
// `lignes[].sur` : rang de la derniere piece dessous laquelle la ligne ne passe pas (voir `sous`, style.mjs).
function periodique(def, large = LARGE, bord = 16) {
	const pieces = [], rang = {}, copies = (d) => {
		const [a, b] = etendue(d);
		return [0, large, -large].filter((dx) => b + dx > -bord && a + dx < large + bord);
	};
	def.pieces.forEach((p, i) => {
		if (p.fond) { rang[i] = pieces.push(p) - 1; return; }
		for (const dx of copies(p.d)) {
			const n = pieces.push(dx ? { ...p, d: bouge(p.d, dx, 0), motif: p.motif && `<g transform="translate(${dx},0)">${p.motif}</g>` } : p) - 1;
			rang[i] = n;
		}
	});
	const lignes = (def.lignes || []).flatMap((l) => {
		const d = bouge(l.d, 0, 0);
		return copies(d).map((dx) => ({ ...l, d: dx ? bouge(d, dx, 0) : d, sous: l.sous === undefined ? undefined : rang[l.sous] }));
	});
	const points = (liste) => (liste || []).map((e) => (Array.isArray(e) ? { x: e[0], y: e[1], r: e[2] } : e));
	return { ...def, w: large, pieces, lignes, yeux: points(def.yeux), pupilles: points(def.pupilles) };
}
const fond = (c, motif) => ({ d: rect(-80, -40, LARGE + 160, HAUT + 80), c, plat: true, motif, fond: true });
const barre = (y, h, c, motif) => ({ d: rect(-80, y, LARGE + 160, h), c, motif, fond: true, fin: true });
const bandes = (couleur, pas, l, o = 1) => Array.from({ length: Math.ceil(LARGE / pas) + 2 }, (_, i) => `<rect x="${(i - 1) * pas}" y="-10" width="${l}" height="270" fill="${couleur}" opacity="${o}"/>`).join('');
const point = (...xy) => xy.map(([x, y]) => `M ${x} ${y} L ${x + 1} ${y}`).join(' ');
const etoile = (x, y, R, rot = -Math.PI / 2, n = 5, r = 0.48) => eclat(x, y, R, R * r, n, 3, rot, 0.06);
// Cette methode permet de tracer un nuage : des bosses rondes posees de point en point, dans le sens des aiguilles.
export function bosses(pts, gonfle = 0.5) {
	let d = `M ${f(pts[0][0])} ${f(pts[0][1])}`;
	pts.forEach((p, i) => {
		const q = pts[(i + 1) % pts.length], dx = q[0] - p[0], dy = q[1] - p[1], g = (q[2] ?? gonfle) * 1.33;
		d += ` C ${f(p[0] + dy * g - dx * 0.06)} ${f(p[1] - dx * g - dy * 0.06)}, ${f(q[0] + dy * g + dx * 0.06)} ${f(q[1] - dx * g + dy * 0.06)}, ${f(q[0])} ${f(q[1])}`;
	});
	return d + ' Z';
}

// --- 1. le hangar : portes roulantes, et un avion en papier qui s'est plante dedans --------------------------------------------------------------
const avion = (x, y, k, rot, c) => [
	['M 70 -32 L -66 -18 L -20 4 Z', c], ['M 70 -32 L -20 4 L -28 38 L 0 14 Z', 'hangarFonce'], ['M 70 -32 L 0 14 L 34 34 Z', c],
].map(([d, t]) => ({ d: bouge(tourne(d, rot), x, y, k), c: t }));
const HANGAR = {
	h: HAUT, pen: 'hangar', encre: ENCRES.hangar,
	pieces: [
		fond('hangar', bandes(TEINTE.hangarFonce.base, 35, 17, 0.38)),
		barre(-20, 44, 'hangarFonce'),
		...[52, 228, 332, 508].map((x) => ({ d: rond(x, 24, 13), c: 'hangarClair', fin: true })),
		{ d: rect(-10, 24, 20, 230), c: 'hangarFonce', fin: true }, { d: rect(270, 24, 20, 230), c: 'hangarFonce', fin: true },
		{ d: rond(140, 116, 72), c: 'hangarClair' },
		...avion(140, 116, 0.92, 0, 'hangarPale'),
		// la tole crevee, le nez dedans
		{ d: eclat(454, 142, 52, 28, 9, 5, 0.2), c: 'hangarFonce', fin: true },
		...avion(402, 116, 0.92, 52, 'hangarPale'),
		{ d: tourne(rect(-26, -8, 52, 16, 7), 40, 0, 0, 374, 92), c: 'hangarClair', fin: true },
		barre(208, 60, 'hangarClair', Array.from({ length: 12 }, (_, i) => `<path d="M ${i * 70 - 140} 260 L ${i * 70 - 90} 200 L ${i * 70 - 55} 200 L ${i * 70 - 105} 260 Z" fill="${TEINTE.hangarFonce.base}"/>`).join('')),
	],
	lignes: [
		{ d: 'M 28 178 C 52 176, 66 166, 72 152 M 50 60 C 60 50, 74 44, 88 42', fin: true },
		{ d: 'M 330 60 C 336 52, 346 48, 356 48 M 318 84 C 318 76, 320 70, 324 66', fin: true },
		{ d: 'M 368 88 L 380 98 M 380 87 L 368 99', fin: true },
		{ d: 'M 508 118 L 526 108 M 512 152 L 530 158 M 484 188 L 494 200', fin: true },
		...Array.from({ length: 16 }, (_, i) => ({ d: `M ${i * 35 + 6} 252 L ${i * 35 + 42} 209`, fin: true })),
	],
};

// --- 2. le tresor : un tas de pieces d'un bord a l'autre, une couronne, et un coffre qui surveille ----------------------------------------------
function pieces_() {
	const g = rng(41), out = [];
	const haut = (x) => 92 + 34 * Math.cos((x - 150) / LARGE * 2 * Math.PI) + 12 * Math.cos((x - 90) / LARGE * 4 * Math.PI);
	for (let j = 0; j < 5; j++) {
		const n = 9;
		for (let i = 0; i < n; i++) {
			const x = ((i + (j % 2) / 2) / n) * LARGE + (g() - 0.5) * 18, y = 246 - haut(x) * (1 - j / 4.6) + (g() - 0.5) * 8 + 8;
			out.push({ x, y, c: g() > 0.62 ? 'tresorPale' : g() > 0.4 ? 'tresorClair' : 'tresorFonce' });
		}
	}
	return out;
}
const OR = pieces_();
// une piece de monnaie : sa tranche et son dessus d'un seul tenant, puis le bord du dessus en ligne (deux fois moins de formes a croiser)
const monnaie = ({ x, y, c }) => {
	const [a, b, r, h] = [f(x - 33), f(x + 33), f(y), f(y + 9)];
	return { d: `M ${a} ${r} C ${a} ${f(y - 20)}, ${b} ${f(y - 20)}, ${b} ${r} L ${b} ${h} C ${b} ${f(y + 29)}, ${a} ${f(y + 29)}, ${a} ${h} Z`, c, fin: true, creux: `M ${a} ${r} C ${a} ${f(y + 20)}, ${b} ${f(y + 20)}, ${b} ${r}` };
};
const orDe = (a, b) => OR.slice(a, b).filter(({ x, y }) => !(Math.abs(x - 152) < 40 && y < 176)).map(monnaie);
const TRESOR = {
	h: HAUT, pen: 'tresor', encre: ENCRES.tresor,
	pieces: [
		fond('tresor', bandes(TEINTE.tresorClair.base, 112, 56, 0.35)),
		barre(-20, 34, 'tresorFonce'),
		{ d: poly(...Array.from({ length: 41 }, (_, i) => [i * 16 - 40, 250 - 88 - 34 * Math.cos((i * 16 - 190) / LARGE * 2 * Math.PI)]), [620, 270], [-60, 270]), c: 'tresorFonce', fond: true, plat: true },
		...orDe(0, 9),
		// le coffre : il a des dents, et il ne dort que d'un oeil
		{ d: 'M 86 86 C 86 34, 214 30, 216 82 L 212 104 L 90 108 Z', c: 'tresorClair' },
		{ d: 'M 90 104 L 212 100 L 208 142 L 94 146 Z', c: 'encre', plat: true },
		{ d: 'M 90 104 L 104 124 L 118 103 L 132 124 L 146 102 L 160 123 L 174 101 L 188 122 L 212 100 L 214 90 L 88 94 Z', c: 'tresorPale', fin: true },
		{ d: 'M 82 140 L 218 136 L 212 206 L 90 208 Z', c: 'tresorClair' },
		{ d: rect(134, 130, 36, 34, 6), c: 'tresorPale', fin: true },
		...orDe(9, 18),
		// la couronne, de travers
		...[['M -44 26 L -52 -26 L -26 -2 L 0 -40 L 26 -2 L 52 -26 L 44 26 Z', 'tresorPale'], [rect(-46, 18, 92, 18, 5), 'tresorClair'], [rond(-52, -28, 8), 'tresorClair'], [rond(0, -42, 9), 'tresorClair'], [rond(52, -28, 8), 'tresorClair']].map(([d, c]) => ({ d: tourne(d, 13, 0, 0, 404, 134), c, fin: true })),
		...orDe(18, 45),
	],
	lignes: [
		{ d: 'M 152 143 L 152 152' },
		{ d: 'M 300 48 L 300 76 M 286 62 L 314 62 M 508 40 L 508 64 M 496 52 L 520 52 M 36 44 L 36 62 M 27 53 L 45 53', fin: true },
	],
	yeux: [], pupilles: [],
};
// le bord de chaque dessus passe sous les pieces posees apres elle
TRESOR.pieces.forEach((p, i) => { if (p.creux) TRESOR.lignes.push({ d: p.creux, fin: true, sous: i }); });
TRESOR.yeux = [{ x: 128, y: 74, r: 12 }, { x: 170, y: 71, r: 12 }];
TRESOR.pupilles = [{ x: 133, y: 77, r: 5 }, { x: 175, y: 74, r: 5 }];

// --- 3. la salle des nuages, ou l'on achete pots et pinceaux : un auvent, et des nuages pour etageres -------------------------------------------------------
const nuageDe = (cx, y, l, c, k = 1) => ({ d: bosses([[cx - l * 0.5, y + 8], [cx - l * 0.38, y - 12, 0.6], [cx - l * 0.13, y - 14, 0.3], [cx + l * 0.14, y - 14, 0.24], [cx + l * 0.38, y - 11, 0.3], [cx + l * 0.5, y + 8, 0.6], [cx + l * 0.36, y + 26 * k, 0.5], [cx + l * 0.12, y + 32 * k, 0.4], [cx - l * 0.14, y + 32 * k, 0.4], [cx - l * 0.36, y + 26 * k, 0.4]]), c });
const auventRond = () => {
	const pas = 70;
	let d = 'M -140 -20 L 700 -20 L 700 26';
	for (let x = 700; x > -140; x -= pas) d += ` C ${x - 4} 52, ${x - pas + 4} 52, ${x - pas} 26`;
	return d + ' Z';
};
// Cette methode permet de tracer un pot de peinture ouvert : le fut, le bord, la peinture dedans et sa coulure (l'anse est une ligne).
const pot = (x, y, l, h, c, coule) => [
	{ d: `M ${x - l / 2} ${y - h} L ${x + l / 2} ${y - h} L ${x + l / 2 - 3} ${y} C ${x + l / 4} ${y + 7}, ${x - l / 4} ${y + 7}, ${x - l / 2 + 3} ${y} Z`, c: 'nuagesPale' },
	{ d: `M ${x + coule - 8} ${y - h} L ${x + coule + 10} ${y - h} L ${x + coule + 10} ${y - h * 0.52} C ${x + coule + 10} ${y - h * 0.36}, ${x + coule - 8} ${y - h * 0.36}, ${x + coule - 8} ${y - h * 0.52} Z`, c, fin: true },
	{ d: rond(x, y - h, l / 2 + 4, 10), c: 'nuagesPale', fin: true }, { d: rond(x, y - h, l / 2 - 5, 5.5), c, fin: true },
];
const anse = (x, y, l, h) => ({ d: `M ${x - l / 2 + 1} ${y - h + 14} C ${x - l / 2 + 4} ${y - h + 44}, ${x + l / 2 - 4} ${y - h + 44}, ${x + l / 2 - 1} ${y - h + 14}`, fin: true });
const NUAGES = {
	h: HAUT, pen: 'nuages', encre: ENCRES.nuages,
	pieces: [
		fond('nuages'),
		// trois pots sur le nuage du bas ; une bombe et un gros pinceau sur l'autre
		...pot(92, 172, 58, 62, 'nuagesFonce', -12), ...pot(155, 172, 48, 46, 'nuagesClair', 4), ...pot(218, 174, 58, 84, 'nuagesFonce', 12),
		nuageDe(156, 184, 226, 'nuagesPale'),
		{ d: rect(366, 86, 40, 72, 8), c: 'nuagesPale' }, { d: rect(368, 106, 36, 26, 2), c: 'nuagesFonce', fin: true }, { d: 'M 366 88 C 368 76, 404 76, 406 88 Z', c: 'nuagesClair', fin: true }, { d: rect(379, 62, 14, 17, 3), c: 'nuagesFonce', fin: true },
		...[['M -7 0 L 7 0 L 9 62 L -9 62 Z', 'nuagesFonce'], [rect(-14, -16, 28, 20, 3), 'nuagesClair'], ['M -16 -14 C -20 -34, -8 -38, 2 -54 C 8 -40, 20 -34, 16 -14 Z', 'nuagesPale']].map(([d, k]) => ({ d: tourne(d, 12, 0, 0, 452, 104), c: k, fin: true })),
		nuageDe(420, 166, 196, 'nuagesPale'),
		// celui-la ne porte rien : il fait la sieste
		nuageDe(300, 236, 150, 'nuagesClair', 0.9), nuageDe(20, 238, 150, 'nuagesClair', 0.9), nuageDe(532, 230, 100, 'nuagesClair', 0.8),
		{ d: auventRond(), c: 'nuagesPale', fond: true, motif: Array.from({ length: 7 }, (_, i) => `<rect x="${i * 140 - 140}" y="-30" width="70" height="110" fill="${TEINTE.nuagesFonce.base}"/>`).join('') },
	],
	lignes: [
		anse(92, 172, 58, 62), anse(218, 174, 58, 84),
		{ d: 'M 392 190 C 396 198, 406 198, 410 190 M 424 190 C 428 198, 438 198, 442 190 M 413 204 C 414 210, 421 210, 422 204', fin: true },
		...Array.from({ length: 8 }, (_, i) => ({ d: `M ${i * 70} -4 L ${i * 70} 26`, fin: true })),
		{ d: 'M 36 84 L 36 100 M 28 92 L 44 92 M 296 82 L 296 98 M 288 90 L 304 90 M 516 78 L 516 94 M 508 86 L 524 86', fin: true },
	],
};

// --- 4. la chambre : un matelas pique, la lune en bonnet, et trois moutons dont un ne sautera pas ------------------------------------------------------------
const laine = (x, y, k) => bouge(bosses([[-40, 6], [-32, -18], [-8, -30], [18, -28], [38, -12], [40, 10], [22, 26], [-4, 30], [-28, 24]], 0.36), x, y, k);
const mouton = (x, y, k, rot, dort) => {
	const t = (d) => bouge(tourne(d, rot), x, y, k);
	return {
		pieces: [
			...(dort ? [] : [[-22, 20, 26], [-6, 24, 10], [12, 24, -14], [26, 18, -30]].map(([a, b, r]) => ({ d: t(tourne(rect(-5, 0, 10, 28, 4), r, 0, 0, a, b)), c: 'chambreFonce', fin: true }))),
			{ d: t(laine(0, 0, 1)), c: 'chambrePale' },
			{ d: t('M 28 -22 C 46 -36, 72 -22, 68 2 C 66 20, 42 22, 32 8 Z'), c: 'chambreClair', fin: true },
			{ d: t('M 32 -20 C 22 -30, 14 -24, 16 -12 C 22 -8, 30 -10, 34 -14 Z'), c: 'chambreClair', fin: true },
		],
		oeil: t(dort ? 'M 48 -10 C 50 -4, 58 -4, 60 -10' : 'M 54 -12 L 55 -8'),
	};
};
const SAUTE = mouton(246, 108, 1, -16), ATTEND = mouton(470, 176, 1, 0), DORT = mouton(76, 204, 1.05, 4, true);
const losanges = Array.from({ length: 9 }, (_, i) => `M ${i * 112 - 336} 250 L ${i * 112 - 76} -10 M ${i * 112 - 336} -10 L ${i * 112 - 76} 250`).join(' ');
const CHAMBRE = {
	h: HAUT, pen: 'chambre', encre: ENCRES.chambre,
	pieces: [
		fond('chambre', `<path d="${losanges}" stroke="${TEINTE.chambreFonce.base}" stroke-width="7" fill="none"/>`),
		barre(-20, 34, 'chambreFonce'),
		{ d: 'M 118 34 C 72 40, 50 84, 66 122 C 80 154, 124 164, 152 142 C 122 140, 102 118, 104 88 C 106 66, 112 48, 118 34 Z', c: 'chambrePale' },
		{ d: 'M 88 54 C 100 26, 140 18, 170 42 C 152 40, 138 46, 132 60 Z', c: 'chambreClair', fin: true }, { d: rond(174, 46, 10), c: 'chambrePale', fin: true },
		{ d: etoile(388, 58, 20), c: 'chambrePale', fin: true }, { d: etoile(504, 92, 15, -1.2), c: 'chambreClair', fin: true }, { d: etoile(26, 66, 14, -1.9), c: 'chambreClair', fin: true },
		// la barriere
		{ d: rect(250, 174, 128, 14, 4), c: 'chambreClair', fin: true }, { d: rect(250, 202, 128, 14, 4), c: 'chambreClair', fin: true },
		{ d: rect(262, 156, 18, 100, 5), c: 'chambreClair', fin: true }, { d: rect(346, 156, 18, 100, 5), c: 'chambreClair', fin: true },
		...SAUTE.pieces, ...ATTEND.pieces, ...DORT.pieces,
		{ d: ruban([[-60, 252], [40, 238], [140, 250], [240, 240], [340, 250], [440, 238], [520, 246], [600, 238], [660, 250]], 24, 24), c: 'chambreFonce', fond: true, fin: true },
	],
	lignes: [
		{ d: 'M 72 104 C 76 112, 86 112, 90 104 M 74 130 C 80 134, 86 134, 90 130', fin: true },
		{ d: SAUTE.oeil }, { d: ATTEND.oeil }, { d: DORT.oeil, fin: true },
		{ d: 'M 196 150 C 188 156, 184 164, 182 172 M 212 160 C 206 166, 204 172, 204 180', fin: true },
	],
};

// --- 5. l'observatoire : une planete vexee, un canard dans les etoiles, une longue-vue --------------------------------------------------------------------------
// La constellation se lit a sa silhouette, a peine plus claire que le ciel ; ses six etoiles ne font que l'appuyer
const SILHOUETTE = 'M 330 92 C 318 98, 300 100, 290 94 C 296 84, 312 80, 326 78 C 328 50, 356 38, 378 48 C 400 58, 402 84, 390 102 C 404 114, 436 116, 462 108 C 480 102, 494 90, 506 74 C 520 112, 510 154, 470 172 C 430 188, 376 186, 350 166 C 330 150, 330 124, 344 108 C 338 104, 332 98, 330 92 Z';
const CANARD = [[292, 94], [362, 60], [392, 106], [504, 80], [462, 172], [352, 160]];
TEINTE.observatoireCanard = { ...TEINTE.observatoire, base: melange('#3080ff', '#ffffff', 0.2) };
const OBSERVATOIRE = {
	h: HAUT, pen: 'observatoire', encre: ENCRES.observatoire,
	pieces: [
		fond('observatoire'),
		barre(-20, 34, 'observatoireFonce'),
		{ d: rond(120, 98, 50), c: 'observatoirePale', motif: `<path d="M 60 86 C 90 98, 150 98, 180 82 L 180 102 C 150 116, 90 116, 60 104 Z" fill="${TEINTE.observatoireClair.base}"/>` },
		{ d: `${tourne(rond(0, 0, 88, 20), -14, 0, 0, 120, 104)}`, c: 'observatoireClair', fin: true, anneau: true },
		{ d: SILHOUETTE, c: 'observatoireCanard', plat: true, fin: true, encre: TEINTE.observatoireClair.base },
		...CANARD.map(([x, y], i) => ({ d: etoile(x, y, i === 1 ? 17 : 13, -Math.PI / 2 + i), c: 'observatoirePale', fin: true })),
		{ d: etoile(238, 46, 12), c: 'observatoireClair', fin: true }, { d: etoile(24, 58, 11, -1), c: 'observatoireClair', fin: true },
		// la longue-vue, sur le sol de la lune
		{ d: poly([206, 176], [216, 176], [186, 250], [174, 250]), c: 'observatoireFonce', fin: true }, { d: poly([206, 176], [216, 176], [250, 250], [238, 250]), c: 'observatoireFonce', fin: true },
		...[[rect(-60, -12, 56, 24, 4), 'observatoireClair'], [rect(-8, -17, 60, 34, 4), 'observatoirePale'], [rect(48, -22, 14, 44, 4), 'observatoireClair']].map(([d, c]) => ({ d: tourne(d, -28, 0, 0, 212, 172), c, fin: true })),
		{ d: 'M -90 270 L -90 218 C 20 196, 90 224, 170 222 C 260 220, 300 196, 390 206 C 470 214, 520 222, 560 218 L 650 218 L 650 270 Z', c: 'observatoireFonce', fond: true },
		{ d: rond(60, 234, 26, 8), c: 'observatoire', fin: true }, { d: rond(330, 226, 34, 9), c: 'observatoire', fin: true }, { d: rond(470, 236, 22, 7), c: 'observatoire', fin: true },
	],
	lignes: [
		{ d: CANARD.map((p, i) => [p, CANARD[(i + 1) % 6]]).map(([p, q]) => { const n = Math.hypot(q[0] - p[0], q[1] - p[1]), u = [(q[0] - p[0]) / n * 15, (q[1] - p[1]) / n * 15]; return `M ${f(p[0] + u[0])} ${f(p[1] + u[1])} L ${f(q[0] - u[0])} ${f(q[1] - u[1])}`; }).join(' '), fin: true, encre: TEINTE.observatoirePale.base },
		{ d: 'M 350 72 L 351 72 M 420 140 C 440 150, 466 146, 478 130', encre: TEINTE.observatoirePale.base },
		{ d: 'M 92 72 L 112 80 M 148 70 L 130 80' }, { d: point([106, 90], [136, 88]) },
	],
};
// l'anneau passe devant le bas de la planete seulement
OBSERVATOIRE.pieces[3] = { d: tourne('M -92 -6 C -80 16, -40 26, 0 26 C 40 26, 80 16, 92 -6 C 78 -12, 66 -10, 56 -6 C 40 6, 20 9, 0 9 C -20 9, -40 6, -56 -6 C -66 -10, -78 -12, -92 -6 Z', -14, 0, 0, 120, 102), c: 'observatoireClair', fin: true };

// --- 6. la terrasse : le toit, ses tuiles, un cerf-volant coince et quelqu'un a la lucarne ------------------------------------------------------------------
const TUILES = Array.from({ length: 6 }, (_, j) => 5 - j).flatMap((j) => Array.from({ length: 8 }, (_, i) => {
	const x = i * 70 + (j % 2 ? 35 : 0), y = 24 + j * 40, g = (i * 7 + j * 5) % 11;
	return { d: `M ${x - 35} ${y - 18} L ${x + 35} ${y - 18} L ${x + 35} ${y + 14} C ${x + 33} ${y + 46}, ${x - 33} ${y + 46}, ${x - 35} ${y + 14} Z`, c: g === 2 ? 'terrasseClair' : g === 6 ? 'terrasseFonce' : 'terrasse', fin: true };
}));
const TERRASSE = {
	h: HAUT, pen: 'terrasse', encre: ENCRES.terrasse,
	pieces: [
		fond('terrasse'), ...TUILES,
		barre(-20, 44, 'terrasseFonce'),
		...[70, 210, 350, 490].map((x) => ({ d: rect(x - 9, 8, 18, 28, 4), c: 'terrasseClair', fin: true })),
		// la lucarne
		{ d: 'M 350 176 L 350 116 C 350 66, 450 66, 450 116 L 450 176 Z', c: 'terrassePale' }, { d: 'M 366 164 L 366 120 C 366 82, 434 82, 434 120 L 434 164 Z', c: 'encre', plat: true, fin: true },
		{ d: rect(340, 164, 120, 18, 5), c: 'terrasseClair', fin: true },
		// le cerf-volant
		...[['M 0 -58 L 42 -4 L 0 60 L -42 -4 Z', 'terrassePale'], ['M 0 -58 L 42 -4 L 0 -4 Z', 'terrasseClair'], ['M 0 60 L -42 -4 L 0 -4 Z', 'terrasseClair']].map(([d, c]) => ({ d: tourne(d, 24, 0, 0, 142, 104), c, fin: true })),
		...[[104, 192, 20], [76, 214, -30], [40, 208, 24]].map(([x, y, r]) => ({ d: tourne('M 0 0 L 16 -10 L 16 10 Z M 0 0 L -16 -10 L -16 10 Z', r, 0, 0, x, y), c: 'terrassePale', fin: true })),
	],
	lignes: [{ d: 'M 118 158 C 112 176, 116 184, 104 192 C 92 200, 92 214, 76 214 C 60 214, 56 200, 40 208' }],
	yeux: [{ x: 388, y: 132, r: 13 }, { x: 416, y: 130, r: 12 }], pupilles: [{ x: 385, y: 137, r: 5.5 }, { x: 412, y: 135, r: 5 }],
};

export const SALLES = [['hangar', HANGAR], ['tresor', TRESOR], ['nuages', NUAGES], ['chambre', CHAMBRE], ['observatoire', OBSERVATOIRE], ['terrasse', TERRASSE]];

// Cette methode permet d'assembler plusieurs dessins dans une seule image : cellules [{ svg, x, y, w, h }], chacune avec ses propres filtres.
export function planche(W, H, cellules) {
	return `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">\n` +
		cellules.map((c) => `<image x="${c.x}" y="${c.y}" width="${c.w}" height="${c.h}" href="data:image/svg+xml;base64,${Buffer.from(c.svg).toString('base64')}"/>`).join('\n') + '\n</svg>\n';
}

// Cette methode permet de rendre le mur d'une salle, au trait ou en couleur : 1024 x 448, dont 439 de haut se voient (4 px de debord en haut, 5 en bas).
export const mur = (def, version) => dessin({ ...periodique(def), h: HAUT }, version, 1024, 448, { marge: 0, trait: 8, contour: 9, tremble: 9, frequence: 0.006, periodique: true });

// --- le visage : un oeil et une joue pour les deux cotes (l'autre se retourne), et les dents sous le linteau (54 studs sur 4) ---------------------------------------
// L'oeil tient entier entre la tour et la porte, avec du mur autour : 10,6 studs de large, cils compris.
const GLOBE = 'M 18 120 C 14 48, 66 14, 128 14 C 192 14, 242 50, 238 122 C 236 184, 190 214, 128 214 C 66 214, 20 184, 18 120 Z';
// la paupiere fermee : elle pend, son bord est un croissant d'encre, ses cils tombent
const OEIL_FERME = {
	w: 264, h: 262,
	pieces: [
		{ d: GLOBE, c: 'blanc' },
		...[[38, 176, 44], [80, 202, 22], [130, 212, 0], [180, 201, -24], [220, 172, -46]].map(([x, y, r]) => ({ d: tourne('M -7 -5 C -6 8, -2 20, 6 32 C 9 20, 9 8, 7 -5 Z', r, 0, 0, x, y), c: 'encre', plat: true, fin: true })),
		{ d: 'M 10 118 C 44 176, 90 184, 130 184 C 172 184, 214 172, 248 122 C 230 194, 182 217, 130 217 C 76 217, 30 194, 10 118 Z', c: 'encre', plat: true, fin: true },
	],
	lignes: [{ d: 'M 50 74 C 84 48, 168 46, 206 78 M 40 98 C 60 82, 74 76, 92 72', fin: true }],
};
// l'oeil grand ouvert regarde la cour, en bas
const OEIL_OUVERT = {
	w: 264, h: 262,
	pieces: [
		{ d: GLOBE, c: 'hangarClair' },
		{ d: rond(128, 122, 90, 82), c: 'blanc', plat: true, motif: `<ellipse cx="138" cy="138" rx="46" ry="50" fill="${ENCRE}"/><circle cx="123" cy="118" r="17" fill="#fff"/><circle cx="154" cy="158" r="8" fill="#fff"/>` },
		{ d: 'M 19 104 C 26 46, 70 15, 128 14 C 188 14, 232 48, 238 104 C 190 62, 70 62, 19 104 Z', c: 'hangar' },
	],
};
const JOUE = { w: 160, h: 150, pieces: [], lignes: [{ d: 'M 34 8 C 56 20, 104 20, 126 8', fin: true }, { d: 'M 20 122 L 56 122 M 34 136 L 66 136 M 106 130 L 140 130', fin: true }], joues: [[80, 66, 52]] };
// des dents etroites et courbes, plantees dans une gencive : larges et sans gencive, elles se lisaient comme une guirlande de fanions
const pointe = (x, l, h, c = 'os', s = 1) => { const X = (v) => f(x + v * l * s); return { d: `M ${X(-0.5)} -20 L ${X(0.5)} -20 L ${X(0.48)} 6 C ${X(0.46)} ${f(h * 0.55)}, ${X(0.3)} ${f(h * 0.85)}, ${X(0.02)} ${h} C ${X(0)} ${f(h * 0.75)}, ${X(-0.4)} ${f(h * 0.6)}, ${X(-0.48)} 6 Z`, c, fin: true }; };
const GENCIVE = (() => {
	let d = 'M -20 -20 L 532 -20 L 532 5';
	for (let i = 0; i < 12; i++) { const a = 532 - i * 46; d += ` C ${a - 8} ${i % 3 ? 11 : 13}, ${a - 38} ${i % 2 ? 11 : 13}, ${a - 46} 5`; }
	return { d: d + ' Z', c: 'rose', fin: true };
})();
const DENTS_ENDORMI = {
	w: 512, h: 38,
	pieces: [
		// un filet de bave, et la goutte au bout
		{ d: 'M 56 -20 L 72 -20 C 71 10, 68 16, 71 25 C 75 38, 53 40, 55 26 C 58 16, 56 10, 56 -20 Z', c: 'bleuClair', fin: true },
		pointe(110, 24, 27), pointe(300, 19, 21, 'jaune', -1), pointe(402, 24, 28, 'os', -1), GENCIVE,
	],
	lignes: [],
};
const DENTS_EVEILLE = {
	w: 512, h: 38,
	pieces: [[58, 18, 18], [90, 20, 21], [124, 26, 31], [164, 20, 21], [198, 19, 23], [236, 21, 20], [276, 21, 22, 'jaune', -1], [314, 19, 20, 'os', -1], [348, 20, 22, 'os', -1], [388, 26, 31, 'os', -1], [422, 20, 20, 'os', -1], [454, 18, 18, 'os', -1]].map((a) => pointe(...a)).concat(GENCIVE),
	lignes: [],
};
const VISAGE = { oeil_ferme: [0, 0, 400, 397], oeil_ouvert: [400, 0, 400, 397], joue: [800, 0, 224, 210], dents_endormi: [0, 404, 1024, 76], dents_eveille: [0, 488, 1024, 76] };
// Cette methode permet de reunir les morceaux des deux visages, endormi et eveille, dans une seule image.
function visage() {
	const de = (nom, def, o) => { const [x, y, w, h] = VISAGE[nom]; return { x, y, w, h, svg: dessin(def, 'rempli', w, h, { marge: 0, tremble: 6, ...o }) }; }, gros = { trait: 9, contour: 11 }, fin = { trait: 6, contour: 8, tremble: 4 };
	return planche(1024, 568, [de('oeil_ferme', OEIL_FERME, gros), de('oeil_ouvert', OEIL_OUVERT, gros), de('joue', JOUE, gros), de('dents_endormi', DENTS_ENDORMI, fin), de('dents_eveille', DENTS_EVEILLE, fin)]);
}

// --- le bonnet de nuit, sur la tour du fond ----------------------------------------------------------------------------------------------------------------
const rayure = (d) => `<path d="${d}" fill="${TEINTE.jaune.light}"/>`;
const BONNET = {
	w: 460, h: 346, ancreBas: true, pen: 'violet',
	pieces: [
		{
			d: 'M 46 274 C 48 176, 104 60, 206 20 C 300 -12, 384 44, 414 128 C 424 160, 428 190, 424 216 L 398 216 C 392 170, 366 124, 316 108 C 330 160, 334 222, 322 272 Z', c: 'violet',
			motif: rayure('M 20 212 C 110 178, 240 178, 340 210 L 340 176 C 240 144, 116 144, 20 178 Z') + rayure('M 50 128 C 130 98, 236 96, 334 132 L 316 104 C 240 62, 140 62, 60 92 Z') + rayure('M 250 -10 C 256 30, 280 70, 318 108 L 346 118 C 312 78, 292 36, 290 -10 Z') + rayure('M 356 0 C 356 52, 366 100, 384 146 L 404 176 L 440 160 L 400 40 Z'),
		},
		{ d: tourne(rect(-30, -26, 60, 52, 6), -11, 0, 0, 176, 166), c: 'rose', fin: true },
		{ d: bosses([[24, 300], [22, 262, 0.5], [74, 246, 0.24], [134, 238, 0.24], [194, 238, 0.24], [252, 246, 0.24], [330, 262, 0.2], [340, 300, 0.5], [282, 316, 0.22], [216, 312, 0.22], [152, 312, 0.22], [86, 318, 0.22]]), c: 'creme' },
		{ d: bosses([[370, 226], [390, 206], [420, 204], [442, 222], [446, 250], [430, 274], [400, 278], [376, 260]], 0.34), c: 'jaune' },
	],
	lignes: [
		{ d: 'M 316 108 C 306 98, 292 92, 276 90' }, { d: 'M 150 146 L 142 138 M 148 178 L 138 180 M 162 196 L 160 206 M 192 190 L 198 199 M 208 176 L 218 178 M 200 144 L 208 136 M 176 138 L 175 128', fin: true },
		{ d: 'M 392 236 C 396 226, 408 222, 418 226 M 404 260 C 414 262, 422 256, 426 248', fin: true },
		{ d: 'M 70 210 C 74 144, 108 82, 164 50', clair: true, fin: true },
	],
};

// --- le toit d'une tour : une image pour les quatre, a retourner une fois sur deux ----------------------------------------------------------------------------
function ecailles() {
	let s = '';
	for (let j = 0; j < 6; j++) for (let i = -1; i < 7; i++) {
		const x = i * 50 + (j % 2 ? 25 : 0) + 30, y = 88 + j * 42;
		s += `<path d="M ${x - 25} ${y} C ${x - 22} ${y + 26}, ${x + 22} ${y + 26}, ${x + 25} ${y}" fill="none" stroke="${TEINTE.bleu.dark}" stroke-width="6"/>`;
	}
	return s;
}
const TOIT = {
	w: 320, h: 372, ancreBas: true, pen: 'bleu',
	pieces: [
		// le fanion, un calecon : c'est ce qu'ils avaient sous la main
		{ d: tourne(rect(-8, -100, 16, 118, 4), 9, 0, 0, 178, 106), c: 'brun', fin: true },
		{ d: 'M 196 10 L 286 22 L 300 98 L 260 96 L 246 62 L 228 90 L 184 82 Z', c: 'rouge', fin: true, motif: `<path d="M 190 4 L 292 18 L 294 34 L 188 22 Z" fill="#fff"/>` + [[214, 44], [244, 50], [274, 58], [278, 82], [208, 70]].map(([x, y]) => `<circle cx="${x}" cy="${y}" r="6.5" fill="#fff"/>`).join('') },
		{ d: 'M 14 326 C 78 270, 128 198, 158 98 C 166 82, 186 82, 194 98 C 208 200, 250 272, 306 326 Z', c: 'bleu', motif: ecailles() },
		// la lucarne, et celui qui y dort
		{ d: 'M 122 262 L 122 220 C 122 178, 198 178, 198 220 L 198 262 Z', c: 'os' }, { d: 'M 134 256 L 134 222 C 134 192, 186 192, 186 222 L 186 256 Z', c: 'encre', plat: true, fin: true },
		{ d: rect(114, 252, 92, 16, 5), c: 'os', fin: true },
		{ d: `M 8 316 C 60 302, 260 302, 312 316 C 318 330, 314 340, 306 346 ${[0, 1, 2, 3, 4].map((i) => `C ${306 - i * 58.4 - 8} 368, ${306 - i * 58.4 - 50} 368, ${f(306 - (i + 1) * 58.4)} 346`).join(' ')} C 6 340, 2 330, 8 316 Z`, c: 'os' },
	],
	lignes: [{ d: 'M 150 226 C 153 232, 159 232, 162 226 M 168 226 C 170 232, 176 232, 179 226', clair: true, fin: true }, { d: 'M 60 298 C 100 256, 128 210, 144 160', clair: true, fin: true }],
};

const DRESSES = [
	{ nom: 'bonnet', def: BONNET, W: 768, H: 592, studs: [46, 35.5], quoi: 'le bonnet de nuit, sur la tour derriere la terrasse' },
	{ nom: 'toit', def: TOIT, W: 512, H: 592, studs: [18, 20.8], quoi: 'le toit des quatre tours d\'angle ; une sur deux est retournee' },
];

// Cette methode permet de lister les images du chateau : marches (deux salles par image), visage, bonnet et toit.
export function images() {
	const out = [];
	for (let i = 0; i < 6; i += 2) {
		const [[a, A], [b, B]] = [SALLES[i], SALLES[i + 1]];
		for (const version of ['trait', 'rempli']) {
			out.push({
				groupe: 'chateau', nom: `marches_${a}_${b}_${version}`, W: 1024, H: 896, studs: [28, 24.5], famille: `marches_${a}_${b}`, version,
				meta: { usage: version === 'trait' ? 'calque' : 'face', repete: 'largeur', reperes: { [a]: [0, 4, 1024, 439], [b]: [0, 452, 1024, 439] }, note: 'chaque salle : 28 x 12 studs, trois fois par marche' },
				svg: planche(1024, 896, [{ svg: mur(A, version), x: 0, y: 0, w: 1024, h: 448 }, { svg: mur(B, version), x: 0, y: 448, w: 1024, h: 448 }]),
			});
		}
	}
	out.push({
		groupe: 'chateau', nom: 'visage', W: 1024, H: 568, studs: [27.1, 15], famille: 'visage',
		meta: {
			usage: 'calque', reperes: VISAGE,
			note: 'oeil 10,6 x 10,5 studs, joue 6 x 5,6, dents 54 x 4 ; l\'oeil et la joue de droite sont ceux de gauche, retournes ; `oeil_ferme` se teinte de la couleur de la facade, le reste jamais',
		},
		svg: visage(),
	});
	for (const D of DRESSES) for (const version of ['trait', 'rempli']) {
		out.push({
			groupe: 'chateau', nom: `${D.nom}_${version}`, W: D.W, H: D.H, studs: D.studs, famille: D.nom, version, meta: { usage: 'silhouette', quoi: D.quoi },
			svg: dessin(D.def, version, D.W, D.H, { marge: 14, trait: 6.5, contour: 8.5, papier: version === 'trait', ombre: version === 'rempli' }),
		});
	}
	return out;
}
