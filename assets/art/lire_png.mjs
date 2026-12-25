// Lecture des PNG livres, pour les controles par pixels. Aucune dependance.
import { readFileSync } from 'node:fs';
import { inflateSync } from 'node:zlib';

// Cette methode permet de decoder un PNG 8 bits non entrelace en pixels bruts RVBA : ce que produit build.mjs, en RVBA, ou en RVB pour une image opaque.
export function lire(fichier) {
	const b = readFileSync(fichier);
	let p = 8, W = 0, H = 0, n = 4;
	const morceaux = [];
	while (p < b.length) {
		const long = b.readUInt32BE(p), type = b.toString('latin1', p + 4, p + 8);
		if (type === 'IHDR') {
			W = b.readUInt32BE(p + 8); H = b.readUInt32BE(p + 12); n = b[p + 17] === 2 ? 3 : 4;
			if (b[p + 16] !== 8 || ![2, 6].includes(b[p + 17]) || b[p + 20] !== 0) throw new Error(`${fichier} : PNG attendu en 8 bits RVBA ou RVB non entrelace`);
		} else if (type === 'IDAT') morceaux.push(b.subarray(p + 8, p + 8 + long));
		p += 12 + long;
	}
	const brut = inflateSync(Buffer.concat(morceaux)), pas = W * n, px = new Uint8Array(W * H * n);
	for (let y = 0; y < H; y++) {
		const filtre = brut[y * (pas + 1)], src = y * (pas + 1) + 1, dst = y * pas;
		for (let i = 0; i < pas; i++) {
			const a = i >= n ? px[dst + i - n] : 0, h = y ? px[dst - pas + i] : 0, c = i >= n && y ? px[dst - pas + i - n] : 0;
			let v = brut[src + i];
			if (filtre === 1) v += a;
			else if (filtre === 2) v += h;
			else if (filtre === 3) v += (a + h) >> 1;
			else if (filtre === 4) { const q = a + h - c, pa = Math.abs(q - a), pb = Math.abs(q - h), pc = Math.abs(q - c); v += pa <= pb && pa <= pc ? a : pb <= pc ? h : c; }
			px[dst + i] = v & 255;
		}
	}
	if (n === 4) return { W, H, px };
	const rvba = new Uint8Array(W * H * 4).fill(255);
	for (let i = 0; i < W * H; i++) for (let v = 0; v < 3; v++) rvba[i * 4 + v] = px[i * 3 + v];
	return { W, H, px: rvba };
}
