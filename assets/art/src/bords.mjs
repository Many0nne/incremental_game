// Les images des bords de rarete : un bord par pose de chaque gribouillis, a sa rarete, et les quatre bords de chaque boulette.
// Rien n'est dessine ici : chaque personnage est rejoue avec « bordRarete » a la place d'« autocollant » (voir bordure.mjs).
// Changer la rarete d'un gribouillis, c'est changer un mot dans sa liste PERSOS, puis relancer le rendu.
import { bordRarete, RARETES, MARGE } from './bordure.mjs';
import { PERSOS as DEPART } from './gribouillis.mjs';
import { PERSOS as LOT2A } from './collection.mjs';
import { PERSOS as LOT2B } from './collection2.mjs';
import { boulette, ETATS } from './boulettes.mjs';

const T = 512 + 2 * MARGE;
const usage = 'a poser derriere l\'image, meme centre, taille multipliee par 1,25';

// Cette methode permet de lister les images des bords : celles des gribouillis (une par pose), puis celles des boulettes
// (une par etat et par rarete, puisque la boulette prend la couleur de ce qu'elle contient).
export function images() {
	const out = [];
	for (const p of [...DEPART, ...LOT2A, ...LOT2B]) {
		for (const pose of ['repos', 'peinture']) {
			out.push({ groupe: 'bords', nom: `${p.nom}_${pose}_bord`, W: T, H: T, svg: p.fn(pose, bordRarete(p.rarete)), studs: [4.25, 4.25], famille: p.nom, pose, version: 'bord',
				meta: { rarete: p.rarete, pour: `gribouillis/${p.nom}_${pose}`, usage } });
		}
	}
	for (const e of ETATS) {
		for (const r of Object.keys(RARETES)) {
			out.push({ groupe: 'bords', nom: `boulette_${e.nom}_bord_${r}`, W: T, H: T, svg: boulette(e.nom, bordRarete(r)), studs: [3.75, 3.75], famille: 'boulette', pose: e.nom, version: 'bord',
				meta: { rarete: r, pour: `boulettes/boulette_${e.nom}`, usage } });
		}
	}
	return out;
}
