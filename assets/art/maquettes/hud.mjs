// Les trois directions de l'interface en jeu (#71). Chaque direction pose les memes informations : encre, pieces,
// prochain achat, carnet, quete. Tailles en pixels d'un ecran 1280 x 720, multipliees par `s` sur telephone.
import { join } from 'node:path';
import { png, url, SORTIE } from './outils.mjs';
import { image, trainee, front, niveau, pot, pinceau, piece, goutte, eclatPlein, coulures, couleur, ENCRES, TEINTE, ENCRE, rng, f } from './formes.mjs';

export const ETATS = {
	vide: { encre: 0, cap: 150, couleur: 'bleu' },
	moitie: { encre: 90, cap: 150, couleur: 'bleu' },
	plein: { encre: 150, cap: 150, couleur: 'rouge' },
	jaune: { encre: 60, cap: 150, couleur: 'jaune' },
};
const JEU = { pieces: '1,250', achat: 'Wide Brush', prix: '1,500', avancee: 1250 / 1500, quete: 'Paint 3 skateboards', faits: 1, cases: 3 };

// Cette methode permet d'empiler les elements d'un ecran (images, formes, textes) dans l'ordre ou ils sont poses.
export function scene(W, H) {
	const els = [];
	const S = {
		W, H,
		img(src, x, y, w, h, o = {}) {
			els.push(`<img src="${src}" style="position:absolute;left:${f(x)}px;top:${f(y)}px;width:${f(w)}px;height:${f(h)}px;` +
				`${o.clip ? `clip-path:${o.clip};` : ''}${o.rot || o.k ? `transform:rotate(${o.rot || 0}deg) scale(${o.k ?? 1});` : ''}${o.style || ''}">`);
		},
		svg(corps, style = '') { els.push(`<svg width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" style="position:absolute;left:0;top:0;overflow:visible;${style}">${corps}</svg>`); },
		txt(x, y, str, o = {}) { S.svg(texte(x, y, str, o)); },
		html: () => els.join(''),
	};
	return S;
}

// Cette methode permet d'ecrire un mot dans la police du jeu : blanc cerne d'encre par defaut, lisible sur n'importe quel fond.
export function texte(x, y, str, o = {}) {
	const t = o.taille ?? 24, ep = o.ep ?? f(t * 0.26);
	return `<text x="${f(x)}" y="${f(y)}" text-anchor="${o.ancre || 'middle'}" font-family="Jeu" font-size="${f(t)}" fill="${o.fond || '#fff'}" stroke="${o.cerne || ENCRE}" stroke-width="${o.cerne === 'none' ? 0 : ep}" ` +
		`paint-order="stroke" stroke-linejoin="round"${o.rot ? ` transform="rotate(${o.rot} ${f(x)} ${f(y)})"` : ''}>${str}</text>`;
}
export const petit = (str, k = 0.62) => `<tspan font-size="${k}em">${str}</tspan>`;

// Cette methode permet de decouper un bout de papier a la main : quatre coins qui ne tombent pas d'equerre, encre noire, ombre grise.
export function papier(x, y, w, h, o = {}) {
	const g = rng(o.graine ?? 3), j = () => (g() - 0.5) * 2 * (o.jeu ?? 3);
	const r = o.rayon ?? Math.min(w, h) * 0.2;
	const p = [[x + j(), y + j()], [x + w + j(), y + j()], [x + w + j(), y + h + j()], [x + j(), y + h + j()]];
	let d = '';
	for (let i = 0; i < 4; i++) {
		const a = p[(i + 3) % 4], b = p[i], c = p[(i + 1) % 4];
		const vers = (de, a2, dist) => { const l = Math.hypot(a2[0] - de[0], a2[1] - de[1]); return [de[0] + ((a2[0] - de[0]) / l) * dist, de[1] + ((a2[1] - de[1]) / l) * dist]; };
		const e = vers(b, a, r), s2 = vers(b, c, r);
		d += `${i ? ' L' : 'M'} ${f(e[0])} ${f(e[1])} Q ${f(b[0])} ${f(b[1])}, ${f(s2[0])} ${f(s2[1])}`;
	}
	d += ' Z';
	const ep = o.ep ?? 3.2;
	return `<g${o.rot ? ` transform="rotate(${o.rot} ${f(x + w / 2)} ${f(y + h / 2)})"` : ''} stroke-linejoin="round">` +
		`<path d="${d}" fill="#b4bccf" transform="translate(${f(ep * 1.1)},${f(ep * 1.4)})"/><path d="${d}" fill="${o.fond || '#fff'}" stroke="${o.cerne || ENCRE}" stroke-width="${ep}"/>${o.dedans || ''}</g>`;
}

