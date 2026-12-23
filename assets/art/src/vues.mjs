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
	s += O.pose('atelier/cuve', 1890, 330, 300) + O.et(1740, 336, 'cuve (512 × 520)', 300);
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

// Cette methode permet de monter un immeuble comme le jeu l'assemblera : une boite de couleur bordee d'un trait, un calque
// de rez-de-chaussee par colonne, un calque d'etage repete, un toit dresse au bord. Une colonne fait 12,5 studs, un etage 10.
function immeuble(O, x, ySol, K, mur, rdc, etages, toit, o = {}) {
	const cols = rdc.length, tw = 12.5 * K, th = 10 * K, w = cols * tw, h = (etages.length + 1) * th, x0 = x - w / 2, y0 = ySol - h;
	const bord = Math.max(2, Math.round(0.24 * K));
	let c = `<div style="position:absolute;left:${x0}px;top:${y0}px;width:${w}px;height:${h}px;background:${mur};box-shadow:inset 0 0 0 ${bord}px #17141f, inset ${-K * 0.9}px 0 0 ${bord}px rgba(23,20,31,.16)"></div>`;
	etages.forEach((e, j) => { for (let i = 0; i < cols; i++) c += O.img(`ville/${e}`, x0 + i * tw, y0 + j * th, tw, th); });
	if (o.devanture) c += O.img(o.devanture, x0, ySol - th, w, th);
	else rdc.forEach((r, i) => { c += O.img(`ville/${r}`, x0 + i * tw, ySol - th, tw, th); });
	if (toit) c += O.pose(`ville/${toit}`, x0 + tw / 2 + (o.toitCol || 0) * tw, y0 + bord, tw);
	return c;
}

// Cette methode permet d'ecrire un nom sur une enseigne vierge, comme le jeu le fera (repere « texte » du manifeste).
function nomSur(O, cle, x, ySol, w, texte, repere = 'texte', couleur = '#17141f') {
	const A = O.a(cle);
	if (!A) return '';
	const s = w / A.px[0], x0 = x - w / 2, y0 = ySol - A.px[1] * s;
	const liste = Array.isArray(A.reperes[repere][0]) ? A.reperes[repere] : [A.reperes[repere]];
	return [].concat(texte).map((t, i) => {
		const [bx, by, bw, bh] = liste[i].map((v) => v * s);
		return `<div class="nom" style="left:${x0 + bx}px;top:${y0 + by}px;width:${bw}px;font-size:${bh * 0.7}px;line-height:${bh}px;color:${couleur}">${t}</div>`;
	}).join('');
}

