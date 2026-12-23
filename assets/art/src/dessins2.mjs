// Les dessins de page du lot 3 : la banane punk (petit) et le chat de gouttiere (moyen), tous deux jaunes.
// Meme construction que dessins.mjs : des pieces fermees, de l'arriere vers l'avant, puis des traits.
import { dessin, rond, ruban, placer, absolu } from './style.mjs';

// --- banane punk : crete rose le long du dos, collier cloute, rangers, langue tiree ---------------------------------
const B = (d) => placer(absolu(d), { dx: -58 });
const BANANE = {
	w: 164, h: 244, pen: 'jaune',
	pieces: [
		{ d: B('M 104 36 L 116 2 L 128 36 L 152 10 L 150 52 L 182 34 L 168 72 L 200 66 L 178 96 C 170 68, 144 42, 104 36 Z'), c: 'rose' },
		{ d: B('M 88 226 C 78 228, 76 240, 86 240 L 116 240 L 116 224 Z'), c: 'encre', plat: true }, { d: B('M 130 224 L 130 240 L 162 240 C 172 240, 170 228, 160 226 Z'), c: 'encre', plat: true },
		{ d: B('M 92 46 L 86 22 L 106 18 L 110 36 Z'), c: 'brun', fin: true },
		{ d: B('M 108 30 C 154 38, 184 82, 182 130 C 180 176, 150 206, 110 214 C 100 216, 94 208, 100 200 C 114 180, 116 152, 114 124 C 112 92, 102 64, 94 46 C 92 36, 100 28, 108 30 Z'), c: 'jaune' },
		{ d: B(rond(103, 207, 8)), c: 'brun', fin: true },
		{ d: B('M 107 180 C 128 188, 152 184, 171 170 L 175 181 C 156 195, 127 200, 104 192 Z'), c: 'encre', plat: true },
		{ d: B('M 126 128 C 140 136, 156 136, 168 124 C 169 140, 157 149, 147 149 C 136 149, 128 141, 126 128 Z'), c: 'encre', plat: true },
		{ d: B('M 130 131 L 136 140 L 142 133 L 148 142 L 154 132 L 160 137 L 165 127 C 154 137, 140 137, 130 131 Z'), c: 'blanc', plat: true, fin: true },
		{ d: B('M 143 142 C 143 159, 159 159, 159 142 C 156 136, 146 136, 143 142 Z'), c: 'rose', fin: true },
		{ d: B(rond(210, 100, 12)), c: 'jaune' }, { d: B(rond(74, 172, 12)), c: 'jaune' },
	],
	lignes: [
		{ d: B('M 182 142 C 196 136, 204 124, 208 110') }, { d: B('M 114 138 C 98 144, 86 152, 78 162') },
		{ d: B('M 116 208 L 106 226') }, { d: B('M 134 204 L 142 226') },
		{ d: B('M 108 76 L 142 87') }, { d: B('M 176 84 L 155 91') },
		{ d: B('M 122 189 l 2 0 M 140 191 l 2 0 M 158 185 l 2 0'), clair: true, fin: true },
		{ d: B('M 151 144 l 0 9'), fin: true }, { d: B('M 104 50 l 10 14 M 104 62 l 10 -8'), fin: true },
		{ d: B('M 198 120 l 14 6'), fin: true }, { d: B('M 201 114 l 2 0 M 209 118 l 2 0'), clair: true, fin: true },
		{ d: B('M 84 234 l 30 0 M 132 234 l 34 0'), clair: true, fin: true },
		{ d: B('M 110 126 c -8 2 -10 12 -2 14 c 6 0 6 -8 0 -8'), fin: true },
		{ d: B('M 216 78 l 4 -12 M 200 82 l -4 -12 M 60 150 l -2 -12'), fin: true },
	],
	yeux: [[73, 104, 14], [103, 108, 10.5]], pupilles: [[77, 108, 6.5], [106, 111, 5]],
	reflets: [[106, 74, 4, 15, -28], [82, 20, 3, 9, 20]],
};

