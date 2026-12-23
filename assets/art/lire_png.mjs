// Lecture des PNG livres, pour les controles par pixels. Aucune dependance.
import { readFileSync } from 'node:fs';
import { inflateSync } from 'node:zlib';

// Cette methode permet de decoder un PNG 8 bits RVBA non entrelace (ce que produit build.mjs) en pixels bruts.
export function lire(fichier) {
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
