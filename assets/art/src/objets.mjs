// Les objets du monde ouvert : le lance-pierres geant qui ramene chez soi (support, puis elastique au meme cadrage, pour
// l'etirer seul) et les trois paires de chaussures des boutiques, pour les etageres et les fiches.
import { rond, eclat, ruban } from './style.mjs';
import { rect, poly, tourne, couleur } from './monde_kit.mjs';

// --- le lance-pierres : une fourche de bois plantee dans un socle, poignee rouge ; l'elastique et sa poche a part ------------------
const FOURCHES = [[58, 52], [182, 52]];
const LANCE = {
	w: 240, h: 330, ancreBas: true,
	pieces: [
		{ d: 'M 102 322 L 106 192 C 78 172, 48 132, 42 60 C 40 42, 72 38, 74 56 C 80 110, 98 142, 120 152 C 142 142, 160 110, 166 56 C 168 38, 200 42, 198 60 C 192 132, 162 172, 134 192 L 138 322 Z', c: 'brun' },
		{ d: rect(98, 226, 44, 56, 8), c: 'rouge' },
		{ d: rect(40, 64, 36, 12, 4), c: 'acier', fin: true }, { d: rect(164, 64, 36, 12, 4), c: 'acier', fin: true },
		{ d: 'M 54 326 C 54 296, 186 296, 186 326 Z', c: 'gris' },
	],
	lignes: [
		{ d: 'M 100 240 l 40 0 M 100 254 l 40 0 M 100 268 l 40 0', fin: true },
		{ d: 'M 56 90 C 62 120, 76 146, 96 162', clair: true, fin: true }, { d: 'M 114 200 l 2 20', fin: true },
	],
};
const ELASTIQUE = {
	w: 240, h: 330, ancreBas: true,
	pieces: [
		{ d: ruban([FOURCHES[0], [80, 106], [108, 134]], 10, 10), c: 'rouge', fin: true },
		{ d: ruban([FOURCHES[1], [160, 106], [132, 134]], 10, 10), c: 'rouge', fin: true },
		{ d: rect(96, 122, 48, 30, 10), c: 'creme' },
	],
	lignes: [{ d: 'M 106 132 l 1 0 M 133 132 l 1 0 M 106 143 l 1 0 M 133 143 l 1 0', fin: true }],
};

// --- les chaussures : baskets (+12 %), patins a roulettes (+25 %), bottes-fusees (+40 %) ----------------------------------------------
const BASKETS = {
	w: 240, h: 200,
	pieces: [
		{ d: 'M 36 150 L 40 66 C 42 46, 78 42, 92 58 C 112 82, 136 96, 166 102 C 200 108, 222 126, 220 150 Z', c: 'rouge' },
		{ d: 'M 164 150 C 166 122, 216 122, 220 150 Z', c: 'blanc' },
		{ d: 'M 28 148 L 224 148 C 232 166, 226 178, 214 178 L 40 178 C 28 178, 22 162, 28 148 Z', c: 'blanc' },
		{ d: eclat(64, 92, 17, 8, 5, 3, -1.57, 0), c: 'jaune', fin: true },
	],
	lignes: [
		{ d: 'M 100 76 L 118 62 M 118 92 L 136 78 M 136 104 L 154 90', }, { d: 'M 40 164 L 212 164', fin: true },
		{ d: 'M 8 96 l 18 0 M 2 118 l 22 0 M 10 140 l 14 0', fin: true },
		{ d: 'M 52 60 C 60 54, 72 54, 80 60', clair: true, fin: true },
	],
};
const roue = (x) => [{ d: rond(x, 172, 21), c: 'jaune' }, { d: rond(x, 172, 7), c: 'acier', fin: true }];
const PATINS = {
	w: 240, h: 200,
	pieces: [
		{ d: 'M 52 132 L 56 30 C 58 12, 102 12, 106 30 L 108 70 C 128 84, 160 88, 184 96 C 206 104, 214 118, 212 132 Z', c: 'bleu' },
		{ d: rect(48, 20, 66, 18, 7), c: 'blanc', fin: true },
		{ d: rect(40, 130, 180, 16, 5), c: 'acier' },
		{ d: rond(218, 150, 11), c: 'rose', fin: true },
		...roue(76), ...roue(176),
	],
	lignes: [
		{ d: 'M 108 62 L 128 50 M 122 82 L 142 70 M 146 90 L 164 78' }, { d: 'M 66 50 L 68 116', clair: true, fin: true },
		{ d: 'M 14 80 l 20 0 M 6 104 l 26 0', fin: true },
	],
};
const FUSEES = {
	w: 240, h: 230,
	pieces: [
		// la flamme sort de la semelle
		{ d: 'M 60 150 C 44 176, 56 198, 80 224 C 86 204, 100 204, 108 226 C 124 206, 134 180, 124 150 Z', c: 'orange' },
		{ d: 'M 76 152 C 70 170, 76 184, 90 200 C 102 184, 108 170, 104 152 Z', c: 'jaune', fin: true },
		{ d: poly([52, 44], [22, 96], [52, 106]), c: 'rouge' },
		{ d: 'M 50 148 L 52 34 C 54 12, 106 12, 108 34 L 110 78 C 132 90, 166 92, 190 100 C 214 108, 222 126, 220 148 Z', c: 'violet' },
		{ d: rect(44, 142, 182, 16, 6), c: 'acier' },
		{ d: rect(46, 22, 68, 16, 6), c: 'acier', fin: true },
		{ d: rond(82, 82, 17), c: 'acier', fin: true }, { d: rond(82, 82, 10), c: 'bleuClair', fin: true },
		{ d: 'M 168 148 C 170 124, 216 124, 220 148 Z', c: 'acier' },
	],
	lignes: [
		{ d: 'M 64 50 L 66 124', clair: true, fin: true }, { d: 'M 136 110 l 1 0 M 156 114 l 1 0' },
		{ d: 'M 150 190 l 0 16 M 172 178 l 0 22 M 30 170 l 0 18', fin: true },
	],
};

// Cette methode permet de lister les images des objets, avec les deux bouts de fourche du lance-pierres dans le manifeste.
export function images() {
	const meta = { note: 'support et elastique au meme cadrage : on les empile, l\'elastique devant, et on l\'etire seul' };
	return [
		...couleur('monde', { nom: 'lancepierre_support', def: LANCE, W: 512, H: 700, studs: [8, 11], reperes: (px) => ({ fourches: FOURCHES.map((p) => px.pt(...p)), poche: px.pt(120, 138) }), meta }),
		...couleur('monde', { nom: 'lancepierre_elastique', def: ELASTIQUE, W: 512, H: 700, studs: [8, 11], famille: 'lancepierre_support', meta: { ...meta, pied: false } }),
		...couleur('objets', { nom: 'baskets', def: BASKETS, W: 512, H: 430, studs: [3, 2.5], contour: 11, usage: 'objet', meta: { bonus: 'marche plus vite (+12 % a l\'essai)' } }),
		...couleur('objets', { nom: 'patins', def: PATINS, W: 512, H: 430, studs: [3, 2.5], contour: 11, usage: 'objet', meta: { bonus: 'marche plus vite (+25 % a l\'essai)' } }),
		...couleur('objets', { nom: 'bottes_fusees', def: FUSEES, W: 512, H: 490, studs: [3, 2.9], contour: 11, usage: 'objet', meta: { bonus: 'marche plus vite (+40 % a l\'essai)' } }),
	];
}
