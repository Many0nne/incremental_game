# La cité du ciel : un château à repeindre

24 décembre 2026, issues #141, #142 et #150. **C'est un plan : seule la route peinte existe, en formes grises, dans Studio. Rien ne se construit avant le « oui » du bêta-testeur.**
« Mesuré » : simulé avec les vraies règles du jeu, bon joueur (`hesitation = 1`, `lost = 0.3`), par des scripts jetables gardés hors du dépôt. « Calculé » : tiré de ces mesures. Le reste est un choix, ou marqué « non mesuré ».

> **« Là-haut, il y a un château tout blanc : plus je le repeins, plus je deviens fort, pour toujours. »**

C'est la réponse à « pourquoi j'irais là, au lieu de farmer ailleurs ? ». Partout ailleurs, l'encre devient des pièces. Là-haut seulement, elle devient de la force.

![Plan de la cité](cite.svg)

## 1. La boucle

1. On remplit ses pots, dans le ciel ou n'importe où.
2. **Pots pleins, on choisit : vendre son encre, ou l'apporter à la cité.** Jusqu'ici, elle n'avait qu'une destination.
3. On la porte par la route que l'on peint. Tomber en renverse la moitié ; sous l'orage, la route tient 3,5 fois moins longtemps.
4. Au pied du bâtiment, on tient le bouton : la troupe grimpe au mur et la couleur monte. Un étage plein donne aussitôt sa force, partout dans le monde.
5. Pots vides, on saute dans le vide : un nuage ramène au départ en 1,7 s. Il n'y a plus rien à perdre, le retour est donc gratuit.

### Les quatre bâtiments

| Bâtiment | Étages | Ce qu'il donne | Au plafond | Où |
|---|---:|---|---:|---|
| Moulin (Windmill) | 3 | la troupe peint plus vite, + 10 % par étage | + 30 % | île d'arrivée, **sans route** |
| Phare (Lighthouse) | 4 | dessin doré : 4 % de chance de plus par étage qu'un dessin paie 5 fois plus | 16 % | rocher de l'est |
| Beffroi (Bell Tower) | 3 | chance de néon dans une boulette : 1,5, 2, puis 3 %, au lieu de 1 | 3 % | rocher de l'ouest |
| **Château (Castle)** | 6 | l'encre vendue rapporte + 10, 20, 35, 50, 70, puis 100 % | **x2** | île du nord |

- **Dessin doré** : il emplit les pots, il ne donne pas de pièces à côté. Il ne se cumule pas avec le x7 de Radin, le plus grand des deux compte (règle à écrire ; la mesure ne la contient pas).
- **Le beffroi ne change pas le revenu.** À 100 000 pièces la boulette, un néon coûte en moyenne 10 millions de pièces à 1 %, et 3,3 à 3 % (calculé). C'est la statistique du collectionneur. Le pourcentage affiché au kiosque suit.
- **Écartée : la contenance des pots.** + 40 % n'apportent que 3 % de revenu (mesuré) : un bâtiment entier pour cela décevrait.
- Un bâtiment fini s'anime : les ailes du moulin tournent, le phare éclaire l'orage, la cloche sonne, le château ouvre les yeux.

### Ce que cela vaut

Une tournée, pots de 30 000, premier jour (mesuré, `Road` et `Bot`) :

| Tournée | Encre livrée | Durée |
|---|---:|---:|
| Cerfs-volants → cuve ou moulin | 30 000 | 130 s |
| Cerfs-volants → phare ou beffroi, puis saut | 27 000 | 138 s |
| Cour → château | 30 000 | 92 s |
| Cour → cuve, puis retour à la cour | 21 600 | 110 s |

**La cour du château est la page la plus riche, mais elle n'a pas de cuve.** Vendre son encre y rapporte 11 700 par minute, contre 13 800 aux cerfs-volants : on vient à la cour pour peindre le château, on reste aux cerfs-volants pour vendre. Choisir sa page, c'est choisir ce qu'on fait de son encre.

Prix des étages, dans l'ordre d'un joueur raisonnable (calculé d'après les mesures ; remboursement : encre versée, au prix où on l'aurait vendue, divisée par les pièces gagnées en plus) :

| Étage | Encre | À peindre | Remboursé en |
|---|---:|---:|---:|
| Moulin 1 | 20 000 | 1,4 min | **28 min** |
| Phare 1 | 40 000 | 3 min | 41 min |
| Château 1 | 80 000 | 3 min | 51 min |
| Moulin 2 ; phare 2 | 30 000 ; 55 000 | 2 ; 4 min | 59 ; 88 min |
| Château 2 | 150 000 | 5 min | 98 min |
| Phare 3 ; moulin 3 | 70 000 ; 50 000 | 5 ; 3 min | 129 ; 141 min |
| Château 3 | 350 000 | 11 min | 157 min |
| Phare 4 ; château 4 | 110 000 ; 500 000 | 7 ; 15 min | 3 h 50 ; 4 h 05 |
| Château 5 | 800 000 | 24 min | 5 h 25 |
| Château 6 | 1 500 000 | 46 min | **7 h 45** |
| Beffroi 1, 2, 3 | 100 000 ; 250 000 ; 500 000 | 7 ; 16 ; 30 min | ne paie pas en pièces |

