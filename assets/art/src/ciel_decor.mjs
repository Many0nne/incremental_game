// La cite du ciel, le reste du decor (docs/design/ciel.md, parties 2, 3 et 5) : le phare, le beffroi et sa cloche, les trois petites maisons, ce qui meuble les
// salles du chateau, le haricot et sa barricade, le toboggan de nuage, et l'orage (Big Grumble, dessine avec les vivants).
// Presque tout va par deux : au trait sur papier blanc, puis en couleur, au meme cadrage. Hauteurs et largeurs : client/SiteView et shared/Castle.
import { rond, eclat, ruban, dessin, document_, f, TEINTE } from './style.mjs';
import { rect, poly, tourne, bouge, miroir } from './monde_kit.mjs';
import { bosses } from './chateau.mjs';
import { orage } from './ciel_vivants.mjs';

const pois = (pts, r = 6, c = '#fff') => pts.map(([x, y]) => `<circle cx="${x}" cy="${y}" r="${r}" fill="${c}"/>`).join('');
const arche = (x, y, l, h, c, o = {}) => ({ d: `M ${x - l / 2} ${y} L ${x - l / 2} ${f(y - h * 0.55)} C ${x - l / 2} ${f(y - h * 1.12)}, ${x + l / 2} ${f(y - h * 1.12)}, ${x + l / 2} ${f(y - h * 0.55)} L ${x + l / 2} ${y} Z`, c, ...o });

// --- le phare : sa lampe est un oeil, il ne dort jamais ; il a une echarpe parce qu'il fait froid la-haut ------------------------------------------------------------
const PHARE = {
	w: 260, h: 640, ancreBas: true, pen: 'jaune',
	pieces: [
		{ d: 'M 80 232 C 78 380, 62 520, 46 626 L 214 626 C 198 520, 182 380, 180 232 Z', c: 'os' },
		{ d: 'M 77 300 C 108 312, 152 312, 183 300 L 187 366 C 152 380, 108 380, 73 366 Z', c: 'jaune' },
		{ d: 'M 67 446 C 104 460, 156 460, 193 446 L 202 524 C 156 540, 104 540, 58 524 Z', c: 'jaune' },
		arche(130, 622, 56, 72, 'brun'),
		{ d: 'M 16 638 C 18 602, 58 598, 80 616 C 88 624, 92 630, 92 638 Z', c: 'gris' }, { d: 'M 166 638 C 170 610, 194 600, 212 608 C 234 604, 246 620, 246 638 Z', c: 'gris' },
		// la bouche : il baille sans s'arreter
		{ d: rond(130, 412, 17, 21), c: 'encre', plat: true }, { d: 'M 118 424 C 122 414, 138 414, 142 424 C 138 434, 122 434, 118 424 Z', c: 'rose', plat: true, fin: true },
		// la lanterne et l'oeil dedans
		{ d: rect(72, 88, 116, 118, 6), c: 'bleuClair' },
		{ d: rond(130, 148, 48, 48), c: 'blanc', plat: true, motif: `<g stroke="${TEINTE.rouge.base}" stroke-width="3.5" fill="none"><path d="M 84 138 L 98 142 L 104 136"/><path d="M 86 164 L 100 162"/><path d="M 176 132 L 164 138"/></g>` },
		{ d: 'M 78 142 C 84 102, 108 94, 130 94 C 154 94, 176 104, 182 142 C 158 122, 102 122, 78 142 Z', c: 'bleu', fin: true },
		{ d: rect(48, 198, 164, 22, 6), c: 'os' },
		// une mouette, qui dort pour deux
		{ d: 'M 178 198 C 172 176, 190 164, 206 170 C 212 156, 234 160, 232 176 C 230 184, 226 186, 224 190 L 220 198 Z', c: 'blanc', fin: true }, { d: poly([230, 172], [250, 178], [230, 183]), c: 'orange', fin: true },
		// l'echarpe
		{ d: 'M 152 246 C 178 262, 184 306, 172 344 L 204 348 C 216 300, 210 258, 186 238 Z', c: 'rouge', motif: `<path d="M 160 292 L 220 296 L 220 312 L 160 308 Z M 160 326 L 220 330 L 220 340 L 160 336 Z" fill="#fff"/>` },
		{ d: 'M 70 222 C 104 238, 156 238, 190 222 C 200 230, 200 250, 190 258 C 156 274, 104 274, 70 258 C 60 250, 60 230, 70 222 Z', c: 'rouge', motif: '<path d="M 92 220 L 108 226 L 106 280 L 88 274 Z M 136 226 L 154 226 L 156 280 L 136 280 Z" fill="#fff"/>' },
		{ d: 'M 58 94 C 66 52, 98 34, 130 28 C 162 34, 194 52, 202 94 C 160 104, 100 104, 58 94 Z', c: 'rouge' }, { d: rond(130, 22, 12), c: 'jaune', fin: true },
	],
	lignes: [
		{ d: 'M 206 178 C 208 182, 213 182, 215 178', fin: true }, { d: 'M 146 590 L 147 590' },
		{ d: 'M 96 284 L 112 286 M 150 392 L 168 390 M 84 410 L 98 411 M 82 562 L 100 564 M 166 556 L 184 554', fin: true },
		{ d: 'M 82 84 C 90 64, 104 52, 120 46', clair: true, fin: true },
	],
	pupilles: [{ x: 138, y: 157, r: 21 }],
};

