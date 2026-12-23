// La fete hantee (Haunted Fair), de nuit : violet, orange, guirlandes. Son repere geant est la grande roue, en trois images
// pour qu'elle tourne : la roue (centree, a faire tourner), son support, et une nacelle a accrocher huit fois, qui reste droite.
// Avec elle : le chapiteau, trois stands, la guirlande repetable, l'arbre mort, la lune en carton, la devanture du Prize Booth.
import { rond, eclat, ruban, blob, f, TEINTE } from './style.mjs';
import { rect, poly, tourne, miroir, couleur, anneau, troue, auvent, rayures, versPixels } from './monde_kit.mjs';

const pol = (cx, cy, r, deg) => [f(cx + Math.cos((deg * Math.PI) / 180) * r), f(cy + Math.sin((deg * Math.PI) / 180) * r)];

// --- la grande roue : rayons, deux cercles, douze ampoules, et un moyeu a tete de fantome qui tourne avec elle ----------------
const RAYON_NACELLES = 178;
const ROUE = {
	w: 400, h: 400,
	pieces: [
		...[0, 45, 90, 135].map((a) => ({ d: ruban([pol(200, 200, 176, a), pol(200, 200, 176, a + 180)], 9, 9), c: 'acier' })),
		{ d: anneau(200, 200, 114, 100), c: 'orange' },
		{ d: anneau(200, 200, 190, 166), c: 'violet' },
		...Array.from({ length: 16 }, (_, i) => ({ d: rond(...pol(200, 200, 178, i * 22.5 + 11.25), 7), c: 'jaune', fin: true })),
		{ d: rond(200, 200, 48), c: 'os' },
		{ d: rond(183, 192, 9, 13), c: 'encre', plat: true, fin: true }, { d: rond(217, 192, 9, 13), c: 'encre', plat: true, fin: true },
	],
	lignes: [{ d: 'M 174 220 L 184 228 L 192 218 L 200 228 L 208 218 L 216 228 L 226 220' }],
};
const PIED = poly([126, 34], [152, 34], [246, 258], [214, 258]);
const SUPPORT = {
	w: 280, h: 262, ancreBas: true,
	pieces: [
		{ d: PIED, c: 'violet' }, { d: miroir(PIED, 140), c: 'violet' },
		{ d: rect(74, 168, 132, 14, 4), c: 'acier' },
		{ d: rect(16, 242, 248, 18, 5), c: 'orange' },
		{ d: rond(140, 34, 18), c: 'acier' }, { d: rond(140, 34, 7), c: 'jaune', fin: true },
	],
	lignes: [{ d: 'M 30 252 l 60 0', clair: true, fin: true }],
};
// la nacelle : un panier a toit rond, un petit fantome dedans qui se tient au bord
const NACELLE = {
	w: 110, h: 130,
	pieces: [
		{ d: rect(51, 4, 8, 26), c: 'acier', fin: true },
		{ d: 'M 14 46 C 14 14, 96 14, 96 46 Z', c: 'violet' },
		{ d: rect(20, 44, 6, 40), c: 'acier', fin: true }, { d: rect(84, 44, 6, 40), c: 'acier', fin: true },
		{ d: 'M 38 92 C 36 60, 44 50, 55 50 C 66 50, 74 60, 72 92 Z', c: 'blanc', fin: true },
		{ d: 'M 12 78 L 98 78 L 92 118 C 90 126, 20 126, 18 118 Z', c: 'orange' },
	],
	lignes: [{ d: 'M 30 96 L 80 96', fin: true }],
	pupilles: [{ x: 49, y: 66, r: 3.5 }, { x: 61, y: 66, r: 3.5 }],
};

