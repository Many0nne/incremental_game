// L'interface peinte (#71) : la jauge d'encre en traînée de pinceau, la pièce, l'éclat « plein », le bouton des quêtes, et les
// petits accessoires de l'album (scotch, rond au feutre). Les images blanches et grises sont teintées par le jeu (ImageColor3) :
// le blanc prend la couleur de l'encre, le gris son ombre, l'encre noire reste noire.
import { dessin, document_, cadrage, rond, rng, f, TEINTE, ENCRE } from './style.mjs';

// Une teinte « à teindre » : aplat blanc, ombre grise, mine blanche
TEINTE.aTeindre = { base: '#ffffff', dark: '#8c8c8c', light: '#ffffff', pen: '#ffffff' };
TEINTE.or = { base: '#ffd633', dark: '#c98f00', light: '#fff3a3', pen: '#e6a800' };

// La traînée : un bout rond à gauche, où le pinceau s'est posé, des poils qui s'écartent à droite ; elle monte un peu en avançant.
const TRAINEE = 'M 12 44 C 3 26, 22 9, 54 12 C 98 15, 132 25, 182 20 C 240 14, 292 5, 342 9 C 364 11, 384 11, 400 7 L 420 9 L 403 17 L 416 22 L 399 28 L 422 33 L 401 39 L 411 46 L 392 51 ' +
	'C 350 53, 302 51, 252 59 C 200 67, 142 70, 98 65 C 62 62, 32 74, 17 61 C 10 57, 9 50, 12 44 Z';
// Haut et bas de la traînée le long de x (relevés sur le tracé), pour y poser des hachures et, dans le jeu, le bout de la peinture
export const PROFIL = [[30, 15, 67], [54, 12, 63], [98, 16, 65], [140, 21, 68], [182, 20, 66], [220, 16, 62], [252, 13, 59], [300, 9, 53], [342, 9, 52], [380, 10, 51]];
const W = 880, H = 180, MARGE = 16;
const REGLAGES = { marge: MARGE, tremble: 5, frequence: f(7 / W) };

// Cette methode permet de lire le haut et le bas de la traînée à une abscisse donnée, entre deux relevés.
function profil(x) {
	for (let i = 1; i < PROFIL.length; i++) {
		const a = PROFIL[i - 1], b = PROFIL[i];
		if (x <= b[0] || i === PROFIL.length - 1) {
			const t = Math.max(0, Math.min(1, (x - a[0]) / (b[0] - a[0])));
			return [a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t];
		}
	}
	return [PROFIL[0][1], PROFIL[0][2]];
}

// Cette methode permet de hachurer l'intérieur de la traînée au crayon : des traits penchés, jamais deux fois les mêmes.
function hachures() {
	const g = rng(52), lignes = [];
	for (let x = 34; x < 372; x += 15 + g() * 5) {
		const [haut, bas] = profil(x + 8);
		lignes.push({ d: `M ${f(x)} ${f(bas - 8 - g() * 5)} L ${f(x + 15 + g() * 4)} ${f(haut + 8 + g() * 6)}`, fin: true });
	}
	return lignes;
}

const trainee = (c, lignes = []) => ({ w: 424, h: 74, pen: c, pieces: [{ c, d: TRAINEE }], lignes });

// Cette methode permet de dessiner le papier de la jauge vide : la silhouette de la traînée en papier de cahier, avec son ombre.
function papier() {
	const def = trainee('aTeindre'), c = cadrage(def, W, H, MARGE), t = 8 / c.k;
	const corps = `<g filter="url(#wob)"><g transform="${c.tr}"><path d="${TRAINEE}" transform="translate(${f(7 / c.k)},${f(5 / c.k)})" fill="#b4bccf" stroke="#b4bccf" stroke-width="${f(t)}" stroke-linejoin="round"/>` +
		`<path d="${TRAINEE}" fill="#ffefc4" stroke="#ffefc4" stroke-width="${f(t * 0.6)}" stroke-linejoin="round"/></g></g>`;
	return document_(W, H, corps, REGLAGES);
}

// Cette methode permet de dessiner les reflets de la peinture fraîche, à poser par-dessus la traînée teintée (eux restent blancs).
function reflets() {
	const def = trainee('aTeindre'), c = cadrage(def, W, H, MARGE);
	const traits = ['M 30 30 C 46 22, 66 21, 88 25', 'M 104 27 C 112 27, 118 28, 124 29', 'M 262 21 C 290 16, 318 15, 340 16'];
	const corps = `<g filter="url(#wob)"><g transform="${c.tr}" fill="none" stroke="#fff" stroke-linecap="round" opacity=".9">` +
		traits.map((d, i) => `<path d="${d}" stroke-width="${i === 0 ? 4.2 : 3}"/>`).join('') + `</g></g>`;
	return document_(W, H, corps, REGLAGES);
}

