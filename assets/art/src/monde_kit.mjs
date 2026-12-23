// Outils communs aux dessins des lieux du monde ouvert (atelier, porte, ville, docks, fete, prehistoire, objets).
// Trois sortes d'images : « silhouette » (carte dressee, pied en bas), « calque » (transparent, a coller sur une face
// coloree, parfois repetable) et paires « teinte / fixe » (deux images au meme cadrage : la premiere est blanche et prend
// la couleur que le jeu lui donne, la seconde garde les siennes ; empilees, elles redonnent le dessin entier).
import { dessin, document_, cadrage, placer, absolu, f, TEINTE, ENCRE } from './style.mjs';

export const rect = (x, y, w, h, r = 0) => (r
	? `M ${x + r} ${y} L ${x + w - r} ${y} C ${x + w} ${y}, ${x + w} ${y}, ${x + w} ${y + r} L ${x + w} ${y + h - r} C ${x + w} ${y + h}, ${x + w} ${y + h}, ${x + w - r} ${y + h} L ${x + r} ${y + h} C ${x} ${y + h}, ${x} ${y + h}, ${x} ${y + h - r} L ${x} ${y + r} C ${x} ${y}, ${x} ${y}, ${x + r} ${y} Z`
	: `M ${x} ${y} L ${x + w} ${y} L ${x + w} ${y + h} L ${x} ${y + h} Z`);
export const poly = (...pts) => `M ${pts.map((p) => `${f(p[0])} ${f(p[1])}`).join(' L ')} Z`;
export const miroir = (d, cx) => placer(absolu(d), { miroir: true, cx });
export const tourne = (d, rot, cx = 0, cy = 0, dx = 0, dy = 0) => placer(absolu(d), { rot, cx, cy, dx, dy });
export const bouge = (d, dx, dy, k = 1, cx = 0, cy = 0) => placer(absolu(d), { dx, dy, k, cx, cy });

// Les six couleurs d'atelier, dans l'ordre du rang (aussi celles des conteneurs et des portes) : a passer telles quelles
// a `Color3` sur l'image « teinte ».
export const COULEURS = { rouge: TEINTE.rouge.base, orange: TEINTE.orange.base, jaune: TEINTE.jaune.base, vert: TEINTE.vert.base, bleu: TEINTE.bleu.base, violet: TEINTE.violet.base };

// Cette methode permet de convertir un point ou une boite du dessin (unites locales) en pixels de l'image rendue.
export function versPixels(def, W, H, marge) {
	const c = cadrage(def, W, H, marge);
	const pt = (x, y) => [Math.round(c.tx + x * c.k), Math.round(c.ty + y * c.k)];
	return { pt, boite: (x, y, w, h) => [...pt(x, y), Math.round(w * c.k), Math.round(h * c.k)], k: c.k };
}

// Cette methode permet de decrire une image en couleur, en un seul etat (silhouette dressee ou calque a coller).
// D.reperes(px) rend les reperes du manifeste, en pixels, a partir du convertisseur de `versPixels`.
export function couleur(groupe, D) {
	const marge = D.marge ?? 18;
	const meta = { usage: D.usage || 'silhouette', ...(D.meta || {}) };
	if (D.reperes) meta.reperes = D.reperes(versPixels(D.def, D.W, D.H, marge));
	return [{
		groupe, nom: D.nom, W: D.W, H: D.H, studs: D.studs, famille: D.famille || D.nom, meta,
		svg: dessin(D.def, 'rempli', D.W, D.H, { marge, trait: D.trait ?? 9, contour: D.contour ?? 12, tremble: D.tremble }),
	}];
}

// Cette methode permet de decrire une image au crayon sur papier blanc (le « trait » des decors) : un etat pale, en attente.
export function crayonne(groupe, D) {
	const marge = D.marge ?? 18;
	return [{
		groupe, nom: D.nom, W: D.W, H: D.H, studs: D.studs, famille: D.famille || D.nom, meta: { usage: D.usage || 'silhouette', ...(D.meta || {}) },
		svg: dessin(D.def, 'trait', D.W, D.H, { marge, trait: D.trait ?? 9, papier: true }),
	}];
}

// Cette methode permet de decrire une paire « teinte / fixe » : les pieces marquees `t: true` (blanches) vont dans l'image a
// teinter, les autres dans l'image fixe. La decoupe est exacte : chaque pixel revient a une seule des deux images.
export function paire(groupe, D) {
	const marge = D.marge ?? 18;
	const zone = (e) => (e.t ? 1 : 2);
	const def = {
		...D.def,
		pieces: D.def.pieces.map((p) => ({ ...p, zone: zone(p) })),
		yeux: (D.def.yeux || []).map((e) => ({ ...e, zone: zone(e) })),
	};
	const meta = { usage: D.usage || 'silhouette', ...(D.meta || {}) };
	if (D.reperes) meta.reperes = D.reperes(versPixels(D.def, D.W, D.H, marge));
	return [['teinte', 1], ['fixe', 2]].map(([version, z]) => ({
		groupe, nom: `${D.nom}_${version}`, W: D.W, H: D.H, studs: D.studs, famille: D.famille || D.nom, version,
		meta: { ...meta, pile: [`${groupe}/${D.nom}_fixe`, `${groupe}/${D.nom}_teinte`] },
		svg: dessin(def, 'rempli', D.W, D.H, { marge, trait: D.trait ?? 9, contour: D.contour ?? 12, tremble: D.tremble, exact: true, zone: z }),
	}));
}

// Cette methode permet de tracer au gros feutre une ligne ouverte (un chiffre, un elastique) : blanc cerne d'encre, avec la
// meme ombre decalee que les pieces. Le blanc prend la couleur que le jeu lui donne.
export function feutreBlanc(traces, W, H, o = {}) {
	const def = { w: o.w ?? 200, h: o.h ?? 320, ancreBas: o.ancreBas };
	const marge = o.marge ?? 14;
	const c = cadrage(def, W, H, marge);
	const ep = o.ep ?? 50, bord = (o.contour ?? 12) / c.k, dec = 7 / c.k;
	const T = TEINTE.blanc;
	const ligne = (stroke, w, extra = '') => traces.map((d) => `<path d="${d}" fill="none" stroke="${stroke}" stroke-width="${f(w)}"${extra}/>`).join('');
	const id = `fb${o.id}`;
	const corps = `<g filter="url(#wob)"><g filter="url(#bombe)"><g transform="${c.tr}" stroke-linecap="round" stroke-linejoin="round">` +
		ligne(ENCRE, ep + 2 * bord) + ligne(T.base, ep) +
		`<mask id="${id}" maskUnits="userSpaceOnUse" x="-40" y="-40" width="${def.w + 80}" height="${def.h + 80}">${ligne('#fff', ep)}</mask>` +
		`<g mask="url(#${id})">${ligne(T.dark, ep, ' opacity=".5"')}<g transform="translate(${f(-dec)},${f(-dec * 1.25)})">${ligne(T.base, ep)}</g></g>` +
		`</g></g></g>`;
	return document_(W, H, corps, { tremble: o.tremble });
}