// --- le chapiteau : toit raye, fanion, festons, une entree noire ou deux yeux jaunes attendent -------------------------------
const quartiers = Array.from({ length: 4 }, (_, i) => `<path d="M 240 40 L ${30 + i * 110} 206 L ${85 + i * 110} 206 Z" fill="${TEINTE.violet.base}"/>`).join('');
const pans = Array.from({ length: 4 }, (_, i) => `<path d="M ${56 + i * 100} 200 L ${106 + i * 100} 200 L ${106 + i * 100} 360 L ${56 + i * 100} 360 Z" fill="${TEINTE.violet.base}"/>`).join('');
const RIDEAU = 'M 186 356 L 186 268 C 186 244, 210 236, 240 236 C 224 270, 208 320, 206 356 Z';
const CHAPITEAU = {
	w: 480, h: 360, ancreBas: true,
	pieces: [
		{ d: rect(236, 6, 8, 46), c: 'acier', fin: true }, { d: poly([244, 8], [292, 21], [244, 36]), c: 'orange' },
		{ d: rect(56, 200, 368, 156), c: 'creme', motif: pans },
		{ d: 'M 186 356 L 186 268 C 186 228, 294 228, 294 268 L 294 356 Z', c: 'encre', plat: true },
		{ d: RIDEAU, c: 'orange' }, { d: miroir(RIDEAU, 240), c: 'orange' },
		{ d: 'M 36 196 C 120 160, 200 100, 240 44 C 280 100, 360 160, 444 196 Z', c: 'creme', motif: quartiers },
		{ d: auvent(40, 440, 190, 208, 10, 0), c: 'orange' },
		...Array.from({ length: 9 }, (_, i) => ({ d: rond(80 + i * 40, 200, 6), c: 'jaune', fin: true })),
	],
	lignes: [{ d: 'M 96 176 C 150 150, 196 116, 226 76', clair: true, fin: true }],
	yeux: [{ x: 228, y: 300, r: 9, fond: '#ffd60a' }, { x: 252, y: 300, r: 9, fond: '#ffd60a' }], pupilles: [{ x: 229, y: 302, r: 3.5 }, { x: 253, y: 302, r: 3.5 }],
};

// --- trois stands (250 x 250, 10 studs) : meme baraque, trois jeux ------------------------------------------------------------
const baraque = (teinte, comptoir) => ({
	fond: [{ d: rect(36, 60, 178, 110), c: 'creme' }, { d: rect(24, 56, 12, 190), c: 'acier' }, { d: rect(214, 56, 12, 190), c: 'acier' }],
	comptoir: [{ d: rect(14, 164, 222, 82, 5), c: comptoir }],
	toit: [{ d: auvent(18, 232, 26, 58, 6), c: 'blanc', motif: rayures(18, 232, 26, 58, 6, teinte) }],
});
const boite = (x, y) => ({ d: rect(x, y, 20, 26, 3), c: 'acier', fin: true });
const B1 = baraque('orange', 'orange');
const STAND_BOITES = { // le chamboule-tout
	w: 250, h: 250, ancreBas: true,
	pieces: [
		...B1.fond, { d: rect(60, 148, 130, 8, 2), c: 'brun', fin: true },
		boite(84, 122), boite(108, 122), boite(132, 122), boite(156, 122), boite(96, 96), boite(120, 96), boite(144, 96), boite(120, 70),
		...B1.comptoir, { d: eclat(125, 206, 30, 13, 5, 4, -1.57, 0), c: 'jaune' },
		{ d: rond(44, 158, 10), c: 'rouge', fin: true }, { d: rond(64, 160, 10), c: 'rouge', fin: true }, { d: rond(54, 146, 10), c: 'rouge', fin: true },
		...B1.toit,
	],
	lignes: [{ d: 'M 88 132 l 12 0 M 112 132 l 12 0 M 136 132 l 12 0 M 160 132 l 12 0 M 100 106 l 12 0 M 124 106 l 12 0 M 148 106 l 12 0 M 124 80 l 12 0', fin: true }],
};
const canard = (x, y) => [
	{ d: `M ${x - 20} ${y} C ${x - 22} ${y - 12}, ${x - 8} ${y - 14}, ${x} ${y - 10} C ${x + 8} ${y - 14}, ${x + 20} ${y - 12}, ${x + 20} ${y} C ${x + 14} ${y + 8}, ${x - 14} ${y + 8}, ${x - 20} ${y} Z`, c: 'jaune', fin: true },
	{ d: rond(x + 12, y - 16, 10), c: 'jaune', fin: true }, { d: poly([x + 20, y - 18], [x + 32, y - 14], [x + 20, y - 10]), c: 'orange', fin: true },
];
const B2 = baraque('violet', 'gris');
const STAND_CANARDS = { // la peche aux canards
	w: 250, h: 250, ancreBas: true,
	pieces: [
		...B2.fond,
		{ d: rect(78, 76, 6, 60), c: 'brun', fin: true }, { d: rect(166, 70, 6, 66), c: 'brun', fin: true },
		{ d: 'M 14 168 L 236 168 L 226 246 L 24 246 Z', c: 'gris' },
		{ d: rond(125, 168, 112, 20), c: 'bleu' },
		...canard(70, 166), ...canard(128, 174), ...canard(182, 164),
		...B2.toit,
	],
	lignes: [
		{ d: 'M 81 76 C 100 80, 110 110, 118 146 M 169 70 C 180 90, 186 110, 190 134', fin: true },
		{ d: 'M 40 208 l 170 0', fin: true }, { d: 'M 34 178 C 50 184, 70 186, 90 184', clair: true, fin: true },
	],
	pupilles: [{ x: 84, y: 148, r: 2.6 }, { x: 142, y: 156, r: 2.6 }, { x: 196, y: 146, r: 2.6 }],
};
const B3 = baraque('rose', 'rose');
const STAND_BARBE = { // la barbe a papa : la blanche est un fantome
	w: 250, h: 250, ancreBas: true,
	pieces: [
		...B3.fond,
		{ d: rect(72, 110, 6, 60), c: 'brun', fin: true }, { d: rect(122, 100, 6, 70), c: 'brun', fin: true }, { d: rect(172, 110, 6, 60), c: 'brun', fin: true },
		{ d: blob(75, 96, 24, 22, 3, 0.14, 9), c: 'rose' }, { d: blob(175, 96, 24, 22, 9, 0.14, 9), c: 'bleuClair' },
		{ d: 'M 100 130 C 96 96, 104 70, 125 70 C 146 70, 154 96, 150 130 L 142 122 L 134 130 L 125 122 L 116 130 L 108 122 Z', c: 'blanc' },
		...B3.comptoir,
		{ d: rect(40, 184, 170, 44, 8), c: 'blanc', fin: true },
		{ d: blob(80, 206, 13, 12, 5, 0.14, 8), c: 'rose', fin: true }, { d: blob(125, 206, 13, 12, 7, 0.14, 8), c: 'bleuClair', fin: true }, { d: blob(170, 206, 13, 12, 11, 0.14, 8), c: 'rose', fin: true },
		...B3.toit,
	],
	lignes: [{ d: 'M 120 108 C 124 112, 128 112, 132 108', fin: true }],
	pupilles: [{ x: 117, y: 94, r: 4 }, { x: 133, y: 94, r: 4 }],
};

