// La ville (Downtown). Un immeuble est une boite coloree : on y colle un calque de rez-de-chaussee (porte, vitrine), un
// calque d'etage repete autant de fois qu'il y a d'etages, et on pose un toit dessus. Les calques sont transparents et
// leurs dessins ne touchent pas les bords : ils se repetent sans raccord, sur un mur de n'importe quelle couleur.
// Avec eux : le mobilier de rue (silhouettes dressees), la devanture et l'enseigne de l'Art Shop, le kiosque aux boulettes.
import { rond, eclat, ruban, blob, TEINTE } from './style.mjs';
import { goutte } from './collection.mjs';
import { rect, poly, tourne, couleur, auvent, rayures, fenetre } from './monde_kit.mjs';

// --- quatre etages (250 x 200, soit 12,5 x 10 studs) --------------------------------------------------------------------
const volet = (x) => ({ d: rect(x, 44, 20, 96, 3), c: 'vert' });
const ETAGE_A = {
	w: 250, h: 200,
	pieces: [
		volet(24), volet(102), ...fenetre(46, 44, 54, 96), { d: rect(38, 140, 70, 10, 3), c: 'gris' },
		volet(130), volet(208), ...fenetre(152, 44, 54, 96),
		{ d: 'M 158 50 L 200 50 L 200 76 C 186 70, 176 92, 158 96 Z', c: 'creme', fin: true },
		{ d: rect(142, 134, 74, 22, 4), c: 'brun' },
		{ d: eclat(160, 128, 11, 5, 6, 3), c: 'rose', fin: true }, { d: eclat(180, 124, 11, 5, 6, 5), c: 'jaune', fin: true }, { d: eclat(199, 129, 11, 5, 6, 8), c: 'rouge', fin: true },
	],
	lignes: [
		{ d: 'M 73 50 L 73 134 M 52 92 L 94 92', fin: true },
		{ d: 'M 28 60 l 12 0 M 28 76 l 12 0 M 28 92 l 12 0 M 28 108 l 12 0 M 28 124 l 12 0 M 106 60 l 12 0 M 106 76 l 12 0 M 106 92 l 12 0 M 106 108 l 12 0 M 106 124 l 12 0', fin: true },
		{ d: 'M 134 60 l 12 0 M 134 76 l 12 0 M 134 92 l 12 0 M 134 108 l 12 0 M 212 60 l 12 0 M 212 76 l 12 0 M 212 92 l 12 0 M 212 108 l 12 0 M 212 124 l 12 0', fin: true },
		{ d: 'M 56 58 L 68 78', clair: true, fin: true },
	],
};
const ETAGE_B = {
	w: 250, h: 200,
	pieces: [
		{ d: rect(22, 36, 160, 118, 6), c: 'acier' }, { d: rect(30, 44, 144, 102, 2), c: 'bleuClair', fin: true },
		{ d: rect(16, 152, 172, 11, 3), c: 'gris' },
		{ d: rect(196, 92, 40, 36, 5), c: 'gris' }, { d: rond(216, 110, 11), c: 'acier', fin: true },
		{ d: goutte(214, 150, 0.8), c: 'bleu', fin: true },
	],
	lignes: [
		{ d: 'M 78 46 L 78 144 M 126 46 L 126 144 M 32 96 L 172 96' },
		{ d: 'M 210 104 L 222 116 M 222 104 L 210 116', fin: true }, { d: 'M 200 136 l 32 0', fin: true },
		{ d: 'M 40 56 L 60 84 M 136 104 L 150 124', clair: true, fin: true },
	],
};
const arche = (x) => `M ${x} 148 L ${x} 86 C ${x} 30, ${x + 64} 30, ${x + 64} 86 L ${x + 64} 148 Z`;
const vitreArche = (x) => `M ${x + 7} 148 L ${x + 7} 88 C ${x + 7} 42, ${x + 57} 42, ${x + 57} 88 L ${x + 57} 148 Z`;
const ETAGE_C = {
	w: 250, h: 200,
	pieces: [
		{ d: arche(40), c: 'creme' }, { d: vitreArche(40), c: 'bleuClair', fin: true },
		{ d: arche(146), c: 'creme' }, { d: vitreArche(146), c: 'encre', fin: true, plat: true },
		// le balcon : barreaux, main courante, dalle, et une plante qui deborde
		...[38, 66, 94, 122, 150, 178, 206].map((x) => ({ d: rect(x, 134, 6, 40), c: 'acier', fin: true })),
		{ d: rect(24, 126, 202, 10, 4), c: 'acier' }, { d: rect(18, 172, 214, 13, 3), c: 'gris' },
		{ d: blob(210, 108, 20, 18, 4, 0.16, 9), c: 'vert' }, { d: poly([196, 124], [224, 124], [220, 150], [200, 150]), c: 'orange' },
	],
	lignes: [
		{ d: 'M 72 46 L 72 126 M 48 92 L 96 92', fin: true },
		{ d: 'M 52 62 L 62 80', clair: true, fin: true },
	],
	yeux: [{ x: 168, y: 96, r: 9 }, { x: 190, y: 96, r: 9 }], pupilles: [{ x: 170, y: 99, r: 4 }, { x: 192, y: 99, r: 4 }],
};
const ETAGE_D = {
	w: 250, h: 200,
	pieces: [
		...fenetre(22, 40, 58, 66, { r: 6 }), ...fenetre(96, 40, 58, 66, { r: 6, vitre: 'jaune' }), ...fenetre(170, 40, 58, 66, { r: 6 }),
		{ d: 'M 176 46 L 196 46 C 196 70, 188 90, 176 100 Z', c: 'rose', fin: true }, { d: 'M 222 46 L 204 46 C 204 70, 212 90, 222 100 Z', c: 'rose', fin: true },
		// le linge qui seche sous les fenetres
		{ d: 'M 46 138 L 58 132 L 66 138 L 74 132 L 86 138 L 80 148 L 76 146 L 76 176 L 56 176 L 56 146 L 52 148 Z', c: 'rouge', fin: true },
		{ d: 'M 110 138 L 126 138 L 126 162 L 140 166 L 138 178 L 110 172 Z', c: 'blanc', fin: true },
		{ d: 'M 164 140 L 206 142 L 204 184 L 190 184 L 186 158 L 180 184 L 166 182 Z', c: 'bleu', fin: true },
	],
	lignes: [
		{ d: 'M 20 132 C 80 142, 170 146, 232 138', fin: true },
		{ d: 'M 51 46 L 51 100 M 28 73 L 74 73', fin: true },
		{ d: 'M 104 58 l 42 0 M 104 70 l 42 0 M 104 82 l 42 0 M 104 94 l 42 0', fin: true },
		{ d: 'M 30 50 L 40 66', clair: true, fin: true },
	],
};

