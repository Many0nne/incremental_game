# Se balader, et continuer après deux heures

23 décembre 2026, issue #77. **Conception, rien n'est construit.** « Mesuré » : simulé avec les vraies règles de 361febe, **avant** les changements du lot A
(boombox, bombes, Buvard, Plume), donc à refaire après lui. « Estimé » : calculé à partir de ces mesures. Le reste est un choix.

## En bref

- Des **trombones** (« paper clips ») sont cachés dans 30 coins du monde. On apprend les places. Rien ne les signale à l'écran.
- **Smudge**, une tache d'encre en imperméable, les reprend au fond de la ruelle. Il a toujours une commande à donner.
- **Quatre objets** : un qui fait progresser le gribouillis qu'on préfère, trois qu'on utilise au bon moment. Aucun ne peint, aucun ne vend d'encre.
- **Treize quêtes** : deux de plus pour chaque personnage, toutes loin de chez lui, et trois pour Smudge.
- Rien contre de l'argent réel, aucune date limite, rien de perdu quand on ne vient pas.

## Où en est le joueur moyen, et ce qu'il lui reste

Mesuré sur 3 parties de 4 h, portes à 3, 6 et 10 comme le prévoit le lot A.

| | 1 h | 2 h | 4 h |
|---|---|---|---|
| Gribouillis trouvés, sur 14 | 9 à 12 | 12 à 14 | 14 |
| Cases | 7 ou 8 | 9 ou 10 | 13 |
| Quêtes rendues, sur 15 | 11 à 15 | 15 | 15 |
| Encre gagnée depuis le début | 156 à 194 k | 514 à 661 k | 1,8 à 2,1 M |
| **Reste aujourd'hui** | la fin de Rocky, l'équipement du Fossil Shop | une case toutes les 20 à 30 min | plus rien à trouver ; une case toutes les 30 min |
| **Reste avec ce document** | 13 quêtes, Smudge, ses commandes, les trombones de 3 ou 4 zones | la moitié des quêtes, les étoiles de ses préférés | étoiles choisies une par une, monstres à moustache, commandes sans fin |

- **Le trou est net** : avec les portes d'aujourd'hui (5 parties), la dernière quête est rendue entre 37 et 47 min. C'est ce qu'il a vécu.
- **Alerte pour le lot A** : à 10 gribouillis, la porte de la colline s'est ouverte à 24, 70 et 107 min. C'est la chance des boulettes qui décide. Deux des quêtes
  ci-dessous donnent donc une boulette **avant** la colline, à qui les fait.

## Smudge, au fond de la ruelle

- **Allure** : une grosse tache d'encre noire qui goutte, deux yeux méfiants, un chapeau mou, un imperméable beige trop long **tenu par des trombones**. Il l'ouvre pour montrer sa
  marchandise, accrochée à la doublure. Noir et beige, il ne se confond pas avec Blot, bleu et tout rond.
- **Caractère** : il nie tout, y compris être là. Il se croit discret et laisse des traces partout. Louche pour rire : il ne vend que de la papeterie.
- **Pourquoi des trombones** : sans eux, son manteau s'ouvre. La raison tient en une phrase et se voit sur lui.
- **Place** : (-145 ; 14), rayon 7, contre les immeubles, à 3 studs de la page `alley` et 9 s de l'atelier. Aucun monstre n'y vient jamais. On y passe en rentrant verser.

> « You didn't see me. I'm a stain. Stains don't talk. »
> « My coat is held by paper clips. No clips, no coat. Nobody wants that. »
> « Is it stolen? No! It's... pre-found. »

On lui parle comme aux autres. Son dialogue a un bouton de plus, « Show me » : il ouvre son manteau, et la fiche des boutiques sert telle quelle, avec un trombone à la place de la pièce.

**Comment on le découvre** : le premier trombone attend près de l'arrêt de bus, à 3 s des ateliers. Une fois ramassé, l'onglet des quêtes (J) gagne une ligne, « Paper clips: someone in the
alley wants these », et le compte. Rien ne s'affiche avant, ni ailleurs. Le panneau « ALLEY » de la rue porte un petit trombone dessiné.

## Les trombones

**Règles.** Chaque joueur a les siens, les autres ne les voient pas.

