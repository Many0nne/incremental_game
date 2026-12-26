// Monte la vidéo : coupe chaque prise au clap, la met à sa durée, les met bout à bout, pose le son et le logo, et vérifie que Roblox peut la prendre.
//   node tools/video/montage.mjs <dossier des prises> <sortie.mp4> [--son bande.wav] [--logo logo.png] [--titres] [--ciel]
// Prises : `<plan>.mp4` filmées par enregistrer.mjs, ou un dossier `<plan>/0000.jpg…` de la prévisualisation (12 images/s, ou --cadence n).
// `prises.json`, à côté, note ce que l'opérateur a dit de chacune : { "08": { "signal": 3.42 }, "13c": { "morceaux": [0.4, 6.1] } }, en secondes
// (un morceau [de, à, durée] passe ces secondes de prise en `durée` secondes de film : un accéléré, sans image inventée)
// après le clap ; "vise": [0.5, 0.45] : le milieu de l'image gardée par un resserrement, en parts de la prise. Sans lui : le plan commence juste après le clap. `--titres` écrit le numéro et le nom du plan, pour relire une animatique.
import { execFileSync, spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { ordre } from './sons.mjs';

const [prises, sortie, ...options] = process.argv.slice(2);
if (!sortie) throw new Error('usage : node tools/video/montage.mjs <prises> <sortie.mp4> [--son x.wav] [--logo x.png] [--titres] [--ciel] [--cadence n]');
const option = (nom) => (options.includes(nom) ? options[options.indexOf(nom) + 1] : undefined);
const notes = existsSync(join(prises, 'prises.json')) ? JSON.parse(readFileSync(join(prises, 'prises.json'), 'utf8')) : {};
const cadence = option('--cadence') ?? '12';
// `--plans dossier` : garde aussi chaque plan, coupé et cadré comme dans le film
const plansA = option('--plans');
const travail = join(prises, '_montage');
// Les reglages d'encodage de chaque morceau, puis du tout
const IMAGE = ['-r', '30', '-pix_fmt', 'yuv420p', '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '16'];
const LOGO = 2;

const ffmpeg = (args) => execFileSync('ffmpeg', ['-hide_banner', '-v', 'error', '-y', ...args], { stdio: ['ignore', 'inherit', 'inherit'] });
const sonde = (fichier, champs) => execFileSync('ffprobe', ['-v', 'error', '-select_streams', 'v', '-show_entries', champs, '-of', 'csv=p=0', fichier], { encoding: 'utf8' }).trim();

// Cette methode permet de trouver la fin du premier clap : l'image entiere est magenta, puis ne l'est plus. Rend 0 s'il n'y en a pas.
function finDuClap(fichier) {
	const { stdout } = spawnSync('ffmpeg', ['-v', 'error', '-t', '30', '-i', fichier, '-vf', 'fps=60,scale=1:1:flags=area,format=rgb24', '-f', 'rawvideo', '-'], { maxBuffer: 1 << 26 });
	let vu = false;
	for (let i = 0; i * 3 + 2 < stdout.length; i++) {
		const [r, v, b] = stdout.subarray(i * 3, i * 3 + 3), clap = r > 215 && b > 215 && v < 60;
		if (vu && !clap) return i / 60;
		vu ||= clap;
	}
	return 0;
}

// Cette methode permet d'echapper un texte pour le filtre drawtext.
const texte = (t) => t.replace(/\\/g, '\\\\').replace(/[:%]/g, (c) => `\\${c}`).replace(/'/g, '’');

const film = ordre(options.includes('--ciel'));
mkdirSync(travail, { recursive: true });
const morceaux = [];
for (const plan of film) {
	const dossier = join(prises, plan.id), fichier = `${dossier}.mp4`, estDessin = !existsSync(fichier);
	if (estDessin && !existsSync(dossier)) throw new Error(`Prise manquante : ${plan.id} (${plan.name})`);
	// Un plan resserre ne garde qu'une part des points de la prise : le dire, plutot que de livrer un plan mou
	if (!estDessin && plan.punch !== 1) {
		const haut = Math.round(sonde(fichier, 'stream=height').split(',')[0] / plan.punch);
		if (haut < 1080) console.log(`${plan.id} : resserré de ${plan.punch}, il reste ${haut} lignes sur 1080. Net à partir d'une prise de ${Math.ceil((1080 * plan.punch) / 2) * 2} lignes.`);
	}
	const note = notes[plan.id] ?? {}, clap = estDessin ? 0 : finDuClap(fichier);
	const departs = note.morceaux ?? [(note.signal ?? plan.before) - plan.before];
	departs.forEach((morceau, rang) => {
		const [depart, fin, voulue] = [morceau].flat(), duree = voulue ?? plan.seconds / departs.length, bout = join(travail, `${plan.id}-${rang}.mp4`);
		const filtres = [];
		// Une image dessinee est deja a la vitesse du film ; une prise est a celle du jeu
		const allure = voulue ? (fin - depart) / voulue : plan.speed;
		if (!estDessin && allure !== 1) filtres.push(`setpts=PTS/${allure}`);
		const [cx, cy] = note.vise ?? [0.5, 0.5];
		if (plan.punch !== 1) filtres.push(`crop=iw/${plan.punch}:ih/${plan.punch}:'min(max(iw*${cx}-ow/2,0),iw-ow)':'min(max(ih*${cy}-oh/2,0),ih-oh)'`);
		filtres.push(`scale=1920:1080:force_original_aspect_ratio=increase:flags=lanczos${estDessin ? '' : ':in_color_matrix=bt601:out_color_matrix=bt709'}`, 'crop=1920:1080', 'setsar=1', 'fps=30');
		if (options.includes('--titres')) filtres.push(`drawtext=fontfile='C\\:/Windows/Fonts/arial.ttf':text='${plan.id}  ${texte(plan.name)}':x=36:y=h-62:fontsize=30:fontcolor=white:box=1:boxcolor=black@0.55:boxborderw=12`);
		const entree = estDessin ? ['-framerate', cadence, '-i', join(dossier, '%04d.jpg')] : ['-ss', String(clap + depart), '-i', fichier];
		// La derniere image tient jusqu'au bout si la prise est un rien trop courte
		filtres.push('tpad=stop_mode=clone:stop_duration=1');
		ffmpeg([...entree, '-an', '-vf', filtres.join(','), '-frames:v', String(Math.round(duree * 30)), ...IMAGE, bout]);
		morceaux.push(bout);
	});
}

const liste = join(travail, 'liste.txt'), total = film.at(-1).debut + film.at(-1).seconds;
writeFileSync(liste, morceaux.map((m) => `file '${m.replaceAll('\\', '/').split('/').at(-1)}'`).join('\n'));
const son = option('--son'), logo = option('--logo');
const args = ['-f', 'concat', '-safe', '0', '-i', liste];
if (son) args.push('-i', son);
if (logo) {
	// Il arrive en 0,2 s : il se pose, il ne clignote pas
	args.push('-loop', '1', '-t', String(total), '-i', logo, '-filter_complex', `[${son ? 2 : 1}:v]format=rgba,fade=in:st=${total - LOGO}:d=0.2:alpha=1[l];[0:v][l]overlay=0:0:enable='gte(t,${total - LOGO})'[v]`, '-map', '[v]');
} else args.push('-map', '0:v');
if (son) args.push('-map', '1:a', '-c:a', 'aac', '-b:a', '192k');
ffmpeg([...args, '-t', String(total), ...IMAGE, '-movflags', '+faststart', sortie]);
if (plansA) {
	mkdirSync(plansA, { recursive: true });
	for (const plan of film) {
		if (!existsSync(join(prises, `${plan.id}.mp4`))) continue;
		const bouts = join(travail, `${plan.id}.txt`), combien = notes[plan.id]?.morceaux?.length ?? 1;
		writeFileSync(bouts, Array.from({ length: combien }, (_, rang) => `file '${plan.id}-${rang}.mp4'`).join('\n'));
		ffmpeg(['-f', 'concat', '-safe', '0', '-i', bouts, '-c', 'copy', join(plansA, `${plan.id}.mp4`)]);
	}
}
rmSync(travail, { recursive: true, force: true });

// Ce que Roblox demande : 60 s et 100 Mo au plus, 1920 x 1080 (docs/design/video.md dit d'ou viennent ces chiffres)
const [large, haut] = sonde(sortie, 'stream=width,height').split(',').map(Number), mega = statSync(sortie).size / 1e6;
const duree = Number(execFileSync('ffprobe', ['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', sortie], { encoding: 'utf8' }));
const defauts = [duree > 60 && 'plus de 60 s', mega > 100 && 'plus de 100 Mo', (large !== 1920 || haut !== 1080) && 'pas en 1920 x 1080'].filter(Boolean);
console.log(`${sortie} : ${duree.toFixed(1)} s, ${large} x ${haut}, ${mega.toFixed(1)} Mo. ${defauts.length ? `REFUSÉ : ${defauts.join(', ')}` : 'Dans les limites.'}`);
