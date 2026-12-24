# Se balader, et continuer après deux heures

23 décembre 2026, issue #77. **Lots 1 et 2 construits**, vus dans Studio sur PC et Galaxy A06. « Mesuré » : simulé le 24 décembre 2026 avec les règles
finales du lot A (portes 4, 8 et 11, main du joueur 9 s, coups relevés), 40 parties par profil : `tools/portes.luau 40 180 balade=1` et `tools/portes.luau 40 90`. « Estimé » : calculé à partir de ces mesures. Le reste est un choix.

## Où en est le joueur moyen, et ce qu'il lui reste

Constat de départ, mesuré **avant** le lot A sur 3 parties de 4 h : c'est ce qui a motivé ce document, pas l'état du jeu.

| | 1 h | 2 h | 4 h |
|---|---|---|---|
| Gribouillis trouvés, sur 14 | 9 à 12 | 12 à 14 | 14 |
| Cases | 7 ou 8 | 9 ou 10 | 13 |
| Quêtes rendues, sur 15 | 11 à 15 | 15 | 15 |
| Encre gagnée depuis le début | 156 à 194 k | 514 à 661 k | 1,8 à 2,1 M |
| **Reste aujourd'hui** | la fin de Rocky, l'équipement du Fossil Shop | une case toutes les 20 à 30 min | plus rien à trouver ; une case toutes les 30 min |
| **Reste avec ce document** | 13 quêtes, Smudge, ses commandes, les trombones de 3 ou 4 zones | la moitié des quêtes, les étoiles de ses préférés | étoiles choisies une par une, monstres à moustache, commandes sans fin |

- **Le trou est net** : avec les portes d'aujourd'hui (5 parties), la dernière quête est rendue entre 37 et 47 min. C'est ce qu'il a vécu.
- **La chance des boulettes décidait de la colline** : à 10 gribouillis, elle s'ouvrait à 24, 70 et 107 min. Deux des quêtes ci-dessous donnent donc une boulette, à portée de qui n'a pas encore la colline.

## Smudge, au bord de la ruelle

- **Allure** : une grosse tache d'encre noire qui goutte, deux yeux méfiants, un chapeau mou, un long imperméable beige **tenu par des trombones**, sa marchandise dans la doublure. Blot, lui, est bleu.
- **Caractère** : il nie tout, y compris être là. Il se croit discret et laisse des traces partout. Louche pour rire : il ne vend que de la papeterie.
- **Pourquoi des trombones** : sans eux, son manteau s'ouvre. La raison tient en une phrase et se voit sur lui.
- **Place** : (-113,5 ; 33), rayon 7 : adossé à l'angle de l'immeuble vert, à 5 studs de la page `alley`. Au fond, il ne tenait pas entre la page et les immeubles (`World.spec`). Aucun monstre n'y vient jamais.

> « You didn't see me. I'm a stain. Stains don't talk. »
> « My coat is held by paper clips. No clips, no coat. Nobody wants that. »
> « Is it stolen? No! It's... pre-found. »

On lui parle comme aux autres. Son dialogue a un bouton de plus, « Show me » : il ouvre son manteau, et la fiche des boutiques sert telle quelle, avec un trombone à la place de la pièce.

**Comment on le découvre** : le premier trombone attend près de l'arrêt de bus, à 3 s des ateliers. Une fois ramassé, l'onglet des quêtes (J) gagne une ligne, « Paper clips: someone in the
alley wants these », et le compte. Rien ne s'affiche avant, ni ailleurs.

## Les trombones

- Chaque joueur a les siens, les autres ne les voient pas.
- Un trombone de plus se cache toutes les **2 min de jeu**, tant qu'il y en a moins de **10** qui attendent. À 10, le plus ancien change de coin au même rythme, à plus de 60 studs du joueur : on ne perd rien, on
  n'accumule rien. Sans cela, dès la 2e heure les dix attendaient là où le joueur ne va jamais (0 à 0,1 dans un coin connu, mesuré), et la source se tarissait.
