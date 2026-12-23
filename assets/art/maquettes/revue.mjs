// Planches de relecture de l'interface construite (#71) : avant, maquette et après, au même cadrage, à 0, 60 et 100 % d'encre.
// Usage : node assets/art/maquettes/revue.mjs   (lit et écrit dans <briefs>/retours-2/interface/, hors dépôt)
import { existsSync } from 'node:fs';
import { join } from 'node:path';
import { ouvrir, police, url, briefs } from './outils.mjs';

const B = briefs(), ICI = join(B, 'retours-2', 'interface'), MAQUETTES = join(B, 'retours-1', 'maquettes', 'ecrans');
const ETATS = [['0', 'Vide', null], ['60', '60 %', 'moitie'], ['100', 'Plein', 'plein']];

// Cette methode permet de monter une planche : une rangée par état, trois colonnes (avant, maquette, après) recadrées pareil.
function planche(appareil, nom, w, h) {
	const cle = appareil === 'pc' ? 'pc' : 'tel', gauche = 110, haut = 96;
	const cellule = (x, y, fichier) => existsSync(fichier)
		? `<div style="position:absolute;left:${x}px;top:${y}px;width:${w}px;height:${h}px;overflow:hidden;border:3px solid #17141f;border-radius:6px;box-shadow:5px 6px 0 #b4bccf"><img src="${url(fichier)}" style="width:100%;height:100%;object-fit:cover;object-position:top"></div>`
		: `<div style="position:absolute;left:${x}px;top:${y}px;width:${w}px;height:${h}px;border:3px dashed #8a8a99;border-radius:6px;box-sizing:border-box;color:#5b566b;font:600 18px 'Segoe UI';display:flex;align-items:center;justify-content:center;text-align:center;padding:0 40px">Pas d'écran entier en maquette à vide :<br>la jauge y était une forme blanche, refusée (voir interface_A.png)</div>`;
	let corps = `<div style="position:absolute;left:24px;top:18px;font:44px Jeu;color:#17141f">Interface · avant, maquette, après · ${nom}</div>`;
	['Avant (feature/73-version-test)', 'Maquette A retenue', 'Après (cette PR)'].forEach((t, i) => { corps += `<div style="position:absolute;left:${gauche + i * (w + 22)}px;top:70px;font:600 17px 'Segoe UI';color:#5b566b">${t}</div>`; });
	ETATS.forEach(([pct, titre, maquette], j) => {
		const y = haut + j * (h + 22);
		corps += `<div style="position:absolute;left:24px;top:${y + h / 2 - 16}px;font:28px Jeu;color:#17141f">${titre}</div>` +
			cellule(gauche, y, join(ICI, 'avant', `${appareil}_${pct}.jpg`)) +
			cellule(gauche + w + 22, y, maquette ? join(MAQUETTES, `interface_A_${cle}_${maquette}.png`) : join(ICI, 'absent')) +
			cellule(gauche + 2 * (w + 22), y, join(ICI, 'apres', `${appareil}_${pct}.jpg`));
	});
	const W = gauche + 3 * (w + 22) + 10, H = haut + 3 * (h + 22) + 8;
	return { W, H, html: `<!doctype html><html><head><meta charset="utf-8"><style>${police()}</style></head><body style="margin:0;width:${W}px;height:${H}px;background:#fff6dc;position:relative">${corps}</body></html>` };
}

// Cette methode permet de monter la planche des panneaux : quêtes, album, équipe, sur ordinateur et sur téléphone.
function panneaux() {
	const liste = [['pc_quetes_3', 'Quêtes, 3 acceptées (PC)'], ['pc_album', 'Album, touche N (PC)'], ['pc_equipe', 'Équipe, au présentoir (PC)'], ['a06_quetes_1', 'Quêtes, 1 acceptée (A06)'], ['a06_quetes_8', 'Quêtes, 8 acceptées (A06)'], ['a06_album', 'Album (A06)'], ['a06_equipe', 'Équipe (A06)']];
	let corps = `<div style="position:absolute;left:24px;top:18px;font:44px Jeu;color:#17141f">Panneaux · quêtes, album, équipe</div>`, x = 24, y = 96, ligne = 0;
	const W = 1960;
	for (const [fichier, titre] of liste) {
		const pc = fichier.startsWith('pc'), w = pc ? 940 : 620, h = pc ? 337 : 279;
		if (x + w > W - 10) { x = 24; y += ligne + 50; ligne = 0; }
		corps += `<div style="position:absolute;left:${x}px;top:${y}px;width:${w}px;height:${h}px;overflow:hidden;border:3px solid #17141f;border-radius:6px;box-shadow:5px 6px 0 #b4bccf"><img src="${url(join(ICI, 'apres', fichier + '.jpg'))}" style="width:100%;height:100%"></div>` +
			`<div style="position:absolute;left:${x}px;top:${y + h + 10}px;font:600 17px 'Segoe UI';color:#5b566b">${titre}</div>`;
		x += w + 24; ligne = Math.max(ligne, h);
	}
	const H = y + ligne + 50;
	return { W, H, html: `<!doctype html><html><head><meta charset="utf-8"><style>${police()}</style></head><body style="margin:0;width:${W}px;height:${H}px;background:#fff6dc;position:relative">${corps}</body></html>` };
}

const S = await ouvrir();
try {
	const sortie = (nom) => join('..', '..', 'retours-2', 'interface', nom);
	for (const [nom, p] of [['revue_pc.png', planche('pc', 'ordinateur', 760, 272)], ['revue_a06.png', planche('a06', 'Galaxy A06', 620, 279)], ['revue_panneaux.png', panneaux()]]) await S.photographier(p.html, sortie(nom), p.W, p.H);
} finally {
	await S.fermer();
}
