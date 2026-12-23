// Les dessins a peindre des pages du monde ouvert : les docks, la fete hantee, la colline des dinosaures.
// Meme construction que dessins.mjs : des pieces fermees, de l'arriere vers l'avant, puis des traits. Une couleur d'encre
// chacun (celle du crayon), reparties entre rouge, bleu et jaune : 4 rouges, 5 bleus, 4 jaunes.
// Pour que le rempli recouvre tout le trait : aucune piece « fin » sur le bord de la silhouette, aucun trait « fin » dans le vide,
// et des yeux toujours poses sur une piece.
import { dessin, rond, ruban, blob, eclat, placer, absolu, f } from './style.mjs';

const miroir = (d, cx) => placer(absolu(d), { miroir: true, cx });
// Cette methode permet de tracer un rond dans l'autre sens : ajoute a un rond plus grand, il y perce un trou.
function rondInverse(x, y, r) {
	const k = 0.5523;
	return `M ${f(x - r)} ${f(y)} C ${f(x - r)} ${f(y + r * k)}, ${f(x - r * k)} ${f(y + r)}, ${f(x)} ${f(y + r)} C ${f(x + r * k)} ${f(y + r)}, ${f(x + r)} ${f(y + r * k)}, ${f(x + r)} ${f(y)} ` +
		`C ${f(x + r)} ${f(y - r * k)}, ${f(x + r * k)} ${f(y - r)}, ${f(x)} ${f(y - r)} C ${f(x - r * k)} ${f(y - r)}, ${f(x - r)} ${f(y - r * k)}, ${f(x - r)} ${f(y)} Z`;
}
const anneau = (x, y, R, r) => `${rond(x, y, R)} ${rondInverse(x, y, r)}`;

// Cette methode permet de pencher un dessin : elle rend de quoi tourner ses traces (d) et les ronds de ses yeux (p) autour d'un centre.
function penche(rot, cx, cy) {
	const a = (rot * Math.PI) / 180;
	return {
		d: (d) => placer(absolu(d), { rot, cx, cy }),
		p: ([x, y, r]) => [f(cx + (x - cx) * Math.cos(a) - (y - cy) * Math.sin(a)), f(cy + (x - cx) * Math.sin(a) + (y - cy) * Math.cos(a)), r],
	};
}

// =========================== LES DOCKS ===========================
// --- ancre tatouee : un oeil unique, un coeur tatoue, et ses deux bras font un sourire plein de dents ---------------
const DENT_A = 'M 40 154 L 58 128 L 62 172 Z', DENT_B = 'M 62 174 L 78 144 L 84 182 Z';
const COEUR_A = 'M 100 176 C 86 164, 84 150, 92 148 C 97 147, 100 152, 100 156 C 100 152, 103 147, 108 148 C 116 150, 114 164, 100 176 Z';
const ANCRE = {
	w: 200, h: 220, pen: 'rouge',
	pieces: [
		{ d: anneau(100, 28, 25, 10), c: 'acier' },
		{ d: 'M 40 58 L 160 58 C 172 58, 172 86, 160 86 L 40 86 C 28 86, 28 58, 40 58 Z', c: 'brun' },
		{ d: DENT_A, c: 'blanc' }, { d: DENT_B, c: 'blanc' }, { d: miroir(DENT_A, 100), c: 'blanc' }, { d: miroir(DENT_B, 100), c: 'blanc' },
		{ d: 'M 22 150 C 30 192, 62 214, 100 214 C 138 214, 170 192, 178 150 L 196 166 L 194 112 L 146 130 L 162 142 C 156 168, 132 182, 100 182 C 68 182, 44 168, 38 142 L 54 130 L 6 112 L 4 166 Z', c: 'rouge' },
		{ d: 'M 80 46 L 120 46 L 122 196 C 122 206, 78 206, 78 196 Z', c: 'rouge' },
		{ d: COEUR_A, c: 'rose', plat: true, fin: true },
	],
	lignes: [{ d: 'M 86 86 L 116 96' }, { d: 'M 84 158 L 116 166', fin: true }, { d: 'M 30 172 l 12 -5 M 36 184 l 12 -6 M 158 186 l 12 -6 M 164 174 l 10 -6', fin: true },
		{ d: 'M 50 72 l 22 0 M 128 72 l 22 0', fin: true }, { d: 'M 88 54 l 0 22', clair: true, fin: true }],
	yeux: [[100, 116, 14]], pupilles: [[103, 119, 6.5]],
	reflets: [[26, 140, 3, 10, -20]],
};

