# Le Fossil Shop : un planeur et une queue de dinosaure

24 décembre 2026, issue #147. **C'est un plan, rien n'est construit.** Aujourd'hui, la boutique de la colline ne vend que des pots (32 000) et des bottes-fusées (50 000), et la deuxième heure se finit par une longue attente avant la vanne.

| Article | Prix | Effet | Phrase à l'écran | Où il se voit |
|---|---:|---|---|---|
| **Paper Glider**, planeur | 15 000 | planer de la colline jusqu'à son atelier | Glide home from the hill | aile en papier plié dans le dos, ouverte en vol |
| **Dino Tail**, queue de dinosaure | 40 000 | l'encre vendue rapporte 12 % de plus, pour toujours | Ink sells for 12% more | accrochée à la ceinture, sous les pots ; elle se balance en marchant |

L'encre mieux vendue est aussi la statistique du château de la cité ([ciel.md](ciel.md)) : on la découvre ici, on la retrouve là-haut. Les deux s'ajoutent (12 % et 20 % font 32 %), elles ne se multiplient pas. Elles comptent dans le plafond commun : revenu total x1,5 au plus.

**Un seul achat de chaque**, donc pas de paliers. L'encre reste une monnaie entière : `Wallet.pour` doit garder la fraction de pièce d'un pas à l'autre, comme `pourPart`, sinon l'arrondi mange une partie des 12 %.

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
| **Les deux articles, et les dernières boulettes moins chères** | **8,6 (5,6 à 10,1)** | **109 (95 à 118)** |
| But | moins de 10 | avant 110 |

- **Prix des boulettes à changer avec** : quand on a trouvé 11, 12, puis 13 gribouillis, **45 000, 60 000, 80 000** au lieu de 60 000, 80 000, 100 000 (`Balance.boulettes.prices`). Sans cela, l'argent des articles manque aux boulettes et la porte recule : 122 min avec trois articles à 82 000 en tout.
- **Limites** : le vol est simulé par un retour de 10 s, un peu trop généreux. Six parties, c'est peu : à rejouer sur 18 avec les vraies règles.

### Quel effet se sent ? Revenu au moment de l'achat, trajets compris

| Effet essayé | Colline, pots de 18 000 | Mer, pots de 30 000 | Verdict |
|---|---:|---:|---|
| **Encre vendue + 12 %** | **+ 6,6 %** | **+ 5,8 %** | gardé |
| Pots + 15 % (un sac) | + 4,7 % | + 0,9 % | écarté |
| Troupe + 10 % | + 2,0 % | + 2,0 % | écarté |
| Dessin doré, 4 % (un casque) | + 0,5 % | + 2,0 % | écarté |
| Coups de monstre deux fois plus faibles (un casque) | 0 | 0 | écarté : aucun KO, même sans lui |

6 à 8 parties par case, erreur de 1 à 2 %. Peindre plus vite se perd en trajets sur la colline ; vendre plus cher ne s'y perd jamais.

## À construire

Un lot, Studio à la fin : le planeur (règle, vol, contrôle), la queue portée, deux places sur les étagères, la sauvegarde, le prix de vente (`Wallet.pour`), les trois prix de boulettes. **Images** : aucune, ce sont des modèles de pièces. Le prix de vente ne touche ni aux dessins ni à la troupe : rien à refaire avec `tools/combos.luau`.