const IMG = {};
const memo = (cle, fabrique) => (IMG[cle] ??= fabrique());
const imPiece = () => memo('piece', () => image(piece(), 'rempli', 128, 128, { marge: 8 }));
const largeur = (str, taille) => str.length * taille * 0.56;

// Cette methode permet de poser une piece et son compte, sans cadre : le texte cerne se lit sur le monde. `ancre` : cote colle a x.
function pieces(S, x, y, s, o = {}) {
	const t = (o.taille ?? 32) * s, c = (o.piece ?? 44) * s, lt = largeur(JEU.pieces, t);
	const x0 = o.ancre === 'end' ? x - lt - c - 6 * s : x;
	S.img(imPiece(), x0, y, c, c, o.autocollant ? { style: 'filter:url(#autocollant)' } : {});
	S.txt(x0 + c + 6 * s, y + c * 0.5 + t * 0.36, JEU.pieces, { taille: t, ancre: 'start' });
}

// Cette methode permet de montrer le prochain achat comme un decor a colorier : l'objet en papier se peint a mesure que les pieces
// montent. `cote` : « gauche » (texte a gauche de l'objet, x = bord droit) ou « droite » (texte a droite, x = bord gauche).
function achat(S, x, y, s, o = {}) {
	const w = 62 * s, h = 93 * s, gauche = o.cote !== 'droite', xo = gauche ? x - w : x;
	const part = o.pret ? 1 : JEU.avancee;
	if (o.autocollant) {
		// B : l'objet qui manque est un autocollant gris, qui prend ses couleurs par le bas
		const im = memo('pinR', () => image(pinceau(), 'rempli', 200, 300, {}));
		S.img(im, xo, y, w, h, { rot: 12, style: 'filter:grayscale(1) brightness(1.3) contrast(.75) url(#autocollant)' });
		S.img(im, xo, y, w, h, { rot: 12, clip: niveau(part, 96, 4, 1.6) });
	} else {
		S.img(memo('pinT', () => image(pinceau(), 'trait', 200, 300, { papier: true })), xo, y, w, h, { rot: 12 });
		S.img(memo('pinR', () => image(pinceau(), 'rempli', 200, 300, {})), xo, y, w, h, { rot: 12, clip: niveau(part, 96, 4, 1.6) });
	}
	const t = 22 * s, tx = gauche ? xo - 6 * s : xo + w + 8 * s, ancre = gauche ? 'end' : 'start';
	S.txt(tx, y + 40 * s, JEU.achat, { taille: t, ancre });
	const c = 25 * s, lp = largeur(JEU.prix, t);
	S.txt(gauche ? tx : tx + c + 4 * s, y + 68 * s, JEU.prix, { taille: t, ancre, fond: '#ffd633' });
	S.img(imPiece(), gauche ? tx - lp - c - 5 * s : tx, y + 48 * s, c, c);
	if (o.pret) S.svg(`<g transform="translate(${f(xo - 20 * s)},${f(y + 62 * s)}) rotate(-8) scale(${f(s * 0.86)})">${eclatPlein(118, 62, 'READY!', { taille: 21, encre: '#4be04b' })}</g>`);
}

