// Fabrique toute la bande-son de la vidéo : la musique et les bruitages, calculés ici, sans aucun fichier audio ni service. Rien à créditer, libre partout.
// Usage : node tools/video/sons.mjs <sortie.wav> [--ciel]   Calé sur le découpage (plans.luau) : une durée qui change, et le son suit. 120 à la minute, un
// temps toutes les 0,5 s : les coupes tombent sur les temps, sauf l'entrée du plan 04.
import { execFileSync } from 'node:child_process';
import { writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const HZ = 44100, TEMPS = 0.5;
const plans = JSON.parse(execFileSync('lune', ['run', fileURLToPath(new URL('./liste.luau', import.meta.url))], { encoding: 'utf8' }));

// Cette methode permet de ranger les plans dans l'ordre du montage, avec l'instant ou chacun commence ; la seconde fin se glisse avant le dernier.
export function ordre(avecCiel) {
	const base = plans.filter((p) => !p.later), suite = plans.filter((p) => p.later);
	const rang = avecCiel ? [...base.slice(0, -1), ...suite, base.at(-1)] : base;
	let debut = 0;
	return rang.map((p) => ({ ...p, debut: (debut += p.seconds) - p.seconds }));
}

const lancé = process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1];
if (lancé) {
	const film = ordre(process.argv.includes('--ciel'));
	const total = film.at(-1).debut + film.at(-1).seconds;
	const piste = new Float32Array(Math.ceil((total + 0.4) * HZ));
	const debut = Object.fromEntries(film.map((p) => [p.id, p.debut]));

	let graine = 7;
	const hasard = () => ((graine = (graine * 16807) % 2147483647) / 2147483647) * 2 - 1;
	const note = (n) => 440 * 2 ** ((n - 69) / 12);

	// Cette methode permet d'ajouter un son : `f(t, i)` donne l'onde a `t` secondes de son debut.
	const poser = (quand, duree, volume, f) => {
		const depart = Math.round(quand * HZ), n = Math.round(duree * HZ);
		for (let i = 0; i < n && depart + i < piste.length; i++) if (depart + i >= 0) piste[depart + i] += volume * f(i / HZ, i) * Math.min(1, (n - i) / 200);
	};
	// Cette methode permet de filtrer un bruit autour d'une frequence qui peut glisser.
	const souffle = (freq, resserre = 4) => {
		let bas = 0, bande = 0;
		return (t) => {
			const k = 2 * Math.sin((Math.PI * Math.min(freq(t), 9000)) / HZ);
			bas += k * bande;
			bande += k * (hasard() - bas - bande / resserre);
			return bande;
		};
	};
	// Cette methode permet de pincer une corde (Karplus-Strong), le timbre d'un ukulele.
	const corde = (quand, n, volume = 0.3, duree = 0.9) => {
		const L = Math.round(HZ / note(n)), boucle = Float32Array.from({ length: L }, hasard);
		let avant = 0;
		poser(quand, duree, volume, (t, i) => {
			const v = boucle[i % L];
			boucle[i % L] = (v + avant) * 0.4965;
			return (avant = v);
		});
	};
	const lame = (quand, n, volume = 0.16) => poser(quand, 0.5, volume, (t) => Math.sin(2 * Math.PI * note(n) * t) * Math.exp(-t * 9) + 0.35 * Math.sin(8 * Math.PI * note(n) * t) * Math.exp(-t * 26));
	const basse = (quand, n, volume = 0.26, duree = 0.42) => poser(quand, duree, volume, (t) => Math.tanh(2 * Math.sin(2 * Math.PI * note(n) * t)) * Math.exp(-t * 4) * 0.8);
	const caisse = (quand, volume = 0.5) => poser(quand, 0.22, volume, (t) => Math.sin(2 * Math.PI * (48 * t + 5.2 * (1 - Math.exp(-t * 32)))) * Math.exp(-t * 15));
	const claque = (quand, volume = 0.2) => { const s = souffle(() => 1900, 2); poser(quand, 0.16, volume, (t) => s(t) * Math.exp(-t * 26)); };
	const grelot = (quand, volume = 0.05) => { const s = souffle(() => 7800, 2); poser(quand, 0.05, volume, (t) => s(t) * Math.exp(-t * 70)); };

	// ---- bruitages ----
	const pop = (quand, haut = 1, volume = 0.4) => poser(quand, 0.13, volume, (t) => Math.sin(2 * Math.PI * haut * (330 * t + 2600 * t * t)) * Math.exp(-t * 24));
	const gicle = (quand, volume = 0.3) => {
		const s = souffle((t) => 2600 - 4200 * t, 1.4);
		poser(quand, 0.4, volume, (t) => s(t) * Math.exp(-t * 11));
		for (let i = 0; i < 6; i++) pop(quand + 0.05 + i * 0.055, 1 + 0.5 * Math.abs(hasard()), volume * 0.3);
	};
	const mine = (quand, duree) => { const s = souffle(() => 3300, 3); poser(quand, duree, 0.16, (t) => s(t) * Math.abs(Math.sin(t * 17)) ** 0.6); };
	const pinceau = (quand, volume = 0.12) => { const s = souffle((t) => 900 + 2600 * t, 2); poser(quand, 0.32, volume, (t) => s(t) * Math.sin((Math.PI * t) / 0.32)); };
	const leche = (quand) => { const s = souffle((t) => 500 + 2400 * t, 7); poser(quand, 0.42, 0.2, (t) => s(t) * Math.sin((Math.PI * t) / 0.42) * (0.6 + 0.4 * Math.sin(t * 95))); };
	const vent = (quand, duree, de, vers, volume) => { const s = souffle((t) => de + ((vers - de) * t) / duree, 1.6); poser(quand, duree, volume, (t) => s(t) * Math.sin((Math.PI * t) / duree) ** 1.4); };
	const grogne = (quand, duree, volume = 0.3) => poser(quand, duree, volume, (t) => Math.tanh(3 * Math.sin(2 * Math.PI * 82 * t + 5 * Math.sin(2 * Math.PI * 27 * t))) * Math.sin((Math.PI * t) / duree) ** 0.7 * (0.7 + 0.3 * Math.sin(t * 60)));
	const choc = (quand, volume = 0.6) => { caisse(quand, volume); const s = souffle(() => 700, 1); poser(quand, 0.2, volume * 0.5, (t) => s(t) * Math.exp(-t * 24)); };
	const piece = (quand, volume = 0.13) => [88, 93].forEach((n, i) => poser(quand + i * 0.06, 0.4, volume, (t) => Math.sin(2 * Math.PI * note(n) * t) * Math.exp(-t * 10)));
	const montee = (quand, duree, volume = 0.13) => poser(quand, duree, volume, (t) => Math.sin(2 * Math.PI * (330 * t + (420 / duree) * t * t)) * (t / duree) * (0.75 + 0.25 * Math.sin(t * 70)));

	// ---- musique : do, la mineur, fa, sol ----
	const ACCORDS = [[60, 64, 67, 72], [57, 60, 64, 69], [53, 57, 60, 65], [55, 59, 62, 67]];
	const AIR = [76, 79, 81, 79, 76, 74, 72, 74, 76, 76, 79, 84, 83, 79, 74, 79];
	// Cette methode permet de jouer la musique pendant un plan ; `force` : 1 les cordes seules, 2 avec la basse, 3 tout le monde ; `ton` : demi-tons au-dessus.
	const jouer = (id, force, ton = 0, depuis = 0, jusque = Infinity) => {
		const plan = film.find((p) => p.id === id);
		// Un plan peut commencer entre deux temps (04) : la musique, elle, reste sur les temps
		const pas = TEMPS / 2, avance = Math.ceil((plan.debut + depuis) / pas - 1e-6) * pas - plan.debut;
		for (let t = avance; t < Math.min(plan.seconds, jusque) - 1e-6; t += pas) {
			const quand = plan.debut + t, demi = Math.round(quand / (TEMPS / 2)), accord = ACCORDS[Math.floor(demi / 8) % 4];
			const surTemps = demi % 2 === 0;
			corde(quand, accord[[0, 2, 1, 3][demi % 4]] + ton, force === 1 ? 0.24 : 0.2);
			if (surTemps) corde(quand + 0.012, accord[2] + ton, 0.13);
			if (force >= 2 && surTemps) { basse(quand, accord[0] - 24 + ton); grelot(quand + TEMPS / 2, 0.06); }
			if (force >= 3) {
				if (demi % 4 === 0) caisse(quand);
				if (demi % 4 === 2) claque(quand);
				grelot(quand);
				if (surTemps) lame(quand, AIR[(demi / 2) % AIR.length] + ton);
			}
		}
	};

	const d = debut;
	mine(d['01'] + 0.16, 0.95); choc(d['01'] + 0.14, 0.35); [0.5, 1].forEach((t, i) => corde(d['01'] + t, [67, 71][i], 0.2));
	pinceau(d['02'] + 0.25); pinceau(d['02'] + 0.62); montee(d['02'] + 0.25, 0.75);
	pop(d['03'] + 0.1, 0.9, 0.5); vent(d['03'] + 0.08, 0.35, 500, 2400, 0.25); pop(d['03'] + 0.8, 1.5, 0.5); gicle(d['03'] + 0.8);
	leche(d['04'] + 0.45); leche(d['04'] + 1.05); jouer('04', 1);
	vent(d['05'] + 0.9, 2, 200, 900, 0.32); [0, 0.5, 1, 1.5, 2, 2.5].forEach((t, i) => { corde(d['05'] + t, 48 + [0, 4, 7, 12, 16, 19][i], 0.26, 1.6); basse(d['05'] + t, 36, 0.1 + i * 0.03); });
	jouer('06', 3); jouer('07', 2); [0.2, 0.65, 1.1, 1.55, 2].forEach((t) => pinceau(d['06'] + t, 0.09)); [0.2, 0.65, 1.1].forEach((t) => pinceau(d['07'] + t, 0.06));
	// La gomme : la musique s'arrete net
	vent(d['08'] + 0.22, 0.6, 1800, 300, 0.35); choc(d['08'] + 0.25, 0.4); grogne(d['08'] + 0.95, 0.55, 0.34);
	for (let i = 0; i < 9; i++) caisse(d['09'] + (0.9 * i) / 9, 0.12 + i * 0.03);
	montee(d['09'], 0.9, 0.1); vent(d['09'] + 0.75, 0.3, 600, 2600, 0.25); choc(d['09'] + 0.95, 0.75);
	for (let i = 0; i < 16; i++) claque(d['10'] + i * 0.125, 0.05 + i * 0.011);
	jouer('10', 2, 0, 1); [0.05, 0.3, 0.55, 0.8].forEach((t, i) => pop(d['10'] + t, 0.8 + i * 0.12, 0.2)); vent(d['10'] + 1.3, 0.7, 300, 1600, 0.3);
	jouer('11', 3); [0, 0.5, 0.75, 1, 1.25].forEach((t) => choc(d['11'] + t + 0.04, 0.35)); gicle(d['11'] + 0.5, 0.15); gicle(d['11'] + 1, 0.15);
	pop(d['12'] + 0.25, 0.6, 0.6); gicle(d['12'] + 0.25, 0.32); [0.45, 0.6, 0.75].forEach((t) => piece(d['12'] + t));
	['13', '13b', '13c'].forEach((id) => jouer(id, 3));
	[d['13'], d['13c'], d['13c'] + 0.5].forEach((t) => { montee(t + 0.1, 0.6, 0.07); pinceau(t + 0.1, 0.1); pinceau(t + 0.45, 0.1); });
	choc(d['13b'] + 0.32, 0.4); gicle(d['13b'] + 0.32, 0.18);
	// Le dragon : silence, un souffle, puis le chien mouille, au ralenti
	choc(d['14'], 0.6); vent(d['14'] + 0.1, 0.7, 150, 1100, 0.4);
	{ const s = souffle(() => 1300, 1.5); poser(d['14'] + 0.82, 2.1, 0.34, (t) => s(t) * Math.abs(Math.sin(t * 19)) * Math.sin((Math.PI * t) / 2.1)); }
	grogne(d['14'] + 0.9, 1.7, 0.16); [1.14, 1.66, 2.18].forEach((t) => gicle(d['14'] + t, 0.16));
	// Il éclate à la coupe : on l'entend sur la page qui se tourne
	choc(d['15'], 0.8); gicle(d['15'], 0.4);
	vent(d['15'] + 0.1, 1.35, 250, 2600, 0.6); [60, 64, 67, 72].forEach((n) => corde(d['15'], n, 0.2, 1.5));
	// Le versement : l'encre qui coule, l'or qui tinte, puis la cuve avale
	{ const s = souffle((t) => 700 + 900 * t, 5); poser(d['15b'] + 0.1, 1.1, 0.2, (t) => s(t) * (0.6 + 0.4 * Math.sin(t * 80))); }
	jouer('15b', 2); [0.25, 0.45, 0.65, 0.85, 1.05].forEach((t) => piece(d['15b'] + t, 0.08)); pop(d['15b'] + 1.2, 0.5, 0.55); [1.2, 1.28, 1.36].forEach((t) => piece(d['15b'] + t, 0.14));
	['16', '17', '18', '19'].forEach((id, i) => {
		const enVille = id !== '19', rend = !enVille ? 0.75 : id === '18' ? 1.1 : 1;
		jouer(id, 3, 2); montee(d[id], rend - 0.03, 0.1);
		// La couleur monte : un pinceau et une note de plus en plus haute a chaque pas
		if (enVille) [0, 0.25, 0.5, 0.75].forEach((t, pas) => { pinceau(d[id] + t + 0.05, 0.07); lame(d[id] + t, [60, 64, 67, 72][pas] + 12 + [2, 4, 7][i], 0.14); }); 
		// Le dessin est plein, et saute en l'air ; au 19, le joueur retombe
		const quand = d[id] + rend; pop(quand, 1 + i * 0.12, 0.35); gicle(quand, 0.18);
		[60, 64, 67].forEach((n) => { corde(d[id], n + [2, 4, 7, 9][i], 0.2); if (enVille) corde(quand, n + [2, 4, 7][i] + 12, 0.22, 0.6); });
	});
	if (d['21'] !== undefined) {
		vent(d['21'], 1.9, 200, 1200, 0.35); [60, 64, 67, 71, 74].forEach((n, i) => lame(d['21'] + i * 0.35, n, 0.18));
		[0.4, 0.9].forEach((t) => pop(d['22'] + t, 0.7, 0.25)); [60, 64, 67, 72, 76].forEach((n) => corde(d['22'] + 1.3, n + 2, 0.22, 1.7)); gicle(d['22'] + 1.4); gicle(d['22'] + 1.8);
	}
	jouer('20', 1, 0, 0, 2); leche(d['20'] + 0.35); leche(d['20'] + 0.95); vent(d['20'] + 0.9, 1.7, 200, 800, 0.22);
	// Le nom se pose, puis un dernier coup de langue
	choc(d['20'] + 2, 0.45); jouer('20', 3, 0, 2, 3.5); [60, 64, 67, 72].forEach((n) => corde(d['20'] + 3.5, n, 0.24, 0.9)); leche(d['20'] + 3.3);

	// Un seul niveau pour tout : aucun echantillon ne sature
	const fort = piste.reduce((m, v) => Math.max(m, Math.abs(v)), 0);
	const wav = Buffer.alloc(44 + piste.length * 2);
	wav.write('RIFF', 0); wav.writeUInt32LE(36 + piste.length * 2, 4); wav.write('WAVEfmt ', 8); wav.writeUInt32LE(16, 16); wav.writeUInt16LE(1, 20); wav.writeUInt16LE(1, 22);
	wav.writeUInt32LE(HZ, 24); wav.writeUInt32LE(HZ * 2, 28); wav.writeUInt16LE(2, 32); wav.writeUInt16LE(16, 34); wav.write('data', 36); wav.writeUInt32LE(piste.length * 2, 40);
	piste.forEach((v, i) => wav.writeInt16LE(Math.round(Math.tanh((v / fort) * 1.6) * 30000), 44 + i * 2));
	writeFileSync(process.argv[2], wav);
	console.log(`${process.argv[2]} : ${total} s, ${film.length} plans`);
}