- La place est tirée au sort dans les zones ouvertes, à plus de 60 studs du joueur. Une place vidée reste vide **15 min**.
- Un nouveau joueur en a cinq en ville : arrêt de bus, canapé, poubelle, kiosque, panier. Une zone qui s'ouvre en reçoit quatre d'un coup, même au-delà de 10.
- On le prend en passant à 4 studs. Il fait 2 studs, jaune, cerné de noir, posé debout. Un petit bruit de métal quand on le prend. Ni lueur, ni clignotement, ni flèche.
- Un monstre battu en laisse un dans **4 %** des cas.

**Les places** : les 30 ci-dessous, et cinq dans The Deep End ([abysses.md](abysses.md)). Toutes vérifiées dans le décor bâti (`Built` et `Walk`) : on y va, on en revient, à 3 studs au moins d'une page. Chacune se voit à la caméra du joueur, à
10 studs ou à 6 là où la place manque, de deux côtés au moins : calculé (`Clips.spec`) dans le décor commun et celui du client, colorié ou non, chaque feuillage tourné vers la caméra comme en jeu (`tests/lib/Sight`).
Six places ont bougé pour cela après l'essai Studio (`couch`, `cliffTrees`, `fishing`, `quayEast`, `standsSouth`, `fossilBack`) : leurs nouvelles places sont calculées, **pas revues dans Studio**.

| Zone | Place (x ; z) | Pourquoi on le trouve | Place (x ; z) | Pourquoi on le trouve |
|---|---|---|---|---|
| Downtown | `busStop` (67 ; 66) | derrière l'arrêt de bus, sur le chemin du parc : le premier | `couch` (-123 ; 54) | derrière le canapé du vide-grenier : on fouille toujours un canapé |
|  | `alleyBin` (-145 ; -8) | derrière la poubelle qui a des yeux, au fond de la ruelle | `kioskBack` (-125 ; 90) | dans le dos du kiosque |
|  | `artBack` (131 ; 100) | derrière l'Art Shop, au pied de l'arbre | `hoop` (-103 ; -42) | sous le panier de basket |
|  | `tower` (161 ; -72) | derrière le château d'eau | `riverCorner` (-145 ; -78) | le bout du trottoir, au bord de l'eau |
|  | `cliffTrees` (243 ; 20) | entre les deux arbres et la falaise | `ladderFoot` (245 ; -34) | au pied de la falaise, plus loin que l'échelle |
| Docks | `jettyEnd` (9 ; -182) | le bout de la jetée, face à la vanne | `fishing` (-57 ; -166) | à côté du canapé de pêche |
|  | `crates` (-125 ; -164) | derrière la pile de caisses | `silo` (-163 ; -164) | derrière le silo de Mamie |
|  | `quayWest` (-163 ; -112) | derrière le bus, au bout du quai | `quayEast` (59 ; -164) | au bord de l'eau, près de la planche à colorier |
| Fair | `overlook` (257 ; -44) | le balcon sur la ville, sous l'arbre mort | `prizeBack` (263 ; 144) | à côté du Prize Booth, sous l'arbre |
|  | `standsSouth` (357 ; 136) | derrière les stands du sud | `speakers` (403 ; 58) | derrière le mur d'enceintes |
|  | `wheelBack` (433 ; 4) | derrière la grande roue | `fairNorth` (435 ; -54) | le coin le plus loin de la porte |
|  | `palisade` (435 ; 112) | au bout de l'allée des fantômes |  |  |
| Hill | `hillEdge` (247 ; -134) | derrière l'os planté, au bord du vide | `fossilBack` (421 ; -142) | dans le dos du Fossil Shop |
|  | `nestBack` (177 ; -152) | derrière le nid géant, avec la vue sur la ville | `ferns` (435 ; -214) | sous les fougères géantes |
|  | `bigRock` (435 ; -304) | derrière le gros rocher | `skeleton` (331 ; -332) | sous le squelette |
|  | `volcano` (185 ; -310) | derrière le volcan, le plus loin de tous : 32 s de l'atelier |  |  |