- Un trombone de plus se cache toutes les **3 min de jeu**, tant qu'il y en a moins de **8** qui attendent. À 8, plus rien ne bouge : on ne perd rien, on n'accumule rien non plus.
- La place est tirée au sort dans les zones ouvertes, à plus de 60 studs du joueur. Une place vidée reste vide **15 min**.
- Un nouveau joueur en a trois en ville : arrêt de bus, canapé, poubelle. Une zone qui s'ouvre en reçoit deux d'un coup, même au-delà de 8.
- On le prend en passant à 4 studs. Il fait 2 studs, jaune, cerné de noir, posé debout. Un petit bruit de métal quand on le prend. Ni lueur, ni clignotement, ni flèche.
- Un monstre battu en laisse un dans **4 %** des cas.

**Les 30 places.** Toutes vérifiées dans le décor bâti (`Built` et `Walk`) : on y va à pied, on en revient, et elles sont à 3 studs au moins d'une page. Ce qui les cache à la caméra
n'est **pas vérifié** : à regarder dans Studio au premier lot.

| Zone | `id` | x ; z | Pourquoi on le trouve |
|---|---|---|---|
| Downtown | `busStop` | 67 ; 66 | derrière l'arrêt de bus, sur le chemin du parc : le premier |
| | `couch` | -125 ; 58 | derrière le canapé du vide-grenier : on fouille toujours un canapé |
| | `alleyBin` | -145 ; -8 | derrière la poubelle qui a des yeux, à deux pas de Smudge |
| | `kioskBack` | -125 ; 90 | dans le dos du kiosque |
| | `artBack` | 131 ; 100 | derrière l'Art Shop, au pied de l'arbre |
| | `hoop` | -103 ; -42 | sous le panier de basket |
| | `tower` | 161 ; -72 | derrière le château d'eau |
| | `riverCorner` | -145 ; -78 | le bout du trottoir, au bord de l'eau |
| | `cliffTrees` | 241 ; 22 | entre les deux arbres et la falaise |
| | `ladderFoot` | 245 ; -34 | au pied de la falaise, plus loin que l'échelle |
| Docks | `jettyEnd` | 9 ; -182 | le bout de la jetée, face à la vanne |
| | `fishing` | -53 ; -170 | à côté du canapé de pêche |
| | `crates` | -125 ; -164 | derrière la pile de caisses |
| | `silo` | -163 ; -164 | derrière le silo de Mamie |
| | `quayWest` | -163 ; -112 | derrière le bus, au bout du quai |
| | `quayEast` | 61 ; -168 | au bord de l'eau, près de la planche à colorier |
| Fair | `overlook` | 257 ; -44 | le balcon sur la ville, sous l'arbre mort |
| | `prizeBack` | 263 ; 144 | à côté du Prize Booth, sous l'arbre |
| | `standsSouth` | 357 ; 142 | derrière les stands du sud |
| | `speakers` | 403 ; 58 | derrière le mur d'enceintes |
| | `wheelBack` | 433 ; 4 | derrière la grande roue |
| | `fairNorth` | 435 ; -54 | le coin le plus loin de la porte |
| | `palisade` | 435 ; 112 | au bout de l'allée des fantômes |
| Hill | `hillEdge` | 247 ; -134 | derrière l'os planté, au bord du vide |
| | `fossilBack` | 419 ; -138 | dans le dos du Fossil Shop |
| | `nestBack` | 181 ; -148 | derrière le nid géant, avec la vue sur la ville |
| | `ferns` | 435 ; -214 | sous les fougères géantes |
| | `bigRock` | 435 ; -304 | derrière le gros rocher |
| | `skeleton` | 331 ; -328 | sous le squelette |
| | `volcano` | 181 ; -314 | derrière le volcan, le plus loin de tous : 32 s de l'atelier |

**Gains par heure de jeu.**

| Source | Trombones par heure | D'où vient le chiffre |
|---|---:|---|
| Cachettes, joueur qui les cherche tous | 20 au plus | un toutes les 3 min |
| Cachettes, joueur qui se détourne parfois | environ 10 | estimé : la moitié |
| Monstres | 1 à 2 | 33 à 42 battus par heure, mesuré, à 4 % |
| Commandes | environ 8 | estimé : quatre par heure, 2 chacune |

Faire le tour d'une zone prend 33 s (quais, fête), 35 s (colline) ou 49 s (ville), mesuré avec les baskets. Tout ramasser coûte donc 5 à 8 min par heure : une promenade, pas un second métier.

## Les objets