// --- le beffroi : l'horloge est son visage, les aiguilles sa moustache ; la cloche est une image a part, pour sonner --------------------------------------------------
const PIVOT = [130, 116];
const BEFFROI = {
	w: 260, h: 640, ancreBas: true, pen: 'violet',
	pieces: [
		{ d: poly([52, 206], [208, 206], [218, 628], [42, 628]), c: 'violet' },
		...[[232, 26], [300, 34], [420, 28], [500, 36], [580, 28]].flatMap(([y, l], i) => [{ d: rect(i % 2 ? 44 : 47, y, l, 24, 4), c: 'os', fin: true }, { d: rect((i % 2 ? 216 : 213) - l, y + 34, l, 24, 4), c: 'os', fin: true }]),
		{ d: rect(56, 96, 148, 108, 3), c: 'os' }, arche(130, 200, 100, 84, 'encre', { plat: true }),
		{ d: rect(36, 196, 188, 24, 5), c: 'os' },
		{ d: 'M 22 104 C 70 88, 108 50, 126 6 C 148 50, 190 88, 238 104 C 180 114, 80 114, 22 104 Z', c: 'orange' },
		// l'horloge
		{ d: rond(130, 332, 72), c: 'jaune' }, { d: rond(130, 332, 56), c: 'blanc', fin: true },
		{ d: 'M 130 346 C 116 330, 98 334, 82 318 C 84 340, 100 360, 130 356 Z', c: 'encre', plat: true, fin: true }, { d: 'M 130 346 C 146 330, 160 332, 180 308 C 180 338, 162 362, 130 356 Z', c: 'encre', plat: true, fin: true },
		{ d: rond(130, 344, 9), c: 'rouge', fin: true },
		arche(130, 624, 70, 96, 'os'), arche(130, 624, 50, 82, 'brun', { fin: true }),
		// la corde, et le noeud qu'on n'a jamais su defaire
		{ d: ruban([[190, 214], [186, 300], [194, 400], [188, 470]], 9, 9), c: 'creme', fin: true }, { d: rond(188, 474, 12, 14), c: 'creme', fin: true },
	],
	lignes: [
		{ d: 'M 130 282 L 130 290 M 130 376 L 130 383 M 82 344 L 88 344 M 172 350 L 178 351 M 94 296 L 99 301 M 166 296 L 161 301', fin: true },
		{ d: 'M 100 292 C 106 286, 114 286, 120 291 M 142 290 C 148 285, 156 285, 161 290 M 120 368 C 126 373, 134 373, 140 368', fin: true },
		{ d: 'M 146 584 L 147 584' }, { d: 'M 92 244 L 116 243 M 150 250 L 170 249 M 84 440 L 104 440 M 96 454 L 112 454 M 150 520 L 172 519', fin: true },
		{ d: 'M 64 90 C 90 74, 108 54, 118 34', clair: true, fin: true },
	],
	yeux: [{ x: 110, y: 312, r: 13 }, { x: 151, y: 311, r: 12 }], pupilles: [{ x: 113, y: 314, r: 5.5 }, { x: 148, y: 313, r: 5 }],
};
const CLOCHE = {
	w: 150, h: 150, pen: 'jaune',
	pieces: [
		{ d: rond(75, 128, 14), c: 'rouge', fin: true },
		{ d: 'M 58 18 C 58 0, 92 0, 92 18 L 92 26 L 58 26 Z', c: 'orange', fin: true },
		{ d: 'M 40 64 C 42 30, 60 18, 75 18 C 90 18, 108 30, 110 64 C 112 90, 122 100, 136 112 C 140 122, 132 126, 124 126 L 26 126 C 18 126, 10 122, 14 112 C 28 100, 38 90, 40 64 Z', c: 'jaune' },
	],
	lignes: [{ d: 'M 24 112 C 56 104, 94 104, 126 112', fin: true }, { d: 'M 54 62 L 66 68 L 54 74 M 96 62 L 84 68 L 96 74' }, { d: 'M 68 88 C 72 84, 78 84, 82 88', fin: true }, { d: 'M 50 48 C 52 38, 58 32, 64 30', clair: true, fin: true }],
};

