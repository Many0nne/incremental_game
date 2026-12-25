// Poser des images sur une capture du jeu, a leur vraie place : la camera se retrouve a partir de quelques points connus, puis chaque face se projette.
// Unites : studs, axes de Roblox (y vers le haut, -z vers le nord). Sert aux montages de la cite du ciel (ciel_montages.mjs).
import { execFileSync } from 'node:child_process';
import { lire } from '../lire_png.mjs';

const moins = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
const point = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];

// Cette methode permet de creer une camera : p = [x, y, z, lacet, tangage] en radians (0, 0 : plein nord, a plat), ecran de W sur H, champ vertical `fov`.
export function camera(p, W, H, fov = 70) {
	const [x, y, z, l, t] = p, k = H / 2 / Math.tan((fov * Math.PI) / 360);
	const vers = [Math.sin(l) * Math.cos(t), Math.sin(t), -Math.cos(l) * Math.cos(t)], droite = [Math.cos(l), 0, Math.sin(l)];
	const haut = [droite[1] * vers[2] - droite[2] * vers[1], droite[2] * vers[0] - droite[0] * vers[2], droite[0] * vers[1] - droite[1] * vers[0]];
	const local = (q) => { const v = moins(q, [x, y, z]); return [point(v, droite), point(v, haut), point(v, vers)]; };
	const ecran = ([a, b, c]) => [W / 2 + (k * a) / c, H / 2 - (k * b) / c];
	return { p, W, H, k, oeil: [x, y, z], local, voir: (q) => ecran(local(q)), ecran, loin: (q) => local(q)[2] };
}

// Cette methode permet de retrouver la camera d'une capture : `reperes` = [[point du monde, pixel de l'ecran]...], a partir d'un depart approche.
export function retrouver(reperes, depart, W, H, fov = 70) {
	let p = depart.slice();
	const ecarts = (q) => { const c = camera(q, W, H, fov); return reperes.flatMap(([m, e]) => { const v = c.voir(m); return [v[0] - e[0], v[1] - e[1]]; }); };
	for (let tour = 0; tour < 60; tour++) {
		const r = ecarts(p), J = p.map((_, i) => { const q = p.slice(); q[i] += 1e-4; return ecarts(q).map((v, j) => (v - r[j]) / 1e-4); });
		const A = p.map((_, i) => [...p.map((__, j) => J[i].reduce((s, v, n) => s + v * J[j][n], 0) + (i === j ? 1e-6 : 0)), -J[i].reduce((s, v, n) => s + v * r[n], 0)]);
		const pas = resoudre(A);
		p = p.map((v, i) => v + pas[i]);
		if (Math.max(...pas.map(Math.abs)) < 1e-7) break;
	}
	const r = ecarts(p);
	return { ...camera(p, W, H, fov), ecart: Math.sqrt(r.reduce((s, v) => s + v * v, 0) / reperes.length) };
}

// Cette methode permet de resoudre un systeme lineaire (matrice augmentee), par pivot de Gauss.
function resoudre(M) {
	const n = M.length;
	for (let i = 0; i < n; i++) {
		let m = i;
		for (let j = i + 1; j < n; j++) if (Math.abs(M[j][i]) > Math.abs(M[m][i])) m = j;
		[M[i], M[m]] = [M[m], M[i]];
		for (let j = 0; j < n; j++) if (j !== i) { const q = M[j][i] / M[i][i]; for (let c = i; c <= n; c++) M[j][c] -= q * M[i][c]; }
	}
	return M.map((l, i) => l[n] / l[i]);
}

// Cette methode permet de calculer l'homographie qui rend, pour un point de l'ecran, sa place dans un rectangle de w sur h pose sur quatre coins.
function homographie(w, h, q) {
	const s = [[0, 0], [w, 0], [w, h], [0, h]], M = [];
	q.forEach(([x, y], i) => { const [u, v] = s[i]; M.push([x, y, 1, 0, 0, 0, -u * x, -u * y, u], [0, 0, 0, x, y, 1, -v * x, -v * y, v]); });
	return resoudre(M);
}

