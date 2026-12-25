# Gribouillis : rythme, prix et force des coups

24 décembre 2026, issue #138. Les règles sont dans [premiere-heure.md](premiere-heure.md). **Tout est simulé**, avec les vraies règles du jeu, sauf ce qui est marqué « en jeu ».
Durées en temps de jeu cumulé. Les sections plus bas portent le numéro de leur issue : leurs durées absolues datent d'avant #138, leurs règles tiennent.

## Le rythme d'aujourd'hui (#138)

Cinquième retour du bêta-testeur : 18 000 d'encre remplis en 30 s, « autant de temps pour passer du premier équipement au deuxième que du dixième au onzième », des quêtes inutiles. **On règle désormais sur le « bon » joueur simulé** (`hesitation = 1`,
`lost = 0.3`), plus proche de lui que le « moyen » (3 ; 0,7), et l'on vérifie que le moyen ne s'ennuie pas.

`lune run tools/rythme.luau partie`, puis `bilan`. Médiane, au plus tôt et au plus tard :

| | Avant, bon (9 parties) | Bon (18) | Moyen (9) | Bon, sans quêtes (9) |
|---|---:|---:|---:|---:|
| Porte à 4 | 8 min | 8 (7 à 9) | 11 (11 à 12) | 9 (7 à 9) |
| Porte à 8 | 15 | 30 (24 à 35) | 38 (33 à 44) | 41 (36 à 45) |
| Porte à 11 | 40 | 67 (54 à 75) | 91 (84 à 98) | 90 (85 à 93) |
| Porte à 14 | 57 | 114 (97 à 128) | 154 (126 à 168) | 172 (143 à 198) |
| Plus longue attente, 1re heure | 4,3 min | 5,2 (7 au pire) | 4,8 (7) | 4,2 (6) |
| 2e heure | 10,2 | 11,9 (17) | 8,7 (11) | 8,1 (10) |
| Quêtes, part des pièces à 1 h, 2 h | 17, 8 % | 19, 29 % | 29, 28 % | - |

- **L'écart entre deux portes grandit** : 22, 36 puis 47 min. Avant : 8, 25 puis 17.
- **Les quêtes aident sans être obligatoires** : la dernière porte s'ouvre un tiers plus tôt à qui les fait.
- **Limites** : les médianes bougent encore de 5 min environ d'un lot de parties à l'autre. Le « bon » joueur reste plus lent que le testeur : il met une part fixe de ses pièces dans les boulettes (un quart, puis tout quand il n'y a plus rien d'autre à vendre).
- **Point faible, réduit par #147** : la 2e heure gardait une attente de 10 à 12 min juste avant la vanne, où il ne restait presque que des boulettes à acheter. Avec les deux articles du Fossil Shop et les trois dernières boulettes à 45 000, 60 000 et 80 000 : 8,2 min (6 à 11), porte à 14 à 103 min (91 à 119), sur les mêmes 18 parties (#146 comprise). Le tableau ci-dessus date d'avant ; détail : [fossil.md](fossil.md).

**Après The Deep End**, la cité : porte à 17 à 140 min, château réveillé à 9 h 24. La partie entière est dans [ciel.md](ciel.md), partie 4.

### Remplir et verser

Équipement fixe, 3 parties de 20 min, trajets non comptés (`tools/rythme.luau pots bon tout 3`) :

| Palier, contenance | Remplir, avant | Aujourd'hui (au plus vite) | Verser, avant | Aujourd'hui |
|---|---:|---:|---:|---:|
| Début, 400 | 24 s | 29 (17) | 2,5 s | 2,3 s |
| Pinceau large, 2 500 | 77 | 79 (66) | 2,5 | 3,8 |
| Rouleau, 5 000 | 41 | 80 (28) | 2,5 | 5,0 |
| Rouleau, 10 000 | 64 | 108 (81) | 2,5 | 6,5 |
| Colline, 18 000 | 75 | 132 (103) | 2,5 | 8,3 |
| Fond de la mer, 18 000 | 53 (29) | 128 (100) | 2,5 | 7,9 |
| Fond de la mer, 18 000, 13 gribouillis | 51 (28) | 111 (82) | 2,5 | 6,8 |
| Récif, 30 000 | 68 | 184 (154) | 2,5 | 9,5 |
| Récif, 50 000 | 92 | 278 (228) | 2,5 | 11,6 |