// --- bouteille a la mer : la lettre roulee dedans s'ennuie ferme ----------------------------------------------------
const BT = penche(12, 92, 120);
const BOUTEILLE = {
	w: 190, h: 240, pen: 'bleu',
	pieces: [
		{ d: BT.d('M 78 4 L 106 4 L 108 26 L 76 26 Z'), c: 'brun' },
		{ d: BT.d('M 46 100 C 46 78, 74 72, 76 50 L 76 24 L 108 24 L 108 50 C 110 72, 138 78, 138 100 L 138 200 C 138 216, 46 216, 46 200 Z'), c: 'bleu' },
		{ d: BT.d('M 70 22 L 114 22 L 114 36 L 70 36 Z'), c: 'bleu' },
		{ d: BT.d('M 66 104 L 118 98 L 122 178 L 70 184 Z'), c: 'creme', fin: true },
		{ d: 'M 4 196 C 20 176, 40 176, 54 192 C 70 174, 96 172, 110 190 C 126 174, 154 174, 186 196 L 186 232 C 130 240, 60 240, 4 232 Z', c: 'bleuClair' },
	],
	lignes: [{ d: BT.d('M 78 150 C 86 144, 100 144, 108 148') }, { d: BT.d('M 66 104 C 76 112, 108 108, 118 98 M 70 184 C 80 176, 112 172, 122 178'), fin: true },
		{ d: BT.d('M 76 126 L 92 130'), fin: true }, { d: BT.d('M 114 122 L 100 128'), fin: true },
		{ d: 'M 22 212 C 34 204, 46 204, 58 212 M 84 216 C 96 208, 110 208, 122 216 M 144 210 C 154 204, 164 204, 174 210', clair: true },
		{ d: BT.d('M 84 12 L 100 12'), fin: true }],
	yeux: [BT.p([84, 136, 9]), BT.p([104, 134, 7.5])], pupilles: [BT.p([86, 139, 4]), BT.p([105, 137, 3.5])],
	reflets: [[70, 110, 4, 22, 12], [112, 46, 3, 10, 12]],
};

// --- mouette voleuse : cire jaune, loup de bandit, une frite au bec et le cornet sous l'aile ------------------------
const PATTE_M = 'M 0 0 L 9 0 L 9 18 L 22 30 L -14 30 L 0 20 Z';
const frite = (x, y, rot) => placer('M -6 -30 L 6 -30 L 6 6 L -6 6 Z', { rot, dx: x, dy: y });
const MOUETTE = {
	w: 224, h: 224, pen: 'jaune',
	pieces: [
		{ d: 'M 176 108 L 218 92 L 208 118 L 220 136 L 180 140 Z', c: 'gris' },
		{ d: placer(PATTE_M, { dx: 92, dy: 190 }), c: 'orange' }, { d: placer(PATTE_M, { dx: 136, dy: 190 }), c: 'orange' },
		{ d: 'M 2 90 L 36 78 L 40 92 L 6 104 Z', c: 'jaune' },
		{ d: 'M 50 92 L 6 108 L 52 120 Z', c: 'orange' },
		{ d: 'M 62 112 C 62 84, 104 76, 142 84 C 180 92, 198 124, 196 162 C 190 184, 152 196, 112 194 C 78 192, 60 166, 62 112 Z', c: 'jaune' },
		{ d: rond(86, 76, 40), c: 'blanc' },
		{ d: 'M 104 118 C 138 110, 168 124, 176 156 C 150 166, 114 154, 104 118 Z', c: 'blanc' },
		{ d: frite(132, 150, -16), c: 'jaune' }, { d: frite(148, 146, 0), c: 'jaune' }, { d: frite(164, 150, 14), c: 'jaune' },
		{ d: 'M 116 146 L 180 146 L 166 204 L 130 204 Z', c: 'rouge' },
		{ d: 'M 134 148 L 146 148 L 146 202 L 140 202 Z', c: 'blanc', plat: true, fin: true }, { d: 'M 156 148 L 168 148 L 160 202 L 154 202 Z', c: 'blanc', plat: true, fin: true },
		{ d: 'M 46 64 C 48 30, 112 22, 126 56 C 140 62, 150 72, 152 84 C 118 72, 72 72, 38 80 C 38 70, 42 66, 46 64 Z', c: 'jaune' },
		{ d: 'M 48 78 C 72 70, 104 72, 126 84 L 124 106 C 102 96, 72 96, 50 102 Z', c: 'encre', plat: true },
	],
	lignes: [{ d: 'M 50 106 L 20 110', fin: true }, { d: 'M 84 100 L 88 188', sous: 5, fin: true }, { d: 'M 78 130 l 3 0 M 78 152 l 3 0', sous: 5 },
		{ d: 'M 64 44 C 80 36, 100 36, 114 46', clair: true, fin: true }, { d: 'M 120 128 C 134 124, 150 128, 160 140', fin: true }, { d: 'M 190 104 l 14 -6 M 192 126 l 14 2', fin: true }],
	yeux: [[72, 88, 8.5], [102, 90, 7.5]], pupilles: [[70, 90, 4], [100, 92, 3.5]],
	reflets: [[150, 98, 12, 4, 30]],
};