- **En tout 4,7 millions d'encre** : 3 h à ne faire que cela, environ 6 h en vendant la moitié du temps. Revenu de 20 600 à 43 300 pièces par minute, soit x2,1.
- **Un effet mesuré est petit** : moulin + 5, 9 puis 11 % d'encre ; phare + 7 % au premier étage, + 20 % au dernier. L'erreur est de 1 à 2 %, donc le remboursement d'un petit étage est un ordre de grandeur.
- **Limites de `tests/lib/Combo`** : troupe + 30 % et doré à 20 % (plus que le plafond, casque de [fossil.md](fossil.md) compris), 2 équipes fortes sur 5 pages, monstres et grands décors compris : **aucun dépassement**. À refaire avec `tools/combos.luau equipes` une fois les règles écrites.

## 2. Pourquoi celle-ci : trois mécaniques face à face

### L'attaque de la cité à repeindre

**« C'est le décor à colorier, en plus grand. »** Le geste est le même, et le code partira de `Scenery`. Ce qui change :

| | Décor d'aujourd'hui (`Balance.scenery`) | La cité |
|---|---|---|
| Combien | 10 objets, 50 à 3 500 encre, un seul voyage | 16 étages, 20 000 à 1,5 million |
| Effet | sur place : une averse, une pizza, un saut | partout et toujours, sur tout ce qu'on gagne |
| Trajet | on passe devant | on porte son chargement, on peut le perdre |
| Choix | aucun : trop petit pour y penser | à chaque pot plein : vendre ou peindre |

Les deux dernières lignes font toute la différence. **Si, à l'essai, le bêta-testeur ne se demande jamais s'il vend ou s'il peint, la critique est juste et il faut arrêter.** C'est ce que doit montrer la boucle grise, avant la moindre image.

**« C'est une boutique où l'on paie en encre. »** Vrai pour le calcul, pas pour le joueur : on paie en route et par morceaux, on voit ce qu'on a payé, et le lieu garde la trace.

**« Et quand tout est peint ? »** La cité s'arrête : le château se réveille, la fête éclate, puis il ne reste que deux bonnes pages, l'orage et la collection. C'est à plus de 8 h de jeu. Prolongement simple : une **couche d'or** par-dessus, mêmes bâtiments, prix plus hauts,
effets deux fois plus petits. C'est la même chose en plus cher : à ne faire que si des joueurs y arrivent avant la zone suivante.

### B. Le marché du ciel

« Là-haut, on m'achète mon encre plus cher. » Un marchand passe des commandes : 30 000 encre sans tomber, payées davantage.

- **Pour** : comprise en une seconde, sans fin, presque rien à dessiner, et la route a un sens.
- **Contre** : ce n'est qu'un multiplicateur. La route mange 14 % : payée x1,2, l'encre ne rapporte que 3 % de plus et personne ne monte ; à x1,5, c'est + 29 % et plus personne ne redescend (calculé). Rien ne se voit changer, aucun but au bout. Écartée.

### C. La chasse à l'orage

« Quand l'orage passe sur ma page, mes dessins deviennent en or. » Il se promène, on le suit, et il fait fondre la route de qui le suit.

- **Pour** : la plus vivante des trois ; le danger devient une envie ; elle ne s'épuise pas.
- **Contre** : c'est une boombox qui se déplace (un multiplicateur de quelques secondes, dont on a déjà dû limiter la durée), on l'attend au lieu de choisir, et elle n'a pas de but long. Coût en règles élevé. Écartée comme boucle ; **l'orage qui se pose devient le mini-boss**.

**Verdict : la cité.** Seule des trois, elle donne à la fois un choix, un but de plusieurs heures et une trace visible. Sa nouveauté est dans la destination de l'encre, pas dans le geste : c'est son point faible.

## 3. Y aller, en revenir

**Le haricot géant, son idée.** Au milieu de la place, entre les ateliers et le parc, (0 ; 66) : un carré de terre, une petite plante endormie, des barricades et un chiffre. Le château est juste derrière, dans le ciel, au même axe : on voit les deux dès la première minute.

