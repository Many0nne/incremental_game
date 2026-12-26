// Enregistre la zone du jeu à 60 images par seconde, par la carte graphique, sans son, et dit si la prise est fluide.
//   node tools/video/enregistrer.mjs <prise.mp4> <secondes> <x,y,largeur,hauteur>     enregistre cette zone de l'ecran, puis juge
//   node tools/video/enregistrer.mjs --juger <prise.mp4>        juge une vidéo existante
// La zone est celle du jeu, sans les barres de Studio : F11 ne les enleve pas. Allumer le clap de l'operateur et relever le rectangle magenta. Jamais l'ecran entier.
// L'outil video du MCP Studio ne convient pas :
// ses fichiers annoncent 60 images par seconde et n'en ont qu'une vingtaine (docs/design/video.md).
import { execFileSync, spawnSync } from 'node:child_process';

// Une prise est bonne au-dessus de tant d'images différentes par seconde (le montage en montre 30), et sans arrêt plus long que tant de secondes. Mêmes seuils que tournage.luau
const ASSEZ = 40, ARRET = 0.09;

// Cette methode permet de trouver ce qui est filme entre les deux claps, en secondes : leur ecran magenta, fixe, compterait pour un arret. Sans clap, toute la
// video ; avec un seul, tout ce qui le suit.
function entreLesClaps(fichier, duree) {
	const { stdout } = spawnSync('ffmpeg', ['-v', 'error', '-i', fichier, '-vf', 'fps=60,scale=1:1:flags=area,format=rgb24', '-f', 'rawvideo', '-'], { maxBuffer: 1 << 26 });
	let debut = 0, dansLeClap = false, vu = false;
	for (let i = 0; i * 3 + 2 < stdout.length; i++) {
		const [r, v, b] = stdout.subarray(i * 3, i * 3 + 3), clap = r > 215 && b > 215 && v < 60;
		if (clap && vu && !dansLeClap) return [debut, i / 60];
		if (!clap && dansLeClap) [debut, vu] = [i / 60, true];
		dansLeClap = clap;
	}
	return [debut, duree];
}

// Cette methode permet de compter les images vraiment differentes d'une prise, et sa plus longue image figee, claps exclus.
function juger(fichier) {
	const duree = Number(execFileSync('ffprobe', ['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', fichier], { encoding: 'utf8' }));
	const { stderr } = spawnSync('ffmpeg', ['-hide_banner', '-i', fichier, '-vf', 'scale=480:-2,mpdecimate=hi=128:lo=64:frac=0.002,showinfo', '-fps_mode', 'passthrough', '-f', 'null', '-'], { encoding: 'utf8', maxBuffer: 1 << 28 });
	const [debut, fin] = entreLesClaps(fichier, duree), demi = 1 / 120;
	const temps = [...stderr.matchAll(/pts_time:([\d.]+)/g)].map((m) => Number(m[1])).filter((t) => t > debut - demi && t < fin - demi);
	// Une image figee jusqu'a la fin est un arret aussi
	const pire = [...temps, fin].reduce((m, t, i, tous) => (i ? Math.max(m, t - tous[i - 1]) : m), 0), rythme = temps.length / (fin - debut);
	const verdict = rythme >= ASSEZ && pire <= ARRET ? 'BONNE' : 'À REFAIRE';
	console.log(`${fichier} : ${(fin - debut).toFixed(1)} s filmées, ${rythme.toFixed(0)} images différentes par seconde, plus long arrêt ${(pire * 1000).toFixed(0)} ms : ${verdict}`);
}

const [un, deux, zone] = process.argv.slice(2);
if (un === '--juger' && deux) juger(deux);
else if (un && Number(deux) > 0 && /^\d+,\d+,\d+,\d+$/.test(zone ?? '')) {
	const [x, y, large, haut] = zone.split(',');
	// Capture, conversion et encodage restent sur la carte : en passant par le processeur, ce poste tombe de 55 à 40 images par seconde
	execFileSync('ffmpeg', ['-hide_banner', '-v', 'error', '-y', '-init_hw_device', 'd3d11va=dx', '-init_hw_device', 'qsv=qs@dx', '-filter_hw_device', 'dx',
		'-f', 'lavfi', '-i', `ddagrab=framerate=60:draw_mouse=0:offset_x=${x}:offset_y=${y}:video_size=${large}x${haut}`, '-t', deux, '-vf', 'hwmap=derive_device=qsv,format=qsv,vpp_qsv=format=nv12',
		'-c:v', 'h264_qsv', '-preset', 'veryfast', '-global_quality', '14',
		// La carte rend du BT.601 en plage reduite et l'annonce en pleine plage : sans cette etiquette, tout sort delave
		'-bsf:v', 'h264_metadata=video_full_range_flag=0:matrix_coefficients=6:colour_primaries=1:transfer_characteristics=1', un], { stdio: 'inherit' });
	juger(un);
} else throw new Error('usage : node tools/video/enregistrer.mjs <prise.mp4> <secondes> <x,y,largeur,hauteur>, ou --juger <prise.mp4>');