// Cette methode permet de dessiner le bout de la peinture : plein à gauche (il recouvre la coupe), effiloché à droite comme des poils,
// avec quelques poils secs qui filent plus loin. Image de 320 x 160 px : le jeu la met à la hauteur de la traînée à cet endroit.
function bout() {
	const g = rng(77);
	let d = 'M 0 6 L 64 4';
	const n = 9;
	for (let i = 1; i <= n; i++) d += ` L ${f(i % 2 ? 122 + g() * 62 : 62 + g() * 26)} ${f(4 + (152 * i) / n)}`;
	d += ' L 0 154 Z';
	let poils = '';
	for (let i = 0; i < 5; i++) {
		const y = 22 + i * 28 + g() * 8, x = 120 + g() * 34;
		poils += `<path d="M ${f(x)} ${f(y)} L ${f(x + 50 + g() * 110)} ${f(y - 3 + g() * 4)}" stroke="#fff" stroke-width="${f(4 + g() * 5)}" stroke-linecap="round" opacity="${f(0.8 + g() * 0.2)}"/>`;
	}
	return document_(320, 160, `<g filter="url(#wobDoux)"><path d="${d}" fill="#fff" stroke-linejoin="round"/>${poils}</g>`, { tremble: 4 });
}

// Cette methode permet de dessiner les coulures et les gouttes du réservoir plein, au même cadrage que la traînée (image plus haute).
function coulures() {
	const def = trainee('aTeindre'), c = cadrage(def, W, H, MARGE);
	const goutte = ([x, y, l, w]) => {
		const d = `M ${x - w / 2} ${y} L ${x - w / 2} ${y + l - w * 0.6} C ${f(x - w * 0.8)} ${f(y + l + w * 0.5)}, ${f(x + w * 0.8)} ${f(y + l + w * 0.5)}, ${x + w / 2} ${y + l - w * 0.6} L ${x + w / 2} ${y} Z`;
		return `<path d="${d}" fill="#fff" stroke="${ENCRE}" stroke-width="3.4" stroke-linejoin="round"/><path d="M ${f(x + w * 0.2)} ${y + 6} L ${f(x + w * 0.2)} ${f(y + l - w * 0.8)}" stroke="#8c8c8c" stroke-width="${f(w * 0.22)}" stroke-linecap="round" opacity=".6"/>`;
	};
	const points = [[404, -1, 6], [417, 58, 5], [429, 21, 3.5], [-3, 15, 4.5]].map(([x, y, r]) => `<path d="${rond(x, y, r)}" fill="#fff" stroke="${ENCRE}" stroke-width="3.2"/>`).join('');
	const corps = `<g filter="url(#wobDoux)"><g transform="${c.tr}">` +
		[[58, 56, 46, 14], [84, 58, 22, 9], [196, 56, 32, 12], [224, 54, 16, 8], [322, 44, 54, 14], [350, 43, 24, 9]].map(goutte).join('') + points + `</g></g>`;
	return document_(W, 260, corps, { tremble: 4 });
}

// Cette methode permet de dessiner l'éclat jaune sur lequel le jeu écrit « FULL! » : une étoile cernée d'encre, bord blanc d'autocollant.
function eclat() {
	const EW = 260, EH = 160, g = rng(4), n = 10;
	let d = '';
	for (let i = 0; i < n * 2; i++) {
		const a = -Math.PI / 2 + (i / (n * 2)) * Math.PI * 2 + (g() - 0.5) * 0.1, k = (i % 2 ? 0.72 : 1) * (1 + (g() - 0.5) * 0.12);
		d += `${i ? ' L' : 'M'} ${f(EW / 2 + Math.cos(a) * (EW / 2 - 18) * k)} ${f(EH / 2 + Math.sin(a) * (EH / 2 - 18) * k)}`;
	}
	d += ' Z';
	return document_(EW, EH, `<g filter="url(#wobDoux)" stroke-linejoin="round"><path d="${d}" fill="#a9b1c6" stroke="#a9b1c6" stroke-width="30"/><path d="${d}" fill="#fff" stroke="#fff" stroke-width="25"/>` +
		`<path d="${d}" fill="#ffd633" stroke="${ENCRE}" stroke-width="10"/></g>`, { tremble: 4 });
}

const PIECE = {
	w: 100, h: 100, pen: 'jaune',
	pieces: [{ c: 'or', d: rond(50, 50, 44) }],
	lignes: [{ d: 'M 63 37 C 52 27, 34 36, 34 50 C 34 64, 52 73, 63 63' }],
	reflets: [[30, 30, 4, 10, 40]],
};

