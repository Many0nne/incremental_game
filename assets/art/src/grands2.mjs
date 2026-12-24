// Le grand dessin de la Grande Prairie (Dino Hill) : un tyrannosaure en skate, en 10 zones a peindre.
// Meme format et memes regles que le Roi Rat et le Gorille DJ (grands.mjs) : 1024 x 512, 36 x 18 studs, aucune zone sous
// 4 x 4 studs, deux zones qui se touchent n'ont jamais la meme couleur, zones decoupees « exact ». Controle :
// node assets/art/controle.mjs tyranno
import { dessin, rond, placer, ruban, eclat, f } from './style.mjs';

const W = 1024, H = 512;

// Cette methode permet d'ouvrir un grand dessin : elle rend de quoi empiler pieces, traits, yeux et reflets,
// chacun rattache a sa zone, qui lui donne sa couleur de peinture et sa couleur de crayon (comme dans grands.mjs).
export function chantier(zones) {
	const def = { w: W, h: H, pieces: [], lignes: [], reflets: [], yeux: [], pupilles: [] };
	const col = (z) => zones[z - 1].couleur;
	def.pen = col(1);
	return {
		def,
		P: (zone, d, o = {}) => { def.pieces.push({ d, c: o.c || col(zone), pen: col(zone), zone, ...o }); return def.pieces.length - 1; },
		L: (zone, d, o = {}) => { def.lignes.push({ d, pen: col(zone), zone, ...o }); },
		oeil: (zone, x, y, r, px, py, pr) => { def.yeux.push({ x, y, r, zone, pen: col(zone) }); def.pupilles.push({ x: px, y: py, r: pr, zone, pen: col(zone) }); },
		reflet: (zone, x, y, rx, ry, rot) => { def.reflets.push({ x, y, rx, ry, rot, zone }); },
	};
}

// Cette methode permet de planter une rangee de dents le long d'un segment ; h > 0 : pointes a droite du sens de marche.
function dentsLigne(x1, y1, x2, y2, n, h) {
	const long = Math.hypot(x2 - x1, y2 - y1), ux = (x2 - x1) / long, uy = (y2 - y1) / long, pas = long / n;
	const out = [];
	for (let i = 0; i < n; i++) {
		const a = [x1 + ux * pas * i, y1 + uy * pas * i], b = [x1 + ux * pas * (i + 1), y1 + uy * pas * (i + 1)];
		out.push(`M ${f(a[0])} ${f(a[1])} L ${f((a[0] + b[0]) / 2 - uy * h)} ${f((a[1] + b[1]) / 2 + ux * h)} L ${f(b[0])} ${f(b[1])} Z`);
	}
	return out;
}

export const ZONES_TYRANNO = [
	{ nom: 'tete', couleur: 'rouge' }, { nom: 'machoire', couleur: 'jaune' }, { nom: 'casque', couleur: 'bleu' }, { nom: 'cou', couleur: 'bleu' },
	{ nom: 'corps', couleur: 'jaune' }, { nom: 'petits bras', couleur: 'rouge' }, { nom: 'jambe avant', couleur: 'rouge' }, { nom: 'jambe arriere', couleur: 'bleu' },
	{ nom: 'queue', couleur: 'rouge' }, { nom: 'skate', couleur: 'jaune' },
];

// la planche est cabree sur ses roues arriere : tout ce qui la touche tourne de 7 degres autour de l'essieu arriere
const PENTE = 7, AX = 720, AY = 478;
const S = (d) => placer(d, { rot: PENTE, cx: AX, cy: AY });
const BASKET = 'M 0 0 L -98 0 C -118 0, -120 -22, -102 -30 L -62 -44 C -44 -62, -8 -60, 0 -38 Z';
const pose = (d, x, y) => placer(d, { rot: PENTE, dx: x, dy: y });

