// Met le jeu dans l'état d'un vrai joueur, le temps du tournage dans Studio : sans la cité du ciel ni les panneaux TEST, qui n'existent que là, avec le banc
// d'essai, et un avatar neutre (acteur.luau). L'enseigne de l'atelier dit « Player », pas le nom du compte, et les « ! » de quête sont cachés. Il change six fichiers de src/ sur place, Rojo les envoie à Studio ; `off` les remet à l'octet près. Rien de cela ne se commite.
//   node tools/video/plateau.mjs on          puis relancer la partie
//   node tools/video/plateau.mjs on --ciel   garde la cité du ciel (seconde fin, plans 21 et 22)
//   node tools/video/plateau.mjs off         à la fin, toujours
//   node tools/video/plateau.mjs             dit où on en est
import { execFileSync } from 'node:child_process';
import { copyFileSync, existsSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { assembler } from './assembler.mjs';

const RACINE = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
// Ce qui se copie dans src/, d'ou et vers ou
const COPIES = [['tools/studio/bench.luau', 'src/server/Bench.server.luau'], ['tools/video/acteur.luau', 'src/server/Acteur.server.luau']];
// L'operateur, assemble a partir de trois fichiers
const OPERATEUR = 'src/client/Film.client.luau';
const POSES = [...COPIES.map(([, la]) => la), OPERATEUR];
// Chaque retouche : le fichier, le texte du jeu, celui du tournage. Le texte du jeu doit y être une seule fois
const RETOUCHES = [
	{ fichier: 'src/server/init.server.luau', jeu: 'if RunService:IsStudio() then\n\tSky.install()', film: 'if false --[[TOURNAGE]] then\n\tSky.install()', ciel: true },
	{ fichier: 'src/client/init.client.luau', jeu: 'if RunService:IsStudio() then\n\tSky.install()', film: 'if false --[[TOURNAGE]] then\n\tSky.install()', ciel: true },
	{ fichier: 'src/server/init.server.luau', jeu: '\nTrialStart.start(', film: '\n--[[TOURNAGE]] select("#", ', ciel: false },
	// Les « ! » de quete se dessinent par-dessus les gribouillis (issue #176)
	{ fichier: 'src/client/TalkView.luau', jeu: 'gui.Enabled = not isHushed', film: 'gui.Enabled = false --[[TOURNAGE]]', ciel: false },
	// Le jeu ramene la focale a 70° apres chaque image (BoostView) : le cadre tremblait
	{ fichier: 'src/client/BoostView.luau', jeu: '	if math.abs(camera.FieldOfView - wide) > 0.05 then', film: '	if --[[TOURNAGE]] camera.CameraType ~= Enum.CameraType.Scriptable and math.abs(camera.FieldOfView - wide) > 0.05 then', ciel: false },
	// L'etiquette d'un decor (nom, prix, ce qu'il fait) barre l'image des plans 16 a 18
	{ fichier: 'src/client/SceneryView.luau', jeu: '	tag.gui.Adornee = anchor\n	tag.gui.Parent', film: '	tag.gui.Adornee, tag.gui.MaxDistance = anchor, 0.01 --[[TOURNAGE]]\n	tag.gui.Parent', ciel: false },
	{ fichier: 'src/client/WorkshopView.luau', jeu: 'shop.name.Text = if owner then owner.DisplayName else', film: 'shop.name.Text = if owner then --[[TOURNAGE]] "Player" else', ciel: false },
];

const chemin = (f) => join(RACINE, f);
const sales = () => execFileSync('git', ['status', '--porcelain', '--', ...new Set(RETOUCHES.map((r) => r.fichier))], { cwd: RACINE, encoding: 'utf8' }).trim();
const copies = () => POSES.filter((la) => existsSync(chemin(la)));
const enPlace = () => RETOUCHES.filter((r) => lire(r).includes(fins(r, r.film)));

// Cette methode permet de lire le fichier d'une retouche.
function lire(r) {
	return readFileSync(chemin(r.fichier), 'utf8');
}

// Cette methode permet d'ecrire un texte avec les fins de ligne du fichier qu'il rejoint.
function fins(r, texte) {
	return lire(r).includes('\r\n') ? texte.replaceAll('\n', '\r\n') : texte;
}

// Cette methode permet de remplacer un texte par un autre, sur place : un fichier temporaire ferait planter `rojo serve`.
function changer(r, avant, apres) {
	const [de, vers] = [fins(r, avant), fins(r, apres)], texte = lire(r);
	if (texte.split(de).length !== 2) throw new Error(`${r.fichier} : « ${avant.trim().split('\n')[0]} » attendu une fois, trouvé ${texte.split(de).length - 1}. Le jeu a changé : revoir RETOUCHES.`);
	writeFileSync(chemin(r.fichier), texte.replace(de, () => vers));
}

const [ordre, option] = process.argv.slice(2);
if (ordre === 'on') {
	if (enPlace().length || copies().length) throw new Error('Déjà en place, ou mal rangé : lancer `off` d\'abord.');
	if (sales()) throw new Error(`Fichiers déjà modifiés, à commiter d'abord :\n${sales()}`);
	const voulues = RETOUCHES.filter((r) => !(r.ciel && option === '--ciel'));
	// Tout verifier avant de rien ecrire
	for (const r of voulues) if (lire(r).split(fins(r, r.jeu)).length !== 2) throw new Error(`${r.fichier} : texte à remplacer introuvable. Le jeu a changé : revoir RETOUCHES.`);
	for (const r of voulues) changer(r, r.jeu, r.film);
	for (const [ici, la] of COPIES) copyFileSync(chemin(ici), chemin(la));
	writeFileSync(chemin(OPERATEUR), assembler('tournage'));
	console.log(`Plateau prêt${option === '--ciel' ? ', avec le ciel' : ''} : relancer la partie. À la fin : node tools/video/plateau.mjs off`);
} else if (ordre === 'off') {
	for (const r of enPlace()) changer(r, r.film, r.jeu);
	for (const la of POSES) rmSync(chemin(la), { force: true });
	if (sales()) throw new Error(`Il reste des modifications, à regarder à la main :\n${sales()}`);
	console.log('Plateau rangé : src/ est comme avant.');
} else {
	console.log(enPlace().length || copies().length ? `En place : ${enPlace().length} retouches, ${copies().length} copies. Ne rien commiter.` : 'Rangé.');
}