// Cette methode permet de monter la planche de la ville : une rue assemblee, puis chaque piece, puis la rue vue de loin.
function rue(O, x0, ySol, K) {
	let c = '';
	c += immeuble(O, x0 + 12 * K, ySol, K, '#ffb86b', ['rdc_a'], ['etage_a', 'etage_a', 'etage_a'], 'toit_a');
	c += immeuble(O, x0 + 33 * K, ySol, K, '#9fd3ff', ['rdc_b', 'rdc_d'], ['etage_b', 'etage_b'], 'toit_b', { toitCol: 1 });
	c += immeuble(O, x0 + 60 * K, ySol, K, '#ffe27a', ['rdc_c'], ['etage_d', 'etage_c', 'etage_d', 'etage_d'], 'toit_b');
	c += immeuble(O, x0 + 87 * K, ySol, K, '#ff9aa8', ['', ''], ['etage_c'], null, { devanture: 'ville/artshop_devanture' });
	c += O.pose('ville/artshop_enseigne', x0 + 87 * K, ySol - 19.4 * K, 16 * K) + nomSur(O, 'ville/artshop_enseigne', x0 + 87 * K, ySol - 19.4 * K, 16 * K, 'ART SHOP');
	c += immeuble(O, x0 + 112 * K, ySol, K, '#b9a4ff', ['rdc_d'], ['etage_a', 'etage_d'], 'toit_a');
	c += O.pose('ville/arbre', x0 + 22.5 * K, ySol + 2 * K, 10 * K) + O.pose('ville/reverbere', x0 + 46 * K, ySol + 2 * K, 5 * K);
	c += O.pose('ville/banc', x0 + 52 * K, ySol + 2.4 * K, 7 * K) + O.pose('ville/arret_bus', x0 + 71 * K, ySol + 3 * K, 15 * K);
	c += O.pose('ville/panneau_rue', x0 + 101 * K, ySol + 2 * K, 6.5 * K) + nomSur(O, 'ville/panneau_rue', x0 + 101 * K, ySol + 2 * K, 6.5 * K, ['DOCKS', 'FAIR'], 'textes', '#fff');
	c += O.pose('ville/kiosque', x0 + 128 * K, ySol + 2 * K, 12 * K) + O.pose('ville/arbre', x0 + 140 * K, ySol + 1 * K, 9 * K);
	return c;
}
function plancheVille(M) {
	const O = outils(M), W = 2200;
	let c = '<h1>Ville (Downtown) · planche</h1>';
	const K = 14.6, sol = 760;
	let s = `<div style="position:absolute;left:0;top:${sol}px;width:100%;height:160px;background:#e9e2d0"></div><div style="position:absolute;left:0;top:${sol + 60}px;width:100%;height:100px;background:#8f96a8"></div>`;
	for (let i = 0; i < 4; i++) s += `<div style="position:absolute;left:${900 + i * 8 * K * 0.9}px;top:${sol + 60}px;width:${8 * K * 0.9}px;height:100px;overflow:hidden">${O.img('ville/passage_pieton', 0, -8, 8 * K * 0.9, 116)}</div>`;
	s += rue(O, 40, sol, K);
	c += `<div class="zone" style="left:20px;top:60px;width:${W - 40}px;height:920px;background:#cfe6f5">${s}</div>`;
	c += O.et(20, 986, 'une rue assemblée : chaque immeuble est une boîte de couleur, un calque de rez-de-chaussée, un calque d\'étage répété, un toit · textes écrits par le jeu', W - 40);
	s = '';
	['etage_a', 'etage_b', 'etage_c', 'etage_d', 'rdc_a', 'rdc_b', 'rdc_c', 'rdc_d'].forEach((n, i) => {
		const x = 20 + (i % 4) * 300, y = 20 + Math.floor(i / 4) * 280;
		s += `<div style="position:absolute;left:${x}px;top:${y}px;width:280px;height:224px;background:${['#ffb86b', '#9fd3ff', '#ffe27a', '#b9a4ff'][i % 4]};outline:1px dashed #17141f"></div>` + O.img(`ville/${n}`, x, y, 280, 224) + O.et(x, y + 230, `${n} · ${O.a(`ville/${n}`)?.quoi || ''}`, 280);
	});
	s += `<div style="position:absolute;left:1220px;top:20px;width:560px;height:224px;background:#ff9aa8;outline:1px dashed #17141f"></div>` + O.img('ville/artshop_devanture', 1220, 20, 560, 224) + O.et(1220, 250, 'artshop_devanture (25 × 10 studs)', 560);
	s += O.pose('ville/artshop_enseigne', 1990, 250, 340) + O.et(1820, 256, 'artshop_enseigne (banderole vierge)', 340);
	s += O.pose('ville/toit_a', 1360, 440, 280) + O.pose('ville/toit_b', 1660, 440, 280) + O.et(1220, 446, 'toit_a, toit_b', 580);
	s += `<div style="position:absolute;left:1840px;top:330px;width:300px;height:150px;background:#8f96a8"></div>` + O.img('ville/passage_pieton', 1840, 330, 150, 150) + O.img('ville/passage_pieton', 1990, 330, 150, 150) + O.et(1840, 486, 'passage_pieton, répété deux fois', 300);
	let x = 60;
	for (const [n, w] of [['reverbere', 150], ['arbre', 330], ['banc', 250], ['panneau_rue', 220], ['arret_bus', 420], ['kiosque', 380]]) {
		s += O.pose(`ville/${n}`, x + w / 2, 1010, w) + O.et(x, 1016, n, w);
		x += w + 60;
	}
	c += `<div class="zone" style="left:20px;top:1020px;width:${W - 40}px;height:1050px;background:${PAPIER}">${s}</div>`;
	s = `<div style="position:absolute;left:0;top:250px;width:100%;height:70px;background:#e9e2d0"></div>` + rue(O, 40, 256, 5.1) + rue(O, 1100, 256, 3.4);
	s += O.et(20, 290, 'PC, vu de 150 studs (5,1 px par stud)', 900) + O.et(1100, 290, 'Galaxy A06, vu de 150 studs (3,4 px par stud)', 700);
	c += `<div class="zone" style="left:20px;top:2090px;width:${W - 40}px;height:320px;background:#cfe6f5">${s}</div>`;
	return page('planche_ville', ['ville'], W, 2430, c, O);
}