// Cette methode permet de charger une image et ses reductions successives (sans elles, une image lointaine scintille).
const TEXTURES = new Map();
function texture(fichier) {
	if (TEXTURES.has(fichier)) return TEXTURES.get(fichier);
	const { W, H, px } = lire(fichier), n0 = new Float32Array(W * H * 4);
	for (let i = 0; i < W * H; i++) { const a = px[i * 4 + 3] / 255; for (let c = 0; c < 3; c++) n0[i * 4 + c] = px[i * 4 + c] * a; n0[i * 4 + 3] = a; }
	const niveaux = [{ w: W, h: H, d: n0 }];
	while (niveaux.length < 7 && niveaux.at(-1).w > 8 && niveaux.at(-1).h > 8) {
		const p = niveaux.at(-1), w = p.w >> 1, h = p.h >> 1, d = new Float32Array(w * h * 4);
		for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) for (let c = 0; c < 4; c++) d[(y * w + x) * 4 + c] = (p.d[(2 * y * p.w + 2 * x) * 4 + c] + p.d[(2 * y * p.w + 2 * x + 1) * 4 + c] + p.d[((2 * y + 1) * p.w + 2 * x) * 4 + c] + p.d[((2 * y + 1) * p.w + 2 * x + 1) * 4 + c]) / 4;
		niveaux.push({ w, h, d });
	}
	TEXTURES.set(fichier, niveaux);
	return niveaux;
}

// Ce que l'eclairage du ciel fait d'une couleur, canal par canal : mesure entre les PNG ou le code et les captures (images et pieces, meme courbe)
const COURBE = [[0, 0], [10, 0], [31, 12], [51, 37], [85, 85], [94, 102], [140, 154], [173, 192], [205, 217], [250, 226], [255, 232]];
const ECRAN = Array.from({ length: 256 }, (_, v) => { const i = Math.max(1, COURBE.findIndex((p) => p[0] >= v)), [a, b] = [COURBE[i - 1], COURBE[i]]; return a[1] + ((v - a[0]) / (b[0] - a[0])) * (b[1] - a[1]); });
const courbe = (v) => { const w = Math.max(0, Math.min(255, v)), i = Math.min(254, w | 0); return ECRAN[i] + (ECRAN[i + 1] - ECRAN[i]) * (w - i); };
// Cette methode permet de donner la couleur vue a l'ecran d'une couleur « #rrggbb » du code.
export const al_ecran = (c) => '#' + [1, 3, 5].map((i) => Math.round(courbe(parseInt(c.slice(i, i + 2), 16))).toString(16).padStart(2, '0')).join('');

