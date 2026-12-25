# Gribouillis : la carte du monde ouvert

23 décembre 2026, issue #73. Décidé par le pilote, à la demande du bêta-testeur (« à toi de le voir, à toi de réfléchir »), d'après sa vidéo de Bee Swarm
Simulator (`worktrees/.briefs/retours-2/analyse-bss.md`). **Prime sur `monde.md` et `premiere-heure.md`** pour les lieux, l'ouverture des zones, l'atelier, les
boutiques, les quêtes et les gommes. Rythme mesuré par simulation : voir « Rythme » ; aucun humain ne l'a encore joué.

## L'idée

Une **cuvette de papier**. Au centre, bas et plat, une petite ville. Autour, des terrasses de plus en plus hautes, chacune avec son thème, sa couleur, ses pages, ses monstres et son grand
repère qu'on voit depuis la ville. On voit toujours la suite avant d'y avoir droit. Rien n'est posé au hasard : chaque objet dit où l'on est, ou sert à quelque chose.

Repère : studs, le parc centré sur l'origine, nord vers -z, `y` du sol. Un joueur marche à 20 studs/s (`CharacterWalkSpeed`).

**Les coordonnées qui font foi sont dans `src/shared/Layout.luau`** ; [carte.svg](carte.svg) en est le dessin, refait par `lune run tools/carte.luau`.
Les écarts avec les tableaux ci-dessous sont listés à la fin.

![La carte vue de dessus](carte.svg)

## Les zones

| Zone | Porte | Sol | Emprise (x ; z) | Thème | Repère géant | Boutique | Personnage | Monstre |
|---|---:|---:|---|---|---|---|---|---|
| **Downtown** | libre | 0 | -170..180 ; -88..150 | petite ville : rues, trottoirs, immeubles alignés, parc | la rangée d'ateliers | Art Shop | Sket | Gomme (Eraser) |
| **The Docks** | 4 | +0,5 | -170..150 ; -190..-104 | port : grue, conteneurs, bateau, caisses | la grue | aucune | Pigeon (à la porte), Mamie Bombe | Crabe agrafeuse (Stapler Crab) |
| **Haunted Fair** | 8 | +16 | 250..440 ; -60..155 | fête foraine hantée, de nuit : violet, orange, guirlandes | la grande roue | Prize Booth | Zaza, voyante fantôme | Ballon clown (Balloon Clown) |
| **Dino Hill** | 11 | +36 | 175..440 ; -335..-130 | préhistoire : volcan, os, fougères | le volcan | Fossil Shop | Rocky, tout petit dinosaure très vieux | Taille-crayosaure (Sharpenosaur) |
| **The Deep End** | 14 | -12 | -120..150 ; -335..-190 | au nord des Docks, derrière la vanne : le fond d'une mer vidée ([abysses.md](abysses.md)) | la baleine | Wreck Shop | Captain Bob | Poisson perforatrice (Punch Fish) |

**Le chiffre d'une porte est le nombre de gribouillis différents trouvés** (celui du carnet, « 9 / 18 found »). Assez : la vitre se traverse en marchant, sans rien payer.

## Les pages

| Page | Zone | Centre (x ; z) | Taille | Sol | Forme et densité | Grand dessin |
|---|---|---|---|---:|---|---|
| `first` Parc | Downtown | 0 ; 0 | 140 × 108 | 0,4 | la grande page de tous les jours (inchangée) | oui |
| `alley` Ruelle | Downtown | -118 ; 10 | 48 × 36 | 0,4 | toute petite, très dense, petits dessins | non |
| `skatepark` | Downtown | 135 ; -10 | 84 × 60 | 0,4 | moyenne, beaucoup de skates | non |
| `quay` Quai | The Docks | -20 ; -132 | 160 × 44 | 0,9 | long couloir au bord de l'eau | non |
| `deck` Conteneurs | The Docks | 110 ; -140 | 72 × 60 | 12 | en hauteur, sur des conteneurs | non |
| `bigtop` Chapiteau | Haunted Fair | 320 ; 0 | 100 × 100 | 16,4 | carrée, sous un chapiteau ouvert | oui |
| `ghosts` Allée des fantômes | Haunted Fair | 340 ; 95 | 130 × 40 | 16,4 | couloir entre des stands | non |
| `hill` Grande Prairie | Dino Hill | 330 ; -235 | 180 × 140 | 36,4 | la plus grande de toutes | oui |
| `nest` Nid | Dino Hill | 205 ; -190 | 56 × 44 | 44 | petite, perchée, vue sur toute la ville | non |

