// Outils des maquettes d'interface : pilotage de Chrome sans interface, chemins, police du jeu.
// Les maquettes ne sont pas des images du jeu : rien ici n'entre dans png/ ni dans manifest.json.
import { spawn } from 'node:child_process';
import { existsSync, mkdtempSync, rmSync, readdirSync, mkdirSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

export const ICI = dirname(fileURLToPath(import.meta.url));
export const ART = resolve(ICI, '..');
export const url = (chemin) => pathToFileURL(chemin).href;
export const png = (cle) => url(join(ART, 'png', `${cle}.png`));

// Cette methode permet de retrouver le dossier des briefs (captures du jeu, hors depot) depuis un worktree ou le checkout principal.
export function briefs() {
	if (process.env.BRIEFS) return process.env.BRIEFS;
	let d = ICI;
	for (let i = 0; i < 8; i++) {
		for (const c of [join(d, '.briefs'), join(d, 'worktrees', '.briefs')]) if (existsSync(c)) return c;
		d = dirname(d);
	}
	throw new Error('Dossier .briefs introuvable : definir BRIEFS.');
}
export const SORTIE = join(briefs(), 'retours-1', 'maquettes');
export const TRAVAIL = join(SORTIE, 'html');
mkdirSync(TRAVAIL, { recursive: true });

// Cette methode permet de trouver la police du jeu (Fredoka One) dans l'installation de Roblox, faute de quoi le navigateur
// prend une police ronde du poste.
export function police() {
	const versions = join(process.env.LOCALAPPDATA || '', 'Roblox', 'Versions');
	if (existsSync(versions)) {
		for (const v of readdirSync(versions)) {
			const f = join(versions, v, 'content', 'fonts', 'FredokaOne-Regular.ttf');
			if (existsSync(f)) return `@font-face{font-family:"Jeu";src:url("${url(f)}")}`;
		}
	}
	console.warn('Fredoka One introuvable : police de secours.');
	return '@font-face{font-family:"Jeu";src:local("Fredoka One"),local("Fredoka"),local("Arial Rounded MT Bold")}';
}

function navigateur() {
	const candidats = [
		process.env.CHROME_PATH,
		'C:/Program Files/Google/Chrome/Application/chrome.exe',
		'C:/Program Files (x86)/Google/Chrome/Application/chrome.exe',
		'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
		'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
		'/usr/bin/google-chrome', '/usr/bin/chromium', '/usr/bin/chromium-browser',
	].filter(Boolean);
	const trouve = candidats.find((c) => existsSync(c));
	if (!trouve) throw new Error('Chrome introuvable : definir CHROME_PATH.');
	return trouve;
}

// Cette methode permet d'ouvrir une session de pilotage de Chrome (meme protocole que build.mjs) et de rendre une fonction
// qui photographie une page HTML a la taille voulue, une fois images et police chargees.
export async function ouvrir() {
	const profil = mkdtempSync(join(tmpdir(), 'gribouillis-maquettes-'));
	const proc = spawn(navigateur(), ['--headless=new', '--remote-debugging-port=0', `--user-data-dir=${profil}`, '--disable-gpu',
		'--hide-scrollbars', '--force-device-scale-factor=1', '--no-first-run', '--allow-file-access-from-files', 'about:blank'], { stdio: ['ignore', 'ignore', 'pipe'] });
	const adresse = await new Promise((ok, ko) => {
		let tampon = '';
		const delai = setTimeout(() => ko(new Error('Chrome ne repond pas.')), 30000);
		proc.stderr.on('data', (b) => {
			tampon += b.toString();
			const m = tampon.match(/DevTools listening on (ws:\/\/\S+)/);
			if (m) { clearTimeout(delai); ok(m[1]); }
		});
		proc.on('exit', () => ko(new Error('Chrome s\'est arrete.')));
	});
	const ws = new WebSocket(adresse);
	await new Promise((ok, ko) => { ws.onopen = ok; ws.onerror = ko; });
	let n = 0;
	const attentes = new Map(), ecoutes = [];
	ws.onmessage = (ev) => {
		const m = JSON.parse(ev.data);
		if (m.id && attentes.has(m.id)) {
			const { ok, ko } = attentes.get(m.id);
			attentes.delete(m.id);
			m.error ? ko(new Error(m.error.message)) : ok(m.result);
		} else if (m.method) {
			for (let i = ecoutes.length - 1; i >= 0; i--) if (ecoutes[i].methode === m.method) { ecoutes[i].ok(m.params); ecoutes.splice(i, 1); }
		}
	};
	const brut = (method, params = {}, sessionId) => new Promise((ok, ko) => {
		const id = ++n;
		attentes.set(id, { ok, ko });
		ws.send(JSON.stringify({ id, method, params, sessionId }));
	});
	const { targetId } = await brut('Target.createTarget', { url: 'about:blank' });
	const { sessionId } = await brut('Target.attachToTarget', { targetId, flatten: true });
	const cmd = (method, params) => brut(method, params, sessionId);
	await cmd('Page.enable');
	const photographier = async (html, sortie, W, H, echelle = 1) => {
		const fichier = join(TRAVAIL, sortie.replace(/[\\/]/g, '_').replace(/\.png$/, '.html'));
		writeFileSync(fichier, html);
		await cmd('Emulation.setDeviceMetricsOverride', { width: W, height: H, deviceScaleFactor: echelle, mobile: false });
		const charge = new Promise((ok) => ecoutes.push({ methode: 'Page.loadEventFired', ok }));
		await cmd('Page.navigate', { url: url(fichier) });
		await charge;
		await cmd('Runtime.evaluate', {
			expression: `(async () => { await document.fonts.ready; await Promise.all([...document.images].map((i) => i.decode().catch(() => 0)));
				if (window.pret) await window.pret; await new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r))); })()`, awaitPromise: true,
		});
		const { data } = await cmd('Page.captureScreenshot', { format: 'png', clip: { x: 0, y: 0, width: W, height: H, scale: 1 } });
		const cible = join(SORTIE, sortie);
		mkdirSync(dirname(cible), { recursive: true });
		writeFileSync(cible, Buffer.from(data, 'base64'));
		console.log(`${sortie}  ${W * echelle}x${H * echelle}`);
		return cible;
	};
	const fermer = async () => {
		ws.close();
		proc.kill();
		await new Promise((ok) => setTimeout(ok, 400));
		try { rmSync(profil, { recursive: true, force: true }); } catch { /* profil temporaire verrouille : sans consequence */ }
	};
	return { photographier, fermer };
}
