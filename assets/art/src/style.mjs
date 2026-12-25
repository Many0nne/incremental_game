// Style commun des dessins de Gribouillis (Le Terrain vague) : palette vive, encre noire, crayon de couleur, autocollant.

export const ENCRE = '#17141f';

// Chaque teinte : aplat (base), ton sombre (ombre), ton clair, et mine du crayon de couleur (pen).
export const TEINTE = {
	rouge: { base: '#ff3355', dark: '#b5123a', light: '#ffc0cc', pen: '#f02a4f' },
	bleu: { base: '#1f8fff', dark: '#0f55b8', light: '#b8dcff', pen: '#1a7fee' },
	jaune: { base: '#ffd60a', dark: '#c98f00', light: '#fff3a3', pen: '#e6a800' },
	vert: { base: '#4be04b', dark: '#1c9a36', light: '#cbf7c2', pen: '#22a83d' },
	orange: { base: '#ff8a1f', dark: '#c4560c', light: '#ffd6a8', pen: '#ee7410' },
	violet: { base: '#8f5bff', dark: '#5a2ed1', light: '#dccdff', pen: '#7c48f0' },
	rose: { base: '#ff5fae', dark: '#c92f7c', light: '#ffd0e6', pen: '#f04a9a' },
	brun: { base: '#b8733a', dark: '#784420', light: '#e7c198', pen: '#a5642a' },
	creme: { base: '#ffeab8', dark: '#c79d55', light: '#fff7e2', pen: '#e6a800' },
	os: { base: '#f7f2e4', dark: '#b9ad92', light: '#ffffff', pen: '#8a8a99' },
	bleuClair: { base: '#b5e4ff', dark: '#58a6dd', light: '#e4f5ff', pen: '#1a7fee' },
	gris: { base: '#c5cbd9', dark: '#737a90', light: '#edf0f6', pen: '#8a8a99' },
	acier: { base: '#8e97ad', dark: '#4f566b', light: '#cdd3e0', pen: '#8a8a99' },
	blanc: { base: '#ffffff', dark: '#a6aec3', light: '#ffffff', pen: '#8a8a99' },
	encre: { base: ENCRE, dark: '#000000', light: '#5b566b', pen: '#8a8a99' },
};

export const f = (n) => Math.round(n * 100) / 100;

// Cette methode permet de melanger deux couleurs « #rrggbb » : t = 0 donne la premiere, 1 la seconde.
export function melange(a, b, t) {
	const v = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16));
	const [x, y] = [v(a), v(b)];
	return '#' + x.map((n, i) => Math.round(n + (y[i] - n) * t).toString(16).padStart(2, '0')).join('');
}

// Cette methode permet de tirer d'une couleur ses quatre nuances et son encre, pour un dessin ton sur ton : <nom>, <nom>Clair, <nom>Pale, <nom>Fonce.
export function nuances(nom, base, pen) {
	const teinte = (b) => ({ base: b, dark: melange(b, ENCRE, 0.34), light: melange(b, '#ffffff', 0.6), pen });
	TEINTE[nom] = teinte(base);
	TEINTE[`${nom}Clair`] = teinte(melange(base, '#ffffff', 0.26));
	TEINTE[`${nom}Pale`] = teinte(melange(base, '#ffffff', 0.58));
	TEINTE[`${nom}Fonce`] = teinte(melange(base, ENCRE, 0.15));
	return melange(base, ENCRE, 0.54);
}

// Cette methode permet d'obtenir un tirage pseudo-aleatoire reproductible, pour que deux rendus donnent le meme dessin.
export function rng(seed) {
	let s = seed >>> 0;
	return () => {
		s = (s + 0x6d2b79f5) >>> 0;
		let t = s;
		t = Math.imul(t ^ (t >>> 15), t | 1);
		t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
		return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
	};
}