// --- la guirlande : un fil qui pend d'un bord a l'autre, a repeter en largeur ---------------------------------------------------
const fil = (t) => { const u = 1 - t; return [f(3 * u * u * t * 130 + 3 * u * t * t * 370 + t * t * t * 500), f(u * u * u * 14 + 3 * u * u * t * 76 + 3 * u * t * t * 76 + t * t * t * 14)]; };
const AMPOULES = [0.1, 0.233, 0.366, 0.5, 0.634, 0.767, 0.9].map(fil);
const GUIRLANDE = {
	w: 500, h: 96,
	// le fil est une piece claire cernee d'encre : un simple trait d'encre disparait sur le ciel de nuit
	pieces: [{ d: ruban(Array.from({ length: 11 }, (_, i) => fil(i / 10)), 5, 5, 4), c: 'gris', fin: true }, ...AMPOULES.flatMap(([x, y], i) => [
		{ d: rect(x - 4, y - 1, 8, 9, 2), c: 'acier', fin: true },
		{ d: `M ${x - 9} ${y + 16} C ${x - 9} ${y + 6}, ${x + 9} ${y + 6}, ${x + 9} ${y + 16} C ${x + 9} ${y + 26}, ${x + 3} ${y + 32}, ${x} ${y + 32} C ${x - 3} ${y + 32}, ${x - 9} ${y + 26}, ${x - 9} ${y + 16} Z`, c: ['orange', 'jaune', 'violet', 'rose'][i % 4], fin: true },
	])],
};