// --- les petites maisons : trois modeles pour toute la ville, 9 studs sur 12 ----------------------------------------------------------------------------------------------
// celle qui n'a pas dormi : rideaux a moitie baisses, le paillasson pour langue
const MAISON_A = {
	w: 180, h: 240, ancreBas: true, pen: 'bleu',
	pieces: [
		{ d: rect(122, 26, 22, 56, 3), c: 'orange' }, { d: rect(117, 20, 32, 13, 3), c: 'os', fin: true },
		{ d: poly([28, 112], [152, 112], [158, 230], [22, 230]), c: 'bleuClair' },
		{ d: 'M 4 122 C 40 100, 70 56, 84 8 C 108 54, 140 98, 176 122 C 172 134, 160 136, 148 130 C 110 122, 70 122, 32 130 C 20 136, 8 134, 4 122 Z', c: 'rouge' },
		...[[38, 140], [106, 138]].flatMap(([x, y]) => [{ d: rect(x, y, 38, 40, 4), c: 'blanc', plat: true }, { d: `M ${x} ${y} L ${x + 38} ${y} L ${x + 38} ${y + 20} C ${x + 26} ${y + 26}, ${x + 12} ${y + 26}, ${x} ${y + 20} Z`, c: 'violet', fin: true }]),
		arche(90, 228, 38, 46, 'encre', { plat: true }),
		{ d: 'M 76 222 L 104 222 C 112 232, 112 240, 90 240 C 68 240, 68 232, 76 222 Z', c: 'rose', fin: true },
	],
	lignes: [{ d: 'M 90 226 L 90 234 M 32 206 L 48 206 M 128 200 L 146 200 M 134 210 L 146 210', fin: true }, { d: 'M 46 104 C 62 86, 74 64, 80 44', clair: true, fin: true }],
	pupilles: [{ x: 59, y: 170, r: 5.5 }, { x: 122, y: 168, r: 5.5 }],
};
// celle qui a mis ses bottes, au cas ou il pleuvrait
const botte = (x, s) => ({ d: `M ${x - 12} 184 L ${x + 12} 184 L ${x + 12} 212 C ${x + 12 + (s > 0 ? 18 : 0)} 214, ${x + 14 + (s > 0 ? 18 : 0)} 226, ${x + 12 + (s > 0 ? 18 : 0)} 236 L ${x - 12 - (s < 0 ? 18 : 0)} 236 C ${x - 14 - (s < 0 ? 18 : 0)} 226, ${x - 12 - (s < 0 ? 18 : 0)} 214, ${x - 12} 212 Z`, c: 'rouge' });
const MAISON_B = {
	w: 180, h: 240, ancreBas: true, pen: 'vert',
	pieces: [
		botte(56, -1), botte(122, 1),
		{ d: 'M 26 96 C 14 140, 18 176, 34 190 L 146 190 C 162 176, 166 140, 154 96 Z', c: 'jaune' },
		{ d: ruban([[92, 34], [96, 20], [90, 8]], 7, 5), c: 'vert', fin: true }, { d: eclat(88, 12, 15, 8, 6, 5, 0.2, 0.05), c: 'rose', fin: true },
		{ d: 'M 6 108 C 10 58, 50 32, 90 32 C 132 32, 170 58, 174 108 C 160 118, 148 112, 138 106 C 126 118, 112 118, 102 106 C 92 118, 78 118, 68 106 C 58 118, 44 118, 34 106 C 26 114, 14 116, 6 108 Z', c: 'vert' },
		{ d: rond(60, 144, 20), c: 'blanc', plat: true }, { d: rond(118, 142, 18), c: 'blanc', plat: true },
		{ d: 'M 76 172 C 82 164, 100 164, 104 172 C 104 184, 76 184, 76 172 Z', c: 'encre', plat: true, fin: true },
	],
	lignes: [{ d: 'M 44 198 L 68 198 M 110 198 L 134 198', fin: true }, { d: 'M 28 84 C 36 64, 54 50, 74 46', clair: true, fin: true }, { d: 'M 48 116 L 70 120 M 108 119 L 130 114' }],
	pupilles: [{ x: 60, y: 152, r: 8 }, { x: 116, y: 150, r: 7 }],
};
// celle qui a prevu un parapluie ; un seul oeil, et il est ferme
const MAISON_C = {
	w: 180, h: 240, ancreBas: true, pen: 'rose',
	pieces: [
		{ d: tourne(rect(-3, -62, 6, 70), 10, 0, 0, 122, 72), c: 'brun', fin: true },
		{ d: 'M 78 24 C 88 -2, 156 -4, 178 38 C 170 32, 162 34, 158 42 C 150 32, 138 30, 130 36 C 122 24, 108 22, 100 30 C 94 20, 84 18, 78 24 Z', c: 'bleu', fin: true },
		{ d: rect(108, 66, 22, 40, 3), c: 'gris' },
		{ d: 'M 40 112 L 126 104 C 130 150, 134 200, 134 236 L 42 236 C 40 190, 38 150, 40 112 Z', c: 'rose' },
		{ d: 'M 22 120 C 40 104, 56 74, 66 44 C 92 66, 124 90, 152 98 C 154 110, 146 116, 136 116 C 104 114, 66 120, 36 130 C 26 132, 20 128, 22 120 Z', c: 'violet' },
		{ d: rond(86, 154, 22), c: 'jaune' }, { d: rect(56, 192, 34, 44, 4), c: 'brun' },
		{ d: rect(98, 198, 24, 14, 2), c: 'os', fin: true },
	],
	lignes: [{ d: 'M 72 152 C 78 162, 94 162, 100 152 M 78 162 L 75 168 M 86 164 L 86 171 M 94 162 L 98 168' }, { d: 'M 80 216 L 81 216 M 102 203 L 118 203', fin: true }, { d: 'M 48 180 L 60 179 M 114 178 L 126 177', fin: true }, { d: 'M 46 108 C 56 94, 62 80, 66 66', clair: true, fin: true }],
};

