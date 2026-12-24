// Planche contact : toutes les images livrees, montees depuis les PNG, avec les superpositions verifiables a l'oeil.

const PAPIER = '#fff6dc';
const PERSOS = ['blot', 'zippy', 'grumpf', 'plume', 'mine', 'krok', 'skwiz', 'radin', 'boucan', 'tako', 'buvard', 'piko', 'volt', 'megalo'];
const GRANDS = [['dragon', 'le dragon endormi'], ['roirat', 'le Roi Rat sur son trône de pneus'], ['gorille', 'le Gorille DJ derrière ses platines']];

// Cette methode permet de composer la page HTML de la planche a partir du manifeste, et d'en donner la taille exacte.
export function planche(manifeste) {
	const W = 2200;
	const a = (cle) => manifeste.images[cle];
	const img = (cle, style) => (a(cle) ? `<img src="png/${cle}.png" style="${style}">` : `<div style="${style};outline:2px dashed #e23a63;color:#e23a63;font-size:14px">${cle} ?</div>`);
	const noms = (g) => Object.keys(manifeste.images).filter((k) => k.startsWith(g + '/'));
	const sections = [];
	const section = (titre, h, corps, fond) => sections.push({ h: h + 62, html: `<section style="height:${h + 62}px"><h2>${titre}</h2><div class="zone" style="height:${h}px;background:${fond || PAPIER}">${corps}</div></section>` });
	const etiquette = (x, y, t, w) => `<div class="et" style="left:${x}px;top:${y}px;width:${w || 260}px">${t}</div>`;
	const persos = PERSOS.filter((p) => a(`gribouillis/${p}_repos`));
	const sket = ['assis', 'debout', 'skate'].map((e) => `personnages/sket_${e}`).filter(a);

	// 1. gribouillis : huit par rangee, les deux poses cote a cote
	{
		let s = '';
		const rangees = Math.ceil((persos.length * 2) / 8);
		persos.forEach((p, i) => ['repos', 'peinture'].forEach((pose, j) => {
			const n = i * 2 + j, x = 30 + (n % 8) * 268, y = 14 + Math.floor(n / 8) * 306;
			s += img(`gribouillis/${p}_${pose}`, `position:absolute;left:${x}px;top:${y}px;width:256px;height:256px`);
			s += etiquette(x, y + 262, `${p}_${pose}`, 256);
		}));
		for (let r = 0; r < rangees; r++) s += `<div style="position:absolute;left:30px;top:${270 + r * 306}px;width:2130px;border-top:3px solid #e23a63"></div>`;
		section('Gribouillis (autocollants, 512 px) · le trait rouge = bas de l\'image, où posent les pieds', rangees * 306 + 4, s, '#dfe9f5');
	}
	// 2. anciens et nouveaux meles (ranges par couleur, pour voir ceux qui pourraient se confondre), puis a 64 px, puis en ombres
	if (persos.length > 4) {
		let s = '';
		const rangs = [['blot', 'skwiz', 'tako', 'boucan', 'zippy', 'mine', 'radin', 'volt'], ['grumpf', 'krok', 'megalo', 'piko', 'plume', 'buvard']].map((r) => r.filter((p) => persos.includes(p)));
		rangs.forEach((rang, j) => {
			rang.forEach((p, i) => { s += img(`gribouillis/${p}_repos`, `position:absolute;left:${24 + i * 262}px;top:${78 + j * 340}px;width:256px;height:256px`); });
			s += `<div style="position:absolute;left:24px;top:${334 + j * 340}px;width:2130px;border-top:3px solid #e23a63"></div>`;
		});
		if (sket[1]) s += img(sket[1], `position:absolute;left:${24 + rangs[1].length * 262}px;top:${14 + 340}px;width:256px;height:320px`);
		if (a('boulettes/boulette_froissee')) s += img('boulettes/boulette_froissee', `position:absolute;left:${24 + (rangs[1].length + 1) * 262}px;top:${78 + 340}px;width:256px;height:256px`);
		s += etiquette(24, 342, 'les bleus (Blot, Skwiz, Tako, Boucan) puis les jaunes (Zippy, Mine, Radin, Volt), à la même échelle', 2130);
		s += etiquette(24, 682, 'les rouges (Grumpf, Krok, Mégalo, Piko), les violets (Plume, Buvard), Sket et une boulette', 2130);
		const tous = [...persos.flatMap((p) => [`gribouillis/${p}_repos`, `gribouillis/${p}_peinture`]), ...sket];
		const parLigne = Math.ceil(tous.length / 2), pas = Math.floor(2130 / parLigne);
		tous.forEach((cle, i) => {
			const x = 30 + (i % parLigne) * pas + (pas - 64) / 2, y0 = 730 + Math.floor(i / parLigne) * 200;
			for (const [y, filtre] of [[y0, ''], [y0 + 100, ';filter:brightness(0)']]) s += img(cle, `position:absolute;left:${x}px;top:${y}px;width:64px;height:64px;object-fit:contain${filtre}`);
			s += etiquette(30 + (i % parLigne) * pas, y0 + 68, cle.replace(/^.*\//, ''), pas).replace('class="et"', 'class="et petit"');
		});
		s += etiquette(24, 1136, 'chaque image réduite à 64 px, puis en ombre noire (un gribouillis inconnu s\'affiche ainsi) : les deux poses doivent se distinguer, et aucune ombre se confondre avec une autre', 2130);
		section('Même main ? · anciens et nouveaux mêlés, puis à 64 px, puis en ombres', 1170, s, '#dfe9f5');
	}
	// 3. Sket et la bulle de quete
	if (sket.length) {
		let s = '';
		sket.forEach((cle, i) => {
			s += img(cle, `position:absolute;left:${30 + i * 280}px;top:10px;width:256px;height:320px`);
			s += etiquette(30 + i * 280, 336, `${cle.replace(/^.*\//, '')}<br><span style="font-weight:400">${a(cle).quand || ''}</span>`, 256);
		});
		s += `<div style="position:absolute;left:30px;top:330px;width:820px;border-top:3px solid #e23a63"></div>`;
		// la bulle etiree a deux tailles (9 tranches, a mi-echelle), avec un dessin et ses cases, comme le jeu la remplira
		const bulle = (x, y, w, h, dessin, cases, coches) => {
			let b = `<div style="position:absolute;left:${x}px;top:${y}px;width:${w}px;height:${h}px;box-sizing:border-box;border:32px solid transparent;border-image:url(png/interface/bulle_fond.png) 64 fill / 32px stretch"></div>`;
			b += img('interface/bulle_queue', `position:absolute;left:${x + 40}px;top:${y + h - 11}px;width:56px`);
			b += img(dessin, `position:absolute;left:${x + 22}px;top:${y + (h - 6) / 2 - 48}px;width:96px`);
			for (let i = 0; i < cases; i++) b += img(i < coches ? 'interface/case_cochee' : 'interface/case_vide', `position:absolute;left:${x + 128 + i * 62}px;top:${y + (h - 6) / 2 - 30}px;width:60px`);
			return b;
		};
		s += bulle(900, 30, 330, 124, 'page/skate_trait', 3, 1) + etiquette(900, 196, 'quête 2 : 3 skates, 1 fait', 330);
		s += bulle(1260, 30, 460, 124, 'page/boombox_trait', 5, 5) + etiquette(1260, 196, 'la même bulle, étirée pour 5 cases, toutes cochées', 460);
		s += bulle(1750, 30, 210, 210, 'page/crane_trait', 1, 0) + etiquette(1750, 282, 'étirée en hauteur', 210);
		let x = 900;
		for (const n of ['bulle_fond', 'bulle_queue', 'case_vide', 'case_cochee']) {
			const px = a(`interface/${n}`)?.px || [128, 128];
			s += img(`interface/${n}`, `position:absolute;left:${x}px;top:${240 + (128 - px[1] / 2) / 2}px;width:${px[0] / 2}px`) + etiquette(x - 30, 372, `${n}<br>${px[0]} × ${px[1]}`, px[0] / 2 + 60).replace('class="et"', 'class="et petit"');
			x += px[0] / 2 + 80;
		}
		section('Sket, personnage de quête (512 × 640, mêmes tête et taille sur les trois ; ce qui manque est en pointillés) · bulle de quête étirable et cases à cocher', 420, s, '#dfe9f5');
	}
	// 3 bis. boulettes, bords de rarete et distributeur
	if (a('boulettes/boulette_froissee')) {
		let s = '';
		// une image posee sur son bord : le bord (640 px) derriere, meme centre, 1,25 fois plus grand
		const avecBord = (bord, cle, x, y, t) => img(bord, `position:absolute;left:${x - t * 0.125}px;top:${y - t * 0.125}px;width:${t * 1.25}px;height:${t * 1.25}px`) + img(cle, `position:absolute;left:${x}px;top:${y}px;width:${t}px;height:${t}px`);
		['froissee', 'ouverte', 'scotchee'].forEach((e, i) => {
			s += img(`boulettes/boulette_${e}`, `position:absolute;left:${30 + i * 250}px;top:20px;width:240px;height:240px`) + etiquette(30 + i * 250, 262, `boulette_${e}`, 240);
		});
		['crayon', 'feutre', 'aquarelle', 'neon'].forEach((r, i) => {
			s += avecBord(`bords/boulette_ouverte_bord_${r}`, 'boulettes/boulette_ouverte', 820 + i * 262, 20, 240) + etiquette(820 + i * 262, 262, `bord ${r}`, 240);
		});
		s += `<div style="position:absolute;left:30px;top:258px;width:1830px;border-top:3px solid #e23a63"></div>`;
		s += etiquette(30, 286, 'les trois états', 730) + etiquette(820, 286, 'la même boulette sous les quatre bords : gris crayonné, trait épais, halo délavé, tube lumineux', 1040);
		// chaque gribouillis sous le bord de sa rarete : le bord suit la silhouette, il n'est pas dessine
		const pas = Math.floor(1830 / Math.max(persos.length / 2, 1));
		persos.forEach((p, i) => {
			const x = 40 + (i % 7) * pas, y = 350 + Math.floor(i / 7) * 290;
			s += avecBord(`bords/${p}_repos_bord`, `gribouillis/${p}_repos`, x, y, 220) + etiquette(x - 10, y + 240, `${p} · ${a(`bords/${p}_repos_bord`)?.rarete || '?'}`, 240);
		});
		if (a('decor/distributeur_trait')) {
			s += img('decor/distributeur_trait', 'position:absolute;left:1890px;top:30px;width:280px') + img('decor/distributeur_rempli', 'position:absolute;left:1890px;top:420px;width:280px');
			s += etiquette(1880, 384, 'distributeur_trait', 300) + etiquette(1880, 774, 'distributeur_rempli (640 × 800)<br><span style="font-weight:400">panneau vierge pour les chances, 12 pastilles</span>', 300);
		}
		section('Boulettes (512 px), bords de rareté (640 px, calculés sur la silhouette, à poser derrière l\'image) et distributeur', 940, s, '#dfe9f5');
	}
// 3 ter. personnages des lots 4 et 5 (Pigeon, Mamie Bombe, la gomme) : meles aux anciens, puis a 64 px, puis en ombres
	if (a('personnages/pigeon_tete')) {
		let s = '';
		const court = (cle) => cle.replace(/^.*\//, '');
		const rang1 = [['personnages/sket_debout', 320], ['personnages/pigeon_sans_tete', 320], ['personnages/pigeon_tete', 320], ['gribouillis/blot_repos', 256], ['personnages/mamie_un_bras', 320], ['personnages/mamie_deux_bras', 320], ['gribouillis/grumpf_repos', 256], ['boulettes/boulette_froissee', 256]].filter(([cle]) => a(cle));
		rang1.forEach(([cle, h], i) => {
			s += img(cle, `position:absolute;left:${24 + i * 268}px;top:${334 - h}px;width:256px;height:${h}px`) + etiquette(24 + i * 268, 342, `${court(cle)}${a(cle).quand ? `<br><span style="font-weight:400">${a(cle).quand}</span>` : ''}`, 256);
		});
		s += `<div style="position:absolute;left:24px;top:334px;width:2130px;border-top:3px solid #e23a63"></div>`;
		// la gomme : trait, rempli, puis les deux empiles (rempli devoile de bas en haut, comme le jeu la coloriera)
		let x = 24;
		const pose = (cle, extra = '') => img(cle, `position:absolute;left:${x}px;top:420px;width:256px;height:256px${extra}`);
		for (const corps of ['maigre', 'gonflee']) {
			for (const v of ['trait', 'rempli']) { s += pose(`gommes/gomme_${corps}_${v}`) + etiquette(x, 684, `gomme_${corps}_${v}`, 256); x += 268; }
			s += pose(`gommes/gomme_${corps}_trait`) + pose(`gommes/gomme_${corps}_rempli`, ';clip-path:inset(45% 0 0 0)') + etiquette(x, 684, 'empilées, rempli dévoilé à 55 %', 256);
			x += 268;
		}
		for (const cle of ['gribouillis/krok_repos', 'gribouillis/buvard_repos']) { s += pose(cle) + etiquette(x, 684, court(cle), 256); x += 268; }
		s += `<div style="position:absolute;left:24px;top:676px;width:2130px;border-top:3px solid #e23a63"></div>`;
		const nouveaux = [...noms('personnages').filter((k) => !k.includes('sket_')), ...noms('gommes')];
		const tous = [...nouveaux, ...sket, 'boulettes/boulette_froissee', ...persos.map((p) => `gribouillis/${p}_repos`)].filter(a);
		const pas = Math.floor(2130 / tous.length);
		tous.forEach((cle, i) => {
			const x0 = 30 + i * pas;
			for (const [y, filtre] of [[750, ''], [836, ';filter:brightness(0)']]) s += img(cle, `position:absolute;left:${x0 + (pas - 64) / 2}px;top:${y}px;width:64px;height:64px;object-fit:contain${filtre}`);
			s += etiquette(x0, 906, court(cle).replace(/_/g, ' '), pas).replace('class="et"', 'class="et petit"');
		});
		s += etiquette(24, 952, 'chaque image réduite à 64 px, puis en ombre noire : les ' + nouveaux.length + ' nouvelles d\'abord, puis Sket, une boulette et les 14 gribouillis', 2130);
		section('Lots 4 et 5 · Pigeon le videur, Mamie Bombe, la gomme (trait et rempli empilables) · mêlés aux anciens, puis à 64 px, puis en ombres', 986, s, '#dfe9f5');
	}
// 3 quater. lieux des lots 4 et 5 : vanne, silo et fresque, quatre grands decors, huit petits ; puis tout a 128 px
	if (a('decor/vanne_trait')) {
		let s = '';
		const pose = (cle, x, y, w, extra = '') => img(cle, `position:absolute;left:${x}px;top:${y}px;width:${w}px${extra}`);
		// rangee 1 : la vanne, le silo, le silo avec la fresque posee dessus (trait puis rempli), la fresque seule
		s += pose('decor/vanne_trait', 20, 60, 440) + pose('decor/vanne_rempli', 470, 60, 440);
		s += etiquette(20, 380, 'vanne_trait et vanne_rempli (1024 × 720) · 14 cases vides et le volant dans « reperes »', 890);
		[['decor/silo_trait'], ['decor/silo_rempli'], ['decor/silo_rempli', 'decor/fresque_trait'], ['decor/silo_rempli', 'decor/fresque_rempli']].forEach((pile, i) => {
			pile.forEach((cle) => { s += pose(cle, 930 + i * 306, 14, 300); });
		});
		s += etiquette(930, 320, 'silo_trait', 300) + etiquette(1236, 320, 'silo_rempli', 300) + etiquette(1542, 320, 'silo_rempli + fresque_trait', 300) + etiquette(1848, 320, 'silo_rempli + fresque_rempli<br><span style="font-weight:400">même cadrage : on les empile telles quelles</span>', 300);
		// rangee 2 : les quatre grands decors, trait et rempli, et les trois anciens pour comparer
		let x = 20;
		for (const n of ['panier', 'camion', 'enceintes']) {
			const px = a(`decor/${n}_rempli`).px, w = Math.round((250 * px[0]) / 1024);
			s += pose(`decor/${n}_trait`, x + 250 - w, 440, w) + pose(`decor/${n}_rempli`, x + 256, 440, w) + etiquette(x, 604, `${n} · trait et rempli · ${px[0]} × ${px[1]}<br><span style="font-weight:400">${a(`decor/${n}_rempli`).idee || ''}</span>`, 506);
			x += 524;
		}
		s += pose('decor/chateau_trait', x, 420, 150) + pose('decor/chateau_rempli', x + 156, 420, 150) + etiquette(x - 6, 654, `chateau · 672 × 1024<br><span style="font-weight:400">${a('decor/chateau_rempli').idee || ''}</span>`, 318);
		x += 330;
		['rampe', 'bus', 'pont'].forEach((n, i) => { s += pose(`decor/${n}_rempli`, x, 424 + i * 86, 130); });
		s += etiquette(x - 10, 690, 'les trois anciens', 150);
		// rangee 3 : les huit petits decors, a la meme echelle entre eux (64 px par stud, ici a 60 %)
		x = 30;
		for (const cle of noms('ambiance')) {
			const [w, h] = a(cle).px;
			s += pose(cle, x, 1050 - h * 0.6, w * 0.6) + etiquette(x - 20, 1056, cle.replace(/^.*\//, ''), w * 0.6 + 40);
			x += w * 0.6 + 44;
		}
		s += `<div style="position:absolute;left:20px;top:1050px;width:${x - 40}px;border-top:3px solid #e23a63"></div>`;
		// a 128 px : ce que le joueur voit de loin
		const loin = ['vanne', 'silo', 'panier', 'camion', 'enceintes', 'chateau'].map((n) => `decor/${n}_rempli`);
		let xl = 30;
		loin.forEach((cle) => {
			const boite = `position:absolute;left:${xl}px;top:1100px;width:128px;height:128px;object-fit:contain;object-position:bottom`;
			s += img(cle, boite) + (cle.includes('silo') ? img('decor/fresque_rempli', boite) : '');
			xl += 136;
		});
		s += etiquette(30, 1234, 'les six lieux réduits à 128 px, ce que le joueur voit de loin (le silo avec sa fresque)', 136 * 6);
		section('Lots 4 et 5 · les lieux : vanne, silo et fresque, quatre grands décors, huit petits décors d\'ambiance', 1266, s, '#dfe6ee');
	}
// 4. dessins de page
	{
		// les dessins des nouvelles zones (« lieu » dans le manifeste) ont leur planche : planche_vivants.mjs
		const fam = [...new Set(noms('page').filter((k) => /_(trait|rempli)$/.test(k) && !a(k).lieu).map((k) => k.replace('page/', '').replace(/_(trait|rempli)$/, '')))];
		let s = '';
		const pas = Math.floor(2140 / Math.max(fam.length, 1));
		const ech = Math.min(250, pas - 8);
		fam.forEach((n, i) => {
			const px = a(`page/${n}_trait`)?.px[0] || 512;
			const t = Math.round((px / 512) * ech);
			const x = 30 + i * pas + (pas - t) / 2;
			const y = (k) => 12 + k * 262 + (250 - t) / 2;
			s += img(`page/${n}_trait`, `position:absolute;left:${x}px;top:${y(0)}px;width:${t}px`);
			s += img(`page/${n}_rempli`, `position:absolute;left:${x}px;top:${y(1)}px;width:${t}px`);
			s += img(`page/${n}_trait`, `position:absolute;left:${x}px;top:${y(2)}px;width:${t}px`);
			s += img(`page/${n}_rempli`, `position:absolute;left:${x}px;top:${y(2)}px;width:${t}px;clip-path:inset(45% 0 0 0)`);
			s += etiquette(30 + i * pas, 800, `${n} · ${px} px${a(`page/${n}_trait`)?.effet ? ' · effet' : ''}`, pas);
		});
		s += etiquette(4, 6, 'trait', 60) + etiquette(4, 268, 'rempli', 60) + etiquette(4, 530, 'superposés, rempli dévoilé à 55 %', 110);
		section('Dessins de page · trait, rempli, puis les deux superposés', 830, s);
	}
	// 5. grands dessins en 10 zones
	for (const [g, titre] of GRANDS) {
		if (!a(`${g}/${g}_trait`)) continue;
		const zones = noms(g).filter((k) => /zone_\d+/.test(k)).sort();
		const L = 1040, H = 520;
		let s = img(`${g}/${g}_trait`, `position:absolute;left:30px;top:10px;width:${L}px`) + etiquette(30, H + 12, `${g}_trait (1024 × 512)`, 400);
		s += img(`${g}/${g}_rempli`, `position:absolute;left:${60 + L}px;top:10px;width:${L}px`) + etiquette(60 + L, H + 12, `${g}_rempli (référence, tout peint)`, 400);
		s += img(`${g}/${g}_trait`, `position:absolute;left:30px;top:${H + 50}px;width:${L}px`);
		zones.forEach((z, i) => { if (i % 2 === 0) s += img(z, `position:absolute;left:30px;top:${H + 50}px;width:${L}px`); });
		s += etiquette(30, 2 * H + 52, 'trait + zones impaires empilées telles quelles (1, 3, 5, 7, 9)', 700);
		zones.forEach((z) => { s += img(z, `position:absolute;left:${60 + L}px;top:${H + 50}px;width:${L}px`); });
		s += etiquette(60 + L, 2 * H + 52, 'les 10 zones empilées sans le trait : doit égaler le rempli', 700);
		section(`Grand dessin : ${titre} en 10 zones superposables`, 2 * H + 90, s);
	}
	// 6. decor
	{
		let s = '', x = 20;
		for (const n of ['rampe', 'bus', 'pont']) {
			const px = a(`decor/${n}_trait`)?.px || [1024, 640];
			const w = 350, h = Math.round((px[1] / px[0]) * w);
			s += img(`decor/${n}_trait`, `position:absolute;left:${x}px;top:${250 - h}px;width:${w}px`);
			s += img(`decor/${n}_rempli`, `position:absolute;left:${x + w + 6}px;top:${250 - h}px;width:${w}px`);
			s += etiquette(x, 258, `${n} · trait (silhouette de papier) et rempli · ${px[0]} × ${px[1]}`, 2 * w);
			x += 2 * w + 20;
		}
		section('Décor à colorier · silhouettes de papier', 290, s, '#dfe6ee');
	}
	// 7. page de cahier et mise en situation (28 px par stud)
	{
		const K = 28;
		const largeur = W - 40;
		let s = `<div style="position:absolute;left:0;top:0;width:${largeur}px;height:60px;background:#cfd8e6"></div>` +
			`<div style="position:absolute;left:0;top:60px;width:${largeur / 2}px;height:1000px;background:url(png/page/carnet_fond.png);background-size:${16 * K}px"></div>` +
			`<div style="position:absolute;left:${largeur / 2}px;top:60px;width:${largeur / 2}px;height:1000px;background:url(png/page/carnet_fond_lignes.png);background-size:${16 * K}px"></div>` +
			`<div style="position:absolute;left:0;top:60px;width:${largeur}px;height:1000px;background:url(png/page/carnet_griffonnages.png);background-size:${32 * K}px;opacity:.5"></div>`;
		s += `<div style="position:absolute;left:0;top:${60 - Math.round(0.4375 * 4 * K)}px;width:${largeur}px;height:${4 * K}px;background:url(png/page/carnet_spirale.png);background-size:${16 * K}px ${4 * K}px"></div>`;
		const pose = (cle, studs, x, y, r) => img(cle, `position:absolute;left:${x}px;top:${y}px;width:${studs * K}px;transform:rotate(${r || 0}deg)`);
		s += pose('dragon/dragon_trait', 36, 560, 190);
		for (const z of [1, 2, 8, 10]) s += pose(`dragon/dragon_zone_${String(z).padStart(2, '0')}`, 36, 560, 190);
		s += pose('page/crane_trait', 6, 60, 190, -8) + pose('page/requin_rempli', 8, 250, 130, 4) + pose('page/boombox_trait', 8, 1640, 110, 6) + pose('page/oeil_trait', 6, 1930, 290, -4);
		s += pose('page/truck_trait', 8, 120, 440, 6) + pose('page/rat_trait', 8, 1700, 500, -10) + pose('page/bombe_rempli', 6, 420, 660, 8) + pose('page/skate_trait', 8, 1440, 740, -12);
		s += pose('page/rat_rempli', 8, 760, 740, 10) + pose('page/crane_rempli', 6, 1180, 760, -6) + pose('page/boombox_rempli', 8, 1900, 760, 4);
		const g = (cle, x, y) => img(cle, `position:absolute;left:${x}px;top:${y}px;width:${3.4 * K}px`);
		s += g('gribouillis/blot_peinture', 470, 500) + g('gribouillis/zippy_repos', 1010, 600) + g('gribouillis/grumpf_repos', 1360, 560) + g('gribouillis/plume_repos', 640, 600);
		s += `<div style="position:absolute;left:880px;top:${680 - 5 * K}px;width:${2 * K}px;height:${5 * K}px;border:3px dashed #17141f;border-radius:10px"></div>` + etiquette(830, 686, 'avatar : 2 × 5 studs', 200);
		s += `<div style="position:absolute;left:40px;top:980px;width:${10 * K}px;border-top:4px solid #17141f"></div>` + etiquette(40, 988, '10 studs', 200);
		s += etiquette(20, 66, 'carnet_fond (uni)', 220) + etiquette(largeur / 2 + 20, 66, 'carnet_fond_lignes (cahier)', 300);
		section('Page de cahier (uni à gauche, ligné à droite, griffonnages par-dessus) · échelle : petits 6 studs, moyens 8, dragon 36 × 18, gribouillis 3,4', 1040, s, PAPIER);
	}
	const H = sections.reduce((t, s) => t + s.h, 0) + 70;
	const html = `<!doctype html><html lang="fr"><head><meta charset="utf-8"><title>Planche contact</title><style>
html,body{margin:0;background:#f3f6fb;font-family:'Segoe UI',Arial,sans-serif;color:#17141f}
body{width:${W}px;height:${H}px;overflow:hidden}
h1{margin:0;padding:14px 20px 0;font-size:30px;height:56px;box-sizing:border-box}
h2{margin:0;padding:18px 20px 6px;font-size:21px;height:62px;box-sizing:border-box;white-space:nowrap;overflow:hidden}
.zone{position:relative;margin:0 20px;overflow:hidden;border-radius:10px;box-shadow:0 0 0 2px #c9cfdd}
.et{position:absolute;font-size:16px;font-weight:600;text-align:center;line-height:1.15}
.petit{font-size:12px;font-weight:400}
img{display:block}
</style></head><body><h1>Gribouillis · Le Terrain vague · planche contact</h1>${sections.map((s) => s.html).join('')}</body></html>`;
	return { html, W, H };
}
