// Écrit src/server/TrialSave.luau, la sauvegarde du départ d'essai (server/TrialStart), d'après une partie de tools/depart.luau :
//   node tools/depart.mjs <fichier.jsonl> <graine> <atTwo|before>
// `atTwo` : à deux heures ; `before` : juste avant son 14e gribouillis. Puis `stylua src/server/TrialSave.luau`.
import fs from "node:fs";

const [path, seed, moment] = process.argv.slice(2);
const rows = fs.readFileSync(path, "utf8").split("\n").filter(Boolean).map((line) => JSON.parse(line));
const { at, save } = rows.find((row) => row.seed === Number(seed))[moment];

// Écrit une valeur en Luau ; les clés dans l'ordre, pour des différences lisibles
function write(value) {
	if (Array.isArray(value)) return `{ ${value.map(write).join(", ")} }`;
	if (value && typeof value === "object") {
		const keys = Object.keys(value).sort();
		return `{ ${keys.map((key) => `${/^[A-Za-z_]\w*$/.test(key) ? key : `["${key}"]`} = ${write(value[key])}`).join(", ")} }`;
	}
	return JSON.stringify(value);
}

const fields = Object.keys(save).sort().map((key) => `\t${key} = ${write(save[key])},`);
fs.writeFileSync(
	"src/server/TrialSave.luau",
	`-- Sauvegarde du départ d'essai (TrialStart), telle que le jeu l'a écrite après ${Math.round(at)} min : joueur moyen simulé, graine ${seed}. Ne pas la retoucher à la main :
-- \`lune run tools/depart.luau\`, puis \`node tools/depart.mjs\`.
return {
${fields.join("\n")}
}
`,
);