// --- poulpe marin : bonnet a pompon, un bras qui gonfle le biceps, une ancre tatouee dessus -------------------------
const T1 = ruban([[70, 148], [40, 170], [22, 200], [42, 220]], 32, 11), T2 = ruban([[94, 158], [80, 190], [86, 214], [110, 224]], 30, 10);
const T3 = ruban([[126, 164], [128, 194], [120, 216], [140, 226]], 28, 10);
const POULPE = {
	w: 256, h: 232, pen: 'rouge',
	pieces: [
		{ d: T1, c: 'rouge' }, { d: miroir(T2, 126), c: 'rouge' }, { d: T2, c: 'rouge' }, { d: T3, c: 'rouge' },
		{ d: ruban([[184, 146], [212, 166], [236, 196], [222, 220]], 32, 11), c: 'rouge' },
		{ d: ruban([[184, 122], [222, 122], [240, 92], [220, 62]], 34, 18), c: 'rouge' },
		{ d: rond(234, 98, 21), c: 'rouge' },
		{ d: rond(216, 54, 15), c: 'rouge' },
		{ d: 'M 126 40 C 182 40, 208 84, 202 126 C 198 158, 172 172, 126 172 C 80 172, 54 158, 50 126 C 44 84, 70 40, 126 40 Z', c: 'rouge' },
		{ d: rond(126, 16, 11), c: 'rouge' },
		{ d: 'M 84 52 C 84 20, 168 20, 168 52 Z', c: 'blanc' },
		{ d: 'M 74 46 L 178 46 C 184 46, 184 66, 178 66 L 74 66 C 68 66, 68 46, 74 46 Z', c: 'bleu' },
	],
	lignes: [{ d: 'M 84 86 L 122 94' }, { d: 'M 168 84 L 136 94' }, { d: 'M 98 136 C 112 150, 140 150, 156 134' }, { d: 'M 150 130 l 10 8', fin: true },
		{ d: 'M 234 86 L 234 108 M 226 92 L 242 92 M 224 102 C 228 110, 240 110, 244 102', fin: true }, { d: `${rond(38, 190, 3)} ${rond(86, 200, 3)} ${rond(222, 192, 3)} ${rond(126, 200, 3)}` },
		{ d: 'M 96 56 l 60 0', clair: true, fin: true }, { d: 'M 66 110 l 4 12 M 76 106 l 4 12', fin: true }],
	yeux: [[104, 108, 15], [148, 106, 12]], pupilles: [[108, 111, 7], [151, 109, 5.5]],
	joues: [[80, 134, 11], [174, 130, 10]],
	reflets: [[84, 78, 5, 14, 30], [226, 84, 4, 9, 30]],
};

// =========================== LA FETE HANTEE ===========================
// --- fantome en drap : deux trous decoupes de travers, une piece cousue, des baskets qui depassent -----------------
const BASKET_F = 'M 56 190 C 44 196, 44 222, 60 222 L 98 222 L 98 190 Z';
const FANTOME = {
	w: 200, h: 228, pen: 'bleu',
	pieces: [
		{ d: BASKET_F, c: 'bleu' }, { d: miroir(BASKET_F, 100), c: 'bleu' },
		{ d: 'M 100 12 C 150 12, 168 56, 170 98 L 190 76 C 200 96, 196 126, 176 142 L 180 198 L 164 184 L 148 202 L 130 186 L 114 202 L 98 186 L 82 202 L 66 186 L 50 202 L 34 186 L 20 198 L 24 142 C 4 126, 0 96, 10 76 L 30 98 C 32 56, 50 12, 100 12 Z', c: 'bleuClair' },
		{ d: rond(76, 86, 14, 18), c: 'encre', plat: true, fin: true }, { d: rond(124, 82, 11, 15), c: 'encre', plat: true, fin: true },
		{ d: 'M 122 132 L 154 126 L 160 156 L 128 162 Z', c: 'jaune', fin: true },
	],
	lignes: [{ d: 'M 76 122 L 86 132 L 96 122 L 106 132 L 116 122' }, { d: 'M 126 140 l 8 -2 M 140 132 l 2 8 M 152 142 l 4 8 M 132 154 l 8 -2 M 146 152 l 8 -2', fin: true },
		{ d: 'M 60 214 l 34 0 M 106 214 l 34 0', clair: true, fin: true }, { d: 'M 54 40 C 62 28, 76 22, 90 20', clair: true },
		{ d: 'M 40 150 l 4 30 M 160 150 l -4 28 M 100 150 l 0 32', fin: true }, { d: 'M 70 80 l 4 0 M 120 78 l 3 0', clair: true }],
	reflets: [[60, 60, 5, 16, 24]],
};

