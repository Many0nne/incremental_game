// Controle par pixels des grands dessins : les zones empilees doivent redonner le rempli, sans trou ni chevauchement,
// aucune zone ne doit etre plus petite que 4 x 4 studs, et deux zones qui se touchent n'ont pas la meme couleur. Lit les PNG livres (png/) et manifest.json. Aucune dependance.
// Usage : node assets/art/controle.mjs [famille...]   (sans argument : toutes les familles qui ont des zones)
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { inflateSync } from 'node:zlib';

const RACINE = dirname(fileURLToPath(import.meta.url));
const SEUIL_STUDS = 4;

// Cette methode permet de decoder un PNG 8 bits RVBA non entrelace (ce que produit build.mjs) en pixels bruts.
function lire(fichier) {
	const b = readFileSync(fichier);
	let p = 8, W = 0, H = 0;
	const morceaux = [];
	while (p < b.length) {
		const n = b.readUInt32BE(p), type = b.toString('latin1', p + 4, p + 8);
		if (type === 'IHDR') {
			W = b.readUInt32BE(p + 8); H = b.readUInt32BE(p + 12);
			if (b[p + 16] !== 8 || b[p + 17] !== 6 || b[p + 20] !== 0) throw new Error(`${fichier} : PNG attendu en 8 bits RVBA non entrelace`);
		} else if (type === 'IDAT') morceaux.push(b.subarray(p + 8, p + 8 + n));
		p += 12 + n;
	}
	const brut = inflateSync(Buffer.concat(morceaux)), pas = W * 4, px = new Uint8Array(W * H * 4);
	for (let y = 0; y < H; y++) {
		const filtre = brut[y * (pas + 1)], src = y * (pas + 1) + 1, dst = y * pas;
		for (let i = 0; i < pas; i++) {
			const a = i >= 4 ? px[dst + i - 4] : 0, h = y ? px[dst - pas + i] : 0, c = i >= 4 && y ? px[dst - pas + i - 4] : 0;
			let v = brut[src + i];
			if (filtre === 1) v += a;
			else if (filtre === 2) v += h;
			else if (filtre === 3) v += (a + h) >> 1;
			else if (filtre === 4) { const q = a + h - c, pa = Math.abs(q - a), pb = Math.abs(q - h), pc = Math.abs(q - c); v += pa <= pb && pa <= pc ? a : pb <= pc ? h : c; }
			px[dst + i] = v & 255;
		}
	}
	return { W, H, px };
}

const manifeste = JSON.parse(readFileSync(join(RACINE, 'manifest.json'), 'utf8')).images;
const familles = [...new Set(Object.values(manifeste).filter((i) => i.version === 'zone').map((i) => i.famille))];
const voulues = process.argv.slice(2).length ? process.argv.slice(2) : familles;
let echec = false;

