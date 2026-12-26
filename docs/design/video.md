# La vidéo de la page du jeu

25 décembre 2026, issue #175. « Blot et le dragon qui dort » : 37,5 s, 23 plans, tournés **dans le vrai jeu** avec une caméra de cinéma. Étape 1 faite (histoire, caméra, outils, prévisualisation). **Deux plans
d'essai tournés le 26 décembre 2026, 03 et 14** ; le reste ne l'est pas. Découpage : `tools/video/plans.luau`, seule source ; une durée ou un cadre se change là, la prévisualisation, le son, le tournage et le montage suivent.

## Les règles de Roblox, et ce qu'elles interdisent

[Documentation](https://create.roblox.com/docs/production/publishing/thumbnails#videos), lue le 25 décembre 2026.

- **Une vraie vidéo de jeu, rien d'autre.** Film d'animation, images de synthèse, scène jouée exprès : refusés. Caméra libre et montage : permis « as long as they showcase real gameplay ».
- **3 envois par mois, un refus en consomme un**, et le motif est rarement donné. Une vidéo filmée en caméra libre a déjà été refusée faute de montrer la boucle du jeu
  ([exemple](https://devforum.roblox.com/t/video-thumbnail-under-review-for-weeks-possibly-stuck-in-moderation-queue/4753166)) : pas de plan de paysage seul.
- Ni voix, ni paroles, ni promesse, ni rien d'absent du jeu ; texte rare ; logo permis. Donc **ni cité du ciel ni château** tant qu'ils sont fermés.
- 60 s, 100 Mo, 1920 × 1080 au plus : lu sur le forum, **absent de la documentation**. Son coupé par défaut : l'histoire se comprend muette.

## Les outils (`tools/video/`)

| Fichier | Sert à |
|---|---|
| `plans.luau` | le découpage : durée, focale, trajet de la caméra et du joueur, signal attendu, partie à préparer |
| `camera.luau` | le calcul de la caméra, commun à la prévisualisation et au tournage ; testé (`tests/specs/Video.spec.luau`) |
| `previs.luau`, `previs.py` | la prévisualisation hors Studio, dans le vrai décor (`tools/view.luau`) |
| `plateau.mjs` | met `src/` dans l'état d'un vrai joueur le temps du tournage : ni ciel, ni panneaux TEST, plus le banc d'essai et l'avatar neutre (`acteur.luau`) ; l'enseigne de l'atelier dit « Player », pas le nom du compte |
| `tournage.luau`, `assembler.mjs` | l'opérateur, que le plateau assemble et pose dans `src/client/` |
| `enregistrer.mjs` | enregistre l'écran à 60 images par seconde, et juge la prise |
| `sons.mjs`, `logo.mjs`, `montage.mjs` | la bande-son calculée, le nom du jeu, le film |

```bash
# Prévisualiser (1,3 s par image avec PREVIS_SAMPLES=1) ; les numéros à la fin : ces plans seuls
lune run tools/view.luau "$TMP/monde.json" 0,20,60 && lune run tools/video/previs.luau "$TMP/film.json" 12
blender -b --factory-startup --python tools/video/previs.py -- "$TMP/monde.json" "$TMP/previs" "$TMP/film.json" 14
node tools/video/sons.mjs "$TMP/bande.wav" && node tools/video/logo.mjs "$TMP/logo.png" "Gribouillis"
node tools/video/montage.mjs "$TMP/previs" "$TMP/animatique.mp4" --son "$TMP/bande.wav" --logo "$TMP/logo.png" --titres
```

## Tourner

1. Studio réservé (`-AcquireStudio`), puis `node tools/video/plateau.mjs on`, et lancer la partie. Fenêtre en plein écran (F11), qualité graphique de Studio à 10
   (`settings().Rendering.QualityLevel`, côté Client ; la remettre après). Allumer `PlayerGui.FilmClap` et relever le rectangle magenta : la zone à enregistrer, à ramener en 16:9.
2. Lire `workspace:GetAttribute("FilmSays")` côté Client : « opérateur prêt ». Le plateau l'a installé.
3. Pour chaque plan : ses ordres `bench` (`ServerStorage.Bench:Invoke`, côté Serveur) et sa `prep`. Si `paint`, tenir F (`user_keyboard_input`, keyDown).
4. `node tools/video/enregistrer.mjs <prises>/05.mp4 12 306,250,1308,736` en arrière-plan, puis `workspace:SetAttribute("Film", "05")`. L'écran devient magenta : c'est le clap.
5. Lire `workspace:GetAttribute("FilmSays")` : « 14 : bonne, signal 2.80, 60 images/s, pire image 18 ms ». Noter le signal dans `<prises>/prises.json`. Prise à refaire si l'enregistreur le dit.
6. À la fin, **toujours** : `Film` = « stop », `node tools/video/plateau.mjs off`, `-ReleaseStudio`. Puis `montage.mjs` sur le dossier des prises.

Le jour où la cité du ciel ouvre : `plateau.mjs on --ciel`, plans 21 et 22, puis `--ciel` pour `sons.mjs` et `montage.mjs`.

## Pièges

- **Un dessin levé garde sa part d'écran** (`Framing.fit`) : approcher ou zoomer ne le grossit pas. Pour qu'il domine, un **grand angle tout près** : lui reste, les autres rapetissent. Puis on resserre au montage (`punch`).
- **Le grand crayon rapetisse à moins de 28 studs de l'œil** (`Framing.shrink`) : le filmer de plus loin, avec une focale serrée.
- **Le grand dessin se pose à 15 studs du joueur, du côté d'où il vient vu de la caméra** (`Framing.stage`) : un joueur trop près de son milieu l'envoie hors champ. Un test tient le plan 14.
- **Un autocollant ne se renverse que de 28° vers l'œil** (`Framing.standing`) : vu d'aplomb, on n'en voit que la tranche. Une vue « du ciel » reste donc à 60° environ.
- **Une gomme ne surgit jamais à moins de 16 studs du joueur**, et la moitié seulement de la troupe accourt : huit gribouillis pour en voir quatre.
- **Un décor se colorie en 8 coups, 3,6 s au moins**, par le joueur seul ; la troupe fait la fête à la fin. Le montage garde les derniers coups.
- **La vidéo du MCP Studio n'est pas fluide** : nos anciennes captures annoncent 60 images par seconde et en ont 19 (mesuré : 183 images en 9,7 s). D'où `enregistrer.mjs`. Capture et encodage restent sur la carte graphique : 55 images par
  seconde sur ce poste, bureau au repos, contre 40 en passant par le processeur. **Pas encore mesuré avec Studio en Play.**
- **L'ouverture** : le premier dessin d'un nouveau joueur est toujours un crâne, devant son atelier. `first = true` du banc d'essai le redonne. Les plans `home` glissent jusqu'à l'atelier du joueur.
- **Le versement part dès qu'on entre dans le rond** : donner l'encre avant, joueur dehors.
- **L'écran du poste s'arrête à 1920 × 1080** : un plan resserré perd des lignes, et `montage.mjs` le dit. Il faudrait filmer en 2880 × 1620 pour un resserrement de 1,5.
- `plateau.mjs` cherche quatre textes exacts dans `src/` et s'arrête s'ils ont changé : corriger alors `RETOUCHES`. Ne jamais commiter avec le plateau en place.

- **F11 garde les barres de Studio** : le jeu n'a que 745 lignes sur les 1080 du poste (mesuré). Les replier avant de tourner.
- **À la qualité 21, le jeu tombe à 27 images par seconde** pendant l'enregistrement ; à 10, il en tient 55 à 58 (mesuré, plans 03 et 14).
- **La troupe suit le joueur** : hors champ, il l'emmène. À huit, il y en a toujours un contre l'objectif ; à trois, le cadre respire.
- **Blot finit le premier crâne par la droite**, en (19 ; 42) : le joueur se place à gauche.
- **La page qui se tourne couvre le grand dessin 0,1 s après qu'il a disparu**, vue du sol : couper avant.
- **Les « ! » de quête se dessinent par-dessus un gribouillis** plus proche de la caméra.
- La prévisualisation garde les anciennes places des acteurs aux plans 03 et 14 : le tournage fait foi.

## Écarté

- **Film d'animation** avec les dessins du jeu : refusé par Roblox sur la page. Possible ailleurs (YouTube, TikTok) ; l'idée est gardée dans le brief.
- **Agrandir un dessin dans le jeu pour la caméra** : ce serait montrer autre chose que ce que voit un joueur.
- **Les sons du jeu** : ils sont prévus pour servir dans une expérience, pas dans un fichier vidéo ; ceux de la vidéo sont calculés par script.