// --- quatre rez-de-chaussee (250 x 200), pied en bas ---------------------------------------------------------------------
const RDC_A = { // le cafe : porte rouge, vitrine, auvent raye
	w: 250, h: 200,
	pieces: [
		{ d: rect(24, 76, 56, 124, 4), c: 'rouge' }, { d: rect(34, 88, 36, 50, 3), c: 'bleuClair', fin: true },
		...fenetre(100, 84, 128, 90), { d: rect(94, 172, 140, 12, 3), c: 'gris' },
		{ d: 'M 142 124 L 186 124 C 186 152, 176 160, 164 160 C 152 160, 142 152, 142 124 Z', c: 'blanc', fin: true },
		{ d: auvent(18, 232, 34, 64, 6), c: 'blanc', motif: rayures(18, 232, 34, 64, 6, 'rouge') },
	],
	lignes: [
		{ d: 'M 186 132 C 200 132, 200 148, 184 148', fin: true }, { d: 'M 154 114 c -4 -6 4 -8 0 -14 M 170 114 c -4 -6 4 -8 0 -14', fin: true },
		{ d: 'M 70 142 l 0 12', }, { d: 'M 108 94 L 124 118', clair: true, fin: true },
	],
};
const RDC_B = { // le garage : rideau a moitie leve, deux yeux dans le noir, une couronne taguee, petite porte
	w: 250, h: 200,
	pieces: [
		{ d: rect(16, 96, 36, 104, 3), c: 'bleu' },
		{ d: rect(68, 60, 164, 140, 4), c: 'encre', plat: true },
		{ d: rect(62, 52, 176, 98, 5), c: 'gris' },
		{ d: 'M 122 124 L 114 88 L 134 104 L 150 80 L 166 104 L 186 88 L 178 124 Z', c: 'rouge', fin: true },
		{ d: rond(34, 70, 10), c: 'jaune', fin: true },
	],
	lignes: [
		{ d: 'M 68 70 L 232 70 M 68 134 L 232 134', fin: true }, { d: 'M 44 150 l 0 10' },
		{ d: 'M 24 108 L 44 108 L 44 132 L 24 132 Z', fin: true },
		{ d: 'M 34 50 L 34 60', fin: true },
	],
	yeux: [{ x: 132, y: 174, r: 10 }, { x: 158, y: 174, r: 10 }], pupilles: [{ x: 135, y: 176, r: 4.5 }, { x: 161, y: 176, r: 4.5 }],
};
const cageot = (x, y) => ({ d: poly([x, y], [x + 50, y], [x + 46, y + 26], [x + 4, y + 26]), c: 'brun' });
const RDC_C = { // l'epicerie : porte verte, vitrine, auvent vert, cageots de fruits
	w: 250, h: 200,
	pieces: [
		{ d: rect(20, 78, 52, 122, 4), c: 'vert' }, { d: rect(29, 88, 34, 46, 3), c: 'bleuClair', fin: true },
		...fenetre(90, 82, 140, 80),
		{ d: rond(108, 168, 9), c: 'orange', fin: true }, { d: rond(124, 166, 9), c: 'orange', fin: true }, { d: rond(116, 158, 9), c: 'orange', fin: true },
		{ d: rond(166, 166, 9), c: 'rouge', fin: true }, { d: rond(182, 168, 9), c: 'rouge', fin: true }, { d: rond(198, 165, 9), c: 'jaune', fin: true },
		cageot(92, 172), cageot(150, 172), { d: poly([204, 170], [234, 170], [231, 198], [207, 198]), c: 'brun' },
		{ d: auvent(14, 236, 38, 66, 6), c: 'blanc', motif: rayures(14, 236, 38, 66, 6, 'vert') },
	],
	lignes: [
		{ d: 'M 98 184 l 38 0 M 156 184 l 38 0', fin: true }, { d: 'M 62 142 l 0 12' },
		{ d: 'M 98 92 L 112 112', clair: true, fin: true },
		{ d: 'M 219 170 C 214 150, 224 144, 228 132 M 219 170 C 222 152, 210 148, 208 138', fin: true },
	],
};
const RDC_D = { // l'entree d'immeuble : double porte, marches, boites aux lettres, une affiche qui se decolle
	w: 250, h: 200,
	pieces: [
		{ d: 'M 76 70 C 76 34, 174 34, 174 70 Z', c: 'creme' },
		{ d: rect(82, 70, 86, 118, 3), c: 'brun' }, { d: rect(90, 80, 30, 54, 3), c: 'bleuClair', fin: true }, { d: rect(130, 80, 30, 54, 3), c: 'bleuClair', fin: true },
		{ d: rect(66, 186, 118, 14, 3), c: 'gris' },
		{ d: rect(190, 96, 44, 60, 4), c: 'acier' },
		{ d: tourne(rect(-22, -30, 44, 60, 2), -7, 0, 0, 40, 116), c: 'blanc', fin: true },
		{ d: tourne('M -14 16 L -19 -8 L -8 2 L 0 -14 L 8 2 L 19 -8 L 14 16 Z', -7, 0, 0, 40, 116), c: 'jaune', fin: true },
		{ d: rond(125, 54, 8), c: 'jaune', fin: true },
	],
	lignes: [
		{ d: 'M 125 72 L 125 186', fin: true }, { d: 'M 116 142 l 0 10 M 134 142 l 0 10' },
		{ d: 'M 194 116 L 230 116 M 194 136 L 230 136 M 212 100 L 212 152', fin: true },
		{ d: 'M 198 106 l 8 0 M 218 106 l 8 0 M 198 126 l 8 0 M 218 126 l 8 0 M 198 146 l 8 0 M 218 146 l 8 0', fin: true },
		{ d: 'M 94 88 L 104 104', clair: true, fin: true },
	],
};

