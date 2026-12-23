// Les 8 dessins de page du Terrain vague. Chaque dessin : des pieces fermees (de l'arriere vers l'avant) et des traits.
// Boite locale w x h ; « pen » = couleur du crayon du contour, qui est aussi la couleur de jeu du dessin.
import { dessin, rond, placer, eclat } from './style.mjs';

const miroir = (d, cx) => placer(d, { miroir: true, cx });
const goutte = (x, y, s) => `M ${x} ${y} C ${x - 9 * s} ${y + 14 * s}, ${x - 11 * s} ${y + 26 * s}, ${x} ${y + 28 * s} C ${x + 11 * s} ${y + 26 * s}, ${x + 9 * s} ${y + 14 * s}, ${x} ${y} Z`;

// --- crane a crete -------------------------------------------------------------------------------------------------
const ORBITE = 'M 46 108 C 58 98, 86 106, 93 119 C 93 136, 80 144, 67 142 C 53 140, 44 125, 46 108 Z';
const CRANE = {
	w: 200, h: 205, pen: 'rouge',
	pieces: [
		{ d: 'M 56 82 L 44 34 L 76 58 L 80 6 L 102 50 L 121 2 L 128 52 L 158 22 L 146 82 Z', c: 'rouge' },
		{ d: 'M 100 52 C 152 52, 178 86, 174 126 C 172 148, 160 158, 150 164 L 150 182 C 150 192, 144 196, 138 196 L 62 196 C 56 196, 50 192, 50 182 L 50 164 C 40 158, 28 148, 26 126 C 22 86, 48 52, 100 52 Z', c: 'os' },
		{ d: ORBITE, c: 'encre', plat: true }, { d: miroir(ORBITE, 100), c: 'encre', plat: true },
		{ d: rond(73, 125, 7), c: 'jaune', plat: true, fin: true }, { d: rond(127, 125, 7), c: 'jaune', plat: true, fin: true },
		{ d: 'M 100 142 L 88 160 L 112 160 Z', c: 'encre', plat: true },
		{ d: 'M 92 174 L 108 174 L 108 196 L 92 196 Z', c: 'jaune', fin: true },
	],
	lignes: [{ d: 'M 58 174 L 142 174' }, { d: 'M 76 168 L 76 195', fin: true }, { d: 'M 124 168 L 124 195', fin: true }, { d: 'M 60 176 L 60 192', fin: true }, { d: 'M 140 176 L 140 192', fin: true },
		{ d: 'M 148 76 l -11 14 l 13 8 l -8 14', fin: true }, { d: 'M 96 180 l 6 0', clair: true, fin: true }],
	reflets: [[66, 78, 17, 6, -36]],
};

// --- skateboard (vu de dessous, en biais) --------------------------------------------------------------------------
const S = (d) => placer(d, { rot: -18, cx: 120, cy: 45, dx: 10, dy: 47 });
const roue = (x, y) => `M ${x - 14} ${y - 10} L ${x + 14} ${y - 10} C ${x + 19} ${y - 10}, ${x + 19} ${y + 10}, ${x + 14} ${y + 10} L ${x - 14} ${y + 10} C ${x - 19} ${y + 10}, ${x - 19} ${y - 10}, ${x - 14} ${y - 10} Z`;
const SKATE = {
	w: 260, h: 184, pen: 'rouge',
	pieces: [
		{ d: S('M 44 10 L 196 10 C 226 10, 236 30, 236 45 C 236 60, 226 80, 196 80 L 44 80 C 14 80, 4 60, 4 45 C 4 30, 14 10, 44 10 Z'), c: 'rouge' },
		{ d: S('M 86 20 L 152 20 L 126 42 L 166 42 L 90 72 L 112 50 L 76 50 Z'), c: 'jaune', fin: true },
		{ d: S('M 44 12 L 62 12 L 62 78 L 44 78 Z'), c: 'acier', fin: true }, { d: S('M 178 12 L 196 12 L 196 78 L 178 78 Z'), c: 'acier', fin: true },
		{ d: S(roue(53, 4)), c: 'blanc' }, { d: S(roue(53, 86)), c: 'blanc' }, { d: S(roue(187, 4)), c: 'blanc' }, { d: S(roue(187, 86)), c: 'blanc' },
	],
	lignes: [{ d: S('M 18 34 C 16 42, 16 50, 18 58'), clair: true }, { d: S('M 53 40 l 0 10'), fin: true }, { d: S('M 187 40 l 0 10'), fin: true },
		{ d: 'M 14 30 L 44 22', fin: true }, { d: 'M 6 52 L 30 46', fin: true }, { d: 'M 226 150 L 252 142', fin: true }, { d: 'M 214 168 L 244 160', fin: true }],
	reflets: [[200, 48, 16, 5, -18]],
};

