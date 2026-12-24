// Planches des vivants de la cite du ciel (#141), a cote de nos dessins : sorties dans retours-6/images-vivantes/ (dossier des briefs).
// Usage : node assets/art/maquettes/ciel_vivants.mjs essai [morceau de nom...]   (les dessins seuls, en grand, pendant qu'on les retouche)
//         node assets/art/maquettes/ciel_vivants.mjs                              (les planches de comparaison)
// Les images viennent de src/ciel_vivants.mjs et src/ciel_dessins.mjs, pas de png/ : la planche montre toujours la source.
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { briefs, ouvrir, png, url } from './outils.mjs';
import { images as vivants } from '../src/ciel_vivants.mjs';
import { images as dessins } from '../src/ciel_dessins.mjs';

const LOT = join(briefs(), 'retours-6', 'images-vivantes'), VERS = '../../retours-6/images-vivantes/', SVG = join(LOT, 'svg');
mkdirSync(SVG, { recursive: true });
mkdirSync(join(LOT, 'essais'), { recursive: true });
const TOUTES = [...vivants(), ...dessins()], FAITES = {}, INFO = {};
for (const i of TOUTES) {
	const cle = `${i.groupe}/${i.nom}`, fichier = join(SVG, `${i.nom}.svg`);
	writeFileSync(fichier, i.svg);
	FAITES[cle] = url(fichier);
	INFO[cle] = i;
}
const src = (cle) => FAITES[cle] || png(cle);
const NOUVEAUX = ['vrill', 'ouate', 'bizou', 'flash'];
const ANCIENS = ['blot', 'zippy', 'grumpf', 'plume', 'krok', 'tako', 'megalo', 'mine', 'skwiz', 'radin', 'boucan', 'buvard', 'piko', 'volt', 'kado', 'plouf', 'meduz', 'splaf'];
const g = (n, p) => `gribouillis/${n}_${p}`;
const img = (cle, x, y, l, h = l, style = '') => `<img src="${src(cle)}" style="position:absolute;left:${x}px;top:${y}px;width:${l}px;height:${h}px;object-fit:contain;object-position:bottom;${style}">`;
const texte = (x, y, l, t, plus = '') => `<div style="position:absolute;left:${x}px;top:${y}px;width:${l}px;font-size:17px;font-weight:600;text-align:center;line-height:1.2;${plus}">${t}</div>`;
const titre = (y, t) => texte(30, y, 2100, t, 'text-align:left;font-size:24px');
const page = (l, h, corps, c = '#dfe9f5') => `<!doctype html><html lang="fr"><meta charset="utf-8"><style>html,body{margin:0;background:${c};font-family:'Segoe UI',Arial,sans-serif;color:#17141f}body{position:relative;width:${l}px;height:${h}px;overflow:hidden}</style>${corps}</html>`;

