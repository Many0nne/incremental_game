// Planche contact du monde ouvert, cote vivants : monstres, personnages des zones, dessins a peindre des nouvelles pages, grand
// dessin de la Grande Prairie et butin. Chaque famille a taille reelle, puis en petit, puis a cote de l'existant.
// Montee depuis les PNG livres, comme planche.mjs. « reperes » donne la place de chaque famille, pour la decouper.

const PAPIER = '#fff6dc', BLEUTE = '#dfe9f5', NUIT = '#2d2740';
export const ESPECES = ['gomme', 'crabe', 'clown', 'crayosaure'];
export const LIEUX = [
	['docks', 'The Docks', ['ancre', 'bouteille', 'mouette', 'poulpe']],
	['fete', 'Haunted Fair', ['fantome', 'popcorn', 'ticket', 'train']],
	['colline', 'Dino Hill', ['oeuf', 'os', 'silex', 'ptero', 'mammouth']],
];
const ANCIENS = ['crane', 'bombe', 'oeil', 'banane', 'skate', 'boombox', 'rat', 'requin', 'truck', 'chat'];

// Cette methode permet de composer la page HTML de cette planche a partir du manifeste, et d'en donner la taille exacte.
export function planche(manifeste) {
	const W = 2200;
	const a = (cle) => manifeste.images[cle];
	const img = (cle, style) => (a(cle) ? `<img src="png/${cle}.png" style="${style}">` : `<div style="${style};outline:2px dashed #e23a63;color:#e23a63;font-size:14px">${cle} ?</div>`);
	const sections = [];
	const section = (cle, titre, h, corps, fond) => sections.push({ cle, h: h + 62, html: `<section style="height:${h + 62}px"><h2>${titre}</h2><div class="zone" style="height:${h}px;background:${fond || BLEUTE}">${corps}</div></section>` });
	const etiquette = (x, y, t, w, petit) => `<div class="et${petit ? ' petit' : ''}" style="left:${x}px;top:${y}px;width:${w || 260}px">${t}</div>`;
	const sol = (x, y, w) => `<div style="position:absolute;left:${x}px;top:${y}px;width:${w}px;border-top:3px solid #e23a63"></div>`;
	const court = (cle) => cle.replace(/^.*\//, '');
	// une rangee d'images reduites a « t » px, puis leurs ombres : ce que le joueur voit de loin
	const petits = (cles, y, t, largeur = 2130) => {
		const pas = Math.min(Math.floor(largeur / cles.length), t + 60);
		let s = '';
		cles.forEach((cle, i) => {
			const x0 = 30 + i * pas;
			for (const [dy, filtre] of [[0, ''], [t + 24, ';filter:brightness(0)']]) s += img(cle, `position:absolute;left:${x0 + (pas - t) / 2}px;top:${y + dy}px;width:${t}px;height:${t}px;object-fit:contain${filtre}`);
			s += etiquette(x0, y + 2 * t + 30, court(cle).replace(/_/g, ' '), pas, true);
		});
		return s;
	};

	// 1. monstres : trois poses par espece, a l'echelle du jeu a cote des gribouillis, puis a 60 px
	if (a('monstres/crabe_repos')) {
		let s = '';
		ESPECES.forEach((e, i) => ['repos', 'attaque', 'touche'].forEach((p, j) => {
			const n = i * 3 + j, x = 30 + (n % 6) * 356, y = 14 + Math.floor(n / 6) * 400;
			s += img(`monstres/${e}_${p}`, `position:absolute;left:${x}px;top:${y}px;width:340px;height:340px`) + etiquette(x, y + 348, `${e}_${p}`, 340);
		}));
		s += sol(30, 354, 2130) + sol(30, 754, 2130);
		// a l'echelle du jeu, 40 px par stud : monstre 8 studs, gribouillis 3,4, Sket 5,6 x 7
		const K = 40, base = 1160;
		let x = 40;
		const pose = (cle, studsL, studsH) => { const l = studsL * K, h = studsH * K; const r = img(cle, `position:absolute;left:${x}px;top:${base - h}px;width:${l}px;height:${h}px`); x += l + 14; return r; };
		for (const [e, voisin] of [['gomme', 'gribouillis/blot_repos'], ['crabe', 'gribouillis/krok_repos'], ['clown', 'gribouillis/buvard_repos'], ['crayosaure', 'gribouillis/megalo_repos']]) s += pose(`monstres/${e}_repos`, 8, 8) + pose(voisin, 3.4, 3.4);
		s += pose('personnages/sket_debout', 5.6, 7);
		s += sol(30, base, 2130) + etiquette(30, base + 8, 'à l\'échelle du jeu (40 px par stud) : un monstre de 8 studs à côté d\'un gribouillis de 3,4 studs, et Sket', 2130);
		s += petits([...ESPECES.flatMap((e) => ['repos', 'attaque', 'touche'].map((p) => `monstres/${e}_${p}`)), ...['blot', 'krok', 'buvard', 'megalo', 'grumpf', 'zippy'].map((p) => `gribouillis/${p}_repos`)], 1220, 60);
		s += etiquette(30, 1410, 'chaque image réduite à 60 px, puis en ombre noire : les quatre silhouettes se distinguent, et les trois poses d\'un même monstre aussi', 2130);
		section('monstres', 'Monstres · la Gomme (ville), le Crabe agrafeuse (docks), le Ballon clown (fête), le Taille-crayosaure (colline) · repos, attaque, touché', 1444, s);
	}

	// 2. personnages des zones : Zaza et Rocky, a cote de Sket, Pigeon et Mamie, puis le cadre de leur tete pour le dialogue
	if (a('personnages/zaza')) {
		let s = '';
		const rang = ['personnages/sket_debout', 'personnages/zaza', 'personnages/rocky', 'personnages/mamie_deux_bras', 'personnages/pigeon_tete'].filter(a);
		rang.forEach((cle, i) => {
			const grand = !cle.includes('sket') && !cle.includes('mamie') && !cle.includes('pigeon'), l = grand ? 512 : 256, h = grand ? 640 : 320;
			const x = [30, 300, 830, 1360, 1630][i];
			s += img(cle, `position:absolute;left:${x}px;top:${654 - h}px;width:${l}px;height:${h}px`) + etiquette(x, 662, `${court(cle)}${a(cle).quand ? `<br><span style="font-weight:400">${a(cle).quand}</span>` : ''}`, l);
		});
		s += sol(30, 654, 1870);
		// le portrait du dialogue : la tete seule, decoupee dans l'image par « tete » (manifeste)
		['personnages/zaza', 'personnages/rocky'].filter(a).forEach((cle, i) => {
			const [x0, y0, l, h] = a(cle).tete, k = 200 / l, x = 1930, y = 40 + i * 330;
			s += `<div style="position:absolute;left:${x}px;top:${y}px;width:200px;height:${Math.round(h * k)}px;overflow:hidden;border-radius:16px;background:#fff;box-shadow:0 0 0 4px #17141f">` +
				`<img src="png/${cle}.png" style="position:absolute;left:${-x0 * k}px;top:${-y0 * k}px;width:${512 * k}px"></div>` + etiquette(x - 20, y + Math.round(h * k) + 10, `portrait de ${court(cle)}<br><span style="font-weight:400">tete : [${a(cle).tete.join(', ')}]</span>`, 240);
		});
		s += petits([...rang, 'personnages/sket_assis', 'personnages/mamie_un_bras', 'personnages/pigeon_sans_tete'].filter(a), 740, 64, 1400);
		section('personnages', 'Personnages des zones · Zaza, voyante fantôme (Haunted Fair) et Rocky, tout petit dinosaure très vieux (Dino Hill) · à taille réelle, à côté de Sket, Mamie et Pigeon à moitié taille', 930, s);
	}

	// 3. dessins a peindre des nouvelles pages : rempli a 90 % de sa taille, puis trait et superposition, une zone par rangee
	if (a('page/ancre_trait')) {
		let s = '', y = 16;
		for (const [, titre, noms] of LIEUX) {
			let x = 40;
			s += etiquette(30, y, titre, 200).replace('text-align:center', 'text-align:left');
			for (const n of noms) {
				const px = a(`page/${n}_trait`)?.px[0] || 512, t = Math.round(px * 0.9), m = Math.round(t / 2);
				s += img(`page/${n}_rempli`, `position:absolute;left:${x}px;top:${y + 30 + (461 - t)}px;width:${t}px`);
				s += img(`page/${n}_trait`, `position:absolute;left:${x}px;top:${y + 500}px;width:${m}px`);
				s += img(`page/${n}_trait`, `position:absolute;left:${x + m}px;top:${y + 500}px;width:${m}px`) + img(`page/${n}_rempli`, `position:absolute;left:${x + m}px;top:${y + 500}px;width:${m}px;clip-path:inset(45% 0 0 0)`);
				s += etiquette(x, y + 500 + m + 4, `${n} · ${a(`page/${n}_trait`)?.couleur || '?'} · ${a(`page/${n}_trait`)?.taille || '?'}`, t);
				x += t + 16;
			}
			y += 780;
		}
		const tous = LIEUX.flatMap(([, , noms]) => noms);
		s += petits([...tous, ...ANCIENS].map((n) => `page/${n}_rempli`).filter(a), y, 60);
		s += etiquette(30, y + 190, 'réduits à 60 px, puis en ombre : les 13 nouveaux, puis les 10 de la ville', 2130);
		y += 230;
		// meles aux anciens a la meme echelle (32 px par stud), au trait puis en couleur
		const mele = ['crane', 'ancre', 'requin', 'poulpe', 'fantome', 'rat', 'train', 'oeuf', 'chat', 'mammouth', 'banane', 'ptero'];
		let x = 30;
		for (const n of mele) {
			const t = (a(`page/${n}_trait`)?.px[0] || 512) / 2;
			s += img(`page/${n}_trait`, `position:absolute;left:${x}px;top:${y + (256 - t) / 2}px;width:${t}px`) + img(`page/${n}_rempli`, `position:absolute;left:${x}px;top:${y + 262 + (256 - t) / 2}px;width:${t}px`);
			x += t - 26;
		}
		s += etiquette(30, y + 524, 'même main ? anciens et nouveaux mêlés à la même échelle : au trait, puis en couleur', 2130);
		section('dessins', 'Dessins à peindre des nouvelles pages · en couleur, puis au trait et superposés (rempli dévoilé à 55 %)', y + 560, s, PAPIER);
	}

	// 4. le grand dessin de la Grande Prairie, en 10 zones
	if (a('tyranno/tyranno_trait')) {
		const g = 'tyranno', zones = Object.keys(manifeste.images).filter((k) => k.startsWith(`${g}/`) && /zone_\d+/.test(k)).sort();
		const L = 1040, H = 520;
		let s = img(`${g}/${g}_trait`, `position:absolute;left:30px;top:10px;width:${L}px`) + etiquette(30, H + 12, `${g}_trait (1024 × 512)`, 400);
		s += img(`${g}/${g}_rempli`, `position:absolute;left:${60 + L}px;top:10px;width:${L}px`) + etiquette(60 + L, H + 12, `${g}_rempli (référence, tout peint)`, 400);
		s += img(`${g}/${g}_trait`, `position:absolute;left:30px;top:${H + 50}px;width:${L}px`);
		zones.forEach((z, i) => { if (i % 2 === 0) s += img(z, `position:absolute;left:30px;top:${H + 50}px;width:${L}px`); });
		s += etiquette(30, 2 * H + 52, 'trait + zones impaires empilées telles quelles (1, 3, 5, 7, 9)', 700);
		zones.forEach((z) => { s += img(z, `position:absolute;left:${60 + L}px;top:${H + 50}px;width:${L}px`); });
		s += etiquette(60 + L, 2 * H + 52, 'les 10 zones empilées sans le trait : doit égaler le rempli', 700);
		// a cote des trois autres, en petit
		['dragon', 'roirat', 'gorille', 'tyranno'].forEach((n, i) => { s += img(`${n}/${n}_rempli`, `position:absolute;left:${30 + i * 536}px;top:${2 * H + 100}px;width:520px`) + etiquette(30 + i * 536, 2 * H + 366, n, 520); });
		section('tyranno', 'Grand dessin de la Grande Prairie : le tyrannosaure en skate, en 10 zones superposables · puis à côté des trois autres', 2 * H + 400, s, PAPIER);
	}

	// 5. butin : a 128 px, puis a 48 et 24 px sur fond clair et sur fond sombre
	if (a('butin/jeton_piece')) {
		const noms = ['jeton_piece', 'goutte_encre', 'mini_boulette'].map((n) => `butin/${n}`);
		const voisins = ['interface/signe_bleu', 'interface/etoile', 'interface/carnet'];
		let s = '';
		noms.forEach((cle, i) => { s += img(cle, `position:absolute;left:${40 + i * 160}px;top:20px;width:128px`) + etiquette(20 + i * 160, 154, court(cle), 168); });
		[[BLEUTE, 560], [PAPIER, 1080], [NUIT, 1600]].forEach(([fond, x0]) => {
			s += `<div style="position:absolute;left:${x0}px;top:10px;width:500px;height:190px;background:${fond};border-radius:10px"></div>`;
			[...noms, ...voisins].forEach((cle, i) => {
				s += img(cle, `position:absolute;left:${x0 + 20 + i * 78}px;top:30px;width:48px`) + img(cle, `position:absolute;left:${x0 + 32 + i * 78}px;top:110px;width:24px`);
			});
		});
		s += etiquette(560, 206, 'à 48 px puis à 24 px, sur trois fonds, à côté de trois signes déjà en jeu (goutte bleue, étoile, carnet)', 1540);
		section('butin', 'Butin · jeton pièce, goutte d\'encre, mini-boulette', 240, s);
	}

	const H = sections.reduce((t, s) => t + s.h, 0) + 70;
	const reperes = {};
	let y = 56;
	for (const s of sections) { reperes[s.cle] = [y, s.h]; y += s.h; }
	const html = `<!doctype html><html lang="fr"><head><meta charset="utf-8"><title>Planche contact · monde ouvert</title><style>
html,body{margin:0;background:#f3f6fb;font-family:'Segoe UI',Arial,sans-serif;color:#17141f}
body{width:${W}px;height:${H}px;overflow:hidden}
h1{margin:0;padding:14px 20px 0;font-size:30px;height:56px;box-sizing:border-box}
h2{margin:0;padding:18px 20px 6px;font-size:21px;height:62px;box-sizing:border-box;white-space:nowrap;overflow:hidden}
.zone{position:relative;margin:0 20px;overflow:hidden;border-radius:10px;box-shadow:0 0 0 2px #c9cfdd}
.et{position:absolute;font-size:16px;font-weight:600;text-align:center;line-height:1.15}
.petit{font-size:12px;font-weight:400}
img{display:block}
</style></head><body><h1>Gribouillis · le monde ouvert · monstres, personnages, dessins des pages</h1>${sections.map((s) => s.html).join('')}</body></html>`;
	return { html, W, H, reperes };
}
