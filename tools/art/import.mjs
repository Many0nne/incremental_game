// Fait entrer les images de assets/art/ dans le jeu. Aucune dépendance npm : Node 22+. Depuis la racine :
//   node tools/art/import.mjs serve    sert assets/art/png sur http://127.0.0.1:34990, le temps d'un envoi par le MCP Studio
//   node tools/art/import.mjs todo     liste les images nouvelles ou modifiées, à envoyer
//   node tools/art/import.mjs record <reponse.json>   note les identifiants rendus par `upload_image` dans assets/art/ids.json
//   node tools/art/import.mjs build    écrit src/shared/ArtIds.luau (identifiants) et src/shared/Puffs.luau (reliefs)
import { createHash } from 'node:crypto';
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { join, normalize } from 'node:path';
import { inflateSync } from 'node:zlib';

const ART = 'assets/art';
const PORT = 34990;
const IDS = join(ART, 'ids.json');
// Dessins qui prennent du volume une fois peints, et finesse de leur grille (mailles sur le grand côté)
const PUFFS = { fin: 40, gros: 72 };

const manifest = JSON.parse(readFileSync(join(ART, 'manifest.json'), 'utf8')).images;
const ids = existsSync(IDS) ? JSON.parse(readFileSync(IDS, 'utf8')) : {};
const empreinte = (nom) => createHash('sha1').update(readFileSync(join(ART, manifest[nom].fichier))).digest('hex').slice(0, 12);

// Cette fonction permet de décoder un PNG RGBA 8 bits (celui de Chrome) lorsqu'on a besoin de sa transparence.
function alphaDe(fichier) {
	const png = readFileSync(fichier);
	let at = 8, largeur = 0, hauteur = 0, canaux = 4;
	const blocs = [];
	while (at < png.length) {
		const taille = png.readUInt32BE(at), type = png.toString('latin1', at + 4, at + 8), corps = png.subarray(at + 8, at + 8 + taille);
		if (type === 'IHDR') {
			largeur = corps.readUInt32BE(0); hauteur = corps.readUInt32BE(4);
			if (corps[8] !== 8 || corps[12] !== 0 || ![2, 6].includes(corps[9])) throw new Error(`${fichier} : PNG non géré`);
			canaux = corps[9] === 6 ? 4 : 3;
		} else if (type === 'IDAT') blocs.push(corps);
		at += taille + 12;
	}
	const brut = inflateSync(Buffer.concat(blocs)), pas = largeur * canaux;
	const px = Buffer.alloc(pas * hauteur), alpha = new Float32Array(largeur * hauteur).fill(1);
	for (let y = 0; y < hauteur; y++) {
		const filtre = brut[y * (pas + 1)];
		for (let i = 0; i < pas; i++) {
			const gauche = i >= canaux ? px[y * pas + i - canaux] : 0, haut = y ? px[(y - 1) * pas + i] : 0;
			const coin = i >= canaux && y ? px[(y - 1) * pas + i - canaux] : 0;
			let ajout = 0;
			if (filtre === 1) ajout = gauche;
			else if (filtre === 2) ajout = haut;
			else if (filtre === 3) ajout = (gauche + haut) >> 1;
			else if (filtre === 4) {
				const p = gauche + haut - coin, a = Math.abs(p - gauche), b = Math.abs(p - haut), c = Math.abs(p - coin);
				ajout = a <= b && a <= c ? gauche : b <= c ? haut : coin;
			}
			px[y * pas + i] = (brut[y * (pas + 1) + 1 + i] + ajout) & 255;
		}
		if (canaux === 4) for (let x = 0; x < largeur; x++) alpha[y * largeur + x] = px[(y * largeur + x) * 4 + 3] / 255;
	}
	return { largeur, hauteur, alpha };
}

