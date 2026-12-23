// Essai rapide, pour regarder un ecran pendant qu'on le dessine (sorties dans maquettes/essais/).
// Usage : node assets/art/maquettes/essai.mjs pc moitie | tel plein | gros | bestiaire [pc|tel]
import { ouvrir, police } from './outils.mjs';
import { ecran, page, ECRANS, grosPlan } from './hud.mjs';
import { ecranBestiaire } from './bestiaire.mjs';

globalThis.POLICE = police();
const [app = 'pc', etat = 'moitie'] = process.argv.slice(2);
const S = await ouvrir();
try {
	if (app === 'gros') {
		const etats = ['vide', 'moitie', 'plein', 'jaune'];
		const html = ['A', 'B', 'C'].map((d, j) => etats.map((e, i) => `<div style="position:absolute;left:${i * 490 + 10}px;top:${j * 250 + 10}px">${grosPlan(d, e, 480, 240, 1)}</div>`).join('')).join('');
		await S.photographier(page(1970, 760, html), 'essais/gros.png', 1970, 760);
	} else if (app === 'bestiaire') {
		for (const a of etat === 'moitie' ? ['pc', 'tel'] : [etat]) {
			const { W, H } = ECRANS[a];
			for (const d of ['A', 'B']) await S.photographier(page(W, H, ecranBestiaire(d, a)), `essais/bestiaire_${d}_${a}.png`, W, H, a === 'tel' ? 2 : 1);
		}
	} else {
		const { W, H } = ECRANS[app];
		for (const d of ['A', 'B', 'C']) await S.photographier(page(W, H, ecran(d, app, etat)), `essais/${d}_${app}_${etat}.png`, W, H, app === 'tel' ? 2 : 1);
	}
} finally {
	await S.fermer();
}
