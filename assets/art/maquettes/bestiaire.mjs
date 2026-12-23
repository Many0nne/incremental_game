// Les deux directions du bestiaire (#72, touche N) : on y regarde ses gribouillis, on n'y achete rien.
// 14 gribouillis : trouves, inconnus (en ombre), etoiles, rarete, couleur, et la fiche de celui qu'on choisit.
import { join } from 'node:path';
import { png, url, SORTIE } from './outils.mjs';
import { scene, texte, papier, scotch, boutDeCahier, ECRANS } from './hud.mjs';
import { ENCRE, rng, f } from './formes.mjs';

// Donnees recopiees de src/shared/Characters.luau et Rarity.luau (noms, caractere, coup) ; l'etat du joueur est un exemple.
const RARETES = { crayon: ['Pencil', '#8a8a99'], feutre: ['Marker', '#3ddc55'], aquarelle: ['Watercolor', '#2fc9ba'], neon: ['Neon', '#ff3df2'] };
const COULEURS = { rouge: 'red', bleu: 'blue', jaune: 'yellow', tous: 'every color' };
export const GRIBOUILLIS = [
	['blot', 'Blot', 'crayon', 'bleu', 'Always hungry for paint', 'Splashes the 2 closest drawings'],
	['zippy', 'Zippy', 'crayon', 'jaune', 'Way too much energy', 'Makes the whole crew run faster'],
	['grumpf', 'Grumpf', 'crayon', 'rouge', 'Picks fights with air', 'Punches paint into the big drawing'],
	['plume', 'Plume', 'crayon', 'tous', 'Head in the clouds', 'Flies your ink home for coins'],
	['mine', 'Mine', 'crayon', 'jaune', 'Sharpens his own head', 'Finishes every twin drawing, paid double'],
	['krok', 'Krok', 'feutre', 'rouge', 'Bites first, asks later', 'Eats the 4 closest small drawings'],
	['skwiz', 'Skwiz', 'feutre', 'bleu', 'Hiccups paint', 'Paints everything on its next run'],
	['radin', 'Radin', 'feutre', 'jaune', 'Counts every coin', 'Makes this drawing pay triple'],
	['boucan', 'Boucan', 'feutre', 'bleu', 'Thinks he can sing', 'Wakes up 5 half-painted drawings'],
	['tako', 'Tako', 'aquarelle', 'bleu', 'Judges every line', 'Wets 7 drawings: they pay double'],
	['buvard', 'Buvard', 'aquarelle', 'tous', 'Hides behind his paper', 'Drinks half your jars for coins'],
	['piko', 'Piko', 'aquarelle', 'rouge', 'Just wants a hug', 'Spikes every drawing all around'],
	['volt', 'Volt', 'neon', 'jaune', 'Blows every fuse', 'Zaps the 6 closest drawings'],
	['megalo', 'Mégalo', 'neon', 'rouge', 'Thinks he is huge', 'Turns giant and stomps on drawings'],
].map(([id, nom, rarete, encre, caractere, coup]) => ({ id, nom, rarete, encre, caractere, coup }));
const JOUEUR = {
	trouves: { blot: 2, zippy: 1, grumpf: 0, plume: 0, krok: 1, skwiz: 0, boucan: 0, tako: 0, volt: 1 }, // etoiles gagnees
	equipe: ['blot', 'zippy', 'krok', 'volt'], choisi: 'volt', rapporte: '1,240',
};
const par = (rarete) => GRIBOUILLIS.filter((g) => g.rarete === rarete);
const trouve = (g) => JOUEUR.trouves[g.id] !== undefined;
const nbTrouves = Object.keys(JOUEUR.trouves).length;

// Cette methode permet de coller un gribouillis : son bord de rarete derriere, l'autocollant, ou son ombre s'il est inconnu.
function colle(S, g, cx, cy, t, o = {}) {
	const pose = o.pose || 'repos', rot = o.rot || 0;
	S.img(png(`bords/${g.id}_${pose}_bord`), cx - t * 0.625, cy - t * 0.625, t * 1.25, t * 1.25, { rot, style: o.inconnu ? 'opacity:.5' : '' });
	S.img(png(`gribouillis/${g.id}_${pose}`), cx - t / 2, cy - t / 2, t, t, { rot, style: o.inconnu ? 'filter:brightness(0) opacity(.3)' : '' });
	if (o.inconnu) S.txt(cx, cy + t * 0.14, '?', { taille: t * 0.36, fond: '#fff', ep: t * 0.07, cerne: '#6c677c' });
}