// --- boombox (les haut-parleurs font les yeux) : declenche « la troupe accelere » ---------------------------------
const SOURCIL = 'M 24 84 L 100 100 L 98 112 L 22 98 Z';
const BOOMBOX = {
	w: 240, h: 190, pen: 'bleu',
	pieces: [
		{ d: rond(226, 12, 7), c: 'rouge', fin: true },
		{ d: 'M 58 48 C 58 12, 182 12, 182 48 L 166 48 C 166 30, 74 30, 74 48 Z', c: 'acier' },
		{ d: 'M 24 46 L 216 46 C 228 46, 234 52, 234 62 L 234 166 C 234 176, 228 182, 216 182 L 24 182 C 12 182, 6 176, 6 166 L 6 62 C 6 52, 12 46, 24 46 Z', c: 'bleu' },
		{ d: 'M 18 56 L 222 56 L 222 76 L 18 76 Z', c: 'encre', plat: true, fin: true },
		{ d: 'M 26 60 L 48 60 L 48 72 L 26 72 Z', c: 'rouge', plat: true, fin: true }, { d: 'M 54 60 L 76 60 L 76 72 L 54 72 Z', c: 'jaune', plat: true, fin: true },
		{ d: 'M 110 60 L 214 60 L 214 72 L 110 72 Z', c: 'blanc', plat: true, fin: true },
		{ d: rond(62, 130, 40), c: 'acier' }, { d: rond(178, 130, 40), c: 'acier' },
		{ d: rond(62, 130, 27), c: 'blanc', fin: true }, { d: rond(178, 130, 27), c: 'blanc', fin: true },
		{ d: rond(68, 136, 13), c: 'encre', plat: true, fin: true }, { d: rond(172, 136, 13), c: 'encre', plat: true, fin: true },
		{ d: SOURCIL, c: 'encre', plat: true }, { d: miroir(SOURCIL, 120), c: 'encre', plat: true },
		{ d: 'M 94 140 L 146 140 L 152 176 L 88 176 Z', c: 'encre', plat: true },
		{ d: 'M 97 142 L 105 160 L 113 142 L 121 160 L 129 142 L 137 160 L 143 142 Z', c: 'blanc', plat: true, fin: true },
		{ d: rond(18, 30, 8), c: 'encre', plat: true, fin: true }, { d: rond(38, 24, 8), c: 'encre', plat: true, fin: true },
	],
	lignes: [{ d: 'M 204 46 L 224 16', fin: true }, { d: 'M 25 30 L 25 6 L 45 0 L 45 24' }, { d: 'M 130 62 l 0 8 M 150 62 l 0 8 M 170 62 l 0 8 M 190 62 l 0 8', fin: true },
		{ d: 'M 16 150 l 0 20', clair: true, fin: true }, { d: 'M 104 166 L 136 166', clair: true, fin: true }],
	reflets: [[62, 130, 4, 3, 0], [166, 130, 4, 3, 0], [36, 60, 0, 0, 0]],
};