// Cette methode permet d'aligner des pieces sur une ligne de sol, chacune avec son nom : [cle, largeur en pixels].
function rangee(O, pieces, x0, ySol, ecart = 50) {
	let c = '', x = x0;
	for (const [cle, w] of pieces) {
		c += O.pose(cle, x + w / 2, ySol, w) + O.et(x - 20, ySol + 6, `${cle.replace(/^.*\//, '')}<br><span style="font-weight:400">${(O.a(cle)?.px || []).join(' × ')} · ${(O.a(cle)?.studs || []).join(' × ')} studs</span>`, w + 40);
		x += w + ecart;
	}
	return c;
}

// Cette methode permet de monter la grande roue comme le jeu l'assemblera : support, roue tournee de `angle` degres autour
// de l'axe, huit nacelles accrochees a ses points, toujours droites.
function grandeRoue(O, x, ySol, K, angle = 0) {
	const S = O.a('fete/roue_support'), R = O.a('fete/roue'), N = O.a('fete/nacelle');
	if (!S || !R || !N) return '';
	const ws = S.studs[0] * K, s = ws / S.px[0], ax = x - ws / 2 + S.reperes.axe[0] * s, ay = ySol - S.px[1] * s + S.reperes.axe[1] * s;
	const wr = R.studs[0] * K, r = wr / R.px[0], wn = N.studs[0] * K, n = wn / N.px[0];
	let c = O.pose('fete/roue_support', x, ySol, ws);
	c += O.img('fete/roue', ax - R.reperes.centre[0] * r, ay - R.reperes.centre[1] * r, wr, wr, { style: `transform:rotate(${angle}deg);transform-origin:${R.reperes.centre[0] * r}px ${R.reperes.centre[1] * r}px` });
	for (let i = 0; i < 8; i++) {
		const a = ((i * 45 + 22.5 + angle) * Math.PI) / 180, nx = ax + Math.cos(a) * R.reperes.rayonNacellesPx * r, ny = ay + Math.sin(a) * R.reperes.rayonNacellesPx * r;
		c += O.img('fete/nacelle', nx - N.reperes.accroche[0] * n, ny - N.reperes.accroche[1] * n, wn, N.px[1] * n);
	}
	return c;
}

// Cette methode permet de tendre une guirlande entre deux points de meme hauteur, en la repetant.
function guirlande(O, x1, x2, y, K) {
	const G = O.a('fete/guirlande');
	if (!G) return '';
	const w = G.studs[0] * K, h = (w * G.px[1]) / G.px[0], n = Math.max(1, Math.round((x2 - x1) / w)), pas = (x2 - x1) / n;
	return Array.from({ length: n }, (_, i) => O.img('fete/guirlande', x1 + i * pas, y, pas, h)).join('');
}

// Cette methode permet de monter la planche de la fete hantee : la scene assemblee de nuit, puis chaque piece.
function plancheFete(M) {
	const O = outils(M), W = 2200, K = 9.4, sol = 800;
	let c = '<h1>Fête hantée (Haunted Fair) · planche</h1>';
	let s = `<div style="position:absolute;left:0;top:${sol}px;width:100%;height:120px;background:#4a3a7a"></div>`;
	s += O.pose('fete/lune', 1500, 250, 20 * K);
	s += grandeRoue(O, 420, sol, K, 12) + O.pose('fete/chapiteau', 1090, sol + 6, 50 * K);
	s += guirlande(O, 1380, 2150, 420, K);
	s += O.pose('fete/prizebooth_devanture', 1560, sol + 10, 26 * K) + nomSur(O, 'fete/prizebooth_devanture', 1560, sol + 10, 26 * K, 'PRIZE BOOTH');
	s += O.pose('fete/stand_boites', 1780, sol + 30, 10 * K) + O.pose('fete/stand_canards', 1900, sol + 30, 10 * K) + O.pose('fete/stand_barbe', 2020, sol + 30, 10 * K);
	s += O.pose('fete/arbre_mort', 2120, sol + 50, 12 * K) + O.pose('fete/arbre_mort', 90, sol + 40, 13 * K);
	c += `<div class="zone" style="left:20px;top:60px;width:${W - 40}px;height:920px;background:#2a2152">${s}</div>`;
	c += O.et(20, 986, 'la fête assemblée, de nuit : roue (59 studs) posée sur l\'axe du support et tournée de 12°, huit nacelles droites, chapiteau (50 studs), guirlande répétée trois fois', W - 40);
	s = rangee(O, [['fete/roue', 520], ['fete/roue_support', 368], ['fete/nacelle', 150], ['fete/chapiteau', 620]], 60, 560);
	s += rangee(O, [['fete/stand_boites', 300], ['fete/stand_canards', 300], ['fete/stand_barbe', 300], ['fete/arbre_mort', 280], ['fete/lune', 300], ['fete/prizebooth_devanture', 430]], 40, 1040, 26);
	s += `<div style="position:absolute;left:60px;top:1110px;width:1500px;height:150px;background:#2a2152"></div>` + O.img('fete/guirlande', 60, 1120, 750, 143.5) + O.img('fete/guirlande', 810, 1120, 750, 143.5) + O.et(1570, 1160, 'guirlande, répétée deux fois', 300);
	c += `<div class="zone" style="left:20px;top:1020px;width:${W - 40}px;height:1290px;background:${PAPIER}">${s}</div>`;
	return page('planche_fete', ['fete'], W, 2330, c, O);
}

