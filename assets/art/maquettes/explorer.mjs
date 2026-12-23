// Planches de Smudge, du trombone et des quatre objets (#77), a cote de nos dessins : sorties dans retours-3/images/ (dossier des briefs).
// Usage : node assets/art/maquettes/explorer.mjs [essai]   (« essai » : les dessins seuls, en grand, pendant qu'on les retouche)
// Les images viennent de src/explorer.mjs, pas de png/ : la planche montre toujours la source. Les variantes B ne vont jamais dans png/.
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { briefs, ouvrir, png, url } from './outils.mjs';
import { images, variantes } from '../src/explorer.mjs';

const DOSSIER = join(briefs(), 'retours-3', 'images'), SVG = join(DOSSIER, 'svg'), VERS = '../../retours-3/images/';
mkdirSync(SVG, { recursive: true });
const FAITES = {};
for (const i of [...images(), ...variantes()]) {
	const fichier = join(SVG, `${i.nom}.svg`);
	writeFileSync(fichier, i.svg);
	FAITES[i.nom] = url(fichier);
}
const src = (cle) => FAITES[cle] || png(cle);
const PAPIER = '#fffdf5', RUE = '#9aa0ad', NUIT = '#2d2740', BLEUTE = '#dfe9f5';
const OBJETS = ['trombone', 'calque', 'panneau', 'pochoir', 'moustache'];
const img = (cle, x, y, l, h = l, style = '') => `<img src="${src(cle)}" style="position:absolute;left:${x}px;top:${y}px;width:${l}px;height:${h}px;object-fit:contain;${style}">`;
const texte = (x, y, l, t, plus = '') => `<div style="position:absolute;left:${x}px;top:${y}px;width:${l}px;font-size:17px;font-weight:600;text-align:center;line-height:1.2;${plus}">${t}</div>`;
const titre = (y, t) => texte(30, y, 2100, t, 'text-align:left;font-size:24px');
const fond = (x, y, l, h, c) => `<div style="position:absolute;left:${x}px;top:${y}px;width:${l}px;height:${h}px;background:${c};border-radius:12px"></div>`;
const page = (l, h, corps, c = BLEUTE) => `<!doctype html><html lang="fr"><meta charset="utf-8"><style>html,body{margin:0;background:${c};font-family:'Segoe UI',Arial,sans-serif;color:#17141f}body{position:relative;width:${l}px;height:${h}px;overflow:hidden}</style>${corps}</html>`;

// Ou coller la moustache sur chaque monstre en colere, dans son image de 512 px : centre, largeur, rotation.
export const POSES = {
	gomme: [257, 262, 176, -5], crabe: [249, 336, 190, 0], clown: [268, 262, 220, 4], crayosaure: [240, 176, 176, -6],
};

// Cette methode permet de poser une moustache sur un monstre, a l'echelle voulue.
function monstre(espece, x, y, t, moustache = 'moustache', pose = 'attaque') {
	const [cx, cy, l, rot] = POSES[espece], k = t / 512;
	return img(`monstres/${espece}_${pose}`, x, y, t) + img(moustache, x + (cx - l / 2) * k, y + (cy - l / 2) * k, l * k, l * k, `transform:rotate(${rot}deg)`);
}

