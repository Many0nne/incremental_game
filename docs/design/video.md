# La vidéo de la page du jeu

25 décembre 2026, issue #175. « Blot et le dragon qui dort » : 37,5 s, 23 plans, tournés **dans le vrai jeu** avec une caméra de cinéma. **Tous tournés le 26 décembre 2026**, en deux séances (30 et 18 min de Studio).
Reste à la relire et à l'envoyer. Découpage : `tools/video/plans.luau`, seule source ; une durée ou un cadre se change là, la prévisualisation, le son, le tournage et le montage suivent.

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
| `cadre.ps1` | fait tenir le jeu dans tout l'écran, barres de Studio dehors, puis remet la fenêtre |
| `enregistrer.mjs` | enregistre l'écran à 60 images par seconde, et juge la prise |
| `sons.mjs`, `logo.mjs`, `montage.mjs` | la bande-son calculée, le nom du jeu, le film |

```bash
# Prévisualiser (1,3 s par image avec PREVIS_SAMPLES=1) ; les numéros à la fin : ces plans seuls
lune run tools/view.luau "$TMP/monde.json" 0,20,60 && lune run tools/video/previs.luau "$TMP/film.json" 12
blender -b --factory-startup --python tools/video/previs.py -- "$TMP/monde.json" "$TMP/previs" "$TMP/film.json" 14
node tools/video/sons.mjs "$TMP/bande.wav" && node tools/video/logo.mjs "$TMP/logo.png" "Scribble" "Simulator"
node tools/video/montage.mjs "$TMP/previs" "$TMP/animatique.mp4" --son "$TMP/bande.wav" --logo "$TMP/logo.png" --titres
```

## Tourner

1. Studio réservé (`-AcquireStudio`), puis `node tools/video/plateau.mjs on`, et lancer la partie. Qualité graphique de Studio à 3 (`settings().Rendering.QualityLevel`, côté Client ; la remettre après : 21).
   `cadre.ps1 -Titre 'jeu incr*' -PleinEcran`, allumer `PlayerGui.FilmClap`, `-Mesurer`, puis `-Agrandir 4,246,3,89` (ce que le jeu laisse de chaque côté) : il fait alors 1920 × 1080 pile, zone `0,0,1920,1080`.
   La pastille de menu de Roblox se cache depuis le MCP, côté Client : `CoreGui.TopBarApp.TopBarApp.Enabled = false`.
2. Lire `workspace:GetAttribute("FilmSays")` côté Client : « opérateur prêt ». Le plateau l'a installé.
3. **Peindre d'abord un crâne** (`first`, F tenue) : tant que le nouveau joueur n'a rien peint, une flèche rose le guide et Blot l'attend au dessin.
   Pour chaque plan : ses ordres `bench` (`ServerStorage.Bench:Invoke`, côté Serveur) et sa `prep`. Si `paint`, tenir F (`user_keyboard_input`, keyDown).
4. `node tools/video/enregistrer.mjs <prises>/05.mp4 12 306,250,1308,736` en arrière-plan, puis `workspace:SetAttribute("Film", "05")`. L'écran devient magenta : c'est le clap. Depuis le
   serveur, remettre `Film` à vide avant de redemander un plan. Un cadre se règle sans relancer la partie par `FilmTry` (voir `tournage.luau`).
5. Lire `workspace:GetAttribute("FilmSays")` : « 14 : bonne, signal 2.80, 60 images/s, pire image 18 ms », ou « à refaire » sous 40 images par seconde ou au-delà de 90 ms d'arrêt. Noter le signal dans `<prises>/prises.json`. Prise à refaire si l'enregistreur le dit.
6. À la fin, **toujours** : `Film` = « stop », qualité à 21, partie arrêtée, `node tools/video/plateau.mjs off`, `cadre.ps1 -Rendre`, `-ReleaseStudio`. Puis `montage.mjs` sur le dossier des prises.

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
- **L'écran du poste s'arrête à 1920 × 1080** : un plan resserré perd des lignes, et `montage.mjs` le dit (800 au 03, 771 au 14).
- `plateau.mjs` cherche sept textes exacts dans `src/` et s'arrête s'ils ont changé : corriger alors `RETOUCHES`. Ne jamais commiter avec le plateau en place.

