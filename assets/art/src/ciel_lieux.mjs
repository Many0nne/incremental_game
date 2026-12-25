// La cite du ciel, autour du chateau (docs/design/ciel.md, parties 3 et 6) : le moulin et ses ailes, puis les quatre nuages qui cachent les iles.
import { rond, rng, dessin, document_, f } from './style.mjs';
import { rect, poly, tourne, bouge } from './monde_kit.mjs';
import { bosses } from './chateau.mjs';

// --- le moulin : son nez est le moyeu de ses ailes, et il louche dessus depuis qu'elles tournent ------------------------------------------------------------------
const MOYEU = [180, 156];
const MOULIN = {
	w: 360, h: 640, ancreBas: true, pen: 'rouge',
	pieces: [
		{ d: 'M 88 190 C 84 340, 56 500, 34 632 L 326 632 C 304 500, 276 340, 272 190 Z', c: 'rouge' },
		// balcon et porte
		{ d: 'M 52 444 C 120 462, 240 462, 308 444 L 314 474 C 240 494, 120 494, 46 474 Z', c: 'os' },
		{ d: 'M 134 632 L 134 566 C 134 508, 226 508, 226 566 L 226 632 Z', c: 'os' }, { d: 'M 146 632 L 146 568 C 146 524, 214 524, 214 568 L 214 632 Z', c: 'brun', fin: true },
		{ d: rect(76, 526, 34, 44, 6), c: 'bleuClair', fin: true }, { d: rect(246, 500, 32, 38, 6), c: 'bleuClair', fin: true },
		// une planche clouee sur un trou
		{ d: tourne(rect(-34, -10, 68, 20, 3), -14, 0, 0, 126, 396), c: 'creme', fin: true }, { d: tourne(rect(-30, -9, 60, 18, 3), 18, 0, 0, 126, 398), c: 'creme', fin: true },
		// un sac de farine, adosse au mur
		{ d: 'M 252 632 C 238 610, 244 578, 262 566 C 256 556, 262 548, 280 548 C 298 548, 306 556, 298 566 C 318 578, 324 610, 308 632 Z', c: 'creme' },
		// la bouche, pas rassuree
		{ d: 'M 128 300 C 138 278, 150 296, 164 284 C 178 272, 190 296, 204 284 C 218 274, 230 286, 234 300 C 240 330, 216 344, 180 344 C 146 344, 122 330, 128 300 Z', c: 'encre', plat: true },
		{ d: 'M 140 300 C 150 288, 156 298, 166 290 L 166 310 L 144 312 Z', c: 'blanc', plat: true, fin: true }, { d: 'M 172 288 C 182 284, 190 296, 200 290 L 202 308 L 172 310 Z', c: 'blanc', plat: true, fin: true },
		// le toit : un dome trop petit, tire sur les yeux
		{ d: 'M 66 204 C 58 90, 116 24, 180 24 C 246 24, 302 92, 294 204 C 236 224, 124 224, 66 204 Z', c: 'jaune' },
		{ d: 'M 56 196 C 122 220, 240 220, 304 196 C 312 206, 310 222, 304 230 C 240 250, 120 250, 56 230 C 48 222, 48 206, 56 196 Z', c: 'os' },
		{ d: rond(180, 20, 15), c: 'rouge', fin: true },
		{ d: rond(112, 132, 40, 44), c: 'blanc', plat: true }, { d: rond(248, 130, 38, 42), c: 'blanc', plat: true },
	],
	lignes: [
		{ d: 'M 84 452 L 84 482 M 132 460 L 132 490 M 180 462 L 180 492 M 228 460 L 228 490 M 276 452 L 276 482', fin: true },
		{ d: 'M 102 404 L 103 404 M 150 390 L 151 390' }, { d: 'M 204 580 L 205 580' },
		{ d: 'M 232 384 L 262 382 M 240 398 L 266 396 M 60 604 L 88 604 M 68 618 L 90 618 M 268 568 L 292 568 M 270 596 C 273 601, 279 601, 281 596 M 289 596 C 291 601, 297 601, 300 596', fin: true },
		{ d: 'M 92 78 C 100 68, 112 64, 126 66 M 234 64 C 248 62, 260 66, 268 76' },
		{ d: 'M 58 556 C 62 536, 64 518, 66 502 M 86 420 C 92 384, 94 356, 96 330', clair: true, fin: true, sous: 0 }, { d: 'M 132 52 C 144 42, 158 38, 172 38', clair: true, fin: true },
	],
	pupilles: [{ x: 136, y: 146, r: 15 }, { x: 226, y: 146, r: 14 }],
	joues: [[114, 272, 17], [246, 272, 17]],
	reflets: [],
};