// --- ce qui meuble les salles, contre un mur de cote : bas, ou ajoure, pour qu'on voie toujours le joueur derriere -------------------------------------------------------
const monnaie = (x, y, c = 'jaune', r = 23) => [{ d: `M ${x - r} ${y} C ${x - r} ${f(y - r * 0.5)}, ${x + r} ${f(y - r * 0.5)}, ${x + r} ${y} L ${x + r} ${y + 8} C ${x + r} ${f(y + 8 + r * 0.5)}, ${x - r} ${f(y + 8 + r * 0.5)}, ${x - r} ${y + 8} Z`, c, fin: true, creux: `M ${x - r} ${y} C ${x - r} ${f(y + r * 0.5)}, ${x + r} ${f(y + r * 0.5)}, ${x + r} ${y}` }];
// une jambe en chaussette rayee, le pied tourne vers la droite, ou vers la gauche
const chaussette = (x, rot, gauche) => {
	const t = (d) => { const p = tourne(d, rot, 0, 0, x, 58); return gauche ? miroir(p, x) : p; };
	return { d: t('M -10 24 L -10 -26 C -10 -40, 2 -42, 12 -38 L 32 -32 C 42 -28, 40 -14, 28 -14 L 10 -14 L 10 24 Z'), c: 'blanc', motif: `<path d="${t('M -14 -8 L 14 -8 L 14 2 L -14 2 Z M -14 10 L 14 10 L 14 20 L -14 20 Z')}" fill="${TEINTE.rouge.base}"/>` };
};
// un tas d'or, et celui qui y a plonge
const OR = {
	w: 300, h: 150, ancreBas: true, pen: 'jaune',
	pieces: [
		chaussette(134, -8, true), chaussette(174, -8, false),
		{ d: 'M 10 146 C 42 130, 78 80, 122 72 C 152 66, 188 68, 208 80 C 238 100, 262 132, 290 146 Z', c: 'orange' },
		...[[126, 84], [170, 82], [98, 98], [142, 98, 'creme'], [190, 98], [76, 112], [120, 113], [166, 113], [212, 112, 'creme'], [52, 125, 'creme'], [98, 127], [144, 128], [190, 128], [236, 126]].flatMap(([x, y, c]) => monnaie(x, y, c)),
		{ d: poly([232, 90], [246, 82], [262, 92], [250, 110]), c: 'bleu', fin: true },
	],
	lignes: [{ d: 'M 240 92 L 249 104', clair: true, fin: true }],
};
OR.pieces.forEach((p, i) => { if (p.creux) OR.lignes.push({ d: p.creux, fin: true, sous: i }); });
// l'etal du Cloud Shop : un auvent, deux piquets, un nuage pour etagere ; on voit au travers
const pot = (x, y, l, h, c) => [{ d: `M ${x - l / 2} ${y - h} L ${x + l / 2} ${y - h} L ${x + l / 2 - 3} ${y} L ${x - l / 2 + 3} ${y} Z`, c: 'blanc' }, { d: `M ${x - 9} ${y - h} L ${x + 7} ${y - h} L ${x + 7} ${y - h * 0.5} C ${x + 7} ${y - h * 0.3}, ${x - 9} ${y - h * 0.3}, ${x - 9} ${y - h * 0.5} Z`, c, fin: true }, { d: rond(x, y - h, l / 2 + 3, 7), c, fin: true }];
const ETAL = {
	w: 300, h: 196, ancreBas: true, pen: 'rose',
	pieces: [
		{ d: rect(28, 30, 12, 164, 3), c: 'brun' }, { d: rect(260, 30, 12, 164, 3), c: 'brun' },
		...pot(92, 126, 38, 38, 'rouge'), ...pot(148, 124, 46, 52, 'bleu'), ...pot(206, 126, 34, 32, 'jaune'),
		{ d: bosses([[18, 140], [40, 120, 0.5], [100, 116, 0.22], [160, 118, 0.22], [216, 116, 0.22], [262, 120, 0.24], [284, 140, 0.5], [254, 160, 0.5], [196, 166, 0.3], [140, 164, 0.3], [82, 168, 0.3], [40, 160, 0.4]]), c: 'blanc' },
		{ d: `M 22 6 L 278 6 L 294 40 ${[0, 1, 2, 3, 4, 5].map((i) => `C ${f(294 - i * 48 - 5)} 58, ${f(294 - i * 48 - 43)} 58, ${f(294 - (i + 1) * 48)} 40`).join(' ')} Z`, c: 'rose', motif: [0, 2, 4].map((i) => `<path d="M ${22 + i * 42.7} 0 L ${64.7 + i * 42.7} 0 L ${54 + i * 48} 70 L ${6 + i * 48} 70 Z" fill="#fff"/>`).join('') },
	],
	lignes: [{ d: 'M 124 142 C 128 148, 136 148, 140 142 M 160 142 C 164 148, 172 148, 176 142 M 146 152 C 149 157, 153 157, 156 152', fin: true }],
};
// le lit du chateau : ses ressorts sont dehors, il ne demande qu'a rebondir
const ressort = (x) => ({ d: `M ${x - 11} 111 L ${x + 11} 116 L ${x - 11} 121 L ${x + 11} 126` });
const LIT = {
	w: 300, h: 156, ancreBas: true, pen: 'violet',
	pieces: [
		{ d: 'M 8 152 L 8 50 C 6 4, 60 2, 60 48 L 60 152 L 46 152 L 46 136 L 22 136 L 22 152 Z', c: 'brun' }, { d: 'M 38 28 C 24 30, 20 52, 34 58 C 42 60, 48 56, 50 52 C 40 52, 34 42, 38 28 Z', c: 'jaune', fin: true },
		{ d: 'M 246 152 L 246 84 C 246 62, 290 62, 290 84 L 290 152 L 276 152 L 276 138 L 260 138 L 260 152 Z', c: 'brun' },
		{ d: rect(50, 130, 206, 14, 4), c: 'brun' },
		{ d: rect(50, 76, 204, 32, 12), c: 'os' },
		{ d: 'M 58 74 C 54 52, 74 48, 96 52 C 118 48, 128 58, 124 76 C 118 86, 66 88, 58 74 Z', c: 'blanc' },
		{ d: 'M 112 70 C 140 54, 220 58, 252 72 C 262 78, 260 104, 254 118 C 246 110, 240 124, 230 116 C 222 126, 212 112, 202 120 C 192 126, 184 112, 174 120 C 164 124, 158 112, 148 118 C 138 122, 128 116, 122 108 Z', c: 'violet', motif: `<path d="M 148 50 L 180 50 L 176 130 L 146 130 Z" fill="${TEINTE.rose.base}"/><path d="M 210 50 L 238 50 L 240 130 L 206 130 Z" fill="${TEINTE.jaune.base}"/>` + pois([[162, 76], [164, 98]], 5) },
	],
	lignes: [ressort(76), ressort(110), { d: 'M 72 64 C 80 60, 90 62, 96 66 M 148 62 L 146 116 M 178 60 L 175 118 M 210 60 L 207 116 M 238 66 L 239 112', fin: true }],
};
// la longue-vue : on regarde dedans, quelqu'un regarde aussi
const tube = (d) => tourne(d, -24, 0, 0, 96, 92);
const LONGUEVUE = {
	w: 220, h: 220, ancreBas: true, pen: 'bleu',
	pieces: [
		{ d: poly([88, 104], [100, 104], [52, 218], [38, 218]), c: 'brun' }, { d: poly([100, 104], [112, 104], [164, 218], [150, 218]), c: 'brun' }, { d: rect(94, 104, 12, 114, 2), c: 'brun' },
		{ d: tube(rect(-92, -15, 52, 30, 5)), c: 'jaune' }, { d: tube(rect(-46, -23, 62, 46, 5)), c: 'bleu' }, { d: tube(rect(10, -32, 70, 64, 6)), c: 'bleu' }, { d: tube(rect(2, -34, 14, 68, 4)), c: 'jaune', fin: true },
		{ d: tube(rond(82, 0, 20, 42)), c: 'jaune' }, { d: tube(rond(85, 0, 14, 33)), c: 'blanc', plat: true, fin: true },
		{ d: rond(100, 104, 14), c: 'jaune', fin: true },
	],
	lignes: [{ d: tube('M -36 -13 L 0 -13 M 20 -20 L 62 -20'), clair: true, fin: true }],
	pupilles: [{ x: 177, y: 58, r: 9 }],
};