Chaque thème a ses propres dessins à peindre, mêlés à quelques-uns de la ville. Une page plus haute demande plus de travail et paie
plus (`work`, `gain` de `Fields`) ; son grand dessin rapporte en plus une prime en pièces (`prize`). Règle et mesures : [equilibrage.md](equilibrage.md), « Une porte doit rapporter ».

## Le centre

- **Les ateliers** : un par joueur, quatre en rang au sud, `x` = -45, -15, 15, 45 (« on va avoir que 4 joueurs par serveur »), un petit square à chaque bout, façade à `z` = 118, tournée vers le parc ; un disque au pied, à `z` = 104, où l'on verse. **Attribué d'office
  à l'arrivée, on apparaît devant**, face au parc. Nom du joueur, sa cuve à visage, et un grand panneau où sont collés les gribouillis de son équipe, une case par place : c'est sa vitrine, les autres la voient. On y
  verse son encre et on y change son équipe. **On n'y achète rien.** On ne verse que chez soi. Rien n'est partagé, rien ne se vole.
- **Art Shop** : bâtiment à l'est de la place, (115 ; 96), ouvert vers l'ouest, sous un toit de tuiles violettes et un auvent rayé qui s'effacent pour qui entre. **Kiosque aux boulettes** à l'ouest, (-115 ; 96) : boulettes et cases d'équipe.
- Rues entre le parc et les immeubles, trottoirs, passages piétons, un mur des grands dessins, un arrêt de bus. Le canapé, la borne, le caddie servent une scène (un vide-grenier devant le kiosque), ou disparaissent.
- **La rivière** (z = -96) reste infranchissable, sauf par le pont (x = 8). La porte des quais est au bout, gardée par Pigeon.

## Monter et redescendre

- **Vers la fête** : rampe large de (190 ; 60) à (250 ; 60), 16 studs de haut. Porte « 8 » en haut.
- **Vers la colline** : rampe large au nord de la fête, de (320 ; -58) à (320 ; -130), 20 studs. Porte « 11 » en haut.
- **Conteneurs** : escalier depuis le quai. **Nid** : passerelle depuis la prairie.
- **Lance-pierres** : sur la place, un par zone haute, avec son chiffre, pour y retourner. **Aucun ne ramène : on rentre à pied** (demande du bêta-testeur, #103). Du milieu d'une page à l'atelier
  du bout, par le plus court chemin (`lune run tools/walk.luau retour`), pieds nus puis avec les premières chaussures : chapiteau 20,3 et 18,1 s, fantômes 20,5 et 18,3, prairie 28,1 et
  25,1, nid 31,6 et 28,2. Moins de 35 s partout : pas de raccourci de plus.
- **Raccourcis à colorier** : c'est à cela que sert de peindre le décor. Chacun est un dessin **à plat, posé là où il servira**, qui se lève en volume une fois peint : une échelle du skatepark vers la fête (il
  faut quand même la porte), une rampe du quai qui ramène au parc, un pont de planches entre conteneurs et quai. Prix visible seulement tout près.
- Le mur d'enceintes, le camion, le panier et le château d'eau gardent leur effet ; chacun va dans la zone où il a un sens et le dit quand on lui parle ou qu'on s'en approche.

## Les boutiques