// --- rat punk -------------------------------------------------------------------------------------------------------
const RAT = {
	w: 230, h: 228, pen: 'rouge',
	pieces: [
		{ d: 'M 150 202 C 198 210, 228 182, 220 146 C 216 128, 194 128, 192 148 L 204 150 C 206 141, 209 143, 209 151 C 213 178, 188 194, 152 189 Z', c: 'rose' },
		{ d: rond(94, 46, 25), c: 'gris' }, { d: rond(142, 56, 22), c: 'gris' },
		{ d: rond(94, 48, 13), c: 'rose', plat: true, fin: true }, { d: rond(142, 58, 11), c: 'rose', plat: true, fin: true },
		{ d: 'M 98 70 L 92 14 L 110 44 L 120 0 L 130 42 L 152 12 L 146 72 Z', c: 'vert' },
		{ d: rond(88, 216, 20, 9), c: 'rose' }, { d: rond(138, 216, 20, 9), c: 'rose' },
		{ d: 'M 64 216 C 52 178, 66 138, 106 130 C 150 134, 170 174, 160 216 Z', c: 'rouge' },
		{ d: 'M 64 64 C 86 44, 126 46, 146 66 C 162 84, 160 110, 142 122 C 122 134, 88 136, 62 126 C 40 118, 18 108, 8 98 C 22 86, 44 78, 64 64 Z', c: 'gris' },
		{ d: rond(12, 97, 10), c: 'rose' },
		{ d: 'M 38 115 L 56 119 L 53 137 L 40 132 Z', c: 'blanc', fin: true },
		{ d: 'M 68 172 C 90 158, 134 158, 158 172 C 158 192, 130 190, 114 190 C 98 190, 70 194, 68 172 Z', c: 'rouge' },
		{ d: rond(74, 180, 10), c: 'rose', fin: true }, { d: rond(152, 180, 10), c: 'rose', fin: true },
	],
	lignes: [{ d: 'M 78 76 L 114 82' }, { d: 'M 28 110 C 42 122, 62 124, 80 114' }, { d: 'M 32 102 L 4 116', fin: true }, { d: 'M 36 108 L 14 128', fin: true },
		{ d: 'M 124 60 l 16 12 M 128 56 l -4 9 M 136 61 l -4 9', fin: true }, { d: 'M 112 134 L 112 160', fin: true }, { d: 'M 47 118 L 46 134', fin: true },
		{ d: 'M 158 40 l 9 -8 l 7 7 l -11 10 l -5 -5 l 8 -7', fin: true }],
	yeux: [[96, 90, 13]], pupilles: [[92, 93, 6]],
	reflets: [[120, 62, 14, 5, 24]],
};

// --- requin a dents -------------------------------------------------------------------------------------------------
const REQUIN = {
	w: 256, h: 190, pen: 'bleu',
	pieces: [
		{ d: 'M 196 96 C 214 74, 234 58, 250 52 C 242 78, 242 104, 252 134 C 232 126, 212 114, 196 106 Z', c: 'bleu' },
		{ d: 'M 108 52 C 120 24, 144 8, 164 4 C 156 26, 158 44, 168 60 Z', c: 'bleu' },
		{ d: 'M 120 128 C 124 152, 142 170, 162 178 C 160 160, 154 142, 148 126 Z', c: 'bleu' },
		{ d: 'M 8 92 C 30 60, 78 42, 126 44 C 166 46, 192 70, 206 100 C 192 128, 162 150, 120 154 C 92 156, 68 152, 48 144 C 60 132, 70 122, 76 112 C 54 108, 30 102, 8 92 Z', c: 'bleu' },
		{ d: 'M 48 144 C 68 152, 92 156, 120 154 C 152 150, 178 136, 198 112 C 172 128, 132 136, 98 134 C 78 134, 62 138, 48 144 Z', c: 'blanc', fin: true },
		{ d: 'M 12 94 C 34 104, 56 108, 76 112 C 72 124, 62 134, 50 143 C 38 130, 24 112, 12 94 Z', c: 'rose', plat: true },
		{ d: 'M 14 94 L 26 110 L 32 100 L 42 114 L 48 104 L 58 118 L 62 108 L 76 112 C 54 108, 34 102, 14 94 Z', c: 'blanc', plat: true, fin: true },
		{ d: 'M 50 143 L 53 128 L 60 137 L 64 122 L 70 129 L 76 112 C 72 124, 62 134, 50 143 Z', c: 'blanc', plat: true, fin: true },
	],
	lignes: [{ d: 'M 70 60 L 104 72' }, { d: 'M 130 88 c -7 10 -7 22 0 30', fin: true }, { d: 'M 144 86 c -7 10 -7 22 0 30', fin: true }, { d: 'M 158 86 c -7 9 -7 20 0 28', fin: true },
		{ d: 'M 172 58 l 16 14 M 176 54 l -5 9 M 184 60 l -5 9', fin: true }, { d: 'M 22 86 l 2 2', fin: true }],
	yeux: [[88, 80, 12]], pupilles: [[85, 83, 5.5]],
	reflets: [[100, 56, 22, 5, -8]],
};