// Cette methode permet d'ecrire le contenu d'une quete : le dessin au trait sur son papier, la phrase, et une case par dessin a peindre.
function contenuQuete(S, x, y, s, o = {}) {
	if (o.blanc) S.svg(`<ellipse cx="${f(x + 36 * s)}" cy="${f(y + 34 * s)}" rx="${f(33 * s)}" ry="${f(29 * s)}" fill="#fff" stroke="${ENCRE}" stroke-width="${f(2.6 * s)}" transform="rotate(-6 ${f(x + 36 * s)} ${f(y + 34 * s)})"/>`);
	S.img(png('page/skate_trait'), x + 6 * s, y + 4 * s, 60 * s, 60 * s);
	S.txt(x + 78 * s, y + 25 * s, JEU.quete, { taille: 21 * s, ancre: 'start', fond: ENCRE, cerne: 'none' });
	for (let i = 0; i < JEU.cases; i++) S.img(png(i < JEU.faits ? 'interface/case_cochee' : 'interface/case_vide'), x + (78 + i * 36) * s, y + 33 * s, 32 * s, 32 * s);
}

// Cette methode permet de poser le bouton du carnet (et sa touche sur ordinateur).
function carnet(S, x, y, s, clavier, autocollant = false) {
	const c = Math.max(76 * s, 50);
	S.img(png('interface/carnet'), x, y, c, c, autocollant ? { style: 'filter:url(#autocollant)' } : {});
	if (clavier) S.svg(papier(x + c * 0.36, y + c * 0.84, 26, 24, { ep: 2.6, jeu: 1, graine: 5 }) + texte(x + c * 0.36 + 13, y + c * 0.84 + 18, 'N', { taille: 17, fond: ENCRE, cerne: 'none' }));
}

// ------------------------------------------------------------------------------------------------ A : le coup de pinceau
// La jauge est un decor a colorier : une trainee de pinceau en papier blanc cernee au crayon, que la peinture recouvre.
export function jaugeA(S, x, y, s, e) {
	const c = ENCRES[e.couleur], part = e.encre / e.cap, T = couleur(e.couleur);
	const w = 440 * s, h = 90 * s, plein = part >= 1;
	const trait = memo(`trA${c}`, () => image(trainee(c), 'trait', 880, 180, { papier: true, marge: 16 }));
	const rempli = memo(`reA${c}`, () => image(trainee(c), 'rempli', 880, 180, { marge: 16 }));
	const U = (ux, uy) => [x + (8 + ux) * s, y + (8 + uy) * s];
	S.img(trait, x, y, w, h);
	if (plein) {
		// plein : la peinture coule sous la trainee et gicle au bout
		const [ox, oy] = U(0, 0);
		const gouttes = [[402, -2, 6], [416, 58, 5], [428, 20, 3.5], [-4, 14, 4.5]].map(([gx, gy, r]) => `<circle cx="${gx}" cy="${gy}" r="${r}" fill="${T.base}" stroke="${ENCRE}" stroke-width="3"/>`).join('');
		S.svg(`<g transform="translate(${f(ox)},${f(oy)}) scale(${s})">${coulures([[58, 58, 44, 14], [84, 60, 20, 9], [196, 58, 30, 12], [224, 56, 14, 8], [322, 46, 52, 14], [350, 45, 22, 9]], c)}${gouttes}</g>`);
	}
	if (part > 0) {
		const xu = 14 + part * 376;
		S.img(rempli, x, y, w, h, { clip: front(plein ? 1 : (8 + xu) / 440, 7 + e.encre, 2.8) });
		if (!plein) {
			// le pinceau sec : quelques poils qui filent au-dela du front
			const g = rng(31 + e.encre);
			let poils = '';
			for (let i = 0; i < 5; i++) {
				const [px, py] = U(xu + 2 + g() * 6, 20 + i * 8.5 + g() * 3), l = (10 + g() * 26) * s;
				poils += `<path d="M ${f(px)} ${f(py)} L ${f(px + l)} ${f(py - l * 0.04 + (g() - 0.5) * 2)}" stroke="${T.base}" stroke-width="${f((2.4 + g() * 2.6) * s)}" stroke-linecap="round" opacity="${f(0.75 + g() * 0.25)}"/>`;
			}
			S.svg(poils);
		}
	}
	const [tx, ty] = U(190, 50);
	S.txt(tx, ty, `${e.encre}${petit(` / ${e.cap}`)}`, { taille: 34 * s, rot: -2 });
	if (plein) {
		const [bx, by] = U(334, -16);
		S.svg(`<g transform="translate(${f(bx)},${f(by)}) rotate(10 ${f(65 * s)} ${f(40 * s)}) scale(${s})">${eclatPlein(130, 80, 'FULL!', { taille: 30 })}</g>`);
	}
}

