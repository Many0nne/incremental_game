// Les petits signes de la collection : couleur d'un gribouillis (flamme, goutte, eclair, tache), etoile gagnee ou a gagner, et
// le carnet du bouton, et le pinceau de la barre d'inventaire. Images de 128 px, affichees tres petites : une forme simple, un gros contour, un seul reflet.
import { document_, ENCRE, TEINTE, eclat } from './style.mjs';

// Cette methode permet de dessiner un signe plein : contour d'encre, aplat, ombre en bas a droite, reflet blanc.
function signe(d, teinte, reflet) {
	const T = TEINTE[teinte];
	return document_(128, 128, `<defs><clipPath id="s"><path d="${d}"/></clipPath></defs><g filter="url(#wobDoux)" stroke-linejoin="round" stroke-linecap="round">` +
		`<path d="${d}" fill="#fff" stroke="#fff" stroke-width="22"/><path d="${d}" fill="${T.dark}" stroke="${ENCRE}" stroke-width="13"/>` +
		`<g clip-path="url(#s)"><path d="${d}" fill="${T.base}" transform="translate(-6,-7)"/></g><path d="${reflet}" fill="none" stroke="#fff" stroke-width="7" opacity=".85"/></g>`, { tremble: 5 });
}

const FLAMME = 'M 66 14 C 70 34, 100 48, 100 78 C 100 100, 84 113, 64 113 C 44 113, 28 100, 28 78 C 28 62, 38 54, 42 40 C 50 44, 53 50, 54 56 C 62 46, 66 32, 66 14 Z';
const GOUTTE = 'M 64 13 C 74 34, 99 54, 99 79 C 99 100, 84 114, 64 114 C 44 114, 29 100, 29 79 C 29 54, 54 34, 64 13 Z';
const ECLAIR = 'M 76 12 L 28 70 L 57 71 L 46 116 L 100 52 L 69 51 Z';

// Cette methode permet de tracer une etoile a cinq branches bien grasses, lisible a 12 pixels.
function etoile() {
	const pts = [];
	for (let i = 0; i < 10; i++) {
		const a = -Math.PI / 2 + (i * Math.PI) / 5, r = i % 2 ? 27 : 52;
		pts.push(`${(64 + Math.cos(a) * r).toFixed(1)} ${(67 + Math.sin(a) * r).toFixed(1)}`);
	}
	return `M ${pts.join(' L ')} Z`;
}

// Cette methode permet de dessiner l'etoile qui reste a gagner : la meme silhouette, en papier gris cerne au crayon.
function etoileVide() {
	const d = etoile();
	return document_(128, 128, `<g filter="url(#wobDoux)" stroke-linejoin="round"><path d="${d}" fill="#fff" stroke="#fff" stroke-width="22"/>` +
		`<path d="${d}" fill="#e6e8f0" stroke="${TEINTE.gris.dark}" stroke-width="8"/></g>`, { tremble: 5 });
}

// Cette methode permet de dessiner la tache des violets, qui vont partout : les trois couleurs dans une meme eclaboussure.
function tache() {
	const d = eclat(64, 64, 52, 36, 7, 5, 0.2, 0.12);
	const part = (x, y, teinte) => `<circle cx="${x}" cy="${y}" r="38" fill="${TEINTE[teinte].base}"/>`;
	return document_(128, 128, `<defs><clipPath id="s"><path d="${d}"/></clipPath></defs><g filter="url(#wobDoux)" stroke-linejoin="round">` +
		`<path d="${d}" fill="#fff" stroke="#fff" stroke-width="20"/><path d="${d}" fill="${TEINTE.violet.base}" stroke="${ENCRE}" stroke-width="13"/>` +
		`<g clip-path="url(#s)">${part(34, 40, 'rouge')}${part(96, 42, 'bleu')}${part(64, 104, 'jaune')}<circle cx="64" cy="64" r="17" fill="${TEINTE.violet.base}"/></g></g>`, { tremble: 5 });
}

