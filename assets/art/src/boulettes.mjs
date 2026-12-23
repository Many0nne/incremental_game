// Les boulettes de papier (froissee, a moitie ouverte, scotchee) et le distributeur qui les vend.
// Boulettes : autocollants 512 x 512, sol au bas de l'image, comme les gribouillis qui en sortent.
// Distributeur : un decor a colorier (silhouette de papier au trait, version en couleur), pied au bas de l'image.
import { autocollant, dessin, cadrage, rond, rng, f, ENCRE, TEINTE } from './style.mjs';
import { encre, oeil } from './gribouillis.mjs';
import { ECH, trait } from './collection.mjs';

const W = 512, H = 512;
const PAPIER = '#fffdf5', OMBRE = '#dfe5f0', PLI = '#8a93ad', LIGNE = '#7fb4e6', RUBAN = '#f7e7a8';
const poly = (pts) => 'M ' + pts.map((p) => `${p[0]} ${p[1]}`).join(' L ') + ' Z';
const aplat = (pts, col) => `<path d="${poly(pts)}" fill="${col}"/>`;
const plis = (d, w = 4) => `<path d="${d}" fill="none" stroke="${PLI}" stroke-width="${w}"/>`;

// Cette methode permet de composer une boulette dans un de ses trois etats ; « rendu » dessine l'image ou un bord de rarete.
function boulette(etat, rendu = autocollant) {
	const C = [];
	if (etat === 'ouverte') {
		// elle se deplie : deux pans de feuille se relevent, et quelque chose regarde du fond
		const PAN_G = poly([[150, 330], [84, 232], [176, 176], [240, 300]]), PAN_D = poly([[364, 330], [440, 238], [352, 168], [276, 300]]);
		const FOND = poly([[162, 318], [256, 268], [352, 318], [336, 372], [178, 372]]);
		const BAS = [[132, 330], [196, 316], [256, 334], [320, 314], [380, 330], [390, 384], [360, 436], [308, 464], [256, 474], [200, 464], [150, 430], [124, 380]];
		C.push({
			plein: [PAN_G, PAN_D],
			art: `<path d="${PAN_G}" fill="${PAPIER}"/><path d="${PAN_D}" fill="${PAPIER}"/>` + aplat([[84, 232], [176, 176], [150, 250]], OMBRE) + aplat([[440, 238], [352, 168], [372, 250]], OMBRE) +
				`<g fill="none" stroke="${LIGNE}" stroke-width="3" opacity=".8"><path d="M 112 240 L 200 196"/><path d="M 130 268 L 214 224"/><path d="M 150 296 L 228 256"/><path d="M 312 226 L 404 250"/><path d="M 300 256 L 386 278"/></g>` +
				plis('M 150 250 L 240 300 M 372 250 L 276 300') + encre(PAN_G) + encre(PAN_D),
		});
		C.push({ plein: [FOND], art: `<path d="${FOND}" fill="${ENCRE}" stroke="${ENCRE}" stroke-width="7.5"/>` + oeil(226, 312, 19, 230, 316, 8) + oeil(288, 312, 19, 292, 316, 8) });
		C.push({
			plein: [poly(BAS)],
			art: `<path d="${poly(BAS)}" fill="${PAPIER}"/>` + aplat([[196, 316], [256, 334], [236, 400], [170, 382]], OMBRE) + aplat([[320, 314], [380, 330], [390, 384], [330, 392]], '#eef1f7') + aplat([[236, 400], [308, 464], [256, 474], [200, 464]], OMBRE) +
				plis('M 256 334 L 236 400 L 170 382 L 132 330 M 236 400 L 330 392 L 320 314 M 330 392 L 360 436 M 236 400 L 200 464 M 170 382 L 150 430') + encre(poly(BAS)),
		});
		C.push(trait('M 256 150 l 0 -34', 8), trait('M 190 138 l -14 -30', 8), trait('M 322 136 l 14 -30', 8), trait('M 70 190 l -26 -14', 8), trait('M 452 196 l 26 -14', 8));
	} else {
		// froissee : une boule a facettes, les lignes du cahier qui depassent encore par endroits
		const TOUR = [[150, 300], [176, 236], [232, 206], [290, 214], [344, 232], [378, 286], [388, 344], [366, 410], [318, 452], [262, 472], [204, 462], [152, 424], [128, 362]];
		const BOULE = poly(TOUR);
		C.push({
			plein: [BOULE],
			art: `<path d="${BOULE}" fill="${PAPIER}"/>` + aplat([[250, 280], [300, 350], [190, 340]], OMBRE) + aplat([[300, 350], [388, 344], [366, 410]], OMBRE) + aplat([[190, 340], [204, 462], [152, 424], [128, 362]], OMBRE) +
				aplat([[232, 206], [290, 214], [250, 280]], '#eef1f7') + aplat([[300, 350], [318, 452], [262, 472]], '#eef1f7') +
				`<g fill="none" stroke="${LIGNE}" stroke-width="3" opacity=".8"><path d="M 268 286 L 372 262"/><path d="M 280 308 L 380 288"/><path d="M 292 330 L 384 316"/><path d="M 150 300 L 232 268"/></g>` +
				`<path d="M 330 244 L 348 300" fill="none" stroke="#ff7a93" stroke-width="3"/>` +
				plis('M 232 206 L 250 280 L 176 236 M 250 280 L 344 232 M 250 280 L 300 350 L 388 344 M 300 350 L 262 472 M 250 280 L 190 340 L 128 362 M 190 340 L 204 462 M 300 350 L 366 410 M 190 340 L 300 350 M 300 350 L 318 452') +
				encre(BOULE),
		});
		if (etat === 'scotchee') {
			// deux bouts de ruban adhesif en croix, aux bords dentes : c'est un cadeau, on ne l'ouvre pas par hasard
			const BOUT = 'M 0 -19 L 212 -19 L 204 -9 L 212 0 L 204 9 L 212 19 L 0 19 L 8 9 L 0 0 L 8 -9 Z';
			for (const [x, y, rot] of [[136, 290, 22], [182, 466, -46]]) {
				C.push({ tr: `translate(${x},${y}) rotate(${rot})`, plein: [BOUT],
					art: `<path d="${BOUT}" fill="${RUBAN}" opacity=".93"/><path d="M 14 -8 L 196 -8" stroke="#fff" stroke-width="5" opacity=".7" fill="none"/>` + encre(BOUT, 5) });
			}
		}
	}
	return rendu(W, H, C, ECH(0.9));
}