// Cette methode permet de poser la quete sur un coup de surligneur jaune : le dessin demande, la consigne, les cases.
function queteA(S, x, y, s) {
	const w = 300 * s, h = 76 * s, g = rng(12);
	const haut = [], bas = [];
	for (let i = 0; i <= 8; i++) { haut.push([x + (i / 8) * w, y + 6 * s + (g() - 0.5) * 7 * s]); bas.unshift([x + (i / 8) * w, y + h - 6 * s + (g() - 0.5) * 7 * s]); }
	const d = `M ${haut.map((p) => `${f(p[0])} ${f(p[1])}`).join(' L ')} L ${f(x + w + 12 * s)} ${f(y + h * 0.3)} L ${f(x + w + 2 * s)} ${f(y + h * 0.48)} L ${f(x + w + 15 * s)} ${f(y + h * 0.7)} L ${bas.map((p) => `${f(p[0])} ${f(p[1])}`).join(' L ')} L ${f(x - 8 * s)} ${f(y + h * 0.6)} L ${f(x + 3 * s)} ${f(y + h * 0.4)} Z`;
	S.svg(`<path d="${d}" fill="${ENCRE}" stroke="${ENCRE}" stroke-width="${f(7 * s)}" stroke-linejoin="round"/><path d="${d}" fill="#ffd633" stroke-linejoin="round"/>` +
		`<path d="M ${f(x + 20 * s)} ${f(y + 13 * s)} L ${f(x + w - 30 * s)} ${f(y + 11 * s)}" stroke="#fff3a3" stroke-width="${f(4 * s)}" stroke-linecap="round" opacity=".9"/>`);
	contenuQuete(S, x + 6 * s, y + 4 * s, s, { blanc: true });
}

export function directionA(S, L, e, o = {}) {
	jaugeA(S, L.jauge[0], L.jauge[1], L.s, e);
	pieces(S, L.pieces[0], L.pieces[1], L.s);
	achat(S, L.achat[0], L.achat[1], L.s, { pret: o.pret });
	queteA(S, L.quete[0], L.quete[1], L.s);
	carnet(S, L.carnet[0], L.carnet[1], L.s, L.clavier);
}