// Cette fonction permet de calculer le relief d'un dessin : une grille de hauteurs, bombée loin du bord, dont les nœuds
// extérieurs sont ramenés sur le contour. Rend trois chaînes d'un caractère par nœud : hauteur, décalage x, décalage y.
function relief({ largeur, hauteur, alpha }, mailles) {
	// Le contour se lit sur une image réduite : assez fine pour lui, assez petite pour chercher le bord sans attendre
	const W = 160, H = Math.round((W * hauteur) / largeur);
	const plein = new Uint8Array(W * H);
	for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
		plein[y * W + x] = alpha[Math.floor(((y + 0.5) / H) * hauteur) * largeur + Math.floor(((x + 0.5) / W) * largeur)] > 0.5 ? 1 : 0;
	}
	// Un trait détaché ou une goutte de 2 pixels ne fait pas un volume : seuls les bords d'un vrai aplat comptent
	const bord = [];
	for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
		if (!plein[y * W + x]) continue;
		const voisin = (i, j) => i >= 0 && j >= 0 && i < W && j < H && plein[j * W + i];
		if (!voisin(x - 1, y) || !voisin(x + 1, y) || !voisin(x, y - 1) || !voisin(x, y + 1)) bord.push([x + 0.5, y + 0.5]);
	}
	const colonnes = largeur >= hauteur ? mailles : Math.round((mailles * largeur) / hauteur);
	const rangees = Math.round((colonnes * hauteur) / largeur);
	const rayon = Math.min(W, H) * 0.24, maille = W / colonnes;
	const noeuds = [];
	for (let r = 0; r <= rangees; r++) for (let c = 0; c <= colonnes; c++) {
		const x = (c / colonnes) * W, y = (r / rangees) * H;
		let d2 = Infinity, proche = [x, y];
		for (const b of bord) {
			const e = (b[0] - x) ** 2 + (b[1] - y) ** 2;
			if (e < d2) { d2 = e; proche = b; }
		}
		const d = Math.sqrt(d2), dedans = plein[Math.min(H - 1, Math.floor(y)) * W + Math.min(W - 1, Math.floor(x))];
		const h = dedans ? Math.max(Math.sqrt(1 - (1 - Math.min(d / rayon, 1)) ** 2), 0.04) : 0;
		// Un nœud extérieur voisin d'une maille pleine vient se coller au bord
		const tire = !dedans && d < maille * 1.6;
		noeuds.push({ h, dx: tire ? (proche[0] - x) / maille : 0, dy: tire ? (proche[1] - y) / maille : 0 });
	}
	// '0' à 'z' sauf la barre oblique inverse : 0 à 74, avec 37 pour un décalage nul
	const lettre = (v) => { const code = 48 + Math.max(0, Math.min(74, Math.round(v))); return String.fromCharCode(code === 92 ? 93 : code); };
	return {
		colonnes, rangees,
		hauteurs: noeuds.map((n) => lettre(n.h * 74)).join(''),
		dx: noeuds.map((n) => lettre(37 + n.dx * 23)).join(''),
		dy: noeuds.map((n) => lettre(37 + n.dy * 23)).join(''),
	};
}

const commande = process.argv[2];
if (commande === 'serve') {
	createServer((demande, reponse) => {
		const chemin = normalize(decodeURIComponent(demande.url.split('?')[0])).replace(/^([/\\]|\.\.)+/, '');
		const fichier = join(ART, 'png', chemin);
		if (!fichier.endsWith('.png') || !existsSync(fichier)) { reponse.writeHead(404).end(); return; }
		reponse.writeHead(200, { 'content-type': 'image/png' }).end(readFileSync(fichier));
	}).listen(PORT, '127.0.0.1', () => console.log(`http://127.0.0.1:${PORT}`));
} else if (commande === 'todo') {
	const reste = Object.keys(manifest).filter((nom) => ids[nom]?.empreinte !== empreinte(nom));
	console.log(JSON.stringify(reste.map((nom) => `http://127.0.0.1:${PORT}/${manifest[nom].fichier.replace(/^png\//, '')}`)));
} else if (commande === 'record') {
	const rendu = JSON.parse(readFileSync(process.argv[3], 'utf8'));
	for (const [nom, image] of Object.entries(manifest)) {
		const id = rendu[`http://127.0.0.1:${PORT}/${image.fichier.replace(/^png\//, '')}`];
		if (id && /^rbxassetid:\/\/\d+$/.test(id)) ids[nom] = { id: id.replace('rbxassetid://', ''), empreinte: empreinte(nom) };
		else if (id) console.log(`refusé : ${nom} : ${id}`);
	}
	writeFileSync(IDS, `${JSON.stringify(ids, null, '\t')}\n`);
	console.log(`${Object.keys(ids).length} image(s) sur ${Object.keys(manifest).length}`);
} else if (commande === 'build') {
	const tete = '-- Généré par `node tools/art/import.mjs build` : ne pas modifier à la main.\n';
	const lignes = Object.entries(manifest).map(([nom, image]) => {
		const id = ids[nom]?.id ?? '';
		if (!id) console.log(`sans identifiant : ${nom}`);
		return `\t["${nom}"] = { id = "${id}", width = ${image.px[0]}, height = ${image.px[1]}, box = { ${image.boite.join(', ')} } },\n`;
	});
	writeFileSync('src/shared/ArtIds.luau', `${tete}-- Images du jeu : identifiant Roblox et taille en pixels.\nreturn {\n${lignes.join('')}}\n`);
	const volumes = Object.keys(manifest).filter((nom) => /^page\/.*_rempli$/.test(nom) || /^(\w+)\/\1_rempli$/.test(nom));
	const blocs = volumes.map((nom) => {
		const r = relief(alphaDe(join(ART, manifest[nom].fichier)), nom.startsWith('page/') ? PUFFS.fin : PUFFS.gros);
		return `\t["${nom}"] = {\n\t\tcolumns = ${r.colonnes},\n\t\trows = ${r.rangees},\n\t\theights = "${r.hauteurs}",\n\t\tshiftX = "${r.dx}",\n\t\tshiftY = "${r.dy}",\n\t},\n`;
	});
	writeFileSync('src/shared/Puffs.luau', `${tete}-- Relief des dessins qui prennent du volume : un caractère par nœud de grille (voir PuffView).\nreturn {\n${blocs.join('')}}\n`);
	console.log(`${lignes.length} images, ${volumes.length} volumes`);
} else {
	console.log('Commandes : serve, todo, record <reponse.json>, build');
	process.exit(1);
}
