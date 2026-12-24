// Planches des vivants de The Deep End (#115), a cote de nos dessins : sorties dans nuit-4/lot-2/ (dossier des briefs).
// Usage : node assets/art/maquettes/abysses_vivants.mjs essai [morceau de nom...]   (les dessins seuls, en grand, pendant qu'on les retouche)
//         node assets/art/maquettes/abysses_vivants.mjs                              (les planches de comparaison)
// Les images viennent de src/abysses_vivants.mjs, pas de png/ : la planche montre toujours la source.
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { briefs, ouvrir, png, url } from './outils.mjs';
import { images } from '../src/abysses_vivants.mjs';

const VERS = '../../nuit-4/lot-2/', SVG = join(briefs(), 'nuit-4', 'lot-2', 'svg');
mkdirSync(SVG, { recursive: true });
const TOUTES = images(), FAITES = {}, INFO = {};
for (const i of TOUTES) {
	const cle = `${i.groupe}/${i.nom}`, fichier = join(SVG, `${i.nom}.svg`);
	writeFileSync(fichier, i.svg);
	FAITES[cle] = url(fichier);
	INFO[cle] = i;
}
const src = (cle) => FAITES[cle] || png(cle);
const BLEUTE = '#dfe9f5';
const NOUVEAUX = ['kado', 'plouf', 'meduz', 'splaf'];
const ANCIENS = ['blot', 'zippy', 'grumpf', 'plume', 'krok', 'tako', 'megalo', 'mine', 'skwiz', 'radin', 'boucan', 'buvard', 'piko', 'volt'];
const img = (cle, x, y, l, h = l, style = '') => `<img src="${src(cle)}" style="position:absolute;left:${x}px;top:${y}px;width:${l}px;height:${h}px;object-fit:contain;${style}">`;
const texte = (x, y, l, t, plus = '') => `<div style="position:absolute;left:${x}px;top:${y}px;width:${l}px;font-size:17px;font-weight:600;text-align:center;line-height:1.2;${plus}">${t}</div>`;
const titre = (y, t) => texte(30, y, 2100, t, 'text-align:left;font-size:24px');
const page = (l, h, corps, c = BLEUTE) => `<!doctype html><html lang="fr"><meta charset="utf-8"><style>html,body{margin:0;background:${c};font-family:'Segoe UI',Arial,sans-serif;color:#17141f}body{position:relative;width:${l}px;height:${h}px;overflow:hidden}</style>${corps}</html>`;