// le dessin tient dans 300 de large : l'image n'a pas de marge perdue sur les cotes
const SERRE = -30;
const serrer = (liste) => liste.map((e) => (e.d ? { ...e, d: bouge(e.d, SERRE, 0) } : Array.isArray(e) ? [e[0] + SERRE, ...e.slice(1)] : { ...e, x: e.x + SERRE }));
for (const k of ['pieces', 'lignes', 'pupilles', 'joues']) MOULIN[k] = serrer(MOULIN[k]);
MOULIN.w = 300;

// --- ses ailes, a part : elles tournent autour du moyeu, au centre exact de l'image ------------------------------------------------------------------------------
const aile = (rang) => {
	const t = (d) => tourne(d, rang * 90 + 20, 0, 0, 300, 300);
	const P = [
		{ d: t(poly([26, -8], [276, -7], [276, 7], [26, 8])), c: 'brun', fin: true },
		{ d: t(rang === 2 ? 'M 76 8 L 268 7 L 274 70 L 222 68 L 206 44 L 192 70 L 80 62 Z' : 'M 76 8 L 268 7 L 274 70 L 80 62 Z'), c: 'os' },
	];
	const L = [{ d: t(`M 124 10 L 126 62 M 172 10 L ${rang === 2 ? '172 66' : '174 64'} M 222 10 L 224 66 M 80 36 L ${rang === 2 ? '196 38 M 216 39 L 270 40' : '270 40'}`), fin: true }];
	if (rang === 0) P.push({ d: t('M 134 26 L 200 22 L 204 56 L 138 58 Z'), c: 'bleu', fin: true, motif: [[156, 40], [184, 34], [176, 52]].map(([x, y]) => `<circle cx="${x}" cy="${y}" r="5" fill="#fff" transform="translate(300,300) rotate(20)"/>`).join('') });
	return [P, L];
};
const QUATRE = [0, 1, 2, 3].map(aile);
const AILES = {
	w: 600, h: 600, pen: 'rouge',
	pieces: [...QUATRE.flatMap((a) => a[0]), { d: rond(300, 300, 34), c: 'bleu' }],
	lignes: [...QUATRE.flatMap((a) => a[1]), { d: 'M 282 290 C 286 280, 294 276, 302 276', clair: true, fin: true }],
};

// --- les nuages ----------------------------------------------------------------------------------------------------------------------------------------------------
// Trait bleu pale, jamais d'encre : poses par centaines, ils doivent se fondre les uns dans les autres. L'ombre est un aplat, au bas des bosses.
const LIGNE = '#a9bfe4', OMBRE = '#dbe6f8';
// la mer est loin et vue de biais, ou ses traits se serrent : plus pales et plus fins
const LIGNE_MER = '#cfdcf2';
const deux = (d, dx, dy, id, trait, ligne = LIGNE) => `<clipPath id="${id}"><path d="${d}"/></clipPath><g clip-path="url(#${id})"><path d="${d}" fill="${OMBRE}"/><path d="${d}" fill="#fff" transform="translate(${dx},${dy})"/></g><path d="${d}" fill="none" stroke="${ligne}" stroke-width="${trait}" stroke-linejoin="round"/>`;
// Cette methode permet de rendre un nuage seul : deux aplats et un trait pale, rien au milieu, sinon on le reconnait d'une copie a l'autre.
const nuage = (d, w, h, W, H, dx, dy) => {
	const k = Math.min((W - 16) / w, (H - 16) / h);
	return document_(W, H, `<g filter="url(#wob)"><g transform="translate(${f((W - w * k) / 2)},${f((H - h * k) / 2)}) scale(${f(k)})">${deux(d, dx, dy, 'n', f(7.5 / k))}</g></g>`, { tremble: 10 });
};
// deux touffes pour les bords : memes mesures, dos different
const TOUFFE_A = bosses([[22, 118], [40, 74, 0.52], [98, 46, 0.42], [178, 36, 0.4], [250, 52, 0.42], [318, 66, 0.36], [380, 116, 0.44], [352, 168, 0.5], [282, 182, 0.42], [206, 190, 0.38], [118, 184, 0.4], [52, 166, 0.42]]);
const TOUFFE_B = bosses([[20, 126], [58, 82, 0.44], [118, 64, 0.36], [170, 42, 0.46], [264, 50, 0.36], [330, 74, 0.42], [382, 120, 0.42], [338, 172, 0.48], [254, 186, 0.38], [176, 180, 0.42], [92, 190, 0.38], [42, 168, 0.46]]);
// la panse : dos presque plat, grosses bosses qui pendent
const PANSE = bosses([[24, 92], [56, 52, 0.44], [150, 44, 0.16], [262, 40, 0.14], [372, 42, 0.14], [470, 52, 0.16], [508, 92, 0.44], [486, 150, 0.44], [404, 186, 0.44], [310, 208, 0.42], [206, 206, 0.44], [112, 184, 0.44], [42, 148, 0.42]]);