// Cette methode permet de composer une scene, de l'arriere vers l'avant : des faces de couleur (cernees d'encre) et des images posees dans le monde.
// Le resultat est un tableau de pixels RVBA de la taille de l'ecran (`pixels()`).
export function scene(cam, encre = '#26203a') {
	const X = 2, LW = cam.W * X, LH = cam.H * X, T = new Float32Array(LW * LH * 3);
	const rvb = (c) => [1, 3, 5].map((i) => parseInt(c.slice(i, i + 2), 16));
	// remplit un polygone de l'ecran ; `peindre` : couleur unie, ou degrade de gauche a droite
	const remplir = (P, couleur) => {
		const ys = P.map((p) => p[1] * X), haut = Math.max(0, Math.floor(Math.min(...ys))), bas = Math.min(LH - 1, Math.ceil(Math.max(...ys)));
		for (let y = haut; y <= bas; y++) {
			const c = y + 0.5, xs = [];
			P.forEach((a, i) => { const b = P[(i + 1) % P.length], ya = a[1] * X, yb = b[1] * X; if (ya <= c !== yb <= c) xs.push(a[0] * X + ((c - ya) / (yb - ya)) * (b[0] - a[0]) * X); });
			xs.sort((a, b) => a - b);
			for (let k = 0; k + 1 < xs.length; k += 2) for (let x = Math.max(0, Math.round(xs[k])); x < Math.min(LW, Math.round(xs[k + 1])); x++) { const i = (y * LW + x) * 3, v = typeof couleur === 'function' ? couleur(x / X) : couleur; T[i] = v[0]; T[i + 1] = v[1]; T[i + 2] = v[2]; }
		}
	};
	const cerner = (P, w) => {
		const e = rvb(encre);
		P.forEach((a, i) => {
			const b = P[(i + 1) % P.length], dx = b[0] - a[0], dy = b[1] - a[1], l = Math.hypot(dx, dy);
			if (l < 0.01) return;
			const nx = (-dy / l) * w / 2, ny = (dx / l) * w / 2, ux = (dx / l) * w * 0.3, uy = (dy / l) * w * 0.3;
			remplir([[a[0] + nx - ux, a[1] + ny - uy], [b[0] + nx + ux, b[1] + ny + uy], [b[0] - nx + ux, b[1] - ny + uy], [a[0] - nx - ux, a[1] - ny - uy]], e);
		});
	};
	// coupe un contour par le plan proche de la camera
	const couper = (pts, pres = 1) => {
		const L = pts.map(cam.local), out = [];
		L.forEach((a, i) => { const b = L[(i + 1) % L.length]; if (a[2] >= pres) out.push(a); if (a[2] >= pres !== b[2] >= pres) { const t = (pres - a[2]) / (b[2] - a[2]); out.push(a.map((v, n) => v + (b[n] - v) * t)); } });
		return out;
	};
	const S = {
		// le fond : une capture (pixels RVBA), ou un ciel en degrade du haut a `bas`
		capture(px) { for (let y = 0; y < LH; y++) for (let x = 0; x < LW; x++) { const i = (y * LW + x) * 3, j = ((y >> 1) * cam.W + (x >> 1)) * 4; T[i] = px[j]; T[i + 1] = px[j + 1]; T[i + 2] = px[j + 2]; } return S; },
		ciel(x0, x1, y1, arrets) {
			const A = arrets.map(rvb);
			for (let y = 0; y < y1 * X; y++) { const t = (y / (y1 * X)) * (A.length - 1), k = Math.min(A.length - 2, Math.floor(t)); for (let x = x0 * X; x < x1 * X; x++) for (let c = 0; c < 3; c++) T[(y * LW + x) * 3 + c] = A[k][c] + (A[k + 1][c] - A[k][c]) * (t - k); }
			return S;
		},
		// une face : ses coins dans le monde, sa couleur ; `trait` : epaisseur du contour en studs (0 : aucun)
		face(pts, couleur, trait = 0.35) {
			const L = couper(pts);
			if (L.length < 3) return S;
			const P = L.map(cam.ecran), pres = L.reduce((s, v) => s + v[2], 0) / L.length;
			remplir(P, rvb(couleur));
			if (trait) cerner(P, Math.min(7, Math.max(0.8, (trait * cam.k) / pres)));
			return S;
		},
		// une image : `coins` = haut gauche, haut droite, bas droite, bas gauche ; `rect` : le morceau a montrer ; `bas` : la part devoilee, de bas en haut ;
		// `teinte` : ce qui la multiplie ; `brut` : sans la lumiere du ciel
		image(fichier, coins, o = {}) {
			if (coins.some((c) => cam.loin(c) < 1)) return S;
			const niveaux = texture(fichier), [rx, ry, w, h] = o.rect || [0, 0, niveaux[0].w, niveaux[0].h], q = coins.map(cam.voir), I = homographie(w, h, q);
			const m = o.teinte ? rvb(o.teinte).map((v) => v / 255) : [1, 1, 1], voir = o.brut ? (v) => v : courbe, cache = o.bas === undefined ? 0 : (1 - o.bas) * h;
			const xs = q.map((p) => p[0]), ys = q.map((p) => p[1]);
			const x0 = Math.max(0, Math.floor(Math.min(...xs) * X)), x1 = Math.min(LW - 1, Math.ceil(Math.max(...xs) * X)), y0 = Math.max(0, Math.floor(Math.min(...ys) * X)), y1 = Math.min(LH - 1, Math.ceil(Math.max(...ys) * X));
			for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
				const sx = (x + 0.5) / X, sy = (y + 0.5) / X, d = I[6] * sx + I[7] * sy + 1, u = (I[0] * sx + I[1] * sy + I[2]) / d, v = (I[3] * sx + I[4] * sy + I[5]) / d;
				if (u < 0 || v < cache || u >= w || v >= h) continue;
				const e = Math.sqrt(Math.abs((((I[0] - u * I[6]) * (I[4] - v * I[7]) - (I[1] - u * I[7]) * (I[3] - v * I[6])) / (d * d)))) / X;
				const n = Math.max(0, Math.min(niveaux.length - 1, Math.round(Math.log2(e || 1)))), N = niveaux[n], k = 1 / (1 << n);
				const tx = Math.max(0, Math.min(N.w - 1.001, (rx + u) * k - 0.5)), ty = Math.max(0, Math.min(N.h - 1.001, (ry + v) * k - 0.5)), ix = tx | 0, iy = ty | 0, fx = tx - ix, fy = ty - iy, j = (iy * N.w + ix) * 4, i = (y * LW + x) * 3, D = N.d, B = N.w * 4;
				const lu = (c) => (D[j + c] * (1 - fx) + D[j + 4 + c] * fx) * (1 - fy) + (D[j + B + c] * (1 - fx) + D[j + B + 4 + c] * fx) * fy, a = lu(3);
				if (a < 0.004) continue;
				for (let c = 0; c < 3; c++) T[i + c] = T[i + c] * (1 - a) + voir((lu(c) / a) * m[c]) * a;
			}
			return S;
		},
		// une carte dressee : pied au point donne, tournee de `lacet` (0 : face au sud), large de l et haute de h
		carte(fichier, [x, y, z], l, h, o = {}) {
			const c = Math.cos(o.lacet || 0) * (o.miroir ? -1 : 1), s = Math.sin(o.lacet || 0) * (o.miroir ? -1 : 1), u = o.roulis || 0;
			// `roulis` : la carte tourne dans son plan, autour de son milieu
			const g = (a, b) => { const v = b - h / 2, p = a * Math.cos(u) - v * Math.sin(u), q = a * Math.sin(u) + v * Math.cos(u) + h / 2; return [x + p * c, y + q, z - p * s]; };
			return S.image(fichier, [g(-l / 2, h), g(l / 2, h), g(l / 2, 0), g(-l / 2, 0)], o);
		},
		// une boite : les faces tournees vers la camera, chacune avec sa part de lumiere
		boite([a, b], [c, d], [e, g], couleur, trait = 0.35) {
			const [ox, oy, oz] = cam.oeil;
			if (oy > d) S.face([[a, d, e], [b, d, e], [b, d, g], [a, d, g]], ton(couleur, 1.03), trait);
			if (ox < a) S.face([[a, c, e], [a, d, e], [a, d, g], [a, c, g]], ton(couleur, 0.9), trait);
			if (ox > b) S.face([[b, c, e], [b, d, e], [b, d, g], [b, c, g]], ton(couleur, 0.9), trait);
			if (oz > g) S.face([[a, c, g], [a, d, g], [b, d, g], [b, c, g]], couleur, trait);
			return S;
		},
		// un fut rond, debout
		fut([x, z], [bas, haut], r, couleur, trait = 0.35) {
			const rond = (y) => Array.from({ length: 28 }, (_, i) => cam.voir([x + r * Math.cos((i * Math.PI) / 14), y, z + r * Math.sin((i * Math.PI) / 14)]));
			if (cam.loin([x, bas, z]) < r + 1) return S;
			const P = enveloppe([...rond(bas), ...rond(haut)]), xs = P.map((p) => p[0]), g = Math.min(...xs), l = Math.max(...xs) - g, c = rvb(couleur);
			remplir(P, (sx) => { const t = (sx - g) / l, k = 1.02 - 0.55 * (t - 0.4) ** 2; return c.map((v) => Math.min(255, v * k)); });
			cerner(P, Math.min(7, Math.max(0.8, (trait * cam.k) / cam.loin([x, haut, z]))));
			return S;
		},
		pixels() {
			const out = Buffer.alloc(cam.W * cam.H * 4, 255);
			for (let y = 0; y < cam.H; y++) for (let x = 0; x < cam.W; x++) for (let c = 0; c < 3; c++) { const i = (2 * y * LW + 2 * x) * 3 + c; out[(y * cam.W + x) * 4 + c] = Math.min(255, (T[i] + T[i + 3] + T[i + LW * 3] + T[i + LW * 3 + 3]) / 4); }
			return out;
		},
		// colle par-dessus les pixels d'une capture, la ou `garder` (0 ou 1 par pixel) le dit
		coller(px, garder) { for (let y = 0; y < LH; y++) for (let x = 0; x < LW; x++) { const p = (y >> 1) * cam.W + (x >> 1); if (garder[p]) for (let c = 0; c < 3; c++) T[(y * LW + x) * 3 + c] = px[p * 4 + c]; } return S; },
	};
	return S;
}