// Cette methode permet de construire le tyrannosaure en skate : il file vers la gauche, cabre sur les roues arriere, gueule
// grande ouverte, ses petits bras ne servent a rien. Les pieces sont posees de l'arriere vers l'avant.
function tyranno() {
	const { def, P, L, oeil, reflet } = chantier(ZONES_TYRANNO);
	// la queue, en balancier, rayee, un pansement dessus
	const queue = P(9, ruban([[690, 280], [790, 300], [890, 262], [950, 180], [972, 96]], 120, 18));
	L(9, 'M 800 262 C 812 286, 812 316, 800 340 M 852 246 C 866 268, 868 294, 858 316 M 900 214 C 916 230, 922 252, 916 272 M 934 170 C 948 180, 956 196, 954 212', { sous: queue, fin: true });
	P(9, 'M 748 272 L 790 280 L 786 304 L 744 296 Z', { c: 'creme', fin: true });
	L(9, 'M 760 282 l -2 12 M 774 284 l -2 12', { fin: true });
	// le skate : une planche a deux nez releves, deux grosses roues, le vent derriere
	const planche = P(10, S('M 226 412 C 238 430, 262 438, 292 438 L 762 438 C 792 438, 814 430, 826 412 L 842 424 C 826 452, 796 462, 762 462 L 292 462 C 258 462, 228 452, 210 424 Z'));
	L(10, S('M 300 450 L 754 450'), { sous: planche, fin: true });
	L(10, S(eclat(524, 450, 9, 4, 5, 31, -1.57, 0)), { sous: planche, fin: true });
	for (const x of [330, 720]) {
		P(10, S(`M ${x - 22} 462 L ${x + 22} 462 L ${x + 14} 476 L ${x - 14} 476 Z`), { c: 'acier' });
		P(10, S(rond(x, 478, 22)), { c: 'encre', plat: true });
		P(10, S(rond(x, 478, 8)), { c: 'blanc', plat: true, fin: true });
	}
	// la jambe arriere, pliee, basket sur l'essieu
	P(8, pose(BASKET, 772, 444.6), { c: 'blanc' });
	L(8, pose('M -98 -8 L 0 -8', 772, 444.6), { fin: true }); L(8, pose('M -76 -34 L -60 -12 M -58 -44 L -42 -14', 772, 444.6), { fin: true });
	P(8, ruban([[768, 358], [762, 394], [742, 424]], 58, 44));
	const cuisseAr = P(8, ruban([[688, 300], [736, 322], [770, 360]], 98, 64));
	L(8, 'M 760 340 l 16 -8 M 768 356 l 16 -6', { sous: cuisseAr, fin: true });
	// le corps, penche en arriere, le ventre clair, quatre plaques sur le dos
	for (const [x, y, rot] of [[500, 140, -24], [574, 132, -6], [646, 150, 14], [704, 190, 34]]) P(5, placer('M -24 14 L 0 -34 L 24 14 Z', { rot, dx: x, dy: y }), { c: 'creme' });
	const corps = P(5, 'M 440 170 C 520 120, 680 150, 730 240 C 760 300, 720 350, 640 356 C 560 364, 470 340, 430 290 C 400 250, 404 200, 440 170 Z');
	P(5, 'M 430 286 C 470 332, 556 358, 640 352 C 604 330, 540 306, 490 250 C 468 252, 446 264, 430 286 Z', { c: 'creme', fin: true });
	L(5, 'M 476 296 l 18 -16 M 512 318 l 16 -18 M 552 334 l 12 -20 M 594 344 l 8 -20', { fin: true });
	L(5, 'M 560 176 C 600 172, 650 190, 684 226', { sous: corps, clair: true, fin: true });
	// le cou, la chaine et son medaillon
	const cou = P(4, 'M 318 164 C 372 132, 440 150, 476 200 C 486 246, 452 286, 404 296 C 350 290, 316 244, 306 196 Z');
	L(4, 'M 372 196 C 380 232, 410 256, 448 258', { sous: cou });
	P(4, rond(404, 252, 17), { c: 'acier', fin: true });
	L(4, 'M 397 247 l 2 0 M 409 247 l 2 0 M 398 258 l 12 0', { fin: true });
	L(4, 'M 430 176 l 14 10 M 446 196 l 12 12', { sous: cou, fin: true });
	// le bras du fond, puis celui de devant : minuscules, deux griffes chacun
	P(6, 'M 322 300 L 300 322 L 330 318 Z', { c: 'blanc' }); P(6, 'M 334 306 L 322 334 L 346 320 Z', { c: 'blanc' });
	P(6, ruban([[404, 270], [362, 286], [330, 310]], 32, 22));
	P(6, 'M 308 222 L 280 212 L 300 236 Z', { c: 'blanc' }); P(6, 'M 304 238 L 276 244 L 304 250 Z', { c: 'blanc' });
	P(6, ruban([[392, 236], [346, 252], [306, 234]], 34, 23));
	// la machoire : la gueule ouverte, les dents du bas, la langue qui claque au vent
	P(2, 'M 308 160 L 82 150 L 116 258 Z', { c: 'encre', plat: true });
	for (const d of dentsLigne(302, 176, 130, 252, 6, 24)) P(2, d, { c: 'blanc' });
	const machoire = P(2, 'M 308 166 L 112 252 C 106 278, 122 298, 148 298 C 222 300, 292 272, 334 214 C 342 194, 330 172, 308 166 Z');
	P(2, 'M 270 196 C 220 190, 160 214, 128 246 C 112 262, 110 290, 128 300 C 150 308, 170 292, 176 270 C 200 246, 250 232, 286 222 Z', { c: 'rose' });
	L(2, 'M 262 208 C 220 212, 176 232, 146 268', { fin: true });
	L(2, 'M 232 276 l 14 -6 M 262 264 l 12 -8', { sous: machoire, fin: true });
	// la tete : un gros museau, les dents du haut, l'oeil ravi
	for (const d of dentsLigne(104, 154, 292, 164, 7, 27)) P(1, d, { c: 'blanc' });
	const tete = P(1, 'M 336 64 C 300 28, 214 26, 156 52 C 108 72, 70 104, 62 132 C 58 148, 68 158, 86 158 L 300 170 C 334 170, 356 142, 356 112 C 356 92, 350 76, 336 64 Z');
	L(1, 'M 84 124 C 90 116, 100 116, 104 124', {}); L(1, 'M 126 146 C 170 136, 230 140, 286 156', { sous: tete, fin: true });
	L(1, 'M 150 76 l 14 10 M 154 92 l 8 -12 M 164 96 l 8 -12', { sous: tete, fin: true });
	oeil(1, 250, 112, 24, 242, 118, 10.5);
	// le casque : un bol trop petit, une etoile collee dessus, la jugulaire qui pend
	P(3, 'M 190 70 C 194 -2, 330 -8, 348 62 C 354 94, 348 116, 336 124 L 302 118 L 298 88 L 198 84 C 192 82, 189 76, 190 70 Z');
	P(3, eclat(262, 46, 19, 8, 5, 32, -1.57, 0), { c: 'jaune', fin: true });
	L(3, 'M 206 70 C 240 62, 290 62, 330 72', { fin: true }); L(3, 'M 318 122 C 314 136, 324 144, 318 156', {});
	L(3, 'M 212 40 C 222 26, 240 18, 258 16', { clair: true, fin: true });
	// la jambe avant : la cuisse en gigot, une genouillere, la basket bien a plat sur la planche
	P(7, pose(BASKET, 478, 409), { c: 'blanc' });
	L(7, pose('M -98 -8 L 0 -8', 478, 409), { fin: true }); L(7, pose('M -76 -34 L -60 -12 M -58 -44 L -42 -14', 478, 409), { fin: true });
	P(7, ruban([[474, 330], [456, 364], [442, 392]], 72, 48));
	const cuisse = P(7, placer(rond(0, 0, 96, 62), { rot: -14, dx: 546, dy: 306 }));
	P(7, rond(468, 332, 33), { c: 'acier' });
	L(7, eclat(468, 332, 15, 6, 5, 33, -1.57, 0), { fin: true });
	L(7, 'M 560 262 C 580 258, 602 262, 620 272', { sous: cuisse, clair: true, fin: true }); L(7, 'M 540 330 l 14 10 M 566 336 l 12 10', { sous: cuisse, fin: true });
	reflet(5, 470, 196, 26, 6, -30); reflet(9, 820, 268, 30, 6, 10); reflet(4, 350, 190, 5, 18, -20);
	return def;
}