// --- l'arbre mort : un creux avec deux yeux, un ballon orange accroche a une branche ---------------------------------------------
const ARBRE_MORT = {
	w: 300, h: 360, ancreBas: true,
	pieces: [
		{ d: rond(256, 34, 22, 27), c: 'orange' }, { d: poly([251, 60], [261, 60], [256, 68]), c: 'orange', fin: true },
		{ d: 'M 114 356 C 126 300, 116 252, 122 212 L 70 152 L 38 162 L 58 136 L 42 102 L 72 122 L 112 160 C 116 120, 108 80, 94 40 L 118 62 L 128 18 L 142 72 C 146 110, 152 140, 158 156 L 200 112 L 194 70 L 216 96 L 252 76 L 228 114 L 264 122 L 224 134 L 180 192 C 174 242, 178 300, 194 356 Z', c: 'acier' },
		{ d: rond(150, 256, 17, 24), c: 'encre', plat: true },
	],
	lignes: [
		{ d: 'M 256 68 C 260 72, 250 74, 252 78', fin: true },
		{ d: 'M 130 300 L 134 340 M 166 310 L 168 336 M 128 196 L 134 226', fin: true },
		{ d: 'M 126 110 C 128 140, 132 170, 138 200', clair: true, fin: true }, { d: 'M 244 22 C 248 16, 254 14, 260 16', clair: true, fin: true },
	],
	yeux: [{ x: 144, y: 252, r: 5, fond: '#ffd60a' }, { x: 157, y: 252, r: 5, fond: '#ffd60a' }], pupilles: [{ x: 145, y: 253, r: 2 }, { x: 158, y: 253, r: 2 }],
};

// --- la lune en carton : un croissant qui dort, pendu a deux ficelles, rafistole, une etoile a cote --------------------------------
const LUNE = {
	w: 300, h: 310,
	pieces: [
		{ d: rect(112, 0, 5, 62), c: 'brun', fin: true }, { d: rect(196, 0, 5, 48), c: 'brun', fin: true }, { d: rect(256, 0, 5, 96), c: 'brun', fin: true },
		{ d: 'M 198 42 C 108 30, 44 100, 52 180 C 60 262, 152 302, 236 262 C 176 262, 116 222, 116 160 C 116 100, 154 60, 198 42 Z', c: 'jaune' },
		{ d: tourne(rect(-20, -8, 40, 16, 3), -50, 0, 0, 82, 122), c: 'creme', fin: true },
		{ d: eclat(258, 114, 24, 11, 5, 3, -1.57, 0), c: 'jaune' },
	],
	lignes: [
		{ d: 'M 82 176 C 88 184, 98 184, 104 176' }, { d: 'M 96 214 C 108 226, 124 228, 136 222', fin: true },
		{ d: 'M 70 250 l 16 -10 M 150 276 l 14 -8', fin: true },
		{ d: 'M 70 150 C 74 110, 104 78, 140 64', clair: true, fin: true },
	],
	joues: [[96, 204, 10]],
};

// --- la devanture du Prize Booth : une porte ouverte (on voit dedans), deux vitrines de lots, une enseigne vierge a ampoules -------
const PORTE_PRIX = [160, 204, 100, 152];
const ENSEIGNE_PRIX = [86, 40, 248, 56];
const lot = (x) => [...[{ d: rect(x, 196, 96, 92, 5), c: 'creme' }, { d: rect(x + 7, 203, 82, 78, 2), c: 'violet', fin: true }]];
const PRIZE = {
	w: 420, h: 360, ancreBas: true,
	pieces: [
		{ d: rect(108, 92, 10, 40), c: 'acier', fin: true }, { d: rect(302, 92, 10, 40), c: 'acier', fin: true },
		{ d: troue(rect(30, 128, 360, 228, 4), ...PORTE_PRIX), c: 'orange' },
		{ d: troue(rect(148, 190, 124, 166, 6), ...PORTE_PRIX), c: 'violet' },
		...lot(40), { d: eclat(70, 246, 22, 10, 5, 3, -1.57, 0), c: 'jaune', fin: true },
		{ d: 'M 94 276 C 90 244, 98 226, 110 226 C 122 226, 130 244, 126 276 L 118 268 L 110 276 L 102 268 Z', c: 'blanc', fin: true },
		...lot(284), { d: rond(312, 252, 20), c: 'rose', fin: true }, { d: rect(340, 232, 28, 44, 5), c: 'jaune', fin: true },
		{ d: auvent(22, 398, 122, 150, 9), c: 'blanc', motif: rayures(22, 398, 122, 150, 9, 'violet') },
		{ d: rect(70, 26, 280, 84, 12), c: 'jaune' }, { d: rect(...ENSEIGNE_PRIX, 6), c: 'blanc', fin: true },
		...Array.from({ length: 8 }, (_, i) => ({ d: rond(92 + i * 34, 33, 5), c: 'orange', fin: true })),
		...Array.from({ length: 8 }, (_, i) => ({ d: rond(92 + i * 34, 103, 5), c: 'orange', fin: true })),
		{ d: eclat(210, 16, 26, 12, 5, 9, -1.57, 0), c: 'rouge' },
	],
	lignes: [
		{ d: 'M 294 244 C 304 236, 320 236, 330 246', fin: true }, { d: 'M 346 246 l 16 0 M 346 258 l 16 0', fin: true },
		{ d: 'M 40 316 l 100 0 M 284 316 l 100 0', fin: true },
	],
	pupilles: [{ x: 105, y: 244, r: 2.6 }, { x: 115, y: 244, r: 2.6 }],
};

