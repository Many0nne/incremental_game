// Planches des maquettes (#71 interface, #72 bestiaire) : une par direction, une de comparaison par sujet, et chaque ecran seul.
// Usage : node assets/art/maquettes/fonds.mjs && node assets/art/maquettes/planches.mjs [filtre]
// Sorties : <briefs>/retours-1/maquettes/*.png (hors depot). Les textes des planches sont pour la relecture ; ceux des ecrans sont ceux du jeu.
import { join } from 'node:path';
import { ouvrir, police, url, briefs } from './outils.mjs';
import { ecran, page, ECRANS, grosPlan, grosPlanAchat } from './hud.mjs';
import { ecranBestiaire } from './bestiaire.mjs';

globalThis.POLICE = police();
const B = briefs();
const filtre = process.argv[2] || '';

const INTERFACE = {
	A: {
		nom: 'Le coup de pinceau', couleur: '#3080ff',
		idee: 'La jauge est un décor à colorier : une traînée de pinceau en papier blanc, cernée au crayon, que la peinture recouvre de gauche à droite. Pleine, elle coule, gicle, et un éclat « FULL! » s\'y colle. Pièces et prochain achat sont posés sans cadre : l\'objet à acheter se colorie par le bas à mesure que les pièces montent.',
		roblox: 'Trois images empilées : la traînée au trait (fixe), la traînée peinte en blanc et gris, teintée par la couleur de l\'encre, dans un cadre qui la découpe et s\'élargit avec l\'encre, et un bout effiloché posé sur la coupe. Plein : deux images de plus (coulures, éclat).',
		place: 'Jauge en haut au milieu, pièces et achat en haut à droite, quête et carnet à gauche.',
	},
	B: {
		nom: 'Le pot d\'encre', couleur: '#ff4d5e',
		idee: 'La jauge est un personnage, autocollant comme les gribouillis : le pot réclame quand il est vide, sourit quand il se remplit, serre les dents et déborde quand il est plein. Tout se range dans le coin haut droit, le haut de l\'écran reste au monde ; la quête monte au milieu.',
		roblox: 'Le pot vide (image fixe), la peinture (image blanche teintée, découpée par le haut dans un cadre ancré en bas), puis le visage par-dessus : trois visages, échangés à 15 % et à 100 %. Plein : couvercle soulevé et coulures, une image teintée de plus.',
		place: 'Pot, pièces et achat empilés en haut à droite, quête en haut au milieu, carnet à gauche.',
	},
	C: {
		nom: 'Les gouttes', couleur: '#ffb800',
		idee: 'La jauge se compte : dix gouttes tracées au crayon, qui se colorient une à une, comme les cases de la vanne et les pastilles du distributeur. Tout tient sur une ligne en haut : la plus discrète des trois, la plus proche de l\'écran actuel.',
		roblox: 'Dix fois les deux mêmes images (goutte au trait, goutte peinte teintée) ; la goutte en cours est découpée par le haut. Rien n\'est étiré. Une goutte vaut un dixième du réservoir, quel que soit le pot acheté.',
		place: 'Jauge, pièces et achat sur une ligne en haut (achat sous les pièces sur téléphone), quête et carnet à gauche.',
	},
};
const BESTIAIRE = {
	A: {
		nom: 'La planche d\'autocollants', couleur: '#2fc9ba',
		idee: 'Une planche d\'autocollants : les gribouillis y sont collés de travers, de plus en plus gros avec la rareté. Les inconnus sont en ombre grise. Celui qu\'on touche est entouré au feutre rouge, et sa fiche se pose à droite. Un scotch jaune « CREW » marque ceux de l\'équipe.',
		roblox: 'Quatorze places fixes (une table de positions), chacune une image et son bord de rareté. La fiche est un cadre étirable (comme la bulle de quête). Aucun bouton hors la croix.',
		place: 'Aucun prix, aucun achat, aucun échange d\'équipe : cela passe à la boutique.',
	},
	B: {
		nom: 'La double page d\'album', couleur: '#ff3df2',
		idee: 'Le carnet ouvert en grand. Page de gauche : la collection en pyramide, une rangée par rareté, les plus rares en haut et en plus gros. Page de droite : la fiche comme une page de croquis, l\'autocollant scotché, sa seconde pose, des notes à la main, un tampon « IN YOUR CREW ».',
		roblox: 'Deux pages de papier ligné (image répétée), quatre rangées centrées dont la taille dépend de la rareté, une fiche en positions fixes. Aucun bouton hors la croix.',
		place: 'Aucun prix, aucun achat, aucun échange d\'équipe : cela passe à la boutique.',
	},
};