// Cette methode permet de dessiner le bouton des quêtes : une feuille punaisée, deux lignes à cocher dont la première l'est.
function quetes() {
	const T = TEINTE;
	const ligne = (y, coche) => `<path d="M 34 ${y} L 54 ${y - 1} L 55 ${y + 19} L 35 ${y + 20} Z" fill="#fff" stroke="${ENCRE}" stroke-width="6"/><path d="M 66 ${y + 10} L 96 ${y + 8}" stroke="${ENCRE}" stroke-width="7"/>` +
		(coche ? `<path d="M 36 ${y + 8} C 40 ${y + 12}, 43 ${y + 17}, 45 ${y + 22} C 50 ${y + 8}, 58 ${y - 4}, 68 ${y - 12}" fill="none" stroke="${ENCRE}" stroke-width="13"/><path d="M 36 ${y + 8} C 40 ${y + 12}, 43 ${y + 17}, 45 ${y + 22} C 50 ${y + 8}, 58 ${y - 4}, 68 ${y - 12}" fill="none" stroke="${T.vert.base}" stroke-width="7"/>` : '');
	return document_(128, 128, `<g filter="url(#wobDoux)" stroke-linejoin="round" stroke-linecap="round">` +
		`<path d="M 22 24 L 108 18 L 112 112 L 26 116 Z" fill="#fff" stroke="#fff" stroke-width="20"/><path d="M 26 29 L 112 23 L 116 117 L 30 121 Z" fill="#b4bccf"/>` +
		`<path d="M 22 24 L 108 18 L 112 112 L 26 116 Z" fill="#ffefc4" stroke="${ENCRE}" stroke-width="9"/>${ligne(44, true)}${ligne(78, false)}` +
		`<circle cx="66" cy="20" r="11" fill="${T.rouge.base}" stroke="${ENCRE}" stroke-width="6"/><circle cx="62" cy="16" r="3" fill="#fff" opacity=".8"/></g>`, { tremble: 5 });
}

// Cette methode permet de dessiner un bout de scotch, blanc translucide : le jeu le teinte (jaune pâle sur l'album, jaune vif pour l'équipe).
function scotch() {
	const dents = (x, sens) => { let d = ''; for (let i = 0; i <= 5; i++) d += ` L ${f(x + (i % 2 ? sens * 5 : 0))} ${f(8 + (48 * i) / 5)}`; return d; };
	const d = `M 8 8 L 152 8${dents(152, 1)} L 8 56${dents(8, -1).split(' L ').reverse().join(' L ').replace(/ L $/, '')} Z`;
	return `<svg xmlns="http://www.w3.org/2000/svg" width="160" height="64" viewBox="0 0 160 64"><path d="${d}" fill="#fff" opacity=".86"/><path d="${d}" fill="none" stroke="#8c8c8c" stroke-width="1.6" opacity=".5"/>` +
		`<rect x="12" y="17" width="136" height="8" fill="#fff" opacity=".7"/></svg>\n`;
}

// Cette methode permet de dessiner le rond au feutre qui entoure le gribouillis choisi : deux tours, blanc, que le jeu teinte en rouge.
function entoure() {
	const d = 'M 30 132 C 26 58, 96 22, 150 30 C 214 40, 238 92, 228 142 C 216 204, 150 236, 96 226 C 46 216, 24 172, 30 122 C 38 60, 100 26, 156 36 C 196 44, 222 70, 232 104';
	return document_(256, 256, `<g filter="url(#wobDoux)"><path d="${d}" fill="none" stroke="#fff" stroke-width="11" stroke-linecap="round" stroke-linejoin="round"/></g>`, { tremble: 5 });
}

// Cette methode permet de lister les images de l'interface peinte.
export function images() {
	const image = (nom, w, h, svg, usage, meta = {}) => ({ groupe: 'interface', nom, W: w, H: h, svg, meta: { usage, ...meta } });
	const reperes = { profil: PROFIL, marge: MARGE / 2, unite: 2 };
	return [
		image('jauge_papier', W, H, papier(), 'jauge d\'encre vide : la traînée en papier de cahier', { reperes }),
		image('jauge_crayon', W, H, dessin(trainee('aTeindre', hachures()), 'trait', W, H, REGLAGES), 'contour et hachures au crayon de la jauge vide, blancs : à teindre de la couleur de l\'encre'),
		image('jauge_peinture', W, H, dessin(trainee('aTeindre'), 'rempli', W, H, REGLAGES), 'la traînée peinte, blanche et grise : à teindre, et à découper selon l\'encre'),
		image('jauge_reflets', W, H, reflets(), 'reflets blancs de la peinture, par-dessus la traînée teintée, découpés avec elle'),
		image('jauge_bout', 320, 160, bout(), 'bout effiloché de la peinture, blanc : à teindre et à poser sur la coupe (son quart gauche la recouvre), haut comme la traînée à cet endroit'),
		image('jauge_coulures', W, 260, coulures(), 'coulures et gouttes du réservoir plein, au cadrage de la traînée (mêmes largeur et coin haut gauche) : à teindre, sous la traînée'),
		image('eclat', 260, 160, eclat(), 'éclat jaune sur lequel le jeu écrit « FULL! »'),
		image('piece', 128, 128, dessin(PIECE, 'rempli', 128, 128, { marge: 8, tremble: 5, frequence: f(7 / 128) }), 'pièce du compteur'),
		image('quetes', 128, 128, quetes(), 'bouton qui ouvre les quêtes'),
		image('scotch', 160, 64, scotch(), 'bout de scotch blanc translucide, à teindre'),
		image('entoure', 256, 256, entoure(), 'rond au feutre autour du gribouillis choisi, blanc : à teindre en rouge'),
	];
}
