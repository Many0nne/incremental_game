// Planches par famille et vues d'ambiance des lieux du monde ouvert, montees a plat depuis les PNG livres (vues/*.png).
// Les vues d'ambiance (1600 x 900) disent au constructeur de la carte a quoi chaque zone doit ressembler.
import { COULEURS } from './monde_kit.mjs';

const PAPIER = '#fff6dc';
const hex = (c) => [1, 3, 5].map((i) => parseInt(c.slice(i, i + 2), 16) / 255);

// Cette methode permet d'obtenir les outils de montage d'une page : poser une image par son pied, la teinter, l'etiqueter.
function outils(manifeste) {
	const a = (cle) => manifeste.images[cle];
	const teintes = new Map();
	// teinte : nom d'une des six couleurs, ou couleur « #rrggbb » ; rendue par un filtre qui multiplie, comme Color3 en jeu
	const filtre = (t) => {
		if (!t) return '';
		const c = COULEURS[t] || t;
		if (!teintes.has(c)) teintes.set(c, `t${teintes.size}`);
		return `filter:url(#${teintes.get(c)});`;
	};
	const img = (cle, x, y, w, h, o = {}) => (a(cle)
		? `<img src="../png/${cle}.png" style="position:absolute;left:${Math.round(x)}px;top:${Math.round(y)}px;width:${Math.round(w)}px;height:${Math.round(h)}px;${filtre(o.teinte)}${o.style || ''}">`
		: `<div style="position:absolute;left:${x}px;top:${y}px;width:${w}px;height:${h}px;outline:2px dashed #e23a63;color:#e23a63;font-size:12px">${cle} ?</div>`);
	// pose : image entiere, centree en x, pied a ySol, large de w pixels
	const pose = (cle, x, ySol, w, o = {}) => {
		const px = a(cle)?.px || [1, 1], h = (w * px[1]) / px[0];
		return img(cle, x - w / 2, ySol - h, w, h, o);
	};
	// paire teinte / fixe empilee, teintee
	const paire = (base, x, ySol, w, teinte, o = {}) => pose(`${base}_fixe`, x, ySol, w, o) + pose(`${base}_teinte`, x, ySol, w, { ...o, teinte });
	const et = (x, y, t, w = 260, extra = '') => `<div class="et" style="left:${Math.round(x)}px;top:${Math.round(y)}px;width:${Math.round(w)}px;${extra}">${t}</div>`;
	const defs = () => `<svg width="0" height="0" style="position:absolute"><defs>${[...teintes].map(([c, id]) => {
		const [r, g, b] = hex(c);
		return `<filter id="${id}" color-interpolation-filters="sRGB"><feColorMatrix type="matrix" values="${r} 0 0 0 0  0 ${g} 0 0 0  0 0 ${b} 0 0  0 0 0 1 0"/></filter>`;
	}).join('')}</defs></svg>`;
	return { a, img, pose, paire, et, defs };
}

// Cette methode permet d'emballer le corps d'une page dans son document HTML, a la taille exacte de l'image rendue.
function page(nom, mots, W, H, corps, O, fond = '#f3f6fb') {
	const html = `<!doctype html><html lang="fr"><head><meta charset="utf-8"><title>${nom}</title><style>
html,body{margin:0;background:${fond};font-family:'Segoe UI',Arial,sans-serif;color:#17141f}
body{width:${W}px;height:${H}px;overflow:hidden;position:relative}
h1{position:absolute;left:20px;top:10px;margin:0;font-size:28px}
.zone{position:absolute;overflow:hidden;border-radius:10px;box-shadow:0 0 0 2px #c9cfdd}
.et{position:absolute;font-size:15px;font-weight:600;text-align:center;line-height:1.15}
.nom{position:absolute;font-family:Impact,'Arial Black',sans-serif;text-align:center;color:#17141f;white-space:nowrap}
img{display:block}
</style></head><body>${O.defs()}${corps}</body></html>`;
	return { nom, mots, W, H, html };
}

