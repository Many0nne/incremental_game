// Enregistre l'écran en 1920 x 1080 à 60 images par seconde, par la carte graphique, sans son, et dit si la prise est fluide.
//   node tools/video/enregistrer.mjs <prise.mp4> <secondes>     enregistre, puis juge
//   node tools/video/enregistrer.mjs --juger <prise.mp4>        juge une vidéo existante
// Studio doit être en plein écran (F11) et en Play : tout ce qui est à l'écran est filmé, le curseur en moins. L'outil vidéo du MCP Studio ne convient pas :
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

const [un, deux] = process.argv.slice(2);
if (un === '--juger' && deux) juger(deux);
else if (un && Number(deux) > 0) {
	// Capture, conversion et encodage restent sur la carte : en passant par le processeur, ce poste tombe de 55 à 40 images par seconde
	execFileSync('ffmpeg', ['-hide_banner', '-v', 'error', '-y', '-init_hw_device', 'd3d11va=dx', '-init_hw_device', 'qsv=qs@dx', '-filter_hw_device', 'dx',
		'-f', 'lavfi', '-i', 'ddagrab=framerate=60:draw_mouse=0', '-t', deux, '-vf', 'hwmap=derive_device=qsv,format=qsv,vpp_qsv=format=nv12',
		'-c:v', 'h264_qsv', '-preset', 'veryfast', '-global_quality', '16', un], { stdio: 'inherit' });
	juger(un);
} else throw new Error('usage : node tools/video/enregistrer.mjs <prise.mp4> <secondes>, ou --juger <prise.mp4>');