**La troupe verse avec son joueur** : chaque pot a sa durée (`Balance.pots`, `pour`), et chaque gribouillis après le premier ajoute 10 % au débit (`workshop.pourHelp`). Chacun lance ses gouttes à la cuve (`CrewPour`) : on le voit. En jeu, la baignoire : 19,8 s à deux, 9,7 s à treize.

### Une porte doit rapporter

À équipement égal, **la meilleure page d'une zone paie au moins 20 % de plus à la minute que la meilleure de la zone d'avant**, trajets, versement, monstres et éternuement compris. Pièces par minute (`tools/rythme.luau revenu`, bon joueur, 6 parties de 15 min) :

| Équipement | Ville | Quais | Fête | Colline | Fond de la mer |
|---|---:|---:|---:|---:|---:|
| Pinceau large | 1 643 | 2 377 (+ 45 %) | | | |
| Rouleau | 3 359 | 4 136 (+ 23 %) | 5 755 (+ 39 %) | | |
| Colline | 4 911 | 6 007 (+ 22 %) | 8 426 (+ 40 %) | 14 845 (+ 76 %) | |
| Fond | 5 340 | 7 284 (+ 36 %) | 8 805 (+ 21 %) | 11 449 (+ 30 %) | 15 747 (+ 38 %) |

- **Deux règles le tiennent** : passé la 8e page d'un carnet, ses dessins demandent toujours plus de couches mais ne paient plus davantage (`page.growth.pays`) ; et le grand dessin des zones hautes rapporte une prime en pièces (`prize` de `Fields`),
  qui ne remplit pas les pots plus vite.
- Le test `Pay` le garde, avec le remplissage des 18 000. **Nouvelle zone : l'ajouter à son tableau.**
- L'encre seule trompe : à la prairie, 28 s de retour à pied mangeaient tout l'écart. Mesurer avec `revenu`, pas avec `pots`.

### Prix

- **Boulette** : son prix suit le nombre de gribouillis **trouvés** (`Balance.boulettes.prices`). Au nombre d'achats, qui ignorait les quêtes en payait sept au lieu de trois avant la porte à 8, à un prix qui explose : la dernière porte ne s'ouvrait pas en 240 min.
  Le hasard pèse aussi bien moins : un doublon ne fait plus monter le prix. L'étiquette lue est le prix payé : si elle a changé, le serveur refuse (`Sim:buyBoulette`).