// --- popcorn qui hurle : la boite a peur de ce qu'elle contient ------------------------------------------------------
const POPCORN = {
	w: 204, h: 236, pen: 'rouge',
	pieces: [
		{ d: blob(28, 44, 13, 12, 81, 0.14, 8), c: 'creme' }, { d: blob(178, 34, 13, 12, 82, 0.14, 8), c: 'jaune' }, { d: blob(190, 82, 10, 10, 83, 0.14, 8), c: 'creme' },
		{ d: blob(102, 28, 18, 16, 84, 0.14, 8), c: 'creme' }, { d: blob(80, 50, 22, 20, 85, 0.14, 8), c: 'jaune' }, { d: blob(126, 48, 22, 20, 86, 0.14, 8), c: 'creme' },
		{ d: blob(62, 84, 25, 22, 87, 0.14, 8), c: 'creme' }, { d: blob(142, 84, 25, 22, 88, 0.14, 8), c: 'jaune' }, { d: blob(102, 74, 28, 24, 89, 0.14, 8), c: 'creme' },
		{ d: 'M 40 96 L 164 96 L 148 228 L 56 228 Z', c: 'rouge' },
		{ d: 'M 62 98 L 82 98 L 80 226 L 70 226 Z', c: 'blanc', plat: true, fin: true }, { d: 'M 122 98 L 142 98 L 134 226 L 124 226 Z', c: 'blanc', plat: true, fin: true },
		{ d: rond(102, 180, 30, 34), c: 'encre', plat: true },
		{ d: 'M 78 168 L 86 184 L 94 166 L 102 184 L 110 166 L 118 184 L 126 168 C 112 150, 92 150, 78 168 Z', c: 'blanc', plat: true, fin: true },
		{ d: 'M 84 200 C 90 188, 114 188, 120 200 C 114 212, 90 212, 84 200 Z', c: 'rose', plat: true, fin: true },
	],
	lignes: [{ d: 'M 60 110 L 90 118' }, { d: 'M 144 108 L 114 118' }, { d: 'M 96 76 l 6 6 M 58 80 l 5 5 M 140 82 l 5 -4 M 124 44 l 4 4', fin: true },
		{ d: 'M 14 78 L 2 70 M 18 98 L 4 98' }, { d: 'M 102 196 l 0 10', fin: true }, { d: 'M 48 104 l 8 110', clair: true, fin: true }],
	yeux: [[78, 132, 14], [126, 130, 12]], pupilles: [[78, 134, 4.5], [126, 132, 4]],
};