// Cette methode permet d'empiler des conteneurs teintes : rangs = [[teinte, ...], ...] du bas vers le haut, 20 x 8 studs chacun.
function conteneurs(O, x0, ySol, K, rangs) {
	let c = '';
	rangs.forEach((rang, j) => rang.forEach((teinte, i) => {
		if (teinte) c += O.paire('docks/conteneur', x0 + (i + 0.5) * 20 * K + (j % 2) * 3 * K, ySol - j * 8 * K, 20 * K, teinte);
	}));
	return c;
}

// Cette methode permet de monter la planche de la prehistoire : la colline assemblee, puis chaque piece.
function planchePrehistoire(M) {
	const O = outils(M), W = 2200, K = 9, sol = 760;
	let c = '<h1>Préhistoire (Dino Hill) · planche</h1>';
	let s = `<div style="position:absolute;left:0;top:${sol - 40}px;width:100%;height:240px;background:#9fd88a"></div>`;
	s += O.pose('prehistoire/volcan', 1080, sol - 10, 90 * K);
	s += O.pose('prehistoire/palmier', 330, sol + 10, 16 * K) + O.pose('prehistoire/palmier', 1700, sol + 20, 18 * K) + O.pose('prehistoire/fougere', 520, sol + 30, 14 * K);
	s += O.pose('prehistoire/squelette', 760, sol + 80, 40 * K);
	s += O.pose('prehistoire/fossilshop_devanture', 1930, sol + 60, 26 * K) + nomSur(O, 'prehistoire/fossilshop_devanture', 1930, sol + 60, 26 * K, 'FOSSIL SHOP');
	s += O.pose('prehistoire/rocher', 150, sol + 60, 14 * K) + O.pose('prehistoire/nid', 150, sol - 20, 11 * K) + O.pose('prehistoire/fougere', 1560, sol + 90, 12 * K) + O.pose('prehistoire/rocher', 1320, sol + 110, 8 * K);
	c += `<div class="zone" style="left:20px;top:60px;width:${W - 40}px;height:900px;background:#cfe6f5">${s}</div>`;
	c += O.et(20, 966, 'la colline assemblée : volcan (90 studs de large), squelette (40), palmiers, fougères, nid perché sur un rocher, Fossil Shop (texte écrit par le jeu)', W - 40);
	s = rangee(O, [['prehistoire/volcan', 640], ['prehistoire/squelette', 600], ['prehistoire/fossilshop_devanture', 440]], 80, 540);
	s += rangee(O, [['prehistoire/fougere', 330], ['prehistoire/palmier', 340], ['prehistoire/nid', 380], ['prehistoire/rocher', 340]], 120, 1040, 110);
	c += `<div class="zone" style="left:20px;top:1000px;width:${W - 40}px;height:1100px;background:${PAPIER}">${s}</div>`;
	return page('planche_prehistoire', ['prehistoire'], W, 2120, c, O);
}

