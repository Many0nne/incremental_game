// Fonds des maquettes : de vraies captures du jeu, recadrees a la taille de l'ecran vise, dont l'ancienne interface est
// effacee. Chaque rectangle efface est comble en prolongeant ses bords (de haut en bas « v », ou de gauche a droite « h »).
// Usage : node assets/art/maquettes/fonds.mjs
import { join } from 'node:path';
import { briefs, url, ouvrir } from './outils.mjs';

const B = briefs();
// source : capture ; prise : [x, y, largeur, hauteur] recopies dans l'ecran ; trous : rectangles de l'ecran a combler
export const FONDS = {
	pc: {
		W: 1280, H: 720, source: join(B, 'carte', 'apres', '05_page_sud.jpg'), prise: [348, 0, 1218, 685],
		trous: [[334, 73, 612, 72, 'v'], [470, 572, 340, 66, 'h']],
	},
	tel: {
		W: 839, H: 378, source: join(B, 'lot-5', 'a06_page_silo.jpg'), prise: [0, 0, 839, 378],
		trous: [[262, 4, 534, 54, 'v'], [50, 60, 96, 54, 'h'], [50, 128, 68, 68, 'h'], [258, 100, 118, 86, 'h'], [578, 240, 106, 106, 'h']],
	},
	// le carnet se montre sur un jeu assombri : la capture brute suffit, l'ancienne interface est sous le voile
	pcBrut: { W: 1280, H: 720, source: join(B, 'carte', 'apres', '05_page_sud.jpg'), prise: [348, 0, 1218, 685], trous: [[330, 70, 620, 80, 'v'], [470, 572, 340, 66, 'h']] },
};

// Cette methode permet d'ecrire la page qui recadre une capture et comble ses trous dans un canevas.
function page(f) {
	return `<!doctype html><html><body style="margin:0;background:#000"><canvas id="c" width="${f.W}" height="${f.H}"></canvas><script>
window.pret = (async () => {
	const im = new Image(); im.src = ${JSON.stringify(url(f.source))}; await im.decode();
	const c = document.getElementById('c'), x = c.getContext('2d');
	x.imageSmoothingQuality = 'high';
	x.drawImage(im, ${f.prise.join(',')}, 0, 0, ${f.W}, ${f.H});
	const trous = ${JSON.stringify(f.trous)};
	for (const [tx, ty, tw, th, sens] of trous) {
		const d = x.getImageData(tx - 4, ty - 4, tw + 8, th + 8), p = d.data, W = tw + 8, H = th + 8;
		const px = (i, j) => { const o = (j * W + i) * 4; return [p[o], p[o + 1], p[o + 2]]; };
		// bord : moyenne de 3 pixels hors du trou, pour ne pas prolonger le grain du JPEG
		const moy = (pts) => [0, 1, 2].map((k) => pts.reduce((s, q) => s + q[k], 0) / pts.length);
		for (let j = 4; j < H - 4; j++) for (let i = 4; i < W - 4; i++) {
			let a, b, t;
			if (sens === 'v') { a = moy([px(i, 0), px(i, 1), px(i, 2)]); b = moy([px(i, H - 1), px(i, H - 2), px(i, H - 3)]); t = (j - 3) / (H - 7); }
			else { a = moy([px(0, j), px(1, j), px(2, j)]); b = moy([px(W - 1, j), px(W - 2, j), px(W - 3, j)]); t = (i - 3) / (W - 7); }
			t = t * t * (3 - 2 * t);
			const o = (j * W + i) * 4;
			for (let k = 0; k < 3; k++) p[o + k] = a[k] + (b[k] - a[k]) * t;
		}
		x.putImageData(d, tx - 4, ty - 4);
	}
})();
</script></body></html>`;
}

if (process.argv[1] && process.argv[1].endsWith('fonds.mjs')) {
	const S = await ouvrir();
	try {
		for (const [nom, f] of Object.entries(FONDS)) if (nom !== 'pcBrut') await S.photographier(page(f), `fonds/${nom}.png`, f.W, f.H);
	} finally {
		await S.fermer();
	}
}