On entre à pied, les objets sont posés en vrai sur les étagères. Près du comptoir, « E » : la caméra se place devant un objet, deux flèches pour passer au suivant, une fiche courte (nom, effet, prix), un bouton qui dit
l'état (acheter, déjà à toi, « Too expensive »). Rien d'autre. On sort quand on veut.

- **Une famille est toujours au même endroit** : pinceaux et vitesse à gauche en entrant, bocaux au fond, chaussures à droite. Une seule exception : au Prize Booth et au
  Fossil Shop, l'article vedette (rouleau, bottes-fusées) est au milieu du fond, dans l'axe de la porte, pour se voir de la rue. Tout y est, même ce qu'on a déjà ou ce qu'on ne peut pas payer.
- **Le kiosque** suit le même principe, dehors : le distributeur de boulettes, puis l'étal des cases d'équipe (celles de Zippy, Grumpf et Plume, puis la case vide suivante).
- **L'ordre des paliers se voit** : l'article d'après est sur l'étagère, son bouton dit lequel prendre d'abord (« Twin Jars first »).
- **L'écran de l'équipe** (touche C, à son atelier seulement) ne vend rien : il montre les vingt et une cases (une par gribouillis), les fermées comprises.

| Boutique | Vend |
|---|---|
| Art Shop | bocaux 2 à 5, pinceau large, crans du petit pinceau puis du pinceau large, baskets (700) |
| Prize Booth | bocal 6, rouleau, crans du rouleau, patins à roulettes (9 000) |
| Fossil Shop | planeur (15 000), queue de dinosaure (40 000), bocal 7, bottes-fusées (50 000) ; voir [fossil.md](fossil.md) |
| Wreck Shop | bocaux 8 et 9, aérographe, crans de l'aérographe |