Il montre ses quatre objets dès le début, prix compris. On garde **3 exemplaires au plus** de chaque objet de poche : on les utilise, on ne les stocke pas. La poche est un seul bouton, à côté du
carnet, qui n'apparaît qu'avec le premier objet ; sur PC, touches 1, 2, 3.

### 1. Tracing paper (papier calque), 10 trombones : fait progresser un gribouillis choisi

> « Stick it on a scribble. It traces itself, and you get one more copy! »

- On le colle depuis l'écran d'équipe, chez soi. Le gribouillis doit ensuite **finir des dessins que tu as commencés** : 40 (crayon), 50 (feutre), 60 (aquarelle), 80 (néon). Au bout, un
  exemplaire de plus, donc une avancée vers son étoile. Son compte se lit sur sa carte.
- **Durée** : un gribouillis de l'équipe en finit 70 à 150 par heure une fois bien installé (mesuré), donc 20 min à 1 h par feuille.
- **Limites** : une seule feuille à la fois, toutes équipes confondues. Rangé au carnet, le gribouillis garde son compte. Refusé à qui a déjà ses 4 étoiles.
- **Pourquoi il vaut son prix** : après la collection complète, une boulette donne un doublon au hasard. Ici, on choisit.
- **Pire combinaison** : le coller toujours sur Mégalo. Il faut 15 doublons pour 4 étoiles, donc 150 trombones, et cela donne + 40 % de vitesse à **un** gribouillis sur treize. Les dessins
  finis par la pluie, un coup ou le joueur ne comptent pas : rester immobile ne trace rien.

### 2. Wet paint sign (panneau « peinture fraîche »), 2 trombones : on le pose sur la page

> « Put it down. For 30 seconds, x2 drawings around it pay x4! »

- Cercle de 25 studs autour du panneau, dessiné au sol. Seuls comptent les dessins qui auraient payé double : commencés à la main, finis par la troupe pendant qu'ils brillent.
- **Effet mesuré** si le cercle couvrait toute la page, équipe forte de 11 : parc + 79 %, quai + 69 %, prairie + 79 %, nid + 74 %. Trente secondes valent donc au plus 24 s de travail en plus.
- **Limites** : un seul panneau à la fois, et **3 min** entre deux. Toute l'encre passe par les pots : pots pleins, il ne sert à rien. On apprend à le poser les pots vides.
- **Pire combinaison** : Tako (il mouille), Radin (+ 1), fête de boombox et mur d'enceintes. Posé toutes les 3 min sans jamais y manquer, il ajoute 13 % au revenu et coûte 40 trombones par heure, deux fois ce
  qu'on trouve. Le joueur qui s'arrête n'a plus de dessin frais 6 s plus tard, comme aujourd'hui. Radin s'ajoute au x4, il ne le multiplie pas.

### 3. Stencil (pochoir), 1 trombone : on choisit ce que le crayon dessine

> « The big pencil draws your last drawing 8 more times! »

- Les 8 prochains dessins de la même taille que le crayon retrace sur cette page sont celui que le joueur vient de finir. Il sert à finir une quête ou une commande, ou à nourrir les rouges de Mamie.
- **Limites** : jamais une boombox, une bombe ni une zone du grand dessin. Il change le modèle, pas le nombre de dessins ni leur vitesse. Un à la fois, perdu si l'on change de page.
- **Pire combinaison** : Mine, qui finit tous les jumeaux payés double. Mesuré avec une page réduite pour toujours à deux modèles, Mine dans l'équipe : prairie - 1 % (dans le bruit), nid - 54 %, car on perd
  bombes et boombox. Il ne rend donc pas plus riche, il rend plus précis.

### 4. Fake mustache (fausse moustache), 3 trombones : on la colle sur un monstre

> « Stick it on a monster. It gets SO angry, and drops double! »

- Il faut un monstre réveillé, à moins de 20 studs. Il prend sa moustache, 2 niveaux (+ 70 % de vie), et frappe 30 % plus fort. Battu, il laisse **le double de jetons**, et une boulette dans **15 %** des cas au
  lieu de 1 à 3 %.
- **Limites** : une par monstre et par apparition ; il revient au bout de 100 à 240 s comme d'habitude. S'il rentre chez lui ou nous met KO, la moustache est rendue.
- **Pire combinaison** : quatre Bagarreurs (Grumpf, Krok, Piko, Mégalo) sur la colline. Un taille-crayosaure de niveau 9 rapporte alors 2 340 de plus, soit 15 à 20 s de revenu à 2 h. Il y en a trois, qui
  reviennent toutes les 4 min : 45 combats par heure demanderaient 135 trombones. Avec 10 trombones par heure, cela fait une boulette toutes les deux heures.

