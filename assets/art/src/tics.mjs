// Le tic de Rocky (client/CharacterTics) : lui sans son dentier, au meme cadrage, et le dentier tout seul, a la meme echelle.
// Module a part, en fin de liste (build.mjs) : ajoute au milieu, il changerait les identifiants internes des SVG suivants.
import { autocollant } from './style.mjs';
import { rocky, dentier, DENTIER } from './personnages2.mjs';

// Cette methode permet de lister les images des tics des personnages.
export function images() {
	const seul = autocollant(272, 128, [{ plein: [DENTIER], art: dentier() }], { tr: 'translate(-120 -255)' });
	const commun = { groupe: 'personnages', famille: 'rocky' };
	return [
		{ ...commun, nom: 'rocky_bouche', W: 512, H: 640, svg: rocky(true), studs: [4, 5], meta: { role: 'tic', lieu: 'Dino Hill', quand: 'son dentier vient de tomber' } },
		{ ...commun, nom: 'rocky_dentier', W: 272, H: 128, svg: seul, studs: [2.125, 1], meta: { role: 'tic', lieu: 'Dino Hill', quand: 'le dentier, par terre' } },
	];
}
