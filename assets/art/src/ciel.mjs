// Le ciel des zones, en skybox : de jour, le bleu pale de la vue d'ambiance, plus clair a l'horizon. Un autre ciel = une ligne dans `images`, `etoiles` comprises.
// Les couleurs ne dependent que de la hauteur au-dessus de l'horizon : les six faces se raccordent sans couture, et un seul cote sert aux quatre.
import { deflateSync } from 'node:zlib';
import { rng } from './style.mjs';

const COTE = 512;
// `courbe` : a quelle vitesse on quitte la couleur de l'horizon en montant.
// Bien plus vives que la vue d'ambiance (#a9d8f5) : Roblox ecrase les teintes claires (mesure dans Studio : 202 donne 199, 232 donne 214, 249 donne 221),
// un bleu pale y devient gris. A 20 degres de hauteur, ces couleurs devraient donner environ 155, 201, 223
const JOUR = { zenith: [110, 180, 255], horizon: [196, 228, 255], sol: [186, 218, 244], courbe: 0.5 };
// La fete : indigo, jamais noir, plus clair a l'horizon pour que les collines s'en detachent
const NUIT = { zenith: [25, 19, 78], horizon: [80, 63, 162], sol: [44, 33, 86], courbe: 0.75 };

// Cette methode permet de calculer la somme de controle d'un bloc PNG.
const TABLE = Array.from({ length: 256 }, (_, n) => { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; return c >>> 0; });
const crc = (b) => { let c = 0xffffffff; for (const o of b) c = TABLE[(c ^ o) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };

// Cette methode permet d'ecrire un PNG opaque a partir d'une couleur par pixel.
function png(peindre) {
	const brut = Buffer.alloc(COTE * (COTE * 3 + 1));
	for (let j = 0; j < COTE; j++) for (let i = 0; i < COTE; i++) {
		const c = peindre(i, j);
		for (let k = 0; k < 3; k++) brut[j * (COTE * 3 + 1) + 1 + i * 3 + k] = Math.max(0, Math.min(255, Math.round(c[k])));
	}
	const bloc = (nom, corps) => {
		const tete = Buffer.alloc(8), fin = Buffer.alloc(4), type = Buffer.from(nom);
		tete.writeUInt32BE(corps.length); type.copy(tete, 4);
		fin.writeUInt32BE(crc(Buffer.concat([type, corps])));
		return Buffer.concat([tete, corps, fin]);
	};
	const ihdr = Buffer.alloc(13);
	ihdr.writeUInt32BE(COTE); ihdr.writeUInt32BE(COTE, 4); ihdr.set([8, 2, 0, 0, 0], 8);
	return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), bloc('IHDR', ihdr), bloc('IDAT', deflateSync(brut)), bloc('IEND', Buffer.alloc(0))]).toString('base64');
}

// Cette methode permet de peindre une face du ciel : `face` vaut cote, haut ou bas ; `etoiles` : combien en semer.
function face(teintes, quoi, etoiles, graine) {
	const de = rng(graine);
	const astres = Array.from({ length: etoiles }, () => [de() * COTE, de() * COTE * (quoi === 'cote' ? 0.47 : 1), 0.35 + de() * 0.6]);
	const base = png((i, j) => {
		const u = (i + 0.5) / COTE * 2 - 1, v = 1 - (j + 0.5) / COTE * 2;
		const haut = quoi === 'cote' ? Math.atan(v / Math.hypot(1, u)) : (quoi === 'haut' ? 1 : -1) * Math.atan(1 / Math.max(Math.hypot(u, v), 1e-6));
		const t = Math.min(1, Math.abs(haut) / (Math.PI / 2)) ** teintes.courbe;
		const but = haut >= 0 ? teintes.zenith : teintes.sol;
		// Un grain d'un demi-ton : sans lui, un degrade aussi doux fait des marches
		const grain = ((i * 7 + j * 13) % 5) / 5 - 0.4;
		return teintes.horizon.map((c, k) => c + (but[k] - c) * (haut >= 0 ? t : Math.min(1, t * 6)) + grain);
	});
	const points = astres.map(([x, y, r]) => `<circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="${r.toFixed(1)}" fill="#ffe9a8" fill-opacity="0.85"/>`).join('');
	return `<svg xmlns="http://www.w3.org/2000/svg" width="${COTE}" height="${COTE}" viewBox="0 0 ${COTE} ${COTE}"><image width="${COTE}" height="${COTE}" href="data:image/png;base64,${base}"/>${points}</svg>`;
}

// Cette methode permet de lister les trois images du ciel.
export function images() {
	return [['jour', JOUR, 0], ['nuit', NUIT, 90]].flatMap(([nom, teintes, etoiles], n) => ['cote', 'haut', 'bas'].map((quoi, k) => ({
		groupe: 'ciel', nom: `${nom}_${quoi}`, W: COTE, H: COTE, svg: face(teintes, quoi, quoi === 'bas' ? 0 : etoiles, 31 + n * 7 + k), opaque: true,
		meta: { usage: 'ciel', note: quoi === 'cote' ? 'sert aux quatre cotes de la skybox' : undefined },
	})));
}