export const ETATS = [
	{ nom: 'froissee', quand: 'la boulette telle qu\'on l\'achète' },
	{ nom: 'ouverte', quand: 'à moitié ouverte, juste avant que le gribouillis saute dehors' },
	{ nom: 'scotchee', quand: 'la boulette offerte, qui donne toujours un nouveau gribouillis' },
];
export { boulette };

// --- le distributeur -------------------------------------------------------------------------------------------------
// Cette methode permet de tracer une petite boulette froissee (un polygone irregulier), pour remplir le globe.
function balle(x, y, r, seed) {
	const g = rng(seed), pts = [];
	for (let i = 0; i < 9; i++) {
		const a = (i / 9) * Math.PI * 2 + (g() - 0.5) * 0.3, k = r * (0.82 + g() * 0.3);
		pts.push([f(x + Math.cos(a) * k), f(y + Math.sin(a) * k)]);
	}
	return poly(pts);
}
const BALLES = [[104, 150, 22], [146, 162, 24], [192, 152, 22], [124, 116, 21], [170, 118, 23], [212, 118, 18], [90, 112, 17], [148, 84, 20]];
export const PASTILLES = Array.from({ length: 12 }, (_, i) => [f(65.3 + 15.4 * i), 203]);
export const PANNEAU = [68, 236, 100, 64];
const DISTRIBUTEUR = {
	w: 300, h: 392, pen: 'rouge', ancreBas: true,
	pieces: [
		{ d: 'M 122 32 C 122 12, 178 12, 178 32 L 186 46 L 114 46 Z', c: 'rouge', pen: 'rouge' },
		{ d: rond(150, 118, 92), c: 'bleuClair', pen: 'bleu' },
		...BALLES.map(([x, y, r], i) => ({ d: balle(x, y, r, 110 + i), c: 'blanc', pen: 'bleu', fin: true })),
		{ d: 'M 58 186 L 242 186 L 250 220 L 50 220 Z', c: 'jaune', pen: 'jaune' },
		...PASTILLES.map(([x, y]) => ({ d: rond(x, y, 5.5), c: 'blanc', pen: 'jaune', plat: true, fin: true })),
		{ d: 'M 62 218 L 238 218 C 246 218, 250 224, 250 232 L 250 352 L 50 352 L 50 232 C 50 224, 54 218, 62 218 Z', c: 'rouge', pen: 'rouge' },
		{ d: `M ${PANNEAU[0]} ${PANNEAU[1]} L ${PANNEAU[0] + PANNEAU[2]} ${PANNEAU[1]} L ${PANNEAU[0] + PANNEAU[2]} ${PANNEAU[1] + PANNEAU[3]} L ${PANNEAU[0]} ${PANNEAU[1] + PANNEAU[3]} Z`, c: 'blanc', pen: 'bleu', fin: true },
		{ d: rond(210, 270, 25), c: 'acier', pen: 'bleu' },
		{ d: 'M 188 264 L 232 264 L 232 276 L 188 276 Z', c: 'jaune', pen: 'jaune', fin: true },
		{ d: 'M 104 314 L 196 314 L 196 352 L 104 352 Z', c: 'encre', pen: 'bleu', plat: true },
		{ d: balle(150, 340, 17, 131), c: 'blanc', pen: 'bleu', fin: true },
		{ d: 'M 40 350 L 260 350 L 272 388 L 28 388 Z', c: 'acier', pen: 'bleu' },
	],
	lignes: [
		{ d: 'M 190 234 L 230 234', pen: 'bleu' }, { d: 'M 66 322 l 16 10 l -16 10', pen: 'jaune', fin: true }, { d: 'M 234 322 l -16 10 l 16 10', pen: 'jaune', fin: true },
		{ d: 'M 96 60 C 76 80, 68 106, 72 132', pen: 'bleu', clair: true, fin: true },
		{ d: 'M 100 148 l 10 8 M 140 156 l 12 10 l 6 -12 M 188 146 l 8 12 M 122 110 l 8 10 M 166 112 l 10 10 l 4 -10 M 146 80 l 6 8', pen: 'bleu', fin: true },
		{ d: 'M 146 336 l 8 8', pen: 'bleu', fin: true }, { d: 'M 44 370 L 256 370', pen: 'bleu', fin: true },
		{ d: 'M 264 150 l 16 -8 M 268 176 l 18 2 M 36 150 l -16 -8 M 32 176 l -18 2', pen: 'rouge', fin: true },
	],
	reflets: [[98, 84, 7, 26, 28], [150, 22, 16, 3, 0]],
};
const DW = 640, DH = 800, DMARGE = 30;

