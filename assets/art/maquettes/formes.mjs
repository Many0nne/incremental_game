// Formes des maquettes d'interface, dessinees avec les memes outils que le decor (src/style.mjs) : chaque objet existe
// en « trait » (papier blanc cerne au crayon) et en « rempli » (aplat, ombre, encre noire), au meme cadrage.
import { dessin, TEINTE, ENCRE, rond, eclat, placer, rng, f } from '../src/style.mjs';

// Les encres du jeu (ModelKit.PAINTS) : une image blanche teintee par Roblox donne l'aplat, son gris donne l'ombre (x 0,7).
const encre = (r, g, b, pen) => {
	const h = (v) => Math.round(v).toString(16).padStart(2, '0');
	const c = (k) => `#${h(r * k)}${h(g * k)}${h(b * k)}`;
	return { base: c(1), dark: c(0.7), light: `#${h(r + (255 - r) * 0.7)}${h(g + (255 - g) * 0.7)}${h(b + (255 - b) * 0.7)}`, pen };
};
TEINTE.eRouge = encre(255, 77, 94, TEINTE.rouge.pen);
TEINTE.eBleu = encre(48, 128, 255, TEINTE.bleu.pen);
TEINTE.eJaune = encre(255, 184, 0, TEINTE.jaune.pen);
TEINTE.verre = { base: '#f1f9ff', dark: '#b3d3ea', light: '#ffffff', pen: '#8a8a99' };
TEINTE.or = { base: '#ffd633', dark: '#c98f00', light: '#fff3a3', pen: '#e6a800' };
export const ENCRES = { rouge: 'eRouge', bleu: 'eBleu', jaune: 'eJaune' };
export const couleur = (nom) => TEINTE[ENCRES[nom] || nom];

export const uri = (svg) => `data:image/svg+xml;base64,${Buffer.from(svg).toString('base64')}`;

// Cette methode permet de rendre une forme en image integrable (URI), a la taille voulue, avec un tremble adapte aux petites images.
export function image(def, version, W, H, o = {}) {
	return uri(dessin(def, version, W, H, { marge: 14, tremble: 5, frequence: f(7 / Math.max(W, H)), ...o }));
}

// --- A : la trainee de pinceau. Un bout rond a gauche (ou le pinceau s'est pose), des poils qui s'ecartent a droite.
export const trainee = (c) => ({
	w: 424, h: 74, pen: c,
	pieces: [{
		c, d: 'M 12 44 C 3 26, 22 9, 54 12 C 98 15, 132 25, 182 20 C 240 14, 292 5, 342 9 C 364 11, 384 11, 400 7 L 420 9 L 403 17 L 416 22 L 399 28 L 422 33 L 401 39 L 411 46 L 392 51 ' +
			'C 350 53, 302 51, 252 59 C 200 67, 142 70, 98 65 C 62 62, 32 74, 17 61 C 10 57, 9 50, 12 44 Z',
	}],
	lignes: [{ d: 'M 318 21 C 346 18, 372 19, 396 17', fin: true }, { d: 'M 326 40 C 352 37, 376 38, 398 38', fin: true }, { d: 'M 30 29 C 46 22, 66 22, 86 26', fin: true, clair: true }],
});

// Cette methode permet de tracer le front de la peinture : un polygone de decoupe (en %) dont le bord droit est effiloche comme des poils.
export function front(part, graine = 7, ampli = 2.2) {
	if (part >= 1) return 'none';
	if (part <= 0) return 'polygon(0 0, 0 0, 0 0)';
	const g = rng(graine), p = part * 100, n = 9;
	let pts = `0% 0%, ${f(p)}% 0%`;
	for (let i = 1; i <= n; i++) pts += `, ${f(p + (i % 2 ? ampli : -ampli * 0.7) * (0.5 + g()))}% ${f((i / n) * 100)}%`;
	return `polygon(${pts}, 0% 100%)`;
}

// Cette methode permet de tracer la surface d'un liquide : un polygone de decoupe (en %) qui devoile le bas, avec une vague en haut.
export function niveau(part, bas = 100, haut = 0, creux = 2.4) {
	if (part <= 0) return 'polygon(0 0, 0 0, 0 0)';
	const y = bas - (bas - haut) * Math.min(part, 1);
	let pts = `0% 100%`;
	for (let i = 0; i <= 12; i++) pts += `, ${f((i / 12) * 100)}% ${f(y + Math.sin(i * 1.3 + 0.6) * creux)}%`;
	return `polygon(${pts}, 100% 100%)`;
}