// --- ticket a dents : il a deja croque le controleur ---------------------------------------------------------------
const TK = penche(-10, 115, 96);
const TICKET = {
	w: 230, h: 200, pen: 'jaune',
	pieces: [
		{ d: TK.d('M 60 150 L 74 150 L 74 176 L 88 184 L 50 184 L 60 174 Z'), c: 'rouge' }, { d: TK.d('M 136 150 L 150 150 L 150 174 L 164 184 L 126 184 L 136 176 Z'), c: 'rouge' },
		{ d: TK.d('M 16 40 L 214 40 L 214 76 C 198 76, 198 104, 214 104 L 214 150 L 16 150 L 16 104 C 32 104, 32 76, 16 76 Z'), c: 'jaune' },
		{ d: TK.d('M 46 98 L 152 98 L 144 136 L 54 136 Z'), c: 'encre', plat: true },
		{ d: TK.d('M 50 100 L 60 116 L 70 100 L 80 116 L 90 100 L 100 116 L 110 100 L 120 116 L 130 100 L 140 116 L 148 100 Z'), c: 'blanc', plat: true, fin: true },
		{ d: TK.d('M 58 134 L 68 120 L 78 134 L 88 120 L 98 134 L 108 120 L 118 134 L 128 120 L 138 134 Z'), c: 'blanc', plat: true, fin: true },
		{ d: TK.d(eclat(186, 124, 15, 7, 5, 91, -1.57, 0)), c: 'rouge', fin: true },
	],
	lignes: [{ d: TK.d('M 166 46 L 166 60 M 166 70 L 166 84 M 166 94 L 166 108 M 166 118 L 166 132 M 166 140 L 166 146'), fin: true }, { d: TK.d('M 60 52 L 92 62') }, { d: TK.d('M 138 50 L 108 62') },
		{ d: TK.d('M 178 54 L 204 54 M 178 66 L 198 66'), fin: true }, { d: TK.d('M 26 48 L 150 48'), clair: true, fin: true }],
	yeux: [TK.p([78, 74, 12]), TK.p([120, 72, 10])], pupilles: [TK.p([80, 77, 5]), TK.p([121, 75, 4.5])],
};

// --- train fantome : le wagon a des dents, le passager n'en mene pas large -------------------------------------------
const BRAS_T = 'M 140 84 C 124 68, 116 46, 120 26 L 140 28 C 138 44, 144 58, 156 68 Z';
const TRAIN = {
	w: 256, h: 214, pen: 'bleu',
	pieces: [
		{ d: 'M 226 108 L 254 82 L 246 112 L 256 132 L 230 136 Z', c: 'violet' },
		{ d: BRAS_T, c: 'blanc' }, { d: miroir(BRAS_T, 178), c: 'blanc' },
		{ d: 'M 134 100 C 134 20, 222 20, 222 100 L 222 120 L 134 120 Z', c: 'blanc' },
		{ d: rond(178, 92, 11, 13), c: 'encre', plat: true, fin: true },
		{ d: rond(70, 188, 20), c: 'encre', plat: true }, { d: rond(188, 188, 20), c: 'encre', plat: true },
		{ d: 'M 28 96 L 228 96 C 240 96, 244 106, 242 116 L 230 170 C 228 180, 222 184, 212 184 L 44 184 C 34 184, 28 180, 26 170 L 14 116 C 12 106, 16 96, 28 96 Z', c: 'bleu' },
		{ d: 'M 24 138 L 122 138 L 112 174 L 34 174 Z', c: 'encre', plat: true },
		{ d: 'M 28 140 L 38 156 L 48 140 L 58 156 L 68 140 L 78 156 L 88 140 L 98 156 L 108 140 L 118 140 Z', c: 'blanc', plat: true, fin: true },
		{ d: 'M 40 172 L 48 160 L 56 172 L 64 160 L 72 172 L 80 160 L 88 172 L 96 160 L 104 172 Z', c: 'blanc', plat: true, fin: true },
		{ d: 'M 134 106 L 230 106 L 230 122 L 134 122 Z', c: 'jaune', fin: true },
		{ d: rond(70, 188, 7), c: 'jaune', plat: true, fin: true }, { d: rond(188, 188, 7), c: 'jaune', plat: true, fin: true },
	],
	lignes: [{ d: 'M 28 106 L 62 116' }, { d: 'M 112 104 L 84 116' }, { d: 'M 2 208 L 254 208' }, { d: 'M 150 144 l 0 26 M 170 144 l 0 26 M 190 144 l 0 26 M 210 144 l 0 26', fin: true },
		{ d: 'M 158 52 C 164 46, 170 46, 174 50 M 182 50 C 186 46, 192 46, 198 52', fin: true }, { d: 'M 134 150 l 86 0', clair: true, fin: true }],
	yeux: [[46, 122, 11], [98, 120, 9], [166, 66, 10], [190, 66, 10]], pupilles: [[44, 124, 5], [96, 122, 4.5], [166, 69, 3.5], [190, 69, 3.5]],
};