const CSS = `<style>
.pl{position:relative;color:#17141f;font-family:"Segoe UI",system-ui,sans-serif}
.pl h1{position:absolute;margin:0;font:700 44px "Jeu";white-space:nowrap}
.pl .lettre{position:absolute;width:84px;height:84px;border-radius:50%;border:5px solid #17141f;color:#fff;font:700 54px/84px "Jeu";text-align:center;-webkit-text-stroke:2px #17141f}
.pl .carte{position:absolute;background:#fff;border:3px solid #17141f;border-radius:14px;padding:16px 20px;box-sizing:border-box;box-shadow:5px 6px 0 #b4bccf}
.pl .carte h3{margin:0 0 6px;font:700 15px "Segoe UI";letter-spacing:.08em;text-transform:uppercase;color:#e0102f}
.pl .carte p{margin:0;font:400 19px/1.42 "Segoe UI"}
.pl .et{position:absolute;font:600 17px "Segoe UI";color:#5b566b;white-space:nowrap}
.pl .cadre{position:absolute;border:4px solid #17141f;border-radius:6px;overflow:hidden;box-shadow:6px 7px 0 #b4bccf}
.pl .tuile{position:absolute;border:3px solid #17141f;border-radius:12px;overflow:hidden}
</style>`;

const cadre = (x, y, w, h, corps, k = 1) => `<div class="cadre" style="left:${x - 4}px;top:${y - 4}px;width:${w * k}px;height:${h * k}px"><div style="width:${w}px;height:${h}px;transform:scale(${k});transform-origin:0 0">${corps}</div></div>`;
const carte = (x, y, w, titre, corps, h) => `<div class="carte" style="left:${x}px;top:${y}px;width:${w}px${h ? `;height:${h}px` : ''}"><h3>${titre}</h3><p>${corps}</p></div>`;
const et = (x, y, t) => `<div class="et" style="left:${x}px;top:${y}px">${t}</div>`;
const tuile = (x, y, corps) => `<div class="tuile" style="left:${x}px;top:${y}px">${corps}</div>`;
const entete = (lettre, sujet, D) => `<div class="lettre" style="left:30px;top:22px;background:${D.couleur}">${lettre}</div><h1 style="left:136px;top:32px">${sujet} ${lettre} · ${D.nom}</h1>`;
const brut = (fichier, W, H, prise) => {
	// une capture d'origine, recadree comme les fonds : prise = [x, y, largeur, hauteur] de la capture
	const k = W / prise[2];
	return `<div style="position:relative;width:${W}px;height:${H}px;overflow:hidden"><img src="${url(fichier)}" style="position:absolute;left:${-prise[0] * k}px;top:${-prise[1] * k}px;width:auto;height:auto;transform:scale(${k});transform-origin:0 0"></div>`;
};