// Cette methode permet de monter un atelier complet comme le jeu l'assemblera : facade teintee, plaque et nom, panneau
// d'equipe (cases prises, vides, a debloquer), cuve et disque. K = pixels par stud, (x, ySol) = milieu du pied de la facade.
function atelier(O, x, ySol, K, teinte, nom, equipe, vides, o = {}) {
	const F = O.a('atelier/facade_fixe');
	if (!F) return '';
	const w = 24 * K, s = w / F.px[0], h = F.px[1] * s, x0 = x - w / 2, y0 = ySol - h;
	const R = F.reperes;
	let c = '';
	if (o.disque !== false) {
		const d = 8 * K, yd = ySol + 14 * K * 0.42;
		c += `<div style="position:absolute;left:${x - d / 2}px;top:${yd - d * 0.19}px;width:${d}px;height:${d}px;transform:scaleY(.38);transform-origin:50% 19%">` +
			O.img('monde/disque_fixe', 0, 0, d, d) + O.img('monde/disque_teinte', 0, 0, d, d, { teinte }) + `</div>`;
	}
	c += O.paire('atelier/facade', x, ySol, w, teinte);
	const [px, py, pw, ph] = R.plaque.map((v) => v * s);
	c += O.img('atelier/plaque_nom', x0 + px, y0 + py, pw, ph);
	c += `<div class="nom" style="left:${x0 + px}px;top:${y0 + py + ph * 0.12}px;width:${pw}px;font-size:${ph * 0.62}px;line-height:${ph * 0.76}px">${nom}</div>`;
	const [gx, gy] = R.panneau.map((v) => v * s), t = R.casePx * s;
	for (let i = 0; i < 28; i++) {
		const cx = x0 + gx + (i % 7) * t, cy = y0 + gy + Math.floor(i / 7) * t;
		const etat = i < equipe.length ? 'prise' : i < equipe.length + vides ? 'vide' : 'verrou';
		c += O.img(`atelier/case_${etat}`, cx, cy, t, t);
		if (etat === 'prise') c += O.img(`gribouillis/${equipe[i]}_repos`, cx - t * 0.06, cy - t * 0.08, t * 1.12, t * 1.12);
	}
	if (o.cuve !== false) c += O.pose('atelier/cuve', x - 10.2 * K, ySol + 2.4 * K, 6.5 * K);
	return c;
}

const EQUIPES = [
	['Lina_2015', ['blot', 'zippy', 'grumpf', 'plume'], 1],
	['xX_Tom_Xx', ['blot', 'zippy', 'grumpf', 'plume', 'krok', 'mine', 'skwiz', 'radin', 'tako'], 2],
	['manyonne', ['blot', 'zippy', 'grumpf', 'plume', 'krok', 'mine', 'skwiz', 'radin', 'boucan', 'tako', 'buvard', 'piko', 'volt', 'megalo', 'blot', 'krok', 'tako', 'volt'], 3],
	['Sacha', ['blot', 'zippy', 'grumpf', 'plume', 'boucan'], 0],
	['', [], 0],
	['PiouPiou', ['blot', 'zippy', 'grumpf', 'plume', 'piko', 'buvard', 'megalo'], 4],
];

// Cette methode permet de monter le rang des six ateliers, chacun de sa couleur, sur le sol de la place.
function rang(O, x0, ySol, K) {
	return Object.keys(COULEURS).map((teinte, i) => {
		const [nom, equipe, vides] = EQUIPES[i];
		return atelier(O, x0 + i * 30 * K, ySol, K, teinte, nom, equipe, vides);
	}).join('');
}