1. **17 gribouillis trouvés** : les barricades tombent.
2. On peint la plante : **90 000 encre en trois poussées** (20 000, 30 000, 40 000), soit 9 min environ. Elle dépasse les toits, puis les nuages. C'est la première fois qu'on choisit de ne pas vendre, à deux pas de sa cuve et sans rien risquer : le haricot apprend la cité.
3. **Monter** : on saute sur la feuille du bas ; elle file le long de la tige et lance dans les nuages. 3 s, comme un lance-pierres (`shared/Sling`). Pas d'échelle : au dixième voyage, elle lasserait.
4. **Redescendre** : un toboggan de nuage, à côté de la cuve de là-haut, ramène devant son atelier en 3 s. Une cuve dans la cité permet de vendre sans redescendre.

L'éternuement de la baleine reste ce qu'il est, et ne mène plus au ciel.

**Le chiffre : 17.** Il existe 18 gribouillis, dont 3 néons. Trois des quatre nouveaux sortent du kiosque dès The Deep End ouverte : cela fait **18 sans aucun néon pour 17 demandés**. Joué sur 6 parties, **chance de néon mise à zéro**, prix de `fossil.md` : le 17e arrive entre 124 et 155 min, 139 au milieu,
dans les 6. À 16, la porte s'ouvrirait 25 min après The Deep End : trop tôt. À 18, plus aucune place d'avance.

**Sans néon ni chance**, on entre donc, et le moulin est sur l'île d'arrivée : 20 000 encre, sans route, en deux voyages avec des pots de 18 000.

## 4. La zone

344 × 334 studs, dont 46 000 studs carrés de sol (The Deep End : 37 000). Au nord du monde, hauteur 80, **jamais au-dessus d'un autre sol** : `Layout.groundAt` ne connaît pas les étages. L'essai gris est au sud, dans le dos des ateliers : il faut le déplacer.

| Quartier | Milieu ; taille | Ce qu'on y trouve |
|---|---|---|
| **L'arrivée** | (0 ; -560) ; 192 × 128 | cuve, toboggan, Cloud Shop, Loopy, le moulin, page des cerfs-volants |
| **Le château** | (0 ; -772) ; 144 × 116 | la cour, et le château, 90 studs de haut |
| Rocher du phare | (150 ; -690) ; 44 × 44 | 61 studs de vide, 10 % des pots |
| Rocher du beffroi | (-150 ; -700) ; 44 × 44 | 67 studs de vide, 11 % des pots |

Vers le château : 14 % des pots tout droit, sous l'orage ; 11 % par deux îlots, à l'écart. **Vu des ateliers**, le château va de 4 à 9° au-dessus de l'horizon, juste sous le bord de l'écran (calculé). Il y est petit : un dixième de la largeur. À contrôler dans Studio avant de fixer la hauteur.

| Page | Taille | Dessins | `work` ; `gain` ; `prize` | Revenu |
|---|---|---|---|---:|
| `kites`, les cerfs-volants | 120 × 76 | 14 petits, 7 moyens, grand dessin | 4,6 ; 1,40 ; 9 000 | 21 100, soit + 24 % sur la prairie (17 000) |
| `court`, la cour | 84 × 60 | 10 petits, 5 moyens, ni boombox ni grand dessin | 5 ; 1,70 ; - | 22 800, si elle avait une cuve |

Revenus mesurés à équipement égal (baignoire, 8 parties), avec deux monstres par page et les dessins de la mer à la place des nouveaux.

- **Dessins** : cerf-volant, avion en papier, montgolfière, oiseau à casquette, soucoupe. **Grand dessin** : un dragon-cerf-volant qui a le vertige.
- **Loopy**, aviatrice dans un avion en papier, qui a le vertige elle aussi. Cinq quêtes : finir un étage du moulin ; atteindre la cour ; livrer des pots pleins sans tomber ; battre 4 Kite Bullies ; chasser l'orage du château.
- **Monstre** : Kite Bully, cerf-volant à dents qui tire en piqué. Jamais sur la route : l'orage suffit.
- **Mini-boss : Big Grumble**, l'orage. Toutes les 12 min passées dans la cité, il se pose sur une page, annoncé 20 s avant par son ombre et un grondement. La troupe et le joueur le battent en 40 s environ ; parti ou perdu, il n'enlève rien. Il laisse 3 trombones, et une boulette une fois sur quatre.
  Pas de matériau nouveau : une troisième monnaie à expliquer pour rien. Pendant ce temps, la route est sans danger. Durée et butin non mesurés.
- **Gribouillis** : Vrill (feutre, file tout droit), Ouate (aquarelle, peinture fraîche plus longue) et Bizou (aquarelle, pique 5 dessins) dès la mer ; Flash (néon, zigzague) au ciel. Aucun n'agit sur la route. Forces à régler avec `tools/moves.luau`, puis `tools/combos.luau`.
- **Cloud Shop** : pots 100 000 (600 000 pièces), pinceau Cloud Roller (1,5 M), pots 200 000 (3 M). En vendant la moitié du temps : environ 55, 105, puis 165 min d'écart (calculé). Effet du pinceau non mesuré.