// Cette methode permet de lister les images de la fete, avec les reperes de la roue (centre, huit points d'accroche).
export function images() {
	const pxRoue = versPixels(ROUE, 1024, 1024, 12);
	return [
		...couleur('fete', { nom: 'roue', def: ROUE, W: 1024, H: 1024, studs: [59, 59], marge: 12, reperes: () => ({ centre: pxRoue.pt(200, 200), rayonNacellesPx: Math.round(RAYON_NACELLES * pxRoue.k), nacelles: Array.from({ length: 8 }, (_, i) => pxRoue.pt(...pol(200, 200, RAYON_NACELLES, i * 45 + 22.5))) }), meta: { pied: false, note: 'tourne autour de son centre, pose sur l\'axe du support' } }),
		...couleur('fete', { nom: 'roue_support', def: SUPPORT, W: 724, H: 680, studs: [41.7, 39.2], marge: 12, reperes: (px) => ({ axe: px.pt(140, 34) }), meta: { note: 'meme echelle que la roue : son centre se pose sur « axe »' } }),
		...couleur('fete', { nom: 'nacelle', def: NACELLE, W: 300, H: 350, studs: [6.4, 7.5], marge: 10, contour: 10, reperes: (px) => ({ accroche: px.pt(55, 6) }), meta: { note: 'huit par roue, accrochees aux points « nacelles », toujours droites' } }),
		...couleur('fete', { nom: 'chapiteau', def: CHAPITEAU, W: 1024, H: 780, studs: [50, 38] }),
		...couleur('fete', { nom: 'stand_boites', def: STAND_BOITES, W: 640, H: 640, studs: [10, 10], contour: 11 }),
		...couleur('fete', { nom: 'stand_canards', def: STAND_CANARDS, W: 640, H: 640, studs: [10, 10], contour: 11 }),
		...couleur('fete', { nom: 'stand_barbe', def: STAND_BARBE, W: 640, H: 640, studs: [10, 10], contour: 11 }),
		...couleur('fete', { nom: 'guirlande', def: GUIRLANDE, W: 1024, H: 196, studs: [24, 4.6], marge: 0, contour: 9, trait: 7, usage: 'calque', meta: { repete: 'en largeur : le fil va d\'un bord a l\'autre, a la meme hauteur' } }),
		...couleur('fete', { nom: 'arbre_mort', def: ARBRE_MORT, W: 640, H: 760, studs: [12, 14.2] }),
		...couleur('fete', { nom: 'lune', def: LUNE, W: 640, H: 660, studs: [20, 20.6], meta: { pied: false, note: 'pendue dans le ciel par ses ficelles, qui montent jusqu\'au bord haut de l\'image' } }),
		...couleur('fete', { nom: 'prizebooth_devanture', def: PRIZE, W: 1024, H: 880, studs: [26, 22.3], reperes: (px) => ({ porte: px.boite(...PORTE_PRIX), texte: px.boite(...ENSEIGNE_PRIX) }), meta: { note: 'porte percee (transparente) ; enseigne vierge : le jeu ecrit « PRIZE BOOTH »' } }),
	];
}