// --- deux toits (250 x 100, 12,5 x 5 studs), a dresser au bord du toit -----------------------------------------------------
const TOIT_A = { // cheminee de briques, antenne rateau, un chat qui guette
	w: 250, h: 100, ancreBas: true,
	pieces: [
		{ d: rect(34, 34, 34, 66), c: 'rouge' }, { d: rect(28, 24, 46, 14, 3), c: 'gris' },
		{ d: rect(176, 20, 6, 80), c: 'acier', fin: true }, { d: rect(154, 26, 50, 6, 2), c: 'acier', fin: true }, { d: rect(160, 42, 38, 6, 2), c: 'acier', fin: true },
		{ d: 'M 96 100 C 94 80, 100 68, 112 66 L 108 52 L 118 60 L 128 60 L 138 52 L 134 66 C 146 70, 150 84, 148 100 Z', c: 'encre', plat: true },
	],
	lignes: [{ d: 'M 36 56 L 66 56 M 36 78 L 66 78 M 50 40 L 50 56 M 44 56 L 44 78 M 58 78 L 58 98', fin: true }],
	yeux: [{ x: 114, y: 76, r: 6, fond: '#ffd60a' }, { x: 130, y: 76, r: 6, fond: '#ffd60a' }], pupilles: [{ x: 115, y: 77, r: 2.6 }, { x: 131, y: 77, r: 2.6 }],
};
const TOIT_B = { // chateau d'eau de toit sur ses pattes, et une verriere
	w: 250, h: 100, ancreBas: true,
	pieces: [
		{ d: rect(52, 70, 8, 30), c: 'acier', fin: true }, { d: rect(100, 70, 8, 30), c: 'acier', fin: true },
		{ d: rect(40, 26, 80, 48, 6), c: 'brun' }, { d: poly([34, 28], [80, 4], [126, 28]), c: 'rouge' },
		{ d: poly([150, 100], [162, 54], [228, 54], [240, 100]), c: 'acier' }, { d: poly([163, 94], [171, 64], [219, 64], [227, 94]), c: 'bleuClair', fin: true },
		{ d: 'M 186 54 C 186 42, 196 36, 204 40 L 214 36 L 208 46 C 210 50, 208 54, 204 54 Z', c: 'gris', fin: true },
	],
	lignes: [
		{ d: 'M 60 30 L 60 72 M 80 30 L 80 72 M 100 30 L 100 72', fin: true }, { d: 'M 42 50 L 118 50', fin: true },
		{ d: 'M 187 66 L 185 92 M 203 66 L 205 92', fin: true }, { d: 'M 172 72 L 176 86', clair: true, fin: true },
	],
	pupilles: [{ x: 198, y: 45, r: 2.4 }],
};

