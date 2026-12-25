// La cite du ciel, autour du chateau (docs/design/ciel.md, parties 3 et 6) : le moulin et ses ailes, puis les quatre nuages qui cachent les iles.
import { rond, rng, dessin, document_, f } from './style.mjs';
import { rect, poly, tourne, bouge } from './monde_kit.mjs';
import { bosses } from './chateau.mjs';

// --- le moulin : le moyeu est sur sa calotte, son visage dessous, et il surveille ses ailes d'un air inquiet ----------------------------------------------------------
const MOYEU = [180, 112];
const MOULIN = {
	w: 360, h: 640, ancreBas: true, pen: 'rouge',
	pieces: [
		{ d: 'M 88 190 C 84 340, 56 500, 34 632 L 326 632 C 304 500, 276 340, 272 190 Z', c: 'rouge' },
		// balcon et porte
		{ d: 'M 52 444 C 120 462, 240 462, 308 444 L 314 474 C 240 494, 120 494, 46 474 Z', c: 'os' },
		{ d: 'M 134 632 L 134 566 C 134 508, 226 508, 226 566 L 226 632 Z', c: 'os' }, { d: 'M 146 632 L 146 568 C 146 524, 214 524, 214 568 L 214 632 Z', c: 'brun', fin: true },
		{ d: rect(76, 526, 34, 44, 6), c: 'bleuClair', fin: true }, { d: rect(246, 500, 32, 38, 6), c: 'bleuClair', fin: true },
		// un sac de farine, adosse au mur
		{ d: 'M 252 632 C 238 610, 244 578, 262 566 C 256 556, 262 548, 280 548 C 298 548, 306 556, 298 566 C 318 578, 324 610, 308 632 Z', c: 'creme' },
		// le visage, bas sur le mur : deux gros yeux leves vers les ailes, une bouche pas rassuree
		{ d: 'M 134 384 C 142 366, 154 380, 166 370 C 178 360, 188 380, 200 370 C 212 362, 222 370, 226 384 C 230 408, 210 420, 180 420 C 150 420, 130 408, 134 384 Z', c: 'encre', plat: true },
		{ d: 'M 146 384 C 154 374, 160 382, 168 376 L 168 392 L 149 394 Z', c: 'blanc', plat: true, fin: true }, { d: 'M 174 374 C 182 370, 190 380, 199 375 L 200 390 L 174 392 Z', c: 'blanc', plat: true, fin: true },
		{ d: rond(140, 316, 37, 40), c: 'blanc', plat: true }, { d: rond(218, 314, 34, 37), c: 'blanc', plat: true },
		// la calotte
		{ d: 'M 76 192 C 66 92, 118 34, 180 34 C 244 34, 294 94, 284 192 C 232 210, 128 210, 76 192 Z', c: 'jaune' },
		{ d: 'M 60 184 C 122 208, 240 208, 300 184 C 310 196, 308 212, 300 220 C 240 240, 120 240, 60 220 C 50 212, 50 196, 60 184 Z', c: 'os' },
		{ d: rond(180, 28, 14), c: 'rouge', fin: true },
	],
	lignes: [
		{ d: 'M 84 452 L 84 482 M 132 460 L 132 490 M 180 462 L 180 492 M 228 460 L 228 490 M 276 452 L 276 482', fin: true },
		{ d: 'M 204 580 L 205 580' },
		{ d: 'M 60 604 L 88 604 M 68 618 L 90 618 M 268 568 L 292 568 M 270 596 C 273 601, 279 601, 281 596 M 289 596 C 291 601, 297 601, 300 596', fin: true },
		{ d: 'M 116 364 C 126 370, 146 370, 158 364 M 200 360 C 212 366, 230 366, 240 358', fin: true },
		{ d: 'M 58 556 C 62 536, 64 518, 66 502 M 82 400 C 86 370, 88 340, 90 316', clair: true, fin: true, sous: 0 }, { d: 'M 100 120 C 104 92, 118 70, 138 58', clair: true, fin: true },
	],
	pupilles: [{ x: 148, y: 298, r: 14 }, { x: 212, y: 297, r: 13 }],
	joues: [[112, 384, 15], [248, 384, 15]],
	reflets: [],
};

