# Le Fossil Shop : un planeur et une queue de dinosaure

24 décembre 2026, issue #147. **Construit** le même jour, vu dans Studio sur PC et Galaxy A06. Avant, la boutique de la colline ne vendait que des pots (32 000) et des bottes-fusées (50 000), et la deuxième heure se finissait par une longue attente avant la vanne.

| Article | Prix | Effet | Phrase à l'écran | Où il se voit |
|---|---:|---|---|---|
| **Paper Glider**, planeur | 15 000 | planer de la colline jusqu'à son atelier | Glide home from the hill | aile en papier plié dans le dos, ouverte en vol |
| **Dino Tail**, queue de dinosaure | 40 000 | l'encre vendue rapporte 12 % de plus, pour toujours | Ink sells for 12% more | accrochée à la ceinture, sous les pots ; elle se balance en marchant |

L'encre mieux vendue est aussi la statistique du château de la cité ([ciel.md](ciel.md)) : on la découvre ici, on la retrouve là-haut. Les deux s'ajoutent (12 % et 20 % font 32 %), elles ne se multiplient pas. Elles comptent dans le plafond commun : revenu total x1,5 au plus.

**Un seul achat de chaque**, donc pas de paliers. `Wallet.sellBonus` rend la somme des parts : **toute nouvelle source s'y ajoute, nulle part ailleurs**. L'encre reste une monnaie entière : `Wallet.pour` garde la fraction de pièce d'un pas à l'autre, et d'un versement au suivant.

## Le planeur

- **Ouvrir** : un second saut, en l'air, à plus de 10 studs du sol, sous soi ou jusqu'à 14 studs devant (au bord de la colline, un mur invisible retient encore). Le refaire le ferme. Sur téléphone, le même bouton de saut. Jamais pendant un saut de rampe ou de lance-pierres.
- **Il se replie seul** au ras du sol, contre un mur, ou s'il cesse de descendre : jamais accroché.
- **Voler** : 45 studs par seconde, 5 de chute. Du nid (y 44), il porte à 459 studs ; l'atelier le plus loin est à 386 (calculé). De la prairie (y 36), à 390 : on part de son bord ouest ou du nid, pas de la porte.
- **Ce qu'il fait gagner** : du nid, moins de 9 s de vol au lieu de 28 à 32 s de marche. Depuis le milieu de la prairie, élan compris, 12 à 13 s au lieu de 25 à 28 (estimé sur le tracé).
- **Un seul article, pas deux.** Bee Swarm vend d'abord un parachute lent, puis un planeur rapide ([bss-outils-equipement.md](../research/bss-outils-equipement.md), § 5.5). Un parachute plus lent que la marche ne servirait à rien ici.
- **La troupe suit en avions de papier**, comme derrière un lance-pierres. On ne peint pas en vol.

### Ce qu'il n'a pas le droit de faire

1. **Passer une porte fermée.** De la colline, il ne mène qu'à des zones déjà ouvertes, sauf The Deep End. Le serveur refuse d'atterrir dans une zone fermée (`Zones.allows`) et ramène au point de départ.
2. **Remonter.** Il descend toujours : ni gain de hauteur, ni élan repris.
3. **Sauver d'une chute dans le ciel.** Il reste plié dans la cité, « trop de vent » : sinon la route ne risque plus rien. Pour redescendre, il y a le toboggan.
4. **Voler sans contrôle.** Le client vole, le serveur vérifie (`server/Glider`) : il ne juge que des totaux depuis l'ouverture (distance, hauteur perdue), jamais un pas, car les places arrivent en retard et par paquets. Replier et rouvrir ne remet pas ce compte à zéro.

The Deep End lui reste fermé même une fois ouvert : on y descend par la vanne.

### Jamais coincé

- **Le trajet est libre** : du nid à chacun des quatre ateliers, ni immeuble, ni château d'eau, ni mur, à trois studs près (test `GliderWorld`). Du bord ouest de la prairie, on frôle les toits au pied de la colline.
- **Les murs qui s'ouvrent** pendant un vol portent `glide` dans `Layout.WALLS`. Le tour du monde, le bassin et le fond de la mer restent fermés. Ils ne se referment pas sur un joueur qui est dedans.
- **Tombé là où l'on ne marche pas** (rivière, ravin, bassin, cour derrière les ateliers) : un nuage le pose sur la page ouverte la plus proche, sans rien renverser. Cela vaut aussi plus tard, à pied : qui descend d'une clôture dans la rivière en est sorti.
- **Partout ailleurs, toits compris, on rentre à pied** : vérifié case par case sur toute la carte. Une construction de plus qui créerait un trou fait échouer ce test ; le trou s'ajoute à `PITS` (`shared/Glide`).

