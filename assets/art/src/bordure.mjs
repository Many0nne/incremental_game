// Les quatre bords de rarete : gris crayonne (crayon), trait epais (feutre), halo delave (aquarelle), tube lumineux (neon).
// Un bord n'est pas dessine : il se calcule a partir de la silhouette d'un autocollant (ses calques), donc il s'applique a
// n'importe quel gribouillis sans le redessiner. On l'obtient en passant « bordRarete(rarete) » a la place de « autocollant ».
// L'image du bord est plus grande que celle de l'autocollant (marge de 64 px de chaque cote, soit 640 px pour 512) :
// meme centre, taille multipliee par 1,25, posee derriere l'autocollant.
import { f } from './style.mjs';

export const MARGE = 64;
export const RARETES = {
	crayon: { nom: 'crayon', couleur: '#8a8a99', sombre: '#63637a' },
	feutre: { nom: 'feutre', couleur: '#3ddc55', sombre: '#1c9a36' },
	aquarelle: { nom: 'aquarelle', couleur: '#2fc9ba', sombre: '#9be8df' },
	neon: { nom: 'neon', couleur: '#ff3df2', sombre: '#ffffff' },
};

// Cette methode permet de fabriquer le rendu d'un bord de rarete : elle rend une fonction de meme signature qu'« autocollant »,
// qui trace autour de la silhouette un anneau dans le style de la rarete, au lieu du dessin lui-meme.
export function bordRarete(rarete) {
	const R = RARETES[rarete];
	return (W, H, calques, o = {}) => {
		const bord = o.bord ?? 24, M = MARGE, TW = W + 2 * M, TH = H + 2 * M;
		const g = (c, corps) => (c.tr ? `<g transform="${c.tr}">${corps}</g>` : corps);
		const sil = (extra, col) => calques.map((c) => g(c,
			`<g fill="${col}" stroke="${col}" stroke-width="${f(bord + extra)}">${(c.plein || []).map((d) => `<path d="${d}"/>`).join('')}</g>` +
			`<g fill="none" stroke="${col}">${(c.trait || []).map((l) => `<path d="${l.d}" stroke-width="${f(l.w + bord + extra)}"/>`).join('')}</g>`)).join('');
		const zone = `x="${-M}" y="${-M}" width="${TW}" height="${TH}"`;
		const groupe = (corps) => `<g stroke-linecap="round" stroke-linejoin="round" transform="${o.tr || ''}">${corps}</g>`;
		let n = 0, defs = '';
		// anneau : la silhouette elargie jusqu'a t1 px du bord de l'autocollant, evidee jusqu'a t0 px (t0 < 0 : passe dessous)
		const anneau = (t0, t1, col, attrs = '') => {
			const id = `e${++n}`;
			defs += `<mask id="${id}" maskUnits="userSpaceOnUse" ${zone}><rect ${zone} fill="#fff"/>${groupe(sil(5 + 2 * t0, '#000'))}</mask>`;
			return `<g mask="url(#${id})"${attrs}>${groupe(sil(5 + 2 * t1, col))}</g>`;
		};
		// le meme tremble que l'autocollant (wobDoux de style.mjs), sur une region elargie a la marge
		const tremble = `<feTurbulence type="fractalNoise" baseFrequency="${f(5.6 / Math.max(W, H))}" numOctaves="2" seed="3" result="n"/>` +
			`<feDisplacementMap in="SourceGraphic" in2="n" scale="3.15" xChannelSelector="R" yChannelSelector="G" result="d"/>`;
		const filtre = (id, corps) => `<filter id="${id}" filterUnits="userSpaceOnUse" ${zone} color-interpolation-filters="sRGB">${corps}</filter>`;
		const grain = (seed, k, b) => `<feTurbulence type="fractalNoise" baseFrequency="0.78" numOctaves="1" seed="${seed}" result="g"/>` +
			`<feColorMatrix in="g" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 ${k} ${b}" result="ga"/><feComposite in="d" in2="ga" operator="in"/>`;
		defs += filtre('tremble', tremble);
		let corps = '';
		if (rarete === 'crayon') {
			// deux passes de mine grise, grenues, la seconde un peu decalee : un bord crayonne a la va-vite
			defs += filtre('mine', tremble + grain(8, -2.3, 1.98)) + filtre('mine2', tremble + grain(5, -2.7, 1.75));
			corps = `<g filter="url(#mine)">${anneau(-1, 10, R.couleur)}</g><g filter="url(#mine2)" opacity=".75" transform="translate(2.5,-2)">${anneau(4, 8, R.sombre)}</g>` +
				`<g filter="url(#mine2)" opacity=".6" transform="translate(-2,2.5)">${anneau(9, 13, R.couleur)}</g>`;
		} else if (rarete === 'feutre') {
			// un gros trait de feutre, plein, avec sa lisiere plus foncee
			corps = `<g filter="url(#tremble)">${anneau(-1, 14, R.couleur)}${anneau(10.5, 14, R.sombre)}</g>`;
		} else if (rarete === 'aquarelle') {
			// un halo d'aquarelle : le bord bave, s'etale inegalement et palit vers l'exterieur
			defs += filtre('lave', `<feTurbulence type="fractalNoise" baseFrequency="0.018" numOctaves="2" seed="21" result="t"/>` +
				`<feDisplacementMap in="SourceGraphic" in2="t" scale="22" xChannelSelector="R" yChannelSelector="G" result="d"/><feGaussianBlur in="d" stdDeviation="3.2" result="b"/>` +
				`<feTurbulence type="fractalNoise" baseFrequency="0.05" numOctaves="2" seed="4" result="g"/><feColorMatrix in="g" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 1.6 0.05" result="ga"/><feComposite in="b" in2="ga" operator="in"/>`);
			corps = `<g filter="url(#lave)">${anneau(-2, 34, R.sombre, ' opacity=".7"')}${anneau(-2, 21, R.couleur, ' opacity=".9"')}</g>`;
		} else {
			// un tube de neon : la lueur, le tube, et son coeur blanc
			defs += filtre('lueur', tremble + `<feGaussianBlur in="d" stdDeviation="7"/>`);
			corps = `<g filter="url(#lueur)" opacity=".85">${anneau(2, 22, R.couleur)}</g><g filter="url(#tremble)">${anneau(7, 16, R.couleur)}${anneau(10, 13, R.sombre)}</g>`;
		}
		return `<svg xmlns="http://www.w3.org/2000/svg" width="${TW}" height="${TH}" viewBox="0 0 ${TW} ${TH}">\n<defs>${defs}</defs>\n<g transform="translate(${M},${M})">${corps}</g>\n</svg>\n`;
	};
}