export const GRANDS = [
	{ nom: 'tyranno', titre: 'le tyrannosaure en skate', zones: ZONES_TYRANNO, def: tyranno },
];

// Cette methode permet de lister les images de grands dessins : pour chacun le trait entier, le rempli de reference et ses 10
// zones, toutes au meme cadrage, donc superposables sans calcul.
export function imagesGrands(grands) {
	const out = [];
	const o = { marge: 0, trait: 8, contour: 11 };
	const studs = [36, 18];
	for (const G of grands) {
		const def = G.def();
		out.push({ groupe: G.nom, nom: `${G.nom}_trait`, W, H, svg: dessin(def, 'trait', W, H, o), studs, famille: G.nom, version: 'trait' });
		out.push({ groupe: G.nom, nom: `${G.nom}_rempli`, W, H, svg: dessin(def, 'rempli', W, H, o), studs, famille: G.nom, version: 'rempli' });
		for (let z = 1; z <= G.zones.length; z++) {
			out.push({
				groupe: G.nom, nom: `${G.nom}_zone_${String(z).padStart(2, '0')}`, W, H, svg: dessin(def, 'rempli', W, H, { ...o, zone: z, exact: true }),
				studs, famille: G.nom, version: 'zone', zone: z, couleur: G.zones[z - 1].couleur, meta: { partie: G.zones[z - 1].nom },
			});
		}
	}
	return out;
}

// Cette methode permet de lister les images du tyrannosaure.
export function images() {
	return imagesGrands(GRANDS);
}