// Cette methode permet de monter la planche d'une direction d'interface : ordinateur en grand, telephone dessous, gros plans de la jauge.
function plancheInterface(d) {
	const D = INTERFACE[d], W = 1960, H = 1700;
	const corps = entete(d, 'Interface', D) +
		cadre(30, 136, 1280, 720, ecran(d, 'pc', 'moitie')) + et(30, 866, 'Ordinateur, 1280 × 720 · encre à 60 %, quête en cours') +
		carte(1344, 132, 586, 'L\'idée', D.idee) + carte(1344, 462, 586, 'Dans Roblox', D.roblox) + carte(1344, 738, 586, 'Où c\'est posé', D.place) +
		cadre(30, 912, 839, 378, ecran(d, 'tel', 'plein')) + et(30, 1300, 'Téléphone Galaxy A06 couché, 839 × 378 · réservoir plein') +
		tuile(900, 908, grosPlan(d, 'jaune', 506, 380, d === 'B' ? 1.5 : 1.08)) + et(900, 1300, 'Une autre encre : la jauge prend sa couleur') +
		tuile(1424, 908, grosPlanAchat(d, 506, 380, 1.5)) + et(1424, 1300, 'Prochain achat : de quoi payer') +
		['vide', 'moitie', 'plein'].map((e, i) => tuile(30 + i * 640, 1350, grosPlan(d, e, 620, 280, d === 'B' ? 1.45 : 1.3)) + et(30 + i * 640, 1642, ['Vide', 'À 60 %', 'Plein'][i])).join('');
	return { nom: `interface_${d}.png`, W, H, html: page(W, H, CSS + `<div class="pl" style="width:${W}px;height:${H}px">${corps}</div>`, '#fff6dc') };
}

// Cette methode permet de monter la comparaison des interfaces : l'ecran actuel, puis les trois directions, aux memes tailles.
function comparaisonInterface() {
	const W = 2130, hr = 420, H = 122 + 4 * hr;
	const pcAvant = brut(join(B, 'carte', 'apres', '05_page_sud.jpg'), 1280, 720, [348, 0, 1218, 685]);
	const telAvant = brut(join(B, 'telephone', 'apres', 'a06_troupe.jpg'), 839, 378, [0, 0, 839, 378]);
	const zoomAvant = `<div style="width:420px;height:378px;background:#d9d4c8 url('${url(join(B, 'telephone', 'apres', 'a06_troupe.jpg'))}') -1062px 96px/2265px 1021px no-repeat"></div>`;
	const rang = (i, lettre, nom, couleur, pc, tel, gros) => {
		const y = 112 + i * hr;
		return `<div class="lettre" style="left:24px;top:${y + 130}px;background:${couleur}">${lettre}</div>` +
			cadre(140, y, 1280, 720, pc, 0.5) + cadre(810, y, 839, 378, tel) + tuile(1680, y - 3, gros);
	};
	let corps = `<h1 style="left:30px;top:24px">Interface · l'écran actuel et les trois directions</h1>` +
		et(140, 80, 'Ordinateur (réduit de moitié)') + et(810, 80, 'Téléphone Galaxy A06, taille réelle, réservoir plein') + et(1680, 80, 'La jauge pleine, de près');
	corps += rang(0, '·', '', '#8a8a99', pcAvant, telAvant, zoomAvant);
	['A', 'B', 'C'].forEach((d, i) => { corps += rang(i + 1, d, '', INTERFACE[d].couleur, ecran(d, 'pc', 'moitie'), ecran(d, 'tel', 'plein'), grosPlan(d, 'plein', 420, 378, d === 'B' ? 1.5 : 0.92)); });
	corps += et(24, 112 + 232, 'Actuel');
	['A', 'B', 'C'].forEach((d, i) => { corps += `<div class="et" style="left:24px;top:${112 + (i + 1) * hr + 232}px;width:100px;white-space:normal;line-height:1.2">${INTERFACE[d].nom}</div>`; });
	return { nom: 'interface_comparaison.png', W, H, html: page(W, H, CSS + `<div class="pl" style="width:${W}px;height:${H}px">${corps}</div>`, '#fff6dc') };
}

