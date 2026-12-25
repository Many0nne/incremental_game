# La cité du ciel : un château que l'on peint pour y monter

24 décembre 2026, issues #141, #142 et #150. **Le bêta-testeur a dit oui.** Les règles sont écrites et testées (lot 1 : `shared/City`, `shared/Sky`, `server/City`, `Balance.city`), dans Studio seulement. **Version grise (lot 2) construite** : haricot, toboggan, route, moulin, nuages, et le château qui se peint et se gravit, en formes simples (`shared/Castle`, `shared/Lift`, `client/CastleView`, `SiteView`, `LiftView`). **Cité entière bâtie** (lot 4) : vrais dessins, six étages, Cloud Shop, petites maisons, réveil du château. Reste l'essai du bêta-testeur ; la zone garde `Zones.NEVER` d'ici là.
« Mesuré » : simulé avec les vraies règles, bon joueur (`hesitation = 1`, `lost = 0.3`), avec `tools/ciel.luau` pour la partie 4, par des scripts jetables hors du dépôt pour le reste. « Calculé » : tiré de ces mesures. Le reste est un choix, ou marqué « non mesuré ».

> **« Dans les nuages, il y a un château tout blanc : chaque étage que je peins devient vrai, et je monte dessus voir ce qu'il y a plus haut. »**

C'est la réponse à « pourquoi j'irais là, au lieu de farmer ailleurs ? ». Partout ailleurs, l'encre devient des pièces. Là-haut, elle devient un endroit, et un peu de force pour toujours.

**Les mots du bêta-testeur, qui priment** : une vraie zone, « une cité ou un château dans le ciel » ; un intérêt dans la boucle de jeu, pas seulement dans le déplacement ; « peindre une partie du château la rend physique » ; des bonus « pas trop forts » ; garder la route peinte et l'orage.

![Plan de la cité](cite.svg)

## 1. La boucle

1. On remplit ses pots, dans le ciel ou n'importe où.
2. **Pots pleins, on choisit : vendre son encre, ou l'apporter à la cité.** Jusqu'ici, elle n'avait qu'une destination.
3. On la porte par la route que l'on peint au-dessus du vide. Tomber en renverse la moitié ; sous l'orage, la route tient 3,5 fois moins longtemps.
4. Devant l'étage suivant, on tient le bouton : la troupe grimpe au mur et la couleur monte. Plein, l'étage devient solide, son escalier se déplie, et l'on y monte.
5. Pots vides sur un rocher, on saute : un nuage ramène au départ en 1,7 s. Il n'y a plus rien à perdre, le retour est gratuit.

**Une seule règle à apprendre : ce qu'on peint devient solide.** C'était vrai de la route, cela devient vrai du château.

## 2. Le château

![Coupe du château](cite-coupe.svg)

Une grande salle à ciel ouvert, en **sept gradins** : chacun est 12 studs plus haut et 26 plus au fond que le précédent. On entre au sud, on monte vers le nord.

| Gradin | Hauteur | Encre | Ce qu'on y trouve |
|---|---:|---:|---|
| Vestibule | 80 | libre | tout le château se voit d'ici, au crayon, avec le sommet |
| **1. Hangar** | 92 | 60 000 | Loopy s'y installe ; son avion en papier emmène au plus haut étage peint |
| **2. Trésor** | 104 | 150 000 | un tas d'or qui grossit ; **encre vendue + 10 %** |
| **3. Boutique** | 116 | 300 000 | Cloud Shop : pinceau et pots suivants |
| **4. Chambre** | 128 | 500 000 | le lit du château, sur lequel on rebondit jusqu'aux étagères ; 3 cachettes à trombones |
| **5. Observatoire** | 140 | 900 000 | une longue-vue sur toute la ville ; **encre vendue + 10 %** |
| **6. Terrasse** | 152 | 1 500 000 | une page à soi, le mini-boss, et un toboggan géant jusqu'à la cuve ; le château ouvre les yeux |

- **On peint l'étage suivant depuis celui où l'on est**, au pied de la marche. Le mur de 84 × 12 studs se colore de bas en haut.
- **L'escalier** : au fond de chaque gradin, contre la marche, long de 33 studs et large de 9 (pente 0,36), une fois à gauche, une fois à droite ; son pied est vers le milieu, son haut touche le mur de côté. Large de 6 et à 3 studs du mur, on le prenait mal et on se coinçait au bout. On traverse donc chaque salle pour monter. De la cour au sommet : 20 s environ (calculé), d'où l'avion de Loopy.
- **Redescendre** : on saute de marche en marche, ou l'on prend le toboggan géant de la terrasse (`Sky.TOP`, `Lift.slide`) : il bondit par-dessus le mur de l'est, longe le château et arrive à côté de la cuve.
- **La Chambre** : le lit renvoie à 16 studs, assez pour l'étagère, à 14 (`client/CastleToys`). Trois cachettes à trombones de 2 000 pièces : l'étagère, le pied du lit, le coin d'en face (`SkyFolk.CLIPS`) ; elles ne se garnissent qu'à l'étage 4 peint.
- **La longue-vue** se quitte en marchant, par la touche qui l'a ouverte, ou par le bouton « Leave » des boutiques (`client/LeaveButton`). Son invite ne suffit pas : elle est derrière la caméra, et Roblox n'y répond plus.
- **Elle emmène la caméra en ville** : le nuage de la ville et son petit château s'effacent alors, et le temps qu'elle revienne ; ils cacheraient la page (`LoftView`).
- **Le réveil** (`client/WakeView`), quand l'étage 6 est plein : la caméra sort devant la façade, les yeux clignent puis s'ouvrent, le bonnet saute, les maisons aussi, des gerbes partent. Rien au milieu de l'écran. Le toboggan géant n'apparaît qu'ensuite (`WakeView.isDue`). Les gerbes partent de dehors : de l'intérieur, les murs les cachaient.
- **À chaque voyage, du neuf** (`Castle.stage`, `Castle.treads`) : l'étage 2 demande neuf pots de 18 000, le 3 dix-sept. Un étage reste solide **seulement** quand il est plein, mais en chemin les marches de son escalier, encore à plat, se colorent une à une ; à un tiers, ses fenêtres s'allument et le bas de ses murs prend sa couleur ; aux deux tiers, ses murs entiers, et ce qui le meuble apparaît au trait. Une petite joie à chaque palier. À l'étage 3, un voyage sur trois environ ne montre que la couleur qui monte.
- **On peint la marche de presque toute la salle** (portée 16) : à 9, tenir le pinceau au milieu de la salle ne faisait rien, sans que rien ne le dise.
- **L'encre qui manque est sur la pancarte de la ville** (`client/PriceTag`, le même code que le décor à colorier) : papier crème, trait d'encre, goutte, nom du lieu, nombre, et dessous à quoi il sert (`City.gift`, chiffres de `Balance.city`). Plantée au bord de la marche, toujours face à la caméra (`client/InkSign`) : écrite à plat sur le mur, elle était illisible de biais sur un téléphone. Elle reste dans l'écran, sous la barre du haut et au-dessus du bord du bas. Au château, seulement du gradin d'où l'on peint : vue de plus bas, elle monterait sur la jauge d'encre. Le haricot, le moulin, le phare et le beffroi ont la même. Pas de pancarte noire à chiffres jaunes (rejetée par le bêta-testeur : deux styles pour la même chose).

### Pourquoi des gradins, et ce que le code demande

`Layout.groundAt(x, z)` ne rend qu'une hauteur par point, et une quarantaine d'appels en dépendent. Aucun étage ne passe donc au-dessus d'un autre.