// Cette methode permet de relier des points par une courbe fermee et souple (Catmull-Rom converti en Bezier).
export function smooth(pts) {
	const n = pts.length;
	let d = `M ${f(pts[0][0])} ${f(pts[0][1])}`;
	for (let i = 0; i < n; i++) {
		const p0 = pts[(i - 1 + n) % n], p1 = pts[i], p2 = pts[(i + 1) % n], p3 = pts[(i + 2) % n];
		const c1 = [p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6];
		const c2 = [p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6];
		d += ` C ${f(c1[0])} ${f(c1[1])}, ${f(c2[0])} ${f(c2[1])}, ${f(p2[0])} ${f(p2[1])}`;
	}
	return d + ' Z';
}

// Cette methode permet de tracer un rond irregulier, comme dessine a la main, a partir d'un centre et de deux rayons.
export function blob(cx, cy, rx, ry, seed, jit = 0.05, n = 10) {
	const r = rng(seed);
	const pts = [];
	for (let i = 0; i < n; i++) {
		const a = (i / n) * Math.PI * 2 + (r() - 0.5) * 0.22;
		const k = 1 + (r() - 0.5) * 2 * jit;
		pts.push([cx + Math.cos(a) * rx * k, cy + Math.sin(a) * ry * k]);
	}
	return smooth(pts);
}

// Cette methode permet de tracer un rond (ou un ovale) en courbes absolues, donc deplacable et tournable.
export function rond(x, y, r, ry = r) {
	const k = 0.5523;
	return `M ${f(x - r)} ${f(y)} C ${f(x - r)} ${f(y - ry * k)}, ${f(x - r * k)} ${f(y - ry)}, ${f(x)} ${f(y - ry)} C ${f(x + r * k)} ${f(y - ry)}, ${f(x + r)} ${f(y - ry * k)}, ${f(x + r)} ${f(y)} ` +
		`C ${f(x + r)} ${f(y + ry * k)}, ${f(x + r * k)} ${f(y + ry)}, ${f(x)} ${f(y + ry)} C ${f(x - r * k)} ${f(y + ry)}, ${f(x - r)} ${f(y + ry * k)}, ${f(x - r)} ${f(y)} Z`;
}

// Cette methode permet de tracer une etoile irreguliere (etincelle, eclaboussure, pneu cranté) autour d'un centre.
export function eclat(cx, cy, R, r, n, seed, rot = 0, jit = 0.22) {
	const g = rng(seed);
	let d = '';
	for (let i = 0; i < n * 2; i++) {
		const a = rot + (i / (n * 2)) * Math.PI * 2 + (g() - 0.5) * 0.12;
		const rr = (i % 2 === 0 ? R : r) * (1 + (g() - 0.5) * jit);
		d += `${i ? ' L' : 'M'} ${f(cx + Math.cos(a) * rr)} ${f(cy + Math.sin(a) * rr)}`;
	}
	return d + ' Z';
}

// Cette methode permet de transformer un trace (commandes absolues M, L, C, Z uniquement) : echelle, rotation, deplacement.
export function placer(d, o = {}) {
	const k = o.k ?? 1, a = ((o.rot ?? 0) * Math.PI) / 180, cx = o.cx ?? 0, cy = o.cy ?? 0, dx = o.dx ?? 0, dy = o.dy ?? 0, mx = o.miroir ? -1 : 1;
	const nb = d.match(/-?\d+(\.\d+)?/g).map(Number);
	let i = 0;
	return d.replace(/-?\d+(\.\d+)?/g, () => {
		const pair = i - (i % 2), x0 = (nb[pair] - cx) * mx, y0 = nb[pair + 1] - cy;
		const x = cx + (x0 * Math.cos(a) - y0 * Math.sin(a)) * k + dx, y = cy + (x0 * Math.sin(a) + y0 * Math.cos(a)) * k + dy;
		return f(i++ % 2 === 0 ? x : y);
	});
}