// Cette methode permet de ranger des images en lignes, chacune sous son nom : [cle, legende] ; les nouvelles sont en rouge.
function grille(liste, y0, t, parLigne, h = t) {
	return liste.map((cle, i) => {
		const x = 30 + (i % parLigne) * (t + 14), y = y0 + Math.floor(i / parLigne) * (h + 30);
		return img(cle, x, y, t, h) + texte(x, y + h + 2, t, cle.replace(/^.*\//, ''), FAITES[cle] ? 'color:#d01f45' : 'font-weight:400');
	}).join('');
}

// Cette methode permet de monter la planche de l'etape 1 : chaque nouveau dessin a cote d'anciens, a la meme taille.
function comparaison() {
	const g = (n, p) => `gribouillis/${n}_${p}`;
	let s = titre(14, 'Gribouillis : les quatre nouveaux (en rouge) et, à la même taille, un ancien de la même famille ou de la même couleur');
	s += grille(NOUVEAUX.flatMap((n, i) => [g(n, 'repos'), g(n, 'peinture'), g(['radin', 'piko', 'tako', 'plume'][i], 'repos'), g(['buvard', 'grumpf', 'boucan', 'mine'][i], 'peinture')]), 56, 512, 4);
	let y = 56 + 4 * 542 + 20;
	s += titre(y, 'Punch Fish, et les quatre monstres du jeu');
	s += grille(['monstres/perfo_repos', 'monstres/perfo_attaque', 'monstres/perfo_touche', 'monstres/crabe_repos', 'monstres/crayosaure_attaque', 'monstres/clown_touche', 'monstres/clown_repos', 'monstres/gomme_attaque'], y + 40, 512, 4);
	y += 40 + 2 * 542 + 20;
	s += titre(y, 'Captain Bob, entre Rocky et Smudge');
	s += grille(['personnages/bob', 'personnages/bob_flotte', 'personnages/rocky', 'personnages/smudge'], y + 40, 512, 4, 640);
	y += 40 + 670 + 20;
	s += titre(y, 'Portraits de dialogue (cadre « tete ») ; puis à l\'échelle du jeu, 40 px par stud');
	['personnages/bob', 'personnages/bob_flotte'].forEach((cle, i) => {
		const [x0, y0, l] = INFO[cle].meta.tete, k = 200 / l;
		s += `<div style="position:absolute;left:${40 + i * 230}px;top:${y + 60}px;width:200px;height:200px;overflow:hidden;border-radius:16px;background:#fff;box-shadow:0 0 0 4px #17141f"><img src="${src(cle)}" style="position:absolute;left:${-x0 * k}px;top:${-y0 * k}px;width:${512 * k}px"></div>`;
	});
	let x = 520;
	for (const [c, l, h] of [['personnages/bob', 5.6, 7], ['monstres/perfo_repos', 8, 8], ['monstres/crabe_repos', 8, 8], [g('kado', 'repos'), 3.4, 3.4], [g('plouf', 'repos'), 3.4, 3.4], [g('meduz', 'repos'), 3.4, 3.4], [g('splaf', 'repos'), 3.4, 3.4], [g('blot', 'repos'), 3.4, 3.4]]) { s += img(c, x, y + 370 - h * 40, l * 40, h * 40); x += l * 40 + 8; }
	y += 390;
	s += titre(y, 'Les huit bords calculés, posés derrière leur autocollant (feutre, aquarelle, aquarelle, néon)');
	NOUVEAUX.flatMap((n) => ['repos', 'peinture'].map((p) => `${n}_${p}`)).forEach((n, i) => { s += img(`bords/${n}_bord`, 10 + i * 264, y + 40, 260) + img(`gribouillis/${n}`, 36 + i * 264, y + 66, 208); });
	return [2136, y + 320, s];
}

// Cette methode permet de monter la planche des silhouettes : tout le monde a 60 px, en couleur puis en ombre, sans agrandissement.
function silhouettes() {
	let s = '';
	const rang = (liste, y, t) => {
		let r = texte(20, y, 1500, t, 'text-align:left');
		liste.forEach((c, i) => { r += img(c, 20 + i * 82, y + 30, 60) + img(c, 20 + i * 82, y + 96, 60, 60, 'filter:brightness(0)') + texte(6 + i * 82, y + 160, 88, c.replace(/^.*\/|_.*$/g, ''), `font-size:12px;${FAITES[c] ? 'color:#d01f45' : 'font-weight:400'}`); });
		return r;
	};
	['repos', 'peinture'].forEach((p, i) => { s += rang([...NOUVEAUX, ...ANCIENS].map((n) => `gribouillis/${n}_${p}`), 14 + i * 200, `Les 18 gribouillis à 60 px, pose « ${p} »`); });
	s += rang(['perfo', 'gomme', 'crabe', 'clown', 'crayosaure'].flatMap((n) => ['repos', 'attaque', 'touche'].map((p) => `monstres/${n}_${p}`)), 414, 'Les monstres à 60 px');
	return [1510, 610, s];
}

// Cette methode permet de monter la planche des dessins de page : grands, puis meles a leurs voisins a la meme echelle.
function pages() {
	const NEUFS = ['huitre', 'meduse', 'diodon', 'scaphandre', 'sousmarin'], VOISINS = ['requin', 'boombox', 'bombe'], PETITS = ['huitre', 'meduse', 'diodon', 'bombe'];
	const T = (n, base) => (PETITS.includes(n) ? base * 0.75 : base);
	let s = titre(14, 'Les cinq dessins de page (en rouge) et leurs trois voisins, même échelle : au trait, en couleur, puis à moitié peints'), y = 56;
	['trait', 'rempli', 'moitie'].forEach((v, j) => {
		let x = 20;
		for (const n of [...NEUFS, ...VOISINS]) {
			const t = T(n, 290), haut = y + j * 300 + (290 - t);
			s += v === 'moitie' ? img(`page/${n}_trait`, x, haut, t) + img(`page/${n}_rempli`, x, haut, t, t, 'clip-path:inset(50% 0 0 0)') : img(`page/${n}_${v}`, x, haut, t);
			if (j === 2) s += texte(x, y + 900, t, n, NEUFS.includes(n) ? 'color:#d01f45' : 'font-weight:400');
			x += t + 12;
		}
	});
	y += 940;
	s += titre(y, 'À 90 px et 60 px : trait, couleur, ombre · à droite, Méduz à côté de la méduse');
	['trait', 'rempli', 'ombre'].forEach((v, j) => [90, 60].forEach((base, k) => [...NEUFS, ...VOISINS].forEach((n, i) => {
		s += img(`page/${n}_${v === 'trait' ? 'trait' : 'rempli'}`, 30 + k * 860 + i * (base + 12), y + 44 + j * (base + 10), T(n, base), T(n, base), v === 'ombre' ? 'filter:brightness(0)' : '');
	})));
	s += img('page/meduse_rempli', 1500, y + 60, 256) + img('gribouillis/meduz_repos', 1780, y + 60, 256);
	return [2136, y + 360, s, '#fff6dc'];
}

const S = await ouvrir();
try {
	if (process.argv[2] === 'essai') {
		// un fichier par mot, dans une seule session du navigateur
		for (const mot of process.argv.slice(3)) {
			const choix = TOUTES.filter((i) => i.groupe !== 'bords' && i.nom.includes(mot));
			const l = choix.reduce((a, i) => a + i.W + 6, 0), h = Math.max(...choix.map((i) => i.H));
			let x = 0;
			await S.photographier(page(l, h, choix.map((i) => { const r = img(`${i.groupe}/${i.nom}`, x, h - i.H, i.W, i.H); x += i.W + 6; return r; }).join('')), `${VERS}essais/${mot}.png`, l, h);
		}
	} else {
		for (const [nom, [l, h, corps, fond]] of [['vivants_comparaison', comparaison()], ['vivants_silhouettes_60px', silhouettes()], ['etape2_dessins_de_page', pages()]]) await S.photographier(page(l, h, corps, fond), `${VERS}${nom}.png`, l, h);
	}
} finally {
	await S.fermer();
}