// Cette methode permet de ranger des images en lignes, chacune sous son nom ; les nouvelles sont en rouge.
function grille(liste, y0, t, parLigne, h = t) {
	return liste.map((cle, i) => {
		const x = 30 + (i % parLigne) * (t + 14), y = y0 + Math.floor(i / parLigne) * (h + 30);
		return img(cle, x, y, t, h) + texte(x, y + h + 2, t, cle.replace(/^.*\//, ''), FAITES[cle] ? 'color:#d01f45' : 'font-weight:400');
	}).join('');
}

// Cette methode permet de monter la planche des gribouillis : chaque nouveau a cote de ses deux voisins les plus proches.
function gribouillis() {
	const PROCHES = { vrill: [g('blot', 'repos'), g('mine', 'peinture')], ouate: [g('splaf', 'repos'), g('buvard', 'peinture')], bizou: [g('piko', 'repos'), g('tako', 'peinture')], flash: [g('volt', 'repos'), g('zippy', 'repos')] };
	let s = titre(14, 'Les quatre gribouillis (en rouge), chacun avec ses deux voisins les plus proches (couleur, forme ou famille), même taille');
	s += grille(NOUVEAUX.flatMap((n) => [g(n, 'repos'), g(n, 'peinture'), ...PROCHES[n]]), 56, 512, 4);
	const y = 56 + 4 * 542 + 10;
	s += titre(y, 'Les bords de rareté calculés : feutre, aquarelle, aquarelle, néon');
	NOUVEAUX.flatMap((n) => ['repos', 'peinture'].map((p) => `${n}_${p}`)).forEach((n, i) => { s += img(`bords/${n}_bord`, 10 + i * 264, y + 40, 260) + img(`gribouillis/${n}`, 36 + i * 264, y + 66, 208); });
	return [2136, y + 320, s];
}

// Cette methode permet de monter la planche des monstres et de Loopy, a cote de l'existant, puis tout le monde a l'echelle du jeu.
function monstres() {
	const P = ['repos', 'attaque', 'touche'];
	let s = titre(14, 'Kite Bully, puis les monstres du jeu à la même taille');
	s += grille([...P.map((p) => `monstres/kite_${p}`), 'monstres/clown_repos', 'monstres/perfo_repos', 'monstres/crabe_attaque', 'monstres/clown_touche', 'monstres/gomme_attaque'], 56, 512, 4);
	let y = 56 + 2 * 542 + 14;
	s += titre(y, 'Big Grumble, le mini-boss (768 × 640)');
	P.forEach((p, i) => { s += img(`monstres/grumble_${p}`, 20 + i * 704, y + 40, 690, 575) + texte(20 + i * 704, y + 620, 690, `grumble_${p}`, 'color:#d01f45'); });
	y += 664;
	s += titre(y, 'Loopy, entre Rocky et Captain Bob ; à droite, son portrait de dialogue');
	s += grille(['personnages/loopy', 'personnages/rocky', 'personnages/bob'], y + 40, 512, 4, 640);
	const [x0, y0, l] = INFO['personnages/loopy'].meta.tete, k = 300 / l;
	s += `<div style="position:absolute;left:1700px;top:${y + 200}px;width:300px;height:300px;overflow:hidden;border-radius:16px;background:#fff;box-shadow:0 0 0 4px #17141f"><img src="${src('personnages/loopy')}" style="position:absolute;left:${-x0 * k}px;top:${-y0 * k}px;width:${512 * k}px"></div>`;
	y += 720;
	s += titre(y, 'À l\'échelle du jeu, 40 px par stud');
	let x = 20;
	for (const [c, L, h] of [['monstres/grumble_repos', 14.4, 12], ['monstres/kite_repos', 8, 8], ['monstres/clown_repos', 8, 8], ['personnages/loopy', 5.6, 7], ...[...NOUVEAUX, 'blot'].map((n) => [g(n, 'repos'), 3.4, 3.4])]) { s += img(c, x, y + 540 - h * 40, L * 40, h * 40); x += L * 40; }
	return [2136, y + 570, s];
}

// Cette methode permet de monter la planche des silhouettes : tout le monde a 60 px, en couleur puis en ombre, sans agrandissement.
function silhouettes() {
	let s = '';
	const rang = (liste, y, t) => {
		let r = texte(20, y, 1700, t, 'text-align:left');
		liste.forEach((c, i) => { r += img(c, 20 + i * 78, y + 30, 60) + img(c, 20 + i * 78, y + 96, 60, 60, 'filter:brightness(0)') + texte(6 + i * 78, y + 160, 88, c.replace(/^.*\/|_.*$/g, ''), `font-size:12px;${FAITES[c] ? 'color:#d01f45' : 'font-weight:400'}`); });
		return r;
	};
	['repos', 'peinture'].forEach((p, i) => { s += rang([...NOUVEAUX, ...ANCIENS].map((n) => g(n, p)), 14 + i * 200, `Les 22 gribouillis à 60 px, pose « ${p} »`); });
	s += rang(['kite', 'grumble', 'gomme', 'crabe', 'clown', 'crayosaure', 'perfo'].flatMap((n) => ['repos', 'attaque', 'touche'].map((p) => `monstres/${n}_${p}`)), 414, 'Les monstres à 60 px');
	s += rang(['loopy', 'sket_debout', 'pigeon_tete', 'mamie_deux_bras', 'zaza', 'rocky', 'bob', 'smudge'].map((n) => `personnages/${n}`), 614, 'Les personnages à 60 px');
	return [1750, 810, s];
}

// Cette methode permet de monter la planche des dessins de page : au trait, en couleur, a moitie peints, puis en petit et face a Kite Bully.
function pages() {
	const NEUFS = ['cerfvolant', 'montgolfiere', 'avionpapier', 'oiseau', 'soucoupe'], VOISINS = ['requin', 'mouette', 'scaphandre'], PETITS = ['avionpapier', 'oiseau', 'soucoupe', 'mouette'];
	const T = (n, base) => (PETITS.includes(n) ? base * 0.75 : base);
	let s = titre(14, 'Les cinq dessins de page (en rouge) et trois voisins, même échelle : au trait, en couleur, puis à moitié peints'), y = 56;
	['trait', 'rempli', 'moitie'].forEach((v, j) => {
		let x = 20;
		for (const n of [...NEUFS, ...VOISINS]) {
			const t = T(n, 280), haut = y + j * 310 + (290 - t);
			s += v === 'moitie' ? img(`page/${n}_trait`, x, haut, t) + img(`page/${n}_rempli`, x, haut, t, t, 'clip-path:inset(50% 0 0 0)') : img(`page/${n}_${v}`, x, haut, t);
			if (j === 2) s += texte(x, y + 930, t, n, NEUFS.includes(n) ? 'color:#d01f45' : 'font-weight:400');
			x += t + 14;
		}
	});
	y += 970;
	s += titre(y, 'À 60 px : trait, couleur, ombre · à droite, Kite Bully et le cerf-volant à peindre, à l\'échelle du jeu, en grand puis à 60 px');
	['trait', 'rempli', 'ombre'].forEach((v, j) => [...NEUFS, ...VOISINS].forEach((n, i) => { s += img(`page/${n}_${v === 'trait' ? 'trait' : 'rempli'}`, 30 + i * 84, y + 50 + j * 72, T(n, 60), T(n, 60), v === 'ombre' ? 'filter:brightness(0)' : ''); }));
	['monstres/kite_repos', 'page/cerfvolant_trait', 'page/cerfvolant_rempli'].forEach((c, i) => { s += img(c, 800 + i * 340, y + 46, 320) + img(c, 1860, y + 50 + i * 76, 60) + img(c, 1940, y + 50 + i * 76, 60, 60, 'filter:brightness(0)'); });
	return [2136, y + 390, s, '#fff6dc'];
}

// Cette methode permet de monter la planche du grand dessin : au trait, en couleur, a moitie peint, puis les quatre autres du jeu.
function grand() {
	const G = 'dragonvolant', cle = (v) => `${G}/${G}_${v}`, zones = TOUTES.filter((i) => i.famille === G && i.version === 'zone').map((i) => `${i.groupe}/${i.nom}`);
	let s = titre(14, 'Le dragon-cerf-volant qui a le vertige, en 10 zones : au trait, en couleur');
	s += img(cle('trait'), 30, 56, 1024, 512) + img(cle('rempli'), 1084, 56, 1024, 512);
	s += titre(590, 'Zones impaires peintes, puis zones paires') + [0, 1].map((k) => img(cle('trait'), 30 + k * 1054, 632, 1024, 512) + zones.filter((_, i) => i % 2 === k).map((z) => img(z, 30 + k * 1054, 632, 1024, 512)).join('')).join('');
	s += titre(1166, 'À côté des autres grands dessins, puis réduits à 160 px');
	['dragonvolant', 'leviathan', 'tyranno', 'dragon'].forEach((n, i) => { s += img(`${n}/${n}_rempli`, 30 + i * 524, 1210, 510, 255) + img(`${n}/${n}_rempli`, 30 + i * 180, 1490, 160, 80) + img(`${n}/${n}_rempli`, 830 + i * 180, 1490, 160, 80, 'filter:brightness(0)'); });
	return [2136, 1600, s, '#fff6dc'];
}

const S = await ouvrir();
try {
	if (process.argv[2] === 'essai') {
		// un fichier par mot, dans une seule session du navigateur
		for (const mot of process.argv.slice(3)) {
			const choix = TOUTES.filter((i) => i.groupe !== 'bords' && i.version !== 'zone' && i.nom.includes(mot));
			const l = choix.reduce((a, i) => a + i.W + 6, 0), h = Math.max(...choix.map((i) => i.H));
			let x = 0;
			await S.photographier(page(l, h, choix.map((i) => { const r = img(`${i.groupe}/${i.nom}`, x, h - i.H, i.W, i.H); x += i.W + 6; return r; }).join('')), `${VERS}essais/${mot}.png`, l, h);
		}
	} else {
		for (const [nom, [l, h, corps, fond]] of [['etape1_gribouillis', gribouillis()], ['etape1_monstres_loopy', monstres()], ['etape1_silhouettes_60px', silhouettes()], ['etape2_dessins_de_page', pages()], ['etape2_grand_dessin', grand()]]) await S.photographier(page(l, h, corps, fond), `${VERS}${nom}.png`, l, h);
	}
} finally {
	await S.fermer();
}
