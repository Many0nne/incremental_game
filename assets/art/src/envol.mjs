// La tete de Pigeon seule, recrachee par la gomme : elle vole jusqu'a lui (quete 5). La meme que sur ses epaules, plus grande.
import { autocollant } from './style.mjs';
import { teteDePigeon } from './personnages.mjs';

const COTE = 512;

// Cette methode permet de lister l'image de ce module, tete au milieu : en jeu, elle tourne autour de son centre.
export function images() {
	const C = [];
	teteDePigeon(C);
	const svg = autocollant(COTE, COTE, C, { tr: 'translate(256 256) scale(1.3) translate(-322 -197)' });
	return [{ groupe: 'personnages', nom: 'pigeon_tete_seule', W: COTE, H: COTE, svg, studs: [5, 5], famille: 'pigeon', pose: 'tete_seule', meta: { role: 'quete', quand: 'pendant la quête 5 : la gomme éclatée la recrache, elle rentre à la maison' } }];
}