// --- le mobilier de rue : silhouettes dressees, pied en bas -----------------------------------------------------------------
const REVERBERE = {
	w: 130, h: 340, ancreBas: true,
	pieces: [
		{ d: ruban([[58, 70], [58, 44], [72, 26], [96, 26]], 12, 12), c: 'acier' },
		{ d: rect(50, 62, 16, 256), c: 'acier' }, { d: rect(36, 310, 44, 26, 5), c: 'acier' }, { d: rect(44, 150, 28, 10, 3), c: 'gris', fin: true },
		{ d: rond(98, 52, 17), c: 'jaune' }, { d: poly([74, 44], [84, 20], [112, 20], [122, 44]), c: 'acier' },
	],
	lignes: [{ d: 'M 76 74 l -4 10 M 98 80 l 0 12 M 120 74 l 4 10', fin: true }, { d: 'M 55 170 L 55 300', clair: true, fin: true }],
};
const ARBRE = {
	w: 260, h: 330, ancreBas: true,
	pieces: [
		{ d: 'M 108 326 C 116 280, 114 240, 104 196 L 84 150 L 102 142 L 122 182 L 138 136 L 158 142 L 146 200 C 142 250, 146 290, 156 326 Z', c: 'brun' },
		{ d: blob(130, 112, 116, 98, 21, 0.1, 11), c: 'vert' },
		// le cerf-volant reste coince dans les branches
		{ d: tourne(poly([0, -26], [18, 0], [0, 30], [-18, 0]), 24, 0, 0, 196, 70), c: 'rouge', fin: true },
	],
	lignes: [
		{ d: 'M 70 96 c 8 -12 22 -12 28 0 M 118 62 c 8 -12 22 -12 28 0 M 96 150 c 8 -12 22 -12 28 0 M 160 128 c 8 -12 22 -12 28 0 M 48 136 c 6 -9 16 -9 22 0', fin: true },
		{ d: 'M 186 96 C 180 112, 196 118, 188 134 C 182 146, 194 152, 190 162', fin: true },
		{ d: 'M 196 46 L 196 98 M 180 66 L 212 76', fin: true },
		{ d: 'M 46 92 C 56 56, 86 34, 118 30', clair: true, fin: true },
		{ d: 'M 124 230 L 128 300', fin: true },
	],
};
const BANC = {
	w: 230, h: 130, ancreBas: true,
	pieces: [
		{ d: rect(36, 30, 12, 98), c: 'acier' }, { d: rect(182, 30, 12, 98), c: 'acier' },
		{ d: rect(16, 14, 198, 20, 6), c: 'brun' }, { d: rect(16, 40, 198, 20, 6), c: 'brun' },
		{ d: rect(8, 72, 214, 20, 6), c: 'brun' },
	],
	lignes: [{ d: 'M 30 24 l 30 0 M 140 50 l 40 0 M 60 82 l 50 0', fin: true }, { d: 'M 24 20 l 60 0', clair: true, fin: true }],
};
const PANNEAU_RUE = {
	w: 220, h: 330, ancreBas: true,
	pieces: [
		{ d: rect(102, 20, 14, 300), c: 'acier' }, { d: rect(88, 312, 42, 16, 4), c: 'acier' }, { d: rond(109, 16, 10), c: 'jaune', fin: true },
		{ d: poly([36, 40], [176, 40], [206, 66], [176, 92], [36, 92]), c: 'bleu' },
		{ d: poly([184, 108], [44, 108], [14, 134], [44, 160], [184, 160]), c: 'vert' },
	],
	lignes: [{ d: 'M 46 50 l 1 0 M 46 82 l 1 0 M 174 118 l 1 0 M 174 150 l 1 0' }],
};
const ARRET_BUS = {
	w: 320, h: 250, ancreBas: true,
	pieces: [
		{ d: rect(48, 46, 196, 136, 3), c: 'bleuClair', fin: true },
		{ d: tourne(rect(-34, -42, 68, 84, 2), 3, 0, 0, 196, 104), c: 'blanc', fin: true },
		{ d: rect(36, 40, 12, 206), c: 'acier' }, { d: rect(244, 40, 12, 206), c: 'acier' },
		{ d: rect(64, 200, 10, 46), c: 'acier', fin: true }, { d: rect(160, 200, 10, 46), c: 'acier', fin: true }, { d: rect(56, 188, 124, 14, 5), c: 'brun' },
		{ d: 'M 14 46 C 14 26, 30 18, 50 18 L 250 18 C 268 18, 278 28, 278 46 Z', c: 'jaune' },
		{ d: rect(288, 62, 8, 184), c: 'acier', fin: true }, { d: rect(270, 12, 44, 54, 8), c: 'bleu' },
		{ d: rect(278, 24, 28, 22, 5), c: 'blanc', fin: true }, { d: rond(284, 50, 4.5), c: 'encre', plat: true, fin: true }, { d: rond(300, 50, 4.5), c: 'encre', plat: true, fin: true },
	],
	lignes: [
		{ d: 'M 172 82 C 186 70, 196 96, 208 84 C 218 76, 222 110, 206 118 C 194 124, 180 116, 176 130', fin: true },
		{ d: 'M 174 84 l 1 0 M 208 84 l 1 0 M 206 118 l 1 0 M 176 130 l 1 0' },
		{ d: 'M 60 60 L 84 96 M 64 110 L 78 132', clair: true, fin: true }, { d: 'M 284 32 l 16 0', fin: true },
		{ d: 'M 40 28 l 60 0', clair: true, fin: true },
	],
};
// passage pieton : trois bandes a plat, qui se repetent en largeur sans raccord (8 studs par repetition)
const PASSAGE = {
	w: 200, h: 200,
	pieces: [13.3, 80, 146.7].map((x) => ({ d: rect(x, 8, 40, 184, 5), c: 'blanc', fin: true })),
};