// Cette methode permet d'eclaircir ou d'assombrir une couleur « #rrggbb ».
export const ton = (c, k) => '#' + [1, 3, 5].map((i) => Math.max(0, Math.min(255, Math.round(parseInt(c.slice(i, i + 2), 16) * k))).toString(16).padStart(2, '0')).join('');

// Cette methode permet d'entourer des points de leur contour convexe.
function enveloppe(pts) {
	const P = pts.slice().sort((a, b) => a[0] - b[0] || a[1] - b[1]), tour = (L) => {
		const o = [];
		for (const p of L) { while (o.length > 1 && (o.at(-1)[0] - o.at(-2)[0]) * (p[1] - o.at(-2)[1]) - (o.at(-1)[1] - o.at(-2)[1]) * (p[0] - o.at(-2)[0]) <= 0) o.pop(); o.push(p); }
		return o.slice(0, -1);
	};
	return [...tour(P), ...tour(P.reverse())];
}

// Cette methode permet de lire les pixels d'une capture (il faut ffmpeg dans le PATH).
export function pixels(fichier, W, H) {
	return execFileSync('ffmpeg', ['-v', 'error', '-i', fichier, '-f', 'rawvideo', '-pix_fmt', 'rgba', '-'], { maxBuffer: W * H * 4 + 1024 });
}