// Cette methode permet de lister les images : les trois boulettes, puis le distributeur en trait et en rempli. Le manifeste
// porte, en pixels de l'image, ce que le jeu doit savoir placer : le panneau vierge des chances et les 12 pastilles.
export function images() {
	const out = ETATS.map((e) => ({ groupe: 'boulettes', nom: `boulette_${e.nom}`, W, H, svg: boulette(e.nom), studs: [3, 3], famille: 'boulette', pose: e.nom, meta: { quand: e.quand } }));
	const c = cadrage(DISTRIBUTEUR, DW, DH, DMARGE);
	const px = (x, y) => [Math.round(c.tx + x * c.k), Math.round(c.ty + y * c.k)];
	const reperes = {
		panneau: [...px(PANNEAU[0], PANNEAU[1]), Math.round(PANNEAU[2] * c.k), Math.round(PANNEAU[3] * c.k)],
		pastilles: PASTILLES.map(([x, y]) => px(x, y)), rayonPastille: Math.round(5.5 * c.k),
	};
	for (const version of ['trait', 'rempli']) {
		out.push({
			groupe: 'decor', nom: `distributeur_${version}`, W: DW, H: DH, studs: [8, 10], famille: 'distributeur', version, meta: { reperes },
			svg: dessin(DISTRIBUTEUR, version, DW, DH, { marge: DMARGE, papier: version === 'trait', trait: 9, contour: 12 }),
		});
	}
	return out;
}