// --- bombe de peinture vivante : declenche « pluie de peinture » ---------------------------------------------------
const BOMBE = {
	w: 196, h: 228, pen: 'jaune',
	pieces: [
		{ d: 'M 118 24 C 130 4, 156 6, 160 24 C 180 22, 188 44, 172 54 C 166 66, 142 64, 136 52 C 120 52, 110 38, 118 24 Z', c: 'rose' },
		{ d: goutte(150, 70, 0.8), c: 'rose', fin: true }, { d: goutte(172, 84, 0.65), c: 'rose', fin: true },
		{ d: 'M 80 12 L 100 12 L 102 30 L 78 30 Z', c: 'blanc', fin: true },
		{ d: 'M 68 28 L 112 28 L 112 48 L 68 48 Z', c: 'acier' },
		{ d: 'M 46 68 C 46 44, 134 44, 134 68 Z', c: 'gris' },
		{ d: 'M 44 66 L 136 66 L 136 196 C 136 206, 44 206, 44 196 Z', c: 'jaune' },
		{ d: 'M 44 200 C 30 200, 26 226, 44 226 L 82 226 C 92 226, 90 204, 78 200 Z', c: 'bleu' }, { d: 'M 102 200 C 90 204, 88 226, 98 226 L 136 226 C 154 226, 150 200, 136 200 Z', c: 'bleu' },
		{ d: 'M 44 154 L 136 154 L 136 190 L 44 190 Z', c: 'rouge', fin: true },
		{ d: 'M 94 156 L 78 174 L 90 174 L 84 190 L 104 168 L 91 168 Z', c: 'blanc', plat: true, fin: true },
		{ d: 'M 58 114 C 74 146, 106 146, 122 114 Z', c: 'encre', plat: true },
		{ d: 'M 62 116 L 70 129 L 78 116 L 86 129 L 94 116 L 102 129 L 110 116 L 118 116 Z', c: 'blanc', plat: true, fin: true },
		{ d: rond(22, 66, 10), c: 'jaune' }, { d: rond(160, 150, 10), c: 'jaune' },
	],
	lignes: [{ d: 'M 44 112 C 28 106, 20 92, 22 76' }, { d: 'M 136 114 C 152 118, 160 130, 160 141' }, { d: 'M 54 72 L 86 84' }, { d: 'M 126 72 L 94 84' },
		{ d: 'M 106 20 l 8 -3', fin: true }, { d: 'M 40 218 l 44 0', clair: true, fin: true }, { d: 'M 98 218 l 44 0', clair: true, fin: true }],
	yeux: [[72, 94, 13], [108, 94, 13]], pupilles: [[75, 97, 6], [105, 97, 6]],
	reflets: [[56, 132, 4, 16, 0], [132, 20, 9, 4, -24]],
};

// --- monster truck --------------------------------------------------------------------------------------------------
const TRUCK = {
	w: 256, h: 200, pen: 'jaune',
	pieces: [
		{ d: 'M 30 52 C 20 40, 30 24, 44 28 C 50 14, 74 18, 72 34 C 84 36, 84 54, 72 56 L 40 56 C 34 56, 32 54, 30 52 Z', c: 'gris', fin: true },
		{ d: 'M 44 100 L 44 54 L 60 54 L 60 100 Z', c: 'acier', fin: true },
		{ d: 'M 30 98 L 62 98 L 78 58 C 82 50, 88 46, 96 46 L 152 46 C 162 46, 168 50, 172 58 L 186 94 L 224 98 C 236 100, 240 106, 240 114 L 240 128 L 26 128 L 22 112 C 22 104, 24 98, 30 98 Z', c: 'jaune' },
		{ d: 'M 90 60 L 150 60 C 156 60, 160 62, 162 68 L 172 94 L 78 94 Z', c: 'bleuClair', fin: true },
		{ d: 'M 30 110 C 60 100, 82 114, 106 104 C 98 114, 122 114, 142 106 C 132 120, 102 126, 72 124 C 54 124, 40 120, 30 110 Z', c: 'rouge', fin: true },
		{ d: 'M 204 102 L 240 106 L 240 126 L 204 126 Z', c: 'blanc', fin: true },
		{ d: eclat(64, 154, 44, 37, 12, 11, 0, 0.08), c: 'encre', plat: true }, { d: eclat(186, 154, 44, 37, 12, 12, 0.2, 0.08), c: 'encre', plat: true },
		{ d: rond(64, 154, 22), c: 'gris', fin: true }, { d: rond(186, 154, 22), c: 'gris', fin: true },
		{ d: rond(64, 154, 8), c: 'jaune', plat: true, fin: true }, { d: rond(186, 154, 8), c: 'jaune', plat: true, fin: true },
	],
	lignes: [{ d: 'M 206 104 L 212 116 L 218 105 L 224 117 L 230 106 L 236 118', fin: true }, { d: 'M 96 66 L 122 74' }, { d: 'M 154 66 L 130 74' },
		{ d: 'M 126 60 L 126 94', fin: true }, { d: 'M 48 154 l 8 0 M 72 154 l 8 0 M 64 138 l 0 8 M 64 162 l 0 8', fin: true }, { d: 'M 170 154 l 8 0 M 194 154 l 8 0 M 186 138 l 0 8 M 186 162 l 0 8', fin: true }],
	yeux: [[108, 80, 9], [142, 80, 9]], pupilles: [[111, 82, 4.2], [145, 82, 4.2]],
	reflets: [[104, 52, 22, 3.5, 0]],
};

