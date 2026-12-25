# Les monstres des pages (#84)

23 décembre 2026. Règles et affichage en place. Remplace la gomme voleuse de `premiere-heure.md`, section 5.
Le même soir, #103 : un coup enlève de la vie au lieu de faire lâcher de l'encre, et à zéro on est KO.

« Il n'y a pas l'air d'avoir de monstres à affronter […] dans les différentes zones, il y a des monstres qui apparaissent. »

## Les règles

- **Chaque joueur a ses monstres**, comme ses dessins. Chacun a un **repaire** fixe sur la page : il surgit quand le joueur passe à moins de 34 studs. Qui n'a pas
  envie de se battre peint ailleurs.
- **Jamais** dans la ruelle (`alley`), ni avant le premier achat (ou deux pages tournées, sinon la quête 5 bloquerait qui n'achète rien), ni à moins de 16 studs du joueur.
- **Il surgit** (0,8 s, intouchable), **marche** vers le joueur, plus lentement que lui, **s'arrête et arme son coup** (0,75 à 0,9 s), puis frappe. Un pas de côté l'esquive : dehors quand son disque est plein, on n'est pas
  touché, même si le message met 0,1 s à arriver au serveur (`grace`).
- **Touché** : il perd de la vie, et rien d'autre : une seule punition à la fois. Pas deux coups en 1,5 s.
- **La vie du joueur** : 100 points. Après 5 s sans coup, elle remonte de 25 points par seconde. À zéro, KO (ci-dessous).
- **La troupe se bat seule** : la moitié accourt, quatre au plus, les Bagarreurs d'abord ; les autres peignent. Un combattant fait son coup tous les 12 coups portés. Le
  pinceau blesse aussi, sans rien peindre de moins.
- **Étourdi** par le plat de Plouf : 2,5 s sans bouger, et le coup qu'il annonçait est oublié. Il tient ensuite bon 5 s : une grande troupe l'empêcherait sinon de jamais frapper.
- **Joueur parti** (hors de la page, ou immobile sans peindre depuis 20 s) : le monstre rentre, disparaît au bout de 4 s, et reviendra guéri. Il ne vole rien dans le dos.
- **Battu**, il éclate en jetons (4 de pièces, 2 d'encre, rarement une boulette), 15 s pour les ramasser, et revient après son délai.
- Une page qui se tourne ne l'emporte pas : il est debout dessus, pas dessiné dedans.

| Espèce | Pages | Niveau | Vie | Vie enlevée (coups avant KO) | Retour | Jetons (pièces + encre) | Boulette |
|---|---|---:|---:|---:|---:|---:|---:|
| Gomme `eraser` | `first` (2), `skatepark` | 1 à 3 | 26 | 15 (7) | 100 s | 45 + 20 | 1 % |
| Crabe agrafeuse `crab` | `quay` (2), `deck` | 3 et 4 | 72 | 20 (5) | 130 s | 100 + 50 | 1,5 % |
| Ballon clown `clown` | `bigtop` (2), `ghosts` | 5 et 6 | 76 | 25 (4) | 170 s | 270 + 135 | 2 % |
| Taille-crayosaure `sharpener` | `nest`, `hill` (2) | 8 et 9 | 94 (112 avant #101 : la troupe n'est plus sous boombox en permanence) | 33 (4) | 240 s | 1 200 + 600 | 3 % |

Ceux de la cité du ciel, Kite Bully et le mini-boss Big Grumble, sont dans [ciel.md](ciel.md), « Ceux qui y vivent ».

Vie et jetons sont ceux du plus bas niveau ; un niveau de plus : + 35 % de vie, + 30 % de jetons.

## Le KO

« Si on meurt, on est retéléporté à sa base et nos gribouillis se reposent pendant un certain temps, qui est quelques secondes, je pense. »

- **Il s'étale** (1,7 s, une galipette, trois étoiles, ni écran de mort ni voile), puis se relève devant son atelier, pleine vie, face au parc.
- **Sa troupe dort 8 s** autour de l'atelier, puis le rejoint ; elle ne peint ni ne se bat. S'il repart sans elle, elle le rattrape. L'attribut `CrewRest` donne le temps
  restant, montré par un carré d'effet (`shared/Buffs`, « Sleepy crew »).
- **La moitié de l'encre de ses pots reste en flaque là où il avait pied, 60 s**, une goutte debout dedans ; il garde l'autre. Sinon, tomber serait un retour gratuit à l'atelier.
- **Il garde** pièces, quêtes, page et effets en cours. Le monstre rentre chez lui.
- **Une mort de Roblox** (chute hors du monde, réinitialisation) suit le même chemin : `Sim:die`, puis `Sim:respawn` quand son personnage réapparaît. Mourir pendant qu'on est à
  terre ne coûte rien de plus.

## Où c'est dans le code

- `shared/Species` : les espèces et leurs repaires (`PAGES`), rien que des données. **Ajouter une espèce ou un monstre à une page = une entrée.** `Balance.monsters` : les
  règles communes.
- `server/Monsters` : leur vie, et `Monsters.hurt`, seule porte pour les blesser. `server/Drops` : jetons et flaques. `server/Health` : la vie du joueur, son KO, son réveil ; réglages dans
  `Balance.health`. `Troop.rally` choisit qui se bat, `Moves.fight` leur coup.
- Ce ne sont pas des dessins de la page : `Page` ne les connaît pas, et aucun numéro de dessin ne les désigne.
- Quêtes : une mort émet `pop` avec `monster` = l'espèce et `level`, sans `kind`, `color` ni `double` : elle ne coche donc aucune quête de dessins.
- `client/MonsterStyles` : l'allure de chaque espèce, au même `id` que `Species`, rien que des données. `client/MonsterView` les montre tous.
- L'essayer dans Studio : `species`, `monster`, `monsterHealth`, `monsterFree`, `health`, `hit`, `ko` et `loot` du banc d'essai (`tools/studio/bench.luau`).

## Ce qu'on voit

Le combat attire l'œil parce qu'il est là, jamais parce que l'interface insiste : ni consigne, ni flèche, ni clignotement, ni caméra qui tremble.

| Événement | Champs | À l'écran | Où |
|---|---|---|---|
| `monster` / `appear` | `id`, `species`, `level`, `health`, `x`, `z`, `seconds` | ses yeux sortent du papier, puis il bondit dehors | `MonsterView`, `MonsterPoses.ACTS` |
| `monster` / `state` | `x`, `z`, `health`, `hurt` | il glisse vers sa place à vitesse égale ; il se tasse, perd des miettes, et le chiffre du coup s'envole, petit, deux au plus à la fois | `MonsterPoses.glide`, `Effects.tally` |
| `monster` / `windup` | `x`, `z`, `seconds` | il se ramasse puis se dresse, et la troupe s'écarte d'un bond ; un disque rouge au sol dit exactement où il frappera, et se remplit : plein, le coup part | `MonsterView` |
| `monster` / `strike` | `x`, `z`, `isHit`, `damage` | touché : le bord de l'écran rougit 0,4 s, et la jauge de vie apparaît sous celle de l'encre, jusqu'à ce qu'elle soit pleine ; manqué : il bascule et voit des étoiles | `HurtView`, `LifeGauge`, `MonsterView` |
| `ko` | `x`, `z`, `seconds`, `ink`, `isDead` | tout écran se ferme, tout vol s'arrête, il fait sa galipette | `KoView` |
| `wake` | `x`, `y`, `z`, `seconds` | il est devant son atelier, la caméra tournée vers le parc ; la troupe se couche | `KoView`, `TroopView` (mode `rest`) |
| `monster` / `left` | `x`, `z` | il hausse les épaules et rentre dans le papier | `MonsterView` |
| `monster` / `dead` | `x`, `z`, `seconds` | il meurt à sa façon ; son temps de retour s'écrit à son repaire, lisible à moins de 10 studs | `MonsterView`, `MonsterTag` |
| `drop` | `list` de { `id`, `kind`, `amount`, `x`, `z` }, `x`, `z`, `seconds` | jetons `coins`, `ink`, `boulette` en cloche ; `spill` : l'encre jaillit du dos du joueur KO, et sa flaque s'étale sous lui | `DropView` |
| `take` | `id`, `kind`, `amount`, `left` | le jeton file au joueur, avec le compte ; `left` > 0 : pots pleins, il reste | `DropView` |
| `scribble`, mode `fight` | `monster`, `x`, `z`, `pace` | il court au monstre affiché et se bat : saut sur la tête, coup de boule ou claques, selon sa case | `TroopView`, `MonsterPoses.brawl` |
| `move` | `monsters` | le coup du gribouillis vise et éclabousse le monstre comme un dessin | `Moves/Target` |

- **Le monstre se voit toujours en pleine mêlée** : à moins de 15 studs de lui, un dessin fini se lève bien plus petit et éclate vite ; un dessin levé ou le crayon ne passe jamais entre la
  caméra et lui ; les combattants se tiennent à ses côtés, puis derrière, jamais devant.
- **Pendant une annonce, rien d'autre ne commence** à moins de 18 studs : ni chiffre, ni éclat, ni grand mot, ni coup spécial. Seuls un premier coup et un coup qui dure attendent leur tour.
- **Nom, niveau et vie** : seulement pendant le combat (5 s après le dernier coup) et à moins de 34 studs. Même traînée de peinture que la jauge d'encre.
- **Chaque espèce** a sa marche et sa mort : la gomme bondit et s'use jusqu'au bout ; le crabe va de travers et finit sur le dos ; le ballon flotte et se dégonfle en zigzag ; le
  dinosaure pèse et se taille lui-même.
- **Les jetons se voient d'un coup d'œil** : 3,5 studs (4,3 pour une boulette), sur une pastille de papier qui les détache des dessins, flottant à 0,9 stud ; un dessin fini à moins de 15 studs
  d'eux se lève petit, comme près d'un monstre.
- **Le temps d'un jeton ou d'une flaque se lit à sa taille** : ils rétrécissent, ils ne clignotent pas.
- **Les autres joueurs** ne voient pas nos monstres : notre troupe se bat dans un petit nuage (`BrawlView`).

## Mesures

### La vie et le KO (#103)

`lune run tools/monsters.luau ko 4`, joueur moyen qui esquive un coup sur deux, 4 parties de 20 min par ligne. Aux dégâts de départ (15, 20, 25, 35), aucun KO non plus, mais le
taille-crayosaure faisait tomber en 3 coups : 33 en demande 4.

| Page | Équipe | Coups reçus pour 10 min | KO pour 10 min | Immobile, KO en |
|---|---|---:|---:|---:|
| `first` | 2, puis 4 | 8,2 et 2,8 | 0 | 7 coups |
| `skatepark` | 2, puis 4 | 3,6 et 1,2 | 0 | 7 coups |
| `quay` | 4, puis 5 | 3,4 et 2,0 | 0 | 5 coups |
| `deck` | 4, puis 5 | 2,4 et 1,9 | 0 | 5 coups |
| `bigtop` | 5, puis 7 | 6,1 et 4,9 | 0 | 4 coups |
| `ghosts` | 5, puis 7 | 2,2 et 1,9 | 0 | 4 coups |
| `hill` | 7, puis 9 | 0,8 et 1,0 | 0 | 4 coups |
| `nest` | 7, puis 9 | 1,6 et 1,5 | 0 | 4 coups |

- **Qui n'esquive jamais** (`dodge=0`, 6 parties par ligne) ne tombe que sous le chapiteau, à cinq gribouillis : 0,8 fois pour 10 min.
- **Le KO est donc rare** : la troupe bat le monstre en 2 coups environ, et la vie remonte entre deux combats. Pour en avoir plus sans tuer en 3 coups, le levier est `calm` et `perSecond`,
  pas les dégâts.

### Le combat, avant #103

Relevé quand un coup faisait lâcher de l'encre ; durées et butin valent toujours, la colonne « encre lâchée » non.

`lune run tools/monsters.luau zones`, joueur moyen, pages du jeu avec leurs vrais `work` et `gain` (#73), 2 parties de 20 min par ligne : combat médian, coups reçus par combat,
encre lâchée par minute en part de l'encre gagnée, part du butin dans le revenu.

| Page | Équipe | Combat | Coups | Encre lâchée | Butin |
|---|---|---:|---:|---:|---:|
| `first` | 2, puis 4 | 12,9 s, 7,9 s | 2,3 et 1,0 | 2,3 et 1,1 % | 8 et 4 % |
| `skatepark` | 2, puis 4 | 8,3 s, 4,4 s | 1,1 et 0,3 | moins de 1 % | 5 et 3 % |
| `quay` | 4, puis 5 | 7,6 s, 6,5 s | 0,9 et 0,7 | 0,8 et 0,9 % | 4 et 3 % |
| `deck` | 4, puis 5 | 8,6 s, 8,1 s | 1,5 et 1,2 | 0,9 et 1,0 % | 4 et 2 % |
| `bigtop` | 5, puis 7 | 11,3 s, 8,2 s | 2,2 et 1,8 | 5,0 et 7,4 % | 7 et 5 % |
| `ghosts` | 5, puis 7 | 9,9 s, 7,6 s | 1,3 et 1,2 | 1,6 et 3,2 % | 4 et 3 % |
| `nest` | 7, puis 9 | 6,8 s, 5,2 s | 1,4 et 1,0 | 2,1 et 1,1 % | 6 et 2 % |
| `hill` | 7, puis 9 | 13,3 s, 9,4 s | 2,6 et 1,7 | 3,1 et 3,5 % | 3 et 2 % |

Le crabe lâchait 200 + 100 : sur le quai, 17 à 22 % du revenu d'un joueur actif qui ramasse tout, pour 15 % permis. Il en lâche la moitié.

- **Un joueur qui ne ramasse jamais ses flaques** perd au pire 11 % de son encre par minute (`bigtop`), pour 25 % tolérés.
- **Première heure** (`heure`, 9 parties, carte d'aujourd'hui) : peinture 1 803 → 1 752 par minute, butin + 41 (2,3 %) ; les 15 premières minutes, 605 → 568, butin + 33 (5,5 %). Premier monstre à
  1 min 30, 35 combats dans l'heure, un monstre en vue 7 % du temps. Le revenu total ne bouge donc pas (- 0,6 %, dans le bruit de 9 parties).
- **Serveur** (`cout`, 6 joueurs, 7 gribouillis chacun) : 0,48 ms par pas sans, 0,51 avec, 0,55 si tous se battent sans arrêt.
- **Réseau** : 0,1 à 0,7 message par seconde en moyenne, 9 dans la pire seconde ; la troupe qui se bat, vue de tous, 12 dans la pire seconde à sept.

La première heure et le coût serveur datent d'avant le monde ouvert. Vie et jetons sont des nombres fixes, réglés pour l'équipe qu'on a en arrivant dans la zone.

**Esquiver**, à 16 studs par seconde, depuis là où le monstre rattrape le joueur (`Monsters.spec`) : le plus tard où partir après l'annonce.

| Espèce | De côté | En reculant |
|---|---:|---:|
| Gomme | 0,97 s | plus de 1 s |
| Crabe agrafeuse | 0,87 s | plus de 1 s |
| Ballon clown | 0,83 s | plus de 1 s |
| Taille-crayosaure | 0,93 s | plus de 1 s |

L'aller-retour des messages (0,15 à 0,3 s) est à retirer : le ballon est le plus dur à éviter de côté.

**Dans Studio**, un seul monstre, chaque espèce sur sa vraie page, joueur à 20 studs par seconde : sorti de 3 studs quand le disque est plein, touché 0 fois sur 40 ; resté dans la
zone, 20 fois sur 20. À la limite exacte de la zone, non mesuré avec le délai définitif.

**Fluidité**, dans Studio, sept gribouillis, quatre alternances de 5 s : 29,9 images par seconde sans monstre, 29,1 avec deux en plein combat.

## Pièges et pistes rejetées

- **La caméra du téléphone après une téléportation** : son mode « Follow » se tourne vers le joueur depuis là où elle était. Ramené au sud, il se réveillait face aux ateliers, et tourner la
  caméra à la main n'y changeait rien. Le serveur la met en « Classic » le temps du KO (`steadyCamera`, `init.server`), puis rend son réglage au joueur. Un client ne peut pas le faire.
- **Juste après un KO, le serveur voit encore le joueur là où il est tombé** : il reprendrait sa flaque sans y retourner. Une attente de 1,5 s
  ne suffisait pas : un client plus lent (atelier loin, à charger) la reprenait à distance. `Health.trusts` ne croit donc plus rien tant qu'on ne l'a pas vu chez lui ; le serveur l'y
  repose toutes les 1,5 s, et le croit de nouveau au bout de 10 s pour ne bloquer personne. Une flaque ne s'ouvre qu'une fois son joueur arrivé, puis vu à plus de 6 studs d'elle.
  « Arrivé » se confirme en 2 s : le serveur, qui le téléporte, l'y voit aussitôt, mais l'ancienne place revient ensuite un instant. Mesuré dans Studio (fantômes, `root.Position` côté
  serveur) : jamais sans latence (2 essais), 1 fois sur 7 à 300 ms (0,55 s après le réveil), 2 fois sur 6 à 600 ms (0,83 et 0,88 s), pendant 4 à 9 images, places intermédiaires comprises. Tout saut est donc ignoré.
- **Une jauge de vie rouge** se confondait avec celle de l'encre quand celle-ci est rouge. Elle est verte : aucune encre ne l'est.
- **Des jetons en part du revenu du moment** : toujours juste, mais un monstre faible aurait payé autant qu'un fort, et rien n'aurait poussé à monter. Des nombres fixes,
  comme les prix.
- **Un monstre qui bouge fait parler toute la troupe** : chaque combattant annonçait son but à chaque pas du monstre. Il ne le redit qu'au-delà de 6 studs (`Stride`).
- **Le robot des mesures ramassait pendant qu'il lisait** un dialogue ou ouvrait une boulette : 8 s « sans rien à peindre » qui n'existaient pas. Il attend maintenant d'avoir fini.
- **Juger le coup à la seconde où l'annonce finit** : le serveur voit le joueur avec 0,15 à 0,2 s de retard ; sorti de la zone à l'écran, il était touché quand même (8 fois sur 10). Il
  a maintenant `grace` secondes pour que sa sortie arrive, et le monstre frappe à l'écran sans attendre la réponse.
- **`AlwaysOnTop` sur une étiquette du monde** : elle ne se voyait plus dans Studio, bien qu'active. `StudsOffset` vers la caméra la garde devant les autocollants.
- **La troupe collée au monstre** (sa place au serveur) le cachait presque en entier : à l'écran, elle se bat autour de son dessin.
- **Un seuil de rythme jugé sur une seule partie** (`Pace.spec`, 200 s par page) tenait par chance : 6 graines sur 9 le dépassaient déjà avant les monstres.
