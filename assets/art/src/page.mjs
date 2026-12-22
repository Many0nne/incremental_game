// La page de cahier : papier qui se repete sans raccord (uni ou ligne), spirale, et une feuille de griffonnages au stylo.
import { rng, f, eclat, rond, ENCRE, document_ } from './style.mjs';

const PAPIER = '#fff6dc';

// Cette methode permet de fabriquer le papier : grain raccorde sur les bords, fibres et points repris de l'autre cote.
// lignes = true ajoute les lignes d'un cahier (une par stud), sans aucune verticale : ce n'est pas un quadrillage.
function fond(T, lignes) {
	const r = rng(11);
	let fibres = '';
	const pose = (fn) => { for (const dx of [-T, 0, T]) for (const dy of [-T, 0, T]) fibres += fn(dx, dy); };
	for (let i = 0; i < 150; i++) {
		const x = r() * T, y = r() * T, a = r() * Math.PI, l = 10 + r() * 26, c = (r() - 0.5) * 12;
		const x2 = x + Math.cos(a) * l, y2 = y + Math.sin(a) * l;
		const op = f(0.2 + r() * 0.3), col = r() > 0.5 ? '#e2cf9c' : '#fffdf2';
		pose((dx, dy) => `<path d="M ${f(x + dx)} ${f(y + dy)} Q ${f((x + x2) / 2 + c + dx)} ${f((y + y2) / 2 - c + dy)}, ${f(x2 + dx)} ${f(y2 + dy)}" stroke="${col}" stroke-width="1.6" opacity="${op}" fill="none" stroke-linecap="round"/>`);
	}
	for (let i = 0; i < 90; i++) {
		const x = r() * T, y = r() * T, rr = f(0.8 + r() * 1.6), op = f(0.25 + r() * 0.35);
		pose((dx, dy) => `<circle cx="${f(x + dx)}" cy="${f(y + dy)}" r="${rr}" fill="#d8c48e" opacity="${op}"/>`);
	}
	let regles = '';
	if (lignes) for (let y = 32; y < T; y += 64) regles += `<path d="M 0 ${y} L ${T} ${y}" stroke="#7fb4e6" stroke-width="2.4" opacity=".5"/>`;
	const reg = `filterUnits="userSpaceOnUse" x="0" y="0" width="${T}" height="${T}"`;
	return `<svg xmlns="http://www.w3.org/2000/svg" width="${T}" height="${T}" viewBox="0 0 ${T} ${T}">
<defs>
<filter id="nuages" ${reg}><feTurbulence type="fractalNoise" baseFrequency="${8 / T}" numOctaves="4" seed="2" stitchTiles="stitch"/>
  <feColorMatrix type="matrix" values="0 0 0 0 0.62  0 0 0 0 0.47  0 0 0 0 0.2  0 0 0 0.3 -0.1"/></filter>
<filter id="grain" ${reg}><feTurbulence type="fractalNoise" baseFrequency="${384 / T}" numOctaves="2" seed="9" stitchTiles="stitch"/>
  <feColorMatrix type="matrix" values="0 0 0 0 0.5  0 0 0 0 0.38  0 0 0 0 0.16  0 0 0 0.5 -0.2"/></filter>
</defs>
<rect width="${T}" height="${T}" fill="${PAPIER}"/>
<rect width="${T}" height="${T}" filter="url(#nuages)"/>
<rect width="${T}" height="${T}" filter="url(#grain)"/>
${regles}
${fibres}
</svg>
`;
}

// Cette methode permet de dessiner un anneau de la spirale : le trou dans la page, puis le fil double qui en sort.
// (x, y) = centre du trou ; le bord haut de la page passe 64 px au-dessus.
function anneau(x, y) {
	const fil = (dx) => `M ${x + dx - 6} ${y + 4} C ${x + dx - 34} ${y - 70}, ${x + dx - 24} ${y - 158}, ${x + dx + 6} ${y - 160} C ${x + dx + 30} ${y - 160}, ${x + dx + 26} ${y - 100}, ${x + dx + 16} ${y - 66}`;
	let s = `<ellipse cx="${x + 6}" cy="${y}" rx="24" ry="19" fill="#b9a878"/><ellipse cx="${x + 6}" cy="${y + 4}" rx="22" ry="15" fill="#8c7d55"/>`;
	for (const dx of [0, 15]) {
		s += `<path d="${fil(dx)}" fill="none" stroke="${ENCRE}" stroke-width="11" stroke-linecap="round"/>` +
			`<path d="${fil(dx)}" fill="none" stroke="#aeb6c9" stroke-width="6" stroke-linecap="round"/>` +
			`<path d="${fil(dx)}" fill="none" stroke="#ffffff" stroke-width="1.8" stroke-linecap="round" opacity=".85" transform="translate(-1.6,-0.6)"/>`;
	}
	return s;
}