// --- oeil volant ----------------------------------------------------------------------------------------------------
const AILE = 'M 78 86 C 56 50, 26 38, 4 44 C 16 58, 18 70, 12 86 C 26 80, 36 82, 42 94 C 50 86, 60 88, 66 100 Z';
const CORNE = 'M 84 58 L 72 22 L 102 46 Z';
const OEIL = {
	w: 230, h: 196, pen: 'bleu',
	pieces: [
		{ d: AILE, c: 'violet' }, { d: miroir(AILE, 115), c: 'violet' },
		{ d: 'M 104 176 L 92 190 L 116 194 Z', c: 'rouge', fin: true },
		{ d: CORNE, c: 'jaune' }, { d: miroir(CORNE, 115), c: 'jaune' },
		{ d: rond(115, 100, 52), c: 'blanc' },
		{ d: rond(115, 106, 28), c: 'bleu', fin: true },
		{ d: 'M 115 86 C 124 92, 126 118, 115 126 C 104 118, 106 92, 115 86 Z', c: 'encre', plat: true, fin: true },
		{ d: 'M 62 98 C 62 52, 168 44, 168 92 C 140 70, 92 76, 62 98 Z', c: 'violet' },
	],
	lignes: [{ d: 'M 115 152 C 118 162, 112 170, 106 178', sous: 5 }, { d: 'M 24 58 C 34 62, 44 72, 48 86', fin: true }, { d: 'M 206 58 C 196 62, 186 72, 182 86', fin: true },
		{ d: 'M 78 128 c 6 4 10 10 12 16', fin: true }, { d: 'M 152 128 c -6 4 -10 10 -12 16', fin: true }],
	reflets: [[104, 96, 6, 4, -30], [84, 70, 16, 5, -28]],
};

// taille : image en pixels et taille conseillee en studs (64 px par stud)
export const DESSINS = [
	{ nom: 'crane', def: CRANE, px: 384, studs: 6, taille: 'petit', couleur: 'rouge' },
	{ nom: 'bombe', def: BOMBE, px: 384, studs: 6, taille: 'petit', couleur: 'jaune', effet: 'pluie de peinture autour' },
	{ nom: 'oeil', def: OEIL, px: 384, studs: 6, taille: 'petit', couleur: 'bleu' },
	{ nom: 'skate', def: SKATE, px: 512, studs: 8, taille: 'moyen', couleur: 'rouge' },
	{ nom: 'boombox', def: BOOMBOX, px: 512, studs: 8, taille: 'moyen', couleur: 'bleu', effet: 'la troupe accelere' },
	{ nom: 'rat', def: RAT, px: 512, studs: 8, taille: 'moyen', couleur: 'rouge' },
	{ nom: 'requin', def: REQUIN, px: 512, studs: 8, taille: 'moyen', couleur: 'bleu' },
	{ nom: 'truck', def: TRUCK, px: 512, studs: 8, taille: 'moyen', couleur: 'jaune' },
];

// Cette methode permet de lister les images des dessins de page : pour chacun, un « trait » et un « rempli » superposables.
export function images() {
	const out = [];
	for (const D of DESSINS) {
		for (const version of ['trait', 'rempli']) {
			out.push({
				groupe: 'page', nom: `${D.nom}_${version}`, W: D.px, H: D.px, svg: dessin(D.def, version, D.px, D.px, { marge: D.px * 0.07 }),
				studs: [D.studs, D.studs], famille: D.nom, version, taille: D.taille, couleur: D.couleur, effet: D.effet,
			});
		}
	}
	return out;
}