// Cette methode permet de monter la planche d'une direction du bestiaire : ordinateur en grand, telephone dessous.
function plancheBestiaire(d) {
	const D = BESTIAIRE[d], W = 1960, H = 1340;
	const corps = entete(d, 'Bestiaire', D) +
		cadre(30, 136, 1280, 720, ecranBestiaire(d, 'pc')) + et(30, 866, 'Ordinateur, 1280 × 720 · 9 gribouillis trouvés sur 14, Volt choisi, 4 dans l\'équipe') +
		carte(1344, 132, 586, 'L\'idée', D.idee) + carte(1344, 470, 586, 'Dans Roblox', D.roblox) + carte(1344, 700, 586, 'Ce qui n\'y est plus', D.place) +
		cadre(30, 912, 839, 378, ecranBestiaire(d, 'tel')) + et(30, 1300, 'Téléphone Galaxy A06 couché, 839 × 378 (taille réelle)') +
		carte(904, 908, 1026, 'À regarder', 'Les 14 tiennent-ils sans se toucher ? Reconnaît-on d\'un coup d\'œil ceux qu\'on a, ceux qui manquent, et les quatre de l\'équipe ? La fiche se lit-elle sur téléphone sans plisser les yeux ? Les noms des gribouillis font 11 pixels au moins sur le Galaxy A06.');
	return { nom: `bestiaire_${d}.png`, W, H, html: page(W, H, CSS + `<div class="pl" style="width:${W}px;height:${H}px">${corps}</div>`, '#fff6dc') };
}

// Cette methode permet de monter la comparaison des bestiaires : le carnet actuel, puis les deux directions.
function comparaisonBestiaire() {
	const W = 1850, hr = 470, H = 110 + 3 * hr;
	const pcAvant = brut(join(B, 'lot-2c', 'revue', 'carnet.jpg'), 768, 378, [0, 0, 900, 443]);
	const telAvant = brut(join(B, 'telephone', 'apres', 'a06_carnet.jpg'), 839, 378, [0, 0, 839, 378]);
	let corps = `<h1 style="left:30px;top:24px">Bestiaire (touche N) · le carnet actuel et les deux directions</h1>` +
		et(140, 76, 'Ordinateur (réduit à 60 %)') + et(940, 76, 'Téléphone Galaxy A06, taille réelle');
	const rang = (i, lettre, nom, couleur, pc, tel, kpc = 0.6) => {
		const y = 104 + i * hr;
		return `<div class="lettre" style="left:24px;top:${y + 130}px;background:${couleur}">${lettre}</div><div class="et" style="left:24px;top:${y + 232}px;width:104px;white-space:normal;line-height:1.2">${nom}</div>` +
			cadre(140, y, kpc === 1 ? 768 : 1280, kpc === 1 ? 378 : 720, pc, kpc) + cadre(940, y, 839, 378, tel);
	};
	corps += rang(0, '·', 'Actuel (gros plan du carnet, puis sur téléphone)', '#8a8a99', pcAvant, telAvant, 1);
	['A', 'B'].forEach((d, i) => { corps += rang(i + 1, d, BESTIAIRE[d].nom, BESTIAIRE[d].couleur, ecranBestiaire(d, 'pc'), ecranBestiaire(d, 'tel')); });
	return { nom: 'bestiaire_comparaison.png', W, H, html: page(W, H, CSS + `<div class="pl" style="width:${W}px;height:${H}px">${corps}</div>`, '#fff6dc') };
}

const S = await ouvrir();
try {
	const planches = [...['A', 'B', 'C'].map(plancheInterface), comparaisonInterface(), ...['A', 'B'].map(plancheBestiaire), comparaisonBestiaire()];
	for (const p of planches) if (!filtre || p.nom.includes(filtre)) await S.photographier(p.html, p.nom, p.W, p.H);
	// chaque ecran seul : ordinateur a sa taille, telephone au double (proche des 1600 x 720 pixels du Galaxy A06)
	if (!filtre || filtre === 'ecrans') {
		for (const app of ['pc', 'tel']) {
			const { W, H } = ECRANS[app], k = app === 'tel' ? 2 : 1;
			for (const d of ['A', 'B', 'C']) for (const e of ['moitie', 'plein']) await S.photographier(page(W, H, ecran(d, app, e)), `ecrans/interface_${d}_${app}_${e}.png`, W, H, k);
			for (const d of ['A', 'B']) await S.photographier(page(W, H, ecranBestiaire(d, app)), `ecrans/bestiaire_${d}_${app}.png`, W, H, k);
		}
	}
} finally {
	await S.fermer();
}