// Cette methode permet de peindre la mer de nuages : un carreau opaque qui se raccorde sur ses quatre cotes, a regarder de dessus comme de dessous.
function mer() {
	const T = 1024, g = rng(77), n = 5, pas = T / n, tas = [];
	for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) {
		const cx = (i + 0.5 + (g() - 0.5) * 0.5 + (j % 2) * 0.5) * pas, cy = (j + 0.5 + (g() - 0.5) * 0.5) * pas, R = pas * (0.72 + g() * 0.3), k = 7 + Math.floor(g() * 3), tour = g() * 6;
		tas.push({ cx, cy, ordre: g(), pts: Array.from({ length: k }, (_, m) => { const a = tour + (m / k) * Math.PI * 2, r = R * (0.88 + g() * 0.2); return [Math.cos(a) * r, Math.sin(a) * r * 0.86]; }) });
	}
	tas.sort((a, b) => a.ordre - b.ordre);
	let corps = `<rect x="-80" y="-80" width="${T + 160}" height="${T + 160}" fill="${OMBRE}"/>`;
	for (const { cx, cy, pts } of tas) for (const dx of [-T, 0, T]) for (const dy of [-T, 0, T]) {
		if (cx + dx < -260 || cx + dx > T + 260 || cy + dy < -260 || cy + dy > T + 260) continue;
		const d = bosses(pts, 0.34), id = `n${corps.length}`;
		corps += `<g transform="translate(${f(cx + dx)},${f(cy + dy)})">${deux(d, -8, -16, id, 6, LIGNE_MER)}</g>`;
	}
	return document_(T, T, `<g filter="url(#wob)">${corps}</g>`, { periodique: true, tremble: 14, frequence: 0.006 });
}

const NUAGES = [
	{ nom: 'nuage_touffe_a', d: TOUFFE_A, w: 400, h: 220, W: 640, H: 352, studs: [22, 12.1], pas: [-5, -20], quoi: 'le haut du bord des iles' },
	{ nom: 'nuage_touffe_b', d: TOUFFE_B, w: 400, h: 220, W: 640, H: 352, studs: [22, 12.1], pas: [-5, -20], quoi: 'le haut du bord des iles, une sur deux' },
	{ nom: 'nuage_panse', d: PANSE, w: 532, h: 256, W: 1024, H: 493, studs: [44, 21.2], pas: [-6, -34], quoi: 'ce qui pend : le rang du bas, et le dessous des iles' },
];

// Cette methode permet de lister les images de la cite, hors chateau.
export function images() {
	const out = [];
	for (const version of ['trait', 'rempli']) {
		const plus = { papier: version === 'trait', ombre: version === 'rempli' };
		const k = (1024 - 40) / 640;
		out.push({
			groupe: 'cite', nom: `moulin_${version}`, W: 512, H: 1024, studs: [16, 31.9], famille: 'moulin', version,
			meta: { usage: 'silhouette', reperes: { moyeu: [Math.round(256 + (MOYEU[0] + SERRE - 150) * k), Math.round(20 + MOYEU[1] * k)] } },
			svg: dessin(MOULIN, version, 512, 1024, { marge: 20, trait: 9, contour: 12, ...plus }),
		});
		out.push({
			groupe: 'cite', nom: `moulin_ailes_${version}`, W: 768, H: 768, studs: [28, 28], famille: 'moulin_ailes', version,
			meta: { usage: 'silhouette', pied: false, reperes: { centre: [384, 384] } },
			svg: dessin(AILES, version, 768, 768, { marge: 16, trait: 7.5, contour: 10, ...plus }),
		});
	}
	for (const N of NUAGES) out.push({ groupe: 'cite', nom: N.nom, W: N.W, H: N.H, studs: N.studs, famille: 'nuage', meta: { usage: 'silhouette', pied: false, quoi: N.quoi }, svg: nuage(N.d, N.w, N.h, N.W, N.H, ...N.pas) });
	out.push({ groupe: 'cite', nom: 'nuage_mer', W: 1024, H: 1024, studs: [64, 64], famille: 'nuage', opaque: true, meta: { usage: 'face', repete: 'largeur et hauteur', quoi: 'la mer sous les iles, et le dessous de leur sol' }, svg: mer() });
	return out;
}