// Cette methode permet de monter la planche de l'atelier : le rang de six, les pieces une a une, puis le rang vu de loin.
function plancheAtelier(M) {
	const O = outils(M), W = 2200;
	let c = '<h1>Atelier du joueur · planche</h1>';
	const K = 11.6;
	c += `<div class="zone" style="left:20px;top:60px;width:${W - 40}px;height:440px;background:#cfe6f5"><div style="position:absolute;left:0;top:300px;width:100%;height:140px;background:#efe9da"></div>${rang(O, 200, 330, K)}</div>`;
	c += O.et(20, 506, 'le rang de six, chacun de sa couleur (image « teinte » multipliée par la couleur), panneaux à des avancements différents ; le cinquième est libre', W - 40);
	let s = '';
	s += O.pose('atelier/facade_fixe', 300, 560, 520) + O.et(40, 566, 'facade_fixe (1024 × 1004, 24 × 23,5 studs)', 520);
	s += O.pose('atelier/facade_teinte', 850, 560, 520) + O.et(590, 566, 'facade_teinte : blanche, prend la couleur du joueur', 520);
	s += O.paire('atelier/facade', 1400, 560, 520, 'bleu') + O.et(1140, 566, 'les deux empilées, teinte bleue', 520);
	s += O.pose('atelier/cuve', 1890, 330, 300) + O.et(1740, 336, 'cuve (512 × 544)', 300);
	s += O.img('atelier/plaque_nom', 1700, 400, 380, 95) + O.et(1700, 500, 'plaque_nom (étirable, vierge)', 380);
	['vide', 'prise', 'verrou'].forEach((e, i) => { s += O.img(`atelier/case_${e}`, 1690 + i * 140, 546, 128, 128) + O.et(1680 + i * 140, 566 + 112, `case_${e}`, 148); });
	s += O.img('monde/disque_fixe', 1700, 720, 150, 150) + O.img('monde/disque_teinte', 1700, 720, 150, 150, { teinte: 'rouge' });
	s += O.img('monde/disque_fixe', 1860, 720, 150, 150) + O.img('monde/disque_teinte', 1860, 720, 150, 150, { teinte: 'bleu' });
	s += O.img('monde/fleche_sol', 2030, 740, 110, 110) + O.et(1700, 874, 'disque (cercle teinté) et flèche au sol', 440);
	c += `<div class="zone" style="left:20px;top:540px;width:${W - 40}px;height:900px;background:${PAPIER}">${s}</div>`;
	// de loin : a 150 studs sur un ecran de 1080 px de haut, un stud fait 5 px ; sur un Galaxy A06, 3,4 px
	let l = `<div style="position:absolute;left:0;top:150px;width:100%;height:110px;background:#efe9da"></div>`;
	l += rang(O, 110, 170, 5.1) + O.et(20, 226, 'PC, vu de 150 studs (5,1 px par stud)', 900);
	l += rang(O, 1250, 170, 3.4) + O.et(1150, 226, 'Galaxy A06, vu de 150 studs (3,4 px par stud)', 700);
	c += `<div class="zone" style="left:20px;top:1460px;width:${W - 40}px;height:260px;background:#cfe6f5">${l}</div>`;
	return page('planche_atelier', ['atelier', 'monde'], W, 1740, c, O);
}

// Cette methode permet de monter une porte de zone comme le jeu l'assemblera : vitre, chiffres poses dessus, arche teintee.
function porte(O, x, ySol, K, teinte, nombre, teinteChiffre) {
	const A = O.a('porte/arche_fixe');
	if (!A) return '';
	const w = 20.2 * K, s = w / A.px[0], x0 = x - w / 2, y0 = ySol - A.px[1] * s;
	const R = A.reperes.chiffre, hc = R.hauteurPx * s, wc = hc * 320 / 512, pas = wc * 0.84;
	const chiffres = String(nombre).split('');
	let c = O.pose('porte/vitre', x, ySol, w);
	chiffres.forEach((n, i) => {
		c += O.img(`porte/chiffre_${n}`, x0 + R.centre[0] * s + (i - (chiffres.length - 1) / 2) * pas - wc / 2, y0 + R.centre[1] * s - hc / 2, wc, hc, { teinte: teinteChiffre });
	});
	return c + O.paire('porte/arche', x, ySol, w, teinte);
}