Les chaussures sont nouvelles : elles font marcher plus vite (à titre d'essai : +12, +25 et +40 %).

## Les monstres

- Un ou deux par page, **sur presque toutes les pages, dès la ville**. Ils apparaissent quand on approche, et reviennent un moment après leur mort (1 à 5 min selon leur force). Jamais sur la page `alley`, ni avant le premier achat
  d'un nouveau joueur.
- Ils avancent vers le joueur et frappent au contact. **La troupe se bat seule** pendant qu'il continue de peindre ; son pinceau les blesse aussi. Un combat dure 5 à 13 s.
- Barre de vie dessinée au-dessus, nom, niveau. Touché : l'écran rougit un instant, on perd **de la vie** ; à zéro, KO, et l'on se relève devant son atelier (`monstres.md`).
- Vaincu, il éclate en jetons à ramasser : pièces, encre, parfois une boulette.
- Ils remplacent la gomme voleuse (`server/Gum`) : la Gomme devient le monstre de la ville, et ne mange plus les dessins.

## Les quêtes

Chaque personnage a **sa propre suite**, on peut en mener plusieurs à la fois, et tout ignorer. Elles se suivent dans l'onglet, rien ne s'affiche sinon. Plus aucune ne dépend d'un nombre de pages tournées pour s'ouvrir : être arrivé
jusqu'au personnage suffit. Récompenses en pièces, encre et boulettes.

## Fluidité

Une page lointaine est une seule image. Décor en pièces peu nombreuses et partagées, sans ombre pour les petites. Chargement par morceaux de Roblox (`StreamingEnabled`) à étudier dès le premier lot. Mesure avant et après
chaque lot, même poste, même endroit.

## Écarts au plan, écrits dans `Layout`

- **Nid** : la prairie commence à 7 studs de sa page, trop peu pour une passerelle. Son socle avance donc vers le sud, et la passerelle y arrive depuis le bas de la
  prairie, à deux pas de la porte de la colline.
- **Rampe du quai** (`ramp4`) : son ancienne place est sous la page du quai. Elle est au bord de l'eau, face au parc, et lance par-dessus la page et la rivière.
- **Méga rampe et rampe du quai** se suivent : moins de 70 studs à pied de l'une à l'autre (40 du temps du petit quai).
- **Rampe de la colline** : elle part de z = -60, le bord de la fête, et non de -58.
- **Ville** : le terrain va jusqu'au pied de la falaise (x = 250), les rues s'arrêtent à 180.
- **Mur d'enceintes** : à la fête, entre ses deux pages. **Château d'eau, camion, panier** : en ville. **Coin de Sket** : entre le parc et le skatepark.
- **Place commune de secours**, en (30 ; 78), seulement quand les quatre ateliers sont pris.
- **Haricot**, en (82 ; 34), entre la page et le skatepark ; au-dessus du parc, un nuage et le petit château ([ciel.md](ciel.md), § 5). Le banc et l'arbre qui étaient là sont un peu plus loin.

## Construire une zone

Un module par zone, dans `server/World` : `Downtown`, `Docks`, `Fair`, `Hill`, `Deep`. `init` est le sommaire. **Un décor = une ligne de données**, posée avec les
outils de `Build` ; les coordonnées des lieux viennent de `Layout`.

| Outil de `Build` | Ce qu'il fait |
|---|---|
| `terrace`, `ramp`, `stairs`, `cliff` | socle plein, rampe pleine, marches (on monte sur une pente invisible), pans de roche avec les passages à laisser libres (`gaps`) |
| `tower` | immeuble : une boîte par suite d'étages pareils, calques de `ville/`, toit dressé |
| `card`, `cards` | image dressée (`CardModel`) : une pièce, une face, que `client/CardView` tourne vers la caméra ; `fixed` : elle garde sa façade ; `solid` : rayon qui arrête le joueur |
| `landmark` | grand repère, en images fixes imprimées des deux côtés |
| `gate` | l'arche d'une zone ; la vitre et le chiffre sont au client (`ZoneView`), les mesures dans `shared/Gate` |
| `slab`, `disc`, `fence`, `signpost`, `write` | dalle au sol, disque de ce qui s'utilise, clôture basse, panneau dont chaque pancarte pointe vers son lieu, texte |

Les trois zones hautes ont en plus `Scenes` :

| Outil de `Scenes` | Ce qu'il fait |
|---|---|
| `landmark` | grand repère d'une seule image, qui se tourne vers le joueur (grue, volcan) |
| `shop` | boutique où l'on entre : murs pleins, porte percée, 24 × 20 studs vides, un toit (`roof`) au thème du lieu |
| `roof`, `gable` | toit d'une boutique, d'après son profil : pentes à rangs ou à rayures, pignons ; il s'efface pour qui entre |
| `hills`, `plain` | collines d'horizon et couleur du terrain hors du monde |
| `triangle` | toile tendue entre trois points (deux cales), pour le chapiteau |

- **Ce qui bouge** passe par `shared/Motion` : le serveur pose et étiquette la pièce, `client/MotionView` l'anime. Quatre mouvements lents : la roue (48 s par tour), ses
  nacelles, le bateau, la fumée.
- **La nuit de la fête est peinte** (`client/SkyView`) : l'heure reste celle du jour et le ciel change d'images, derrière un voile de brume, au passage de la porte.
  La vraie nuit de Roblox (`ClockTime` 23,9) noircit le ciel, et la page avec.
- **Ce qui coûte est surtout le nombre d'images** : un conteneur n'imprime que les faces qu'on peut voir, à plus de 100 studs, les dessins d'une
  page sont aplatis en une seule image (`CanvasGroup`, `DrawingView`), à 2,5 pixels par stud : plus fine, elle hache les traits ; les cacher laissait des feuilles vides, guirlandes et enseignes ont une distance (`MaxDistance`). Un cylindre cerné pèse 336 triangles, une boîte 24 : ce qui est petit est carré.
- **Deux paquets par zone** (`Build.stage`) : `ground`, persistant (sols, falaises, portes, grands repères), et `decor`, un modèle atomique par immeuble ou objet
  (`Build.object`). Ce qui doit se voir de loin va dans `ground`.
- **Rien de visible et solide entre le joueur et sa caméra** : Roblox la ferait bondir vers lui. Une carte s'arrête par un cylindre invisible.
- **Un mur plein peut porter un trait, la caméra s'en écarte** : Roblox l'arrête au ras du mur, donc dans le trait qui en dépasse, et tout l'écran devient noir. `CameraGuard` la garde
  à 0,6 stud des murs visibles : un trait plus épais demanderait d'augmenter `MARGIN`.
- **Toit et façade d'une boutique s'effacent pour ce joueur seulement** (#113, #120) : sans toit, le bâtiment paraissait inachevé de la rue ; plein, il cacherait les étagères et le joueur. `Roofs` dit
  quand (il est dedans, sa caméra y est, ou la boîte du toit passe entre les deux), `RoofView` fait le fondu : 0,2 s pour partir, 0,4 s pour revenir, après 0,3 s d'attente et 3 studs de recul, donc sans
  clignoter au seuil. Tout ce qui surplombe l'entrée (auvent, linteau, enseigne) s'ajoute au paquet que rend `Scenes.roof`, dans la boîte de `Roofs.BOX` : `World.spec` vérifie les deux.
  Rien n'y est solide, sauf les trois murs de façade de `Scenes.shop` : effacés, ils arrêtent toujours le joueur, mais plus la caméra (Roblox ignore ce qui est rendu transparent chez le joueur,
  `CameraGuard` fait de même). Une boutique bâtie par `Scenes.shop` n'a qu'à donner sa boîte dans `Roofs.BOX`, jusqu'au haut de son enseigne.
- **La caméra est à 24,5 studs derrière le joueur et 16,5 au-dessus du sol** (zoom d'arrivée). Au bord d'une page, un décor plein reste donc sous 5 studs plus 0,46 par stud de
  distance ; ce qui pend (guirlande, toile) passe au-dessus de 20 studs. Même règle pour ce qui n'est pas solide (poteau, arbre mort, auvent) au sud d'une page ou d'un
  personnage : la caméra ne bondit pas, mais il cache le joueur. `Built.between` le vérifie dans l'allée des fantômes et devant Zaza. Le chapiteau est relevé au nord, car la caméra de qui monte vers la colline est encore dessous.
- **Un grand repère plat vu de profil n'est qu'un trait** : la grue et le volcan se tournent vers le joueur ; la roue, qui doit rester en place, est plus grande que son image conseillée
  (72 studs au lieu de 59) et sur une estrade, sinon le chapiteau la cache depuis les ateliers.
- **Un sol sous zéro** (The Deep End) : rien ne doit partir de y = 0. Murs invisibles à `Layout.WALL_LOW`, dalle de la ville percée (`Downtown`), `plain` et collines reculées. Le décor étant commun à tous,
  ce qu'un joueur ne doit pas encore voir est recouvert chez lui par une nappe (`SeaView`), et tient donc dessous.
- **Un stand est ouvert dans son dos** (image d'un seul côté, comptoir, auvent mince) : la caméra placée derrière lui voit encore le joueur.
- **`tests/specs/World.spec.luau` bâtit tout le décor** et vérifie que le sol solide est là où `Layout.groundAt` le dit, que rien ne flotte, et que rien de solide ne
  dépasse sur une page, un disque, une porte, une rampe ou la route d'un lance-pierres : `lune run tests/run.luau World` (6 s). Dans les zones hautes, il compte
  aussi les vues du joueur que le décor coupe (moins de 5 % par page).

### Ce que le premier regard doit montrer

Retour du pilote sur les premières captures, 23 décembre 2026.

- **La page est la chose la plus claire du cadre.** Autour, trois matières franches cernées d'un trait : dalles chaudes sur la place, trottoirs sombres,
  pelouse sur 15 studs au moins. Du beige sur du beige ne se lit pas.
- **Un seul regard à la fois** : beaucoup d'images ont des yeux. Les arches n'en ont pas, les balcons, garages et chats à yeux sont rares, une cuve
  n'apparaît que chez un atelier occupé.
- **Le nord-est reste bas** : de chaque atelier on voit Sket, les portes, la grande roue et le volcan (vérifié par `World.spec`, à la caméra de l'arrivée).
- **Aperçu sans Studio** : `tools/view.luau` puis `tools/view.py` (Blender) dessinent le décor bâti, 30 s par vue. Bon pour les masses et ce qui cache quoi ; la
  lumière et la fluidité se jugent dans Studio.

### Chargement par morceaux

Décidé le 23 décembre 2026, d'après la documentation de Roblox ; mémoire et délais **non mesurés**.

- Le monde fait 610 × 490 studs : il tient en entier dans le rayon de chargement par défaut (1 024). `StreamingEnabled` reste donc allumé avec ses réglages par défaut
  (64 / 1 024) : le plus proche arrive d'abord, et un téléphone à court de mémoire peut rendre le décor lointain.
- **Persistants**, jamais retirés : pages, sols, falaises, arches, grands repères, pont, murs invisibles, présentoirs. Le reste est atomique.
- **Le client n'attend que** `World.Stands` et `World.Walls`. Les cartes arrivent par leur étiquette (`CollectionService`), quand elles veulent. Tout ce que le client
  bâtit lui-même (dessins, vitres, lance-pierres, quai, décor à colorier) n'est pas concerné.
- Au lance-pierres, le serveur demande le lieu d'arrivée dès le départ (`RequestStreamAroundAsync`).
- **SLIM** (doublures lointaines de Roblox) : écarté, il ne traite que des modèles présents à l'édition, et tout le nôtre est bâti au lancement.

## Règles, et où elles sont

- `Zones` : le chiffre des portes et la boutique de chaque zone. `Sim` refuse page, peinture, décor, versement, achat et parole dans une zone fermée ; la vitre
  (`ZoneView`) n'est qu'un affichage. Une zone ouverte est notée dans la sauvegarde (`zones`) : baisser ou monter un chiffre ne met personne dehors.
- **Vitre d'une zone ouverte en cours de partie** : elle n'arrête plus, mais reste debout jusqu'à ce que son joueur la traverse ; elle se brise alors, une seule fois.
- **Lance-pierres** : `Sim:sling` accepte (sur le disque, zone d'arrivée ouverte), `shared/Sling` donne la courbe, `client/SlingView` fait voler. 2,7 s, élastique
  compris, quelle que soit la distance. Les pages survolées ne deviennent pas la sienne.
- `Workshops` : l'atelier est réservé dès la connexion, avant la sauvegarde, car on apparaît devant. Ceux du milieu partent les premiers.
- **Une page perchée ne se peint pas depuis son pied** (`Fields.isInReach`) : le serveur relève la hauteur des pieds du joueur.
- **Page sans grand dessin** : ses bombes ne lâchent que 40 % de leurs gouttes (`Balance.rain.bigless`). Les zones du grand dessin en boivent d'ordinaire la moitié ; sans
  elles, chaque bombe en finissait une autre, et le skatepark était vide 40 à 55 % du temps (9 à 18 % depuis, 1,8 s d'affilée au plus).
- Attributs publics de chaque joueur : `Workshop` (numéro), `Team` (son équipe), `Found`, `Zones`.
- Ajouter un genre de dessin à une page : son nom dans `kinds` (`Fields`), et le dessin dans `Drawings.KINDS`. Ceux du lieu dominent (50 à 64 %), deux ou trois de la ville
  apportent bombe, boombox et la couleur qui manque. Grands dessins : `bigs`, et `star` pour celui qui n'est qu'à elle.
- Une quête qui demande un genre (`needs`) doit pouvoir se faire dans la zone de celui qui la donne (test `Quests`). Mamie accepte tous les rouges : ancres et poulpes aux docks.
- **Boutiques** : chaque article porte la sienne (`shop`, dans `Balance`) ; `Upgrades.next` la donne, `Upgrades.shelf(boutique, …)` garnit une étagère avec l'état de chaque
  article, `Shelves` dit où il se pose et où va la caméra, `ShopCard` ce que disent sa ligne d'effet et son bouton. À l'écran : `ShelfView` (meubles et articles), `ShopCamera`, `ShopPanel`
  (fiche et boutons), `ShopView` (la visite). Le client envoie le palier qu'il montre : le serveur refuse (`order`) si ce n'est pas le suivant, un double appui n'achète donc rien de plus. Les cases 2 et 3 coûtent 320 et 440 pièces (400 et 620 avant) : avec la 4e, ce sont elles qui ouvrent les quais.
- **Chaussures** : 22,4, 25 et 28 studs/s au lieu de 20. Le serveur seul règle la marche ; la troupe presse le pas d'autant, et la tolérance des coups de pinceau suit.
- **Quêtes** : une suite par personnage, toutes de front. L'attribut `Quests` donne tout le carnet ; `QuestBook.accepted(QuestBook.read(…))` est ce que l'onglet doit lister,
  celles à rendre en haut. Zaza : 5 ballons clowns, 40 dessins sur l'allée des fantômes, 11 gribouillis. Rocky : 15 dessins dans le nid, 2 taille-crayosaures, le grand dessin de la prairie.

## Rythme

**Portes à 4, 8, 11 et 14** : 11, 38, 91 et 154 min au milieu pour le joueur moyen ([equilibrage.md](equilibrage.md), « Le rythme d'aujourd'hui »). Les mesures ci-dessous datent des portes à 3, 5 et 8.

`lune run tools/monde.luau 40 <graines>`, joueur moyen, 9 parties. Il passe par les vrais passages, prend les lance-pierres à l'aller une fois la zone visitée, et fait les quêtes de ceux qu'il croise.

| | Visé | Avant réglage | Après | Étendue |
|---|---:|---:|---:|---:|
| Porte « 3 » | 6 min | 8,6 | **4,7** | 3,9 à 5,0 |
| Porte « 5 » | 13 min | 13,2 | **13,2** | 9,7 à 14,4 |
| Porte « 8 » | 28 min | 22,7 | **24,1** | 17,8 à 27,5 |
| Part du temps à marcher, 30 premières min | un tiers au plus | 19 à 28 % | **25 à 27 %** | |

- **Avec les dessins de chaque zone** (9 parties de 32 min) : portes à 4,6, 13,5 et 28,0 min en médiane (étendue 4,2 à 4,9, 12,7 à 14,4, 21,6 à 29,1), marche 24 à 28 %.
- **Retour à pied et KO** (#103, 9 parties de 40 min, avant puis après) : marche 26,4 → 28,8 % de la première demi-heure, 28,9 → 36,6 % de la 30e à la 40e minute, quand on joue en haut ; portes à
  4,7, 13,6 et 27,8 min, puis 4,8, 13,1 et 26,6 en médiane : dans le bruit.
- Avant réglage, la porte « 8 » dépendait de la chance : 17 min, ou jamais en 45 min dans deux parties sur neuf. Les boulettes offertes par Sket, Mamie (2) et Zaza suffisent
  maintenant : huit gribouillis sans en acheter une seule.
- **Une seule boutique par retour** : jamais deux dans la même visite, sur 9 parties.
- **Monter paie toujours plus.** Encre par minute d'une même équipe forte (`lune run tools/fields.luau game`) : parc 4 470, skatepark 4 690, ruelle 2 940 ; quai 6 870, conteneurs
  8 440 ; chapiteau 9 950, fantômes 11 700 ; prairie 15 190, nid 16 780. Avant réglage, les petites pages d'une zone payaient 1,5 à 1,7 fois sa grande.
- La ville reste utile : 7 des 40 minutes s'y passent encore à peindre, pour les quêtes, les boutiques et sa ronde.
- Du milieu du parc, on est chez soi en 4,9 s (ateliers du centre) à 5,3 s (ateliers du bout), pieds nus.