// Cette methode permet de reecrire un trace en commandes absolues (M, L, C, Z), seules comprises par « placer ».
export function absolu(d) {
	let x = 0, y = 0, x0 = 0, y0 = 0, out = '';
	for (const [, cmd, reste] of d.matchAll(/([MLCZmlcz])([^MLCZmlcz]*)/g)) {
		const nb = (reste.match(/-?\d+(\.\d+)?/g) || []).map(Number), rel = cmd === cmd.toLowerCase(), C = cmd.toUpperCase();
		if (C === 'Z') { out += ' Z'; x = x0; y = y0; continue; }
		const pas = C === 'C' ? 6 : 2;
		for (let i = 0; i < nb.length; i += pas) {
			const p = nb.slice(i, i + pas).map((v, j) => f(v + (rel ? (j % 2 ? y : x) : 0)));
			out += ` ${C === 'M' && i ? 'L' : C} ${p.join(' ')}`;
			x = p[pas - 2]; y = p[pas - 1];
			if (C === 'M' && !i) { x0 = x; y0 = y; }
		}
	}
	return out.trim();
}

// Cette methode permet de tracer un membre qui s'affine (tentacule, queue, bras) : une ligne souple passant par des points,
// epaissie de w0 a sa racine jusqu'a w1 a son bout.
export function ruban(pts, w0, w1, n = 8) {
	const P = (i) => pts[Math.max(0, Math.min(pts.length - 1, i))];
	const S = [];
	for (let s = 0; s < pts.length - 1; s++) {
		const p0 = P(s - 1), p1 = P(s), p2 = P(s + 1), p3 = P(s + 2);
		for (let j = 0; j < n; j++) {
			const t = j / n, t2 = t * t, t3 = t2 * t;
			S.push([0, 1].map((a) => 0.5 * (2 * p1[a] + (-p0[a] + p2[a]) * t + (2 * p0[a] - 5 * p1[a] + 4 * p2[a] - p3[a]) * t2 + (-p0[a] + 3 * p1[a] - 3 * p2[a] + p3[a]) * t3)));
		}
	}
	S.push(pts[pts.length - 1]);
	const G = [], D = [];
	S.forEach((p, i) => {
		const a = S[Math.max(0, i - 1)], b = S[Math.min(S.length - 1, i + 1)];
		const dx = b[0] - a[0], dy = b[1] - a[1], l = Math.hypot(dx, dy) || 1, w = (w0 + (w1 - w0) * (i / (S.length - 1))) / 2;
		G.push([p[0] - (dy / l) * w, p[1] + (dx / l) * w]);
		D.push([p[0] + (dy / l) * w, p[1] - (dx / l) * w]);
	});
	return 'M ' + [...G, ...D.reverse()].map((p) => `${f(p[0])} ${f(p[1])}`).join(' L ') + ' Z';
}