// =========================== LA COLLINE DES DINOSAURES ===========================
// --- oeuf fele : deux yeux dans la fente, deux pattes qui ont deja perce la coquille --------------------------------
const PIED_O = 'M 56 200 C 40 200, 32 226, 52 226 L 88 226 L 88 200 Z';
const OEUF = {
	w: 192, h: 232, pen: 'jaune',
	pieces: [
		{ d: PIED_O, c: 'vert' }, { d: miroir(PIED_O, 96), c: 'vert' },
		{ d: 'M 160 150 C 182 142, 198 158, 190 182 C 180 172, 170 168, 158 170 Z', c: 'vert' },
		{ d: 'M 96 12 C 142 12, 172 80, 172 134 C 172 186, 140 216, 96 216 C 52 216, 20 186, 20 134 C 20 80, 50 12, 96 12 Z', c: 'jaune' },
		{ d: rond(56, 160, 11, 9), c: 'orange', plat: true, fin: true }, { d: rond(130, 56, 9, 7), c: 'orange', plat: true, fin: true }, { d: rond(140, 170, 8, 7), c: 'orange', plat: true, fin: true }, { d: rond(74, 52, 6, 5), c: 'orange', plat: true, fin: true },
		{ d: 'M 36 100 L 58 86 L 76 106 L 96 84 L 116 104 L 136 86 L 156 102 L 154 128 L 136 114 L 118 132 L 96 112 L 76 134 L 58 114 L 38 128 Z', c: 'encre', plat: true },
	],
	lignes: [{ d: 'M 156 102 L 168 96 M 36 100 L 26 108', fin: true }, { d: 'M 96 84 L 100 62 L 90 46', fin: true }, { d: 'M 46 218 l 0 8 M 60 218 l 0 8 M 132 218 l 0 8 M 146 218 l 0 8', fin: true },
		{ d: 'M 60 190 l 14 -8', fin: true }],
	yeux: [[80, 110, 11], [114, 108, 9.5]], pupilles: [[83, 112, 5.5], [116, 110, 4.5]],
	reflets: [[60, 70, 6, 20, 24]],
};

// --- os ronge : il reste un peu de viande, et une dent plantee dedans -----------------------------------------------
const OS_P = penche(-16, 120, 100);
const OS = {
	w: 240, h: 204, pen: 'rouge',
	pieces: [
		{ d: OS_P.d('M 46 88 L 194 88 C 190 64, 222 54, 230 76 C 236 90, 228 98, 222 100 C 228 102, 236 110, 230 124 C 222 146, 190 136, 194 112 L 46 112 C 50 136, 18 146, 10 124 C 4 110, 12 102, 18 100 C 12 98, 4 90, 10 76 C 18 54, 50 64, 46 88 Z'), c: 'os' },
		{ d: OS_P.d('M 126 146 L 138 122 L 148 148 Z'), c: 'blanc' },
		{ d: OS_P.d('M 82 62 C 108 42, 162 46, 180 76 C 194 102, 182 138, 152 144 C 142 128, 128 128, 122 144 C 110 130, 98 134, 94 146 C 70 134, 60 88, 82 62 Z'), c: 'rouge' },
		{ d: OS_P.d('M 142 60 L 172 68 L 166 86 L 138 78 Z'), c: 'creme', fin: true },
	],
	lignes: [{ d: OS_P.d('M 96 76 L 122 86') }, { d: OS_P.d('M 160 96 L 138 100') }, { d: OS_P.d('M 104 124 C 114 116, 128 116, 138 122') },
		{ d: OS_P.d('M 28 82 L 34 90 M 24 116 L 32 112 M 212 80 L 206 90 M 216 118 L 208 112 M 58 94 L 70 94 M 60 106 L 68 106'), fin: true }, { d: OS_P.d('M 150 68 L 152 76 M 160 70 L 162 78'), fin: true },
		{ d: OS_P.d('M 92 70 C 100 60, 114 56, 128 56'), clair: true, fin: true }],
	yeux: [OS_P.p([108, 98, 11]), OS_P.p([146, 108, 9])], pupilles: [OS_P.p([110, 101, 5]), OS_P.p([147, 110, 4])],
};

// --- silex : une hache de pierre taillee, ficelee a son manche, qui fait des etincelles quand on l'enerve -----------
const SILEX = {
	w: 204, h: 236, pen: 'bleu',
	pieces: [
		{ d: eclat(176, 30, 20, 8, 4, 95, 0.4, 0), c: 'jaune' }, { d: eclat(22, 24, 14, 6, 4, 96, 0.2, 0), c: 'jaune' },
		{ d: 'M 70 146 L 100 134 L 154 222 L 126 234 Z', c: 'brun' },
		{ d: 'M 96 8 L 152 42 L 172 106 L 142 154 L 86 164 L 42 124 L 36 58 Z', c: 'bleu' },
		{ d: 'M 96 8 L 106 72 L 36 58 Z', c: 'bleuClair', fin: true },
		{ d: 'M 62 136 L 114 116 L 124 142 L 72 162 Z', c: 'creme' },
	],
	lignes: [{ d: 'M 106 72 L 152 42 M 106 72 L 172 106 M 106 72 L 96 152', fin: true }, { d: 'M 58 80 L 88 92' }, { d: 'M 144 88 L 118 98' },
		{ d: 'M 76 124 L 86 132 L 96 124 L 106 132 L 116 124 L 124 130', sous: 5 }, { d: 'M 76 140 l 40 -16 M 82 152 l 40 -16', fin: true }, { d: 'M 112 170 l 22 36', clair: true, fin: true },
		{ d: 'M 150 60 l 8 14 M 50 100 l 6 14', fin: true }],
	yeux: [[76, 100, 11], [128, 106, 9.5]], pupilles: [[78, 103, 5], [129, 109, 4.5]],
	reflets: [[70, 44, 4, 12, 40]],
};