// Cette methode permet de monter la planche des docks : le quai assemble, puis chaque piece.
function plancheDocks(M) {
	const O = outils(M), W = 2200, K = 8.4, sol = 720;
	let c = '<h1>Docks (The Docks) · planche</h1>';
	let s = `<div style="position:absolute;left:0;top:${sol}px;width:1500px;height:200px;background:#b9c0cc"></div><div style="position:absolute;left:1480px;top:${sol + 40}px;width:700px;height:160px;background:#3f8fd6"></div><div style="position:absolute;left:1480px;top:${sol}px;width:24px;height:200px;background:#8e97ad"></div>`;
	s += O.pose('docks/grue', 640, sol, 70 * K);
	s += conteneurs(O, 40, sol + 30, K, [['rouge', 'bleu'], ['jaune']]);
	s += conteneurs(O, 960, sol + 20, K, [['bleu', 'jaune', 'rouge'], ['rouge', 'bleu'], ['jaune']]);
	s += O.paire('docks/conteneur_bout', 1520 - 8 * K, sol + 70, 8 * K, 'vert');
	[0, 1, 2].forEach((i) => { s += O.img('docks/caisse', 440 + i * 5 * K, sol + 60 - 5 * K, 5 * K, 5 * K); });
	s += O.img('docks/caisse', 440 + 2.5 * K, sol + 60 - 10 * K, 5 * K, 5 * K);
	s += O.pose('docks/bateau', 1850, sol + 110, 44 * K) + O.pose('docks/bouee', 1560, sol + 150, 7 * K);
	[760, 880, 1380].forEach((x) => { s += O.pose('docks/bitte', x, sol + 120, 5 * K); });
	c += `<div class="zone" style="left:20px;top:60px;width:${W - 40}px;height:900px;background:#cfe6f5">${s}</div>`;
	c += O.et(20, 966, 'le quai assemblé : grue (70 studs), conteneurs empilés (une seule image, teintée), caisses, bittes, bateau et bouée sur l\'eau', W - 40);
	s = rangee(O, [['docks/grue', 560], ['docks/bateau', 620]], 60, 600, 80);
	s += O.pose('docks/conteneur_fixe', 1620, 230, 480) + O.pose('docks/conteneur_teinte', 1620, 440, 480) + O.paire('docks/conteneur', 1620, 650, 480, 'rouge') + O.et(1380, 656, 'conteneur : fixe, teinte, puis les deux empilées (rouge)', 480);
	s += O.paire('docks/conteneur_bout', 1990, 650, 200, 'bleu') + O.et(1890, 656, 'conteneur_bout', 200);
	s += rangee(O, [['docks/caisse', 300], ['docks/bouee', 260], ['docks/bitte', 320]], 200, 1060, 160);
	c += `<div class="zone" style="left:20px;top:1000px;width:${W - 40}px;height:1120px;background:${PAPIER}">${s}</div>`;
	return page('planche_docks', ['docks'], W, 2140, c, O);
}

// Cette methode permet de monter un lance-pierres : support, puis elastique etire de `tire` fois sa hauteur depuis les fourches.
function lancePierre(O, x, ySol, w, tire = 1) {
	const L = O.a('monde/lancepierre_support');
	if (!L) return '';
	const s = w / L.px[0], h = L.px[1] * s, yf = L.reperes.fourches[0][1] * s;
	return O.pose('monde/lancepierre_support', x, ySol, w) + O.img('monde/lancepierre_elastique', x - w / 2, ySol - h, w, h, { style: `transform:scaleY(${tire});transform-origin:50% ${yf}px` });
}

// Cette methode permet de monter la planche des objets : lance-pierres (au repos, tendu, avec son disque et son chiffre), chaussures.
function plancheObjets(M) {
	const O = outils(M), W = 2200;
	let c = '<h1>Lance-pierres, disques et chaussures · planche</h1>';
	let s = O.pose('monde/lancepierre_support', 200, 560, 330) + O.et(40, 566, 'lancepierre_support', 330);
	s += O.pose('monde/lancepierre_elastique', 560, 560, 330) + O.et(400, 566, 'lancepierre_elastique (même cadrage)', 330);
	s += lancePierre(O, 920, 560, 330) + O.et(760, 566, 'empilés, au repos', 330);
	s += lancePierre(O, 1280, 560, 330, 1.9) + O.et(1120, 566, 'élastique étiré seul (× 1,9 en hauteur depuis les fourches)', 330);
	// sur la place : un lance-pierres par zone haute, son disque et son chiffre
	[['violet', 5], ['vert', 8]].forEach(([teinte, n], i) => {
		const x = 1640 + i * 300;
		s += `<div style="position:absolute;left:${x - 100}px;top:470px;width:200px;height:200px;transform:scaleY(.38);transform-origin:50% 50%">` + O.img('monde/disque_fixe', 0, 0, 200, 200) + O.img('monde/disque_teinte', 0, 0, 200, 200, { teinte }) + `</div>`;
		s += lancePierre(O, x, 560, 210) + O.img(`porte/chiffre_${n}`, x + 70, 330, 75, 120, { teinte });
	});
	s += O.et(1500, 620, 'sur la place : un par zone haute, disque cerclé et chiffre à la couleur de la zone', 580);
	c += `<div class="zone" style="left:20px;top:60px;width:${W - 40}px;height:680px;background:#efe9da">${s}</div>`;
	s = `<div style="position:absolute;left:100px;top:330px;width:1300px;height:30px;background:#b8733a;box-shadow:inset 0 0 0 4px #17141f"></div>`;
	s += rangee(O, [['objets/baskets', 380], ['objets/patins', 380], ['objets/bottes_fusees', 380]], 130, 336, 60);
	['baskets', 'patins', 'bottes_fusees'].forEach((n, i) => { s += O.pose(`objets/${n}`, 1560 + i * 110, 200, 64) + O.pose(`objets/${n}`, 1560 + i * 110, 300, 64, { style: 'filter:brightness(0)' }); });
	s += O.et(1480, 310, 'à 64 px, puis en ombre : les trois doivent se distinguer', 400);
	c += `<div class="zone" style="left:20px;top:760px;width:${W - 40}px;height:420px;background:${PAPIER}">${s}</div>`;
	return page('planche_objets', ['objets', 'monde'], W, 1200, c, O);
}