// Cette methode permet de dessiner le carnet du bouton : couverture rouge, spirale, un autocollant qui tire la langue.
function carnet() {
	const T = TEINTE.rouge;
	const spirale = [30, 50, 70, 90].map((y) => `<path d="M 34 ${y} C 18 ${y - 8}, 12 ${y + 6}, 28 ${y + 5}" fill="none" stroke="${ENCRE}" stroke-width="7"/>`).join('');
	return document_(128, 128, `<g filter="url(#wobDoux)" stroke-linejoin="round" stroke-linecap="round">` +
		`<path d="M 38 20 L 114 24 L 110 114 L 34 108 Z" fill="#fff" stroke="${ENCRE}" stroke-width="8"/>` +
		`<path d="M 30 12 L 104 12 L 104 104 L 30 104 Z" fill="${T.base}" stroke="${ENCRE}" stroke-width="9"/><path d="M 95 18 L 95 98" stroke="${T.dark}" stroke-width="8"/>` +
		`<circle cx="66" cy="56" r="25" fill="#fff" stroke="${ENCRE}" stroke-width="7"/><circle cx="58" cy="51" r="5.5" fill="${ENCRE}"/><circle cx="75" cy="51" r="5.5" fill="${ENCRE}"/>` +
		`<path d="M 54 63 C 60 70, 72 70, 79 62" fill="none" stroke="${ENCRE}" stroke-width="6"/><path d="M 65 68 C 64 82, 78 82, 75 66 Z" fill="${TEINTE.rose.base}" stroke="${ENCRE}" stroke-width="4"/>${spirale}</g>`, { tremble: 5 });
}

// Cette methode permet de dessiner le pinceau de la barre d'inventaire de Roblox : celui du joueur (manche de bois, virole, poils charges de
// rouge), tres epaissi. Le bord blanc d'autocollant le detache du fond sombre de la case.
function pinceau() {
	const bois = TEINTE.brun, rouge = TEINTE.rouge, acier = TEINTE.gris;
	const manche = 'M 49 4 C 49 -14, 79 -14, 79 4 L 79 56 L 49 56 Z';
	const virole = 'M 42 54 L 86 54 L 88 76 L 40 76 Z';
	const poils = 'M 40 76 L 88 76 C 102 98, 90 122, 62 144 C 40 126, 26 98, 40 76 Z';
	const peinture = 'M 28 94 C 42 86, 50 104, 61 95 C 72 86, 80 102, 100 91 C 100 112, 84 128, 62 144 C 44 130, 32 112, 28 94 Z';
	const formes = [manche, virole, poils];
	const plein = (d, teinte) => `<path d="${d}" fill="${teinte}" stroke="${ENCRE}" stroke-width="8"/>`;
	return document_(128, 128, `<defs><clipPath id="s"><path d="${poils}"/></clipPath></defs><g filter="url(#wobDoux)" stroke-linejoin="round" stroke-linecap="round"><g transform="translate(64 64) rotate(42) scale(.8) translate(-64 -66)">` +
		formes.map((d) => `<path d="${d}" fill="#fff" stroke="#fff" stroke-width="21"/>`).join('') +
		plein(manche, '#eaa75c') + `<path d="M 72 6 L 72 48" stroke="${bois.base}" stroke-width="8"/>` +
		plein(poils, TEINTE.creme.base) + `<g clip-path="url(#s)"><path d="${peinture}" fill="${rouge.base}"/><path d="M 88 104 C 85 116, 76 126, 65 134" fill="none" stroke="${rouge.dark}" stroke-width="8"/></g>` +
		`<path d="${poils}" fill="none" stroke="${ENCRE}" stroke-width="8"/>` +
		plein(virole, acier.base) + `<path d="M 53 62 L 52 69" stroke="#fff" stroke-width="7"/></g></g>`, { tremble: 5 });
}

// Cette methode permet de lister les signes de la collection.
export function images() {
	const image = (nom, svg, usage) => ({ groupe: 'interface', nom, W: 128, H: 128, svg, meta: { usage } });
	return [
		image('signe_rouge', signe(FLAMME, 'rouge', 'M 44 76 C 43 86, 47 94, 53 98'), 'gribouillis qui court d\'abord au rouge'),
		image('signe_bleu', signe(GOUTTE, 'bleu', 'M 44 76 C 43 86, 47 94, 53 98'), 'gribouillis qui court d\'abord au bleu'),
		image('signe_jaune', signe(ECLAIR, 'jaune', 'M 68 34 L 46 60'), 'gribouillis qui court d\'abord au jaune'),
		image('signe_tous', tache(), 'gribouillis violet : il va partout'),
		image('etoile', signe(etoile(), 'jaune', 'M 60 36 L 52 54'), 'etoile gagnee par des doublons'),
		image('etoile_vide', etoileVide(), 'etoile a gagner, meme cadrage'),
		image('carnet', carnet(), 'bouton qui ouvre le carnet'),
		image('pinceau', pinceau(), 'case du pinceau dans la barre d\'inventaire de Roblox (fond sombre)'),
	];
}
