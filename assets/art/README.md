# Dessins du Terrain vague

Les images 2D de la première zone : street art dans un cahier d'ado. Trait à la main au crayon de couleur, remplissage en
couleurs vives cerné d'encre noire, décor en papier blanc. Tout est visible d'un coup dans `planche.png`.

Rien n'a été importé dans Studio : tailles en studs, lisibilité sur téléphone et poids mémoire sont **non mesurés en jeu**.

## Fabriquer les images

```bash
node assets/art/build.mjs            # tout : svg/, png/, manifest.json, planche.png
node assets/art/build.mjs dragon     # seulement les images dont le nom ou le groupe contient « dragon »
node assets/art/build.mjs planche    # seulement la planche, à partir des PNG déjà rendus
```

Il faut Node 22 ou plus et Chrome ou Edge (chemin forcé par la variable `CHROME_PATH`). Aucune dépendance npm.

- `src/*.mjs` : **la source**. Les formes y sont écrites à la main, pièce par pièce. Pour retoucher un dessin, c'est ici.
- `svg/` : un SVG autonome par image, **généré** (ouvrable dans un navigateur ou Inkscape). Une retouche faite dans
  `svg/` est écrasée au rendu suivant.
- `png/` : les images du jeu, fond transparent, 1024 px au plus. `manifest.json` les décrit (voir plus bas).
- `planche.html` et `planche.png` : planche contact générée à partir des PNG.
- `ids.json` n'appartient pas à ce dossier de dessins : il est tenu par le prototype.

## Superposition

- **Trait et rempli** d'un même dessin ont la même taille d'image et le même cadrage : on les empile sans calcul. Le
  rempli recouvre entièrement le trait (son contour noir est plus large que la mine). Pour faire monter la peinture,
  dévoiler le rempli de bas en haut par-dessus le trait.
- **Dragon** : `dragon_trait` et les 10 `dragon_zone_NN` sont tous en 1024 × 512, au même cadrage. Empiler les zones
  peintes par-dessus le trait, dans n'importe quel ordre : elles ne se chevauchent pas. Les 10 zones empilées donnent
  `dragon_rempli`, qui ne sert que de référence.
- **Gribouillis** : les deux poses d'un personnage ont le même cadrage. Le sol est le bas de l'image, le personnage est
  centré en largeur : ancrer l'image par le milieu de son bord bas.

## Gribouillis (`png/gribouillis/`, 512 × 512)

Autocollants à bord blanc, toujours face caméra. Taille conseillée : **3,4 studs** de côté pour l'image.

| Nom | Rôle | `_repos` (le tic) | `_peinture` |
|---|---|---|---|
| `blot` | Peintre | lèche son pinceau | peint au sol, sourire de requin |
| `zippy` | Supporter | court, mégaphone brandi | saute et crie dans le mégaphone |
| `grumpf` | Bagarreur | boxe le vide | écrase un gant plein de peinture |
| `plume` | Porteur | casque sur les oreilles, s'emmêle les bottes, renverse un seau | porte ses deux seaux pleins |

Zippy est en l'air dans `zippy_peinture` (c'est un saut) : ses pieds ne touchent pas le bas de l'image, le sol reste le bas.

## Dessins de page (`png/page/`)

Chaque dessin existe en `_trait` et `_rempli`. La couleur est celle du crayon du contour.

| Nom | Image | Studs conseillés | Couleur | Effet |
|---|---|---|---|---|
| `crane` (crâne à crête) | 384 × 384 | 6 × 6 | rouge | |
| `bombe` (bombe de peinture vivante) | 384 × 384 | 6 × 6 | jaune | pluie de peinture autour |
| `oeil` (œil volant) | 384 × 384 | 6 × 6 | bleu | |
| `skate` | 512 × 512 | 8 × 8 | rouge | |
| `boombox` | 512 × 512 | 8 × 8 | bleu | la troupe accélère |
| `rat` (rat punk) | 512 × 512 | 8 × 8 | rouge | |
| `requin` | 512 × 512 | 8 × 8 | bleu | |
| `truck` (monster truck) | 512 × 512 | 8 × 8 | jaune | |

Toutes ces images sont à 64 pixels par stud : le trait de crayon a donc la même épaisseur d'un dessin à l'autre.

## Grand dessin : le dragon endormi (`png/dragon/`, 1024 × 512)

Taille conseillée : **36 × 18 studs**.

| Zone | Partie | Couleur | | Zone | Partie | Couleur |
|---|---|---|---|---|---|---|
| 01 | tête | rouge | | 06 | queue (base) | bleu |
| 02 | cou | jaune | | 07 | queue (bout) | jaune |
| 03 | poitrail | bleu | | 08 | patte avant | rouge |
| 04 | croupe | rouge | | 09 | patte arrière | jaune |
| 05 | aile | jaune | | 10 | tas de bombes de peinture | bleu |

La zone 06 est la plus petite (environ 3 × 4 studs) : à surveiller au test, quitte à la fusionner avec la 07.

## Décor à colorier (`png/decor/`)

`_trait` est la silhouette de papier blanc, opaque, cernée au crayon. `_rempli` est la version en couleur, au même cadrage.
Le pied du décor est au bas de l'image.

| Nom | Image | Studs conseillés |
|---|---|---|
| `rampe` (rampe de skate) | 1024 × 640 | 24 × 15 |
| `bus` (carcasse de bus tagué) | 1024 × 620 | 28 × 17 |
| `pont` (pont en ferraille) | 1024 × 600 | 24 × 14 |

## Page de cahier (`png/page/carnet_*`)

| Nom | Image | Usage |
|---|---|---|
| `carnet_fond` | 1024 × 1024, opaque | papier uni, se répète sans raccord dans les deux sens, 16 × 16 studs par répétition |
| `carnet_fond_lignes` | 1024 × 1024, opaque | le même avec les lignes du cahier, une par stud. Aucune ligne verticale : ce n'est pas un quadrillage |
| `carnet_spirale` | 1024 × 256 | 8 anneaux, se répète en largeur. Le bord haut de la page passe à y = 112 px (0,4375 de la hauteur) |
| `carnet_anneau` | 128 × 256 | un anneau seul, même repère |
| `carnet_griffonnages` | 1024 × 1024 | 16 griffonnages au stylo, un par case de 256 px, à poser sur le fond en transparence (0,3 à 0,5) |

## manifest.json

Une entrée par image : `fichier`, `px` (taille de l'image), `studs` (taille conseillée), `boite` (`[x, y, largeur,
hauteur]` réellement dessinés), et selon le cas `famille`, `version` (`trait`, `rempli`, `zone`), `taille` (`petit`,
`moyen`), `couleur`, `effet`, `zone`, `partie`, `pose`, `role`, `opaque`.

## Choix à connaître

- **Plume est violette** : elle sort du trio rouge, bleu, jaune. À revoir si la couleur d'un gribouilli doit compter en jeu.
- Les couleurs de jeu (contours, zones) restent rouge, bleu, jaune. Le vert, le rose et l'orange n'apparaissent que dans
  les détails et les décors.
- Ton : dents, crânes et cicatrices de gomme, mais ni sang, ni arme, ni alcool, ni marque, ni mot écrit.
- Les PNG sont suivis par Git LFS (règle `*.png` de `.gitattributes`).