// ---------------------------------------------------------------------------------------------------------------------------
// Vues d'ambiance (1600 x 900) : du recul, le repere geant, un premier plan, une couleur dominante. Tout y est a plat.
const VW = 1600, VH = 900;
const bande = (y, h, fond, extra = '') => `<div style="position:absolute;left:0;top:${y}px;width:100%;height:${h}px;background:${fond};${extra}"></div>`;
const loin = (c, opacite = 0.5) => `<div style="position:absolute;left:0;top:0;width:100%;height:100%;opacity:${opacite}">${c}</div>`;

// Cette methode permet de coucher une page de cahier au sol (un trapeze de papier ligne) avec quelques dessins a peindre dessus.
function pageAuSol(O, x, y, w, h, dessins = []) {
	let c = `<div style="position:absolute;left:${x}px;top:${y}px;width:${w}px;height:${h}px;clip-path:polygon(7% 0,93% 0,100% 100%,0 100%);background:#17141f"></div>` +
		`<div style="position:absolute;left:${x + 5}px;top:${y + 4}px;width:${w - 10}px;height:${h - 8}px;clip-path:polygon(7% 0,93% 0,100% 100%,0 100%);background:url(../png/page/carnet_fond_lignes.png);background-size:260px 90px"></div>`;
	for (const [cle, dx, dy, t] of dessins) c += O.img(cle, x + dx, y + dy, t, t * 0.5);
	return c;
}

// Cette methode permet d'afficher le nom de la zone et sa palette (ciel, sol, couleurs dominantes) dans un coin de la vue.
function cartouche(titre, couleurs) {
	return `<div style="position:absolute;left:18px;top:14px;padding:8px 12px;background:rgba(255,255,255,.88);border-radius:10px;box-shadow:0 0 0 2px #17141f;font-size:17px;font-weight:700">${titre}` +
		`<div style="display:flex;gap:6px;margin-top:6px">${couleurs.map(([nom, c]) => `<div style="font-size:11px;font-weight:400;text-align:center"><div style="width:58px;height:22px;background:${c};box-shadow:inset 0 0 0 1.5px #17141f"></div>${nom}<br>${c}</div>`).join('')}</div></div>`;
}

