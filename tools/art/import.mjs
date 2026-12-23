// Fait entrer les images de assets/art/ dans le jeu. Aucune dépendance npm : Node 22+. Depuis la racine :
//   node tools/art/import.mjs serve    sert assets/art/png sur http://127.0.0.1:34990, le temps d'un envoi par le MCP Studio
//   node tools/art/import.mjs todo     liste les images nouvelles ou modifiées, à envoyer
//   node tools/art/import.mjs record <reponse.json>   note les identifiants rendus par `upload_image` dans assets/art/ids.json
//   node tools/art/import.mjs build    écrit src/shared/ArtIds.luau (identifiants, tailles, boîtes) ; puis check.sh --fix
import { createHash } from 'node:crypto';
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { join, normalize } from 'node:path';

const ART = 'assets/art';
const PORT = 34990;
const IDS = join(ART, 'ids.json');

const manifest = JSON.parse(readFileSync(join(ART, 'manifest.json'), 'utf8')).images;
const ids = existsSync(IDS) ? JSON.parse(readFileSync(IDS, 'utf8')) : {};
const empreinte = (nom) => createHash('sha1').update(readFileSync(join(ART, manifest[nom].fichier))).digest('hex').slice(0, 12);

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
	console.log(`${lignes.length} images ; mettre en forme avec : bash tools/check.sh --fix`);
} else {
	console.log('Commandes : serve, todo, record <reponse.json>, build');
	process.exit(1);
}