// --- le haricot : la petite plante du debut, une feuille pour toute la tige, et la barricade, basse, pour qu'on voie la plante ---------------------------------------------------------------------
const PLANT = {
	w: 160, h: 190, ancreBas: true, pen: 'vert',
	pieces: [
		{ d: ruban([[78, 120], [70, 84], [84, 52], [76, 26]], 13, 8), c: 'vert' },
		{ d: 'M 78 30 C 52 4, 16 10, 6 36 C 24 58, 60 56, 78 30 Z', c: 'vert' }, { d: 'M 78 28 C 96 -2, 138 2, 152 26 C 138 52, 100 54, 78 28 Z', c: 'vert' },
		// la graine n'est pas reveillee
		{ d: 'M 34 142 C 26 106, 62 92, 88 102 C 122 94, 140 120, 130 146 C 122 172, 100 176, 82 166 C 62 178, 40 170, 34 142 Z', c: 'vert' },
		{ d: 'M 4 188 C 10 154, 44 152, 62 162 C 84 150, 112 152, 124 164 C 146 156, 156 170, 156 188 Z', c: 'brun' },
	],
	lignes: [{ d: 'M 52 130 C 57 139, 69 139, 74 130 M 94 129 C 99 138, 111 138, 115 128' }, { d: 'M 80 146 C 82 141, 88 141, 90 146 M 14 36 C 34 34, 54 32, 72 30 M 144 27 C 122 28, 100 28, 84 29', fin: true }, { d: 'M 46 118 C 52 110, 62 106, 72 106', clair: true, fin: true }],
	joues: [[48, 146, 8], [118, 145, 8]],
};
// quelqu'un a croque dedans
const FEUILLE = {
	w: 220, h: 120, pen: 'vert',
	pieces: [{ d: 'M 6 64 C 40 10, 100 -2, 150 8 C 154 20, 164 24, 174 18 C 176 30, 186 34, 196 30 C 206 40, 212 50, 214 62 C 180 104, 130 122, 84 112 C 50 106, 24 88, 6 64 Z', c: 'vert' }],
	lignes: [{ d: 'M 8 64 C 70 56, 140 56, 196 62 M 60 58 C 70 46, 82 34, 96 26 M 108 56 C 116 44, 126 34, 138 26 M 70 62 C 82 76, 96 88, 110 96 M 122 60 C 132 72, 144 82, 158 88', fin: true }, { d: 'M 34 42 C 52 26, 72 18, 92 16', clair: true, fin: true }],
};
const clou = (...xy) => ({ d: xy.map(([x, y]) => `M ${x} ${y} L ${x + 1} ${y}`).join(' ') });
const BARRICADE = {
	w: 360, h: 140, ancreBas: true, dy: -86,
	pieces: [
		...[[34, -3], [172, 2], [314, 4]].map(([x, r]) => ({ d: tourne(rect(-11, -124, 22, 130, 4), r, 0, 0, x, 220), c: 'brun' })),
		{ d: tourne(rect(-168, -13, 336, 26, 4), -3, 0, 0, 180, 186), c: 'creme' }, { d: tourne(rect(-160, -13, 322, 26, 4), 5, 0, 0, 178, 138), c: 'brun' },
		{ d: tourne(rect(-150, -11, 300, 22, 4), -17, 0, 0, 180, 160), c: 'os', motif: Array.from({ length: 6 }, (_, i) => `<path d="M ${20 + i * 62} 240 L ${60 + i * 62} 60 L ${88 + i * 62} 60 L ${48 + i * 62} 240 Z" fill="${TEINTE.rouge.base}"/>`).join('') },
	],
	lignes: [clou([32, 188], [170, 184], [316, 180], [36, 126], [174, 140], [312, 150], [60, 194], [300, 122]), { d: 'M 210 184 L 262 181 M 84 122 L 110 124', fin: true }],
};