// --- l'Art Shop : devanture (calque de rez-de-chaussee, deux fois plus large) et enseigne geante ---------------------------
const bocal = (x, teinte) => [
	{ d: rect(x, 124, 30, 40, 6), c: 'bleuClair', fin: true },
	{ d: `M ${x} 142 L ${x + 30} 142 L ${x + 30} 158 C ${x + 30} 164, ${x + 30} 164, ${x + 24} 164 L ${x + 6} 164 C ${x} 164, ${x} 164, ${x} 158 Z`, c: teinte, fin: true },
	{ d: rect(x - 2, 116, 34, 10, 3), c: 'acier', fin: true },
];
const ARTSHOP = {
	w: 500, h: 200,
	pieces: [
		...fenetre(22, 84, 176, 90), { d: rect(16, 172, 188, 12, 3), c: 'gris' },
		...bocal(46, 'rouge'), ...bocal(96, 'jaune'), ...bocal(146, 'bleu'),
		{ d: rect(220, 72, 62, 128, 4), c: 'violet' }, { d: rect(230, 84, 42, 52, 3), c: 'bleuClair', fin: true },
		...fenetre(300, 84, 178, 90), { d: rect(294, 172, 190, 12, 3), c: 'gris' },
		// dans la vitrine de droite : un pot de pinceaux et un rouleau
		{ d: rect(372, 112, 8, 36), c: 'brun', fin: true }, { d: 'M 369 114 C 367 100, 372 92, 376 86 C 380 92, 385 100, 383 114 Z', c: 'rouge', fin: true },
		{ d: tourne(rect(-4, -20, 8, 40), 16, 0, 0, 392, 128), c: 'brun', fin: true }, { d: tourne('M -7 -18 C -9 -32, -4 -40, 0 -46 C 4 -40, 9 -32, 7 -18 Z', 16, 0, 0, 392, 128), c: 'bleu', fin: true },
		{ d: poly([356, 140], [404, 140], [400, 166], [360, 166]), c: 'jaune' },
		{ d: rect(420, 120, 44, 20, 8), c: 'rose' }, { d: rect(438, 138, 8, 28), c: 'acier', fin: true },
		{ d: auvent(14, 486, 30, 60, 12), c: 'blanc', motif: rayures(14, 486, 30, 60, 12, 'jaune') },
	],
	lignes: [
		{ d: 'M 272 146 l 0 12' }, { d: 'M 30 94 L 48 120 M 308 94 L 326 120', clair: true, fin: true },
	],
};
// l'enseigne : une palette geante traversee par un pinceau qui goutte, et une banderole vierge ou le jeu ecrit le nom
export const BANDEROLE = [70, 196, 260, 50];
const ENSEIGNE = {
	w: 400, h: 260, ancreBas: true,
	pieces: [
		{ d: 'M 96 96 C 96 30, 200 6, 276 30 C 346 54, 362 124, 318 160 C 292 180, 262 158, 240 168 C 214 182, 228 204, 196 204 C 130 204, 96 152, 96 96 Z', c: 'creme' },
		{ d: rond(272, 128, 18, 15), c: 'encre', plat: true },
		{ d: eclat(150, 82, 24, 16, 7, 3, 0.2), c: 'rouge' }, { d: eclat(206, 54, 22, 15, 7, 5, 0.5), c: 'jaune' }, { d: eclat(268, 68, 22, 15, 7, 8, 0.1), c: 'bleu' },
		{ d: eclat(146, 142, 21, 14, 7, 11, 0.9), c: 'vert' }, { d: eclat(206, 120, 19, 13, 7, 14, 0.4), c: 'violet' },
		// le pinceau en travers
		{ d: tourne(rect(-150, -11, 190, 22, 8), -24, 0, 0, 214, 110), c: 'brun' },
		{ d: tourne(rect(38, -15, 46, 30, 4), -24, 0, 0, 214, 110), c: 'acier' },
		{ d: tourne('M 84 -17 C 112 -22, 142 -12, 160 2 C 142 12, 112 20, 84 17 Z', -24, 0, 0, 214, 110), c: 'rouge' },
		{ d: goutte(352, 74, 1.5), c: 'rouge', fin: true },
		// la banderole
		{ d: poly([44, 204], [70, 196], [70, 246], [44, 254], [56, 230]), c: 'gris' }, { d: poly([356, 204], [330, 196], [330, 246], [356, 254], [344, 230]), c: 'gris' },
		{ d: 'M 70 196 C 140 186, 260 186, 330 196 L 330 246 C 260 236, 140 236, 70 246 Z', c: 'blanc' },
	],
	lignes: [{ d: 'M 124 70 C 140 44, 176 30, 208 28', clair: true, fin: true }],
};

