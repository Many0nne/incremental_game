// Montages de la cite du ciel (#141) : les images du lieu posees sur les captures de la version grise, aux places et aux tailles du jeu
// (shared/Sky, shared/Castle, server/World/Islands). Sorties dans retours-6/images-lieu/ (dossier des briefs).
// Usage : node assets/art/maquettes/ciel_montages.mjs [cour] [entier] [arrivee] [salle] [dessous] [ville] [route] [moulin] [meubles]   (sans argument : tous ; un par processus va plus vite)
// Les images sont celles de png/ : lancer d'abord build.mjs. Il faut ffmpeg dans le PATH.
import { mkdirSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { briefs } from './outils.mjs';
import { images as desChateau } from '../src/chateau.mjs';
import { images as desLieux } from '../src/ciel_lieux.mjs';
import { images as desDecors } from '../src/ciel_decor.mjs';
import { camera, retrouver, scene, pixels, devant, dedans, ecrire, al_ecran } from './camera.mjs';
import { melange } from '../src/style.mjs';

const LOT = join(briefs(), 'retours-6', 'images-lieu'), GRIS = join(briefs(), 'retours-6', 'version-grise', 'etape-2'), PNG = resolve(dirname(fileURLToPath(import.meta.url)), '..', 'png');
mkdirSync(LOT, { recursive: true });
const W = 1913, H = 685, INFO = Object.fromEntries([...desChateau(), ...desLieux(), ...desDecors()].map((i) => [i.nom, i]));
const fichier = (nom) => join(PNG, INFO[nom].groupe, `${nom}.png`), capture = (n) => pixels(join(GRIS, `${n}.jpg`), W, H);
// un mur blanc, tel qu'il se voit dans le ciel
const BLANC = '#e3e3e4';
const TINTS = ['#ff8a1f', '#ffac00', '#ff5eae', '#8f5bff', '#3080ff', '#ff4d5e'], SALLES = ['hangar', 'tresor', 'nuages', 'chambre', 'observatoire', 'terrasse'];
const Y = 80, SUD = -796, PROFOND = 26, HAUT = 12, DEMI = 42, NORD = -1002;
const image = (S, nom, coins, o) => S.image(fichier(nom), coins, o);
const carte = (S, nom, pied, o = {}) => { const [l, h] = INFO[nom].studs, k = o.k || 1; return S.carte(fichier(nom), pied, l * k, h * k, o); };

// Cette methode permet d'habiller le mur d'une marche : trois fois la largeur du dessin ; `part` : la couleur montee, de 0 (au trait) a 1.
function marche(S, etage, part) {
	const z = SUD - etage * PROFOND + 0.05, bas = Y + (etage - 1) * HAUT, salle = SALLES[etage - 1], paire = etage % 2 ? `${salle}_${SALLES[etage]}` : `${SALLES[etage - 2]}_${salle}`;
	S.face([[-DEMI, bas + HAUT, z], [DEMI, bas + HAUT, z], [DEMI, bas, z], [-DEMI, bas, z]], BLANC, 0.35);
	for (const version of ['trait', 'rempli']) {
		if (version === 'rempli' ? part <= 0 : part >= 1) continue;
		const nom = `marches_${paire}_${version}`, rect = INFO[nom].meta.reperes[salle];
		for (let i = 0; i < 3; i++) { const g = -DEMI + i * 28, d = g + 28; image(S, nom, [[g, bas + HAUT, z], [d, bas + HAUT, z], [d, bas, z], [g, bas, z]], { rect, bas: version === 'rempli' && part < 1 ? part : undefined }); }
	}
}
const clair = (etage, peint, t = 0.3) => (peint ? al_ecran(melange(TINTS[etage - 1], '#ffffff', t)) : BLANC);

// Cette methode permet de dresser tout le chateau, du fond vers la cour ; `etages` : ceux qui sont peints, `part` : la couleur du suivant.
function chateau(S, etages, part) {
	const fini = etages >= 6, v = (e) => (e <= etages ? 'rempli' : 'trait'), lum = {};
	const toit = (cote, z, pied, etage) => { S.fut([cote * 46.4, z], [Y, pied + 1.5], 6, clair(etage, etage <= etages)); carte(S, `toit_${v(etage)}`, [cote * 46.4, pied, z + 0.5], { miroir: cote < 0, ...lum }); };
	// la tour du bonnet, derriere la terrasse
	S.boite([-17, 17], [Y, 190], [-1012, -1004], clair(6, fini));
	S.face(rondZ(0, 178, -1003.9, 4), fini ? '#ffcd3c' : '#96d0ff');
	carte(S, `bonnet_${v(6)}`, [2.5, 184, -1003.6], lum);
	for (const cote of [-1, 1]) toit(cote, NORD, 174, 6);
	S.boite([-44, 44], [Y, 168], [-1004, NORD], clair(6, fini));
	for (let e = 6; e >= 0; e--) {
		const sol = Y + e * HAUT, z1 = SUD - e * PROFOND, z0 = e === 6 ? NORD : z1 - PROFOND, couleur = Math.max(e, 1), peint = couleur <= etages;
		S.face([[-DEMI, sol, z0], [DEMI, sol, z0], [DEMI, sol, z1], [-DEMI, sol, z1]], e ? clair(e, peint, 0.5) : '#eeeef2', 0.2);
		for (const cote of [-1, 1]) {
			S.boite(cote < 0 ? [-44, -42] : [42, 44], [Y, sol + 16], [z0, z1], clair(couleur, peint));
			S.face(rondX(cote * 41.95, sol + 9.5, (z0 + z1) / 2, 3.5), peint ? '#ffcd3c' : '#96d0ff', 0.3);
		}
		if (e) {
			marche(S, e, e <= etages ? 1 : e === etages + 1 ? part : 0);
			// l'escalier, contre la marche
			if (e <= etages) for (let i = 12; i >= 1; i--) { const cote = e % 2 ? -1 : 1, x = cote * (9 + (i - 0.5) * 2.75), t = al_ecran(TINTS[e - 1]); S.boite([x - 1.375, x + 1.375], [sol - HAUT, sol - HAUT + i], [z1, z1 + 9], i % 2 ? melange(t, '#ffffff', 0.4) : t, 0.15); }
		}
	}
	// la facade, son visage, ses tours
	const f = clair(1, etages >= 1), F = -794;
	S.boite([-44, -27], [Y, 106], [SUD, F], f).boite([27, 44], [Y, 106], [SUD, F], f).boite([-27, 27], [102.5, 106], [SUD, F], f);
	S.face([[-26.6, 106, F], [26.6, 106, F], [26.6, 102.7, F], [-26.6, 102.7, F]], f, 0);
	const R = INFO.visage.meta.reperes, z = F + 0.1, etat = fini ? 'eveille' : 'endormi';
	for (const cote of [-1, 1]) {
		// entre la tour (39,4) et la porte (27) ; l'image regarde a droite : celle de l'est se retourne
		const pan = (rect, y, l, h, teinte) => { const x = cote * 33.3, g = x + (cote * l) / 2, d = x - (cote * l) / 2; image(S, 'visage', [[g, y, z], [d, y, z], [d, y - h, z], [g, y - h, z]], { rect, teinte }); };
		pan(R[fini ? 'oeil_ouvert' : 'oeil_ferme'], 105, 10.6, 10.5, fini ? undefined : melange(TINTS[0], '#ffffff', etages >= 1 ? 0.3 : 1));
		pan(R.joue, 93.4, 6, 5.6);
	}
	image(S, 'visage', [[-27, 102.5, z], [27, 102.5, z], [27, 98.5, z], [-27, 98.5, z]], { rect: R[`dents_${etat}`] });
	for (const cote of [-1, 1]) toit(cote, F, 112, 1);
}
const rondZ = (x, y, z, r) => Array.from({ length: 24 }, (_, i) => [x + r * Math.cos((i * Math.PI) / 12), y + r * Math.sin((i * Math.PI) / 12), z]);
const rondX = (x, y, z, r) => Array.from({ length: 24 }, (_, i) => [x, y + r * Math.sin((i * Math.PI) / 12), z + r * Math.cos((i * Math.PI) / 12)]);

// --- les iles : la mer, le sol rentre, et les touffes tout autour ------------------------------------------------------------------------------------
const ILES = [{ x: 0, z: -560, a: 96, b: 64 }, { x: 0, z: -863, a: 72, b: 149 }, { x: 150, z: -690, a: 22, b: 22 }, { x: -150, z: -700, a: 22, b: 22 }, { x: -50, z: -656, a: 12, b: 10 }, { x: -58, z: -692, a: 10, b: 9 }];
const cartesDe = (ile) => {
	const out = [];
	for (const [rang, nom, dedans, dessus, k] of [[0, 'nuage_touffe', 3, 3.2, 1], [1, 'nuage_panse', 0, -3, 0.62]]) for (const nordSud of [true, false]) {
		const long = nordSud ? ile.a : ile.b, large = nordSud ? ile.b : ile.a, n = Math.max(Math.round((long * 2) / 14), 2);
		for (const cote of [-1, 1]) for (let i = 0; i < n; i++) {
			const le = -long + ((i + 0.5 + (rang ? 0.25 : -0.25)) * long * 2) / n, tr = cote * (large - dedans), j = out.length, t = k * (1 + 0.16 * Math.sin(j * 2.4));
			const nn = rang ? nom : `${nom}_${j % 2 ? 'a' : 'b'}`, h = INFO[nn].studs[1] * t;
			// au nord et au sud, tournees d'un cote puis de l'autre ; a l'est et a l'ouest, presque le long du bord : plus tournees, on en verrait la tranche
			out.push({ nom: nn, x: ile.x + (nordSud ? le : tr), z: ile.z + (nordSud ? tr : le), y: Y + dessus - h, k: t, lacet: nordSud ? (j % 2 ? 0.4 : -0.4) : Math.PI / 2 + (j % 2 ? 0.25 : -0.25), miroir: j % 3 === 0, nord: nordSud && cote < 0 });
		}
	}
	return out;
};
const loinDe = (cam, c) => cam.loin([c.x, c.y, c.z]);
const poser = (S, cam, liste) => liste.filter((c) => loinDe(cam, c) > 12).sort((a, b) => loinDe(cam, b) - loinDe(cam, a)).forEach((c) => carte(S, c.nom, [c.x, c.y, c.z], { k: c.k, lacet: c.lacet, miroir: c.miroir }));
// Cette methode permet d'etaler la mer de nuages, carreau par carreau, et de dresser de grosses touffes a l'horizon.
function mer(S, cam) {
	const tuiles = [], P = 64;
	for (let x = -320; x < 320; x += P) for (let z = -1152; z < -320; z += P) tuiles.push([x, z]);
	tuiles.sort((a, b) => cam.loin([b[0], 54, b[1]]) - cam.loin([a[0], 54, a[1]]));
	const fond = Array.from({ length: 13 }, (_, i) => ({ nom: 'nuage_panse', x: -330 + i * 55, y: 44, z: -1150, k: 1.7 + 0.3 * Math.sin(i * 2), lacet: 0, miroir: i % 2 === 0 }));
	poser(S, cam, fond);
	// un carreau en partie derriere la camera se decoupe en morceaux
	const etaler = (x, z, l, dx, dy) => {
		const loin = [[x, z], [x + l, z], [x, z + l], [x + l, z + l]].map(([a, b]) => cam.loin([a, 54, b]));
		if (Math.max(...loin) < 3) return;
		if (Math.min(...loin) > 3) { const k = INFO.nuage_mer.W / P, e = 0.05; image(S, 'nuage_mer', [[x, 54, z], [x + l + e, 54, z], [x + l + e, 54, z + l + e], [x, 54, z + l + e]], { rect: [dx * k, dy * k, l * k, l * k] }); return; }
		if (l > 2) for (const [i, j] of [[0, 0], [1, 0], [0, 1], [1, 1]]) etaler(x + (i * l) / 2, z + (j * l) / 2, l / 2, dx + (i * l) / 2, dy + (j * l) / 2);
	};
	for (const [x, z] of tuiles) etaler(x, z, P, 0, 0);
	poser(S, cam, [-1, 1].flatMap((c) => Array.from({ length: 11 }, (_, i) => ({ nom: 'nuage_panse', x: c * 322, y: 42, z: -1120 + i * 58, k: 1.6, lacet: -c * 1.05, miroir: i % 2 === 0 }))));
}
// au trait ou en couleur : ce que montrent phare et beffroi
const ETAT = { v: 'rempli' };
// Cette methode permet de poser une ile entiere ; `dessus` bati entre les touffes du nord et celles de devant.
function ile(S, cam, i, bati) {
	const I = ILES[i], C = cartesDe(I), r = Math.min(6, I.a / 3), moulin = cam.loin([-74, Y, -574]);
	if (i === 2 || i === 3) bati = bati || (() => carte(S, `${i === 2 ? 'phare' : 'beffroi'}_${ETAT.v}`, i === 2 ? [156, Y - 0.6, -696] : [-156, Y - 0.6, -706], { lacet: i === 2 ? -0.25 : 0.25 }));
	const devantCam = i === 1 ? (c) => c.z > -800 : i === 0 ? (c) => !c.nord && loinDe(cam, c) < moulin - 18 : (c) => !c.nord;
	poser(S, cam, C.filter((c) => !devantCam(c)));
	S.face([[I.x - I.a + r, Y, I.z - I.b + r], [I.x + I.a - r, Y, I.z - I.b + r], [I.x + I.a - r, Y, I.z + I.b - r], [I.x - I.a + r, Y, I.z + I.b - r]], '#e6e8ee', 0);
	if (bati) bati();
	poser(S, cam, C.filter(devantCam));
}

// --- ce qu'on garde de la capture par-dessus : l'interface et les personnages ---------------------------------------------------------------------------
const JAUGE = [[632, 24], [640, 13], [660, 9], [760, 13], [860, 11], [968, 4], [1060, 5], [1084, 6], [1078, 14], [1088, 22], [1076, 32], [1087, 38], [1076, 46], [1082, 53], [968, 58], [860, 68], [740, 74], [660, 72], [636, 60], [631, 44]];
const PIECE = [[1115, 38], [1122, 22], [1137, 17], [1152, 22], [1160, 32], [1170, 24], [1277, 23], [1279, 52], [1168, 54], [1156, 52], [1138, 60], [1120, 54]];
const garder = (S, px, ...polygones) => S.coller(px, dedans(W, H, [JAUGE, PIECE, ...polygones]));

// Cette methode permet de monter le chateau vu de la cour, sur la capture, a trois moments.
function cour() {
	const px = capture('cour-apres'), z = -794;
	const cam = retrouver([[[-27, 102.5, z], [807.5, 125]], [[27, 102.5, z], [1146.5, 125]], [[27, 80, z], [1129.5, 265]], [[-27, 80, z], [820.5, 265]], [[-27, 106, z], [797.5, 96]], [[27, 106, z], [1157.5, 96]]], [0, 91, -709, 0, -0.29], W, H);
	console.log('cour : camera', cam.p.map((v) => v.toFixed(2)).join(' '), `ecart ${cam.ecart.toFixed(1)} px`);
	// rien de peint ; trois etages, le quatrieme en cours ; tout
	return [[0, 0], [3, 0.55], [6, 0]].map(([n, part]) => {
		const S = scene(cam);
		// le ciel de la capture efface l'ancien chateau
		S.capture(px).ciel(586, 1384, 222, [0, 55, 110, 165, 218].map((y) => { const i = (y * W + 540) * 4; return '#' + [0, 1, 2].map((c) => px[i + c].toString(16).padStart(2, '0')).join(''); }));
		S.face([[-64, Y, -790], [64, Y, -790], [150, Y, -1060], [-150, Y, -1060]], '#edeef1', 0);
		chateau(S, n, part);
		return garder(S, px).pixels();
	});
}

// Cette methode permet de monter la meme cour, camera reculee et relevee : le chateau entier, sans capture dessous.
function leve() {
	return [[0, 0], [3, 0.55], [6, 0]].map(([n, part]) => {
		const cam = camera([-18, 104, -664, 0.08, 0.1], 940, 800, 70), S = scene(cam);
		S.ciel(0, 940, 800, ['#8fc9ee', '#c3dfee', '#c3dfee']);
		mer(S, cam);
		ile(S, cam, 1, () => chateau(S, n, part));
		return S.pixels();
	});
}

// Cette methode permet de monter l'ile d'arrivee sur sa capture : le moulin, le chateau au loin, et tous les nuages.
function arrivee() {
	const px = capture('pc-ile-moulin'), z = -794;
	const cam = retrouver([[[-27, 102.5, z], [977.5, 157.5]], [[27, 102.5, z], [1076.5, 157.5]], [[-27, 80, z], [977.5, 199]], [[27, 80, z], [1074.5, 199]], [[-50, 80.2, -606], [893.5, 256.5]], [[70, 80.2, -606], [1535, 257]], [[-74, 80, -567], [672, 315]], [[-81, 80, -574], [602, 304]]], [-30, 96, -505, 0.1, -0.29], W, H);
	console.log('arrivee : camera', cam.p.map((v) => v.toFixed(2)).join(' '), `ecart ${cam.ecart.toFixed(1)} px`);
	return [[0, 0, 0], [6, 0, 1]].map(([n, part, m]) => {
		const S = scene(cam), v = m ? 'rempli' : 'trait', lacet = 0.12;
		ETAT.v = v;
		S.ciel(0, W, H, ['#a9d3e8', '#b9d2de', '#bccfdb', '#bccfdb', '#bccfdb']);
		mer(S, cam);
		ile(S, cam, 1, () => chateau(S, n, part));
		for (const i of [2, 3, 5, 4]) ile(S, cam, i);
		const page_ = [[893, 257], [1535, 257], [W, 313], [W, 612], [630, 612], [650, 580]];
		ile(S, cam, 0, () => {
			const R = INFO['moulin_trait'], [l, h] = R.studs, x = -74, zz = -567, k = l / R.W;
			carte(S, `moulin_${v}`, [x, Y - 0.6, zz], { lacet });
			const my = Y - 0.6 + h - R.meta.reperes.moyeu[1] * k;
			carte(S, `moulin_ailes_${v}`, [x, my - 11, zz + 1.2], { lacet });
			// les petites maisons autour du moulin
			for (const [n, hx, hz, mi] of [['a', -86, -596, false], ['c', -62, -604, true], ['b', -52, -584, false], ['c', -88, -552, false], ['a', -70, -540, true]]) carte(S, `maison_${n}_${v}`, [hx, Y - 0.3, hz], { lacet, miroir: mi });
		});
		// la page et ceux qui y jouent viennent de la capture
		return garder(S, px, page_, [[18, 192], [78, 188], [80, 246], [66, 250], [64, 270], [32, 270], [30, 250], [18, 244]], [[100, 194], [132, 187], [162, 192], [162, 250], [146, 254], [144, 270], [114, 270], [112, 252], [100, 248]], [[14, 284], [24, 275], [70, 275], [79, 284], [79, 328], [62, 340], [58, 349], [36, 349], [32, 338], [14, 328]]).pixels();
	});
}

// Cette methode permet de regarder la cite d'en dessous, depuis la route, a contre-jour : c'est la que se voyaient les plateformes grises.
function dessous() {
	return [[-40, 66, -640, 0.12, 0.1], [40, 118, -640, -0.1, -0.35]].map((p) => {
		const cam = camera(p, 1100, 640, 70), S = scene(cam);
		S.ciel(0, 1100, 640, ['#8fc9ee', '#c3dfee', '#c3dfee']);
		mer(S, cam);
		if (p[1] < Y) {
			// d'en dessous : le ventre de l'ile porte le meme carreau que la mer
			const I = ILES[1], C = cartesDe(I);
			poser(S, cam, C.filter((c) => c.z < -1000));
			chateau(S, 3, 0.5);
			for (let z = -1010; z < -720; z += 73) for (let x = -66; x < 60; x += 66) image(S, 'nuage_mer', [[x, 78.5, z + 73], [x + 66, 78.5, z + 73], [x + 66, 78.5, z], [x, 78.5, z]], {});
			poser(S, cam, C.filter((c) => c.z >= -1000));
			ile(S, cam, 5);
		} else {
			ile(S, cam, 1, () => chateau(S, 3, 0.5));
			ile(S, cam, 5);
		}
		return S.pixels();
	});
}

// Cette methode permet de monter la salle du Tresor vue du joueur : le mur de la marche au trait, a moitie, puis fini, sous les personnages de la capture.
function salle() {
	const jaune = (r, g, b) => r > 165 && g > 125 && b < 90 && r - g > 14 && r - g < 80, gris = (r, g, b) => r > 196 && Math.abs(r - g) < 9 && Math.abs(g - b) < 10, rose = (r, g, b) => r > 190 && g < 150 && b > 130;
	const pA = capture('pc-etage2-paliers'), pB = capture('pc-etage2-fini');
	const cA = retrouver([...[0, 1, 2, 3].flatMap(() => [[[-42, 92, -848], [496.6, 403.4]], [[42, 92, -848], [1718.7, 403.4]], [[-42, 104, -848], [442, 223.4]], [[42, 104, -848], [1803, 223.4]]]), [[-42, 116, -874], [655, 78]], [[42, 116, -874], [1460, 78]], [[42, 104, -874], [1429, 200]]], [0, 105, -815, 0, -0.29], W, H);
	const cB = retrouver([[[-42, 92, -848], [607, 400.5]], [[-42, 104, -848], [566, 222]], [[-42, 116, -874], [725, 79]], [[42, 116, -874], [1528, 79]], [[42, 104, -874], [1491, 200]]], [-5, 105, -815, 0, -0.29], W, H);
	for (const [n, c] of [['paliers', cA], ['fini', cB]]) console.log(`salle ${n} : camera`, c.p.map((v) => v.toFixed(2)).join(' '), `ecart ${c.ecart.toFixed(1)} px`);
	const dans = (cam, z, bas, haut) => { const [a, b, c, d] = [[-42, haut, z], [42, haut, z], [42, bas, z], [-42, bas, z]].map(cam.voir); return (x, y) => { if (y < a[1] - 16 || y > c[1] + 9) return false; const t = (y - a[1]) / (d[1] - a[1]); return x > a[0] + (d[0] - a[0]) * t && x < b[0] + (c[0] - b[0]) * t; }; };
	const semer = (px, zone, estFond) => { const g = []; for (let y = 60; y < 420; y += 3) for (let x = 440; x < 1900; x += 3) { const i = (y * W + x) * 4; if (zone(x, y) && estFond(px[i], px[i + 1], px[i + 2])) g.push([x, y]); } return g; };
	// premier mur : on ne seme que la ou rien n'est devant, pour ne pas vider les personnages jaunes
	const z2A = dans(cA, -848, 92, 104), z3A = dans(cA, -874, 104, 116), z2B = dans(cB, -848, 92, 104), z3B = dans(cB, -874, 104, 116);
	const plusBas = (zone, y0) => (x, y) => y > y0 && zone(x, y), texte = (x, y) => x > 700 && x < 1105 && y > 238 && y < 352, marches = (x, y) => x > 1336 && y > 387 - Math.floor((x - 1336) / 96) * 29.5;
	const masques = {
		a2: devant(pA, W, H, plusBas(z2A, 238), semer(pA, (x, y) => z2A(x, y) && y > 210 && y < 320, jaune), jaune),
		a3: devant(pA, W, H, z3A, semer(pA, (x, y) => z3A(x, y) && x > 890, gris), gris),
		b2: devant(pB, W, H, plusBas(z2B, 226), semer(pB, (x, y) => z2B(x, y) && !marches(x, y) && (y < 335 || texte(x, y)) && x < 1330, jaune), jaune),
		b3: devant(pB, W, H, plusBas(z3B, 92), semer(pB, (x, y) => z3B(x, y), rose), rose),
	};
	const SAC = [[910, 334], [1006, 334], [1004, 404], [912, 404]], ESCALIER = [[1336, 387], [1430, 387], [1430, 360], [1515, 360], [1515, 331], [1612, 331], [1612, 302], [1708, 302], [1708, 272], [1815, 272], [1815, 240], [W, 240], [W, 480], [1336, 480]];
	// au trait, a moitie, puis pleine : son nom, son bonus, son escalier
	return [[pA, cA, 0, 0, 'a'], [pA, cA, 0.55, 0, 'a'], [pB, cB, 1, 0.9, 'b']].map(([px, cam, part, suivante, l]) => {
		const S = scene(cam).capture(px);
		marche(S, 3, suivante);
		S.coller(px, masques[`${l}3`]).coller(px, dedans(W, H, l === 'a' ? [[[500, 120], [668, 120], [668, 210], [500, 210]], [[1452, 70], [1475, 70], [1440, 210], [1425, 210]]] : [[[690, 118], [776, 118], [776, 146], [812, 146], [812, 178], [824, 180], [824, 218], [640, 218], [640, 190], [672, 178], [690, 150]]]));
		if (part < 1) S.face([[-42, 104, -855], [42, 104, -855], [42, 104, -848], [-42, 104, -848]], '#f0f0f3', 0);
		marche(S, 2, part);
		S.coller(px, masques[`${l}2`]);
		return garder(S, px, SAC, ...(l === 'a' ? [[[668, 125], [874, 125], [874, 206], [668, 206]]] : [ESCALIER, [[1262, 14], [1408, 14], [1408, 72], [1262, 72]]])).pixels();
	});
}

// demi-cotes de la page de la ville (shared/Layout, PAGE)
const PAGE = { x: 70, z: 54 };
// Cette methode permet de monter la place de la ville : la plante gardee, la premiere poussee, puis le haricot fini.
function ville() {
	const px = capture('pc-ville-barricades'), X = PAGE.x, Z = PAGE.z, P = 0.4;
	const cam = retrouver([[[-X, P, -Z], [580, 301]], [[X, P, -Z], [1006, 291]], [[X, P, Z], [1220, 348]], [[-5.2, 0, 71.2], [704, 425]], [[5.2, 0, 71.2], [823.5, 416]]], [14, 17, 104, -0.1, -0.29], W, H);
	console.log('ville : camera', cam.p.map((v) => v.toFixed(2)).join(' '), `ecart ${cam.ecart.toFixed(1)} px`);
	// l'ancienne barricade s'efface sous le bout de rue d'a cote
	const net = Buffer.from(px);
	for (let y = 338; y < 432; y++) for (let x = 694; x < 834; x++) { const d = Math.round(9 + Math.max(0, y - 375) * 0.05); px.copy(net, (y * W + x) * 4, ((y + d) * W + x - 144) * 4, ((y + d) * W + x - 143) * 4); }
	return [0, 1, 2].map((etape) => {
		const S = scene(cam).capture(net), v = etape ? 'rempli' : 'trait', haut = [0, 22, 114][etape];
		S.face([[-4, 0.1, 62], [4, 0.1, 62], [4, 0.1, 70], [-4, 0.1, 70]], '#96623c', 0.25);
		const barriere = (cote) => { const c = [[0, 71.2, 0], [5.2, 66, Math.PI / 2], [0, 60.8, 0], [-5.2, 66, Math.PI / 2]][cote]; S.carte(fichier('haricot_barricade'), [c[0], 0, c[1]], 12, 5.1, { lacet: c[2], brut: true }); };
		if (!etape) for (const c of [2, 1, 3]) barriere(c);
		if (haut) for (let i = 0; i < haut / 6; i++) {
			const r = 1.7 - (0.8 * i * 6) / 114, x = Math.sin((i + 1) * 0.7) * 1.2, z = 66 + Math.cos((i + 1) * 0.9) * 1.2 - 1.2, y = i * 6;
			if (cam.ecran(cam.local([x, y, z]))[1] < -60) break;
			const feuille = () => S.carte(fichier('haricot_feuille_rempli'), [x + (i % 2 ? -1 : 1) * 3.8, y + 2.2, z + (i % 3 ? 0.6 : -0.6)], 7, 3.9, { miroir: i % 2 === 1, brut: true });
			if (i % 3 === 0) feuille();
			S.fut([x, z], [y, y + 6.6], r, '#4bc84b', 0.25);
			if (i % 3) feuille();
		} else S.carte(fichier(`haricot_plant_${v}`), [0, 0.2, 67], 5, 5.9, { brut: true });
		if (!etape) {
			barriere(0);
			// la pancarte du jeu, avec le chiffre de la capture
			S.face([[-1.9, 4.5, 71.6], [1.9, 4.5, 71.6], [1.9, 1.7, 71.6], [-1.9, 1.7, 71.6]], '#e8d400', 0.25);
			const a = cam.voir([0, 3.1, 71.6]), large = 38, haute = 24, x0 = 743, y0 = 366, t = Buffer.from(net), g = new Uint8Array(W * H);
			for (let y = 0; y < haute; y++) for (let x = 0; x < large; x++) { const s = ((y0 + y) * W + x0 + x) * 4, d = (Math.round(a[1] - haute / 2) + y) * W + Math.round(a[0] - large / 2) + x; if (px[s] + px[s + 1] + px[s + 2] < 260) { px.copy(t, d * 4, s, s + 4); g[d] = 1; } }
			S.coller(t, g);
		}
		garder(S, px);
		return S.pixels();
	});
}

// Cette methode permet de monter la route sous l'orage : il guette, puis il tonne sur qui passe dessous. Camera relevee, comme sur la route.
function route() {
	const ici = [16, -622], orage = [24, -669], G = (n) => join(PNG, 'gribouillis', `${n}.png`);
	return [['guet', [44, -690]], ['tonne', [18, -684]]].map(([pose, [ox, oz]]) => {
		const cam = camera([ici[0] - 1, Y + 24, ici[1] + 25, 0.02, -0.12], 1100, 640, 70), S = scene(cam);
		S.ciel(0, 1100, 640, ['#a9d3e8', '#b9d2de', '#bccfdb', '#bccfdb']);
		mer(S, cam);
		ile(S, cam, 1, () => chateau(S, 1, 0.4));
		ile(S, cam, 5);
		ile(S, cam, 4);
		const rond_ = (x, y, z, r) => Array.from({ length: 32 }, (_, i) => [x + r * Math.cos((i * Math.PI) / 16), y, z + r * Math.sin((i * Math.PI) / 16)]);
		// la route peinte, pastille par pastille
		for (let i = 14; i >= 0; i--) { const z = ici[1] - 26 + 4 * (14 - i); S.face(rond_(ici[0] + Math.sin(z * 0.05) * 3, Y, z, 5), al_ecran(i % 2 ? '#ff4d5e' : '#ff6272'), 0); }
		const goutte = (i) => { const a = i * 2.4, d = Math.sqrt((i - 0.5) / 34) * 26; return [ox + Math.cos(a) * d, oz + Math.sin(a) * d, (i * 0.37) % 1]; };
		const pluie = (devant_) => { for (let i = 1; i <= 34; i++) { const [x, z, t] = goutte(i), y = Y + 29 * t; if (z > ici[1] === devant_ && Math.hypot(x - cam.oeil[0], z - cam.oeil[2]) > 22) S.face([[x - 0.12, y, z], [x + 0.12, y, z], [x + 0.12, y + 7, z], [x - 0.12, y + 7, z]], '#6096ff', 0); } };
		S.image(fichier(`orage_${pose}`), [[ox - 20, Y + 62, oz], [ox + 20, Y + 62, oz], [ox + 20, Y + 36, oz], [ox - 20, Y + 36, oz]], {});
		pluie(false);
		for (const [n, x, z] of [['plume_repos', -3, -17], ['krok_repos', 2, -13], ['blot_repos', -2.5, -8], ['tako_repos', 2.5, -4]]) S.carte(G(n), [ici[0] + x, Y, ici[1] + z], 3.4, 3.4);
		pluie(true);
		return S.pixels();
	});
}

// Cette methode permet de verifier que les ailes, a quatre angles, ne passent pas devant le regard du moulin avec leur moyeu.
function moulin() {
	return [0, 22.5, 45, 67.5].map((angle) => {
		const cam = camera([-74, Y + 17, -532, 0, 0.02], 440, 560, 62), S = scene(cam), [, h] = INFO.moulin_rempli.studs, k = h / 1024, my = Y + h - INFO.moulin_rempli.meta.reperes.moyeu[1] * k;
		S.ciel(0, 440, 560, ['#a9d3e8', '#bccfdb']).face([[-120, Y, -600], [-20, Y, -600], [-20, Y, -535], [-120, Y, -535]], '#e6e8ee', 0);
		carte(S, 'moulin_rempli', [-74, Y, -574]);
		S.carte(fichier('moulin_ailes_rempli'), [-74, my - 11, -572.8], 22, 22, { roulis: (-angle * Math.PI) / 180 });
		return S.pixels();
	});
}

// Cette methode permet de verifier qu'un meuble, a sa place contre le mur de cote, laisse voir qui passe derriere : camera du jeu, dans l'axe du meuble.
function meubles() {
	return [['or', 2, 7.4], ['etal', 3, 9.4], ['lit', 4, 7.6], ['longuevue', 5, 9]].flatMap(([n, e]) => ['trait', 'rempli'].map((v) => {
		const sol = Y + e * HAUT, z1 = SUD - e * PROFOND, cote = e % 2 ? 1 : -1, x = cote * 33, peint = v === 'rempli';
		// le joueur est a 4 studs derriere le meuble, la camera a 24,5 derriere lui et 16,5 plus haut que le sol
		const cam = camera([x - cote * 5, sol + 16.5, z1 - 11 + 24.5, 0, -0.42], 470, 400, 62), S = scene(cam), c = (t) => (peint ? al_ecran(melange(TINTS[e - 1], '#ffffff', t)) : BLANC);
		S.ciel(0, 470, 400, ['#a9d3e8', '#bccfdb']);
		S.face([[-DEMI, sol, z1 - PROFOND], [DEMI, sol, z1 - PROFOND], [DEMI, sol, z1], [-DEMI, sol, z1]], c(0.5), 0.2);
		marche(S, e + 1, 0);
		S.boite(cote < 0 ? [-44, -42] : [42, 44], [Y, sol + 16], [z1 - PROFOND, z1], c(0.3));
		S.carte(join(PNG, 'personnages', 'sket_debout.png'), [x - cote * 2, sol, z1 - 11], 4.4, 5.5).carte(join(PNG, 'gribouillis', 'blot_repos.png'), [x - cote * 6, sol, z1 - 10], 3.4, 3.4);
		carte(S, `meuble_${n}_${v}`, [x, sol, z1 - 6.5]);
		return S.pixels();
	}));
}

// Cette methode permet de ranger des vues de meme taille, l'une sous l'autre ou cote a cote, separees d'un filet.
function ranger(vues, l, h, enColonne) {
	const F = 10, n = vues.length, L = enColonne ? l : n * (l + F) - F, HT = enColonne ? n * (h + F) - F : h, out = Buffer.alloc(L * HT * 4);
	for (let i = 3; i < out.length; i += 4) out[i] = 255;
	vues.forEach((v, i) => { for (let y = 0; y < h; y++) v.copy(out, ((enColonne ? i * (h + F) + y : y) * L + (enColonne ? 0 : i * (l + F))) * 4, y * l * 4, (y + 1) * l * 4); });
	return [out, L, HT];
}
const MONTAGES = {
	cour: ['montage_cour', cour, W, H, true], entier: ['montage_chateau_entier', leve, 940, 800, false], arrivee: ['montage_arrivee', arrivee, W, H, true],
	salle: ['montage_salle_tresor', salle, W, H, true], dessous: ['montage_nuages', dessous, 1100, 640, false],
	ville: ['montage_ville_haricot', ville, W, H, true], route: ['montage_route_orage', route, 1100, 640, false], moulin: ['montage_moulin_ailes', moulin, 440, 560, false], meubles: ['montage_meubles', meubles, 470, 400, false],
};
const choix = process.argv.slice(2).filter((m) => MONTAGES[m]);
for (const m of choix.length ? choix : Object.keys(MONTAGES)) {
	const [nom, faire, l, h, enColonne] = MONTAGES[m], [px, L, HT] = ranger(faire(), l, h, enColonne);
	ecrire(px, L, HT, join(LOT, `${nom}.png`));
	console.log(`${nom}.png  ${L}x${HT}`);
}