// --- le toboggan de nuage : une rigole bleue entre deux boudins, vue de dessus ; un carreau qui se repete dans la longueur ---------------------------------------------------
function toboggan(T) {
	const LIGNE = '#a9bfe4', OMBRE = '#dbe6f8', bleu = TEINTE.bleuClair.base, k = T / 512;
	// un boudin : un ruban festonne des deux cotes, sans rond entier, sinon on voyait un collier de perles
	const boudin = (s) => {
		const X = (v) => (s < 0 ? v : 512 - v), pas = 512 / 4, H = [-1, 0, 1, 2, 3, 4], g = [0.5, 0.42, 0.54, 0.44];
		let d = `M ${X(118)} ${-pas}`;
		for (const i of H) { const y = i * pas, b = 118 + g[(i + 4) % 4] * 62; d += ` C ${X(b)} ${y + pas * 0.12}, ${X(b)} ${y + pas * 0.88}, ${X(118)} ${y + pas}`; }
		d += ` L ${X(40)} ${5.5 * pas}`;
		for (const i of [...H].reverse()) { const y = (i + 0.5) * pas, b = 40 - g[(i + 6) % 4] * 62; d += ` C ${X(b)} ${y + pas * 0.88}, ${X(b)} ${y + pas * 0.12}, ${X(40)} ${y}`; }
		d += ' Z';
		const id = `tb${s < 0 ? 'g' : 'd'}`;
		return `<clipPath id="${id}"><path d="${d}"/></clipPath><g clip-path="url(#${id})"><path d="${d}" fill="${OMBRE}"/><path d="${d}" fill="#fff" transform="translate(-14,-4)"/></g><path d="${d}" fill="none" stroke="${LIGNE}" stroke-width="7" stroke-linejoin="round"/>`;
	};
	let s = `<rect x="86" y="-140" width="340" height="800" fill="${bleu}"/><path d="M 120 -140 L 120 660 M 392 -140 L 392 660" stroke="${TEINTE.bleu.base}" stroke-width="20" opacity=".35"/>`;
	// des chevrons ronds disent le sens : vers le bas de l'image
	for (let y = -128; y < 640; y += 256) s += `<path d="M 190 ${y + 70} L 256 ${y + 122} L 322 ${y + 70}" fill="none" stroke="#fff" stroke-width="26" stroke-linecap="round" stroke-linejoin="round"/><path d="M 212 ${y + 196} l 0 26 M 300 ${y + 178} l 0 34" stroke="#fff" stroke-width="10" stroke-linecap="round" opacity=".8"/>`;
	return document_(T, T, `<g filter="url(#wob)"><g transform="scale(${k})">${s}${boudin(-1)}${boudin(1)}</g></g>`, { periodique: true, tremble: 7, frequence: 0.01 });
}

