// Fabrique le nom du jeu à poser sur la fin de la vidéo : une image transparente de 1920 x 1080, à part du film, donc facile à refaire quand le jeu aura son nom.
// Usage : node tools/video/logo.mjs <sortie.png> [nom] [seconde ligne]   (« Scribble » « Simulator » par défaut ; un nom donné seul tient sur une ligne). Police du jeu (Fredoka One) prise dans l'installation de Roblox du poste.
import { execFileSync } from 'node:child_process';
import { existsSync, mkdtempSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const [sortie, ...noms] = process.argv.slice(2), [nom, dessous = ''] = noms.length ? noms : ['Scribble', 'Simulator'];
if (!sortie) throw new Error('usage : node tools/video/logo.mjs <sortie.png> [nom] [seconde ligne]');
const versions = join(process.env.LOCALAPPDATA ?? '', 'Roblox', 'Versions');
const police = (existsSync(versions) ? readdirSync(versions) : []).map((v) => join(versions, v, 'content', 'fonts', 'FredokaOne-Regular.ttf')).find(existsSync);
if (!police) throw new Error('Fredoka One introuvable : installer Roblox sur ce poste.');
const chrome = [process.env.CHROME_PATH, 'C:/Program Files/Google/Chrome/Application/chrome.exe', 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe'].filter(Boolean).find(existsSync);
if (!chrome) throw new Error('Chrome introuvable : définir CHROME_PATH.');

// Les trois encres du jeu (style.mjs), et le violet de Plume
const ENCRES = ['#ff3355', '#ffd60a', '#1f8fff', '#8f5bff'];
const PENCHE = [-5, 3, -2, 5, -4, 2, -3, 4];
// A deux lignes, plus petit : le grand dessin commence a 250 pixels du haut
const taille = Math.min(dessous ? 205 : 300, 2500 / nom.length), petite = Math.min(taille * 0.56, 1500 / Math.max(dessous.length, 1)), trait = dessous ? 20 : 26;
// Cette methode permet d'ecrire un mot en lettres de couleur, chacune un peu de travers ; `rang` : la premiere encre.
const ecrire = (mot, rang) => [...mot].map((l, i) => (l === ' ' ? '<i style="width:.3em"></i>' : `<b style="color:${ENCRES[(i + rang) % 4]};transform:rotate(${PENCHE[i % 8]}deg) translateY(${(i % 3) * 7 - 7}px)">${l}</b>`)).join('');
const lettres = ecrire(nom, 0), suite = ecrire(dessous, 1);
const page = `<meta charset="utf-8"><style>
@font-face { font-family: F; src: url("${pathToFileURL(police).href}"); }
/* En haut : le dernier dessin reste visible dessous, et le bas de l'image est couvert par le nombre de joueurs sur Roblox */
body { margin: 0; width: 1920px; height: 1080px; display: flex; justify-content: center; padding-top: ${dessous ? 14 : 70}px; box-sizing: border-box; }
main { position: relative; height: 0; right: ${taille * 0.4}px; filter: drop-shadow(0 10px 0 rgba(38,32,58,.35)); }
p { margin: 0; font: ${taille}px F; display: flex; }
b, i { display: inline-block; font-weight: 400; position: relative; -webkit-text-stroke: ${trait}px #26203a; paint-order: stroke fill; margin: 0 3px; }
/* Le bord blanc d'un autocollant : une couche à part, sous toutes les lettres, sinon il mord sur la voisine */
p.bord { position: absolute; inset: 0; z-index: -1; }
p.bord b { -webkit-text-stroke: ${trait * 2.3}px #fff; }
div { position: absolute; left: 50%; top: ${taille * 1.0}px; transform: translateX(-50%); }
div p { font-size: ${petite}px; }
div b { -webkit-text-stroke-width: ${trait * 0.8}px; }
div p.bord b { -webkit-text-stroke-width: ${trait * 1.9}px; }
img { position: absolute; width: ${taille * 1.25}px; right: ${-taille * 0.98}px; top: ${-taille * 0.02}px; }
</style><main><p class="bord">${lettres}</p><p>${lettres}</p>${dessous ? `<div><p class="bord">${suite}</p><p>${suite}</p></div>` : ''}<img src="${new URL('../../assets/art/png/gribouillis/blot_repos.png', import.meta.url).href}"></main>`;
const dossier = mkdtempSync(join(tmpdir(), 'gribouillis-logo-'));
try {
	const html = join(dossier, 'logo.html');
	writeFileSync(html, page);
	execFileSync(chrome, ['--headless=new', '--disable-gpu', '--hide-scrollbars', '--no-first-run', '--allow-file-access-from-files', `--user-data-dir=${join(dossier, 'profil')}`, '--default-background-color=00000000',
		'--force-device-scale-factor=1', '--window-size=1920,1080', '--virtual-time-budget=3000', `--screenshot=${resolve(sortie)}`, pathToFileURL(html).href], { stdio: 'ignore' });
} finally {
	rmSync(dossier, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 });
}
console.log(`${sortie} : « ${[nom, dessous].filter(Boolean).join(' ')} »`);
