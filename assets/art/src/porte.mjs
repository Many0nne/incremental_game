// La porte de zone : une arche dessinee qui regarde passer les joueurs (son corps prend la couleur de la zone), une vitre
// hachuree au crayon, transparente, au meme cadrage, et les dix chiffres au gros feutre, separes, que le jeu pose dessus.
import { document_, cadrage, rond, f, TEINTE } from './style.mjs';
import { rect, poly, paire, versPixels, feutreBlanc } from './monde_kit.mjs';

const W = 940, H = 1024, MARGE = 18;
const OUVERTURE = 'M 104 444 L 104 214 C 104 116, 336 116, 336 214 L 336 444 Z';
const ARCHE = {
	w: 440, h: 480, ancreBas: true,
	pieces: [
		{ d: 'M 30 444 L 30 206 C 30 52, 410 52, 410 206 L 410 444 L 336 444 L 336 214 C 336 116, 104 116, 104 214 L 104 444 Z', c: 'blanc', t: true },
		{ d: rect(16, 438, 102, 38, 6), c: 'acier' }, { d: rect(322, 438, 102, 38, 6), c: 'acier' },
		// la clef de voute a deux yeux : elle regarde en bas qui arrive
		{ d: poly([172, 56], [268, 56], [280, 150], [160, 150]), c: 'creme' },
		...[[67, 250], [67, 404], [373, 250], [373, 404]].map(([x, y]) => ({ d: rond(x, y, 9), c: 'acier', fin: true })),
	],
	lignes: [
		{ d: 'M 34 328 L 100 328 M 340 328 L 406 328', fin: true },
		{ d: 'M 62 150 L 116 184 M 378 150 L 324 184', fin: true },
		{ d: 'M 180 76 L 212 86 M 260 76 L 228 86' },
		{ d: 'M 52 214 C 54 140, 100 96, 150 84', clair: true, fin: true },
		{ d: 'M 28 458 l 78 0 M 334 458 l 78 0', fin: true },
	],
	yeux: [{ x: 200, y: 112, r: 17 }, { x: 240, y: 112, r: 17 }],
	pupilles: [{ x: 203, y: 120, r: 8 }, { x: 237, y: 120, r: 8 }],
};

// Cette methode permet de rendre la vitre : un voile bleu pale et des hachures au crayon, a travers lesquels on voit la zone.
function vitre() {
	const c = cadrage(ARCHE, W, H, MARGE);
	let hachures = '';
	for (let i = 0, x = -260; x < 360; x += 24, i++) hachures += `M ${x + 330} ${i % 2 ? 130 : 112} L ${x} ${i % 2 ? 452 : 470} `;
	const corps = `<clipPath id="vitre"><path d="${OUVERTURE}"/></clipPath>` +
		`<g filter="url(#wob)"><g transform="${c.tr}"><path d="${OUVERTURE}" fill="${TEINTE.bleuClair.base}" opacity=".34"/></g></g>` +
		`<g filter="url(#crayon)" opacity=".8"><g transform="${c.tr}"><g clip-path="url(#vitre)"><path d="${hachures}" fill="none" stroke="${TEINTE.bleu.pen}" stroke-width="5" stroke-linecap="round"/></g></g></g>` +
		`<g filter="url(#wob)" opacity=".85"><g transform="${c.tr}"><path d="M 132 250 L 172 190 M 136 290 L 160 254" fill="none" stroke="#fff" stroke-width="9" stroke-linecap="round"/></g></g>`;
	return document_(W, H, corps);
}

// les dix chiffres, traces d'un seul geste dans une boite de 200 x 320
const CHIFFRES = [
	[rond(100, 160, 56, 106)],
	['M 60 108 L 110 52 L 110 268'],
	['M 46 110 C 46 30, 156 30, 154 108 C 152 162, 62 208, 46 266 L 158 266'],
	['M 48 72 C 80 36, 152 44, 150 100 C 150 138, 112 152, 90 154 C 122 156, 160 172, 158 212 C 156 276, 76 284, 44 244'],
	['M 128 268 L 128 52 L 42 204 L 164 204'],
	['M 150 54 L 64 54 L 54 150 C 82 126, 156 136, 156 200 C 156 280, 70 282, 44 240'],
	['M 142 60 C 100 44, 50 100, 48 190 C 48 284, 154 284, 154 204 C 154 140, 70 138, 50 196'],
	['M 44 54 L 158 54 L 88 268'],
	[rond(100, 104, 42, 50), rond(100, 212, 52, 54)],
	['M 58 260 C 100 276, 150 220, 152 130 C 152 36, 46 36, 46 116 C 46 180, 130 182, 150 124'],
];

// Cette methode permet de lister les images de la porte : arche (teinte et fixe), vitre au meme cadrage, chiffres de 0 a 9.
export function images() {
	const px = versPixels(ARCHE, W, H, MARGE);
	const reperes = { vitre: px.boite(104, 141, 232, 303), chiffre: { centre: px.pt(220, 300), hauteurPx: Math.round(190 * px.k) } };
	return [
		...paire('porte', { nom: 'arche', def: ARCHE, W, H, studs: [20.2, 22], marge: MARGE, reperes: () => reperes, meta: { lisible: 'chiffre de 8,7 studs de haut : 44 px a 150 studs sur un ecran de 1080 px' } }),
		{ groupe: 'porte', nom: 'vitre', W, H, studs: [20.2, 22], famille: 'arche', version: 'vitre', meta: { usage: 'silhouette', pour: 'porte/arche_fixe', note: 'meme cadrage que l\'arche : a poser telle quelle, derriere elle ; a retirer quand la porte s\'ouvre' }, svg: vitre() },
		...CHIFFRES.map((traces, n) => ({
			groupe: 'porte', nom: `chiffre_${n}`, W: 320, H: 512, studs: [5.4, 8.7], famille: 'chiffre',
			meta: { usage: 'calque', chiffre: n, teinte: 'blanc : prend la couleur donnee par le jeu' },
			svg: feutreBlanc(traces, 320, 512, { id: n, ep: 44, contour: 13, tremble: 7 }),
		})),
	];
}