// la barricade est dessinee plus bas que son cadre : on la remonte
for (const k of ['pieces', 'lignes']) BARRICADE[k] = BARRICADE[k].map((e) => ({ ...e, d: bouge(e.d, 0, BARRICADE.dy), motif: e.motif && `<g transform="translate(0,${BARRICADE.dy})">${e.motif}</g>` }));
const K = { marge: 14, trait: 6.5, contour: 8.5 };
const PAIRES = [
	{ nom: 'phare', def: PHARE, W: 432, H: 1024, studs: [16.4, 38.9], groupe: 'cite', quoi: 'rocher de l\'est ; son faisceau est au jeu', marge: 16, trait: 8, contour: 10.5, reperes: (p) => ({ lampe: p(130, 148) }) },
	{ nom: 'beffroi', def: BEFFROI, W: 432, H: 1024, studs: [16.4, 38.9], groupe: 'cite', quoi: 'rocher de l\'ouest', marge: 16, trait: 8, contour: 10.5, reperes: (p) => ({ cloche: p(...PIVOT) }) },
	{ nom: 'beffroi_cloche', def: CLOCHE, W: 208, H: 208, studs: [7.9, 7.9], groupe: 'cite', quoi: 'pendue a `reperes.cloche` du beffroi, par le haut ; elle balance quand il est fini', marge: 8, trait: 6, contour: 7.5, pied: false },
	{ nom: 'maison_a', def: MAISON_A, W: 384, H: 512, studs: [9, 12], groupe: 'cite', quoi: 'petite maison qui n\'a pas dormi' },
	{ nom: 'maison_b', def: MAISON_B, W: 384, H: 512, studs: [9, 12], groupe: 'cite', quoi: 'petite maison en bottes' },
	{ nom: 'maison_c', def: MAISON_C, W: 384, H: 512, studs: [9, 12], groupe: 'cite', quoi: 'petite maison au parapluie' },
	{ nom: 'meuble_or', def: OR, W: 512, H: 272, studs: [14, 7.4], groupe: 'chateau', quoi: 'salle du Tresor' },
	{ nom: 'meuble_etal', def: ETAL, W: 512, H: 344, studs: [14, 9.4], groupe: 'chateau', quoi: 'salle des nuages, le Cloud Shop ; ajoure' },
	{ nom: 'meuble_lit', def: LIT, W: 512, H: 278, studs: [14, 7.6], groupe: 'chateau', quoi: 'chambre ; on rebondit dessus' },
	{ nom: 'meuble_longuevue', def: LONGUEVUE, W: 352, H: 352, studs: [9, 9], groupe: 'chateau', quoi: 'observatoire ; ajouree' },
	{ nom: 'haricot_plant', def: PLANT, W: 256, H: 304, studs: [5, 5.9], groupe: 'cite', quoi: 'la plante avant la premiere poussee' },
	{ nom: 'haricot_feuille', def: FEUILLE, W: 256, H: 144, studs: [7, 3.9], groupe: 'cite', quoi: 'le long de la tige, attachee par son bout gauche', marge: 10, trait: 5, contour: 6.5, pied: false },
];