// Cette methode permet de declarer les filtres d'un document : tremble de la main (wob), grain du crayon, grain de bombe.
// Les regions sont en coordonnees du document, pour que « trait » et « rempli » se deforment exactement pareil.
export function filtres(W, H, o = {}) {
	const S = o.tremble ?? Math.max(6, Math.round(Math.max(W, H) / 64));
	const F = o.frequence ?? f(5.6 / Math.max(W, H));
	// o.periodique : le bruit se raccorde d'un bord a l'autre de l'image, et la region deborde pour que le bord ne tire jamais du vide
	const per = o.periodique, hors = per ? 64 : 0;
	const reg = `filterUnits="userSpaceOnUse" x="${-hors}" y="${-hors}" width="${W + 2 * hors}" height="${H + 2 * hors}" color-interpolation-filters="sRGB"`;
	const bruit = (attributs, nom) => (per
		? `<feTurbulence type="fractalNoise" ${attributs} stitchTiles="stitch" x="0" y="0" width="${W}" height="${H}" result="${nom}0"/><feTile in="${nom}0" x="${-hors}" y="${-hors}" width="${W + 2 * hors}" height="${H + 2 * hors}" result="${nom}"/>`
		: `<feTurbulence type="fractalNoise" ${attributs} result="${nom}"/>`);
	const dep = (seed, scale) => bruit(`baseFrequency="${F}" numOctaves="2" seed="${seed}"`, 'n') +
		`<feDisplacementMap in="SourceGraphic" in2="n" scale="${scale}" xChannelSelector="R" yChannelSelector="G" result="d"/>`;
	const grain = (seed, k, b) => bruit(`baseFrequency="0.78" numOctaves="1" seed="${seed}"`, 'g') +
		`<feColorMatrix in="g" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 ${k} ${b}" result="ga"/>` +
		`<feComposite in="d" in2="ga" operator="in"/>`;
	return `
<filter id="wob" ${reg}>${dep(3, S)}</filter>
<filter id="wobDoux" ${reg}>${dep(3, f(S * 0.45))}</filter>
<filter id="crayon" ${reg}>${dep(3, S)}${grain(8, -2.3, 1.98)}</filter>
<filter id="crayon2" ${reg}>${dep(3, S)}${grain(5, -2.7, 1.75)}</filter>
<filter id="bombe" ${reg}>
  ${bruit(`baseFrequency="${f(F * 1.6)} ${f(F * 7)}" numOctaves="3" seed="12"`, 't')}
  <feColorMatrix in="t" type="matrix" values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  0.7 0 0 0 -0.31" result="w"/>
  <feColorMatrix in="SourceGraphic" type="matrix" values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  1.3 1.3 1.3 0 -1.1" result="clair"/>
  <feComposite in="w" in2="clair" operator="in" result="wi"/>
  <feMerge><feMergeNode in="SourceGraphic"/><feMergeNode in="wi"/></feMerge>
</filter>
<filter id="feutre" filterUnits="userSpaceOnUse" x="${-W}" y="${-H}" width="${3 * W}" height="${3 * H}">
  <feTurbulence type="fractalNoise" baseFrequency="${f(F * 2.6)}" numOctaves="3" seed="17" result="n"/>
  <feDisplacementMap in="SourceGraphic" in2="n" scale="${f(S * 1.5)}" xChannelSelector="G" yChannelSelector="R"/>
</filter>`;
}

// Cette methode permet d'emballer un contenu dans un document SVG autonome, a la taille exacte de l'image rendue.
export function document_(W, H, corps, o = {}) {
	return `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">\n<defs>${filtres(W, H, o)}\n${o.defs || ''}</defs>\n${corps}\n</svg>\n`;
}

// Cette methode permet de calculer la mise a l'echelle d'un dessin (boite locale w x h) dans son image, marge comprise.
export function cadrage(def, W, H, marge) {
	const k = Math.min((W - 2 * marge) / def.w, (H - 2 * marge) / def.h);
	const tx = (W - def.w * k) / 2, ty = def.ancreBas ? H - marge - def.h * k : (H - def.h * k) / 2;
	return { k, tx: f(tx), ty: f(ty), tr: `translate(${f(tx)},${f(ty)}) scale(${f(k)})` };
}

let _n = 0;
const uid = (p) => `${p}${++_n}`;
const obj3 = (e) => (Array.isArray(e) ? { x: e[0], y: e[1], r: e[2] } : e);

