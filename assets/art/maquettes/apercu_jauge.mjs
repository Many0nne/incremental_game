// Aperçu de la jauge du jeu, assemblée comme Roblox le fera (images de png/interface teintées par multiplication, découpe droite,
// bout posé sur la coupe). Usage : node assets/art/maquettes/apercu_jauge.mjs   (sortie : maquettes/apercu_jauge.png, dossier des briefs)
import { ouvrir, png, url, SORTIE } from './outils.mjs';
import { join } from 'node:path';
import { PROFIL } from '../src/hud.mjs';

const ENCRES = { rouge: '#ff4d5e', bleu: '#3080ff', jaune: '#ffb800' };
// Cette methode permet de teindre une image blanche et grise comme ImageColor3 : la couleur multipliée par l'image, dans sa silhouette.
const teinte = (nom, couleur, style) => `<div style="position:absolute;${style};background:${couleur};-webkit-mask:url('${png(nom)}') 0 0/100% 100%;"><img src="${png(nom)}" style="width:100%;height:100%;mix-blend-mode:multiply"></div>`;
const image = (nom, style) => `<img src="${png(nom)}" style="position:absolute;${style}">`;

// Cette methode permet de lire le haut et le bas de la traînée à une abscisse, comme le fera le jeu.
function profil(x) {
	for (let i = 1; i < PROFIL.length; i++) {
		const a = PROFIL[i - 1], b = PROFIL[i];
		if (x <= b[0] || i === PROFIL.length - 1) { const t = Math.max(0, Math.min(1, (x - a[0]) / (b[0] - a[0]))); return [a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t]; }
	}
}

function jauge(x, y, part, couleur) {
	const c = ENCRES[couleur], plein = part >= 1;
	const xu = 14 + part * 376, coupe = 8 + xu;
	let s = `<div style="position:absolute;left:${x}px;top:${y}px;width:440px;height:130px">` + image('interface/jauge_papier', 'left:0;top:0;width:440px;height:90px') + teinte('interface/jauge_crayon', c, 'left:0;top:0;width:440px;height:90px;opacity:.9');
	if (plein) s += teinte('interface/jauge_coulures', c, 'left:0;top:0;width:440px;height:130px');
	if (part > 0) {
		s += `<div style="position:absolute;left:0;top:0;width:${plein ? 440 : coupe}px;height:90px;overflow:hidden">` + teinte('interface/jauge_peinture', c, 'left:0;top:0;width:440px;height:90px') + image('interface/jauge_reflets', 'left:0;top:0;width:440px;height:90px') + `</div>`;
		if (!plein) {
			const [haut, bas] = profil(xu), h = bas - haut - 9;
			s += teinte('interface/jauge_bout', c, `left:${coupe - h * 0.3}px;top:${8 + haut + 4.5}px;width:${h * 2}px;height:${h}px`);
		}
	}
	if (plein) s += image('interface/eclat', 'left:330px;top:-22px;width:130px;height:80px;transform:rotate(10deg)') + `<div style="position:absolute;left:330px;top:-22px;width:130px;height:80px;transform:rotate(10deg);font:30px Jeu;color:#ff3355;-webkit-text-stroke:5px #17141f;paint-order:stroke;text-align:center;line-height:80px">FULL!</div>`;
	return s + `</div>`;
}

const fond = url(join(SORTIE, 'fonds', 'pc.png'));
const etats = [[0.6, 'bleu'], [0.25, 'jaune'], [0.85, 'rouge'], [0.04, 'bleu']].slice(0, Number(process.argv[2] || 4));
const html = `<!doctype html><html><body style="zoom:${process.argv[3] || 1};margin:0;width:1000px;height:560px;background:url('${fond}') -900px -10px/2560px 1440px">` +
	etats.map(([p, c], i) => jauge(30 + (i % 2) * 490, 40 + Math.floor(i / 2) * 170, p, c)).join('') +
	['interface/piece', 'interface/quetes', 'interface/scotch', 'interface/entoure', 'interface/jauge_bout'].map((n, i) => `<img src="${png(n)}" style="position:absolute;left:${470 + i * 100}px;top:470px;height:72px;background:${i >= 3 ? '#e0102f' : 'none'}">`).join('') + `</body></html>`;
const S = await ouvrir();
try { await S.photographier(html, 'apercu_jauge.png', 1000, 560); } finally { await S.fermer(); }