// --- pterodactyle : un bec plus long que lui, une crete, une echarpe au vent : il se prend pour un as -----------------
const AILE_P = 'M 116 112 L 8 76 C 22 100, 26 116, 20 138 C 38 128, 54 134, 62 152 C 76 140, 94 144, 104 160 Z';
const PIED_P = 'M 122 176 L 118 196 L 106 204 L 136 204 L 132 178 Z';
const PTERO = {
	w: 256, h: 210, pen: 'jaune',
	pieces: [
		{ d: AILE_P, c: 'jaune' }, { d: miroir(AILE_P, 140), c: 'jaune' },
		{ d: PIED_P, c: 'orange' }, { d: miroir(PIED_P, 140), c: 'orange' },
		{ d: 'M 166 116 L 226 100 L 218 120 L 240 132 L 170 136 Z', c: 'rouge' },
		{ d: 'M 112 110 C 112 92, 166 92, 168 112 C 172 146, 160 180, 140 188 C 120 180, 108 144, 112 110 Z', c: 'jaune' },
		{ d: 'M 164 44 L 240 8 L 198 82 Z', c: 'orange' },
		{ d: 'M 124 80 L 44 92 L 128 100 Z', c: 'orange' },
		{ d: 'M 128 38 L 8 58 L 124 84 Z', c: 'orange' },
		{ d: rond(152, 62, 36), c: 'jaune' },
		{ d: 'M 110 112 C 126 124, 154 124, 170 112 L 172 128 C 154 140, 126 140, 108 128 Z', c: 'rouge' },
	],
	lignes: [{ d: 'M 116 112 L 40 124 M 116 112 L 78 144', sous: 0, fin: true }, { d: miroir('M 116 112 L 40 124 M 116 112 L 78 144', 140), sous: 1, fin: true },
		{ d: 'M 64 56 l 2 6 M 80 54 l 3 8 M 96 52 l 3 9 M 112 50 l 3 9', fin: true }, { d: 'M 130 150 C 136 154, 144 154, 150 150 M 130 164 C 136 168, 144 168, 148 164', fin: true },
		{ d: 'M 126 40 L 158 52' }, { d: 'M 186 40 l 22 -12', clair: true, fin: true }],
	yeux: [[146, 62, 13]], pupilles: [[142, 65, 6.5]],
	reflets: [[44, 104, 14, 4, 20], [236, 104, 14, 4, -20]],
};