// --- le kiosque aux boulettes : un toit de chapiteau coiffe d'une boulette geante, deux yeux au guichet -----------------------
const facettes = (x, y, r, seed) => blob(x, y, r, r * 0.92, seed, 0.14, 9);
const KIOSQUE = {
	w: 320, h: 370, ancreBas: true,
	pieces: [
		{ d: rect(52, 150, 216, 216, 4), c: 'creme' },
		{ d: rect(76, 172, 168, 88, 6), c: 'encre', plat: true },
		{ d: facettes(112, 236, 20, 3), c: 'os', fin: true }, { d: facettes(206, 238, 18, 7), c: 'os', fin: true },
		{ d: rect(40, 254, 240, 20, 6), c: 'brun' },
		{ d: rect(70, 290, 180, 60, 6), c: 'violet' },
		{ d: facettes(110, 320, 17, 5), c: 'os', fin: true }, { d: facettes(160, 320, 17, 9), c: 'os', fin: true }, { d: facettes(210, 320, 17, 12), c: 'os', fin: true },
		{ d: 'M 22 156 L 70 78 C 110 56, 210 56, 250 78 L 298 156 Z', c: 'blanc', motif: [0, 2, 4].map((i) => `<path d="M ${70 + i * 36} 60 L ${106 + i * 36} 60 L ${68 + (i + 1) * 46} 160 L ${22 + i * 46} 160 Z" fill="${TEINTE.violet.base}"/>`).join('') },
		{ d: facettes(160, 44, 38, 16), c: 'os' },
	],
	lignes: [
		{ d: 'M 140 30 L 158 50 L 148 70 M 158 50 L 186 44 M 176 22 L 186 44 L 180 66', fin: true },
		{ d: 'M 104 228 l 10 8 l -6 10 M 200 232 l 8 8', fin: true },
		{ d: 'M 60 262 l 70 0', clair: true, fin: true },
	],
	yeux: [{ x: 148, y: 208, r: 13 }, { x: 178, y: 208, r: 13 }], pupilles: [{ x: 151, y: 211, r: 6 }, { x: 181, y: 211, r: 6 }],
};

