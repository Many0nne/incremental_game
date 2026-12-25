// Planches des lieux de la cite du ciel (#141) : sorties dans retours-6/images-lieu/ (dossier des briefs).
// Usage : node assets/art/maquettes/ciel_lieux.mjs                             (toutes les images, puis cote a cote avec celles du jeu : lit png/)
//         node assets/art/maquettes/ciel_lieux.mjs essai [morceau de nom...]   (les dessins seuls, en grand, pendant qu'on les retouche : lit src/)
// Les montages sur les captures du jeu sont dans ciel_montages.mjs.
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { briefs, ouvrir, png, url } from './outils.mjs';
import { images as chateau } from '../src/chateau.mjs';
import { images as cite } from '../src/ciel_lieux.mjs';

const LOT = join(briefs(), 'retours-6', 'images-lieu'), VERS = '../../retours-6/images-lieu/', TOUTES = [...chateau(), ...cite()], INFO = Object.fromEntries(TOUTES.map((i) => [i.nom, i]));
mkdirSync(join(LOT, 'essais'), { recursive: true });
const page = (l, h, corps, c = '#dfe9f5') => `<!doctype html><html lang="fr"><meta charset="utf-8"><style>html,body{margin:0;background:${c};font-family:'Segoe UI',Arial,sans-serif;color:#17141f}body{position:relative;width:${l}px;height:${h}px;overflow:hidden}img,div{position:absolute}</style>${corps}</html>`;
const img = (cle, x, y, l, h, style = '') => `<img src="${png(cle)}" style="left:${x}px;top:${y}px;width:${l}px;height:${h}px;object-fit:contain;object-position:bottom;${style}">`;
const texte = (x, y, l, t, plus = '') => `<div style="left:${x}px;top:${y}px;width:${l}px;font-size:16px;text-align:center;line-height:1.2;${plus}">${t}</div>`;
const titre = (y, t) => texte(30, y, 2100, t, 'text-align:left;font-size:24px;font-weight:600');
const cle = (nom) => `${INFO[nom].groupe}/${nom}`;

// Cette methode permet de montrer toutes les images de l'etape, chacune avec son nom et sa taille, sur le bleu du ciel.
function planche() {
	const RANGS = [
		['marches_hangar_tresor_trait', 'marches_hangar_tresor_rempli', 'marches_nuages_chambre_trait', 'marches_nuages_chambre_rempli'], ['marches_observatoire_terrasse_trait', 'marches_observatoire_terrasse_rempli', 'visage_endormi', 'visage_eveille'],
		['bonnet_trait', 'bonnet_rempli', 'toit_trait', 'toit_rempli'], ['moulin_trait', 'moulin_rempli', 'moulin_ailes_trait', 'moulin_ailes_rempli'], ['nuage_touffe_a', 'nuage_touffe_b', 'nuage_panse', 'nuage_mer'],
	];
	let s = '', y = 20;
	for (const rang of RANGS) {
		const h = Math.max(...rang.map((n) => Math.min(520, (520 * INFO[n].H) / INFO[n].W)));
		rang.forEach((n, i) => { const { W, H, studs } = INFO[n], k = Math.min(520 / W, 520 / H); s += img(cle(n), 20 + i * 535 + (520 - W * k) / 2, y + h - H * k, W * k, H * k) + texte(20 + i * 535, y + h + 4, 520, `${n} · ${W} × ${H} px · ${studs.map((v) => String(Math.round(v * 10) / 10).replace('.', ',')).join(' × ')} studs`); });
		y += h + 44;
	}
	return [2160, Math.round(y), s, '#a9d3ec'];
}

// Cette methode permet de juger le trait et l'humour : les nouvelles a cote de celles du jeu, a la meme taille, puis en petit.
function cotes() {
	const rang = (liste, y, h) => { let x = 24, s = ''; for (const [c, l] of liste) { s += img(c, x, y, l, h) + texte(x, y + h + 4, l, c.replace(/^.*\//, ''), INFO[c.replace(/^.*\//, '')] ? 'color:#d01f45;font-weight:600' : ''); x += l + 22; } return s; };
	let s = titre(12, 'Les nouvelles (en rouge) entre des bâtiments déjà en ville, même hauteur');
	s += rang([['fossilshop_devanture', 440, 'prehistoire'], ['moulin_rempli', 230], ['kiosque', 340, 'ville'], ['bonnet_rempli', 480], ['artshop_enseigne', 480, 'ville']].map(([n, l, g]) => [g ? `${g}/${n}` : cle(n), l]), 56, 380);
	s += rang([['visage_endormi', 380], ['baleine_repos', 640, 'abysses'], ['volcan', 460, 'prehistoire'], ['toit_rempli', 330]].map(([n, l, g]) => [g ? `${g}/${n}` : cle(n), l]), 480, 380);
	let y = 900;
	s += titre(y, 'Les six salles, un gribouillis et une pièce du jeu devant : à la taille du jeu vu de près, puis de la cour');
	const SALLES = ['hangar', 'tresor', 'nuages', 'chambre', 'observatoire', 'terrasse'], mur = (i, v, x, haut, l) => {
		const n = `marches_${SALLES[i - (i % 2)]}_${SALLES[i - (i % 2) + 1]}_${v}`, [, ry] = INFO[n].meta.reperes[SALLES[i]], k = l / 1024;
		return `<div style="left:${x}px;top:${haut}px;width:${l}px;height:${439 * k}px;overflow:hidden;background:#ebebee"><img src="${png(`chateau/${n}`)}" style="left:0;top:${-ry * k}px;width:${l}px;height:${896 * k}px"></div>`;
	};
	const T = ['blot', 'plume', 'krok', 'tako', 'radin', 'piko'];
	SALLES.forEach((n, i) => { const x = 24 + (i % 3) * 708, h = y + 44 + Math.floor(i / 3) * 320; s += mur(i, 'rempli', x, h, 690) + img(`gribouillis/${T[i]}_peinture`, x + 300, h + 180, 116, 116); });
	y += 700;
	SALLES.forEach((n, i) => { s += mur(i, 'trait', 24 + i * 354, y, 340) + mur(i, 'rempli', 24 + i * 354, y + 156, 340) + mur(i, 'rempli', 24 + i * 354, y + 312, 110) + texte(140 + i * 354, y + 322, 200, n, 'text-align:left'); });
	return [2150, y + 380, s];
}

const S = await ouvrir();
try {
	if (process.argv[2] === 'essai') {
		for (const mot of process.argv.slice(3)) {
			const choix = TOUTES.filter((i) => i.nom.includes(mot)), h = Math.max(...choix.map((i) => i.H)), l = choix.reduce((a, i) => a + i.W + 10, 0);
			let x = 0;
			const corps = choix.map((i) => { const f = join(LOT, 'essais', `${i.nom}.svg`); writeFileSync(f, i.svg); const r = `<img src="${url(f)}" style="left:${x}px;top:${h - i.H}px;width:${i.W}px;height:${i.H}px">`; x += i.W + 10; return r; }).join('');
			await S.photographier(page(l, h, corps, mot.includes('nuage') ? '#8cc4ee' : '#e9eef4'), `${VERS}essais/${mot}.png`, l, h);
		}
	} else {
		for (const [nom, [l, h, corps, fond]] of [['etape1_planche', planche()], ['etape1_a_cote', cotes()]]) await S.photographier(page(l, h, corps, fond), `${VERS}${nom}.png`, l, h);
	}
} finally {
	await S.fermer();
}