for (const fam of voulues) {
	const cle = Object.keys(manifeste).find((k) => manifeste[k].famille === fam && manifeste[k].version === 'rempli');
	const zones = Object.keys(manifeste).filter((k) => manifeste[k].famille === fam && manifeste[k].version === 'zone').sort();
	if (!cle || !zones.length) { console.log(`${fam} : introuvable dans le manifeste`); echec = true; continue; }
	const R = lire(join(RACINE, manifeste[cle].fichier)), n = R.W * R.H;
	const pile = new Float32Array(n * 4), couvert = new Uint8Array(n), fort = new Uint8Array(n), proprio = new Uint8Array(n);
	const parStud = R.W / manifeste[cle].studs[0];
	const lignes = [];
	for (const z of zones) {
		const Z = lire(join(RACINE, manifeste[z].fichier));
		for (let i = 0; i < n; i++) {
			const a = Z.px[i * 4 + 3] / 255;
			if (a === 0) continue;
			if (Z.px[i * 4 + 3] > 16) couvert[i]++;
			if (Z.px[i * 4 + 3] > 128) { fort[i]++; proprio[i] = manifeste[z].zone; }
			for (let c = 0; c < 3; c++) pile[i * 4 + c] = Z.px[i * 4 + c] * a + pile[i * 4 + c] * (1 - a);
			pile[i * 4 + 3] = a + pile[i * 4 + 3] * (1 - a);
		}
		const [, , w, h] = manifeste[z].boite;
		const sw = w / parStud, sh = h / parStud, petit = Math.min(sw, sh) < SEUIL_STUDS;
		if (petit) echec = true;
		lignes.push(`  zone ${String(manifeste[z].zone).padStart(2, '0')}  ${manifeste[z].couleur.padEnd(5)}  ${sw.toFixed(1)} x ${sh.toFixed(1)} studs${petit ? '   << plus petite que 4 x 4' : ''}  ${manifeste[z].partie || ''}`);
	}
	// trou : pixel plein dans le rempli, mais (presque) vide dans la pile ; ecart : couleur differente de plus de 24 / 255
	let pleins = 0, trous = 0, enTrop = 0, ecarts = 0, chevauche = 0, chevaucheFort = 0, pire = 0;
	for (let i = 0; i < n; i++) {
		const ar = R.px[i * 4 + 3], ap = pile[i * 4 + 3] * 255;
		if (ar > 128) pleins++;
		if (ar > 200 && ap < 128) trous++;
		if (ar < 55 && ap > 128) enTrop++;
		if (couvert[i] > 1) chevauche++;
		if (fort[i] > 1) chevaucheFort++;
		let d = Math.abs(ar - ap);
		for (let c = 0; c < 3; c++) d = Math.max(d, Math.abs((R.px[i * 4 + c] * ar) / 255 - pile[i * 4 + c]));
		if (d > 24) ecarts++;
		if (d > pire) pire = d;
	}
	// contact : deux zones a moins de 3 px l'une de l'autre (leurs contours noirs se touchent)
	const contact = new Map();
	for (let y = 0; y < R.H; y++) for (let x = 0; x < R.W; x++) {
		const p = proprio[y * R.W + x];
		if (!p) continue;
		for (const [dx, dy] of [[1, 0], [2, 0], [3, 0], [0, 1], [0, 2], [0, 3]]) {
			if (x + dx >= R.W || y + dy >= R.H) continue;
			const q = proprio[(y + dy) * R.W + x + dx];
			if (q && q !== p) { const c = `${Math.min(p, q)}-${Math.max(p, q)}`; contact.set(c, (contact.get(c) || 0) + 1); }
		}
	}
	const couleur = Object.fromEntries(zones.map((z) => [manifeste[z].zone, manifeste[z].couleur]));
	const memes = [...contact].filter(([c, v]) => v >= 12 && couleur[c.split('-')[0]] === couleur[c.split('-')[1]]);
	if (memes.length) echec = true;
	const pc = (v) => `${v} px (${((v / pleins) * 100).toFixed(3)} %)`;
	console.log(`${fam} : ${zones.length} zones, ${R.W} x ${R.H}, ${pleins} px pleins dans le rempli`);
	console.log(lignes.join('\n'));
	console.log(`  trous (plein dans le rempli, vide dans la pile) : ${pc(trous)}`);
	console.log(`  en trop (vide dans le rempli, plein dans la pile) : ${pc(enTrop)}`);
	console.log(`  chevauchements : ${pc(chevaucheFort)} a plus de 50 % d'opacite dans deux zones ; ${pc(chevauche)} en comptant les bords adoucis`);
	console.log(`  pixels dont la couleur s'ecarte du rempli (> 24 / 255) : ${pc(ecarts)} ; pire ecart ${pire.toFixed(0)}`);
	console.log(`  zones voisines : ${contact.size} paires se touchent ; de meme couleur : ${memes.length ? memes.map(([c, v]) => `${c} (${couleur[c.split('-')[0]]}, ${v} px de contact)`).join(', ') : 'aucune'}`);
	if (trous || enTrop || chevaucheFort) echec = true;
}
process.exit(echec ? 1 : 0);
