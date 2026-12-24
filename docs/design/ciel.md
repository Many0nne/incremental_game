# The Sky : peindre son chemin dans le vide

24 décembre 2026, issue #141. **La route est jouable dans Studio, en formes grises ; tout le reste est un plan.** Rien ne se construit avant que le bêta-testeur ait essayé la route. « Mesuré » : `tools/ciel.luau` ou Studio. « Estimé » : calculé, à
rejouer une fois le rythme (#138) intégré. Le reste est un choix.

**En deux phrases** : entre les îles de nuages, il n'y a pas de sol ; le pinceau en pose un, qui boit l'encre des pots, craque et tombe. L'encre est à la fois le chemin et l'argent : plus on va loin, plus on gagne, à condition de garder de quoi rentrer.

![Plan des îles](ciel.svg)

En rouge la ligne droite, en bleu le détour par les îlots, en vert l'île proche, en gris là où passe l'orage. Le plan se redessine d'après le code : `lune run tools/ciel.luau plan`.

## 1. La route, telle qu'elle se joue

| Règle | Valeur (`Balance.road`) |
|---|---|
| Se pose là où il n'y a pas de sol, bouton de peinture tenu ; sur une île, on peint les dessins comme partout | portée 16 studs, large de 10 |
| Coûte, puis tombe | 0,16 % de la contenance des pots par stud, soit 29 encre avec 18 000 ; 6 s, dont 1,6 à craquer |
| Pots sous 20 % : elle se rétrécit, sans un mot | de 10 à 5 studs |
| L'orage, un seul, lent, visible de loin | rayon 28, la route y tient 3,5 fois moins longtemps ; un tour en 45 s |
| Tomber : un nuage ramène au départ | la moitié de l'encre portée est perdue, sans flaque |
| Vendre | une cuve sur l'île de départ |

**Un tour complet, pots de 18 000, patins** (mesuré, équipement de deux heures ; « ralenti » : remplissage trois fois plus lent, l'ordre de grandeur visé par #138) :

| Trajet | Aller | Retour | Chute, pots pleins | Rapporté par tour | Par minute, moyen ; bon | Ralenti, moyen ; bon |
|---|---:|---:|---:|---:|---:|---:|
| Proche | 1 212 (7 %) | 1 212 | 9 000 | 15 576 | 8 124 ; 11 106 | 2 921 ; 4 111 |
| Lointaine, tout droit | 5 959 (33 %) | 5 858 | 9 000 | 6 183 | 7 749 ; 9 149 | 3 898 ; 5 070 |
| **Lointaine, par les îlots** | 4 949 (27 %) | 4 848 | 9 000 | 8 203 | **9 719 ; 11 363** | **5 026 ; 6 481** |

« Rapporté » : ce qui devient des pièces, retour payé et de quoi repartir gardé. En jeu, en coupant les coins, le détour a coûté 4 018 à l'aller et 4 410 au retour.

- **La lointaine paie mieux à la minute pour qui passe par les îlots**, et la ligne droite sous l'orage n'est qu'un raccourci cher. Tomber coûte toujours plus que rentrer quand les pots sont pleins.
- Vider ses pots presque vides en sautant reste rentable : c'est voulu, personne n'est jamais coincé.

**Le prix est une part des pots, pas une somme** : 0,16 % de leur contenance par stud, sans les feuilles de Buvard, arrondi à l'encre par pastille (`Road.costFor`, la même fonction chez le joueur et sur le serveur). Une somme fixe ne pèserait plus rien
avec des pots de 400 000, et la décision disparaîtrait. Des pots plus grands rapportent plus, sans jamais rendre la route gratuite.

### Ce que seul un vrai joueur peut dire

1. **Est-ce amusant ?** Trace-t-il un deuxième chemin sans qu'on le lui demande ?
2. **Perdre la moitié de son encre en tombant, est-ce trop dur ?** Rit-il, ou s'arrête-t-il de jouer ? Repli : un quart.
3. **L'orage se comprend-il sans explication ?** Le contourne-t-il dès la deuxième fois ? Repli : la route change de couleur sous la pluie.

## 2. La zone

**L'accès, gagné par le lieu d'avant.** La porte ouverte, la baleine de The Deep End éternue plus fort : le vol finit dans les nuages. Ensuite, un lance-pierres « The Sky » sur la place, comme pour la fête et la colline. On redescend par un toboggan de nuage, à côté de la cuve, jusqu'à son atelier.

**Le chiffre de la porte : 16**, provisoire, à remesurer après #138. Il existe 18 gribouillis, dont 3 néons (Volt, Mégalo, Splaf) : 15 sans aucun néon, un de moins qu'il n'en faut. Deux des quatre nouveaux sortent donc dès The Deep End ouverte : **17 sans néon pour 16 demandés**, une place d'avance. La garantie
contre les doublons (`Balance.boulettes.newAfter`) vaut partout. À 15, il faudrait les avoir tous sans marge si l'on retardait ces deux-là ; à 17, plus de marge du tout.

| Île | Page | Dessins | Gain visé, par rapport au récif | Rôle |
|---|---|---|---:|---|
| Départ | `skyStart`, 48 × 36 | 6 petits | 0,6 | refaire de quoi partir ; cuve, boutique, Loopy |
| Proche | `skyNear`, 56 × 44 | 8 petits, 2 moyens | 1,2 | sans risque, route à 7 % |
| Lointaine | `skyFar`, 72 × 56 | 12 petits, 5 moyens, grand dessin | 3,5 à 4 | la riche, route à 27 ou 33 % |
| Très lointaine, plus tard | - | - | - | au-delà de l'orage, avec les paliers suivants |

- Les gains d'essai (1,1 ; 1,2 ; 7) ne servent qu'à comparer les îles entre elles. Avec le rythme de #138, la lointaine par les îlots rapporte 10 211 pièces par minute à un bon joueur, contre 7 773 pour la proche (+ 31 % ; joueur moyen : + 58 %). Aux gains d'avant, elle n'apportait rien (- 1 %).
  Il faut que la **proche paie déjà plus que le récif**, sinon personne ne monte : pas encore réglé.
- Pas de boombox sur ces petites pages (`equilibrage.md`, « Une petite page peut être en fête sans fin »).
- **Repère géant** : un soleil grognon à lunettes cassées, assis derrière l'île lointaine, tourné vers le sud. On le devine depuis la ville. Il se déride d'un cran à chaque quête de Loopy.
- **Monstre** : `kite`, le Kite Bully, cerf-volant voyou à dents. Il tire en piqué. Vie 160, coup 36, un sur la proche, deux sur la lointaine. **Jamais sur la route** : l'orage suffit.
- **Personnage** : Loopy, aviatrice dans un avion en papier, qui a le vertige. Sur l'île de départ, près du premier trou.

| Quête de Loopy | But | Récompense |
|---|---|---:|
| `loopyFirst` | rejoindre l'île proche | 100 000 |
| `loopyFar` | rejoindre l'île lointaine | 200 000 |
| `loopyHome` | rapporter des pots pleins aux trois quarts sans tomber | 300 000 |
| `loopyKites` | battre 4 Kite Bullies | une boulette |
| `loopyStorm` | traverser l'orage sans tomber, 3 fois | une boulette aquarelle |

## 3. Quatre gribouillis

Règles d'`equilibrage.md` (« Ce qu'un coup n'a pas le droit de faire ») : la main du joueur d'abord, aucun coup n'en déclenche un autre, un effet qui dure a une fin et un souffle, l'encre passe par les pots. **Aucun n'agit sur la route** : elle ne doit jamais
dépendre d'un tirage. Forces à régler avec `tools/moves.luau`, puis les paires avec `tools/combos.luau`.

| `id`, nom | Rareté, encre, famille | Sort | Coup | Point de départ |
|---|---|---|---|---|
| `vrill` Vrill, toupie qui a le tournis | feutre, bleu, peintre | dès la mer | file tout droit et peint ce qu'il croise de commencé | 4 dessins, 1 S |
| `ouate` Ouate, mouton-nuage | aquarelle, violet, supporter | dès la mer | les dessins que **tu** touches restent frais deux fois plus longtemps | 10 s, puis 10 s de souffle |
| `bizou` Bizou, abeille pirate | aquarelle, rouge, bagarreur | au ciel | pique 5 petits dessins autour de toi ; un monstre recule | 1,2 S |
| `flash` Flash, éclair en baskets | néon, jaune, peintre | au ciel | zigzague d'un bout à l'autre de la page | 10 dessins, 5 S |

## 4. Les paliers, en millions

Leçon de Bee Swarm (`bss-rythme.md`, 1 et 4) : la durée vient de la **pente des prix**, pas du nombre de zones, et l'écart entre deux achats doit toujours grandir. Tout se vend à la Cloud Shop. **Tout est estimé**, avec 10 000 pièces nettes par minute à
l'arrivée ; les prix se recalent sur le revenu réel après #138, les écarts non.

| Palier | Prix | Revenu à ce moment, par minute | Écart |
|---|---:|---:|---:|
| Pots, 100 000 | 500 000 | 10 000 | 50 min |
| Pinceau « Cloud Roller », bande large et longue | 1 M | 14 000 | 70 min |
| Pots, 200 000 | 2 M | 20 000 | 100 min |
| Pots, 400 000 | 5 M | 35 000 | 145 min |
| Pinceau suivant, pour la très lointaine | 12 M | 60 000 | 200 min |

- Soit environ 9 h de plus. Entre deux, les crans du pinceau, les cases et les boulettes remplissent l'attente : jamais plus de 15 min sans rien à acheter, à vérifier au simulateur.
- Les quêtes ci-dessus pèsent 600 000 sur les 3,5 M des trois premiers paliers, soit 17 %, plus deux boulettes. C'est **sous les 25 à 35 % visés** : des quêtes répétables combleront l'écart, plutôt que des récompenses gonflées (provisoire, à concevoir après l'avis du bêta-testeur).
- `tests/lib/Bot` doit apprendre à prendre la route avant tout réglage : aucune de ces durées n'est simulée.

## 5. Images et lots

**Lieu, 12** : bord et touffe de nuage, îlot, cuve, toboggan, Cloud Shop, soleil (3 humeurs), orage, nuage qui rattrape, texture de route qui craque. **Vivant, 34** : 5 dessins à 2 images (cerf-volant, avion en papier, montgolfière, oiseau, soucoupe),
grand dessin (12), Kite Bully (3), Loopy (1), 4 gribouillis à 2 images. Pinceau et pots : des modèles de pièces.

| Lot | Contenu | Studio | Dépend de |
|---|---|---|---|
| 0. Avis | le bêta-testeur essaie la route grise | oui | rien |
| 1. Socle | zone au vrai chiffre, données, sauvegarde, joueur simulé sur la route | non | 0, #138 |
| 2. Images | les 46 | non | 0 |
| 3. Règles | quatre coups, monstre, quêtes de Loopy, vol de la baleine | non | 1 |
| 4. Le lieu | îles, soleil, boutique, toboggan, lance-pierres, ciel et musique | oui | 1, 2 |
| 5. Ce qu'on voit | gribouillis, monstre, Loopy, articles | oui | 2, 3 |
| 6. Réglage | paliers, porte à 16, partie entière | oui | tous |

## 6. Pièges rencontrés

- **Un seul sol par point de carte** : les îles sont au sud du monde, jamais au-dessus. `Layout.groundAt` ne connaît pas les étages.
- **Le client pose, le serveur juge** : la route se voit sans attendre, et le serveur garde 0,6 s et 2 studs de tolérance. Sans cela, on tombe à travers sa propre route avec de la latence.
- **L'orage n'est pas répliqué** : sa place se calcule d'une horloge commune, relue une fois par seconde.
- **La troupe suit la trace** (`shared/Tail`) : en l'entourant, elle marchait dans le vide à chaque virage.
- **La caméra monte de 12 studs sur la route** : sans cela, les pots cachent ce que l'on peint.
- **Rejeté** : la chute gratuite (on se jetait dans le vide, pots pleins) ; des îlots alignés sur la ligne droite (10 % d'encre gagnés, donc aucun choix) ; du texte pour prévenir de la panne.