function vueDowntown(M) {
	const O = outils(M);
	let c = bande(0, 480, 'linear-gradient(#a9d8f5,#eaf6ff)');
	// au loin, les reperes des autres zones : on voit toujours la suite
	c += loin(O.pose('docks/grue', 150, 470, 250) + grandeRoue(O, 1300, 470, 3.6, 20) + O.pose('prehistoire/volcan', 1500, 478, 330), 0.42);
	c += bande(470, 430, '#f1e9d6');
	const murs = ['#ffc98f', '#a9d6ff', '#ffe68c', '#c4b2ff', '#ffb0ba', '#b8ecb0', '#ffd7a8'];
	const K2 = 5.2;
	[[330, ['rdc_c'], ['etage_d', 'etage_d'], 'toit_b'], [470, ['rdc_d'], ['etage_c', 'etage_d', 'etage_c', 'etage_d'], 'toit_a'], [640, ['rdc_b', 'rdc_d'], ['etage_b', 'etage_b', 'etage_b'], 'toit_b'],
		[850, ['rdc_a'], ['etage_a', 'etage_c'], 'toit_a'], [1010, ['rdc_c', 'rdc_d'], ['etage_d', 'etage_a', 'etage_d', 'etage_a'], 'toit_b'], [1230, ['rdc_d'], ['etage_b', 'etage_b'], 'toit_a']]
		.forEach(([x, rdc, et, toit], i) => { c += immeuble(O, x, 486, K2, murs[i % murs.length], rdc, et, toit); });
	// l'Art Shop a l'est de la place, le kiosque a l'ouest, et entre eux le rang des six ateliers, tourne vers le parc
	const K = 6.3;
	c += immeuble(O, 120, 540, K * 1.15, '#ff9aa8', ['', ''], ['etage_c'], null, { devanture: 'ville/artshop_devanture' });
	c += O.pose('ville/artshop_enseigne', 120, 540 - 19.4 * K * 1.15, 16 * K * 1.15) + nomSur(O, 'ville/artshop_enseigne', 120, 540 - 19.4 * K * 1.15, 16 * K * 1.15, 'ART SHOP');
	c += O.pose('ville/kiosque', 1500, 556, 13 * K * 1.15) + O.pose('ville/arbre', 1410, 548, 60) + O.pose('ville/arbre', 228, 552, 56);
	c += rang(O, 800 - 75 * K, 548, K);
	// la rue, son passage pieton, puis la grande page du parc au premier plan
	c += bande(618, 46, '#8f96a8', 'box-shadow:inset 0 3px 0 #17141f, inset 0 -3px 0 #17141f');
	for (let i = 0; i < 3; i++) c += `<div style="position:absolute;left:${716 + i * 56}px;top:621px;width:56px;height:40px;overflow:hidden">${O.img('ville/passage_pieton', 0, -4, 56, 48)}</div>`;
	c += pageAuSol(O, 150, 690, 1300, 230, [['page/skate_trait', 220, 26, 110], ['page/crane_rempli', 470, 60, 100], ['page/boombox_trait', 720, 20, 120], ['page/rat_rempli', 960, 70, 120], ['page/requin_trait', 330, 120, 130], ['page/truck_trait', 830, 130, 130]]);
	c += O.pose('ville/reverbere', 86, 880, 96) + O.pose('ville/banc', 250, 884, 150) + O.pose('ville/arret_bus', 1330, 760, 220) + O.pose('ville/panneau_rue', 1490, 884, 130) + nomSur(O, 'ville/panneau_rue', 1490, 884, 130, ['DOCKS', 'FAIR'], 'textes', '#fff');
	c += O.pose('ville/arbre', 1570, 700, 150);
	c += cartouche('Downtown · la petite ville, le rang des six ateliers', [['ciel', '#a9d8f5'], ['sol', '#f1e9d6'], ['rue', '#8f96a8'], ['murs', '#ffc98f'], ['murs', '#a9d6ff'], ['murs', '#ffe68c']]);
	return page('ambiance_downtown', ['ambiance', 'downtown', 'ville'], VW, VH, c, O);
}

function vueDocks(M) {
	const O = outils(M);
	let c = bande(0, 440, 'linear-gradient(#bcdff5,#eef7ff)');
	c += loin(O.pose('decor/vanne_rempli', 1330, 446, 300), 0.6);
	c += bande(430, 190, '#3f8fd6') + bande(470, 4, '#7ab8ec') + bande(530, 4, '#7ab8ec');
	c += O.pose('docks/bateau', 1370, 592, 330) + O.pose('docks/bouee', 1130, 606, 56);
	c += bande(600, 300, '#b9c0cc', 'box-shadow:inset 0 5px 0 #17141f') + bande(604, 14, '#8e97ad');
	const K = 6.6;
	c += conteneurs(O, 20, 640, K, [['rouge', 'bleu'], ['bleu']]);
	c += conteneurs(O, 700, 640, K, [['bleu', 'jaune', 'rouge'], ['jaune', 'bleu'], ['rouge']]);
	c += O.pose('docks/grue', 500, 646, 70 * 8.3);
	c += pageAuSol(O, 250, 700, 1250, 110, [['page/requin_trait', 180, 24, 110], ['page/oeil_trait', 520, 30, 80], ['page/requin_rempli', 800, 26, 110], ['page/banane_trait', 1040, 34, 80]]);
	c += porte(O, 132, 890, 11.4, 'bleu', 3);
	[430, 800, 1170].forEach((x) => { c += O.pose('docks/bitte', x, 884, 96); });
	[0, 1, 2].forEach((i) => { c += O.img('docks/caisse', 1330 + i * 84, 800, 84, 84); });
	c += O.img('docks/caisse', 1372, 716, 84, 84) + O.img('docks/caisse', 1456, 716, 84, 84);
	c += cartouche('The Docks · le port, la grue', [['ciel', '#bcdff5'], ['eau', '#3f8fd6'], ['quai', '#b9c0cc'], ['grue', '#ffd60a'], ['conteneur', '#ff3355'], ['conteneur', '#1f8fff']]);
	return page('ambiance_docks', ['ambiance', 'docks'], VW, VH, c, O);
}