// Cette methode permet d'aligner les etoiles d'un gribouillis : gagnees puis a gagner.
function etoiles(S, cx, y, n, t, total = 4) {
	for (let i = 0; i < total; i++) S.img(png(i < n ? 'interface/etoile' : 'interface/etoile_vide'), cx - (total * t) / 2 + i * t, y, t, t);
}

// Cette methode permet de signaler qu'un gribouillis est dans l'equipe : un bout de scotch jaune marque « CREW ».
function equipe(S, cx, cy, t, rot = -10) {
	const l = Math.max(34, t * 0.44), e = Math.max(13, t * 0.15);
	S.svg(scotch(cx, cy, l, e, rot).replace(/#ffe9a8/g, '#ffd633').replace('opacity=".8"', 'opacity=".96"') + texte(cx, cy + e * 0.3, 'CREW', { taille: e * 0.78, fond: ENCRE, cerne: 'none', rot }));
}

// Cette methode permet d'ecrire sous un autocollant son nom et ses etoiles (rien pour un inconnu : il reste a trouver).
function legende(S, g, cx, y, t, o = {}) {
	const tn = Math.max(o.min ?? 11, t * 0.15);
	if (!trouve(g)) return S.txt(cx, y + tn, '???', { taille: tn, fond: '#9a94a8', cerne: 'none' });
	S.txt(cx, y + tn, g.nom, { taille: tn, fond: ENCRE, cerne: 'none' });
	etoiles(S, cx, y + tn * 1.2, JOUEUR.trouves[g.id], Math.max(10, t * 0.13));
}

// Cette methode permet d'ecrire une etiquette de rarete : un bout de scotch a la couleur de la rarete.
function etiquetteRarete(S, x, y, rarete, t, rot = -3) {
	const [nom, coul] = RARETES[rarete], l = nom.length * t * 0.62 + t * 1.2, e = t * 1.5;
	S.svg(`<g transform="rotate(${rot} ${f(x + l / 2)} ${f(y)})"><rect x="${f(x)}" y="${f(y - e / 2)}" width="${f(l)}" height="${f(e)}" fill="${coul}" stroke="${ENCRE}" stroke-width="${f(Math.max(1.6, t * 0.16))}" rx="${f(t * 0.2)}"/>` +
		texte(x + l / 2, y + t * 0.36, nom, { taille: t, fond: '#fff', ep: t * 0.28 }) + `</g>`);
	return l;
}

// Cette methode permet de retourner a la ligne un texte court sur une largeur donnee (en caracteres).
function lignes(str, max) {
	const out = [];
	let l = '';
	for (const mot of str.split(' ')) {
		if ((l + ' ' + mot).trim().length > max && l) { out.push(l); l = mot; } else l = (l + ' ' + mot).trim();
	}
	if (l) out.push(l);
	return out;
}

function fermer(S, x, y, c) {
	S.svg(papier(x, y, c, c, { fond: '#ff4d5e', ep: Math.max(2.4, c * 0.07), jeu: 1.5, graine: 2 }) +
		`<path d="M ${x + c * 0.3} ${y + c * 0.3} L ${x + c * 0.7} ${y + c * 0.7} M ${x + c * 0.7} ${y + c * 0.3} L ${x + c * 0.3} ${y + c * 0.7}" stroke="#fff" stroke-width="${f(c * 0.14)}" stroke-linecap="round"/>`);
}

// ------------------------------------------------------------------------------------------------ A : la planche d'autocollants
// Une planche d'autocollants posee sur la table : les gribouillis y sont colles de travers, de plus en plus gros avec la rarete ;
// celui qu'on choisit se decolle et vient sur sa fiche, a droite.
const A = {
	pc: { panneau: [84, 50, 1112, 624], zone: [34, 84, 690, 512], fiche: [756, 30, 330, 566], t: { crayon: 110, feutre: 120, aquarelle: 128, neon: 148 }, k: 1 },
	tel: { panneau: [26, 16, 787, 350], zone: [16, 44, 478, 300], fiche: [516, 12, 258, 326], t: { crayon: 60, feutre: 65, aquarelle: 70, neon: 80 }, k: 0.62 },
};
const RANGS_A = [
	['crayon', 0.15, [0.1, 0.3, 0.5, 0.7, 0.9], [0.02, -0.025, 0.012, -0.02, 0.02], [-6, 4, -3, 6, -4]],
	['feutre', 0.49, [0.17, 0.4, 0.63, 0.86], [-0.01, 0.02, -0.02, 0.012], [5, -4, 3, -6]],
	['aquarelle', 0.83, [0.1, 0.3, 0.5], [0.012, -0.02, 0.01], [-4, 5, -3]],
	['neon', 0.845, [0.71, 0.91], [-0.012, 0.012], [6, -5]],
];

export function bestiaireA(S, app) {
	const L = A[app], [px, py, pw, ph] = L.panneau, k = L.k;
	// la planche : papier glace bleu pale, coins ronds, perforation de presentoir en haut
	const d = `M ${px + 22 * k} ${py} L ${px + pw - 26 * k} ${py + 3 * k} Q ${px + pw} ${py + 2 * k}, ${px + pw - 2 * k} ${py + 26 * k} L ${px + pw} ${py + ph - 24 * k} Q ${px + pw} ${py + ph}, ${px + pw - 26 * k} ${py + ph - 2 * k} L ${px + 24 * k} ${py + ph} Q ${px} ${py + ph}, ${px + 2 * k} ${py + ph - 24 * k} L ${px} ${py + 24 * k} Q ${px} ${py}, ${px + 22 * k} ${py} Z`;
	const [zx, zy, zw, zh] = [px + L.zone[0], py + L.zone[1], L.zone[2], L.zone[3]];
	let points = '';
	for (let j = 0; j * 26 * k < zh + 30 * k; j++) for (let i = 0; i * 26 * k < zw + 20 * k; i++) points += `<circle cx="${f(zx - 10 * k + i * 26 * k)}" cy="${f(zy - 20 * k + j * 26 * k)}" r="${f(1.5 * k + 0.4)}" fill="#c3d0e6"/>`;
	S.svg(`<path d="${d}" fill="#17141f" opacity=".35" transform="translate(${6 * k},${9 * k})"/><path d="${d}" fill="#e6eefa" stroke="${ENCRE}" stroke-width="${f(Math.max(3, 4.5 * k))}" stroke-linejoin="round"/>${points}`);
	const tt = Math.max(17, 30 * k);
	S.txt(px + 30 * k, py + 48 * k, 'My Gribouillis', { taille: tt, ancre: 'start', fond: ENCRE, cerne: 'none' });
	S.txt(zx + zw - 4 * k, py + 48 * k, `${nbTrouves} / ${GRIBOUILLIS.length} found`, { taille: Math.max(13, 20 * k), ancre: 'end', fond: '#5b566b', cerne: 'none' });
	// la legende des raretes, une fois, dans l'en-tete : la couleur du bord dit le reste
	let lx = px + 30 * k + 14 * tt * 0.56 + 10 * k;
	const et = Math.max(9.5, 12.5 * k);
	['crayon', 'feutre', 'aquarelle', 'neon'].forEach((r, i) => { lx += etiquetteRarete(S, lx, py + 38 * k, r, et, i % 2 ? 3 : -3) + 5 * k + 2; });

	for (const [rarete, v, us, dvs, rots] of RANGS_A) {
		const t = L.t[rarete];
		par(rarete).forEach((g, i) => {
			const cx = zx + us[i] * zw, cy = zy + (v + dvs[i]) * zh - t * 0.12, inc = !trouve(g), choisi = g.id === JOUEUR.choisi;
			if (choisi) {
				// celui qu'on regarde : un rond au feutre rouge, en deux tours
				const r = t * 0.6;
				S.svg(`<path d="M ${f(cx - r)} ${f(cy + 4)} C ${f(cx - r * 1.02)} ${f(cy - r * 1.1)}, ${f(cx + r)} ${f(cy - r * 1.2)}, ${f(cx + r * 1.04)} ${f(cy)} C ${f(cx + r * 1.06)} ${f(cy + r * 1.16)}, ${f(cx - r * 0.94)} ${f(cy + r * 1.2)}, ${f(cx - r * 1.02)} ${f(cy - 2)} C ${f(cx - r)} ${f(cy - r * 1.22)}, ${f(cx + r * 0.8)} ${f(cy - r * 1.3)}, ${f(cx + r * 1.12)} ${f(cy - r * 0.3)}" fill="none" stroke="#ff4d5e" stroke-width="${f(Math.max(2.6, 5 * k))}" stroke-linecap="round"/>`);
			}
			colle(S, g, cx, cy, t, { rot: rots[i], inconnu: inc });
			if (!inc) S.img(png(`interface/signe_${g.encre}`), cx - t * 0.5, cy - t * 0.5, Math.max(18, t * 0.25), Math.max(18, t * 0.25));
			if (JOUEUR.equipe.includes(g.id)) equipe(S, cx + t * 0.26, cy - t * 0.47, t, 12);
			legende(S, g, cx, cy + t * 0.5, t);
		});
	}
	ficheA(S, px + L.fiche[0], py + L.fiche[1], L.fiche[2], L.fiche[3], k);
	const c = Math.max(46, 56 * k);
	fermer(S, px + pw - c * 0.72, py - c * 0.3, c);
}

// Cette methode permet d'ecrire la fiche du gribouillis choisi : son autocollant decolle, puis nom, rarete, caractere, coup, etoiles, encre.
function ficheA(S, x, y, w, h, k) {
	const g = GRIBOUILLIS.find((q) => q.id === JOUEUR.choisi), T = (n, min = 11) => Math.max(min, n * k);
	S.svg(papier(x, y, w, h, { rot: 1.2, ep: Math.max(2.6, 4 * k), jeu: 3 * k, graine: 17, rayon: 16 * k }));
	const cx = x + w / 2, t = Math.min(w * 0.7, h * 0.4);
	colle(S, g, cx, y + t * 0.56, t, { pose: 'peinture', rot: -4 });
	equipe(S, cx + t * 0.44, y + t * 0.16, t * 1.25, 14);
	let yy = y + t * 1.1 + T(34, 20) * 0.9;
	S.txt(cx, yy, g.nom, { taille: T(42, 24), fond: ENCRE, cerne: 'none' });
	yy += T(16, 9);
	const [rn] = RARETES[g.rarete], lr = rn.length * T(15) * 0.62 + T(15) * 1.2;
	etiquetteRarete(S, cx - lr / 2, yy + T(12, 8), g.rarete, T(15), -2);
	yy += T(46, 26);
	S.txt(cx, yy, `“${g.caractere}”`, { taille: T(17), fond: '#5b566b', cerne: 'none' });
	yy += T(30, 17);
	const max = Math.floor((w - 30 * k) / (T(18, 12) * 0.5));
	for (const l of lignes(g.coup, max)) { S.txt(cx, yy, l, { taille: T(19, 12), fond: ENCRE, cerne: 'none' }); yy += T(23, 14); }
	yy += T(6, 2);
	const ts = T(16), ls = `Runs to ${COULEURS[g.encre]} first`.length * ts * 0.5;
	S.img(png(`interface/signe_${g.encre}`), cx - ls / 2 - ts * 1.5, yy - ts * 1.05, ts * 1.4, ts * 1.4);
	S.txt(cx + ts * 0.5, yy, `Runs to ${COULEURS[g.encre]} first`, { taille: ts, fond: ENCRE, cerne: 'none' });
	yy += T(14, 8);
	etoiles(S, cx, yy, JOUEUR.trouves[g.id], T(30, 18));
	yy += T(30, 18) + T(16, 11);
	S.txt(cx, yy, '1 double for the next star', { taille: T(13, 10), fond: '#5b566b', cerne: 'none' });
	// l'encre rapportee : sur un coup de pinceau bleu, en bas de la fiche
	const bw = w * 0.74, bh = T(50, 30), bx = cx - bw / 2, by = y + h - bh - T(18, 8);
	S.svg(papier(bx, by, bw, bh, { fond: '#b8dcff', ep: Math.max(2, 3 * k), jeu: 2 * k, graine: 9, rot: -1.5 }));
	S.txt(cx, by + bh * 0.52, JOUEUR.rapporte, { taille: T(24, 15), fond: ENCRE, cerne: 'none' });
	S.txt(cx, by + bh * 0.86, 'ink brought back', { taille: T(12, 9.5), fond: '#3a4f78', cerne: 'none' });
}

// ------------------------------------------------------------------------------------------------ B : la double page d'album
// Le carnet ouvert en grand : page de gauche, la collection en pyramide (les plus rares en haut, les plus gros) ; page de droite,
// la fiche de celui qu'on choisit, comme une page de croquis annotee.
const B = {
	pc: { panneau: [70, 44, 1140, 640], t: { neon: 132, aquarelle: 112, feutre: 100, crayon: 90 }, k: 1 },
	tel: { panneau: [22, 12, 795, 356], t: { neon: 74, aquarelle: 62, feutre: 56, crayon: 51 }, k: 0.6 },
};
const RANGS_B = [['neon', 0.155], ['aquarelle', 0.4], ['feutre', 0.63], ['crayon', 0.85]];

export function bestiaireB(S, app) {
	const L = B[app], [px, py, pw, ph] = L.panneau, k = L.k, T = (n, min = 11) => Math.max(min, n * k);
	const milieu = px + pw / 2, lp = pw / 2 - 14 * k;
	const fond = png('page/carnet_fond_lignes');
	// couverture rouge qui depasse, puis les deux pages
	S.svg(`<rect x="${f(px - 8 * k)}" y="${f(py - 6 * k)}" width="${f(pw + 16 * k)}" height="${f(ph + 16 * k)}" rx="${f(18 * k)}" fill="#17141f" opacity=".4" transform="translate(${5 * k},${8 * k})"/>` +
		`<rect x="${f(px - 8 * k)}" y="${f(py - 6 * k)}" width="${f(pw + 16 * k)}" height="${f(ph + 16 * k)}" rx="${f(18 * k)}" fill="#ff4d5e" stroke="${ENCRE}" stroke-width="${f(Math.max(3, 4.5 * k))}"/>`);
	for (const x of [px, milieu + 14 * k]) {
		S.svg(`<foreignObject x="${f(x)}" y="${f(py)}" width="${f(lp)}" height="${f(ph)}"><div xmlns="http://www.w3.org/1999/xhtml" style="width:100%;height:100%;border-radius:${f(10 * k)}px;background:url('${fond}') 0 0/${f(520 * k + 120)}px;box-shadow:inset 0 0 0 ${f(Math.max(2, 3 * k))}px ${ENCRE}"></div></foreignObject>`);
	}
	// la spirale : des anneaux qui enjambent le pli
	let anneaux = '';
	const n = app === 'pc' ? 13 : 9;
	for (let i = 0; i < n; i++) {
		const ay = py + ph * ((i + 0.5) / n);
		anneaux += `<circle cx="${f(milieu - 22 * k)}" cy="${f(ay)}" r="${f(5 * k + 1)}" fill="${ENCRE}"/><circle cx="${f(milieu + 22 * k)}" cy="${f(ay)}" r="${f(5 * k + 1)}" fill="${ENCRE}"/>` +
			`<path d="M ${f(milieu - 22 * k)} ${f(ay)} C ${f(milieu - 14 * k)} ${f(ay - 15 * k)}, ${f(milieu + 14 * k)} ${f(ay - 15 * k)}, ${f(milieu + 22 * k)} ${f(ay)}" fill="none" stroke="${ENCRE}" stroke-width="${f(8 * k + 1.5)}" stroke-linecap="round"/>` +
			`<path d="M ${f(milieu - 22 * k)} ${f(ay)} C ${f(milieu - 14 * k)} ${f(ay - 15 * k)}, ${f(milieu + 14 * k)} ${f(ay - 15 * k)}, ${f(milieu + 22 * k)} ${f(ay)}" fill="none" stroke="#c5cbd9" stroke-width="${f(4 * k + 0.6)}" stroke-linecap="round"/>`;
	}
	S.svg(anneaux);

	// page de gauche : la pyramide des raretes
	const gx = px + 20 * k, gw = lp - 44 * k;
	S.txt(gx + 2 * k, py + 40 * k, 'Gribouillis', { taille: T(30, 17), ancre: 'start', fond: ENCRE, cerne: 'none', rot: -3 });
	S.txt(gx + 4 * k, py + 62 * k, `${nbTrouves} / ${GRIBOUILLIS.length} found`, { taille: T(16, 10.5), ancre: 'start', fond: '#5b566b', cerne: 'none', rot: -3 });
	const g2 = rng(77);
	for (const [rarete, v] of RANGS_B) {
		const t = L.t[rarete], liste = par(rarete), pas = Math.min(t * 1.14, gw / liste.length), cy = py + v * ph - t * 0.1;
		liste.forEach((g, i) => {
			const cx = gx + gw / 2 + (i - (liste.length - 1) / 2) * pas + (rarete === 'neon' ? 62 * k : 0), inc = !trouve(g), rot = (g2() - 0.5) * 8;
			if (g.id === JOUEUR.choisi) {
				const r = t * 0.66;
				S.svg(`<path d="M ${f(cx - r)} ${f(cy + 4)} C ${f(cx - r * 1.02)} ${f(cy - r * 1.1)}, ${f(cx + r)} ${f(cy - r * 1.2)}, ${f(cx + r * 1.04)} ${f(cy)} C ${f(cx + r * 1.06)} ${f(cy + r * 1.16)}, ${f(cx - r * 0.94)} ${f(cy + r * 1.2)}, ${f(cx - r * 1.02)} ${f(cy - 2)} C ${f(cx - r)} ${f(cy - r * 1.22)}, ${f(cx + r * 0.8)} ${f(cy - r * 1.3)}, ${f(cx + r * 1.12)} ${f(cy - r * 0.3)}" fill="none" stroke="#ff4d5e" stroke-width="${f(Math.max(2.6, 5 * k))}" stroke-linecap="round"/>`);
			}
			colle(S, g, cx, cy, t, { rot, inconnu: inc });
			if (!inc) S.img(png(`interface/signe_${g.encre}`), cx - t * 0.5, cy - t * 0.5, Math.max(17, t * 0.24), Math.max(17, t * 0.24));
			if (JOUEUR.equipe.includes(g.id)) equipe(S, cx + t * 0.26, cy - t * 0.46, t, 12);
			legende(S, g, cx, cy + t * 0.48, t, { min: 11 });
		});
		// la rarete, ecrite au bout de la rangee
		const et = T(14, 9.5), lr = RARETES[rarete][0].length * et * 0.62 + et * 1.2;
		etiquetteRarete(S, gx + gw + 14 * k - lr, cy - t * 0.62, rarete, et, 4);
	}

	// page de droite : la fiche, en page de croquis
	const g = GRIBOUILLIS.find((q) => q.id === JOUEUR.choisi), dx = milieu + 30 * k, dw = lp - 40 * k, T2 = T;
	const t = Math.min(dw * 0.5, ph * 0.46), cx = dx + t * 0.56, cy = py + ph * 0.36;
	// l'autocollant, colle au scotch sur un bout de papier blanc
	S.svg(papier(cx - t * 0.62, cy - t * 0.62, t * 1.24, t * 1.24, { rot: -3, ep: Math.max(2.4, 3.4 * k), jeu: 3 * k, graine: 23, rayon: 8 * k }) + scotch(cx - t * 0.5, cy - t * 0.62, t * 0.36, t * 0.13, -28) + scotch(cx + t * 0.52, cy - t * 0.6, t * 0.36, t * 0.13, 24));
	colle(S, g, cx, cy + t * 0.02, t, { pose: 'peinture', rot: -3 });
	// sa seconde pose, en petit, collee sur le coin
	colle(S, g, cx + t * 0.5, cy + t * 0.56, t * 0.42, { pose: 'repos', rot: 8 });
	S.txt(dx + 4 * k, py + 46 * k, g.nom, { taille: T2(46, 24), ancre: 'start', fond: ENCRE, cerne: 'none', rot: -2 });
	etiquetteRarete(S, dx + 4 * k + g.nom.length * T2(46, 24) * 0.6 + 10 * k, py + 30 * k, g.rarete, T2(16, 10), 3);
	if (JOUEUR.equipe.includes(g.id)) {
		// tampon : il est dans l'equipe
		const tt = T2(17, 11), tx = dx + dw - tt * 4.4, ty = cy + t * 0.5;
		S.svg(`<g transform="rotate(8 ${f(tx)} ${f(ty)})" opacity=".9"><rect x="${f(tx - tt * 3.9)}" y="${f(ty - tt * 1.1)}" width="${f(tt * 7.8)}" height="${f(tt * 1.7)}" rx="${f(tt * 0.3)}" fill="none" stroke="#1c9a36" stroke-width="${f(Math.max(2, 3 * k))}"/>` +
			texte(tx, ty + tt * 0.1, 'IN YOUR CREW', { taille: tt, fond: '#1c9a36', cerne: 'none' }) + `</g>`);
	}
	// les notes, a droite du dessin : caractere, coup, couleur
	const nx = cx + t * 0.72, nw = dx + dw - nx;
	let yy = cy - t * 0.42;
	const note = (titre, corps, taille) => {
		S.txt(nx, yy, titre, { taille: T2(13, 9.5), ancre: 'start', fond: '#ff4d5e', cerne: 'none' });
		yy += T2(21, 13);
		for (const l of lignes(corps, Math.floor(nw / (T2(taille, 11.5) * 0.5)))) { S.txt(nx, yy, l, { taille: T2(taille, 11.5), ancre: 'start', fond: ENCRE, cerne: 'none' }); yy += T2(taille * 1.2, 13.5); }
		yy += T2(14, 6);
	};
	note('WHO IS HE?', g.caractere, 19);
	note('HIS MOVE', g.coup, 19);
	S.txt(nx, yy, 'LOVES', { taille: T2(13, 9.5), ancre: 'start', fond: '#ff4d5e', cerne: 'none' });
	const ts = T2(19, 11.5);
	S.img(png(`interface/signe_${g.encre}`), nx - 2 * k, yy + ts * 0.3, ts * 1.5, ts * 1.5);
	S.txt(nx + ts * 1.7, yy + ts * 1.35, `${COULEURS[g.encre][0].toUpperCase()}${COULEURS[g.encre].slice(1)} first`, { taille: ts, ancre: 'start', fond: ENCRE, cerne: 'none' });
	// une fleche au crayon, du dessin vers ses notes
	S.svg(`<path d="M ${f(cx + t * 0.5)} ${f(cy - t * 0.3)} C ${f(cx + t * 0.58)} ${f(cy - t * 0.42)}, ${f(nx - 16 * k)} ${f(cy - t * 0.5)}, ${f(nx - 8 * k)} ${f(cy - t * 0.44)}" fill="none" stroke="#8a8a99" stroke-width="${f(Math.max(1.6, 2.4 * k))}" stroke-linecap="round" stroke-dasharray="${f(6 * k + 2)} ${f(5 * k + 2)}"/>`);
	// en bas : les etoiles a gauche, l'encre rapportee a droite
	const by = py + ph * 0.76, te = T2(38, 21);
	S.txt(dx + 6 * k, by, 'STARS', { taille: T2(13, 9.5), ancre: 'start', fond: '#ff4d5e', cerne: 'none' });
	etoiles(S, dx + 6 * k + te * 2, by + T2(8, 4), JOUEUR.trouves[g.id], te);
	S.txt(dx + 6 * k, by + T2(8, 4) + te + T2(18, 12), '1 double for the next star', { taille: T2(14, 10), ancre: 'start', fond: '#5b566b', cerne: 'none' });
	const bw = dw * 0.42, bh = T2(74, 44), bx = dx + dw - bw - 4 * k, bby = by - T2(8, 2);
	S.svg(papier(bx, bby, bw, bh, { fond: '#b8dcff', ep: Math.max(2, 3 * k), jeu: 2.5 * k, graine: 9, rot: 2 }));
	S.txt(bx + bw / 2, bby + bh * 0.5, JOUEUR.rapporte, { taille: T2(32, 18), fond: ENCRE, cerne: 'none', rot: 2 });
	S.txt(bx + bw / 2, bby + bh * 0.82, 'ink brought back', { taille: T2(14, 10), fond: '#3a4f78', cerne: 'none', rot: 2 });
	const c = Math.max(46, 56 * k);
	fermer(S, px + pw - c * 0.6, py - c * 0.34, c);
}

export const BESTIAIRES = { A: bestiaireA, B: bestiaireB };

// Cette methode permet de composer l'ecran du bestiaire : le jeu assombri derriere, le panneau devant.
export function ecranBestiaire(direction, appareil) {
	const { W, H } = ECRANS[appareil];
	const S = scene(W, H);
	BESTIAIRES[direction](S, appareil);
	const fond = url(join(SORTIE, 'fonds', `${appareil}.png`));
	return `<div style="position:relative;width:${W}px;height:${H}px;overflow:hidden;background:url('${fond}') 0 0/${W}px ${H}px"><div style="position:absolute;inset:0;background:#17141f;opacity:.5"></div>${S.html()}</div>`;
}