// Cette methode permet de rendre un dessin dans une de ses deux versions superposables : « trait » ou « rempli ».
// o.zone limite le rendu a une zone (grand dessin), o.papier ajoute la feuille blanche des silhouettes de decor,
// o.ombre glisse sous le rempli l'ombre de cette feuille (le rempli recouvre alors tout le trait, ombre comprise).
// o.exact (avec o.zone) : la zone est decoupee dans le rempli entier par un masque sans bord adouci, chaque pixel du
// rempli revenant a une seule zone : les zones empilees redonnent le rempli au pixel pres.
export function dessin(def, version, W, H, o = {}) {
	const zone = o.exact ? undefined : o.zone;
	const marge = o.marge ?? 26;
	const c = cadrage(def, W, H, marge);
	const k = c.k;
	const t1 = (o.trait ?? 8) / k, t2 = (o.contour ?? 10.5) / k;
	const P = def.pieces;
	const garde = (i) => zone === undefined || P[i].zone === zone;
	const gardeL = (l) => zone === undefined || l.zone === zone;
	const reg = `maskUnits="userSpaceOnUse" x="${-60}" y="${-60}" width="${def.w + 120}" height="${def.h + 120}"`;
	const blancFond = `<rect x="-60" y="-60" width="${def.w + 120}" height="${def.h + 120}" fill="#fff"/>`;
	// masque i : cache ce qui passe sous les pieces posees par-dessus la piece i
	const idM = P.map(() => uid('m')), idMz = P.map(() => uid('z'));
	let defs = '';
	P.forEach((p, i) => {
		const dessus = P.slice(i + 1);
		defs += `<mask id="${idM[i]}" ${reg}>${blancFond}${dessus.map((q) => `<path d="${q.d}" fill="#000"/>`).join('')}</mask>`;
		const autres = P.slice(i + 1).filter((q) => q.zone !== p.zone);
		defs += `<mask id="${idMz[i]}" ${reg}>${blancFond}${autres.map((q) => `<path d="${q.d}" fill="#000" stroke="#000" stroke-width="${f(t2 - 2 / k)}" stroke-linejoin="round"/>`).join('')}</mask>`;
	});
	const lignes = (def.lignes || []).map((l) => (typeof l === 'string' ? { d: l } : l));
	const yeux = (def.yeux || []).map(obj3), pupilles = (def.pupilles || []).map(obj3);
	const masqueL = (l) => (l.sous !== undefined ? ` mask="url(#${idM[l.sous]})"` : '');
	let corps = '';

	if (version === 'trait') {
		const pen = (p) => TEINTE[p.pen || def.pen || p.c].pen;
		const penL = (l) => TEINTE[l.pen || def.pen].pen;
		const passe = (w) => {
			let s = '';
			P.forEach((p, i) => { if (garde(i)) s += `<path d="${p.d}" stroke="${pen(p)}" mask="url(#${idM[i]})"/>`; });
			lignes.filter(gardeL).forEach((l) => { s += `<path d="${l.d}" stroke="${penL(l)}" stroke-width="${f(w * (l.fin ? 0.62 : 0.82))}"${masqueL(l)}/>`; });
			yeux.filter(gardeL).forEach((e) => { s += `<circle cx="${e.x}" cy="${e.y}" r="${e.r}" stroke="${penL(e)}" stroke-width="${f(w * 0.82)}"/>`; });
			pupilles.filter(gardeL).forEach((e) => { s += `<circle cx="${e.x}" cy="${e.y}" r="${f(e.r * 0.8)}" fill="${penL(e)}" stroke="none"/>`; });
			return `<g fill="none" stroke-width="${f(w)}" stroke-linecap="round" stroke-linejoin="round">${s}</g>`;
		};
		if (o.papier) {
			const sil = P.map((p) => `<path d="${p.d}"/>`).join('');
			corps += `<g filter="url(#wob)"><g transform="${c.tr}"><g transform="translate(${f(7 / k)},${f(5 / k)})" fill="#b4bccf" stroke="#b4bccf" stroke-width="${f(t1)}" stroke-linejoin="round">${sil}</g>` +
				`<g fill="#ffffff" stroke="#ffffff" stroke-width="${f(t1 * 0.6)}" stroke-linejoin="round">${sil}</g></g></g>`;
		}
		corps += `<g filter="url(#crayon)"><g transform="${c.tr}">${passe(t1)}</g></g>`;
		corps += `<g filter="url(#crayon2)" opacity=".6"><g transform="${c.tr}"><g transform="translate(${f(1.6 / k)},${f(-1.2 / k)})">${passe(t1 * 0.45)}</g></g></g>`;
	} else {
		let s = '';
		const dec = 7 / k;
		P.forEach((p, i) => {
			if (!garde(i)) return;
			const T = TEINTE[p.c];
			const id = uid('c');
			const m = zone !== undefined ? ` mask="url(#${idMz[i]})"` : '';
			let g = `<path d="${p.d}" fill="${T.base}"/>`;
			if (!p.plat || p.motif) {
				g += `<clipPath id="${id}"><path d="${p.d}"/></clipPath><g clip-path="url(#${id})">` +
					(p.plat ? '' : `<path d="${p.d}" fill="${T.dark}" opacity=".5"/><path d="${p.d}" fill="${T.base}" transform="translate(${f(-dec)},${f(-dec * 1.25)})"/>`) +
					(p.motif || '') + `</g>`;
			}
			g += `<path d="${p.d}" fill="none" stroke="${p.encre || def.encre || ENCRE}" stroke-width="${f(t2 * (p.fin ? 0.7 : 1))}"/>`;
			s += `<g${m}>${g}</g>`;
		});
		lignes.filter(gardeL).forEach((l) => {
			s += `<path d="${l.d}" fill="none" stroke="${l.clair ? '#ffffff' : l.encre || def.encre || ENCRE}" stroke-width="${f(t1 * (l.fin ? 0.58 : 0.86))}"${masqueL(l)}/>`;
		});
		(def.joues || []).map(obj3).filter(gardeL).forEach((j) => { s += `<ellipse cx="${j.x}" cy="${j.y}" rx="${j.r}" ry="${f(j.r * 0.62)}" fill="#ff4f8b" opacity=".5"/>`; });
		yeux.filter(gardeL).forEach((e) => { s += `<circle cx="${e.x}" cy="${e.y}" r="${e.r}" fill="${e.fond || '#fff'}" stroke="${ENCRE}" stroke-width="${f(t1 * 0.72)}"/>`; });
		pupilles.filter(gardeL).forEach((e) => {
			s += `<circle cx="${e.x}" cy="${e.y}" r="${e.r}" fill="${e.fond || ENCRE}"/><circle cx="${f(e.x - e.r * 0.34)}" cy="${f(e.y - e.r * 0.38)}" r="${f(e.r * 0.34)}" fill="#fff"/>`;
		});
		(def.reflets || []).map((r) => (Array.isArray(r) ? { x: r[0], y: r[1], rx: r[2], ry: r[3], rot: r[4] } : r)).filter(gardeL).forEach((r) => {
			s += `<ellipse cx="${r.x}" cy="${r.y}" rx="${r.rx}" ry="${r.ry}" transform="rotate(${r.rot} ${r.x} ${r.y})" fill="#fff" opacity=".8"/>`;
		});
		if (o.ombre) {
			// decor de papier : la meme ombre grise que la silhouette du trait, et un fond d'encre au moins aussi large que la mine,
			// pour que le rempli recouvre tout le trait une fois empile
			const sil = P.map((p) => `<path d="${p.d}"/>`).join('');
			corps += `<g filter="url(#wob)"><g transform="${c.tr}"><g transform="translate(${f(7 / k)},${f(5 / k)})" fill="#b4bccf" stroke="#b4bccf" stroke-width="${f(t1)}" stroke-linejoin="round">${sil}</g>` +
				`<g fill="${ENCRE}" stroke="${ENCRE}" stroke-width="${f(t1 + 3 / k)}" stroke-linejoin="round">${sil}</g></g></g>`;
		}
		corps += `<g filter="url(#wob)"><g filter="url(#bombe)"><g transform="${c.tr}" stroke-linecap="round" stroke-linejoin="round">${s}</g></g></g>`;
		if (o.exact && o.zone !== undefined) {
			// a qui appartient chaque pixel : on repeint tout dans l'ordre d'empilement, en blanc (cette zone) ou noir (les autres).
			// Une premiere passe elargie attribue la frange exterieure du trait, la seconde suit le dessin exactement.
			const ton = (z) => (z === o.zone ? '#fff' : '#000');
			const passe = (plus) => P.map((p) => `<path d="${p.d}" fill="${ton(p.zone)}" stroke="${ton(p.zone)}" stroke-width="${f(t2 * (p.fin ? 0.7 : 1) + plus / k)}"/>`).join('') +
				lignes.filter((l) => l.zone !== undefined).map((l) => `<path d="${l.d}" fill="none" stroke="${ton(l.zone)}" stroke-width="${f(t1 * (l.fin ? 0.58 : 0.86) + plus / k)}"${masqueL(l)}/>`).join('') +
				yeux.filter((e) => e.zone !== undefined).map((e) => `<circle cx="${e.x}" cy="${e.y}" r="${e.r}" fill="${ton(e.zone)}" stroke="${ton(e.zone)}" stroke-width="${f(t1 * 0.72 + plus / k)}"/>`).join('');
			const idZ = uid('k'), idN = uid('n');
			const net = ['R', 'G', 'B', 'A'].map((x) => `<feFunc${x} type="discrete" tableValues="0 1"/>`).join('');
			defs += `<filter id="${idN}" filterUnits="userSpaceOnUse" x="0" y="0" width="${W}" height="${H}" color-interpolation-filters="sRGB"><feComponentTransfer>${net}</feComponentTransfer></filter>` +
				`<mask id="${idZ}" maskUnits="userSpaceOnUse" x="0" y="0" width="${W}" height="${H}"><g filter="url(#${idN})"><g filter="url(#wob)" shape-rendering="crispEdges">` +
				`<g transform="${c.tr}" stroke-linecap="round" stroke-linejoin="round">${passe(8)}${passe(0)}</g></g></g></mask>`;
			corps = `<g mask="url(#${idZ})">${corps}</g>`;
		}
	}
	return document_(W, H, corps, { ...o, defs });
}