// ------------------------------------------------------------------------------------------------ B : le pot d'encre vivant
// La jauge est un personnage : un pot autocollant qui reclame quand il est vide, sourit en se remplissant, deborde quand il est plein.
export function jaugeB(S, x, y, s, e) {
	const c = ENCRES[e.couleur], part = e.encre / e.cap;
	const w = 126 * s, h = 160 * s;
	const visage = part >= 1 ? 'plein' : part < 0.15 ? 'vide' : 'bien';
	const O = { marge: 14 };
	if (part >= 1) {
		S.img(memo(`potD${c}`, () => image(pot('plein', c, { deborde: c }), 'rempli', 300, 380, O)), x, y, w, h, { style: 'filter:url(#autocollant)' });
	} else {
		S.img(memo(`potV${visage}`, () => image(pot(visage, 'verre'), 'rempli', 300, 380, O)), x, y, w, h, { style: 'filter:url(#autocollant)' });
		if (part > 0) S.img(memo(`potP${visage}${c}`, () => image(pot(visage, c), 'rempli', 300, 380, O)), x, y, w, h, { clip: niveau(part, 93, 33, 1.5) });
	}
	S.txt(x - 4 * s, y + 112 * s, `${e.encre}${petit(` / ${e.cap}`, 0.56)}`, { taille: 40 * s, ancre: 'end' });
	if (part >= 1) S.svg(`<g transform="translate(${f(x - 128 * s)},${f(y - 4 * s)}) rotate(-9 ${f(65 * s)} ${f(40 * s)}) scale(${s})">${eclatPlein(130, 80, 'FULL!', { taille: 30 })}</g>`);
}

function queteB(S, x, y, s) {
	const w = 318 * s, h = 76 * s;
	S.svg(papier(x, y, w, h, { rot: -1.2, ep: 3.2 * s, graine: 44, jeu: 3 * s, fond: '#fff8dc' }));
	contenuQuete(S, x + 10 * s, y + 6 * s, s);
}

export function directionB(S, L, e, o = {}) {
	queteB(S, L.quete[0], L.quete[1], L.s);
	achat(S, L.achat[0], L.achat[1], L.s, { pret: o.pret, autocollant: true });
	pieces(S, L.pieces[0], L.pieces[1], L.s, { ancre: 'end', autocollant: true });
	jaugeB(S, L.jauge[0], L.jauge[1], L.s, e);
	carnet(S, L.carnet[0], L.carnet[1], L.s, L.clavier, true);
}

// ------------------------------------------------------------------------------------------------ C : les gouttes a colorier
// La jauge se compte : dix gouttes tracees au crayon, qui se colorient une a une, comme les cases de la vanne ou du distributeur.
export const GOUTTES = 10;
export function jaugeC(S, x, y, s, e) {
	const c = ENCRES[e.couleur], part = e.encre / e.cap, plein = part >= 1;
	const d = 54 * s, pas = 32 * s, g = rng(40);
	const trait = memo(`goT${c}`, () => image(goutte(c), 'trait', 200, 200, { papier: true, marge: 6 }));
	const rempli = memo(`goR${c}`, () => image(goutte(c), 'rempli', 200, 200, { marge: 6 }));
	for (let i = 0; i < GOUTTES; i++) {
		const dans = Math.max(0, Math.min(1, part * GOUTTES - i));
		const gx = x + i * pas - 13 * s, gy = y + (i % 2 ? 3 : -2) * s + (plein ? (i % 2 ? -4 : 3) * s : 0), rot = (g() - 0.5) * 16;
		if (dans < 1) S.img(trait, gx, gy, d, d, { rot });
		if (dans > 0) S.img(rempli, gx, gy, d, d, { rot, k: plein ? 1.14 : 1, clip: dans < 1 ? niveau(dans, 91, 11, 2.2) : '' });
	}
	S.txt(x + GOUTTES * pas + 12 * s, y + 38 * s, `${e.encre}${petit(` / ${e.cap}`)}`, { taille: 34 * s, ancre: 'start' });
	if (plein) S.svg(`<g transform="translate(${f(x + GOUTTES * pas - 150 * s)},${f(y + 34 * s)}) rotate(-7 ${f(65 * s)} ${f(40 * s)}) scale(${s})">${eclatPlein(130, 80, 'FULL!', { taille: 30 })}</g>`);
}