**Gains par heure de jeu.**

| Source | Trombones par heure | D'où vient le chiffre |
|---|---:|---|
| Cachettes et monstres | 30 au plus ; 27 la première heure (23 à 31), 18 ensuite (14 à 23) | mesuré : il connaît une place sur deux et ne se détourne que de 90 studs |
| Commandes | 14 la première heure, 12 ensuite | mesuré : 7 commandes, puis 6 par heure |

Faire le tour d'une zone prend 33 s (quais, fête), 35 s (colline) ou 49 s (ville), mesuré avec les baskets. Tout ramasser coûte donc 5 à 8 min par heure : une promenade, pas un second métier.

**Des pièces en se baladant** (`Clips.coins`). Chaque trombone caché, et chaque devinette rendue, donne aussi un nombre fixe de pièces selon la zone de la cachette, affiché comme le butin d'un monstre :
**60** en ville, **200** aux quais, **500** à la fête, **1 000** sur la colline. Petit en ville, pour ne pas bousculer les premiers achats. Le trombone d'un monstre n'en donne pas : il laisse déjà ses jetons.

## Les objets

Il montre ses quatre objets dès le début, prix compris. On garde **3 exemplaires au plus** de chaque objet de poche : on les utilise, on ne les stocke pas. Ils se rangent dans une barre en bas au
milieu (#140), qui n'apparaît qu'au premier objet : une case par objet déjà eu, pâlie quand il est épuisé, touches 1, 2, 3 fixes par objet (rangée du haut
ou pavé numérique ; en AZERTY, `GetStringForKeyCode` rend « & é " », on écrit les chiffres). Sa phrase se lit au survol, au doigt resté posé, et une fois
à la première obtention. À la manette, L1 choisit une case, A s'en sert. Un refus garde l'objet et dit pourquoi. À terre, ou tant que la troupe dort après un KO : ni objet, ni trombone ramassé ; un panneau déjà posé continue de compter son temps.

### 1. Tracing paper (papier calque), 18 trombones : fait progresser un gribouillis choisi

- **À l'écran** : « Stick it on a scribble. It traces itself, and you get one more copy! »
- On le colle depuis l'écran d'équipe, chez soi. Le gribouillis doit ensuite **finir des dessins que tu as commencés** : 40 (crayon), 50 (feutre),
  60 (aquarelle), 80 (néon). Au bout, un exemplaire de plus, donc une avancée vers son étoile. Son compte se lit sur sa carte.
- **Durée**, mesurée : une feuille est finie à 31, 59, 91, 129 et 165 min, soit une toutes les 30 à 35 min. Avec moitié plus de dessins (60 à 120), c'était une toutes les 45 à 50 min.
- **Limites** : une seule feuille à la fois, toutes équipes confondues. Rangé au carnet, le gribouillis garde son compte. Refusé à qui a déjà ses 4 étoiles.
- **Pourquoi il vaut son prix** : après la collection complète, une boulette donne un doublon au hasard. Ici, on choisit.
- **Pire combinaison** : le coller toujours sur Mégalo. Il faut 15 doublons pour 4 étoiles, donc 270 trombones, et cela donne + 40 % de vitesse à **un** gribouillis sur treize. Les dessins
  finis par la pluie, un coup ou le joueur ne comptent pas : rester immobile ne trace rien. Il compte même un dessin fini sans coup : Zippy souffle entre deux cris.

### 2. Wet paint sign (panneau « peinture fraîche »), 1 trombone : on le pose sur la page

- **À l'écran** : « Put it down. For 30 seconds, x2 drawings around it pay x4! »
- Cercle de 25 studs autour du panneau, dessiné au sol. Seuls comptent les dessins qui auraient payé double : commencés à la main, finis par la troupe pendant qu'ils brillent.
- **Effet mesuré** si le cercle couvrait toute la page, équipe forte de 11 : parc + 79 %, quai + 69 %, prairie + 79 %, nid + 74 %. Trente secondes valent donc au plus 24 s de travail en plus.
- **Limites** : un seul panneau à la fois, et **3 min** entre deux. Toute l'encre passe par les pots : pots pleins, il ne sert à rien. On apprend à le poser les pots vides.
- **Pire combinaison** : Tako (il mouille), Radin (+ 1), fête de boombox et mur d'enceintes. Posé toutes les 3 min, il ajoute 13 % au revenu au plus, et coûte
  20 trombones par heure. Sans un coup de pinceau dans les 6 dernières secondes, il ne paie plus : la troupe finit jusqu'à 21 s ce qu'elle tenait déjà (mesuré, avec ou sans lui), et ces dessins-là restent à x2. Radin s'ajoute au x4, il ne le multiplie pas.

### 3. Stencil (pochoir), 1 trombone : on choisit ce que le crayon dessine

- **À l'écran** : « The big pencil draws your last drawing 8 more times! »
- Les 8 prochains dessins de la même taille que le crayon retrace sur cette page sont le dernier fini que sa main a touché. Il sert à finir une quête ou une commande, ou à nourrir les rouges de Mamie.
- **Limites** : jamais une boombox, une bombe ni une zone du grand dessin. Boombox et bombes reviennent entre deux copies : quand il les remplaçait, l'essayer sans raison faisait perdre 3 à 5 s de travail, 1 s depuis. Il change le modèle, pas le nombre de dessins ni leur vitesse. Un à la fois, perdu si l'on change de page.
- **Pire combinaison** : Mine, qui avance tous les jumeaux et les laisse payés double (elle ne finit que ceux que le joueur a entamés). Mesuré avec une page réduite pour toujours à deux modèles, Mine dans l'équipe : prairie - 1 % (dans le bruit),
  nid - 54 % (sans doute faute de bombes et de boombox). Il ne rend donc pas plus riche, il rend plus précis.

### 4. Fake mustache (fausse moustache), 2 trombones : on la colle sur un monstre

- **À l'écran** : « Stick it on a monster. It gets SO angry, and drops double! »
- Il faut un monstre réveillé, à moins de 20 studs. Il gagne 2 niveaux (+ 70 % de vie) et enlève 30 % de vie en plus (`hit`, `Species`). Battu : **double de jetons**, et une boulette dans **15 %** des cas (1 à 3 % sinon).
- **Limites** : une par monstre et par apparition ; il revient au bout de 100 à 240 s comme d'habitude. S'il rentre chez lui ou nous met KO, la moustache est rendue.
- **Pire combinaison** : quatre Bagarreurs (Grumpf, Krok, Piko, Mégalo) sur la colline. Un taille-crayosaure de niveau 9 rapporte alors 2 340 de plus, soit 15 à 20 s de revenu à 2 h. Il y en a trois, qui
  reviennent toutes les 4 min : 45 combats par heure demanderaient 90 trombones. Mesuré : une boulette toutes les 8 moustaches environ, soit 16 trombones.

### Ce que vaut chacun, bien et mal utilisé

`lune run tools/pocket.luau`, 8 parties de 20 min par ligne, sans puis avec l'objet, équipement fixe, règles finales du lot A. « Travail » : le temps qu'il faut pour gagner autant sans lui.

| Objet | Bien utilisé | Mal utilisé | Par trombone, au mieux |
|---|---|---|---:|
| Panneau, 1 | pots vides, en restant dans le cercle : 8 à 12 s de travail (parc, fantômes, prairie, nid) | pots aux trois quarts pleins : 0 à 11 s ; en sortant du cercle : 3 à 14 s | 8 à 12 s |
| Pochoir, 1 | pour finir une quête : 12 trains 25 à 27 s plus tôt avec 2 pochoirs, 25 poulpes 32 à 40 s plus tôt avec 4 | sans raison : 1 s de perdue au plus | 8 à 13 s |
| Moustache, 2 | jetons en plus : 6 s de travail à la fête, 20 s sur la colline (2 combats par partie : fragile) ; à la fête, une boulette toutes les 8 environ | équipe trop faible (4 gribouillis sur la colline) : combat de 26 s au lieu de 19, 6,1 coups reçus au lieu de 2,2 | 3 à 10 s, plus la boulette |

- **Non concluant** : le revenu total sur la colline avec la moustache (erreur égale au gain). Une page tournée de plus ou de moins y pèse plus que l'objet.
- **Essayé avant le lot A, sans effet net** : un cercle de 35 studs au lieu de 25 (7 à 18 s).
- Une boulette au hasard revient donc à 16 trombones environ, à côté d'un calque choisi pour 18.

### Trois idées écartées

- **Le vernis qui empêche de sécher** (la première version du panneau) : mesuré, posé pour toujours, il donne 0 % au nid et + 8 % sur la prairie. Inutile là où on joue le plus.
- **La gourde d'encre**, à vider n'importe où ou à envoyer à l'atelier : elle remplace les réservoirs et le retour à pied. C'est exactement le défaut de Buvard.
- **Le stylo fou**, qui peint seul 20 s : le jeu joue à la place du joueur.

## Les commandes de Smudge, sans fin

Une à la fois, tirée au sort parmi ce que le joueur peut faire (zone ouverte, couleur présente dans l'équipe), jamais deux fois de suite la même page. **2 trombones** chacune, sans pièces (leurs dessins paient déjà), sauf la devinette. On peut y renoncer
en lui parlant (« Another one ») : la première fois, la suivante arrive tout de suite ; à la deuxième avant d'en avoir rendu une, il boude **60 s** (`Orders.sulk`, gardé dans la sauvegarde). Et tant qu'on n'a rien rendu depuis un refus, aucune devinette. Elle se suit dans l'onglet J comme une quête. Deux tailles : jusqu'à 6 cases, puis 7 et plus. Les commandes commencent une fois `smudgeClips` rendue,
et n'appellent jamais : pas de « ! » au-dessus de lui, seulement le « ? » de celle qui est à rendre.

**La devinette, une commande sur trois.** Il décrit une cachette vide par ce qui l'entoure, sans zone ni flèche : « Behind the biggest nest you ever saw. » Un trombone y est posé pour l'occasion, au-delà du
plafond de 10 ; on le garde, en plus des 2 de la commande et des pièces de sa zone. Y renoncer le fait repartir. Une phrase par place (`Clips.SPOTS`), dans les zones ouvertes seulement. Elle apprend les cachettes et fait marcher.

**Pourquoi ces deux règles.** Simulé en ville, un joueur qui refuse tout sauf les devinettes : 277 trombones par heure sans délai, 93 avec les 60 s seules, et avec les deux règles autant que celui qui accepte tout (38 contre 37 par heure, en
supposant 5 min par commande).

| Tâche à l'écran | But, petite puis grande | Temps sur place, d'après les mesures |
|---|---|---|
| Finish {count} drawings in the skatepark | 60 ; 120 | 1 min 30 ; 3 min |
| Finish {count} drawings on the quay | 60 ; 200 | 1 à 3 min ; 2 min |
| Finish {count} drawings on the containers | 80 ; 240 | 1 min ; 2 min |
| Finish {count} drawings on Ghost Alley | 80 ; 240 | 1 à 3 min ; 2 min |
| Finish {count} drawings in the nest | 100 ; 280 | 1 min 30 ; 2 min |
| Finish {count} giant drawings in the park, at the fair, on the hill | 1 ; 2 | pour deux : 3 min, 4 à 5, 4 à 6 |
| Beat {count} monsters by the docks, at the fair | 2 ; 3 | non mesuré |
| Get {count} x2 on one page | 15 ; 25 | non mesuré |
| Let your {color}s finish {count} drawings | 8 ; 20 de leur couleur | non mesuré |

Six phrases d'introduction suffisent, à tour de rôle : « Somebody needs this painted. Who? Nobody. Stop asking. »

## Les quêtes de plus

À la suite de celles de chaque personnage. Récompenses en trombones en plus des pièces ; 131 k pièces au premier lot, soit moins d'un dixième de ce que gagne le joueur moyen entre 1 h et 4 h.

| `id` | Tâche à l'écran | But (`goal`) | Récompense | Envoie | Le prétexte |
|---|---|---|---|---|---|
| `sketTrains` | Paint {count} ghost trains at the fair | `pop`, `kind = train`, 12 | 10 000 + 3 | Fair | il veut une rampe qui roule toute seule |
| `sketPipe` | Fly off the dock pipe {count} times | `boost` depuis `ramp4`, 3 | 12 000 + 3 | Docks | il a parié que personne n'oserait |
| `pigeonCrabs` | Beat {count} Stapler Crabs | `pop`, `monster = crab`, 8 | 12 000 + 3 | Docks | ils ont agrafé sa cravate. Il n'a pas de cravate |
| `pigeonNest` | Finish {count} drawings in the nest | `pop`, `field = nest`, 200 | 25 000 + 4 | Hill | un oiseau sans nid : quelqu'un d'autre a le sien |
| `mamieSkatepark` | Finish {count} drawings in the skatepark | `pop`, `field = skatepark`, 120 | **boulette** + 3 | Downtown, est | « too clean », dit-elle du skatepark |
| `mamieTent` | Finish {count} giant drawings at the fair | `turn`, `field = bigtop`, 3 | 12 000 + 3 | Fair | signer le chapiteau, de l'intérieur |
| `zazaOctopus` | Paint {count} octopuses on the docks | `pop`, `kind = octopus`, 25 | 15 000 + 3 | Docks | elle a vu 25 poulpes. Ou 25 chaussettes |
| `zazaClips` | Find {count} paper clips | `clip`, 4 | 15 000 + 4 | partout | ses cartes ne tiennent plus ensemble |
| `rockyPark` | Finish {count} giant drawings in the park | `turn`, `field = first`, 5 | 30 000 + 4 | Downtown | de son temps, le parc était une flaque |
| `rockyMustache` (lot 2) | Beat {count} monsters with mustaches | `pop`, `angry = true`, 3 | 40 000 + 1 calque | partout | de son temps, les monstres étaient élégants |
| `smudgeClips` | Find {count} paper clips | trouvés depuis toujours, 3 | 1 calque | Downtown | son manteau bâille |
| `smudgeCopy` | Trace {count} scribble | `traced`, 1 | 5 trombones | chez soi | vérifier que sa marchandise marche |
| `smudgeCoat` | Find {count} more paper clips | `clip`, 6 | **boulette** | partout | un manteau neuf. Enfin, plus vieux |

- **Les deux boulettes se gagnent avant ou autour de la colline** (44 min), avec un gribouillis nouveau garanti tant qu'il en manque : `mamieSkatepark` à 28 min (25 à 35), `smudgeCoat` à 50 (43 à 65).
- **Durée**, mesurée : `smudgeCopy` à 33 min, `mamieTent` à 60, `zazaClips` à 76 (62 à 107), `rockyPark` à 93. **La dernière quête est rendue à 95 min** (82 à 119), au lieu de 37 à 47 min avant ce lot. `sketPipe` et
  `rockyMustache` n'y sont pas : le joueur simulé ne les fait pas.
- **Une quête attend que sa zone s'ouvre** : `zone`, dans `QuestList`, dit où se fait ce qu'elle demande. Porte fermée, elle ne se propose pas ; le personnage dit une phrase (`wait`), sans « ! ». Le test `Quests` parcourt
  toutes les quêtes et retrouve cette zone d'après le but. Avant, Pigeon envoyait au nid avec la colline encore fermée.
- `sketTrains` et `zazaOctopus` n'ont pas de `needs` : le test `Quests` exige qu'un genre demandé existe dans la zone de celui qui le demande. Les dessins sont assez fréquents sans cela.

## La première heure ne bouge pas

Qui n'y touche pas ne perd rien : aucun prix ni aucune porte ne dépend des trombones. Qui s'y met tôt gagne au mieux un calque (`smudgeClips`) et deux boulettes, au prix de ses détours : la colline peut alors s'ouvrir plus tôt.

Médianes sur 40 parties de chaque ; entre parenthèses, huit parties sur dix, ou la plus tôt et la plus tard pour les portes.

| | Il ignore Smudge, les trombones et ces quêtes | Il explore à fond |
|---|---:|---:|
| Porte des quais | 10 min (4 à 11) | 11 min (4 à 12) |
| Porte de la fête | 20 min (17 à 31) | 21 min (15 à 31) |
| Porte de la colline | **44 min** (30 à plus de 90) | **44 min** (29 à 54) |
| Colline entre 30 et 65 min | **33 parties sur 40** | 39 parties sur 40 |
| Rouleau | 38 min | 43 min |
| À 60 min : cases ; quêtes rendues | 7 ; 15 | 7 ; 19 |
| À 60 min : **gains en tout** | **176 k** (131 à 195) | **153 k** (132 à 184), soit **- 13 %** |
| dont encre ; quêtes ; balade | 133 k ; 35 k ; 0 | 91 k ; 54 k ; 7 k |

- **Explorer coûte 13 % la première heure**, pour une cible de 20 % au plus, et ne rapporte jamais plus que peindre sans s'arrêter. L'encre seule baisse de 32 % : les quêtes de plus et la balade rendent le reste.
- **Colline (cible : 38 à 45 min, 9 parties sur 10 entre 30 et 65)** : tenue pour qui explore. Pour qui ignore tout, le milieu y est, pas l'étendue : sans boulette de quête, la malchance peut la fermer plus de 90 min.
  Une boulette offerte à 40 min y remédierait (38 parties sur 40), mais **aucune quête de base ne tombe là** : `zazaClowns` à 29 min, `zazaGhosts` à 32 et elle en donne déjà une, `zazaFriends` à 44 mais elle demande
  11 gribouillis, donc la colline ouverte. À 28 min, elle ouvrirait trop tôt (33 min au milieu). Laissé tel quel.
- Le joueur simulé se détourne à chaque trajet et n'utilise pas les objets de poche.

## Ce qui s'enregistre

Des champs en plus, absents par défaut : ni nouvelle version, ni migration ([sauvegarde.md](sauvegarde.md)).

| Champ | Contenu |
|---|---|
| `pocketHad` | objets déjà eus (leur case reste dans la barre) ; absent tant qu'aucun. `kiosk` (#139) : écrit seulement une fois le kiosque ouvert |
| `clips`, `clipsFound`, `clipWait` | trombones en poche ; trouvés depuis toujours ; secondes de jeu avant le prochain. Quitter et revenir ne regarnit rien |
| `clipSpots` | `{ [id] = secondes }` : 0 ou moins, garnie depuis tant ; au-dessus, à rester vide ; absente : vide, peut être tirée. Les `id` ne changent jamais |
| `items`, `signWait` | `{ sheet, sign, stencil, mustache }`, les trois derniers bornés à 3 ; secondes avant le panneau suivant |
| `trace` | `{ id, count, target }` : le gribouillis calqué, son compte et son but |
| `order`, `orderTurn` | `{ kind, target, spot, count }` : la commande en cours, `spot` pour une devinette ; combien il en a donné |
| `orderSulk`, `orderDropped` | secondes avant qu'il en propose une autre ; vrai si une a été refusée depuis la dernière rendue |

Panneau, pochoir et moustache posés ne s'enregistrent pas : perdus si l'on quitte dans les 30 s.

## Où est quoi

- `shared/Clips` : places, devinettes, délais, prix, pièces. **Ajouter une cachette = une ligne** ; `Clips.spec` vérifie qu'on y va à pied. `shared/Orders` : les commandes. `shared/ExploreQuests` : les quêtes, ajoutées à `QuestList`.
- `server/Clips` : toutes les règles, branchées dans `Sim` par `join`, `step`, `notify`, `talk` et `request`. Son hasard est à part (`sim.luck`) : cacher un trombone ne change aucun dessin.
- `shared/Pocket` et `server/Pocket` : les trois objets de poche. `Pocket.finish` relève ce que paie un dessin sous le panneau, `Page.pickKind` suit le pochoir, `Pocket.notify` double les jetons d'un monstre à moustache.
- `client/ClipView` : les trombones du monde. `CoatView` : le manteau, qui emprunte la fiche des boutiques (`ShopPanel.lend`). `TraceTag` : le calque dans l'écran de l'équipe. `PocketView` : la barre des objets. `SignView` : le panneau et son cercle. `MonsterView.anger` : la moustache.
- `lune run tools/clips.luau 60 with 1 2 3` (ou `without`) : la même partie, avec et sans trombones. `lune run tools/portes.luau 40 180 balade=1` : portes, quêtes et calques sur beaucoup de parties. Les cachettes y sont tirées sans graine : deux séries diffèrent un peu.

## Vu dans Studio

- **Un trombone de 2,2 studs ne se reconnaissait pas à dix pas** : 3,2 (`ClipView`), encore discret de loin.
- **Une fiche de boutique tient une ligne de 30 lettres**, au-delà le texte est coupé : `short` pour le manteau, `words` pour la bulle de la barre.
- **Le Galaxy A06 donne 705 × 338 au jeu**, pas 839 × 378, la taille de la capture : les tests d'écran du lot prennent les deux. Sur l'émulateur, un clic simulé tombe une case à côté de la barre.

## Banc des combinaisons

Entrées `panneau`, `pochoir`, `moustache` et `poche` (les trois) de `Combo.EXTRAS`, objets jamais épuisés, monstres présents avec la moustache. Équipes et gribouillis seuls sur les six pages à 3 h et deux à 40 min, paires sur trois, règles finales du lot A :
**aucun dépassement**. Au plus haut : boombox 35 % du temps (limite 38), x3 22 % (25), élan 2,8 (3), force 1,6 (2). Avant ces règles, blot + volt sur la colline dépassait l'élan une partie sur dix (3,33) : écart isolé, accepté, disparu depuis.

## Les images : 7

Lot 1 : Smudge manteau fermé, Smudge manteau ouvert, trombone, papier calque. Lot 2 : panneau « peinture fraîche », pochoir, moustache.
Tout le reste existe : fiche de boutique, bulles, onglet, carrés d'effets, cercle au sol, jetons. Le monstre en colère est son image d'attaque, moustache par-dessus.

## Ordre de construction

**Lot 1, se joue seul.** Les trombones et leurs places (`shared/Clips` pour les données, `server/Clips` pour les règles, une vue chez le client), Smudge et son manteau avec le seul papier calque, ses commandes, les douze
quêtes sans moustache, la sauvegarde. Il y a déjà de quoi chercher, dépenser et revenir. Tests : chaque place atteinte à pied (`Walk`), plafonds, regarnissage, commande toujours faisable, première heure inchangée.

**Lot 2.** La poche et ses trois objets, leurs carrés en haut à droite (`shared/Buffs`, lot B), `rockyMustache`.

**À juger en jouant.** Panneau et moustache valent peu en pièces, même bien utilisés (tableau des objets) : leur prix est le chiffre le moins sûr. Les commandes donnent une direction, pas une surprise.
