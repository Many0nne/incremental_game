// Rendu des dessins de Gribouillis : ecrit les SVG (svg/), les PNG transparents (png/), manifest.json et planche.png.
// Usage : node assets/art/build.mjs [filtre...]   (filtre = morceau de nom, ex. « dragon » ; plusieurs possibles ; sans filtre : tout)
// Aucune dependance npm : Node 22+ et Chrome (ou Edge) pilote sans interface. Chemin force : variable CHROME_PATH.
import { spawn } from 'node:child_process';
import { mkdirSync, writeFileSync, existsSync, mkdtempSync, rmSync, readFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RACINE = dirname(fileURLToPath(import.meta.url));
const filtres = process.argv.slice(2);
const filtre = filtres[0] || '';

// Cette methode permet de trouver un navigateur Chromium installe, quel que soit le poste.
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

// Cette methode permet d'ouvrir une session de pilotage de Chrome (protocole DevTools) sur un onglet vierge.
// Elle rend une fonction d'envoi de commandes, une attente d'evenement et une fermeture propre.
async function ouvrir() {
	const profil = mkdtempSync(join(tmpdir(), 'gribouillis-art-'));
	const proc = spawn(navigateur(), ['--headless=new', '--remote-debugging-port=0', `--user-data-dir=${profil}`, '--disable-gpu',
		'--hide-scrollbars', '--force-device-scale-factor=1', '--no-first-run', '--allow-file-access-from-files', 'about:blank'], { stdio: ['ignore', 'ignore', 'pipe'] });
	const url = await new Promise((ok, ko) => {
		let tampon = '';
		const delai = setTimeout(() => ko(new Error('Chrome ne repond pas.')), 30000);
		proc.stderr.on('data', (b) => {
			tampon += b.toString();
			const m = tampon.match(/DevTools listening on (ws:\/\/\S+)/);
			if (m) { clearTimeout(delai); ok(m[1]); }
		});
		proc.on('exit', () => ko(new Error('Chrome s\'est arrete.')));
	});
	const ws = new WebSocket(url);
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
	const evenement = (methode) => new Promise((ok) => ecoutes.push({ methode, ok }));
	await cmd('Page.enable');
	await cmd('Emulation.setDefaultBackgroundColorOverride', { color: { r: 0, g: 0, b: 0, a: 0 } });
	const fermer = async () => {
		ws.close();
		proc.kill();
		await new Promise((ok) => setTimeout(ok, 400));
		try { rmSync(profil, { recursive: true, force: true }); } catch { /* profil temporaire verrouille : sans consequence */ }
	};
	return { cmd, evenement, fermer };
}

// Cette methode permet de photographier un fichier (SVG ou HTML) a la taille voulue, fond transparent, et de rendre le PNG.
async function photographier(S, fichier, W, H) {
	await S.cmd('Emulation.setDeviceMetricsOverride', { width: W, height: H, deviceScaleFactor: 1, mobile: false });
	const charge = S.evenement('Page.loadEventFired');
	await S.cmd('Page.navigate', { url: pathToFileURL(fichier).href });
	await charge;
	await S.cmd('Runtime.evaluate', { expression: 'new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r)))', awaitPromise: true });
	const { data } = await S.cmd('Page.captureScreenshot', { format: 'png', clip: { x: 0, y: 0, width: W, height: H, scale: 1 } });
	return data;
}

// Cette methode permet de mesurer la boite reellement dessinee d'un PNG (pixels non transparents), pour le manifeste.
async function boite(S, base64) {
	const expression = `(async () => {
		const bmp = await createImageBitmap(await (await fetch('data:image/png;base64,${base64}')).blob());
		const c = new OffscreenCanvas(bmp.width, bmp.height), x = c.getContext('2d');
		x.drawImage(bmp, 0, 0);
		const d = x.getImageData(0, 0, bmp.width, bmp.height).data;
		let x0 = bmp.width, y0 = bmp.height, x1 = -1, y1 = -1;
		for (let j = 0; j < bmp.height; j++) for (let i = 0; i < bmp.width; i++) if (d[(j * bmp.width + i) * 4 + 3] > 12) {
			if (i < x0) x0 = i; if (i > x1) x1 = i; if (j < y0) y0 = j; if (j > y1) y1 = j;
		}
		return JSON.stringify(x1 < 0 ? null : [x0, y0, x1 - x0 + 1, y1 - y0 + 1]);
	})()`;
	const { result } = await S.cmd('Runtime.evaluate', { expression, awaitPromise: true });
	return JSON.parse(result.value);
}

// les modules ajoutes apres coup restent en fin de liste : les identifiants internes des SVG deja livres ne bougent pas
const modules = ['gribouillis', 'dessins', 'dragon', 'decor', 'page', 'sket', 'collection', 'grands', 'dessins2', 'interface', 'collection2', 'boulettes', 'bords', 'personnages', 'lieux', 'ambiance', 'signes', 'envol', 'hud', 'atelier', 'porte', 'ville', 'fete', 'prehistoire', 'docks', 'objets', 'monstres', 'personnages2', 'dessins3', 'grands2', 'butin', 'ciel', 'tics', 'explorer', 'abysses_vivants', 'abysses', 'ciel_vivants', 'ciel_dessins', 'chateau', 'ciel_lieux', 'ciel_decor'];
const toutes = [];
for (const m of modules) {
	const chemin = join(RACINE, 'src', `${m}.mjs`);
	if (!existsSync(chemin)) continue;
	const mod = await import(pathToFileURL(chemin).href);
	toutes.push(...mod.images());
}
// filtre « planche » : ne refait que la planche contact a partir des PNG deja rendus ; « vues » : que les pages de vues/
const choisies = filtre === 'planche' || filtre === 'vues' ? [] : toutes.filter((i) => !filtre || filtres.some((m) => i.nom.includes(m) || i.groupe.includes(m)));

const S = await ouvrir();
try {
	const manifestePath = join(RACINE, 'manifest.json');
	const ancien = existsSync(manifestePath) ? JSON.parse(readFileSync(manifestePath, 'utf8')) : { images: {} };
	const manifeste = { note: 'Genere par build.mjs. boite = [x, y, largeur, hauteur] reellement dessines, en pixels de l\'image.', images: {} };
	for (const im of toutes) {
		const cle = `${im.groupe}/${im.nom}`;
		const info = { fichier: `png/${cle}.png`, px: [im.W, im.H], studs: im.studs, ...(im.meta || {}) };
		for (const k of ['famille', 'version', 'taille', 'couleur', 'effet', 'zone', 'pose', 'opaque']) if (im[k] !== undefined) info[k] = im[k];
		if (choisies.includes(im)) {
			mkdirSync(join(RACINE, 'svg', im.groupe), { recursive: true });
			mkdirSync(join(RACINE, 'png', im.groupe), { recursive: true });
			const svg = join(RACINE, 'svg', im.groupe, `${im.nom}.svg`);
			writeFileSync(svg, im.svg);
			const data = await photographier(S, svg, im.W, im.H);
			writeFileSync(join(RACINE, 'png', im.groupe, `${im.nom}.png`), Buffer.from(data, 'base64'));
			info.boite = await boite(S, data);
			console.log(`${cle}  ${im.W}x${im.H}  boite ${JSON.stringify(info.boite)}`);
		} else if (ancien.images[cle]) {
			info.boite = ancien.images[cle].boite;
		}
		manifeste.images[cle] = info;
	}
	writeFileSync(manifestePath, JSON.stringify(manifeste, null, '\t') + '\n');

	// planche contact : montee a partir des PNG livres, pour verifier ce qui part vraiment dans le jeu
	const { planche } = await import(pathToFileURL(join(RACINE, 'src', 'planche.mjs')).href);
	const P = planche(manifeste);
	writeFileSync(join(RACINE, 'planche.html'), P.html);
	const data = await photographier(S, join(RACINE, 'planche.html'), P.W, P.H);
	writeFileSync(join(RACINE, 'planche.png'), Buffer.from(data, 'base64'));
	console.log(`planche.png  ${P.W}x${P.H}`);
	// seconde planche : les vivants du monde ouvert (monstres, personnages des zones, dessins des nouvelles pages, butin)
	const vivants = (await import(pathToFileURL(join(RACINE, 'src', 'planche_vivants.mjs')).href)).planche(manifeste);
	writeFileSync(join(RACINE, 'planche_vivants.html'), vivants.html);
	writeFileSync(join(RACINE, 'planche_vivants.png'), Buffer.from(await photographier(S, join(RACINE, 'planche_vivants.html'), vivants.W, vivants.H), 'base64'));
	console.log(`planche_vivants.png  ${vivants.W}x${vivants.H}`);

	// planches par famille et vues d'ambiance des lieux (vues/) : celles que le filtre designe, toutes sans filtre
	const { vues } = await import(pathToFileURL(join(RACINE, 'src', 'vues.mjs')).href);
	mkdirSync(join(RACINE, 'vues'), { recursive: true });
	for (const V of vues(manifeste)) {
		if (filtre && filtre !== 'vues' && !filtres.some((m) => V.nom.includes(m) || V.mots.includes(m))) continue;
		const html = join(RACINE, 'vues', `${V.nom}.html`);
		writeFileSync(html, V.html);
		writeFileSync(join(RACINE, 'vues', `${V.nom}.png`), Buffer.from(await photographier(S, html, V.W, V.H), 'base64'));
		console.log(`vues/${V.nom}.png  ${V.W}x${V.H}`);
	}
} finally {
	await S.fermer();
}
