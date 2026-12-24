# Le Fossil Shop : un planeur, un casque, un sac

24 décembre 2026, issue #147. **C'est un plan, rien n'est construit.** Aujourd'hui, la boutique de la colline ne vend que des pots (32 000) et des bottes-fusées (50 000), et la deuxième heure se finit par une longue attente avant la vanne.

| Article | Prix | Effet | Où il se voit |
|---|---:|---|---|
| **Paper Glider**, planeur | 12 000 | planer de la colline jusqu'à son atelier | aile en papier plié, rangée dans le dos, ouverte en vol |
| **Skull Helmet**, casque de dinosaure | 25 000 | **dessin doré** : 2 % de chance qu'un dessin paie 5 fois plus | sur la tête |
| **Bone Backpack**, sac en os | 45 000 | pots + 15 %, pour toujours | sous les pots |

Le dessin doré est la statistique du phare de la cité ([ciel.md](ciel.md)) : on la découvre ici, on la retrouve là-haut. Le sac agrandit une chose déjà connue. Il n'y a donc qu'une seule règle nouvelle à apprendre.

## Le planeur

- **Ouvrir** : un second saut, en l'air, à plus de 10 studs du sol. Le refaire le ferme. Sur téléphone, le même bouton de saut.
- **Voler** : 45 studs par seconde, 5 de chute. Du nid (y 44), il porte à 459 studs ; l'atelier le plus loin est à 386 (calculé). De la prairie (y 36), à 390 : on part de son bord ouest ou du nid, pas de la porte.
- **Ce qu'il fait gagner** : du nid, moins de 9 s de vol au lieu de 28 à 32 s de marche. Depuis le milieu de la prairie, élan compris, 12 à 13 s au lieu de 25 à 28 (estimé sur le tracé).
- **Un seul article, pas deux.** Bee Swarm vend d'abord un parachute lent, puis un planeur rapide ([bss-outils-equipement.md](../research/bss-outils-equipement.md), § 5.5). Un parachute plus lent que la marche ne servirait à rien ici.
- **La troupe suit en avions de papier**, comme derrière un lance-pierres. On ne peint pas en vol.

### Ce qu'il n'a pas le droit de faire

1. **Passer une porte fermée.** De la colline, il ne mène qu'à des zones déjà ouvertes, sauf The Deep End. Le serveur refuse d'atterrir dans une zone fermée (`Zones.allows`) et ramène au point de départ.
2. **Remonter.** Il descend toujours : ni gain de hauteur, ni élan repris.
3. **Sauver d'une chute dans le ciel.** Il reste plié dans la cité, « trop de vent » : sinon la route ne risque plus rien. Pour redescendre, il y a le toboggan.
4. **Voler sans contrôle.** Le client vole, le serveur vérifie la vitesse et la pente, comme pour `Boost`, `Sling` et `Sneeze`.

**À prévoir** : les murs invisibles du bord de la colline et de la rivière (`Layout.WALLS`) doivent s'ouvrir pendant le vol, comme `Bank` pendant un saut de rampe. Immeubles et château d'eau sur le trajet : non vérifiés.

## Ce que cela change (mesuré)

Bon joueur, les mêmes 6 parties à chaque fois ; au milieu, et les deux extrêmes :

| | Plus longue attente, 2e heure | Porte à 14 |
|---|---:|---:|
| Aujourd'hui | 12,5 min (8,1 à 14,2) | 117 min (103 à 122) |
| Les trois articles | 9,8 (7,2 à 14,1) | 122 (96 à plus de 128) |
| **Les trois, et les dernières boulettes moins chères** | **8,8 (6,6 à 12,7)** | **109 (99 à 114)** |
| But | moins de 10 | avant 110 |

- **Les articles seuls retardent la porte** : 82 000 pièces qui n'achètent pas de boulettes. Il faut donc baisser le prix de la boulette quand on a trouvé 11, 12, puis 13 gribouillis : **45 000, 60 000, 80 000**, au lieu de 60 000, 80 000, 100 000.
- **Essayé, rejeté** : 25 000, 45 000 et 70 000 pour les trois articles. L'attente tombe à 10,5 min, mais une partie sur six n'ouvre pas la porte en 130 min.
- **Limites** : le vol est simulé par un retour de 10 s, un peu trop généreux. Six parties, c'est peu : à rejouer sur 18 avec les vraies règles. Le pire cas reste à 12,7 min.

## À construire

Un lot, Studio à la fin : le planeur (règle, vol, contrôle), casque et sac portés, trois places sur les étagères, sauvegarde, dessin doré (`server/Page`, son éclat à l'écran), prix des boulettes. **Images** : aucune, ce sont des modèles de pièces. Le dessin doré passe ensuite par `tools/combos.luau`.