// Cette methode permet d'ecrire des pixels RVBA dans un PNG.
export function ecrire(px, W, H, sortie) {
	execFileSync('ffmpeg', ['-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', `${W}x${H}`, '-i', '-', '-update', '1', '-frames:v', '1', '-compression_level', '3', sortie], { input: px, maxBuffer: 1 << 20 });
}

// Cette methode permet de trouver ce qui est devant un mur uni : on part de `graines` et on s'etend tant que `estFond` dit vrai ; le reste de la zone est garde.
export function devant(px, W, H, zone, graines, estFond) {
	const fond = new Uint8Array(W * H), pile = graines.map(([x, y]) => Math.round(y) * W + Math.round(x)), garder = new Uint8Array(W * H);
	const bon = (i) => estFond(px[i * 4], px[i * 4 + 1], px[i * 4 + 2]);
	while (pile.length) {
		const i = pile.pop();
		if (fond[i] || !bon(i)) continue;
		fond[i] = 1;
		const x = i % W;
		if (x > 0) pile.push(i - 1);
		if (x < W - 1) pile.push(i + 1);
		if (i >= W) pile.push(i - W);
		if (i < W * (H - 1)) pile.push(i + W);
	}
	for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) garder[y * W + x] = zone(x, y) && !fond[y * W + x] ? 1 : 0;
	return garder;
}

// Cette methode permet de garder ce qui est dans un polygone de l'ecran.
export function dedans(W, H, polygones) {
	const garder = new Uint8Array(W * H);
	for (const P of polygones) for (let y = 0; y < H; y++) {
		const c = y + 0.5, xs = [];
		P.forEach((a, i) => { const b = P[(i + 1) % P.length]; if (a[1] <= c !== b[1] <= c) xs.push(a[0] + ((c - a[1]) / (b[1] - a[1])) * (b[0] - a[0])); });
		xs.sort((a, b) => a - b);
		for (let k = 0; k + 1 < xs.length; k += 2) for (let x = Math.max(0, Math.round(xs[k])); x < Math.min(W, Math.round(xs[k + 1])); x++) garder[y * W + x] = 1;
	}
	return garder;
}