// --- mammouth punk : crete rose, anneau dans la trompe, bracelet cloute, le poil qui pend ---------------------------
const MAMMOUTH = {
	w: 256, h: 220, pen: 'bleu',
	pieces: [
		{ d: 'M 110 56 C 176 34, 242 76, 244 136 L 242 204 L 204 204 L 200 176 L 190 190 L 180 174 L 170 190 L 160 176 L 152 204 L 114 204 L 108 150 Z', c: 'bleu' },
		{ d: 'M 210 178 L 236 178 L 236 194 L 210 194 Z', c: 'encre', plat: true, fin: true },
		{ d: 'M 54 54 L 50 16 L 72 40 L 82 2 L 96 36 L 116 8 L 118 46 L 138 32 L 128 68 Z', c: 'rose' },
		{ d: 'M 118 62 C 152 48, 170 84, 154 114 C 142 128, 126 120, 120 104 Z', c: 'bleu' },
		{ d: 'M 72 44 C 114 40, 138 70, 134 110 C 132 138, 114 154, 90 154 C 58 154, 34 132, 34 100 C 34 66, 48 46, 72 44 Z', c: 'bleu' },
		{ d: ruban([[60, 134], [42, 160], [20, 166], [6, 146]], 22, 8), c: 'os' }, { d: ruban([[110, 136], [126, 164], [150, 170], [166, 150]], 22, 8), c: 'os' },
		{ d: ruban([[84, 124], [86, 164], [76, 196], [50, 206], [32, 190]], 38, 18), c: 'bleu' },
		{ d: anneau(100, 178, 15, 7), c: 'jaune' },
		{ d: 'M 46 78 L 86 88 L 84 100 L 44 90 Z', c: 'encre', plat: true, fin: true }, { d: 'M 126 76 L 96 86 L 98 98 L 128 88 Z', c: 'encre', plat: true, fin: true },
	],
	lignes: [{ d: 'M 176 80 l -6 14 M 194 90 l -6 14 M 212 104 l -6 14 M 226 122 l -4 14 M 150 110 l -4 14 M 170 130 l -4 14 M 196 140 l -4 14', sous: 0, fin: true },
		{ d: 'M 244 112 C 254 120, 254 134, 248 144', sous: 0 }, { d: 'M 216 186 l 2 0 M 228 186 l 2 0', clair: true }, { d: 'M 76 150 l 18 3 M 76 166 l 16 3 M 72 182 l 14 5', fin: true },
		{ d: 'M 120 190 l 0 6 M 134 190 l 0 6 M 212 196 l 0 3 M 226 196 l 0 3', fin: true }, { d: 'M 134 78 C 144 76, 150 86, 146 98', fin: true }, { d: 'M 60 58 l 6 10 M 76 54 l 4 10 M 94 54 l 2 10', fin: true }],
	yeux: [[64, 104, 12], [106, 102, 10]], pupilles: [[66, 107, 5.5], [107, 105, 4.5]],
	reflets: [[200, 70, 18, 5, 24]],
};

// taille : image en pixels et taille conseillee en studs (64 px par stud), comme dessins.mjs ; lieu : la zone de ses pages
export const DESSINS = [
	{ nom: 'ancre', def: ANCRE, px: 384, studs: 6, taille: 'petit', couleur: 'rouge', lieu: 'docks' },
	{ nom: 'bouteille', def: BOUTEILLE, px: 384, studs: 6, taille: 'petit', couleur: 'bleu', lieu: 'docks' },
	{ nom: 'mouette', def: MOUETTE, px: 384, studs: 6, taille: 'petit', couleur: 'jaune', lieu: 'docks' },
	{ nom: 'poulpe', def: POULPE, px: 512, studs: 8, taille: 'moyen', couleur: 'rouge', lieu: 'docks' },
	{ nom: 'fantome', def: FANTOME, px: 384, studs: 6, taille: 'petit', couleur: 'bleu', lieu: 'fete' },
	{ nom: 'popcorn', def: POPCORN, px: 384, studs: 6, taille: 'petit', couleur: 'rouge', lieu: 'fete' },
	{ nom: 'ticket', def: TICKET, px: 384, studs: 6, taille: 'petit', couleur: 'jaune', lieu: 'fete' },
	{ nom: 'train', def: TRAIN, px: 512, studs: 8, taille: 'moyen', couleur: 'bleu', lieu: 'fete' },
	{ nom: 'oeuf', def: OEUF, px: 384, studs: 6, taille: 'petit', couleur: 'jaune', lieu: 'colline' },
	{ nom: 'os', def: OS, px: 384, studs: 6, taille: 'petit', couleur: 'rouge', lieu: 'colline' },
	{ nom: 'silex', def: SILEX, px: 384, studs: 6, taille: 'petit', couleur: 'bleu', lieu: 'colline' },
	{ nom: 'ptero', def: PTERO, px: 512, studs: 8, taille: 'moyen', couleur: 'jaune', lieu: 'colline' },
	{ nom: 'mammouth', def: MAMMOUTH, px: 512, studs: 8, taille: 'moyen', couleur: 'bleu', lieu: 'colline' },
];

// Cette methode permet de lister les images de ces dessins de page : pour chacun, un « trait » et un « rempli » superposables.
export function images() {
	const out = [];
	for (const D of DESSINS) {
		for (const version of ['trait', 'rempli']) {
			out.push({
				groupe: 'page', nom: `${D.nom}_${version}`, W: D.px, H: D.px, svg: dessin(D.def, version, D.px, D.px, { marge: D.px * 0.07 }),
				studs: [D.studs, D.studs], famille: D.nom, version, taille: D.taille, couleur: D.couleur, meta: { lieu: D.lieu },
			});
		}
	}
	return out;
}