// Cette methode permet de monter la planche de la porte : quatre portes devant leur zone, les pieces, puis vues de loin.
function planchePorte(M) {
	const O = outils(M), W = 2200;
	const cas = [['bleu', 3, '#2a6fb0', 'The Docks'], ['violet', 5, '#3a2a6a', 'Haunted Fair'], ['vert', 8, '#3f9a4a', 'Dino Hill'], ['orange', 12, '#8a8f9c', 'deux chiffres']];
	let c = '<h1>Porte de zone · planche</h1>';
	let s = '';
	cas.forEach(([teinte, n, fond, nom], i) => {
		const x = 280 + i * 540;
		s += `<div style="position:absolute;left:${x - 250}px;top:70px;width:500px;height:330px;background:${fond}"></div>` +
			`<div style="position:absolute;left:${x - 250}px;top:330px;width:500px;height:70px;background:rgba(255,255,255,.35)"></div>`;
		s += porte(O, x, 470, 19, teinte, n, i === 3 ? 'jaune' : undefined) + O.et(x - 250, 480, `${nom} · arche ${teinte}, chiffre ${i === 3 ? 'jaune' : 'blanc'}`, 500);
	});
	c += `<div class="zone" style="left:20px;top:60px;width:${W - 40}px;height:520px;background:#efe9da">${s}</div>`;
	s = O.pose('porte/arche_fixe', 220, 470, 380) + O.et(30, 476, 'arche_fixe (940 × 1024, 20,2 × 22 studs)', 380);
	s += O.pose('porte/arche_teinte', 640, 470, 380) + O.et(450, 476, 'arche_teinte', 380);
	s += `<div style="position:absolute;left:880px;top:40px;width:400px;height:440px;background:#3a2a6a"></div>` + O.pose('porte/vitre', 1080, 470, 380) + O.et(890, 476, 'vitre, seule, sur fond sombre', 380);
	for (let n = 0; n < 10; n++) s += O.img(`porte/chiffre_${n}`, 1320 + (n % 5) * 168, 30 + Math.floor(n / 5) * 240, 144, 230);
	s += O.et(1320, 506 - 14, 'chiffre_0 à chiffre_9 (320 × 512), blancs : le jeu peut les teinter', 840);
	c += `<div class="zone" style="left:20px;top:600px;width:${W - 40}px;height:530px;background:${PAPIER}">${s}</div>`;
	s = `<div style="position:absolute;left:0;top:150px;width:100%;height:90px;background:#efe9da"></div>`;
	cas.forEach(([teinte, n, fond], i) => {
		for (const [x0, K] of [[150, 5.1], [1250, 3.4]]) {
			const x = x0 + i * (K * 40);
			s += `<div style="position:absolute;left:${x - K * 16}px;top:${170 - K * 24}px;width:${K * 32}px;height:${K * 24}px;background:${fond}"></div>` + porte(O, x, 172, K, teinte, n, i === 3 ? 'jaune' : undefined);
		}
	});
	s += O.et(20, 206, 'PC, vu de 150 studs (5,1 px par stud)', 900) + O.et(1150, 206, 'Galaxy A06, vu de 150 studs (3,4 px par stud)', 700);
	c += `<div class="zone" style="left:20px;top:1150px;width:${W - 40}px;height:240px;background:#cfe6f5">${s}</div>`;
	return page('planche_porte', ['porte'], W, 1410, c, O);
}

// Cette methode permet de lister les pages a rendre : planches par famille, puis vues d'ambiance par zone.
export function vues(manifeste) {
	return [plancheAtelier(manifeste), planchePorte(manifeste)];
}