// Cette methode permet de remplir une silhouette au feutre : fond clair et zigzag de la teinte, sans volume.
export function feutre(paths, teinte, o = {}) {
	const T = TEINTE[teinte];
	const id = uid('h');
	const pas = o.pas ?? 46, ep = o.ep ?? 27, W = o.W ?? 512, H = o.H ?? 512, pente = o.pente ?? 0.2;
	let z = `M -20 ${f(-10 + pente * W)}`;
	let y = -10, sens = 1;
	while (y < H + pas) {
		z += ` L ${sens > 0 ? W + 20 : -20} ${f(y + (sens > 0 ? 0 : pente * W))}`;
		y += pas / 2;
		sens = -sens;
	}
	return `<clipPath id="${id}">${paths.map((d) => `<path d="${d}"/>`).join('')}</clipPath>` +
		`<g clip-path="url(#${id})"><rect x="-20" y="-20" width="${W + 40}" height="${H + 40}" fill="${o.fond || T.light}"/>` +
		`<g filter="url(#feutre)"><path d="${z}" fill="none" stroke="${o.couleur || T.base}" stroke-width="${ep}" stroke-linecap="round" stroke-linejoin="round"/></g>${o.dessus || ''}</g>`;
}

// Cette methode permet de monter un autocollant : bord blanc decoupe, lisere gris, puis le dessin a l'encre.
// calques : [{ plein: [d], trait: [{ d, w }], art: svg, tr: transform }], de l'arriere vers l'avant ; o.tr = echelle d'ensemble.
export function autocollant(W, H, calques, o = {}) {
	const bord = o.bord ?? 24;
	const g = (c, corps) => (c.tr ? `<g transform="${c.tr}">${corps}</g>` : corps);
	const sil = (extra, col) => calques.map((c) => g(c,
		`<g fill="${col}" stroke="${col}" stroke-width="${bord + extra}">${(c.plein || []).map((d) => `<path d="${d}"/>`).join('')}</g>` +
		`<g fill="none" stroke="${col}">${(c.trait || []).map((l) => `<path d="${l.d}" stroke-width="${l.w + bord + extra}"/>`).join('')}</g>`)).join('');
	const art = calques.map((c) => g(c, c.art || '')).join('');
	const corps = `<g filter="url(#wobDoux)" stroke-linecap="round" stroke-linejoin="round"><g transform="${o.tr || ''}">${sil(5, '#a9b1c6')}${sil(0, '#ffffff')}${art}</g></g>`;
	return document_(W, H, corps, { tremble: 7, ...o });
}
