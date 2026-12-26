// Enregistre la zone du jeu à 60 images par seconde, par la carte graphique, sans son, et dit si la prise est fluide.
//   node tools/video/enregistrer.mjs <prise.mp4> <secondes> <x,y,largeur,hauteur>     enregistre cette zone de l'ecran, puis juge
//   node tools/video/enregistrer.mjs --juger <prise.mp4>        juge une vidéo existante
// La zone est celle du jeu, sans les barres de Studio : F11 ne les enleve pas. Allumer le clap de l'operateur et relever le rectangle magenta. Jamais l'ecran entier.
// L'outil video du MCP Studio ne convient pas :
// ses fichiers annoncent 60 images par seconde et n'en ont qu'une vingtaine (docs/design/video.md).
import { execFileSync, spawnSync } from 'node:child_process';

// Une prise est bonne au-dessus de tant d'images différentes par seconde (le montage en montre 30), et sans arrêt plus long que tant de secondes
const ASSEZ = 40, ARRET = 0.09;

// Cette methode permet de compter les images vraiment differentes d'une prise, et sa plus longue image figee.
function juger(fichier) {
	const duree = Number(execFileSync('ffprobe', ['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', fichier], { encoding: 'utf8' }));
	const { stderr } = spawnSync('ffmpeg', ['-hide_banner', '-i', fichier, '-vf', 'scale=480:-2,mpdecimate=hi=128:lo=64:frac=0.002,showinfo', '-fps_mode', 'passthrough', '-f', 'null', '-'], { encoding: 'utf8', maxBuffer: 1 << 28 });
	const temps = [...stderr.matchAll(/pts_time:([\d.]+)/g)].map((m) => Number(m[1]));
	const pire = temps.slice(1).reduce((m, t, i) => Math.max(m, t - temps[i]), 0), rythme = temps.length / duree;
	const verdict = rythme >= ASSEZ && pire <= ARRET ? 'BONNE' : 'À REFAIRE';
	console.log(`${fichier} : ${duree.toFixed(1)} s, ${rythme.toFixed(0)} images différentes par seconde, plus long arrêt ${(pire * 1000).toFixed(0)} ms : ${verdict}`);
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