function vueFete(M) {
	const O = outils(M);
	let c = bande(0, 660, 'linear-gradient(#17123a,#3a2a6a)');
	for (let i = 0; i < 46; i++) c += `<div style="position:absolute;left:${(i * 397) % 1600}px;top:${(i * 151) % 420 + 10}px;width:${3 + (i % 3)}px;height:${3 + (i % 3)}px;border-radius:50%;background:#fff3a3;opacity:${0.5 + (i % 4) * 0.12}"></div>`;
	c += O.pose('fete/lune', 1330, 250, 200);
	c += bande(640, 260, '#3d2f70', 'box-shadow:inset 0 5px 0 #17141f') + bande(700, 60, '#55448f');
	c += grandeRoue(O, 380, 650, 8.4, 14);
	c += O.pose('fete/chapiteau', 900, 672, 430);
	c += guirlande(O, 600, 1560, 330, 9.6);
	c += O.pose('fete/prizebooth_devanture', 1260, 676, 250) + nomSur(O, 'fete/prizebooth_devanture', 1260, 676, 250, 'PRIZE BOOTH');
	c += O.pose('fete/stand_canards', 1450, 690, 104) + O.pose('fete/stand_barbe', 1548, 700, 104) + O.pose('fete/stand_boites', 80, 690, 104);
	c += pageAuSol(O, 620, 700, 620, 120, [['page/crane_trait', 90, 20, 90], ['page/oeil_rempli', 260, 44, 80], ['page/bombe_trait', 420, 22, 90]]);
	c += porte(O, 180, 892, 12, 'violet', 5) + O.pose('fete/arbre_mort', 1480, 900, 250) + O.pose('fete/arbre_mort', 420, 880, 110);
	c += cartouche('Haunted Fair · la fête hantée, de nuit, la grande roue', [['ciel', '#17123a'], ['sol', '#3d2f70'], ['allée', '#55448f'], ['violet', '#8f5bff'], ['orange', '#ff8a1f'], ['ampoules', '#ffd60a']]);
	return page('ambiance_fete', ['ambiance', 'fete'], VW, VH, c, O);
}

function vuePrehistoire(M) {
	const O = outils(M);
	let c = bande(0, 600, 'linear-gradient(#bfe6fb,#fff1c4)');
	c += `<div style="position:absolute;left:-200px;top:470px;width:900px;height:300px;border-radius:50%;background:#7cc06a"></div><div style="position:absolute;left:900px;top:490px;width:1000px;height:300px;border-radius:50%;background:#7cc06a"></div>`;
	c += O.pose('prehistoire/volcan', 820, 606, 740);
	c += bande(596, 304, '#93d67c', 'box-shadow:inset 0 5px 0 #17141f');
	c += O.pose('prehistoire/palmier', 150, 640, 170) + O.pose('prehistoire/palmier', 1230, 626, 150) + O.pose('prehistoire/palmier', 1560, 660, 190) + O.pose('prehistoire/fougere', 300, 650, 110) + O.pose('prehistoire/fougere', 1120, 640, 90);
	c += O.pose('prehistoire/squelette', 470, 668, 350);
	c += O.pose('prehistoire/fossilshop_devanture', 1400, 662, 240) + nomSur(O, 'prehistoire/fossilshop_devanture', 1400, 662, 240, 'FOSSIL SHOP');
	c += pageAuSol(O, 330, 700, 1000, 130, [['page/rat_trait', 150, 26, 110], ['page/chat_rempli', 400, 40, 110], ['page/banane_trait', 640, 26, 90], ['page/truck_trait', 800, 50, 110]]);
	c += porte(O, 170, 892, 12, 'vert', 8);
	c += O.pose('prehistoire/rocher', 1440, 896, 230) + O.pose('prehistoire/nid', 1440, 760, 170) + O.pose('prehistoire/fougere', 1250, 900, 190) + O.pose('prehistoire/fougere', 420, 900, 150) + O.pose('prehistoire/rocher', 640, 892, 110);
	c += cartouche('Dino Hill · la préhistoire, le volcan', [['ciel', '#bfe6fb'], ['horizon', '#fff1c4'], ['sol', '#93d67c'], ['collines', '#7cc06a'], ['terre', '#b8733a'], ['lave', '#ff8a1f']]);
	return page('ambiance_prehistoire', ['ambiance', 'prehistoire'], VW, VH, c, O);
}

// Cette methode permet de lister les pages a rendre : planches par famille, puis vues d'ambiance par zone.
export function vues(manifeste) {
	return [plancheAtelier, planchePorte, plancheVille, plancheFete, planchePrehistoire, plancheDocks, plancheObjets, vueDowntown, vueDocks, vueFete, vuePrehistoire].map((p) => p(manifeste));
}
