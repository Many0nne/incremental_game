// Le butin que lache un monstre vaincu : un jeton piece, une goutte d'encre, une mini-boulette. Images de 128 px, ramassees
// au sol et affichees tres petites (24 px) : une seule forme, un gros contour, un bord blanc d'autocollant, un seul reflet.
import { document_, ENCRE, TEINTE, rond, eclat } from './style.mjs';

const BLANC = (d, w = 22) => `<path d="${d}" fill="#fff" stroke="#fff" stroke-width="${w}"/>`;
const groupe = (corps, defs = '') => document_(128, 128, `<defs>${defs}</defs><g filter="url(#wobDoux)" stroke-linejoin="round" stroke-linecap="round">${corps}</g>`, { tremble: 5 });

// Cette methode permet de dessiner le jeton piece : un rond d'or a tranche sombre, une etoile frappee au milieu.
function jeton() {
	const T = TEINTE.jaune, d = rond(64, 66, 46), etoile = eclat(62, 62, 23, 10, 5, 7, -1.57, 0);
	return groupe(BLANC(d) + `<path d="${d}" fill="${T.dark}" stroke="${ENCRE}" stroke-width="13"/><g clip-path="url(#j)"><path d="${rond(60, 60, 46)}" fill="${T.base}"/></g>` +
		`<path d="${rond(61, 62, 33)}" fill="none" stroke="${T.dark}" stroke-width="5"/><path d="${etoile}" fill="${T.light}" stroke="${ENCRE}" stroke-width="6"/>` +
		`<path d="M 32 52 C 36 38, 46 30, 58 27" fill="none" stroke="#fff" stroke-width="7" opacity=".9"/>`, `<clipPath id="j"><path d="${d}"/></clipPath>`);
}

// Cette methode permet de dessiner la goutte d'encre : les trois peintures du jeu dans une meme goutte, rouge en haut, bleu au fond.
function goutte() {
	const d = 'M 64 10 C 76 34, 104 54, 104 80 C 104 103, 86 118, 64 118 C 42 118, 24 103, 24 80 C 24 54, 52 34, 64 10 Z';
	const vague = (y, couleur) => `<path d="M 0 ${y} C 22 ${y - 12}, 42 ${y + 12}, 64 ${y} C 86 ${y - 12}, 106 ${y + 12}, 128 ${y} L 128 128 L 0 128 Z" fill="${couleur}" stroke="${ENCRE}" stroke-width="5"/>`;
	// reduite autour de son centre : la pointe et le bord blanc tiennent dans l'image
	return groupe(`<g transform="translate(64 66) scale(.84) translate(-64 -66)">` + BLANC(d) + `<path d="${d}" fill="${TEINTE.rouge.base}" stroke="${ENCRE}" stroke-width="14"/><g clip-path="url(#g)">${vague(66, TEINTE.jaune.base)}${vague(92, TEINTE.bleu.base)}</g>` +
		`<path d="${d}" fill="none" stroke="${ENCRE}" stroke-width="14"/><path d="M 42 74 C 41 86, 45 96, 52 102" fill="none" stroke="#fff" stroke-width="7" opacity=".9"/></g>`, `<clipPath id="g"><path d="${d}"/></clipPath>`);
}

// Cette methode permet de dessiner la mini-boulette : la boule de papier froisse des boulettes, en plus simple, deux yeux au fond d'un pli.
function boulette() {
	const d = 'M 30 62 L 44 30 L 74 18 L 100 34 L 112 66 L 100 100 L 70 114 L 38 104 L 20 82 Z';
	const pli = '#8a93ad';
	return groupe(BLANC(d) + `<path d="${d}" fill="#fffdf5" stroke="${ENCRE}" stroke-width="12"/>` +
		`<path d="M 74 18 L 62 58 L 30 62 Z" fill="#dfe5f0"/><path d="M 62 58 L 100 100 L 70 114 L 38 104 Z" fill="#dfe5f0"/>` +
		`<path d="M 74 18 L 62 58 L 30 62 M 62 58 L 112 66 M 62 58 L 70 114 M 62 58 L 38 104" fill="none" stroke="${pli}" stroke-width="4.5"/>` +
		`<path d="M 76 34 L 98 46 M 80 46 L 102 58" fill="none" stroke="#7fb4e6" stroke-width="4" opacity=".9"/>` +
		`<path d="${d}" fill="none" stroke="${ENCRE}" stroke-width="12"/><circle cx="78" cy="82" r="7" fill="${ENCRE}"/><circle cx="96" cy="78" r="6" fill="${ENCRE}"/>`);
}

// Cette methode permet de lister les trois jetons de butin.
export function images() {
	const image = (nom, svg, usage) => ({ groupe: 'butin', nom, W: 128, H: 128, svg, studs: [2, 2], meta: { usage } });
	return [
		image('jeton_piece', jeton(), 'butin : des pièces'),
		image('goutte_encre', goutte(), 'butin : de l\'encre, aux trois couleurs du jeu'),
		image('mini_boulette', boulette(), 'butin rare : une boulette'),
	];
}