// Cette methode permet de dechirer un bord de papier : une ligne brisee, jamais deux fois la meme.
function dechire(x, y, w, h, graine) {
	const g = rng(graine);
	const bord = (x0, y0, y1, sens) => {
		let d = '';
		const n = Math.max(4, Math.round(Math.abs(y1 - y0) / 6));
		for (let i = 1; i <= n; i++) d += ` L ${f(x0 + sens * (g() * 5 - 1))} ${f(y0 + ((y1 - y0) * i) / n)}`;
		return d;
	};
	return `M ${f(x)} ${f(y + 1)} L ${f(x + w)} ${f(y)}${bord(x + w, y, y + h, 1)} L ${f(x + w)} ${f(y + h)} L ${f(x)} ${f(y + h - 1)}${bord(x, y + h, y, -1)} Z`;
}

// Cette methode permet de poser un bout de cahier : papier creme, lignes bleues, marge rouge, ombre, sans contour.
export function boutDeCahier(x, y, w, h, s, graine, o = {}) {
	const d = dechire(x, y, w, h, graine), id = `bc${graine}`;
	let lignes = '';
	for (let ly = y + 15 * s; ly < y + h - 3; ly += 15 * s) lignes += `<path d="M ${f(x - 8)} ${f(ly)} L ${f(x + w + 8)} ${f(ly)}" stroke="#9cc8ee" stroke-width="${f(1.2 * s)}" opacity=".7"/>`;
	return `<clipPath id="${id}"><path d="${d}"/></clipPath><path d="${d}" fill="#17141f" opacity=".28" transform="translate(${f(2.5 * s)},${f(3.5 * s)})"/>` +
		`<path d="${d}" fill="#fffaea" stroke="#cfc3a2" stroke-width="${f(1 * s)}"/><g clip-path="url(#${id})">${lignes}${o.marge ? `<path d="M ${f(x + o.marge)} ${f(y - 4)} L ${f(x + o.marge)} ${f(y + h + 4)}" stroke="#ff8fa3" stroke-width="${f(1.4 * s)}"/>` : ''}</g>`;
}

// Cette methode permet de coller un morceau de scotch : translucide, un peu jaune.
export function scotch(cx, cy, l, e, rot) {
	const h = e / 2, w = l / 2;
	return `<g transform="translate(${f(cx)},${f(cy)}) rotate(${rot})"><rect x="${f(-w)}" y="${f(-h)}" width="${f(l)}" height="${f(e)}" fill="#ffe9a8" opacity=".8"/><rect x="${f(-w)}" y="${f(-h)}" width="${f(l)}" height="${f(e)}" fill="none" stroke="#d9bf6a" stroke-width=".8" opacity=".8"/>` +
		`<rect x="${f(-w + 2)}" y="${f(-h + e * 0.2)}" width="${f(l - 4)}" height="${f(e * 0.16)}" fill="#fff" opacity=".45"/></g>`;
}

function queteC(S, x, y, s) {
	const w = 306 * s, h = 76 * s;
	S.svg(`<g transform="rotate(-1.5 ${f(x + w / 2)} ${f(y + h / 2)})">${boutDeCahier(x, y, w, h, s, 97, { marge: 74 * s })}</g>` + scotch(x + 30 * s, y + 1 * s, 50 * s, 17 * s, -18));
	contenuQuete(S, x + 4 * s, y + 5 * s, s);
}

export function directionC(S, L, e, o = {}) {
	jaugeC(S, L.jauge[0], L.jauge[1], L.s, e);
	pieces(S, L.pieces[0], L.pieces[1], L.s);
	achat(S, L.achat[0], L.achat[1], L.s, { pret: o.pret, cote: L.cote });
	queteC(S, L.quete[0], L.quete[1], L.s);
	carnet(S, L.carnet[0], L.carnet[1], L.s, L.clavier);
}