### Cacher le dessous des îles

Il a vu des plateformes grises sous « 2-3 ovales ». Quatre règles :

1. **Le sol est mince et rentré de 6 studs** sous les nuages : de nulle part on n'en voit la tranche.
2. **Deux rangs de touffes en quinconce** autour de chaque bord, une tous les 14 studs : images fixes à deux faces, pas des boules. Le rang du haut dépasse le sol de 2 studs, celui du bas pend sous l'île.
3. **De grosses touffes pendent** sous chaque île, pour la vue d'en bas et de la route.
4. **Une mer de nuages** à 20 studs plus bas ferme la vue : ni le vide, ni les collines d'horizon.

Soit environ **290 pièces** (240 touffes, 24 dessous, 24 pour la mer) et 3 images partagées. Fixes, elles ne coûtent pas de calcul à chaque image, contrairement aux cartes de `CardView`. Images par seconde : non mesuré, à comparer aux 59 d'aujourd'hui dès la boucle grise.

## 5. Images et lots

**57 images.** Lieu, 20 : quatre bâtiments au trait et en couleur (8), nuages (4), haricot et barricades (4), toboggan, boutique, orage (2). Vivant, 37 : cinq dessins (10), grand dessin (12), Kite Bully (3), Big Grumble (3), Loopy (1), quatre gribouillis (8).

| Lot | Contenu | Studio | Dépend de |
|---|---|---|---|
| 1. Socle | zone, bâtiments, encre versée, statistiques, sauvegarde ; un joueur simulé qui fait la tournée | non | son « oui » |
| 2. **Boucle grise** | haricot, route, moulin et château gris ; **il l'essaie avant la suite** | oui | 1 |
| 3. Images | les 57 | non | 2 |
| 4. La cité | îles, nuages, château, boutique, haricot fini | oui | 2, 3 |
| 5. Règles | gribouillis, monstre, mini-boss, quêtes | non | 1 |
| 6. Ce qu'on voit | gribouillis, monstre, mini-boss, Loopy | oui | 3, 5 |
| 7. Réglage | prix, porte, partie entière | non | tous |

**Version réduite**, environ la moitié des images : l'arrivée et le château seulement, moulin et trois étages du château, une page neuve, deux gribouillis (porte à 16), ni phare, ni beffroi, ni mini-boss. La phrase du début reste vraie.

## 6. La route : règles gardées et pièges

Réglages dans `Balance.road` : portée 16 studs, largeur 10, 0,16 % de la contenance des pots par stud, 6 s avant de tomber, moitié de l'encre perdue en tombant. L'essai gris actuel : [ciel.svg](ciel.svg), `tools/ciel.luau`.

- **Le prix est une part des pots, pas une somme** : une somme fixe ne pèserait plus rien avec de grands pots.
- **Une page est à 16 studs au moins d'un bord d'où part la route** : sinon, peindre un dessin en pose.
- **Le client pose, le serveur juge**, avec 0,6 s et 2 studs de tolérance : sans cela, on tombe à travers sa propre route.
- **L'orage n'est pas répliqué** : sa place se calcule d'une horloge commune.
- **La troupe suit la trace** (`shared/Tail`) : en l'entourant, elle marchait dans le vide.
- **La caméra monte de 12 studs** sur la route : sans cela, les pots cachent ce que l'on peint.
- **Rejeté** : la chute gratuite, pots pleins ; des îlots alignés sur la ligne droite (aucun choix) ; un texte pour prévenir de la panne.

## 7. Trois mini-jeux, pour plus tard (#150)

Aucun n'entre dans la première version. Chacun dure moins d'une minute, se quitte en marchant, et ne fait rien perdre.

1. **Le labyrinthe qui s'efface.** Un labyrinthe dessiné au sol, sur le parking de la ville. On le voit en entier 3 s, puis il pâlit et l'on avance de mémoire. Au centre, un trombone. Un nouveau tracé toutes les 10 min.
2. **Le trait sans lever la main.** Un grand dessin en pointillés : on le suit en courant, d'un seul trait, avant que l'encre sèche. Réussi, il se lève et s'envole. Plus on est près de la ligne, plus il paie. C'est le plus proche du jeu.
3. **Un, deux, trois, Mamie.** Mamie Bombe tourne le dos : on avance vers sa bombe de peinture. Elle se retourne : on s'arrête, troupe comprise. Pris, on repart du début, avec un « Ha! ». Arrivé, elle repeint la page d'à côté. Drôle seul, bien mieux à quatre.
