// Planche contact : toutes les images livrees, montees depuis les PNG, avec les superpositions verifiables a l'oeil.

const PAPIER = '#fff6dc';

// Cette methode permet de composer la page HTML de la planche a partir du manifeste, et d'en donner la taille exacte.
export function planche(manifeste) {
	const W = 2200;
	const a = (cle) => manifeste.images[cle];
	const img = (cle, style) => (a(cle) ? `<img src="png/${cle}.png" style="${style}">` : `<div style="${style};outline:2px dashed #e23a63;color:#e23a63;font-size:14px">${cle} ?</div>`);
	const noms = (g) => Object.keys(manifeste.images).filter((k) => k.startsWith(g + '/'));
	const sections = [];
	const section = (titre, h, corps, fond) => sections.push({ h: h + 62, html: `<section style="height:${h + 62}px"><h2>${titre}</h2><div class="zone" style="height:${h}px;background:${fond || PAPIER}">${corps}</div></section>` });
	const etiquette = (x, y, t, w) => `<div class="et" style="left:${x}px;top:${y}px;width:${w || 260}px">${t}</div>`;

	// 1. gribouillis
	{
		let s = '';
		['blot', 'zippy', 'grumpf', 'plume'].forEach((p, i) => ['repos', 'peinture'].forEach((pose, j) => {
			const x = 30 + (i * 2 + j) * 268;
			s += img(`gribouillis/${p}_${pose}`, `position:absolute;left:${x}px;top:14px;width:256px;height:256px`);
			s += etiquette(x, 276, `${p}_${pose}`, 256);
		}));
		s += `<div style="position:absolute;left:30px;top:270px;width:2130px;border-top:3px solid #e23a63"></div>`;
		section('Gribouillis (autocollants, 512 px) · le trait rouge = bas de l\'image, où posent les pieds', 310, s, '#dfe9f5');
	}
	// 2. dessins de page
	{
		const fam = [...new Set(noms('page').filter((k) => /_(trait|rempli)$/.test(k)).map((k) => k.replace('page/', '').replace(/_(trait|rempli)$/, '')))];
		let s = '';
		const pas = Math.floor(2140 / Math.max(fam.length, 1));
		fam.forEach((n, i) => {
			const px = a(`page/${n}_trait`)?.px[0] || 512;
			const t = Math.round((px / 512) * 250);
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
	// 3. dragon
	{
		const zones = noms('dragon').filter((k) => /zone_\d+/.test(k)).sort();
		const L = 1040, H = 520;
		let s = img('dragon/dragon_trait', `position:absolute;left:30px;top:10px;width:${L}px`) + etiquette(30, H + 12, 'dragon_trait (1024 × 512)', 400);
		s += img('dragon/dragon_rempli', `position:absolute;left:${60 + L}px;top:10px;width:${L}px`) + etiquette(60 + L, H + 12, 'dragon_rempli (référence, tout peint)', 400);
		s += img('dragon/dragon_trait', `position:absolute;left:30px;top:${H + 50}px;width:${L}px`);
		zones.forEach((z, i) => { if (i % 2 === 0) s += img(z, `position:absolute;left:30px;top:${H + 50}px;width:${L}px`); });
		s += etiquette(30, 2 * H + 52, 'trait + zones impaires empilées telles quelles (1, 3, 5, 7, 9)', 700);
		zones.forEach((z) => { s += img(z, `position:absolute;left:${60 + L}px;top:${H + 50}px;width:${L}px`); });
		s += etiquette(60 + L, 2 * H + 52, 'les 10 zones empilées sans le trait : doit égaler le rempli', 700);
		section('Grand dessin : le dragon endormi en 10 zones superposables', 2 * H + 90, s);
	}
	// 4. decor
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
	// 5. page de cahier et mise en situation (28 px par stud)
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
img{display:block}
</style></head><body><h1>Gribouillis · Le Terrain vague · planche contact</h1>${sections.map((s) => s.html).join('')}</body></html>`;
	return { html, W, H };
}