// le dessin tient dans 300 de large : l'image n'a pas de marge perdue sur les cotes
const SERRE = -30;
const serrer = (liste) => liste.map((e) => (e.d ? { ...e, d: bouge(e.d, SERRE, 0) } : Array.isArray(e) ? [e[0] + SERRE, ...e.slice(1)] : { ...e, x: e.x + SERRE }));
for (const k of ['pieces', 'lignes', 'pupilles', 'joues']) MOULIN[k] = serrer(MOULIN[k]);
MOULIN.w = 300;

// --- ses ailes, a part : elles tournent autour du moyeu, au centre exact de l'image ------------------------------------------------------------------------------
const aile = (rang) => {
	const t = (d) => tourne(d, rang * 90 + 45, 0, 0, 300, 300);
	const P = [
		{ d: t(poly([26, -8], [276, -7], [276, 7], [26, 8])), c: 'brun', fin: true },
		{ d: t(rang === 2 ? 'M 76 8 L 268 7 L 274 70 L 222 68 L 206 44 L 192 70 L 80 62 Z' : 'M 76 8 L 268 7 L 274 70 L 80 62 Z'), c: 'os' },
	];
	const L = [{ d: t(`M 124 10 L 126 62 M 172 10 L ${rang === 2 ? '172 66' : '174 64'} M 222 10 L 224 66 M 80 36 L ${rang === 2 ? '196 38 M 216 39 L 270 40' : '270 40'}`), fin: true }];
	if (rang === 0) P.push({ d: t('M 134 26 L 200 22 L 204 56 L 138 58 Z'), c: 'bleu', fin: true, motif: [[156, 40], [184, 34], [176, 52]].map(([x, y]) => `<circle cx="${x}" cy="${y}" r="5" fill="#fff" transform="translate(300,300) rotate(45)"/>`).join('') });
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
const deux = (d, dx, dy, id, trait) => `<clipPath id="${id}"><path d="${d}"/></clipPath><g clip-path="url(#${id})"><path d="${d}" fill="${OMBRE}"/><path d="${d}" fill="#fff" transform="translate(${dx},${dy})"/></g><path d="${d}" fill="none" stroke="${LIGNE}" stroke-width="${trait}" stroke-linejoin="round"/>`;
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

// La mer : des cretes ouvertes, de toutes les tailles, jamais un nuage entier. Un contour ferme se lisait comme un pave, et le carreau se reperait.
const MER = { fond: '#ffffff', ombre: '#edf3fc', ligne: '#dfe8f7' };
// Cette methode permet de peindre un carreau de mer opaque, qui se raccorde sur ses quatre cotes, a regarder de dessus comme de dessous.
function mer(T) {
	const g = rng(2024), cretes = [];
	// du plus grand au plus petit : quelques longues cretes, puis de courtes, posees la ou il reste de la place
	for (const [n, large, bosses_] of [[4, 0.2, 4], [7, 0.13, 3], [12, 0.085, 3], [18, 0.05, 2]]) for (let i = 0, essais = 0; i < n && essais < 400; essais++) {
		const l = large * T * (0.8 + g() * 0.5), nb = bosses_ + Math.floor(g() * 2), long = l * nb * 0.8, x = g() * T, y = g() * T, tour = (g() - 0.5) * 44;
		const pris = cretes.some((c) => { const dx = Math.abs(((x - c.x + T * 1.5) % T) - T / 2), dy = Math.abs(((y - c.y + T * 1.5) % T) - T / 2); return Math.hypot(dx * 0.75, dy * 1.35) < (long + c.long) * 0.3; });
		if (pris) continue;
		// les bosses grossissent vers le milieu, la crete se courbe
		const pts = [[-long / 2, 0]];
		for (let k = 0; k < nb; k++) { const p = (k + 0.5) / nb, w = (long / nb) * (0.72 + 0.56 * Math.sin(p * Math.PI)) * (0.86 + g() * 0.28); pts.push([pts.at(-1)[0] + w, 0]); }
		const fin = pts.at(-1)[0], vague = pts.map(([a], k) => [a, -Math.sin((k / nb) * Math.PI) * l * 0.42 + (g() - 0.5) * l * 0.12]);
		cretes.push({ x, y, long, l, tour, pts: vague.map(([a, b]) => [a - (fin - long / 2) / 2, b]) });
		i++;
	}
	const arc = (pts) => pts.slice(1).reduce((d, q, i) => { const p = pts[i], dx = q[0] - p[0], dy = q[1] - p[1], h = 0.62; return `${d} C ${f(p[0] + dy * h - dx * 0.05)} ${f(p[1] - dx * h)}, ${f(q[0] + dy * h + dx * 0.05)} ${f(q[1] - dx * h)}, ${f(q[0])} ${f(q[1])}`; }, `M ${f(pts[0][0])} ${f(pts[0][1])}`);
	let corps = `<rect x="-80" y="-80" width="${T + 160}" height="${T + 160}" fill="${MER.fond}"/>`;
	// toutes les copies, rangees par leur vraie hauteur : aux bords aussi, la plus basse passe devant
	const copies = cretes.flatMap((c) => [-T, 0, T].flatMap((dy) => [-T, 0, T].map((dx) => ({ c, dx, dy })))).filter(({ c, dx, dy }) => c.x + dx > -c.long && c.x + dx < T + c.long && c.y + dy > -c.long && c.y + dy < T + c.long);
	for (const { c, dx, dy } of copies.sort((a, b) => a.c.y + a.dy - b.c.y - b.dy)) {
		const a = arc(c.pts), [p0, p1] = [c.pts[0], c.pts.at(-1)], h = f(c.l * 0.2);
		// l'ombre portee derriere la crete, puis la crete blanche, dont seul le dos est trace
		const corpsDe = (d, bas) => `${d} C ${f(p1[0] - c.l * 0.2)} ${f(p1[1] + bas)}, ${f(p0[0] + c.l * 0.2)} ${f(p0[1] + bas)}, ${f(p0[0])} ${f(p0[1])} Z`;
		corps += `<g transform="translate(${f(c.x + dx)},${f(c.y + dy)}) rotate(${f(c.tour)})"><path d="${corpsDe(a, c.l * 0.5)}" fill="${MER.ombre}" transform="translate(${f(c.l * 0.05)},-${h})"/><path d="${corpsDe(a, c.l * 0.7)}" fill="${MER.fond}"/><path d="${a}" fill="none" stroke="${MER.ligne}" stroke-width="5" stroke-linecap="round"/></g>`;
	}
	return document_(T, T, `<g filter="url(#wob)">${corps}</g>`, { periodique: true, tremble: 10, frequence: 0.008 });
}

const NUAGES = [
	{ nom: 'nuage_touffe_a', d: TOUFFE_A, w: 400, h: 220, W: 640, H: 352, studs: [22, 12.1], pas: [-5, -20], quoi: 'le haut du bord des iles' },
	{ nom: 'nuage_touffe_b', d: TOUFFE_B, w: 400, h: 220, W: 640, H: 352, studs: [22, 12.1], pas: [-5, -20], quoi: 'le haut du bord des iles, une sur deux' },
	{ nom: 'nuage_panse', d: PANSE, w: 532, h: 256, W: 768, H: 370, studs: [44, 21.2], pas: [-6, -34], quoi: 'ce qui pend : le rang du bas, et le dessous des iles' },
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
			groupe: 'cite', nom: `moulin_ailes_${version}`, W: 512, H: 512, studs: [22, 22], famille: 'moulin_ailes', version,
			meta: { usage: 'silhouette', pied: false, reperes: { centre: [256, 256] } },
			svg: dessin(AILES, version, 512, 512, { marge: 12, trait: 6, contour: 7.5, ...plus }),
		});
	}
	for (const N of NUAGES) out.push({ groupe: 'cite', nom: N.nom, W: N.W, H: N.H, studs: N.studs, famille: 'nuage', meta: { usage: 'silhouette', pied: false, quoi: N.quoi }, svg: nuage(N.d, N.w, N.h, N.W, N.H, ...N.pas) });
	out.push({ groupe: 'cite', nom: 'nuage_mer', W: 768, H: 768, studs: [64, 64], famille: 'nuage', opaque: true, meta: { usage: 'face', repete: 'largeur et hauteur', quoi: 'la mer sous les iles, et le dessous de leur sol' }, svg: mer(768) });
	return out;
}