const ETAGES = [['etage_a', ETAGE_A, 'deux fenetres a volets verts, une jardiniere'], ['etage_b', ETAGE_B, 'grande verriere d\'atelier, un climatiseur qui goutte'], ['etage_c', ETAGE_C, 'deux fenetres en arche sur un balcon, deux yeux dans le noir'], ['etage_d', ETAGE_D, 'trois petites fenetres, le linge qui seche']];
const RDCS = [['rdc_a', RDC_A, 'le cafe'], ['rdc_b', RDC_B, 'le garage au rideau a moitie leve'], ['rdc_c', RDC_C, 'l\'epicerie'], ['rdc_d', RDC_D, 'l\'entree d\'immeuble']];

// Cette methode permet de lister les images de la ville : calques d'immeuble, toits, mobilier de rue, Art Shop et kiosque.
export function images() {
	const calque = (nom, def, quoi, extra = {}) => couleur('ville', { nom, def, W: 640, H: 512, studs: [12.5, 10], marge: 0, contour: 11, usage: 'calque', meta: { quoi, ...extra } });
	return [
		...ETAGES.flatMap(([nom, def, quoi]) => calque(nom, def, quoi, { repete: 'en hauteur et en largeur, sur un mur de n\'importe quelle couleur' })),
		...RDCS.flatMap(([nom, def, quoi]) => calque(nom, def, quoi, { repete: 'non : un par immeuble, pied au sol' })),
		...couleur('ville', { nom: 'toit_a', def: TOIT_A, W: 640, H: 280, studs: [12.5, 5.5], marge: 12, contour: 11 }),
		...couleur('ville', { nom: 'toit_b', def: TOIT_B, W: 640, H: 280, studs: [12.5, 5.5], marge: 12, contour: 11 }),
		...couleur('ville', { nom: 'reverbere', def: REVERBERE, W: 320, H: 768, studs: [5, 12] }),
		...couleur('ville', { nom: 'arbre', def: ARBRE, W: 640, H: 800, studs: [10, 12.5] }),
		...couleur('ville', { nom: 'banc', def: BANC, W: 512, H: 304, studs: [7, 4.2], contour: 11 }),
		...couleur('ville', { nom: 'panneau_rue', def: PANNEAU_RUE, W: 512, H: 752, studs: [6.5, 9.5], reperes: (px) => ({ textes: [px.boite(44, 46, 134, 40), px.boite(42, 114, 134, 40)] }), meta: { note: 'deux pancartes vierges : le jeu ecrit le nom des lieux' } }),
		...couleur('ville', { nom: 'arret_bus', def: ARRET_BUS, W: 800, H: 640, studs: [15, 12] }),
		...couleur('ville', { nom: 'passage_pieton', def: PASSAGE, W: 512, H: 512, studs: [8, 8], marge: 0, contour: 10, usage: 'sol', meta: { repete: 'en largeur' } }),
		...couleur('ville', { nom: 'artshop_devanture', def: ARTSHOP, W: 1024, H: 410, studs: [25, 10], marge: 0, contour: 11, usage: 'calque', meta: { quoi: 'rez-de-chaussee de l\'Art Shop, deux fois plus large qu\'un calque d\'immeuble' } }),
		...couleur('ville', { nom: 'artshop_enseigne', def: ENSEIGNE, W: 1024, H: 684, studs: [16, 10.7], reperes: (px) => ({ texte: px.boite(...BANDEROLE) }), meta: { note: 'banderole vierge : le jeu ecrit « ART SHOP »' } }),
		...couleur('ville', { nom: 'kiosque', def: KIOSQUE, W: 800, H: 920, studs: [12, 13.8] }),
	];
}