// --- chat de gouttiere : oreille dechiree, oeil ferme par une cicatrice, arete de poisson qui pend de la gueule ----
const QUEUE = ruban([[196, 184], [228, 168], [240, 126], [220, 94], [198, 104]], 30, 15);
const PATTE = (x) => `M ${x} 150 L ${x - 4} 198 C ${x - 12} 200, ${x - 14} 210, ${x - 6} 210 L ${x + 24} 210 C ${x + 30} 210, ${x + 30} 202, ${x + 24} 198 L ${x + 26} 150 Z`;
const CHAT = {
	w: 252, h: 216, pen: 'jaune',
	pieces: [
		{ d: QUEUE, c: 'jaune' },
		{ d: 'M 96 108 C 140 94, 196 118, 206 168 C 210 194, 194 206, 172 206 L 84 206 C 66 206, 58 190, 62 168 C 66 140, 76 118, 96 108 Z', c: 'jaune' },
		{ d: 'M 152 190 C 172 184, 198 190, 200 202 C 198 210, 152 210, 148 206 C 144 198, 146 192, 152 190 Z', c: 'jaune' },
		{ d: PATTE(84), c: 'jaune' }, { d: PATTE(118), c: 'jaune' },
		{ d: 'M 42 54 L 28 4 L 76 24 Z', c: 'jaune' }, { d: 'M 126 24 L 170 4 L 152 28 L 164 32 L 162 56 Z', c: 'jaune' },
		{ d: 'M 34 64 C 30 32, 68 16, 100 16 C 134 16, 170 32, 168 66 C 166 98, 136 118, 100 118 C 64 118, 38 98, 34 64 Z', c: 'jaune' },
		{ d: 'M 44 138 L 18 158 L 22 132 Z', c: 'os', fin: true }, { d: 'M 84 104 L 98 96 L 96 114 Z', c: 'os', fin: true },
		{ d: 'M 100 80 C 118 80, 126 90, 122 100 C 116 108, 106 106, 100 100 C 94 106, 84 108, 78 100 C 74 90, 82 80, 100 80 Z', c: 'blanc', fin: true },
		{ d: 'M 92 78 L 108 78 L 100 88 Z', c: 'rose', plat: true, fin: true },
	],
	lignes: [
		{ d: 'M 88 106 L 38 138' }, { d: 'M 70 110 l 10 16 M 58 118 l 10 16 M 46 126 l 8 14', fin: true }, { d: 'M 28 142 l 2 0', fin: true },
		{ d: 'M 110 62 C 120 54, 134 54, 144 62' }, { d: 'M 126 36 L 130 80', fin: true }, { d: 'M 120 44 l 14 -2 M 121 56 l 14 -2 M 123 70 l 14 -2', fin: true },
		{ d: 'M 50 42 C 60 36, 76 36, 88 44' },
		{ d: 'M 92 22 l 2 14 M 104 22 l -1 14 M 116 24 l -4 12', fin: true }, { d: 'M 152 124 l -8 18 M 174 136 l -10 16 M 190 154 l -10 14', sous: 1, fin: true },
		{ d: 'M 232 150 l 14 4 M 238 128 l 14 -2 M 226 104 l 10 -10', sous: 0, fin: true },
		{ d: 'M 124 90 L 182 78 M 124 97 L 186 102', fin: true }, { d: 'M 76 90 L 26 76', fin: true },
		{ d: 'M 40 48 L 46 22 L 64 30', fin: true }, { d: 'M 100 100 L 100 108', fin: true },
		{ d: 'M 90 204 l 0 6 M 100 204 l 0 6 M 124 204 l 0 6 M 134 204 l 0 6', fin: true }, { d: 'M 10 30 l -8 -10 M 22 20 l -2 -14', fin: true },
	],
	yeux: [[70, 62, 15]], pupilles: [[74, 65, 7]],
	reflets: [[70, 30, 14, 4, -24], [124, 124, 18, 4, 14]],
};

// taille : image en pixels et taille conseillee en studs (64 px par stud), comme dessins.mjs
export const DESSINS = [
	{ nom: 'banane', def: BANANE, px: 384, studs: 6, taille: 'petit', couleur: 'jaune' },
	{ nom: 'chat', def: CHAT, px: 512, studs: 8, taille: 'moyen', couleur: 'jaune' },
];

// Cette methode permet de lister les images de ces dessins de page : pour chacun, un « trait » et un « rempli » superposables.
export function images() {
	const out = [];
	for (const D of DESSINS) {
		for (const version of ['trait', 'rempli']) {
			out.push({
				groupe: 'page', nom: `${D.nom}_${version}`, W: D.px, H: D.px, svg: dessin(D.def, version, D.px, D.px, { marge: D.px * 0.07 }),
				studs: [D.studs, D.studs], famille: D.nom, version, taille: D.taille, couleur: D.couleur,
			});
		}
	}
	return out;
}
