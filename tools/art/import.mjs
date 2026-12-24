// Fait entrer les images de assets/art/ dans le jeu. Aucune dépendance npm : Node 22+. Depuis la racine :
//   node tools/art/import.mjs serve    sert assets/art/png sur http://127.0.0.1:34990, le temps d'un envoi par le MCP Studio
//   node tools/art/import.mjs todo [filtre...]   liste les images nouvelles ou modifiées, à envoyer (filtre : bout de leur nom)
//   node tools/art/import.mjs record <reponse.json>   note les identifiants rendus par `upload_image` dans assets/art/ids.json
//   node tools/art/import.mjs build    écrit src/shared/ArtIds.luau (identifiants, tailles, boîtes) et
//                                      src/shared/ArtBigs.luau (grands dessins et leurs zones) ; puis masks.luau, check.sh --fix
import { createHash } from 'node:crypto';
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { join, normalize } from 'node:path';

const ART = 'assets/art';
// ART_PORT : un autre port, quand un autre worktree sert deja ses images sur 34990 (a donner aux trois commandes serve, todo, record)
const PORT = Number(process.env.ART_PORT) || 34990;
const IDS = join(ART, 'ids.json');

const manifest = JSON.parse(readFileSync(join(ART, 'manifest.json'), 'utf8')).images;
const ids = existsSync(IDS) ? JSON.parse(readFileSync(IDS, 'utf8')) : {};
const empreinte = (nom) => createHash('sha1').update(readFileSync(join(ART, manifest[nom].fichier))).digest('hex').slice(0, 12);

// Images que le jeu n'affiche plus : leur dessin reste dans assets/art, mais il ne les charge pas
const RETIREES = new Set(['interface/pinceau']);
// Couleur d'une zone : numéro de ModelKit.PAINTS
const ENCRES = { rouge: 1, bleu: 2, jaune: 3 };

// Grands dessins livrés que le jeu ne propose pas encore : leur page n'existe pas. Images, identifiants et masques sont prêts.
// En activer un : le retirer d'ici, relancer `build`, puis lui donner son moment (client/BigMoves) et, au besoin, son nom et
// son visage (Drawings.BIG_NAMES, BIG_FACES) ; les tests Bigs, Coverage et Doodles le prennent alors en compte.
// Le léviathan (#115) ajoutera une cinquième affiche : `Layout.WALL.slots` à 5, et `Drawings.STAND_INS` (avec son test dans Bigs) à retirer.
const EN_ATTENTE = ['leviathan'];

// Cette méthode permet de décrire au jeu chaque famille du manifeste découpée en zones, dans l'ordre du manifeste : un grand
// dessin de plus n'a besoin que de ses images.
function ecrireGrands() {
	const grands = new Map();
	for (const [nom, image] of Object.entries(manifest)) {
		if (image.version !== 'zone' || EN_ATTENTE.includes(image.famille)) continue;
		if (!ENCRES[image.couleur]) throw new Error('couleur inconnue : ' + nom);
		if (!grands.has(image.famille)) grands.set(image.famille, []);
		grands.get(image.famille)[image.zone - 1] = '\t\t\t{ image = "' + nom + '", ink = ' + ENCRES[image.couleur] + ' },\n';
	}
	const nomDe = (famille, version) => Object.keys(manifest).find((nom) => manifest[nom].famille === famille && manifest[nom].version === version);
	const blocs = [...grands].map(([famille, zones]) =>
		'\t{\n\t\tid = "' + famille + '",\n\t\tline = "' + nomDe(famille, 'trait') + '",\n\t\tfill = "' + nomDe(famille, 'rempli')
		+ '",\n\t\tzones = {\n' + zones.join('') + '\t\t},\n\t},\n');
	writeFileSync('src/shared/ArtBigs.luau', '-- Généré par `node tools/art/import.mjs build` : ne pas modifier à la main.\n'
		+ '-- Grands dessins du manifeste, dans son ordre : nom (celui de la sauvegarde), trait, rempli, et image et encre de chaque zone.\n'
		+ 'return {\n' + blocs.join('') + '}\n');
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
	const filtres = process.argv.slice(3);
	const voulue = (nom) => filtres.length === 0 || filtres.some((filtre) => nom.includes(filtre));
	const reste = Object.keys(manifest).filter((nom) => voulue(nom) && ids[nom]?.empreinte !== empreinte(nom));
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
	const lignes = Object.entries(manifest).filter(([nom]) => !RETIREES.has(nom)).map(([nom, image]) => {
		const id = ids[nom]?.id ?? '';
		if (!id) console.log(`sans identifiant : ${nom}`);
		return `\t["${nom}"] = { id = "${id}", width = ${image.px[0]}, height = ${image.px[1]}, box = { ${image.boite.join(', ')} } },\n`;
	});
	writeFileSync('src/shared/ArtIds.luau', `${tete}-- Images du jeu : identifiant Roblox et taille en pixels.\nreturn {\n${lignes.join('')}}\n`);
	ecrireGrands();
	console.log(`${lignes.length} images ; mettre en forme avec : bash tools/check.sh --fix`);
} else {
	console.log('Commandes : serve, todo, record <reponse.json>, build');
	process.exit(1);
}