## Ce que cela change (mesuré)

Bon joueur, les mêmes 18 parties avant et après, avec les vraies règles (`tools/rythme.luau`) ; au milieu, et les deux extrêmes :

| | Plus longue attente, 2e heure | Porte à 14 |
|---|---:|---:|
| Avant | 11,9 min (5,6 à 15,2) | 114 min (97 à 122) |
| **Les deux articles, et les dernières boulettes moins chères** | **8,2 (5,7 à 11,0)** | **103,4 (91 à 119)** |
| But | moins de 10 : 17 parties sur 18 | avant 110 : 11 sur 18 |

Mine renforcée (#146) compte dans la seconde ligne ; sans elle : 9,0 et 103,5. Le planeur s'achète à 72 min, la queue à 79. Le joueur simulé rentre une dizaine de fois par partie en planant ; sur 175 vols, le serveur ne l'a jamais ramené à tort. **Sur un appareil lent, il le faisait** : la physique y prend du retard (88 % du temps réel à 20 images par seconde, mesuré), le joueur arrivait trop haut pour la montre du serveur, et le nuage le renvoyait à la colline juste avant son atelier. Le serveur ne compte plus que 60 % du temps (`SLOW`, `server/Glider`) ; la distance parcourue, elle, est jugée comme avant.

- **Prix des boulettes à changer avec** : quand on a trouvé 11, 12, puis 13 gribouillis, **45 000, 60 000, 80 000** au lieu de 60 000, 80 000, 100 000 (`Balance.boulettes.prices`). Sans cela, l'argent des articles manque aux boulettes et la porte recule : 122 min avec trois articles à 82 000 en tout.
- **Limites** : le but est tenu au milieu, pas dans toutes les parties. Le joueur simulé ne plane que pour aller verser.

### Quel effet se sent ? Revenu au moment de l'achat, trajets compris

| Effet essayé | Colline, pots de 18 000 | Mer, pots de 30 000 | Verdict |
|---|---:|---:|---|
| **Encre vendue + 12 %** | **+ 6,6 %** | **+ 5,8 %** | gardé |
| Pots + 15 % (un sac) | + 4,7 % | + 0,9 % | écarté |
| Troupe + 10 % | + 2,0 % | + 2,0 % | écarté |
| Dessin doré, 4 % (un casque) | + 0,5 % | + 2,0 % | écarté |
| Coups de monstre deux fois plus faibles (un casque) | 0 | 0 | écarté : aucun KO, même sans lui |

6 à 8 parties par case, erreur de 1 à 2 %. Peindre plus vite se perd en trajets sur la colline ; vendre plus cher ne s'y perd jamais.

## Où c'est

- **Règles** : `Balance.gliders`, `tails` et `glide` ; `shared/Glide` (ouvrir, tourner, se poser), `server/Glider` (juger), `client/GlideView` (voler), `GearView` (porter), `TroopView.glide` (la troupe en avions de papier).
- **Modèles** : `GliderModel`, des feuilles d'un seul pli cernées au feutre ; `TailModel`, des boules serrées qui ne font qu'une forme. Aucune image. Sur l'étagère, la queue est **couchée de profil** : dressée, on y voyait une chenille.
- **Ouvert, le planeur se cabre** (`RISE`) : à plat, son joueur, derrière et au-dessus, ne le voyait que par la tranche.

### Pièges

- **`UserInputService.JumpRequest` ne part pas au doigt pour un appui en l'air** (vu sur l'émulateur du Galaxy A06). Écouter le bouton (`JumpButton`) et les touches elles-mêmes.
- **Contre un mur, `AssemblyLinearVelocity` annonce toujours la vitesse demandée** par un `LinearVelocity` : comparer les places d'une image à l'autre.
- **Essai tactile par le MCP** : le premier contact ne fait que passer en mode tactile, et deux appuis envoyés d'un coup arrivent espacés de 0,3 à 0,6 s.