- **Les gradins sont des `TERRACES` ordinaires, toujours à la même hauteur, pour tous.** Le sol ne dépend pas du joueur ; seul **le droit d'y monter** en dépend, comme pour une porte de zone.
- **Chez le joueur**, la marche et l'escalier d'un étage non peint ne sont que du trait, et un mur invisible bouche le pied de l'escalier. **Sur le serveur**, une règle sœur de `Zones.allows` (`City.allows`) refuse tout ce qui se fait sur un étage que ce joueur n'a pas peint, et le ramène au milieu de son dernier gradin, encre comprise (événement `cityBack`).
- **Peindre, c'est verser** : l'étage boit au débit de la cuve, coup de pinceau par coup de pinceau (`City.paint`). Lâcher le bouton, tomber KO ou quitter le jeu ne perd rien de ce qui est versé. **Un étage plein ferme le robinet** : il faut relâcher le bouton et le reprendre pour verser dans le suivant (#158). Payer la suite est un choix, pas une suite de l'élan.
- **Ne pas passer par `air.holds`** (le sol de la route) : il ne connaît qu'une hauteur, et il est commun à tous les joueurs du serveur.
- **À plusieurs**, chacun a son château. Un ami monté plus haut marche, chez moi, sur un étage encore au crayon : c'est voulu, cela donne envie.
- **Joué à deux dans Studio** (25 décembre 2026) : chacun voit ses étages ; celui qui n'a rien peint est arrêté au pied de l'escalier, et, posé de force à l'étage 2, ramené au vestibule ; Big Grumble n'existe que chez celui qu'il visite, dont la route tient 6,6 s sous l'orage, contre 1,7 à 6,7 s pour l'autre ; chacun marche sur la route de l'autre.
- `Layout.hasFloor` est vrai partout dans le château : le pinceau n'y pose jamais de route.

### La caméra

Trois retours ont déjà porté sur des murs et des toits qui cachent le joueur (#113, #120, #135). La salle est bâtie pour elle :

- **Pas de toit.** Le bonnet de nuit coiffe une tour derrière la terrasse, jamais une salle.
- **En montant**, la caméra est au sud, au-dessus de gradins plus bas : rien entre elle et le joueur.
- **En redescendant**, elle est à 16,5 studs au-dessus du sol et 24,5 derrière : elle passe 4,5 studs au-dessus de la marche suivante, et n'atteint jamais celle d'après, 26 studs plus loin (calculé). **Ne pas réduire la profondeur ni augmenter la hauteur d'un gradin.**
- **La façade est grande ouverte** (54 studs sur 84, haute de 22) : de la cour, on voit la marche en cours, sa couleur et celles d'au-dessus. Pleine, elle ne donnait aucune envie d'entrer. Elle s'efface pour qui entre, comme un toit de boutique (`Roofs`, `RoofView`). Les murs de côté restent, à 84 studs l'un de l'autre : ce sont eux qui font l'intérieur.
- **Les meubles sont contre les murs de côté.** Au milieu, rien au-dessus de 4 studs.
- **Une pièce de biais s'efface d'après une boîte de biais** (`slant`) : celle de l'étal, droite, couvrait la place de l'acheteur, et la Cloud Shop disparaissait dès qu'on s'en approchait.

**Ce que la version grise a appris** : passer au-dessus de la marche ne suffit pas. En redescendant, à moins de 15 studs d'une marche, la ligne de la caméra aux pieds du joueur la coupe, et la caméra de Roblox bondirait sur lui.

- **Tout ce qui se dresse plus haut que ses pieds s'efface pour lui seul** quand il passe entre la caméra et lui : murs, façade, tours, meubles, marches (`Castle.isAway`, fondu de `RoofView`). La marche qui le porte, et celles d'en dessous, restent pleines et arrêtent la caméra.
- **Ce qu'on voit n'arrête rien, ce qui arrête ne se voit pas** : les pièces visibles sont chez le joueur, sans collision ; les blocs solides sont au serveur, invisibles. Une seule pièce à la fois visible et solide au-dessus de lui, et la caméra bondit.
- **Un escalier est plein dessous** (une cale, pas une planche) : sinon on y entre par le côté.
- **Caméra au nord, une marche plus haute s'efface 6 studs d'avance** (`AHEAD`) : elle s'effaçait en 0,2 s, mais à partir du moment où elle coupait déjà la vue. 77 à 113 images cachées avant, 11 après.
- **La page de la terrasse s'efface aussi**, vue de l'étage d'en dessous : pleine et visible, elle faisait bondir la caméra.
- Mesuré dans tout le château, montée et descente, images où le joueur est caché : au sud 1 sur 962, au nord 11 sur 873, à l'est 17 sur 882, à l'ouest 9 sur 919 ; aucun bond. Au nord et à l'est, le plus long (0,8 et 1,5 s) est le toboggan géant que l'outil croyait visible : il s'efface en 0,15 s (vérifié sur ses images).

### Volume et images

- **En volume** : gradins, escaliers, murs de côté, façade percée, quatre tours d'angle, garde-corps. Environ 65 pièces, meubles compris.
- **À plat** : le dessin de chaque marche, le visage endormi puis éveillé, le bonnet, les toits des tours, les meubles.
- **Les marches** (`png/chateau/marches_…`) : chaque salle a son mur, à sa couleur (`Castle.TINTS`) : avions en papier, tas d'or et coffre à dents, pots sur des nuages, moutons, planète et longue-vue, tuiles. Deux salles par image, donc toujours six images. Un mur fait 28 studs sur 12 : on le répète trois fois, sans raccord. Ton sur ton, encre comprise : la troupe et ce qui est écrit restent devant. Le fond de chaque image est la couleur du code, au chiffre près : l'éclairage du ciel décale les images comme les pièces (mesuré : 172 de vert s'affiche 192), la marche reste donc d'accord avec ses murs et son escalier.
- **Le visage est sur la façade, pas en haut** : la porte est sa bouche ouverte, un œil et une joue de chaque côté, une gencive et des dents sous le linteau. Mesuré sur la capture de la cour : le haut de l'écran s'arrête à 10° au-dessus de l'horizon, la tour du fond est à 14°. Là-haut, on ne l'aurait jamais vu en arrivant. Il s'efface avec la façade, dont les créneaux s'en vont. Un œil, cils compris, tient entre la tour et la porte : milieu à 33,3 studs de l'axe, 10,6 × 10,5, son haut un stud sous celui du mur.
- **Le bonnet** coiffe une tour (`cap`) : 34 studs de large, 8 de profondeur, haute de 190, juste derrière le mur du fond. On le voit de l'arrivée et de la route.
- **Tous les étages sont en volume dès le début**, blancs et au trait : le fil de fer a disparu. Seul l'escalier du prochain étage est dessiné au sol.
- **Une image du monde est un `Decal`, pas une toile** : elle prend la lumière du ciel comme les pièces, et suit la taille de la sienne. `Paper.crop` n'en montre qu'un morceau, retourné au besoin (`UVScale`, `UVOffset`). Un `Decal` ne se répète pas, il étire son bord : une marche, qui montre trois fois son dessin, est une `Texture`, d'un seul tenant (trois panneaux coûtaient trois appels de dessin).
- **Une image qui se colore de bas en haut** (`client/PaintCard`) est faite de deux moitiés bord à bord, couleur en bas, trait en haut. L'une sur l'autre, Roblox les trierait selon le milieu de leur pièce, et le trait passerait devant.
- **Le nom d'une salle et ce qu'elle donne sont sur une plaque** du même papier crème, posée au bord de la marche, et ne se lisent que de près (75 studs). Écrits sur le mur, ils passaient sur les yeux d'un coffre au Trésor, et derrière les dents vus de la cour.
- **De dehors**, vu du sud, les marches se superposent : on retrouve le château blanc à étages de l'image d'ambiance, qui se colore par le bas.

## 3. Les autres bâtiments et les petites maisons

| Bâtiment | Étages, encre | Ce qu'il donne | Où |
|---|---|---|---|
| Moulin (Windmill) | 30 000 ; 60 000 | la troupe peint 15 % plus vite, puis 25 % ; s'ajoute aux étoiles, sans les multiplier | île d'arrivée, **sans route** |
| Phare (Lighthouse) | 50 000 ; 120 000 | **dessin doré** : 8 % de chance, puis 14, qu'un dessin paie 5 fois plus | rocher de l'est |
| Beffroi (Bell Tower) | 150 000 ; 400 000 | chance de néon dans une boulette : 1,5 puis **2 %**, au lieu de 1 ; le chiffre du kiosque suit | rocher de l'ouest |

Pas d'intérieur : une image qui se colore de bas en haut, comme le décor d'aujourd'hui (moulin 16 × 32 studs, phare et beffroi 16,4 × 39). Fini, un bâtiment s'anime : les ailes tournent, le phare éclaire l'orage, la cloche sonne.

**Vingt-six petites maisons blanches** font la ville. Elles n'ont ni prix ni statistique : elles se colorent d'elles-mêmes quand l'étage voisin est plein.

| Où | Combien | Se colorent |
|---|---:|---|
| Île d'arrivée, autour du moulin et à l'est de la page | 10 | cinq par étage du moulin |
| De chaque côté de la cour et du château | 12 | deux par étage du château, en remontant vers le nord |
| Rochers du phare et du beffroi | 2 et 2 | une par étage |

Trois modèles partagés, au trait et en couleur : 6 images, 26 pièces (une image fixe à deux faces chacune, 9 studs de large). Hautes de 12 studs au plus au sud d'une page : au-delà, elles la cachent. Près d'un bord, chacune est à la jointure de deux tronçons de nuage (`Sky.SPLIT`), sinon le nuage la coupait en deux.

## 4. Ce que cela vaut

**Plafond décidé : revenu total x1,5, articles de [fossil.md](fossil.md) compris.** Tout au maximum (troupe + 25 %, doré 14 %, encre vendue + 32 % dont 12 du Fossil Shop) : 21 400 à 31 100 pièces par minute, soit **x1,45** (mesuré, 48 parties de chaque côté, erreur 0,01). Rejoué avec les vrais Kite Bullies : x1,46, contre x1,45 avant eux (24 parties, erreur 0,02) ; Big Grumble ne donne ni pièces ni encre. Les quêtes de Loopy, 400 000 pièces une seule fois, n'y sont pas comptées. Avec les + 30 % et 16 % prévus d'abord, x1,51 : les seconds étages du moulin et du phare ont baissé.

- Les parts d'encre vendue **s'additionnent**. Un dessin doré emplit les pots, il ne donne pas de pièces à côté. Il paie cinq fois ce qu'il aurait payé, peinture fraîche comprise ; avec le x7 de Radin ou le panneau de Smudge (x4), le plus grand compte, jamais le produit (`City.gild`).
- **Limites de `tests/lib/Combo`** (`tools/combos.luau equipes 3h <page> cite`, 16 équipes sur 10 pages) : 2 parties sur 160 dépassent, sur le quai (27 % du temps à x3, 25 permis) et au parc (ruée 3,1 pour 3). Rejouées sur 8 graines, ces équipes sont à 21 % en moyenne et sous 1,7 sept fois sur huit ; sans la cité, aucun dépassement. **La marge est mince** : ne rien ajouter ailleurs à la vitesse de la troupe. À + 30 %, la moyenne du quai monte à 23 %. **Sur les trois pages du ciel, remesuré après #164** : les mesures d'avant n'y valaient rien, le joueur du banc remplissait ses pots une fois, puis tombait sans fin dans le vide en allant les vider. Il passe maintenant par la route, l'avion et le toboggan, et fait ses trois pauses. 96 équipes entières et 36 parties d'équipes fortes, dont Vrill, Ouate, Bizou et Flash ensemble : **aucun dépassement**. Au plus haut : dernier coup 13,4 s après le joueur (15 permises), élan 2,1 (3), boombox 26 % (38), x3 9 % (25), immobile 9 % (35).
- **Écartée : la contenance des pots.** + 40 % ne rapportent que 3 % (mesuré).
- **La Cloud Shop tient sous ce plafond parce qu'on l'a baissée** (mesuré, même joueur, contre la cité blanche à 21 446 pièces par minute, erreur 0,01) :

| Articles | Revenu |
|---|---:|
| aucun, tout le reste au maximum | x1,46 |
| rouleau prévu d'abord (`work` 12) | x1,89 |
| rouleau à `work` 7 ; 6,5 ; 6 ; 5 | x1,51 ; **1,46** ; 1,42 ; 1,30 |
| pots de 100 000, versés en 26 s comme les autres | x1,53 |
| pots de 100 000, versés en 45 s | x1,47 |
| **les trois : rouleau à 6,5, pots versés en 45 et 90 s** | **x1,47** |
| les trois, avec la prime des cerfs-volants à 11 600, parties de 30 min (20 de chaque côté, erreur 0,02) | **x1,48** |

  Le rouleau vaut donc l'Airbrush et ses quatre crans, sans cran à acheter, avec une bande bien plus large (34 × 22) ; les pots épargnent des trajets, pas du temps à la cuve. **Aucun des deux ne rend plus riche** : c'est du confort, à dire si l'on trouve leurs prix trop hauts. Pots de 200 000 seuls : non mesurés.

Dans l'ordre d'un joueur raisonnable, avec la queue du Fossil Shop. « Dure » : du dernier étage à celui-ci, trajets compris, sans rien vendre (mesuré). Remboursement (calculé sur des revenus mesurés, 48 parties par ligne : l'encre versée, au prix où on l'aurait vendue, divisée par les pièces gagnées en plus) :

| Étage | Encre | Dure | Remboursé en |
|---|---:|---:|---:|
| Moulin 1 | 30 000 | 3 min | **34 min** |
| Phare 1 | 50 000 | 5 min | 34 min |
| Château 1 | 60 000 | 3 min | une salle |
| Moulin 2 | 60 000 | 4 min | 1 h 05 |
| Château 2 | 150 000 | 7 min | 1 h 40 |
| Beffroi 1 | 150 000 | 9 min | chance de néon |
| Phare 2 | 120 000 | 7 min | 3 h 30 |
| Château 3 | 300 000 | 12 min | une salle |
| Beffroi 2 | 400 000 | 22 min | chance de néon |
| Château 4 | 500 000 | 23 min | une salle |
| Château 5 | 900 000 | 35 min | 10 h 30 |
| Château 6 | 1 500 000 | 1 h 02 | une salle |

**4,4 millions d'encre, route comprise** : 3 h 15 à ne faire que cela, 6 h 15 en vendant la moitié du temps (93 voyages pour peindre, 64 pour vendre ; deux parties chacun). Les longs remboursements sont acceptés : en haut, on peint pour monter. Le gain d'un étage est connu à 170 à 250 pièces par minute près : pour les petits, le remboursement est un ordre de grandeur.

**Une tournée**, pots de 30 000 (mesuré) :

| Tournée | Encre livrée | Durée |
|---|---:|---:|
| Cerfs-volants → cuve ou moulin | 30 000 | 130 s |
| Cerfs-volants → phare ou beffroi, puis saut | 27 000 | 138 s |
| Cour → château, étage 1 | 30 000 | 92 s et la montée |
| Cour → cuve, puis retour à la cour | 21 600 | 110 s |

**La terrasse, avec son toboggan, est la page qui rapporte le plus** (25 décembre 2026, tout peint, même équipement, 12 parties de 15 min à ne faire que vendre, `tools/ciel.luau revenu tout 12 15 page=roof`) : 33 700 pièces par minute (± 450), contre 29 500 (± 500) aux cerfs-volants, 28 400 (± 570) à la cour (descente à pied depuis la terrasse comprise, où pose l'avion) et 22 200 au mieux hors de la cité (langue de la baleine ; récif 20 900, colline 20 900, foire 19 700, quai 19 400). Simulation, non vérifié en jeu. Sa ligne le dit : « Most coins! Slide to sell ». Les pages de la ville ne sont pas mesurées tout à fait à conditions égales : le joueur simulé y vend aussi à la cuve du bus et n'y croise pas Big Grumble (`Gear.income` au lieu de `Tour.play`). L'écart est trop grand pour changer la conclusion.

**La cour est riche, mais n'a pas de cuve.** Tant que le château n'est pas fini, y vendre son encre rapporte 11 700 par minute, contre 13 800 aux cerfs-volants (calculé sur les tournées ci-dessus : pots de 30 000, sans bonus ; ne pas comparer aux chiffres de la terrasse, tout peint et mieux équipé) : on vient à la cour pour peindre, on reste aux cerfs-volants pour vendre. Le château fini, la terrasse et son toboggan passent devant. Choisir sa page, c'est choisir ce qu'on fait de son encre.

### La partie entière

Du premier dessin au réveil du château, bon joueur (`tools/rythme.luau partie … cite`, puis `recit`). Six parties, il vend une fois sur deux là-haut ; heure au milieu, puis au plus tôt et au plus tard.

| Heure | Ce qui arrive |
|---:|---|
| 2 h 20 (2 h 08 à 2 h 23) | 17e gribouillis, les barricades tombent |
| 2 h 28 | haricot fini : 9 min après la porte (6 à 13 sur 18 parties) |
| 2 h 33 ; 2 h 54 | moulin 1 ; 2 |
| 2 h 44 ; 3 h 03 | château 1, Hangar ; 2, Trésor |
| 3 h 29 ; 5 h 43 | beffroi 1 ; 2 |
| 4 h 06 | château 3, la Cloud Shop ouvre ; premiers pots de nuage à 5 h 12 |
| 6 h 13 ; 7 h 24 | château 4 ; 5 |
| **9 h 26** (8 h 56 à 10 h 08) | château 6, il se réveille |

- **Sans aucun néon** : la porte à 17 s'ouvre dans 12 parties sur 12, à 140 min au milieu (104 à 161).
- **Plus longue attente sans rien obtenir** : 8 min au milieu avant cette porte (5 à 14) ; puis 12 min dans la 4e heure, 15 à 22 ensuite, 50 au pire, pendant le dernier étage. Entre deux étages, chaque voyage montre tout de même du neuf (partie 2).
- **La Cloud Shop arrive tard** : ni le Cloud Roller ni les pots de 200 000 ne s'achètent avant le réveil, dans aucune des six. Il reste de quoi acheter une fois tout peint.

**Vendre ou peindre, à trois moments** (prix et étages du jeu, queue de dinosaure comprise ; ce que rapporte un étage : tableau ci-dessus) :

| Moment | Un pot plein vendu | Le même, peint |
|---|---|---|
| 2 h 30, pots de 30 000 | 33 600 pièces : 42 % d'une boulette | le moulin 1 entier : environ 1 000 pièces de plus par minute, remboursé en 34 min |
| 4 h, pots de 50 000 | 61 000 : 10 % des pots de nuage | 42 % du phare 2, soit environ 290 par minute (3 h 30) ; ou 17 % de l'étage de la boutique |
| 7 h, pots de 100 000 | 122 000 : 8 % du Cloud Roller | 11 % du château 5, soit environ 190 par minute (10 h 30) : on peint pour monter |

**Et sur toute la partie** (deux parties par ligne, six pour la moitié) :

| Il vend, là-haut | Gagné en 6 h de jeu | Le château se réveille |
|---|---:|---:|
| un voyage sur cinq | 3,8 millions | vers 6 h, sans rien de la Cloud Shop |
| un sur deux | 5,1 | à 9 h 26 |
| trois sur quatre | 5,7 | pas encore à 15 h : cinq étages, toute la Cloud Shop achetée |

Face à qui partage, presque tout peindre coûte un quart des pièces et réveille le château plus de trois heures plus tôt ; presque tout vendre rapporte 12 % de plus et ouvre toute la Cloud Shop, mais le château dort encore à 15 h. **Aucun des trois n'écrase les autres.**

### Ce qui peut rater

1. **« C'est le décor à colorier, en plus grand. »** Le décor (`Balance.scenery`) coûte 50 à 3 500 encre, une fois, sans y penser. Ici, douze étages, un chargement que l'on peut perdre, un choix à chaque pot plein, et un sol qui apparaît. **Si, à l'essai, il ne se demande jamais s'il vend ou s'il peint, il faut revoir la boucle.**
2. **« Et quand tout est peint ? »** Le château se réveille, et il reste la terrasse, l'orage et la collection, après 9 h 30 de jeu environ (mesuré). Prolongement simple si des joueurs y arrivent avant la zone suivante : une couche d'or sur les mêmes étages, sans bonus de plus.

3. **Le beffroi ne sert presque à rien** (#167). Une boulette offerte, par une quête ou un monstre, donne toujours un nouveau : une fois les dix-huit autres trouvés, c'est un néon à coup sûr. Les 24 néons de ces six parties en viennent, et le quatrième est là vers 4 h 38, avant le second étage du beffroi (5 h 43) : ses 550 000 d'encre n'achètent qu'une chance de doublon. C'est une règle, pas un chiffre, et elle existait avant la cité : **gardée telle quelle**, on demandera au bêta-testeur après son essai.

**Écartées après comparaison** : un marché du ciel qui achète l'encre plus cher (la route mange 14 % : payée x1,2, personne ne monte ; à x1,5, personne ne redescend ; rien ne se voit changer) ; une chasse à l'orage qui dore les dessins (une boombox qui se déplace, sans but long).

## 5. Y aller, en revenir

**Le haricot géant.** Sur la pelouse entre la page et le skatepark, (82 ; 34), à 33 studs du lance-pierres de la fête : un carré de terre, une petite plante endormie, des barricades et un chiffre. **Le château est au-dessus** (demande du bêta-testeur, septième retour : loin au nord, « ça perd un peu le sens de prendre le haricot magique ») : un nuage flotte sur le parc, la tige y entre, et le château est posé dessus, à droite de la tige vu des quatre ateliers. La place commune de secours (`Layout.SPARE`) est en (30 ; 78).

1. **17 gribouillis trouvés** : les barricades tombent.
2. On peint la plante : **90 000 encre en trois poussées** (20 000, 30 000, 40 000), soit 9 min environ. Elle monte par étapes, et n'entre dans le nuage qu'à la dernière : avant, on voit qu'il manque de la tige. C'est la première fois qu'on choisit de ne pas vendre, sans rien risquer : le haricot apprend la cité.
3. **Monter**, en 3 s : une feuille l'emporte autour de la tige, à la verticale, jusque dans le nuage ; écran blanc 0,4 s ; il sort des nuages de l'île d'arrivée, à côté du bout de la tige (`Sky.TIP`), face au château. Pas d'échelle : au dixième voyage, elle lasserait.
4. **Redescendre**, en 3 s : un toboggan de nuage, à côté de la cuve de là-haut, le jette dans le vide, caméra tournée vers la ville que l'on voit en dessous ; blanc ; il sort sous le nuage de la ville et arrive devant son atelier. Le planeur du Fossil Shop reste plié dans la cité.

Les deux vols passent par la demande `lift` (`server/City.lift`), et leur courbe est dans `shared/Lift` : dans la cité, elle ne passe jamais sous la hauteur des îles, sans quoi le nuage de secours croirait à une chute.

**Le nuage cache un saut de 500 studs** (la cité est au nord du monde, § 6), et rien ne doit le trahir :

- **Le saut n'a lieu qu'écran tout blanc** (`Lift.CUT`, `Lift.veil`), et le blanc est un nuage que l'on traverse (`client/VeilView`) : des touffes dessinées défilent, de haut en bas quand on monte, dans l'autre sens quand on descend. La barre d'encre reste dessus.
- **Les autres joueurs** voient le voyageur entrer dans un nuage et sortir de l'autre. Chez eux, son corps glisse d'un lieu à l'autre : il est éteint tant qu'on le voit entre les deux (`Lift.isCrossing`). On juge sur la place où on le voit, jamais sur l'heure : il a du retard.
- **De la ville, on ne voit pas non plus qui est dans la cité** : son île est éteinte, il flotterait dans le ciel. Corps (`client/CrowdView`), troupe et route s'éteignent avec elle.
- **L'île est là avant que le nuage ne s'ouvre** (`RoofView`, `isOut`) : effacée en fondu comme un toit, elle revenait 0,7 s après la coupe, et l'on voyait trois images d'un château sans mer de nuages.
- **Un seul château à la fois**, selon la caméra seule (`Loft.isAloft`). La limite est la portée d'une caméra autour d'un joueur au bord nord de la ville. Juger sur la hauteur et la profondeur séparément montrait la cité à qui regardait de haut depuis le bord de la colline.

**Le chiffre : 17.** Il existe 22 gribouillis, dont 4 néons ; l'un d'eux, Flash, attend la cité. Vrill, Ouate et Bizou sortent du kiosque dès The Deep End ouverte : **18 sans aucun néon pour 17 demandés**. Mesuré avec eux et les articles du Fossil Shop, bon joueur, douze parties sans un seul néon : le 17e arrive entre 104 et 161 min, 140 au milieu, dans les douze. Avant qu'ils existent : mesuré sur 6 parties, chance de néon mise à zéro, avec les prix de boulettes de `fossil.md` mais sans ses articles : le 17e arrive entre 124 et 155 min, 139 au milieu, dans les 6.
À 16, la porte s'ouvrirait 25 min après The Deep End : trop tôt. À 18, plus aucune place d'avance.

Le 17 est écrit dans `Sky.NEED`, et ces gribouillis existent, mais la zone garde `Zones.NEVER` tant qu'elle n'est pas finie : seul le panneau d'essai y mène. Les barricades suivent la porte.

**Le jour où on l'ouvre pour de bon** : `need = Sky.NEED` dans `Sky.install` ; l'appeler hors de Studio aussi (`init.server`, `init.client`) ; deux tests qui affirment que la zone est fermée (`Collection.spec`, Flash ; `Sky.spec`, « fermé à tous ») ; l'écran d'équipe à vingt-deux sur petit téléphone (#161). Essayé sur une copie, tous les autres tests rapides passent.

Sans le haricot fini, le serveur refuse tout dans la cité, même la porte ouverte.

**Sans néon ni chance**, on entre donc, et le moulin est sur l'île d'arrivée : on le finit sans jamais prendre la route.

## 6. La zone

344 × 516 studs, dont 72 000 studs carrés de sol (The Deep End : 37 000). Au nord du monde, hauteur 80, **jamais au-dessus d'un autre sol**. Plan tiré du code (`lune run tools/ciel.luau plan`) : [ciel.svg](ciel.svg).

| Quartier | Milieu ; taille | Ce qu'on y trouve |
|---|---|---|
| **L'arrivée** | (0 ; -560) ; 192 × 128 | haricot, cuve, toboggan, Loopy au début, moulin, page des cerfs-volants |
| **Le château** | (0 ; -863) ; 144 × 298 | la cour, puis les gradins, de z -796 à -1002 |
| Rocher du phare | (150 ; -690) ; 44 × 44 | 61 studs de vide, 10 % des pots |
| Rocher du beffroi | (-150 ; -700) ; 44 × 44 | 67 studs de vide, 11 % des pots |

Vers le château : 14 % des pots tout droit, au bord de l'orage ; 11 % par deux îlots, à l'écart. **De la ville, on ne voit rien de tout cela** : elle a son nuage et son petit château, étages peints compris (`shared/Loft`, `client/LoftView`). De la cité, on voit la vraie ville : la mer de nuages s'arrête sous l'île d'arrivée, au sud. Sur un téléphone de 4 Go très chargé, elle est entière ; à 2 Go, il manque les immeubles et les arbres, mais le sol, la mer, les ateliers et les grands repères restent (simulé).

**Essayé et abandonné** : la vraie cité vue de la ville, au loin. Trop petite, on ne la remarquait pas ; grossie deux fois, montée de 34 studs et cernée d'un trait, on la voyait, mais elle restait à l'horizon, sans rapport avec le haricot. La rapprocher pour de bon : ses îles butent sur The Deep End, 160 studs à gagner sur 626.

**Le nuage de la ville est dessiné**, avec les touffes des îles. Gonflé en boules, il avait l'air d'un boudin au milieu d'un monde au feutre. Ce que sa pose a appris :

- **Des cartes toujours parallèles à l'écran** : on passe dessous tous les jours, et elles n'ont ni tranche ni dos. Tournées vers la caméra une par une, elles pivoteraient sur elles-mêmes à l'aplomb.
- **Le trait épais n'est que sur le tour** : derrière chaque touffe, la même, plus grande et plus sombre, 9 studs plus loin et agrandie d'autant. À l'intérieur il ne reste que les boucles fines.
- **Le volcan passe juste à gauche de la tige**, vu de l'atelier 4 : le nuage monte vers elle, au-dessus de son visage. `Loft.spec` vérifie des quatre ateliers la porte, le visage du château et le volcan.
- **Une image transparente ne cache rien au moteur** : les boules opaques lui épargnaient la fête et la colline derrière elles. Une plaque blanche opaque, plus petite que le dessin et derrière lui, le lui rend : 353 appels de dessin sans, 332 avec, à la même image. Vue du départ, partie neuve : 329 en tout, 326 sans le nuage ; haricot fini et trois étages peints : 343, 336 sans lui. Une partie varie d'une vingtaine d'appels à l'autre, selon les dessins tirés : ne comparer que dans la même.
- **Il ne s'efface pas pendant un vol**, même traversé par la caméra : on le voyait pâlir juste avant le blanc. Et en s'effaçant, ses traits partent d'un coup (`rush`, `RoofView`) : revenus avant les murs, ils rendaient le château tout noir un instant.

| Page | Taille | Dessins | `work` ; `gain` ; `prize` | Revenu |
|---|---|---|---|---:|
| `kites`, les cerfs-volants | 120 × 76 | 14 petits, 7 moyens, grand dessin | 4,6 ; 1,40 ; 11 600 | 21 400, soit + 26 % sur la prairie (17 000) |
| `court`, la cour, en (0 ; -760) | 84 × 60 | 10 petits, 5 moyens | 5 ; 1,70 ; - | 22 800, si elle avait une cuve |
| `roof`, la terrasse | 60 × 34 | 7 petits, 3 moyens | 5 ; 1,70 ; - | comme la cour, à 2 % près |

Mesuré avec deux monstres et les dessins de la mer ; les siens, de mêmes tailles, remplacent chacun un des leurs (`kinds` de `Sky.PAGES`), et le requin et la bombe de la ville restent. Le dragon-cerf-volant, plus long à peindre que le léviathan, coûtait 5 % aux cerfs-volants : **la prime est passée de 9 000 à 11 600**, soit de 20 375 à 21 416 pièces par minute (40 parties, les mêmes, erreur 145). Ni boombox ni grand dessin sur `court` et `roof` (`equilibrage.md`, « Une petite page peut être en fête sans fin »). À vendre aux cerfs-volants sans avoir rien peint, on gagne plus qu'au récif : le test `Pay` le vérifie.

- **Dessins** : cerf-volant, avion en papier, montgolfière, oiseau à casquette, soucoupe. **Grand dessin** : un dragon-cerf-volant qui a le vertige.
- **Loopy, Kite Bully et Big Grumble** : règles (`shared/SkyFolk`) et écran en place, détaillés plus bas.
- **Gribouillis, faits** : Vrill, Ouate et Bizou sortent du kiosque dès la mer ; Flash au ciel. Aucun n'agit sur la route. Forces : [equilibrage.md](equilibrage.md), « Les coups dans le jeu ».

| Gribouillis | Son coup | Ce qu'on voit |
|---|---|---|
| **Vrill**, feutre | perce un couloir droit de 44 studs : 5 dessins au plus | il file de côté, foret en avant ; un trait parfaitement droit reste derrière lui |
| **Ouate**, aquarelle | pendant 10 s, la peinture du joueur sèche en 14 s au lieu de 6 ; ses dessins commencés et les 10 plus proches sont mouillés d'autant | elle bêle, un nuage se pose sur la page et pleut ; les dessins restent dorés ; un carré en haut à droite dit combien de temps |
| **Bizou**, aquarelle | pique les 5 dessins les plus proches, monstres d'abord | il bondit de l'un à l'autre, une tache à chaque piqûre |
| **Flash**, néon | un large couloir de 70 studs : 8 dessins au plus | il va de l'un à l'autre en éclair, un zigzag de peinture reste au sol |

  - **Vrill et Flash partent de côté**, à 35° près (`lane`, `server/Moves`) : vers le fond de la page, on ne voyait que le dos du foret, et le zigzag se tassait.
  - **Un trait de peinture s'enfonce à moitié dans la page** (`LIFT`, `Painters`) : posé dessus, il ressemblait à une barrière.
  - **Rejeté** : une Ouate qui mouille sans peindre. Son coup valait 0,1 % : la troupe finit presque tout avant que la peinture ait séché. Elle pose maintenant un soupçon de couleur.
  - **Flash n'existe pour le jeu que si la zone `sky` est ouverte** (`Characters`) : ni en chantier (Studio), ni absente (ailleurs). Le jour où `Sky.install` prend `Sky.NEED`, il apparaît partout, et le carnet passe à vingt-deux :
    l'écran de l'équipe tombe alors à 35 px par autocollant sur Galaxy A06, sous les 40 voulus. À revoir ce jour-là.
- **Cloud Shop** (`shared/CloudShop`), étage 3 : pots 100 000 (600 000 pièces), pinceau Cloud Roller (1,5 M), pots 200 000 (3 M). En vendant la moitié du temps : environ 45, 110, puis 205 min d'écart (calculé). Effet mesuré : partie 4. Articles en volume (`PotModel`, `BrushModel`), étal `chateau/meuble_etal` ; ni enseigne ni vignette dessinées pour elle.

### Ceux qui y vivent

Tout est dans `shared/SkyFolk`, qui n'entre dans les listes du jeu qu'avec la cité. À l'écran : `MonsterStyles` et `MonsterPoses` pour les deux monstres, `GrumbleView` pour les visites du second, `Cast` pour Loopy, `LiftView` et `PaperPlane` pour son avion.

**Kite Bully** : niveau 12 et 13, 170 de vie, 33 par coup, 3 400 pièces + 1 700 encre, retour en 4 min. Deux aux cerfs-volants, deux à la cour, un sur la terrasse. Il ne quitte jamais sa page, donc jamais sur la route : l'orage suffit. Il annonce son piqué en filant tout droit en l'air : à mi-annonce, 0,4 s avant le coup, il est déjà en haut ; son disque rouge au sol dit où il tombe.

**Big Grumble**, l'orage en personne (`server/Grumble`) :

- **Il vient toutes les 12 min jouées dans la cité.** Ni en ville, ni immobile depuis 20 s, ni à terre, le temps ne passe pas ; il s'enregistre. Annoncé 20 s avant, il se pose sur la cour, puis sur la terrasse une fois le château fini, et y reste 3 min, ou tant qu'on se bat.
- **Posé, la route de son joueur ne craint plus l'orage.** La route est commune : seules les pastilles que ce joueur a peintes sont épargnées, chez lui comme chez les autres (attribut `Grumble`).
- Les Kite Bullies lui laissent la page, et n'y reviennent que 10 s après sa défaite (`Balance.grumble.calm`) : le temps de ramasser. Quitter la page, ou tomber KO, ne le guérit pas. Parti, il n'enlève rien.
- **3 trombones à coup sûr, une boulette une fois sur quatre**, au sol 45 s. Ni pièces ni encre, ni matériau nouveau : une troisième monnaie à expliquer pour rien.
- **À plusieurs, chacun a le sien**, comme ses dessins, ses monstres et son château : lui seul le voit, le bat et est payé. Un boss commun sur la cour, privé sur la terrasse, aurait demandé deux règles, et il aurait fallu compter la part de chacun pour qu'un ami immobile ne soit pas payé.
- **On ne gagne rien sans rien faire** : la troupe ne le blesse que si son joueur a peint depuis moins de 9 s (`Page.isPainting`). Peindre la page à côté de lui suffit. Son joueur arrêté, elle le laisse et ne dépense aucun coup (`Troop.rally`).
- **Il ne perd jamais toute sa vie en moins de 25 s** (`Balance.grumble.least`), une seconde d'avance comprise : sans ce plafond, l'équipe la plus forte le battait en 13 s.

**Ce qu'on en voit** (`client/GrumbleView`) :

- **L'orage fait 31 × 20,2 studs, à 37,6 de haut** (`StormView.SIZE`), assez bas pour que son visage reste sous la barre du haut quand on approche. Big Grumble le remplace à la même image, à la même place et à sa largeur (`GrumbleView.CLOUD` ; mesuré : 31,0 puis 31,5) : changer l'un, c'est changer l'autre, un test le vérifie.
- **Annoncé**, l'orage de la route se fâche : il gonfle, gronde, et son ombre grandit sur la page où il va tomber. Il ne la quitte que dans la dernière seconde et demie, et **la pluie et son disque restent sur la route jusqu'à ce qu'il se pose** : c'est là que la route cesse de le craindre.
- **Posé et seul**, il boude sur sa page, montré plus grand quand on est loin (`FAR`, `MOST`) : à sa vraie taille, il ferait 45 pixels de large environ depuis l'arrivée (calculé, écran haut de 720). Dès que le combat commence, `MonsterView` le reprend là où il est ; quitter la page le lui rend.
- **Un carré en haut à droite** (`Buffs`, attribut `GrumbleNews`) dit ce qu'il fait et où, de toute la cité.
- **Il ne craint que qui peint, et cela se lit sur lui** : tant que son joueur ne peint pas (attribut `Hand`, la règle même du serveur), sa barre est grise, et « Paint to hurt him! » est écrit dedans. Dès qu'il peint, elle redevient rouge, et des gouttes de sa couleur volent vers l'orage.
- **Son étiquette** tient au ras de sa tête, descend devant lui plutôt que de passer sous les jauges (`Framing.lower`), et rapetisse quand on s'éloigne : à taille fixe, sur Galaxy A06, elle le cachait. Passé derrière lui, on le voit au travers.
- **La barre de vie commence au bord de la pastille du niveau** (`FROM`, `client/MonsterTag`) : ses 9 derniers pour cent passaient dessous, et il se battait encore plusieurs secondes, barre vide. Vaut pour tous les monstres.
- **Battu**, il gonfle et éclate en arc-en-ciel, puis un petit nuage neuf redescend sur la route. **Parti**, il dit « HMPF! I'll be back! » et y remonte.

Durée du combat, mesurée (`lune run tools/ciel.luau grumble`, joueur qui esquive un coup sur deux, 16 combats par ligne, 8 et 6 pour la plus forte) : milieu, puis du plus court au plus long.

| Équipe | Joueur « bon » | Joueur « moyen » |
|---|---:|---:|
| 4 gribouillis | 52 s (51 à 83) | 53 s (51 à 88) |
| 7 gribouillis | 38 s (34 à 44) | 39 s (35 à 54) |
| 13 gribouillis | 41 s (38 à 43) | 40 s (37 à 55) |
| 14, la plus forte, toutes ses étoiles, sous boombox | 24 s | 24 s |
| Il ne peint pas | jamais battu | - |

**Avec Vrill, Ouate, Bizou et Flash** (`neufs`, `neufsforts` ; 12 combats par ligne) : 59 s à quatre, 45 à sept, 40 à treize ; 24 s pour la plus forte équipe qui les compte. Aucune sous 20 s.

Une troupe de 7 fait aussi bien qu'une de 13 : quatre combattants au plus (`Balance.monsters.crowd`). Avec un seul gribouillis et un pinceau sans cran, 3 min 50 : on n'arrive pas là-haut ainsi équipé.

**Ce qu'il rapporte en une heure**, face au reste du jeu (calculé ; le reste vient de [explorer.md](explorer.md)) :

| Source | Trombones | Boulettes |
|---|---:|---:|
| Big Grumble, une heure entière dans la cité | 15 au plus | 1,25 au plus |
| Cachettes et monstres | 18 à 27 | - |
| Commandes de Smudge | 12 à 14 | - |
| Boulettes achetées 80 000, à 21 400 pièces par minute | - | 16 |

Il ajoute environ un tiers de trombones à qui les cherche partout : une raison de monter, pas la meilleure façon d'en gagner.

**Loopy**, aviatrice dans un avion en papier, qui a le vertige. À l'arrivée, puis dans son hangar dès l'étage 1 du château (`upstairs`, lu par `Story.place` dans `book.city`). Un étage déjà peint et une cour déjà vue comptent (`courtSeen`, enregistré) : rien n'est à refaire. L'encre versée d'avance par le panneau TEST, elle, ne compte pas. Son vertige se voit : elle grelotte, avance d'un tour de roue pour regarder en bas, et recule d'un bond. Son hangar peint, elle le rejoint en avion, en hurlant.

| Quête | But | Récompense |
|---|---|---|
| `loopyMill` | un étage du moulin | 80 000 pièces, 3 trombones |
| `loopyCourt` | atteindre la cour | 90 000, 3 |
| `loopyJars` | 3 fois, pots pleins à 90 % au départ de l'île, encore à moitié au château, sans chute, KO ni vol (`server/Haul`) | 110 000, 3 |
| `loopyKites` | 4 Kite Bullies | 120 000, 4 |
| `loopyGrumble` | Big Grumble | une boulette aquarelle, 5 trombones |

**Son avion** : troisième vol de `shared/Lift` (« plane »), du disque `Sky.PLANE` au bord du plus haut étage peint, en 3 s. **Il ne porte pas l'encre** : pots remplis à plus de 10 %, il refuse (« Too heavy! »). Sinon, on irait des cerfs-volants au château pots pleins sans jamais peindre la route ni croiser l'orage. À rouvrir d'un chiffre : `Balance.plane.most = 1`. Il n'est sur son disque qu'une fois un étage du château peint. Pots trop pleins, il s'affaisse avant même qu'on demande, et un écriteau dit « Too heavy! Empty your jars first » ; refusé, il tremble, et des points au sol mènent à la cuve. Rien au milieu de l'écran.

### Cacher le dessous des îles

Il a vu des plateformes grises sous « 2-3 ovales ». Quatre règles :

1. **Le sol est mince et rentré de 6 studs** sous les nuages : de nulle part on n'en voit la tranche.
2. **Des rideaux de nuages** autour de chaque bord : une longue image répétée (`Texture`), pas des boules ni une touffe par pièce. Le rang du haut dépasse le sol de 2 studs, celui du bas pend sous l'île.
3. **De grosses touffes pendent** sous chaque île, pour la vue d'en bas et de la route.
4. **Une mer de nuages** 20 studs plus bas ferme la vue, sauf au sud, où l'on voit la ville : ni le vide, ni les collines d'horizon. Ce ne sont pas des touffes mais **un carreau opaque de 64 studs** (`cite/nuage_mer`), répété sur une seule grande pièce, bordée de grosses touffes. Le même carreau va sous le sol des îles.

Quatre images (`png/cite/nuage_…`), en jeu (`World/Islands`) : `touffe_a` et `touffe_b` en alternance au rang du haut, `panse` au rang du bas et dessous, `mer`. Fixes, elles ne demandent pas de calcul à chaque image, contrairement aux cartes de `CardView`. Ce que la pose a appris :

- **Tourner les touffes de 10° au plus.** À 23°, une sur deux se voyait par la tranche dès qu'on longeait l'île : une plume, pas un nuage. Autour d'un rocher ou d'un îlot, celles du nord et du sud se tournent vers la route. Aucune touffe de côté près d'un coin.
- **Le sol qu'on voit fait 0,2 stud d'épaisseur** : penché au-dessus du bord, on voyait sa tranche entre deux touffes.
- **Le dessus de la mer se teinte de gris** : il prend plus de lumière que les touffes dressées, et ses crêtes se perdaient dans le blanc.
- **Deux collines de l'horizon perçaient la mer** : elles s'effacent en fondu quand la caméra passe au-dessus des nuages (`SiteView`), et reviennent en ville.
- **Chaque face d'image est un appel de dessin**, quelle que soit sa longueur : c'est pour cela que les touffes sont devenues des rideaux (`World/Islands`, `CURTAINS`). Ce que la ville ne peut pas voir s'éteint tant qu'on y est.
- **Roblox trie les images transparentes par le milieu de leur pièce.** Un rideau long comme l'île passait devant le moulin et les maisons, ou derrière eux, d'un seul bloc : il est coupé en tronçons (`Sky.SPLIT`), et ses faces intérieures sont reculées.

**Mesuré avec la version grise**, au vrai nombre de nuages, mais en boules : poste chargé (67 à 96 %, huit simulations en même temps), même cadrage, base bdf3e09 mesurée entre les deux séries de la version grise. Durée d'une image, puis celle du ciel vide au même moment :

| Vue | Avant | Version grise |
|---|---:|---:|
| Route | 42 ms (vide 40) | 48 et 48 ms (39 et 40) |
| Cour | 52 ms (41) | 59 et 65 ms (40 et 39) |
| Château | 48 ms (39) | 51 et 54 ms (39 et 42) |

Soit 3 à 13 ms de plus par image. Une boule de nuage pèse des centaines de triangles, une image à plat deux.

**Remesuré avec les vraies images** (base a31667c, puis la branche, mêmes caméras, mêmes étages peints, poste chargé de 79 à 100 % par un autre lot, sauf la fin d'une série). « En plus du vide » : durée d'une image moins celle du ciel vide au même moment, médiane de 9 alternances ; deux séries de la base, trois de la branche.

| Vue | En plus du vide, avant | Après | Triangles | Appels de dessin |
|---|---:|---:|---:|---:|
| Ville | 28 et 32 ms | 21 à 24 ms | 254 000 → 125 000 | 317 → 550 |
| Route | 20 et 24 ms | 17 à 28 ms | 140 000 → 39 000 | 58 → 370 |
| Cour | 33 et 42 ms | 13 à 30 ms | 65 000 → 36 000 | 55 → 135 |
| Château | 24 et 28 ms | 14 à 25 ms | 18 400 → 14 100 | 8 → 25 |

Plus léger partout, sauf sur la route, où l'écart est dans le bruit. Mémoire des images : 178 Mo, puis 212.

**Cité entière, rideaux compris** (base 571d0b6, puis la branche ; château à trois étages). Objectif : 400 appels de dessin en ville, 150 sur la route.

| Vue | Appels : base, touffes, **rideaux** | Triangles : base, rideaux | Poste calme : image (ciel vide 16 ms) |
|---|---:|---:|---:|
| Ville | 317, 550, **408** | 254 000, 103 000 | 23,8 ms |
| Route | 57, 370, **143** | 138 000, 72 000 | 18,7 ms |
| Cour | 56, 135, **87** | 67 000, 70 000 | 21,8 ms |
| Château | 8, 25, **28** | 18 000, 43 000 | 22,5 ms |
| Arrivée | 57, -, **177** | 149 000, 72 000 | 22,6 ms |

La ville était alors 8 appels au-dessus de l'objectif, dont 18 pour un trait autour du château. **Depuis, elle a son petit château et son nuage, et la vraie cité y est éteinte** : ce trait n'existe plus, et le compte est au § 6, « Le nuage de la ville ». La base n'a été mesurée que sur un poste un peu plus chargé (vide 22 à 31 ms) : elle ajoutait alors 7 à 12 ms au ciel vide, la branche 5 à 11 dans les mêmes conditions, donc **pas plus lente**. **Jamais mesuré sur un vrai téléphone.**

## 7. Images et lots

**84 images.** Lieu, 47, soit 61 Mo en mémoire (calculé, sans compression) : trois bâtiments (6), ailes du moulin et cloche du beffroi (4, à part pour bouger), marches du château (6), visage (1, tous ses morceaux), bonnet et toits (4), meubles (8), petites maisons (6), nuages (4), haricot et barricade (5), toboggan (1), orage (2). L'orage est Big Grumble avant qu'il se pose : le même nuage, sans jambes ; il guette, puis il tonne dès qu'un joueur vient vers lui sur la route. Seulement dessous, personne ne l'aurait vu : il est alors plus haut que l'écran. Le meuble du hangar est l'avion de Loopy, déjà dessiné avec elle. Vivant, 37 : cinq dessins (10), grand dessin (12), Kite Bully (3), Big Grumble (3), Loopy (1), quatre gribouillis (8).

| Lot | Contenu | Studio | Dépend de |
|---|---|---|---|
| 1. Socle | zone, étages et droit d'y monter, encre versée, statistiques, sauvegarde ; un joueur simulé qui fait la tournée | non | rien |
| 2. **Version grise** | haricot, route, moulin, château en volume jusqu'à l'étage 3, sans images ; **il l'essaie avant la suite** | oui | 1 |
| 3. Images | les 84 | non | 2 |
| 4. La cité | îles, nuages, château complet, maisons, boutique | oui | 2, 3 |
| 5. Règles | gribouillis ; monstre, mini-boss, quêtes, avion : **faits** | non | 1 |
| 6. Ce qu'on voit | gribouillis, monstre, mini-boss, Loopy | oui | 3, 5 |
| 7. Réglage | prix, porte, partie entière | non | tous |

**Ce que l'essai gris doit dire** : a-t-il envie de monter ? Hésite-t-il entre vendre et peindre ? Voit-il toujours son personnage dans le château, au doigt sur téléphone compris ? Tomber avec la moitié de son encre le fait-il rire ou arrêter ?

**Version réduite**, un peu plus de la moitié des images : l'arrivée, la cour et le château jusqu'à l'étage 3, le moulin et les petites maisons, un seul rang de dessins neufs, deux gribouillis (porte à 16) ; ni phare, ni beffroi, ni mini-boss. La phrase du début reste vraie.

**Repli** si l'intérieur ne tient pas à l'essai (caméra, téléphone) : le château redevient une image à étages, comme le moulin. Prix et bonus ne changent pas ; boutique et Loopy retournent sur l'île d'arrivée.

**L'essai** : dans Studio, le panneau TEST « The Sky » (`TrialStart`) pose le joueur au pied du haricot, pots pleins, avec de l'encre déjà versée partout ; il reste 99 000 encre jusqu'à l'étage 3, aux vrais prix. Un étage déjà avancé quand vient son tour : `player.cityAhead`, qui n'existe que là. Joué aux vraies touches, sans aide : étage 3 en 13 min 57 en version grise ; cité entière, marche en partie conduite par un script : 12 min 33. Un second panneau, **« The Top »**, montre le haut sans des heures : trois étages peints, départ dans la cour, pots de 50 000, 2,2 M de pièces pour la boutique, et 36 000 d'encre à verser pour chacun des étages 4 à 6.

**Le panneau fait entrer dans une zone encore en chantier** : les pages n'y étaient créées qu'à l'arrivée, et celle des cerfs-volants restait vide un moment. Elles sont prêtes d'avance pour qui y est déjà entré (`Sim`, `stepOpening`).

## 8. La route : règles gardées et pièges

Réglages dans `Balance.road` : portée 16 studs, largeur 10, 0,16 % de la contenance des pots par stud, 6 s avant de tomber, moitié de l'encre perdue en tombant.

- **Le prix est une part des pots, pas une somme** : une somme fixe ne pèserait plus rien avec de grands pots.
- **Une page est à 16 studs au moins d'un bord d'où part la route** : sinon, peindre un dessin en pose. La cour a été reculée de 2 studs pour cela.
- **Le client pose, le serveur juge**, avec 0,6 s et 2 studs de tolérance : sans cela, on tombe à travers sa propre route.
- **L'orage n'est pas répliqué** : sa place se calcule d'une horloge commune.
- **La troupe suit la trace** (`shared/Tail`) : en l'entourant, elle marchait dans le vide.
- **La caméra monte de 12 studs** sur la route : sans cela, les pots cachent ce que l'on peint.
- **Rejeté** : la chute gratuite, pots pleins ; des îlots alignés sur la ligne droite (aucun choix) ; un texte pour prévenir de la panne.

## 9. Trois mini-jeux, pour plus tard (#150)

Aucun n'entre dans la première version. Chacun dure moins d'une minute, se quitte en marchant, et ne fait rien perdre.

1. **Le labyrinthe qui s'efface.** Un labyrinthe dessiné au sol, en ville. On le voit en entier 3 s, puis il pâlit et l'on avance de mémoire. Au centre, un trombone. Un nouveau tracé toutes les 10 min.
2. **Le trait sans lever la main.** Un grand dessin en pointillés : on le suit en courant, d'un seul trait, avant que l'encre sèche. Réussi, il se lève et s'envole. Plus on est près de la ligne, plus il paie. C'est le plus proche du jeu.
3. **Un, deux, trois, Mamie.** Mamie Bombe tourne le dos : on avance vers sa bombe de peinture. Elle se retourne : on s'arrête, troupe comprise. Pris, on repart du début. Arrivé, elle repeint la page d'à côté. Drôle seul, bien mieux à quatre.