// --- B : le pot d'encre vivant. Meme corps dans tous les etats ; « plein » : le corps prend la couleur de l'encre.
const CORPS = 'M 30 54 C 16 60, 12 72, 12 86 L 12 140 C 12 158, 24 164, 40 164 L 90 164 C 106 164, 118 158, 118 140 L 118 86 C 118 72, 114 60, 100 54 Z';
const COUVERCLE = 'M 26 24 C 26 16, 32 14, 40 14 L 90 14 C 98 14, 104 16, 104 24 L 104 48 C 104 54, 98 56, 92 56 L 38 56 C 32 56, 26 54, 26 48 Z';
const STRIES = ['M 42 24 L 42 48', 'M 56 24 L 56 48', 'M 74 24 L 74 48', 'M 88 24 L 88 48'];
const VISAGES = {
	// vide : il reclame, bouche grande ouverte, les yeux leves
	vide: {
		pieces: [{ c: 'encre', fin: true, d: 'M 50 126 C 50 114, 80 114, 80 126 C 80 144, 50 144, 50 126 Z' }, { c: 'rose', fin: true, d: 'M 56 136 C 60 128, 70 128, 74 136 C 70 142, 60 142, 56 136 Z' }],
		yeux: [[46, 98, 11], [84, 98, 11]], pupilles: [[48, 93, 5], [86, 93, 5]],
		lignes: [{ d: 'M 34 82 L 52 78', fin: true }, { d: 'M 96 82 L 78 78', fin: true }],
	},
	// a moitie : content
	bien: {
		pieces: [{ c: 'encre', fin: true, d: 'M 44 122 C 54 120, 76 120, 86 122 C 84 142, 46 142, 44 122 Z' }, { c: 'rose', fin: true, d: 'M 54 134 C 60 128, 70 128, 76 134 C 70 140, 60 140, 54 134 Z' }],
		yeux: [[46, 100, 12], [84, 100, 12]], pupilles: [[49, 102, 5.5], [87, 102, 5.5]], joues: [[30, 118, 8], [100, 118, 8]],
	},
	// plein : il se retient, les joues gonflees, les yeux plisses
	plein: {
		pieces: [],
		lignes: [{ d: 'M 36 92 L 54 100 L 36 108' }, { d: 'M 94 92 L 76 100 L 94 108' }, { d: 'M 52 128 C 56 122, 61 134, 65 128 C 69 122, 74 134, 78 128' }],
		joues: [[32, 122, 10], [98, 122, 10]],
	},
};
// la peinture qui deborde sous le couvercle souleve, et qui coule sur les epaules du pot
const DEBORD = 'M 16 60 C 12 46, 28 40, 44 42 L 92 40 C 108 38, 120 48, 114 62 C 116 74, 116 84, 112 92 C 108 100, 100 96, 101 86 C 102 76, 98 68, 90 66 L 54 66 ' +
	'C 46 68, 48 80, 46 90 C 44 100, 34 100, 34 90 C 34 80, 32 70, 26 68 C 20 68, 17 66, 16 60 Z';

// Cette methode permet de dessiner le pot dans un etat (vide, bien, plein) ; `c` : couleur du corps (verre, ou une encre).
export function pot(etat, c = 'verre', o = {}) {
	const v = VISAGES[etat];
	const pieces = [{ c, d: CORPS }];
	if (etat === 'plein' && o.deborde) pieces.push({ c: o.deborde, d: DEBORD }, { c: 'acier', d: placer(COUVERCLE, { rot: -13, cx: 65, cy: 36, dy: -9, dx: 3 }) });
	else pieces.push({ c: 'acier', d: COUVERCLE });
	pieces.push(...v.pieces);
	const lignes = [...(v.lignes || [])];
	if (!(etat === 'plein' && o.deborde)) lignes.push(...STRIES.map((d) => ({ d, fin: true })));
	return { w: 130, h: 172, ancreBas: true, pen: 'gris', pieces, lignes, yeux: v.yeux, pupilles: v.pupilles, joues: v.joues, reflets: [[26, 112, 4.5, 20, 6]] };
}