// Cette methode permet de monter la planche en grand : Smudge et ses voisins, les objets et les leurs, les variantes, les monstres.
function grande() {
	let s = titre(16, 'Smudge, retenu (A) : manteau fermé, manteau ouvert, à côté de Zaza et de Mamie Bombe, même cadrage (512 × 640)');
	[['personnages/zaza', 'Zaza (existante)'], ['smudge', 'smudge'], ['smudge_ouvert', 'smudge_ouvert'], ['personnages/mamie_deux_bras', 'Mamie Bombe (existante)']].forEach(([c, t], i) => { s += img(c, 30 + i * 530, 60, 512, 640) + texte(30 + i * 530, 704, 512, t); });
	s += titre(750, 'À la même échelle (34 px par stud ; Smudge à 6,4 × 8 studs) avec Sket, Pigeon, Blot et un trombone de 2 studs · puis en ombre');
	const rang = [['personnages/sket_debout', 5.6, 7], ['smudge', 6.4, 8], ['smudge_ouvert', 6.4, 8], ['personnages/pigeon_tete', 9.6, 12], ['gribouillis/blot_repos', 3.4, 3.4], ['trombone', 2, 2]];
	[0, 1].forEach((n) => { let x = 30 + n * 1240; for (const [c, l, h] of rang) { const k = n ? 24 : 34; s += img(c, x, 1210 - h * k, l * k, h * k, n ? 'filter:brightness(0)' : ''); x += l * k + 6; } });
	s += titre(1240, 'Le trombone et les quatre objets, à côté des bottes-fusées, des patins et du jeton (existants)');
	[['trombone', 'trombone (128 px, agrandi)'], ['calque', 'calque'], ['panneau', 'panneau'], ['pochoir', 'pochoir'], ['moustache', 'moustache (A, retenue)']].forEach(([c, t], i) => { s += img(c, 30 + i * 426, 1280, 400) + texte(30 + i * 426, 1684, 400, t); });
	['trombone', 'butin/jeton_piece', 'calque', 'panneau', 'pochoir', 'moustache', 'objets/patins', 'objets/bottes_fusees'].forEach((c, i) => { s += img(c, 60 + i * 262, 1730, c === 'trombone' || c.startsWith('butin') ? 128 : 220); });
	s += titre(1970, 'La moustache collée sur les monstres en colère : A en haut, B en bas');
	Object.keys(POSES).forEach((e, i) => { s += monstre(e, 30 + i * 530, 2010, 500) + monstre(e, 30 + i * 530, 2520, 500, 'moustache_B'); });
	s += titre(3040, 'Variantes : Smudge A à gauche, B à droite · moustache A, puis B');
	['smudge', 'smudge_ouvert', 'smudge_B', 'smudge_ouvert_B'].forEach((c, i) => { s += img(c, 30 + i * 420, 3080, 400, 500) + texte(30 + i * 420, 3584, 400, c); });
	['moustache', 'moustache_B'].forEach((c, i) => { s += img(c, 1740, 3070 + i * 260, 380) + texte(1740, 3380 + i * 220, 380, c); });
	return [2160, 3640, s];
}

// Cette methode permet de monter la planche aux tailles reelles de l'interface, sur les trois fonds du jeu, sans agrandissement.
function petite() {
	let s = texte(20, 10, 1300, 'Tailles réelles : 24, 48, 96 px (Smudge en portrait puis entier) · papier blanc, rue grise, fête de nuit', 'text-align:left');
	const cles = [...OBJETS, 'moustache_B', 'butin/jeton_piece', 'interface/carnet', 'objets/baskets'];
	[PAPIER, RUE, NUIT].forEach((c, n) => {
		const y0 = 44 + n * 300;
		s += fond(20, y0, 1320, 288, c);
		cles.forEach((cle, i) => { let y = y0 + 12; for (const t of [24, 48, 96]) { s += img(cle, 36 + i * 102 + (96 - t) / 2, y, t); y += t + 14; } });
		// portraits du dialogue, puis en pied
		const { tete } = images()[0].meta;
		['smudge', 'smudge_ouvert'].forEach((cle, i) => {
			const k = 90 / tete[2], x = 964 + i * 104;
			s += `<div style="position:absolute;left:${x}px;top:${y0 + 14}px;width:90px;height:90px;overflow:hidden;border-radius:12px;background:#fff;box-shadow:0 0 0 3px #17141f"><img src="${src(cle)}" style="position:absolute;left:${-tete[0] * k}px;top:${-tete[1] * k}px;width:${512 * k}px"></div>`;
			s += img(cle, x, y0 + 130, 96, 120);
		});
		s += monstre('gomme', 1180, y0 + 10, 130) + monstre('crayosaure', 1180, y0 + 146, 130);
	});
	return [1360, 950, s];
}

const S = await ouvrir();
try {
	if (process.argv[2] === 'essai') {
		const rang = ['smudge', 'smudge_ouvert', 'smudge_B', 'smudge_ouvert_B'];
		await S.photographier(page(2080, 650, rang.map((c, i) => img(c, 5 + i * 518, 5, 512, 640)).join('')), `${VERS}essai_smudge.png`, 2080, 650);
		await S.photographier(page(1950, 330, [...OBJETS, 'moustache_B'].map((c, i) => img(c, 5 + i * 324, 5, 316)).join('')), `${VERS}essai_objets.png`, 1950, 330);
		await S.photographier(page(1640, 820, Object.keys(POSES).map((e, i) => monstre(e, i * 410, 0, 405) + monstre(e, i * 410, 410, 405, 'moustache_B')).join('')), `${VERS}essai_monstres.png`, 1640, 820);
	} else {
		for (const [nom, [l, h, corps]] of [['planche', grande()], ['planche_petit', petite()]]) await S.photographier(page(l, h, corps), `${VERS}${nom}.png`, l, h);
	}
} finally {
	await S.fermer();
}