- **Un doublon, puis un nouveau** (`newAfter` : 1). À 2, certaines parties n'ouvraient jamais la dernière porte ; la règle spéciale à 13 trouvés est devenue inutile.
- **Deux paliers d'une famille dans la même boutique s'achètent coup sur coup**, quel qu'en soit le prix, dès que sa porte s'ouvre. Triple Tanks à l'Art Shop, Monster Tanks à l'épave : les pots s'espacent de 5, 7, 10, 17, 34 puis 67 min.
- **Un creux d'achats se comble par un article d'avant** : les crans se vendent une boutique plus tôt (pinceau large à l'Art Shop, Rouleau à la fête). Vendre les Giga Tanks à la fête en faisait au contraire un mur (8 min).

### Essayé, rejeté

- Affaiblir les coups pour ralentir : en couper un en entier, quel qu'il soit, ne fait gagner que 3 s sur 85. Le rythme se règle par la richesse des pages ; les coups se règlent pour ce qu'on ressent.
- Baisser le taux d'encre en pièces : 1 pour 1 se lit mieux, et la croissance vient de la récolte.
- Plafonner la boulette à 51 000 : 2 min d'attente en moins, mais la dernière porte 20 min plus tôt.
- Allonger les dessins (`work`) sans baisser `gain` : les coups et les pluies se comptent en S, ils suivent.

## Le jeu n'avance pas tout seul (#101)

Troisième retour du bêta-testeur : boombox à x3 « à l'infini quasiment », dessins qui « continuent de se peindre tout seuls », Buvard qui dispense de rentrer. Mesuré par
`tools/seul.luau` (`fete`, `suite`, `quete`, `encre`), une page à la fois, 15 min par partie : le joueur moyen, et un joueur équipé, sans temps mort, qui cherche les boombox.

| Page | Sous boombox, moyen | équipé | À x3, moyen | équipé |
|---|---:|---:|---:|---:|
| `first` | 10 → 5 % | 96 → 23 % | 2 → 0 % | 85 → 5 % |
| `skatepark` | 72 → 22 % | 99 → 25 % | 55 → 3 % | 97 → 15 % |
| `quay` | 77 → 20 % | 99 → 25 % | 59 → 2 % | 97 → 17 % |
| `deck` | 80 → 24 % | 99 → 25 % | 63 → 5 % | 97 → 18 % |
| `bigtop` | 9 → 5 % | 65 → 21 % | 0 → 0 % | 18 → 1 % |
| `ghosts` | 60 → 15 % | 98 → 25 % | 37 → 1 % | 93 → 13 % |
| `hill` | 9 → 4 % | 78 → 19 % | 1 → 0 % | 51 → 2 % |
| `nest` | 49 → 5 % | 96 → 27 % | 9 → 0 % | 87 → 10 % |

- **La main du joueur d'abord** : un coup, une boombox ou une bombe ne partent que s'il a touché ce dessin un jour, et s'il a peint, où que ce soit, depuis moins de 9 s
  (`Balance.page.handSeconds`). Encre de la première heure : 2 262 à 9 s, 2 237 à 12 s, soit rien. Rejeté : compter depuis sa touche sur ce dessin-là. Sur une page avancée, la troupe met plus longtemps à
  le finir, et les rares devenaient fades.
- **Une fête a une fin** : 15 s à partir de la première boombox. Les suivantes ajoutent un cran, sans rallonger. Puis un calme de 20, 30 ou 45 s selon les crans atteints
  (`Balance.beat.rest`) : les boombox quittent les pages avec la musique, le dessin commencé garde sa peinture, et le crayon n'en retrace qu'après. On n'en peint donc
  jamais une pour rien. Les parts de pizza suivent la même règle : pendant le calme, ou à x3, elles attendent au comptoir.
- **Pas de réaction en chaîne** : une goutte (bombe ou château d'eau) ne vise jamais une boombox ni une bombe. Joueur les bras ballants, le dernier coup ou la dernière goutte tombait
  jusqu'à 60 s plus tard sur presque toutes les pages ; **13,3 s au pire aujourd'hui**, partout, pour 15 permises. L'averse d'une page tournée par la troupe seule attend que le joueur repeigne ; la course de
  Skwiz se perd si elle ne part pas dans les 6 s ; Mégalo cesse de peindre quand le joueur s'arrête.
- **Toute l'encre passe par les pots.** Part payée ailleurs, avant : Buvard 41 % (joueur moyen) et 89 % (équipé, qui ne rentrait plus jamais), Plume 13 et 5 %. Aujourd'hui 0 %,
  pour les quatorze ; le test `Moves` le garde.
- **Trois boombox à la fois** (quête de Sket) : 0,1 à 1,5 min au milieu selon la page. Sauf sous le chapiteau, joueur moyen : 4,9 min. Tant que la quête en demande, le calme reste à 20 s.
- **Rejeté** : aucune boombox retracée pendant la fête. Le x3 disparaissait (0 à 2 %), et la quête devenait impossible au nid, qui n'a que deux places de cette taille.

### Une petite page peut être en fête sans fin

Sur une page petite et ramassée, une troupe forte finit une boombox dès que le calme cesse, et un seul cran donne le calme le plus court (15 s de fête, 20 de calme, soit 43 % au plus). Sur la langue de la baleine, ni 3, ni 4, ni 5 dessins
moyens ne passaient sous les 38 % permis. **Pour toute nouvelle petite page : essayer `tools/combos.luau equipes` sur plusieurs graines, et se passer de boombox si elle dépasse.**

### Ce qu'un coup n'a pas le droit de faire

« Il ne faut pas qu'il y ait des combinaisons […] complètement abusées », mais fortes, oui, surtout avec les plus rares. **Pour tout nouveau gribouillis, coup ou objet** :

1. Rien ne part sans la main récente du joueur : ni coup, ni effet, ni objet.
2. Un coup n'en déclenche pas un autre, et ne vise pas exprès une boombox ou une bombe pour elle.
3. Un effet qui dure a une fin, et ne se renouvelle pas tant qu'il court. Après une fête, un calme ; après un cri de Zippy, un temps de souffle.
4. L'encre ne devient des pièces qu'à la cuve (`Wallet.pour`). Un coup peut remplir les pots, les agrandir, jamais les contourner.
5. Face à un monstre, un coup part aussi sans le joueur, mais alors il le blesse et ne peint rien (`Moves.fight`, `isBlunt`).
6. Ce qui attend (une course, une averse) se perd ou attend le joueur ; cela ne part pas sans lui.
7. Il peut toucher toute la page, pas la recouvrir : six à huit cibles au plus ont un trait, un bras ou une tache, les autres sursautent, et les dessins finis se lèvent en vague
   (`Wave`), sous un seul nombre. Pour Volt et ses 17 dessins : 9 debout à la fois au lieu de 17.

**La commande à lancer**, une minute environ chacune, à 3 h puis à `40min`, sur une page de chaque zone (`first`, `quay`, `ghosts`, `hill`) :

```bash
lune run tools/combos.luau paires 3h ghosts decor <son id>   # toutes ses paires ; sans id : les 91
lune run tools/combos.luau equipes 3h ghosts                 # les équipes entières les plus prometteuses
lune run tools/moves.luau force heure 30 <son id>            # sa force, à comparer à celle de sa rareté
```

**Dans la cité**, ajout `cite` (monstres compris) et ajout `calme` (sans eux) : un Kite Bully met KO en une vingtaine de secondes un joueur immobile, et la fin de la pause n'est alors plus jugée. **Une partie où le joueur ne s'est pas arrêté deux fois est refusée** : « suite », « élan » et « immobile » y vaudraient zéro sans rien vérifier (#164). Une page où l'on ne rentre pas à pied demande donc son propre chemin (`tests/lib/Tour`, `home`).

Elle échoue dès qu'une limite de `tests/lib/Combo.luau` est dépassée. **Ajouter un objet au banc** : une entrée dans `Combo.EXTRAS` (`given`, ou `step` pour le poser comme le ferait un joueur qui en
abuse), puis son nom à la place de `decor`. `Combos.spec` rejoue à chaque contrôle les six cas les plus risqués.

| Limite | Valeur | Pourquoi pas le repère de départ |
|---|---:|---|
| Dernier coup ou dernière goutte après le dernier geste | 15 s | 10 s demandées ; la main compte 9 s, puis une averse entière |
| Dessins finis de 15 à 30 s après, face à la troupe au repos | 3 fois | si peu de dessins qu'un ou deux doublent la valeur |
| Sous boombox, à x3 | 38 %, 25 % | 35 et 20 visés, et tenus (30 et 19 au plus), dans une partie sans arrêt ; au banc, chaque pause efface un calme |
| Joueur immobile dix minutes, face au même joueur actif | 35 % | jugé sur une équipe entière : dans une paire, les compagnons n'ont pas de coup. Ses pots pleins l'arrêtent |
| Sous le cri de Zippy | 50 % | 6 s de cri, 6 s de souffle |
| Revenu face aux équipes de mêmes raretés | 2 fois | |

**Trouvé et corrigé** : l'averse du château d'eau 45 s après le dernier geste, la course de Skwiz 24 s après (banc) ; les coups contre un monstre qui peignaient sans le joueur, le cri de Zippy sans fin (relecture ;
`monstre` est depuis une entrée de `Combo.EXTRAS`). **Aujourd'hui, aucun dépassement** : 273 parties en paires et 112 en équipes entières, monstres compris. Équipe la plus forte : 1,43 fois la médiane. Immobile :
3 à 16 % de l'actif à 3 h, 27 % au plus à 40 min.

## Les quatre grands décors (#46, dans le jeu simulé)

`lune run tools/pace.luau decor <plan> 9 <première graine>`, un plan par processus. Joueur moyen, 60 min, 18 parties ; il colorie un
décor au plus entre deux achats, dès que ses pots le paient. Erreur type : 10 à 30.

| Décor | Prix en encre | Fini à (médiane) | Encre par minute s'il est seul, offert au départ |
|---|---:|---:|---:|
| Aucun | | | 1 295 |
| Camion à pizzas | 1 800 | 20 min | 1 324 (+ 2 %) |
| Panier de basket | 2 200 | 23 min | 1 295 (0 : il déplace, il ne paie pas) |
| Mur d'enceintes | 2 600 | 36 min | 1 294 (0) ; 1 347 contre 1 239 (+ 9 %) pour qui peint à côté |
| Château d'eau | 3 500 | 42 min | 1 373 (+ 6 %) |

- **Les quêtes de Sket tombent aux mêmes minutes** (4,6, 6,4 et 8,5), et rien ne bouge avant le pinceau large (17 min).
- **Tout colorier dès que possible retarde la suite** : Rouleau à 47 min au lieu de 38, 1 143 d'encre par minute sur l'heure au lieu de
  1 250 avec les seuls anciens décors. C'est le choix du joueur : l'encre versée dans un décor n'achète pas de pinceau.
- **Mur d'enceintes à 2,5** : à 1,5, peindre à côté rapportait moins que peindre partout ; à 3, plus de 10 %. La troupe attend surtout
  son joueur, donc sa cadence pèse peu si l'on ne choisit pas sa place.

## Quête 4 et rampe du quai (#55, dans le jeu simulé)

- Sans les coups (#43), joueur moyen, 6 parties de 60 min, avant et après : 1 258 et 1 278 d'encre par minute (+ 1,6 %, dans le bruit), 16 pages. Quêtes de Sket
  à 4,6, 5,8 et 8,5 min (4,6, 5,9 et 8,5 avant). Le pont est rendu à 15,4 min et ses 500 pièces ne déplacent aucun prix.
- **Avec les coups**, qui accélèrent les pages (9 parties) : le pont est rendu à **12,4 min** (11,8 à 13,0), pour 13 visées ; quêtes de
  Sket à 3,6, 5,0 et 6,9 min, pour 5, 6 et 8 visées.
- **Rampe du quai : 400 encre**, entre la rampe du bord de la page (140) et le bus (600). Elle ne rapporte rien, elle déplace. Son effet sur le temps de
  trajet n'est pas mesuré.

## Les monstres

Mesures et réglages : `docs/design/monstres.md`. La gomme voleuse (#60), qui mangeait les dessins commencés, n'existe plus.

## Les coups dans le jeu

Mesurés par `tools/moves.luau force` : part du revenu due au seul coup, dans une même équipe dont les autres n'en ont pas, joueur moyen, trajets compris, 24 parties de 20 min à 40 min de jeu, 16 à 3 h. Erreur type : 0,4 à 1 point.

**Ne pas comparer aux tableaux d'avant #138** : le revenu se relevait à la 20e minute pile. En plein trajet, un coup ne se voyait pas ; en plein remplissage, il comptait trop. Les mêmes réglages donnaient Blot à 4,2 % ou à 0,9 %.
C'est maintenant la moyenne sur le dernier tiers de la partie (`Gear.meter`), pour les coups comme pour les zones.

| Gribouillis | Rareté | À 40 min | À 3 h | Réglage depuis #138 (avant) |
|---|---|---:|---:|---|
| Blot | crayon | 0,4 % | 2,6 % | 2 dessins, 0,8 S (4 ; 1,3) : il ne finit plus un dessin neuf |
| Zippy | crayon | 2,8 | 2,2 | troupe + 100 % pendant 6 s, puis 6 s de souffle |
| Grumpf | crayon | 1,7 | 2,1 | 3 S (4,5) |
| Plume | crayon | 1,6 | 2,6 | 2 avions |
| Mine | crayon | 1,8 | 1,5 | #146 : jumeaux 1,8 S, mouillés 12 s (0,9 S, 6 s) ; ne finit que les jumeaux entamés par le joueur ; zone ou monstre, 3 S |
| Krok | feutre | 2,7 | 4,2 | 6 petits dessins (9) |
| Skwiz | feutre | 3,2 | 4,4 | 2,5 S (4) |
| Radin | feutre | 3,2 | 2,4 | x7 |
| Boucan | feutre | 1,9 | 4,4 | 5 dessins, 1,2 S (8 ; 2,4) |
| Kado | feutre | 1,6 | 2,1 | 2 taches, 6 S en tout (10) |
| Tako | aquarelle | 2,1 | 5,5 | 7 dessins, 0,9 S (14) |
| Buvard | aquarelle | 3,5 | 3,3 | feuilles de 12 %, 6 au plus |
| Piko | aquarelle | 4,3 | 5,9 | rayon 22, 1,2 S (25 ; 2,1) |
| Plouf | aquarelle | 4,4 | 3,8 | rayon 16, 2 S (5) |
| Méduz | aquarelle | 4,4 | 4,9 | pinceau 2,2 fois plus large, 3 fois plus de couches, 10 s |
| Volt | néon | 4,8 | 4,2 | 10 dessins (17) |
| Mégalo | néon | 7,9 | 11,4 | 7 s, rayon 7, 1,4 S |
| Splaf | néon | 7,4 | 6,6 | bande de 14 studs, 12 dessins, 5 S (8) |
| Vrill | feutre | 2,7 | 2,6 | #141 : couloir de 44 studs, 5 dessins, 1,95 S |
| Ouate | aquarelle | 3,6 | 4,1 | #141 : 10 dessins et ceux du joueur mouillés 14 s, 0,35 S, jamais finis ; sa peinture sèche en 14 s pendant 10 s |
| Bizou | aquarelle | 3,2 | 4,7 | #141 : 5 dessins, 1,6 S |
| Flash | néon | 7,3 | 7,0 | #141 : couloir de 70 studs, 8 dessins, 2,2 S ; mesuré cité ouverte |

- **Moyennes** : crayon 1,4 %, feutre 2,5, aquarelle 3,7, néon 6,7 à 40 min ; 2,0, 3,5, 4,7, 7,4 à 3 h. L'ordre des raretés reste visible.
- **Mine (#146)** : mesurée à 100 parties, de 1,5 % (40 min) et 1,2 % (3 h) à 1,8 % et 1,5 %. Les quatre autres crayons, mesurés le même jour, font en moyenne 2,05 % et 2,4 % : Mine reste en dessous, volontairement (le joueur se plaint des coups trop forts). Un jumeau que le joueur n'a pas touché reste à finir, même avancé par la troupe.
- **Vrill, Ouate, Bizou et Flash (#141)** : mesurés à 100 parties, erreur type 0,2 à 0,4 point ; les moyennes ci-dessus sont celles des autres. **Vrill et Ouate restent sous la leur à 3 h, Bizou à 40 min** : on préfère trop faible à trop fort.
- **Un effet qui dure se compte depuis le dernier geste du joueur, pas depuis le coup (#141)** : la brume de Ouate pouvait partir 9 s après lui et laisser des dessins mouillés jusqu'à 23 s après lui ; 14 au plus aujourd'hui.
- **Un dépassement sur une seule graine se rejoue avant d'accuser (#141)** : même équipe sur huit graines, puis la même sans le nouveau, remplacé par un ancien de sa rareté. Au quai, 20 % du temps à x3 avec comme sans : le hasard de cette page, déjà connu. Aux cerfs-volants, l'élan, qui se joue à un ou deux dessins, monte à 0,9 en moyenne contre 0,6 sans eux (24 graines) ; une partie sur 24 passe la limite de 3.
- **Un crayon ne finit jamais un dessin neuf** : ce serait jouer à la place du joueur. Sous 1 S, un petit dessin reste à finir et la troupe y court.
- **Compter en S, pas en couches.** S = travail d'un petit dessin de la page. Un nombre fixe de couches ne pèse plus rien après dix pages.
- **Choisir la couleur de sa page ne rapporte rien** : les coins cornés sont écartés. **Redessiner plus vite non plus.**
- **Joueur immobile** (`idlePace` à 0,55, #43) : 29 % du joueur moyen à 40 min, 17 % à 3 h. Le jeu ne devient pas passif.

## Relancer

```bash
lune run tools/rythme.luau pots bon tout 3                                   # remplir et verser, palier par palier
lune run tools/rythme.luau revenu bon colline:12 first 4                     # une page, à équipement égal, tout compris
lune run tools/rythme.luau partie bon 1 3 165 parties.jsonl                  # parties entières ; `sans` : sans quêtes
lune run tools/rythme.luau bilan parties.jsonl                               # portes, écarts entre achats, attentes
lune run tools/rythme.luau partie bon 1 1 900 parties.jsonl cite             # du premier dessin au réveil du château (3 min) ; `sansneon`, `vend=0.2`
lune run tools/rythme.luau recit parties.jsonl                               # la partie en un tableau : heure, ce qui arrive
```

Un processus par graine, six au plus. Un réglage s'essaie en fin de commande, sans toucher au jeu : `pots.7.price=40000`, `fields.hill.gain=2`. `tools/balance/` reste le simulateur du premier document : ses prix ne sont plus ceux du jeu.