// --- le prochain achat (exemple : le pinceau large), la piece, l'eclat « FULL! »
export const pinceau = (c = 'eBleu') => ({
	w: 100, h: 150, pen: 'rouge',
	pieces: [
		{ c: 'rouge', d: 'M 41 10 C 41 2, 59 2, 59 10 L 63 72 L 37 72 Z' },
		{ c: 'creme', d: 'M 24 90 L 76 90 C 80 110, 82 126, 78 142 C 70 148, 62 140, 54 146 C 46 150, 38 142, 30 146 C 20 140, 20 110, 24 90 Z' },
		{ c, d: 'M 21 120 C 40 114, 60 126, 80 118 C 82 130, 80 138, 78 142 C 70 148, 62 140, 54 146 C 46 150, 38 142, 30 146 C 23 142, 21 132, 21 120 Z' },
		{ c: 'acier', d: 'M 30 68 L 70 68 L 76 94 L 24 94 Z' },
	],
	lignes: [{ d: 'M 30 80 L 70 80', fin: true }, { d: 'M 40 100 L 39 114', fin: true }, { d: 'M 60 100 L 61 114', fin: true }],
});

export const piece = () => ({
	w: 100, h: 100, pen: 'jaune',
	pieces: [{ c: 'or', d: rond(50, 50, 44) }],
	lignes: [{ d: 'M 63 37 C 52 27, 34 36, 34 50 C 34 64, 52 73, 63 63' }],
	reflets: [[30, 30, 4, 10, 40]],
});

// Cette methode permet de dessiner l'eclat qui crie que c'est plein : une etoile jaune cernee d'encre, bord blanc d'autocollant.
export function eclatPlein(W, H, texte, o = {}) {
	const g = rng(o.graine ?? 4), n = o.n ?? 10;
	let d = '';
	for (let i = 0; i < n * 2; i++) {
		const a = -Math.PI / 2 + (i / (n * 2)) * Math.PI * 2 + (g() - 0.5) * 0.1, k = (i % 2 ? (o.creux ?? 0.72) : 1) * (1 + (g() - 0.5) * 0.12);
		d += `${i ? ' L' : 'M'} ${f(W / 2 + Math.cos(a) * (W / 2 - 8) * k)} ${f(H / 2 + Math.sin(a) * (H / 2 - 8) * k)}`;
	}
	d += ' Z';
	return `<g stroke-linejoin="round"><path d="${d}" fill="#fff" stroke="#fff" stroke-width="13"/><path d="${d}" fill="#a9b1c6" stroke="#a9b1c6" stroke-width="15" opacity="0"/><path d="${d}" fill="${o.fond || '#ffd633'}" stroke="${ENCRE}" stroke-width="5"/></g>` +
		`<text x="${W / 2}" y="${H / 2 + (o.taille ?? 22) * 0.36}" text-anchor="middle" font-family="Jeu" font-size="${o.taille ?? 22}" fill="${o.encre || '#ff3355'}" stroke="${ENCRE}" stroke-width="${o.cerne ?? 5}" paint-order="stroke" stroke-linejoin="round">${texte}</text>`;
}

// --- C : la goutte d'encre, la meme silhouette que le signe « bleu » de la collection (src/signes.mjs).
export const goutte = (c) => ({
	w: 128, h: 128, pen: c,
	pieces: [{ c, d: 'M 64 13 C 74 34, 99 54, 99 79 C 99 100, 84 114, 64 114 C 44 114, 29 100, 29 79 C 29 54, 54 34, 64 13 Z' }],
	reflets: [[46, 82, 5, 13, 18]],
});

// Cette methode permet de tracer des coulures sous une forme : des gouttes qui descendent, chacune avec son bulbe.
export function coulures(liste, teinte, o = {}) {
	const T = TEINTE[teinte];
	return liste.map(([x, y, l, w = 9]) => {
		const d = `M ${x - w / 2} ${y} L ${x - w / 2} ${y + l - w * 0.6} C ${x - w * 0.8} ${y + l + w * 0.5}, ${x + w * 0.8} ${y + l + w * 0.5}, ${x + w / 2} ${y + l - w * 0.6} L ${x + w / 2} ${y} Z`;
		return `<path d="${d}" fill="${T.base}" stroke="${ENCRE}" stroke-width="${o.cerne ?? 3.2}" stroke-linejoin="round"/><path d="M ${x - w * 0.14} ${y + 3} L ${x - w * 0.14} ${y + l - w}" stroke="#fff" stroke-width="${f(w * 0.2)}" stroke-linecap="round" opacity=".7"/>`;
	}).join('');
}

export { TEINTE, ENCRE, rng, f, eclat, rond, placer };