### Trois idées écartées

- **Le vernis qui empêche de sécher** (la première version du panneau) : mesuré, posé pour toujours, il donne 0 % au nid et + 8 % sur la prairie. La troupe finit déjà presque tout avant 6 s. Un objet
  inutile là où on joue le plus.
- **La gourde d'encre**, à vider n'importe où ou à envoyer à l'atelier : elle remplace les réservoirs et le retour à pied. C'est exactement le défaut de Buvard.
- **Le stylo fou**, qui peint seul 20 s : le jeu joue à la place du joueur.

## Les commandes de Smudge, sans fin

Une à la fois, tirée au sort parmi ce que le joueur peut faire (zone ouverte, couleur présente dans l'équipe), jamais deux fois de suite la même page. **2 trombones** chacune, sans pièces. On peut y renoncer
gratuitement en lui parlant. Elle se suit dans l'onglet J comme une quête. Deux tailles : jusqu'à 6 cases, puis 7 et plus.

| Tâche à l'écran | But, petite puis grande | Temps sur place, d'après les mesures |
|---|---|---|
| Finish {count} drawings in the skatepark | 60 ; 120 | 1 min 30 ; 3 min |
| Finish {count} drawings on the quay | 60 ; 200 | 1 à 3 min ; 2 min |
| Finish {count} drawings on the containers | 80 ; 240 | 1 min ; 2 min |
| Finish {count} drawings on Ghost Alley | 80 ; 240 | 1 à 3 min ; 2 min |
| Finish {count} drawings in the nest | 100 ; 280 | 1 min 30 ; 2 min |
| Finish {count} giant drawings in the park | 1 ; 2 | 3 min pour deux |
| Finish {count} giant drawings at the fair | 1 ; 2 | 4 à 5 min pour deux |
| Finish {count} giant drawings on the hill | 1 ; 2 | 4 à 6 min pour deux |
| Beat {count} monsters by the docks | 2 ; 3 | non mesuré |
| Beat {count} monsters at the fair | 2 ; 3 | non mesuré |
| Get {count} x2 on one page | 15 ; 25 | non mesuré |
| Let your {color}s finish {count} drawings | 8 ; 20 de leur couleur | non mesuré |

> Exemple : « Somebody needs the containers painted. Who? Nobody. Stop asking. »

Six phrases d'introduction suffisent, tirées au sort et sans lien avec la tâche.

## Les quêtes de plus

À la suite de celles de chaque personnage. Récompenses en trombones en plus des pièces ; 131 k pièces au premier lot, soit moins d'un dixième de ce que gagne le joueur moyen entre 1 h et 4 h.

| `id` | Tâche à l'écran | But (`goal`) | Récompense | Envoie | Le prétexte |
|---|---|---|---|---|---|
| `sketTrains` | Paint {count} ghost trains at the fair | `pop`, `kind = train`, 12 | 10 000 + 3 | Fair | il veut une rampe qui roule toute seule |
| `sketPipe` | Fly off the dock pipe {count} times | `boost` depuis `ramp4`, 3 | 12 000 + 3 | Docks | il a parié que personne n'oserait |
| `pigeonCrabs` | Beat {count} Stapler Crabs | `pop`, `monster = crab`, 8 | 12 000 + 3 | Docks | ils ont agrafé sa cravate. Il n'a pas de cravate |
| `pigeonNest` | Finish {count} drawings in the nest | `pop`, `field = nest`, 200 | 25 000 + 4 | Hill | un oiseau sans nid : quelqu'un d'autre a le sien |
| `mamieSkatepark` | Finish {count} drawings in the skatepark | `pop`, `field = skatepark`, 120 | 12 000 + 3 | Downtown, est | « too clean », dit-elle du skatepark |
| `mamieTent` | Finish {count} giant drawings at the fair | `turn`, `field = bigtop`, 3 | **boulette** + 3 | Fair | signer le chapiteau, de l'intérieur |
| `zazaOctopus` | Paint {count} octopuses on the docks | `pop`, `kind = octopus`, 25 | 15 000 + 3 | Docks | elle a vu 25 poulpes. Ou 25 chaussettes |
| `zazaClips` | Find {count} paper clips | `clip`, 6 | 15 000 + 4 | partout | ses cartes ne tiennent plus ensemble |
| `rockyPark` | Finish {count} giant drawings in the park | `turn`, `field = first`, 5 | 30 000 + 4 | Downtown | de son temps, le parc était une flaque |
| `rockyMustache` (lot 2) | Beat {count} monsters with mustaches | `pop`, `angry = true`, 3 | 40 000 + 1 calque | partout | de son temps, les monstres étaient élégants |
| `smudgeClips` | Find {count} paper clips | `clip`, 3 | 1 calque | Downtown | son manteau bâille |
| `smudgeCopy` | Trace {count} scribble | `traced`, 1 | 5 trombones | chez soi | vérifier que sa marchandise marche |
| `smudgeCoat` | Find {count} paper clips | `clip`, 10 | **boulette** | partout | un manteau neuf. Enfin, plus vieux |

- **Les deux boulettes se gagnent avant la colline**, avec un gribouillis nouveau garanti tant qu'il en manque.
- **Durée** : environ 1 h 10 pour les treize, trajets compris. Estimé d'après les cadences mesurées ; `zazaClips` et `smudgeCoat` se font en passant.
- `sketTrains` et `zazaOctopus` n'ont pas de `needs` : le test `Quests` exige qu'un genre demandé existe dans la zone de celui qui le demande. Les dessins sont assez fréquents sans cela.

## La première heure ne bouge pas

Qui n'y touche pas ne perd rien : aucun prix, aucune porte, aucun gain ne dépend des trombones. Qui s'y met tôt gagne au mieux un calque (`smudgeClips`) et deux boulettes, au prix de ses détours : la colline peut alors s'ouvrir plus tôt.
À vérifier au lot 1 : `tools/monde.luau`, avec et sans trombones, portes et achats à 60 min.

## Ce qui s'enregistre

Des champs en plus, absents par défaut : ni nouvelle version, ni migration ([sauvegarde.md](sauvegarde.md)).

| Champ | Contenu |
|---|---|
| `clips` | trombones en poche |
| `clipSpots` | `{ [id] = secondes avant de pouvoir se regarnir, 0 : garnie }`. Les `id` du tableau ne changent jamais |
| `clipWait` | secondes de jeu avant le prochain. Quitter et revenir ne regarnit rien |
| `items` | `{ sheet, sign, stencil, mustache }`, bornés à 3, sauf le calque |
| `trace` | `{ id, count }` : le gribouillis calqué et son compte |
| `order` | `{ kind, field, target, count }` : la commande en cours |

Panneau, pochoir et moustache posés ne s'enregistrent pas : perdus si l'on quitte dans les 30 s.

## Les images : 7

| Lot | À dessiner |
|---|---|
| 1 | Smudge manteau fermé, Smudge manteau ouvert, trombone, papier calque |
| 2 | panneau « peinture fraîche », pochoir, moustache |

Tout le reste existe : fiche de boutique, bulles, onglet, carrés d'effets, cercle au sol, jetons. Le monstre en colère est son image d'attaque avec la moustache par-dessus.

## Ordre de construction

**Lot 1, se joue seul.** Les trombones et leurs places (`shared/Clips` pour les données, `server/Clips` pour les règles, une vue chez le client), Smudge et son manteau avec le seul papier calque, ses commandes, les douze
quêtes sans moustache, la sauvegarde. Il y a déjà de quoi chercher, dépenser et revenir. Tests : chaque place atteinte à pied (`Walk`), plafonds, regarnissage, commande toujours faisable, première heure inchangée.

**Lot 2.** La poche et ses trois objets, leurs carrés en haut à droite (`shared/Buffs`, lot B), `rockyMustache`. À construire **après le lot A** : chaque objet entre dans son banc des combinaisons, et les chiffres
de ce document y sont refaits.

## Points faibles

- **Le prix des objets de poche est le moins sûr.** En encre, un panneau ou une moustache ne vaut que 20 à 25 s de travail. Leur intérêt tient au moment et à la boulette, et cela ne se juge qu'en jouant.
- **Les commandes se ressemblent** : douze phrases, toutes « finis » ou « bats ». Elles donnent une direction, pas une surprise.
- **Une cachette derrière un décor peut rester invisible** à la caméra sur téléphone. Repli : la poser au bord du décor plutôt que derrière.