// griffonnages de marge, traces dans une boite d'environ 100 x 100
const GRIFFONNAGES = [
	eclat(50, 50, 48, 20, 5, 1, -1.57, 0.1),
	'M 0 60 C 30 30, 60 70, 96 36 M 76 26 L 98 36 L 82 56',
	'M 50 50 c 6 -10 22 -6 20 8 c -2 18 -32 18 -36 -4 c -4 -26 36 -36 50 -10 c 12 26 -18 52 -48 42 c -30 -10 -36 -50 -14 -70',
	'M 40 0 L 10 54 L 40 46 L 22 100 L 78 34 L 46 42 L 64 0 Z',
	'M 6 84 L 0 24 L 28 54 L 50 10 L 72 54 L 100 24 L 94 84 Z M 6 96 L 94 96',
	`M 0 50 C 30 14, 70 14, 100 50 C 70 86, 30 86, 0 50 Z ${rond(50, 50, 17)} M 50 44 L 50 56 M 20 26 l -6 -12 M 50 16 l 0 -14 M 80 26 l 6 -12`,
	'M 50 100 C 10 90, 4 50, 34 28 C 32 46, 44 50, 50 38 C 56 18, 48 6, 40 0 C 80 14, 100 60, 78 88 C 70 98, 60 100, 50 100 Z M 50 96 C 36 88, 36 70, 50 60 C 62 70, 62 88, 50 96 Z',
	'M 0 60 l 16 -24 l 16 24 l 16 -24 l 16 24 l 16 -24 l 16 24',
	'M 20 32 L 70 32 L 70 82 L 20 82 Z M 40 12 L 90 12 L 90 62 L 70 82 M 20 32 L 40 12 M 70 32 L 90 12',
	'M 50 0 L 26 18 L 26 40 L 74 66 L 74 86 L 50 104 L 26 86 L 26 66 L 40 58 M 50 0 L 74 18 L 74 40 L 60 48 M 50 20 L 50 42 M 50 64 L 50 84',
	`${rond(50, 42, 34)} M 30 70 L 30 92 L 70 92 L 70 70 M 43 80 L 43 92 M 57 80 L 57 92 ${rond(37, 40, 8)} ${rond(63, 40, 8)} M 50 52 l -5 9 l 10 0 Z`,
	'M 8 70 C 8 40, 30 20, 50 20 C 70 20, 92 40, 92 70 M 26 70 C 26 52, 38 40, 50 40 C 62 40, 74 52, 74 70 M 44 70 C 44 64, 56 64, 56 70',
	'M 10 20 L 90 20 L 90 70 L 54 70 L 34 92 L 38 70 L 10 70 Z M 28 38 L 72 38 M 28 52 L 60 52',
	'M 50 6 C 78 6, 94 28, 94 50 C 94 74, 76 94, 50 94 C 24 94, 6 74, 6 50 C 6 28, 22 6, 50 6 Z M 30 40 l 12 0 M 58 40 l 12 0 M 28 62 L 40 72 L 50 62 L 60 72 L 72 62',
	'M 14 90 L 50 8 L 86 90 Z M 50 38 L 50 64 M 50 74 l 0 3',
	'M 0 50 L 100 50 M 50 0 L 50 100 M 15 15 L 85 85 M 85 15 L 15 85',
];

// Cette methode permet de composer la feuille de griffonnages : un par case, tourne et agrandi au hasard (reproductible).
function griffonnages(T) {
	const r = rng(7);
	let s = '';
	const ordre = GRIFFONNAGES.map((d, i) => [d, i]).sort((a, b) => ((a[1] * 7 + 3) % 16) - ((b[1] * 7 + 3) % 16));
	ordre.forEach(([d], i) => {
		const cx = (i % 4) * 256 + 128 + (r() - 0.5) * 70, cy = Math.floor(i / 4) * 256 + 128 + (r() - 0.5) * 70;
		const k = 1 + r() * 0.75, rot = (r() - 0.5) * 50;
		const noir = r() > 0.7;
		s += `<g transform="translate(${f(cx)},${f(cy)}) rotate(${f(rot)}) scale(${f(k)}) translate(-50,-50)"><path d="${d}" fill="none" stroke="${noir ? ENCRE : '#2748b8'}" stroke-width="${f(5 / k)}" stroke-linecap="round" stroke-linejoin="round"/>` +
			`<path d="${d}" fill="none" stroke="${noir ? ENCRE : '#2748b8'}" stroke-width="${f(2.4 / k)}" stroke-linecap="round" stroke-linejoin="round" opacity=".55" transform="translate(${f(2.4 / k)},${f(1.6 / k)})"/></g>`;
	});
	return document_(T, T, `<g filter="url(#wob)" opacity=".8">${s}</g>`, { tremble: 9, frequence: 0.012 });
}

const svg = (W, H, corps) => `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">\n${corps}\n</svg>\n`;

// Cette methode permet de lister les images de la page : fonds (opaques, repetables), spirale, anneau seul, griffonnages.
export function images() {
	let bande = '';
	for (let i = 0; i < 8; i++) bande += anneau(52 + i * 128, 176);
	return [
		{ groupe: 'page', nom: 'carnet_fond', W: 1024, H: 1024, svg: fond(1024, false), studs: [16, 16], opaque: true, meta: { repetable: 'horizontal et vertical' } },
		{ groupe: 'page', nom: 'carnet_fond_lignes', W: 1024, H: 1024, svg: fond(1024, true), studs: [16, 16], opaque: true, meta: { repetable: 'horizontal et vertical', lignes: 'une par stud, a y = 32 + 64 n' } },
		{ groupe: 'page', nom: 'carnet_spirale', W: 1024, H: 256, svg: svg(1024, 256, bande), studs: [16, 4], meta: { repetable: 'horizontal, 8 anneaux', bordDePage: 'y = 112 px (0,4375 de la hauteur)' } },
		{ groupe: 'page', nom: 'carnet_anneau', W: 128, H: 256, svg: svg(128, 256, anneau(52, 176)), studs: [2, 4], meta: { bordDePage: 'y = 112 px' } },
		{ groupe: 'page', nom: 'carnet_griffonnages', W: 1024, H: 1024, svg: griffonnages(1024), studs: [16, 16], meta: { usage: 'calque transparent a poser sur le fond, 16 griffonnages au stylo (un par case de 256 px)' } },
	];
}