// ------------------------------------------------------------------------------------------------ ecrans
export const DIRECTIONS = { A: directionA, B: directionB, C: directionC };
export const JAUGES = { A: jaugeA, B: jaugeB, C: jaugeC };
// Ou se pose chaque element : ordinateur 1280 x 720 ; telephone Galaxy A06 couche 839 x 378, dont le coin haut gauche
// (264 px) revient au bandeau de Roblox, le bas gauche au stick et le bas droit a PAINT et au saut.
export const PLACES = {
	A: {
		pc: { s: 1, jauge: [420, 6], pieces: [1104, 14], achat: [1262, 62], quete: [18, 70], carnet: [18, 160], clavier: true },
		tel: { s: 0.72, jauge: [262, 4], pieces: [720, 6], achat: [832, 40], quete: [12, 60], carnet: [12, 122] },
	},
	B: {
		pc: { s: 1, jauge: [1140, 8], pieces: [1262, 176], achat: [1262, 226], quete: [481, 14], carnet: [18, 70], clavier: true },
		tel: { s: 0.72, jauge: [742, 4], pieces: [832, 124], achat: [832, 158], quete: [296, 6], carnet: [12, 62] },
	},
	C: {
		pc: { s: 1, jauge: [240, 12], pieces: [690, 16], achat: [868, 2], cote: 'droite', quete: [18, 70], carnet: [18, 160], clavier: true },
		tel: { s: 0.72, jauge: [276, 8], pieces: [722, 6], achat: [832, 40], quete: [12, 60], carnet: [12, 122] },
	},
};
export const ECRANS = { pc: { W: 1280, H: 720 }, tel: { W: 839, H: 378 } };

// Cette methode permet de dessiner ce que Roblox pose lui-meme sur l'ecran : ses deux boutons en haut a gauche, la case de
// l'outil en bas, et sur telephone le bouton PAINT a tenir (le stick et le saut sont deja dans la capture).
function roblox(S, appareil) {
	const { W, H } = ECRANS[appareil];
	const bouton = (x, dedans) => `<rect x="${x}" y="8" width="44" height="44" rx="12" fill="#12141a" opacity=".62"/>${dedans}`;
	let s = bouton(14, `<rect x="27" y="21" width="18" height="18" rx="2" fill="none" stroke="#fff" stroke-width="3.4" transform="rotate(14 36 30)"/>`) +
		bouton(66, `<path d="M 78 23 h 20 a 3 3 0 0 1 3 3 v 9 a 3 3 0 0 1 -3 3 h -10 l -6 5 v -5 h -4 a 3 3 0 0 1 -3 -3 v -9 a 3 3 0 0 1 3 -3 z" fill="#fff"/>`);
	const c = appareil === 'pc' ? 58 : 46, bx = W / 2 - c / 2, by = H - c - (appareil === 'pc' ? 8 : 6);
	s += `<rect x="${bx}" y="${by}" width="${c}" height="${c}" rx="8" fill="#12141a" opacity=".55"/><rect x="${bx}" y="${by}" width="${c}" height="${c}" rx="8" fill="none" stroke="#fff" stroke-width="2.4" opacity=".9"/>` +
		(appareil === 'pc' ? `<text x="${bx + 6}" y="${by + 15}" font-family="Jeu" font-size="12" fill="#fff">1</text>` : '');
	S.svg(s);
	S.img(memo('pinO', () => image(pinceau('eBleu'), 'rempli', 200, 300, {})), bx + c * 0.22, by + c * 0.02, c * 0.62, c * 0.93, { rot: 38 });
	if (appareil === 'tel') {
		const cx = 630, cy = 292, r = 44;
		S.svg(`<circle cx="${cx}" cy="${cy}" r="${r}" fill="#ffd633" stroke="${ENCRE}" stroke-width="3.5"/><circle cx="${cx}" cy="${cy - 9}" r="19" fill="#ff4d5e" stroke="${ENCRE}" stroke-width="3"/>` +
			texte(cx, cy + 29, 'PAINT', { taille: 15, fond: ENCRE, cerne: 'none' }));
	}
}