- **F11 garde les barres de Studio** : le jeu n'a que 745 lignes sur 1080. Inutile de les replier : `cadre.ps1` agrandit la fenêtre au-delà de l'écran.
- **En 1080 lignes, le jeu sur place tient 61 images par seconde à la qualité 3**, 48 à 5, 41 à 10 (mesuré en enregistrant). Pendant les plans : 57 à 60 à la séance 2, 24 à 48 à la séance 1,
  une deuxième fenêtre Studio étant ouverte. C'est la cause probable, non mesurée : n'en garder qu'une.
- **Le jeu ramène la focale à 70° après chaque image** (`client/BoostView`) : toute focale serrée tremblait. Le plateau l'en empêche.
- **La prévisualisation dessinait le grand dessin en 36 studs, il en fait 62** : corrigé. Les cadres 05, 07, 13, 13c et 20 en tiennent compte.
- **Le joueur emmène la troupe à (4,6 ; 4,6) de lui**, premier de l'équipe d'abord (`Layout.followOffset`) : c'est lui qu'on place pour placer Blot. `rest` du banc d'essai l'y garde, à lécher son pinceau.
- **Une gomme ne se renvoie (`monster = false`) que joueur hors de la page** : le mettre en (0 ; 85) une demi-seconde, et redonner l'ordre.
- **Refaire la page (`big`) laisse à l'écran les griffonnages d'avant**, sur leur feuille blanche : relancer la partie avant un plan où ils gênent.
- **Un griffonnage vient couvrir le grand dessin dès trois zones finies** : `bare = true` l'en empêche sur la page en cours.
- **`big` ne change plus le dessin affiché une fois la page tournée** (cause non cherchée) : partie neuve pour revenir au dragon.
- **À huit, la troupe cache le décor** aux plans 15b à 18 : trois gribouillis, ou Blot seul. Les gros pots cachent aussi le joueur : palier 2.
- **Montrer le dessin au trait avant sa couleur** : coupés sur les derniers coups de pinceau, 16 à 18 montraient des décors déjà peints, et la promesse du jeu se perdait. Toute la montée (2,6 s) passe en 0,9 s :
  un morceau `[de, à, durée]` de `prises.json` accélère de vraies images, jamais plus de trois fois (3,3 au milieu du 13c).
- **Un décor fini disparaît, puis repousse en sautant**, 3 à 3,3 s après le premier coup de pinceau : garder le saut entier (0,5 s), ou couper avant.
- **Le grand dessin se lève avant d'être tout en couleurs à l'écran** : aucune prise ne le montre complet et couché.
- **Studio peut changer d'identifiant en cours de séance** (l'autre fenêtre fermée) : l'enregistrement parti à l'aveugle filme alors autre chose. Vérifier que l'opérateur répond avant d'enregistrer.
- **La gomme derrière la caméra passe devant l'objectif** pour rejoindre le joueur : la mettre de côté (10).
- **La troupe suit le joueur** : hors champ, il l'emmène. À huit, il y en a toujours un contre l'objectif ; à trois, le cadre respire.
- **Blot finit le premier crâne par la droite**, en (19 ; 42) : le joueur se place à gauche.
- **La page qui se tourne couvre le grand dessin 0,1 s après qu'il a disparu**, vue du sol : couper avant.
- **Les « ! » de quête se dessinent par-dessus un gribouillis** plus proche de la caméra.
- La prévisualisation garde les anciennes places des acteurs aux plans 01 à 14 : le tournage fait foi.

## Écarté

- **Film d'animation** avec les dessins du jeu : refusé par Roblox sur la page. Possible ailleurs (YouTube, TikTok) ; l'idée est gardée dans le brief.
- **Agrandir un dessin dans le jeu pour la caméra** : ce serait montrer autre chose que ce que voit un joueur.
- **Les sons du jeu** : ils sont prévus pour servir dans une expérience, pas dans un fichier vidéo ; ceux de la vidéo sont calculés par script.