// Cette methode permet de lister les images du decor de la cite, meubles du chateau et orage compris.
export function images() {
	const out = [];
	for (const D of PAIRES) for (const version of ['trait', 'rempli']) {
		const marge = D.marge ?? K.marge, k = Math.min((D.W - 2 * marge) / D.def.w, (D.H - 2 * marge) / D.def.h);
		const p = (x, y) => [Math.round((D.W - D.def.w * k) / 2 + x * k), Math.round((D.def.ancreBas ? D.H - marge - D.def.h * k : (D.H - D.def.h * k) / 2) + y * k)];
		out.push({
			groupe: D.groupe, nom: `${D.nom}_${version}`, W: D.W, H: D.H, studs: D.studs, famille: D.nom, version,
			meta: { usage: 'silhouette', quoi: D.quoi, ...(D.pied === false ? { pied: false } : {}), ...(D.reperes ? { reperes: D.reperes(p) } : {}) },
			svg: dessin(D.def, version, D.W, D.H, { marge, trait: D.trait ?? K.trait, contour: D.contour ?? K.contour, tremble: 7, papier: version === 'trait', ombre: version === 'rempli' }),
		});
	}
	out.push({
		groupe: 'cite', nom: 'haricot_barricade', W: 512, H: 218, studs: [12, 5.1], famille: 'haricot_barricade',
		meta: { usage: 'silhouette', quoi: 'une par cote du carre de terre ; la pancarte du chiffre reste une piece du jeu, sur un seul cote' }, svg: dessin(BARRICADE, 'rempli', 512, 218, { marge: 10, trait: 5.5, contour: 7, tremble: 6 }),
	});
	out.push({ groupe: 'cite', nom: 'toboggan', W: 512, H: 512, studs: [11, 11], famille: 'toboggan', meta: { usage: 'sol', repete: 'hauteur', quoi: 'la rigole du toboggan, le bas de l\'image vers l\'arrivee' }, svg: toboggan(512) });
	out.push(...orage());
	return out;
}