export const FILTRES = `<svg width="0" height="0" style="position:absolute"><defs>
<filter id="autocollant" x="-25%" y="-25%" width="150%" height="150%" color-interpolation-filters="sRGB">
<feMorphology in="SourceAlpha" operator="dilate" radius="3" result="d"/><feGaussianBlur in="d" stdDeviation="1.1" result="b"/>
<feComponentTransfer in="b" result="t"><feFuncA type="linear" slope="7" intercept="-2.6"/></feComponentTransfer>
<feMorphology in="t" operator="dilate" radius="1.1" result="d2"/><feFlood flood-color="#a9b1c6"/><feComposite in2="d2" operator="in" result="gris"/>
<feFlood flood-color="#fff"/><feComposite in2="t" operator="in" result="blanc"/>
<feMerge><feMergeNode in="gris"/><feMergeNode in="blanc"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
</defs></svg>`;

// Cette methode permet de composer un ecran entier : la capture nettoyee, ce que Roblox affiche, puis une direction.
export function ecran(direction, appareil, etat, o = {}) {
	const { W, H } = ECRANS[appareil];
	const S = scene(W, H);
	roblox(S, appareil);
	DIRECTIONS[direction](S, PLACES[direction][appareil], ETATS[etat], o);
	const fond = url(join(SORTIE, 'fonds', `${appareil}.png`));
	return `<div style="position:relative;width:${W}px;height:${H}px;overflow:hidden;background:url('${fond}') 0 0/${W}px ${H}px">${S.html()}</div>`;
}

// Cette methode permet de montrer une jauge seule, en gros plan sur un morceau du jeu, dans un etat donne.
export function grosPlan(direction, etat, W, H, zoom) {
	const w = W / zoom, h = H / zoom, S = scene(w, h);
	const [x, y] = { A: [(w - 440) / 2, (h - 90) / 2 - 6], B: [w / 2 + 14, (h - 160) / 2], C: [(w - 420) / 2, (h - 54) / 2] }[direction];
	JAUGES[direction](S, x - (etat === 'plein' && direction === 'A' ? 22 : 0), y, 1, ETATS[etat]);
	const fond = url(join(SORTIE, 'fonds', 'pc.png'));
	return `<div style="position:relative;width:${W}px;height:${H}px;overflow:hidden;border-radius:10px;background:url('${fond}') -1250px -20px/2560px 1440px">` +
		`<div style="position:absolute;left:0;top:0;width:${w}px;height:${h}px;transform:scale(${zoom});transform-origin:0 0">${S.html()}</div></div>`;
}

// Cette methode permet de montrer, en gros plan, les pieces et le prochain achat quand le joueur a de quoi payer.
export function grosPlanAchat(direction, W, H, zoom) {
	const w = W / zoom, h = H / zoom, S = scene(w, h), auto = direction === 'B';
	pieces(S, w / 2 + 100, h / 2 - 82, 1, { ancre: 'end', autocollant: auto });
	achat(S, w / 2 + 104, h / 2 - 26, 1, { pret: true, autocollant: auto });
	const fond = url(join(SORTIE, 'fonds', 'pc.png'));
	return `<div style="position:relative;width:${W}px;height:${H}px;overflow:hidden;border-radius:10px;background:url('${fond}') -2000px -20px/2560px 1440px">` +
		`<div style="position:absolute;left:0;top:0;width:${w}px;height:${h}px;transform:scale(${zoom});transform-origin:0 0">${S.html()}</div></div>`;
}

export const page = (W, H, corps, fond = '#2a2738') => `<!doctype html><html><head><meta charset="utf-8"><style>${globalThis.POLICE || ''}
html,body{margin:0;background:${fond};width:${W}px;height:${H}px;overflow:hidden;font-family:"Segoe UI",system-ui,sans-serif}img{display:block}</style></head><body>${FILTRES}${corps}</body></html>`;
