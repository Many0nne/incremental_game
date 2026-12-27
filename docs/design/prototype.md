# Prototype : comment il est fait, ce qu'il a appris

Prototype jouable (issue #3), version 2 : une page de dessins à farmer, un décor à colorier pour toujours. Le concept est
dans [monde.md](monde.md), les prix dans [equilibrage.md](equilibrage.md). Zone construite : **Le Terrain vague** (street
art, cahier d'ado). Le premier thème, un jardin avec pommes et papillons, a été rejeté par le bêta-testeur : trop enfantin.

## Où est quoi

- **Équilibrage** : `src/shared/Balance.luau`, et lui seul. `testCoinMultiplier` accélère le prototype sans toucher aux
  prix ; le vrai jeu vaut 1, sa valeur actuelle. Les travaux « en S » (récompense de page, goutte de pluie) se comptent
  en petits dessins de la page en cours.
- **Règles** : `src/server/Sim.luau` et ses modules (`Page`, `Doodles`, `Troop`, `Brush`, `Scenery`, `Wallet`), sans service Roblox.
  Le serveur y verse positions et coups de pinceau ; les tests y font jouer un joueur simulé.
- **Pages à farmer** (#74) : `shared/Fields`, une entrée par page (place, taille, hauteur, dessins, grand dessin facultatif, genres, travail,
  gain) ; en ajouter une ne touche à rien d'autre, ni au serveur ni à l'écran. Ce qui la porte en hauteur et ses accès reviennent au décor ; leur
  sol se déclare dans `Layout.TERRACES`, sans quoi troupe et ombres restent en bas.
  - `Sim:stepField` choisit la page courante : celle où l'on est, ou dont on est à portée de pinceau. `Page:pause` fige celle qu'on quitte avec ses
    coups et ses pluies, `Page:resume` la rend telle quelle ; entre les deux, `Page:drift` laisse le crayon et la feuille qui se tourne finir.
  - **Jamais vide de loin** : `Sim:stepOpening` ouvre toutes les pages d'avance, un peu à chaque pas. Le client reçoit ce qui change sur chacune
    et les connaît donc toutes : changer de page n'envoie qu'un événement, `field`.
  - À l'écran, `DrawingView` tient toutes les pages. De près, une feuille par dessin ; de loin, les mêmes images passent sur une toile unique : rien
    ne bouge à l'arrivée. Un événement désigne ses dessins par une clé (`DrawingView.key`), pas par leur numéro, qui ne vaut que sur leur page.
  - Une page se mesure avant d'entrer dans le jeu : `lune run tools/fields.luau blank`, `cost`, `send`, sur le monde d'essai de `tests/lib/TrialWorld`.
  - Limite : la simulation ignore la hauteur. Sous une page en surplomb, on serait dessus ; il lui faut donc un socle plein.
  - Mesuré dans Studio (PC), monde d'essai de quatre pages contre une : 82 % du monde vide contre 84, 51 appels de rendu et 600 triangles de plus.
    Arriver sur une page de 56 dessins : pas d'image plus longue que les autres.
- **Prouver qu'un remaniement ne change rien** : `lune run tools/trace.luau`, sur l'ancien code (`git archive`) puis sur le nouveau.
- **Collection** : `Characters` (les données : ajouter un gribouillis se fait là), `Collection` (possession, équipe, tirage), prix et
  étoiles dans `Upgrades`. Un gribouillis est désigné partout par son `id` ; sa case ne sert qu'à le placer autour du joueur.
  Tout ce qu'un client demande passe par `Sim:request`, qui répond toujours par un événement, même pour refuser (`far`, `fast`).
- **Collection à l'écran** : `Album` (lecture des attributs, effet d'un appui sur une case ou un autocollant : calculs purs, testés),
  `NotebookView` (le carnet : un album à regarder, mis en page par `AlbumLayout`), `CrewView` (l'équipe et ses cases, ouvert sur place), `OpeningView` et `OpeningTimes` (ouverture d'une boulette), `DispenserView` (distributeur), `WaitingView`
  (qui attend une case), `CollectionInput` (touches), `Keys` (la touche qui porte une lettre). Nom, couleur et chance écrite d'une rareté : `Rarity`. Sur la fiche,
  `MoveDemo` joue le coup en boucle, à plat, avec le geste du monde ; sa phrase est dans `Characters` (`move`, six mots au plus). Les tics sont dans `Tics`, joués dans le monde comme à l'écran.
- **Boutique en Robux** (#180) : [boutique.md](boutique.md). Réglages dans `shared/Premium`, et eux seuls. Toute pièce gagnée passe par `Wallet.earn`.
- **Coups** (#43) : `server/Moves`, une entrée par gribouillis, réglages dans `Balance.moves`. Le coup part dans `Sim:paint` quand un
  gribouillis finit un dessin que le joueur a touché ; il peint avec la source `move`, qui n'en lance jamais un autre. `Stride` : les gestes
  communs à `Troop` et aux coups. À l'écran, `MoveView` choisit qui se montre (un seul grand effet, le plus rare ; premier coup : il
  attend son tour) ; les effets sont dans `client/Moves/`, un fichier par famille (`Painters`, `Supporters`, `Fighters`, `Carriers`), les
  gestes dans `Gestures`, les objets lancés dans `MoveModels`, et de quoi les faire voler dans `MoveKit`. `MarkView` : ce qu'un coup laisse
  sur un dessin (hachures, morsure). Ajouter un effet : une entrée dans sa famille et une dans `Gestures` ; sans elles, une goutte.
- **Monstres** (#84) : `docs/design/monstres.md`. La Gomme est l'un d'eux ; `PigeonHead`, la tête qu'elle recrache pour la quête 5.
- **Encre de chaque gribouillis** (`Collection.earned`, attribut `Earned`) : ses propres couches, le double de ce qu'il finit, et ce que
  peint ou ajoute son coup. Zippy compte ce que la troupe peint de plus pendant son cri ; Tako, Boucan et Mine, le double des dessins qu'ils
  ont mouillés ; Buvard, seulement ce qu'il peint : ses feuilles gardent une encre déjà au nom de qui l'a peinte. L'encre perdue, pots
  pleins, ne compte pour personne.
- **Pinceau** (#68) : toujours en main, sans outil ni inventaire. `GearView` montre à tous celui de son palier. `PaintHold` (calcul pur) dit quand un
  coup part, `PaintInput` lui donne les commandes ; le serveur refuse seulement un joueur à terre (`PaintHold.isUp`).
- **Démarche de la troupe** (#69) : `Gait` (calcul pur, testé), que `TroopView` affiche. Le mesurer sans Studio : `lune run tools/troop.luau`, et
  `lune run tools/troop.luau avant` pour l'ancienne.
- **Étiquettes du monde** (#69) : toutes passent par `NearTag`, qui ne les montre que tout près, en fondu.
- **Sons** (#67) : fichiers, niveaux et densité dans `AudioMix` (calcul pur), joués par `Audio` ; tableau et mesures dans [sons.md](sons.md).
- **Textes flottants** (`Words`, calcul pur) : deux grands mots à la fois au plus, pas deux fois le même en 3 s, et les gains d'un même
  instant (0,4 s) en un seul chiffre. Le « x2 » reste en grand pour les 40 premiers doubles : le joueur moyen simulé en voit 25 à 36 en
  cinq minutes.
- **Récompense d'une quête** : pièces dans `Balance.quests.coins`, boulette offerte dans `Balance.quests.boulettes`.
- **Essayer un état précis dans Studio** (pièces, équipe, prochain tirage) : `tools/studio/bench.luau`, à copier le temps de l'essai.
- **Pièges d'un essai par le MCP Studio** (#76) :
  - `execute_luau` remet la caméra dans le mode qu'elle avait avant l'appel. Une mort ou une sortie de boutique jouée dans un seul appel côté client la laisse figée, sans
    que le jeu y soit pour rien : déclencher côté serveur, lire dans un appel suivant.
  - À l'apparition, la caméra vise 7 studs trop haut jusqu'à ce que le joueur marche au clavier (`frameCamera`) ; `MoveTo` ne suffit pas. Remettre `CameraOffset` à zéro
    avant de juger ce qu'on voit de la rue.
  - Téléphone simulé : un clic de l'outil tombe 58 px trop bas (le bandeau de Roblox). Viser d'autant plus haut.
  - **Un `KeyCode` est une place sur un clavier QWERTY, pas une lettre** (#112) : en AZERTY, `KeyCode.M` est la touche « , ». A, Q, W, Z et M passent par `Keys` ; `Keys.spec` refuse
    qu'on les nomme ailleurs. Pour essayer M sur ce poste, injecter `Semicolon`.
  - Les touches de manette injectées n'atteignent que les invites, pas les `InputAction` : il faut une vraie manette.
  - Deux joueurs : `StudioTestService:ExecuteMultiplayerTestAsync(2, args)` depuis Edit. Les fenêtres ouvertes ne répondent pas au MCP : le scénario va dans deux scripts
    temporaires, qui rendent leur verdict par `EndTest`.
- **Quêtes** : `QuestList` (les données et les répliques : ajouter une quête se fait là, et ses pièces dans `Balance`), `Quests` (le moteur, qui
  n'en connaît aucune : proposée, acceptée, remplie, rendue). La page reçoit de la quête en cours les dessins qu'elle doit toujours contenir (`Page:want`).
- **Quêtes** : une suite par personnage, menées de front, sans condition de pages (`opensAt` n'existe plus) : voir [carte.md](carte.md).
- **Personnages de quête** : `Cast` (les données : en ajouter un, c'est une entrée là, sa place dans `Layout.CHARACTERS`, ses quêtes et ses
  bavardages dans `Chatter`), `CharacterView` (allures, marche, saut de joie, pareils pour tous), `TalkView` (signe et invite « Talk » ; le signe ne se voit qu'à 48 studs du joueur, sauf pour la toute
  première rencontre, `Story.isFirstMeeting`, visible de toute la première page). Ce que Sket
  est seul à faire est dans `SketRide` et `SketCorner` ; le cordon et le tapis de Pigeon, dans `PigeonCorner`.
- **Dialogues** (#70) : `Dialogue` (ce qui se dit et comment ça s'enchaîne, calcul pur, testé), `DialogueView` (la boîte), `DialogueLayout` (sa
  taille et son côté). Le client ne décide de rien : `Remotes.Talk` porte « accept » ou « finish », `Sim:talk` vérifie la distance
  (`Story.canTalk`) et le moment, et la boîte attend les attributs avant d'enchaîner. Un merci rend la quête dès sa première réplique : partir
  au milieu ne perd rien. Pendant un dialogue, `canPaint` refuse et oublie l'appui en cours ; les touches du pinceau ne sont
  pas gardées par le dialogue, sinon leur relâchement se perdrait et l'appui suivant serait avalé. Toutes les invites s'éteignent (`CollectionInput.show`) : E ne passe pas à la suite et n'achète pas en même temps.
- **Dessins demandés** (#70) : `QuestMarks` entoure ceux dont le genre est dans `needs`, tels que `DrawingView` les affiche.
- **Quai** (#55) : `QuayView` (planches, bassin, barrage), `SluiceView` (la vanne), `SeaView` (la mer derrière elle) et leurs calculs dans `Sluice` ; plan dans `Layout`
  (`QUAY`, `JETTY`, `SLUICE`), murs invisibles dans `World`.
- **Élan** : `Boost`, mêmes calculs pour le client, qui fait sauter le personnage, et le serveur, qui vérifie la traversée. Un `leap` (Layout)
  franchit la rivière et vise toujours le même point de chute, d'où que l'on parte entre les tours ; depuis la page, il attend le pont colorié.
- **Silo et fresque** (#62) : `SiloModel` (volumes, taches et coulures créées d'avance), `SiloView` (le tracé, puis la peinture : huit jets, et la
  bombe que Mamie lance au milieu, où son visage apparaît). Pendant ce temps, aucun dessin fini ne se dresse devant (`SiloView.isWatched`). Mamie joue ses gestes par `Cast.act`.
- **Grands décors** (#46) : `Perks` (ce qu'ils rendent), `PerkView` (ce qu'on en voit), `PlaceModel` (leurs volumes, calés sur les pixels
  de leur dessin). `Layout.PROPS` et `PropView` : les petits décors ; en ajouter un, c'est ajouter une ligne à `Layout.PROPS`.
- **Rythme** : `lune run tools/pace.luau <scénario> [minutes]` ; `quests` compare les quêtes aux cibles de la première heure, `colors` les mêmes parties avec et sans la
  couleur des dessins, `collection` les cases et boulettes d'une heure de jeu, `seed <n>` une partie en une ligne (une
  par processus, pour comparer deux versions en parallèle), `decor` ce que change chaque grand décor. `tests/specs/Pace.spec.luau` échoue si le premier retour
  dépasse 1 min, le premier achat 2 min, ou si le joueur manque de dessins à peindre.
- **Le jeu avance-t-il tout seul ?** (#101) `lune run tools/seul.luau fete`, `suite`, `quete` ou `encre`. **Portes** : `lune run tools/portes.luau 18 90`, et ses réglages à l'essai.
- **Combinaisons** (#101) : `lune run tools/combos.luau`, obligatoire pour tout nouveau gribouillis, coup ou objet ([equilibrage.md](equilibrage.md), « Ce qu'un coup n'a pas le droit de faire »).
- **Force des coups** : `lune run tools/moves.luau force heure` (ou `3h`), `partie` (première heure sans puis avec), `immobile`. Un réglage
  s'essaie en ligne : `plume.count=1`. Les mesures lisent `src/` au fil de l'eau : ne pas le modifier pendant qu'elles tournent.
- **Client** : ne décide de rien. Un module par sujet affiché (`DrawingView`, `PuffView`, `PageView`, `PencilView`,
  `SceneryView`, `TroopView`…).
- **Ce qui se voit à l'écran** : `Coverage` (part d'un dessin en couleur selon son avancement) et `Framing` (dessins levés,
  crayon et étiquettes, placés selon la caméra du joueur), calculs purs. Après un changement d'image à peindre : `lune run
  tools/art/masks.luau`, puis `lune run tools/art/coverage.luau` pour relire le tableau de couverture.
- **Interface** : `HudLayout` range l'encre et les pièces dans la place libre du bandeau de Roblox (calcul pur, testé aux tailles relevées sur
  appareil), `InkGauge` dessine la jauge peinte ; l'onglet des quêtes est `QuestPanel`, ce qu'il écrit, l'image de ce que demande chaque quête (`icon`) et sa place sont dans `QuestLog` (purs, testés à 1, 3 et 8 quêtes) ; `Objective.pick` choisit la consigne, `Objective.settle` l'empêche de clignoter.
  Un essai se relit avec `tools/studio/journal.luau` : consignes et flèches affichées, leur durée, chaque signe vu dans le monde et de quelle distance, et part de l'écran couverte ; les sons, avec
  `tools/studio/audio.luau`.
- **Effets du joueur** (#102) : `Buffs` est une liste de données (icône, nom, phrase, attribut lu), `BuffView` les montre en petits carrés en haut à droite. En ajouter un : une entrée, et son
  attribut dans `server/init` (le test `Buffs` vérifie qu'il est publié). Seulement ce qui agit sur le joueur ou sa troupe ; aucun texte au milieu de l'écran ne le répète.
- **Un écran calme** (#102) : un petit dessin fini se lève à 60 % de sa taille au sol (`PuffView.SIZE`), un grand garde la sienne. `Framing.fit` plafonne la place à l'écran : réduire la taille
  sans réduire ce plafond (`MODEST`) ne change rien près de la caméra. Avec 11 gribouillis en plein travail, les dessins levés prenaient 18,4 % de l'écran, ils en prennent 4,0 %.
- **Un clic traverse un cadre, même `Active`** (#102) : `Active` et `InputSink` n'arrêtent pas l'appui destiné à un bouton placé dessous. Un panneau posé sur un voile qui le ferme a besoin
  d'un vrai bouton sous son contenu : `Ui.stopPresses`. Un test Lune ne le voit pas, seul un clic dans Studio le montre.
- **Images** : sources et rendus dans `assets/art/`. Pour en changer : `node tools/art/import.mjs serve`, puis `todo`,
  envoi des adresses listées par l'outil `upload_image` du MCP Studio, `record`, `build`. `Drawings.luau` relie chaque
  dessin à ses images. Le port de `serve` (34990) est le même pour tous les worktrees : s'il est déjà pris par un autre, `upload_image` répond
  « Unable to read file » pour chaque image nouvelle (#71). Servir alors `assets/art/png` sur un autre port, et remettre 34990 dans les adresses
  données à `record`.
- **Essais d'interface par le MCP** : sous le simulateur d'appareil, un clic donné par `instance_path` tombe à côté (une case trop à gauche,
  relevé sur Galaxy A06, #71). Viser par `x` et `y` : 47 px de plus à droite que `AbsolutePosition` sur cet appareil (#102, à relire par `UserInputService.InputBegan`), et `y` se compte sous
  le bandeau de Roblox, sur PC aussi. Une touche pressée fait aussi quitter le mode tactile (`PreferredInput`).
- **Grands dessins** : `Page.pickBig` choisit parmi ceux de la page (`bigs` de `Fields` : page 1 le dragon, puis un jamais fini, puis au hasard sans
  répéter). Une page qui a le sien (`star`) le remet trois fois sur quatre (`Balance.page.guestBig`). Leurs zones,
  images et couleurs viennent du manifeste par `ArtBigs`, généré. En ajouter un : dix zones en 2:1 dans le manifeste, puis
  `import.mjs build` et `masks.luau`. Obligatoire : son moment dans `BigMoves` (test `Bigs`) ; facultatif : son nom et son visage
  dans `Drawings`, et l'inscrire dans les `bigs` des pages où il vient ; le mur doit avoir un cadre pour lui (`Layout.WALL.slots` ; `late` s'il attend l'ouverture d'une zone). Un grand dessin
  dont la page n'existe pas encore attend dans `EN_ATTENTE` (`import.mjs`) : ses images et ses masques sont générés, le jeu ne le propose pas.
  Régler un moment sans Studio : ses poses sont un calcul pur, on peut les composer avec les images des zones dans une page web.
  Le comparer aux autres : `lune run tools/pace.luau bigs <nom> average` (écart visé : 5 % d'encre au plus).
- **Vérifier un envoi** : `ContentProvider:PreloadAsync` avec des adresses en texte répond `Failure` même pour les images en jeu ; lui donner des `ImageLabel`. La modération se lit par
  `open_cloud_invoke` (`GET /assets/v1/assets/<id>`, champ `moderationResult`).
- **Retouche d'une image déjà en jeu** : `import.mjs todo <nom>` ne liste que ce qui a changé, puis les mêmes étapes.

## Choix faits en route

- **Une page se règle à sa taille** (#74). Joueur simulé, 9 parties de 10 min par cas, temps sans rien à peindre à portée, page qui tourne exclue :
  - Petite page (40 x 30, 4 dessins) : 64 % avec les règles de la grande, 6 à 10 % après, jamais plus de 0,9 s d'affilée. Le crayon
    ne suivait pas, et une bombe versait à elle seule toute son averse sur quatre dessins. Il s'y presse donc (`tempo`), et n'y tombent que
    les gouttes qui tiennent sur la feuille (`rainShare`). Sans bombe (`kinds`) : 1,5 à 5 %.
  - Grande page (180 x 140) : 37 dessins, 5,7 % avec l'équipe de départ, qui marche entre deux dessins ; 56 dessins, 1,3 %, proche de la
    première (0,5 %). Compter un dessin pour 450 studs² pour qu'elle paraisse aussi pleine, moins pour une zone clairsemée.
  - Une petite page rapporte plus par minute que la première à travail égal (1 260 d'encre contre 920, équipe de départ) : on n'y marche pas.
    `gain` est là pour le corriger.

- **Autant de dessins à effet partout** (#73). Le tirage égalise les genres : avec trois dessins du lieu au lieu de quatre, bombes et boombox montaient à 33 à
  35 % d'une page, et tombaient à 10 à 20 % quand il en manquait une. Leur poids suit donc le nombre de genres sans effet (`effectWeightOf` dans
  `Page`) : 28 à 31 % partout, contre 25 à 29 % quand toutes les pages montraient les dix dessins de la ville. Encre par minute d'une équipe forte : de
  - 3 à + 5 % selon la page. `lune run tools/fields.luau game <page>` donne effets, dessins du lieu et couleurs.

- **Assez à peindre.** Mesuré : temps passé sur la page sans dessin à moins d'une demi-seconde de marche. Premier réglage :
  21 à 25 % avec le joueur simulé. Ce qui l'a fait tomber à 7 %, dont plus de la moitié est la page qui tourne : le crayon
  redessine d'abord **près du joueur** et accélère avec la troupe, chaque page demande plus de couches que la précédente
  (sinon un joueur bien équipé vide la page plus vite que le crayon ne la remplit), et le grand dessin reste modeste : une
  fois peint, son milieu serait une surface vide.
- **Griffonnages** (#16, `Doodles`). Sur les zones déjà peintes du grand dessin, le crayon colle des autocollants blancs avec un
  petit dessin à peindre : un pour deux zones finies, cinq au plus, et un de plus si le joueur n'a rien à portée. Jamais sur une
  zone à peindre ; sur le visage du grand dessin (`BIG_FACES`) seulement si le joueur n'a rien d'autre à portée. Ni dessin à
  effet, ni dessin demandé par la quête. Ils retiennent un peu le joueur : une zone passe de 42 à 40 couches pour qu'une page
  dure autant.
  - Joueur moyen simulé (48 parties), hors page qui tourne : vide sur le grand dessin de 0,95 à 0,19 % du temps, passages de
    plus de 3 s de 58 à 1, encre par minute - 1,4 %, temps par page + 2,0 %. Il reste de rares attentes entre deux zones trop
    serrées pour un autocollant (8,3 s au pire, pour un joueur qui ne bouge plus).
  - Vraie partie Studio, page qui tourne comprise : pilote en `play` 4 min, 3,4 et 6,5 % avant, 4,4 % après, soit la variation
    d'une partie à l'autre ; en `wander` 2 min 30, 9,7 et 4,7 % avant, 4,7 % après, et 2,8 et 2,5 s d'affilée au pire avant, 1,1 s
    après. Le gain est là où était le défaut : au milieu d'un grand dessin presque fini.
  - Les 16,7 % relevés avant ce lot venaient d'un robot qui errait sur le grand dessin, pas d'une partie normale. Pour
    chercher une cause : `lune run tools/blank.luau` en simulation, `tools/studio/blank.luau` en jeu.
  - Rejeté : le papier crème carré (on croit voir un trou dans la page, et ses coins cachent la tête du dragon) ; le visage
    toujours interdit (attentes jusqu'à 12 s à côté de la tête du dragon) ; une troupe qui laisse les griffonnages au joueur
    (aucun effet mesurable).
- **Quête 5** : la tête de Pigeon revient dès que la gomme éclate (`early` dans `QuestList`), pas en rendant la quête : elle arrive en volant, on
  n'attend pas pour la voir.
- **La couleur appelle** (`Troop.callColors`). Un petit dessin frais prend d'abord un gribouillis libre de sa couleur, à 20 studs de
  détour au plus ; ceux d'une autre couleur le lui laissent et restent libres pour le suivant. Personne de sa couleur : un autre
  vient. Une zone du grand dessin, trop longue pour un seul, appelle toute la troupe.
  - Joueur moyen simulé, 4 gribouillis (100 parties) : 50 % des petits dessins et zones finis par leur couleur, contre 33 % sans
    la règle ; encre par minute - 2,6 %, temps par page - 0,4 %.
  - Rejeté : le détour seul, comme dans `tools/balance/` (36 % : toute la troupe libre court au même dessin, la règle ne se
    voit pas) ; la même exclusivité sur les zones (56 %, mais - 4,3 % d'encre et + 2,9 % de temps par page).
- **Un coup touche ses dessins 0,4 s après être parti** (`Balance.moves.lands`), sur le serveur aussi : la goutte qui vole et la peinture qui
  s'étale arrivent ensemble. Le gribouillis reste sur place 0,6 s, le temps de son geste.
- **« Touché » veut dire touché**, même séché depuis : la règle se dit en une phrase. Immobile, la troupe n'a plus de dessin touché à finir.
- **Accueil.** Tant qu'un nouveau joueur n'a rien touché, Blot ne peint pas : il finirait le crâne à sa place. Aucun dessin n'est posé à
  portée du point d'apparition : le premier se gagne en marchant jusqu'à lui.
- **On peint bouton maintenu, pinceau toujours en main** (#68). Allumé d'office, puis basculé par un clic, il peignait sans fin : rejeté par le
  bêta-testeur. En objet d'inventaire, à sortir et à ranger : essayé, puis rejeté par lui aussi. Un appui coupé (menu, fenêtre quittée, mort) ne
  reprend jamais seul : il faut rappuyer. Un clic donné
  pendant que le pinceau revient compte encore 0,15 s, sinon un enfant qui clique vite perdrait des coups.
- **Élan : le serveur accepte les coups de pinceau de plus loin** pendant un saut. À 54 studs/s et 0,5 s de retard, il voit le
  joueur jusqu'à 27 studs derrière sa vraie place, pour 16 tolérés d'ordinaire. Vers la rivière, le saut garde sa hauteur mais
  se raccourcit : 11 studs pour la rampe de Sket, contre 44 vers la page.
- **Une zone se touche là où on la voit.** Un disque au milieu de sa boîte suffisait au dragon. Le trône du Roi Rat ou le casque
  du Gorille entourent une autre zone : viser leur milieu peignait la voisine, et le Gorille payait 10 % de moins au joueur
  moyen. La zone dessinée sous la pointe passe donc devant (`Drawings.zoneAt`), et une zone étalée a plusieurs disques.
- **Le moment d'un grand dessin se joue à côté du joueur**, pas à sa place : au loin ou au milieu de l'écran, les jauges du haut
  le cachaient.
- **Page tournée.** Le travail commencé sur les autres dessins est rendu en encre : finir le grand dessin ne punit jamais.
- **Effets.** La boombox accélère la troupe, la bombe de peinture arrose les dessins autour d'elle, si le joueur a touché le dessin. Une page contient
  presque toujours une de chaque ; aucune boombox pendant le calme qui suit une fête (`Sim:addBeat`, `Page:hush`, #101).
- **Pluie de peinture** : compte comme un travail de la troupe, donc paie double sur la peinture fraîche.
- Aucun pinceau ne finit un dessin neuf d'un seul coup, sinon la troupe n'a rien
  à finir et le double disparaît.
- **Décor** : le même geste que le farm (on peint la silhouette), sans menu. L'encre versée reste acquise même si les pots se
  vident avant la fin. Le mur invisible du pont est ouvert par le client de chaque joueur : la colorisation est personnelle,
  et rien d'autre que du décor ne se trouve derrière.
- **Crans** : quatre accélérations entre deux pinceaux ; un chronomètre par boutique, pour le pinceau qu'elle accélère.
- **Ouverture d'une boulette à l'écran, pas dans le monde** : le joueur en ouvre une n'importe où, la caméra ne se tourne pas à sa
  place, et l'écran survit à la mort du personnage. Le résultat est enregistré avant l'animation : l'accélérer ou partir ne perd rien.
  Le joueur frappe lui-même : un appui avance le temps jusqu'au coup suivant (`OpeningTimes.press`), donc l'effet est immédiat et
  l'ouverture finit même si personne n'appuie. Le résultat se voit au moins 0,45 s, pour qui appuie sans s'arrêter.
  Rien ne trahit la surprise pendant ce temps : troupe, carnet et compteur restent figés jusqu'à ce que le gribouillis saute dehors.
- **Regarder n'échange pas** : dans l'écran de l'équipe, seule une case touchée attend un autocollant. Toucher deux autocollants de suite, comme
  un enfant qui feuillette, ne fait que montrer leur fiche.
- **Quête 3** : une boulette au lieu de 400 pièces. Joueur moyen simulé, 12 parties de 60 min : quêtes aux mêmes instants (4,7, 6,2 et
  8,7 min), encre par minute - 2,2 %, achat suivant 4 s plus tard. S'il colorie aussi tous les grands décors : encre - 4,1 % (1 152 à
  1 105), pinceau large à 17,9 min au lieu de 16,8.
- **Le kiosque, quatrième consigne** (#139) : après le premier achat, dès qu'il a de quoi y acheter, chemin jusqu'à lui ; finie à son ouverture, achat
  ou non, et il s'ouvre alors sur la case payable. Jamais pour qui a déjà une case ou une boulette.
- **Les objets dans une barre en bas** (#140, `client/PocketView`) : case, image, touche, compte. Un bouton à gauche qui ouvrait une liste a été rejeté
  (« je ne sais même pas quelle touche c'est ») ; le `Backpack` de Roblox reste coupé (#68). La bulle d'un objet prend la place de la consigne : empilée
  sur elle, elle couvrait le joueur.
- **Quatre consignes dans la vie du joueur, puis plus rien** (#52, #69) : peindre, verser, acheter, voir le kiosque. Elles se taisent quand autre chose le dit déjà : un
  dialogue, la page qui tourne, l'encre qui coule. Rejeté par le bêta-testeur : rappeler le quotidien (pots pleins, quête à rendre), « trop
  assisté » ; donner un but ou un conseil (« Finish the big dragon », « Keep moving », « Paint the eraser », « The bridge is ready ») : « si ce n'est pas
  une quête, ça ne sert à rien, et même si c'était une quête, elle ne devrait pas s'afficher là ». Une quête s'explique dans son dialogue, et se relit dans
  l'onglet des quêtes. L'interface ne réclame plus de case pour un gribouillis qui attend.
- **Une boîte de dialogue, plus de bulle** (#70). Rejetée par le bêta-testeur : la bulle collée au personnage revenait au bord de l'écran quand on se
  tournait, et on croyait devoir y retourner ; il ne comprenait ni que c'était un dialogue, ni où trouver les skates. La boîte passe en haut
  de l'écran si celui qui parle est derrière elle ; elle laisse les pouces libres, on marche en lisant.
- **Signe et invite dessinés à l'écran**, pas dans le monde : sous les jauges ou derrière un décor, un « ! » de quelques pixels ne se voyait pas. Sans
  place au-dessus de la tête, le signe se met à côté.
- **Le monde n'appelle pas** (#69). « Le jeu cherche trop à prendre l'attention du joueur » : il doit pouvoir jouer sans jamais faire une quête. Rien
  ne bat, ne clignote, ne sautille ni ne s'étiquette de loin pour l'attirer ; un signe (« ! ») se pose et ne bouge pas. Retirés : silhouette du pont qui
  sautille, prix du décor vus de la page, anneaux dorés du premier dessin, de la gomme et du camion, balancement du distributeur, bonds du
  personnage dont la quête s'ouvre ou est à rendre, confettis du tapis. Restent les réponses à ce qu'il vient de faire (peinture fraîche, encre, achat)
  et ce qui vit sans rien demander (tics, ondes des enceintes).
- **Le pont mérité** (#55) : le tapis rouge se déroule en silence jusqu'à la page ; « PAINT! » se lit devant le pont.
- **La vanne change de taille selon le joueur** (#55) : 50 studs de large vue de la page, 27,5 du quai. La borne du haut est le bas des jauges
  vu du quai (19 studs de haut sur Galaxy A06), celle du bas le mur des affiches vu de l'arrivée (9 studs). Une taille fixe tiendrait dans ces
  dix studs, à 20 de large : ses cases feraient 3 pixels.
- **Un personnage se tient à la hauteur de ce qui l'entoure, jamais derrière** (#55) : posé au pied du pont, Pigeon était mangé par le mur des
  affiches, qui a aussi reculé de 7 studs vers l'ouest.
- **Plus de carte de quête : un onglet** (#71). Rejetée par le bêta-testeur, comme la promesse de la quête suivante et le bouton qui battait une fois la quête
  finie : « ça prend trop d'aggro sur la vue du joueur, il pourrait avoir envie de jouer sans faire les quêtes ». Un bouton à côté du carnet ouvre un panneau à gauche :
  une ligne par quête acceptée (qui, la phrase d'action et l'avancée écrites dans une barre, la récompense), celles à rendre en haut. Fermé, il ne reste qu'une
  pastille fixe quand une quête est à rendre ; une avancée s'écrit une seconde sous le bouton. Le moteur ne donne qu'une quête à la fois : la liste s'essaie
  dans Studio avec l'attribut `QuestPreview` de workspace (nombre de quêtes).
- **En haut, l'encre et les pièces, peintes** (#71). Retirés : le numéro de page et ses dix cases (le monde a plusieurs pages), le prochain achat (« ils vont
  juste dans le shop et ils voient »). La jauge est un décor à colorier : une traînée de pinceau en papier hachuré au crayon de la couleur de l'encre, que la
  peinture recouvre ; pleine, elle coule et un éclat s'y colle, une fois. Pistes jetées : une bande de cahier coloriée au feutre (une barre beige de plus), une
  tache qui grossit (illisible), dix gouttes à cocher, un pot vivant dans le coin. Le compte s'écrit aussi au dos des bocaux (`GearView`), coupé à 34 studs pour
  les autres joueurs.
- **Rien ne bat** (#71) : ni bouton, ni case, ni autocollant qui sautille pour réclamer. « Le jeu cherche trop à prendre l'attention du joueur. » Ce qui arrive
  se montre une fois (l'éclat « FULL! », l'encre qui entre dans la jauge), puis ne bouge plus.
- **Le carnet ne vend ni n'échange rien** (#72). Un prix affiché là où l'on ne peut pas payer « fait bizarre » : N n'est qu'un bestiaire. L'équipe et les cases
  sont dans un écran à part, ouvert seulement à son atelier (touche C) ; il ne vend rien, les cases s'achètent au kiosque. Le serveur refuse de loin (`far`).
- **La méga rampe est à côté de celle de Sket** (#62), et non plus à l'ouest de la carte : de là-bas, le quai était à 130 studs, et on ne la voyait pas se
  colorier de chez lui. La rampe du quai a glissé de 22 studs vers l'ouest : le saut retombe à côté d'elle, et elle ramène à deux pas de la méga.
- La caméra n'est jamais tournée à la place du joueur : refusé à la relecture. **Seule exception, les boutiques** (#76), parce qu'il l'a demandé en pressant « E » : `ShopCamera`
  la rend dans l'instant s'il meurt ou disparaît (`tests/specs/ShopVisit.spec.luau`). Pendant ce temps, les joueurs et leurs troupes devant l'étagère s'effacent de son écran.

## Pièges de rendu

- **`Attachment` : attacher d'abord, placer ensuite.** Sans parent, `WorldPosition` est gardée comme place relative : une fois sous une
  pièce tournée ou éloignée de l'origine, le point part ailleurs (le faisceau du lampadaire de Sket montait au ciel, #149). Sous
  `workspace.Terrain`, à l'origine, l'ordre ne change rien.
- **Une image posée à plat sur une autre** se met sur la même toile, avec un `ZIndex` plus haut (les griffonnages sur celle du
  grand dessin) : deux pièces transparentes superposées se trient selon leur distance à la caméra.
- **Caméra qui bondit** : celle de Roblox se rapproche d'un coup quand une pièce visible, solide (`CanCollide`) passe entre elle et
  le joueur. Ce qu'on traverse ou contourne souvent (les rampes) sépare donc ses volumes visibles de ses collisions
  invisibles (`SceneryView`, `splitColliders`).
- **Horizon caché par l'interface** : avec la caméra d'arrivée, Sket et le mur sont juste sous le bandeau de Roblox. Rien ne s'affiche
  donc en haut de l'écran sous ce bandeau : jauges dedans, consignes en bas. Un lieu à voir de loin est large et contrasté plutôt que haut.
- **Bandeau de Roblox** : `ScreenInsets.TopbarSafeInsets` et `GuiService.TopbarInset` donnent la place libre. Les boutons de Roblox y
  prennent 208 px à gauche, sur tous les appareils : il reste 497 px sur un Galaxy A06, 458 sur un iPhone 7. Ils n'apparaissent pas dans
  les captures du MCP Studio.
- **Un modèle à plusieurs pièces ne pâlit pas** : à moitié transparent, il montre ses anneaux et ses contours intérieurs. Le grand
  crayon rapetisse donc quand il gêne (`Framing.shrink`), et c'est aussi en rapetissant qu'il arrive et repart.
- **Peinture dévoilée** : un `UIGradient` radial par tache, dont on n'anime que `Scale` et `Offset`. Changer `Transparency` à
  chaque image reconstruit la séquence, c'est cher. `Scale = 1` donne un cercle qui touche les bords du cadre ; il faut
  environ 1,7 pour couvrir les coins depuis une tache décentrée.
- **Un dessin ne remplit pas son carré** : trois taches qui laissaient à nu les coins du carré couvraient 100 % du dessin dès
  75 % d'avancement. Leur taille se déduit donc de l'image (`ArtMasks`), et 14 % restent au crayon avant le dernier coup.
- **Volume en découpes** : il doit faire face à la caméra depuis sa place réelle. De biais, sa tranche sombre le fait paraître
  plus gros ; près du bord de l'écran, la perspective l'étire encore. Mesurer toute la silhouette, pas la face avant.
- **Tranches empilées, toujours de face.** Roblox trie deux toiles transparentes par la profondeur du centre de leur pièce, le long du
  regard. Une pile de découpes vue de biais, ou au bord d'un écran large, passe ses tranches sombres devant la couleur : elle
  devient noire. Et la face qu'on voit, elle, dépend de la place de la caméra : les deux se contredisent au bord d'un écran large, ou
  quand la découpe est en retard sur un demi-tour. Les petits décors visent donc le milieu des deux directions, à 35° de
  retard au plus (`Framing.swivel`) ; les
  grands, fixes, ont une façade en image sur de vrais volumes, sans tranches (`PlaceModel`).
- **Une grande toile au sol passe devant ce qui est posé dessus** : le plancher du quai, peint sur une `SurfaceGui`, cachait le canapé et les
  gribouillis (tri par le centre de la pièce). Un sol sur lequel se posent des découpes se fait en vraies pièces.
- **`UIGradient.Offset` ne tourne pas avec `Rotation`** : un dégradé vertical se décale sur Y. Décalés sur X, tous les décors sautaient à
  moitié coloriés au premier coup de pinceau et y restaient jusqu'au dernier (corrigé dans `Paper.wipe`, #55).
- **Accrocher une bulle ou une étiquette devant ce qui est plus près de la caméra que son sujet**, pas seulement devant lui : le mur des
  affiches cachait la bulle de Pigeon (`front` dans `Cast` et `SceneryView`).
- **Un cylindre ne s'aplatit pas** : `Part` de forme Cylinder reste rond. Pour une cuve ovale, la forme `drum` de `ModelKit`.
- **`CFrame.lookAt(a, b, nil)` lève une erreur** en jeu, alors que Lune l'accepte : toujours donner un axe. Une erreur dans
  `SceneryView.step` revient à chaque image et fige tout l'affichage : ouvrir la console après avoir colorié chaque décor.
- **Petits détails détachés** (notes de musique, vapeur) : empilés sur toute l'épaisseur d'un grand volume, ils deviennent des
  blocs noirs. Les grands dessins sont donc plus minces. Une toile coupe aussi ce qui en sort : prévoir une marge pour un bras levé.
- **Image couchée au sol** : la toile de la face `Top` a sa droite sur l'axe Z de la pièce, pas sur X. D'où le quart de tour
  de `Paper.flat`, et une taille de pièce écrite (hauteur, épaisseur, largeur).
- **`EditableMesh`** (gonfler un dessin en vrai volume rond) marche en mode Edit mais est refusé en jeu tant que « Allow Mesh
  / Image APIs » n'est pas activé dans la sécurité de l'expérience. Le volume est donc une pile de découpes de l'image.
- **Image fraîchement envoyée** : elle s'affiche tout de suite dans une `ImageLabel`, mais un `Decal` ou une `Texture` peut la
  refuser un moment (« No asset content representation found »). D'où des volumes en `SurfaceGui`, et un préchargement qui
  passe par des `ImageLabel`.
- **`SurfaceAppearance`** ne se modifie pas en jeu : ses textures sont réservées aux plugins.
- **Contour au feutre** (`ModelKit`) : une copie agrandie et retournée. Roblox **ignore une échelle négative sur ses formes
  de base** (Sphere, Brick, Cylinder) : la copie devient une peau opaque. Elle ne marche que sur un `FileMesh`. On emploie
  des têtes classiques livrées avec le moteur : `headL` est une sphère exacte, `headB` une boîte, `headF` un cylindre.
- Un contour ne se voit pas à travers du verre comme on l'attend : on verrait l'intérieur sombre de la copie. Les bocaux
  n'ont donc de trait que sur le couvercle et le pied.
- **`Highlight`** : plus lent d'environ 5 ms par image lors d'une première mesure, peu fiable, pour un trait fin. Écarté.
- **`BillboardGui`** : `AlwaysOnTop` le rend invisible dans les captures du MCP Studio (jamais vérifié à l'œil) ; on s'en
  passe. Ne pas changer sa taille à chaque image, et le dimensionner en pixels pour un effet bref, sinon il devient géant
  près de la caméra.
- **Essai à deux joueurs** : `StudioTestService:ExecuteMultiplayerTestAsync(2, "nom")`, lancé par le MCP en mode Edit dans un `task.spawn`, ouvre un serveur et deux
  clients, que le MCP ne voit pas. Un script serveur temporaire joue donc le scénario (`GetTestArgs`), interroge chaque client par une `RemoteFunction`, et rend
  son constat par `EndTest`. Côté client, ne charger les vues qu'une fois le dossier `Castle` là : avant `Sky.install`, les pages du ciel manquent.
- **Étiquette du monde** : `StudsOffsetWorldSpace` suit l'orientation de la pièce, malgré son nom. Le sol la coupe si elle
  descend, et une `SurfaceGui` la couvre dès que son centre est moins profond (déduit des captures).
- **Papier blanc** : avec une ambiance bleutée, il vire au gris. L'ambiance est donc chaude (`World`, `setLight`).
- La caméra reste souvent tournée vers la page quand le joueur rentre à l'atelier : rien de haut entre la zone de
  versement et 25 studs au sud. Le distributeur s'y trouve : il s'efface dès que la caméra est derrière lui, à moins de
  24 studs, et l'auvent quand elle y entre (`DispenserView`). Sans cela, verser son encre se faisait avec un quart de l'écran bouché.
- **Image demandée au moment de la montrer** : elle arrive une fraction de seconde trop tard, même préchargée ailleurs. Pour une
  animation courte, créer toutes les images d'avance et ne changer que `Visible` (`OpeningView`).
- **Ombre d'un autocollant** : `ImageColor3` multiplie. Seul le noir pur donne une silhouette ; avec l'encre du jeu, on reconnaît tout.
- **Élément d'interface rendu visible** : la première image le montre avec sa place et sa taille d'avant (`Visible`). Pour des pièces
  reprises à chaque image, les ranger loin de l'écran (`MoveDemo`, `AWAY`).
- **Près de la caméra**, ce qui vole barre l'écran d'un téléphone : objets, traits et gribouillis grossis n'y paraissent jamais plus gros
  qu'à 42 studs (`MoveKit.slim`).
- **Un personnage au trait est pâle** : la gomme maigre, rose clair au crayon, se perdait au milieu de dessins cernés de noir. Elle est donc à
  l'encre et rose franc dès sa chute, et c'est sa peinture qui change de couleur (bleu, jaune, rouge, des pieds à la tête). Elle tombe en
  grand, précédée de son ombre, et rapetisse moins que le reste au loin.
- **Voiler ce qui cache le joueur, pas ce qui le touche** : `Framing.aside` écarte aussi ce qui est jusqu'à 6 studs derrière lui, ce qui convient à
  un dessin levé. La gomme se peint à 4,5 studs : elle était translucide pendant tout le combat. `Framing.hides` ne retient que ce qui est
  vraiment entre la caméra et lui.
- **Un moment à suivre des yeux reste bas** : à plus de dix studs du sol, il passe derrière les jauges, surtout sur téléphone. La tête de
  Pigeon volait trop haut et trop petite (7 studs) : personne ne la voyait. Les grands mots aussi se posent à côté de la gomme, pas au-dessus.
- **La bulle d'un personnage couvre ce qui passe devant lui** : lui donner la place de ce qu'elle doit éviter.
- **Tache au sol** : entre le dessus du papier et la feuille du grand dessin, 0,03 stud à peine. Sa face du haut tient à 0,045.
- **Clic sur un bouton** : le contexte de l'écran ouvert doit garder le clic (`Sink`), sinon il peint aussi.
- **Suivre un joueur sans trembler** (#69) : courir un peu plus vite que lui, s'arrêter à sa place, puis repartir quand il s'éloigne donnait 4 à 6 arrêts
  par seconde et par gribouillis dès que les images étaient irrégulières, plus rapides que 80 par seconde, ou que le joueur marchait lentement. À 60 images/s
  parfaites, on ne voyait rien : mesurer à plusieurs cadences. La vitesse suit donc le retard (`Gait.walk`), et un bond commencé se finit.
- **`x += (but - x) * 0.3` à chaque image** va deux fois plus vite à 120 images/s qu'à 60 : écrire `1 - math.exp(-dt * vitesse)`.
- **`sed -i` ou un outil à fichier temporaire dans `src/` fait planter `rojo serve`** (7.7.1, « NotFound » dans `change_processor`) : le fichier créé
  puis supprimé n'existe déjà plus quand Rojo le lit. Écrire sur place, et relancer `game-worktree.ps1 <branche>` si le serveur ne répond plus.
- **Une image ne se charge que visible**, même préchargée au départ (7 images d'attente mesurées pour la bouche de Rocky) : en changer d'un coup fait disparaître le
  personnage. Garder l'ancienne dessous jusqu'à `IsLoaded` (`CharacterView:show`) ; de même, n'effacer le grand dessin du sol qu'une fois celui qui se lève affiché.

## Fluidité : ce qui a été mesuré

Sonde : `tools/studio/perf.luau`. Portable à puce Intel, sur batterie, Studio en qualité 21. « Vide » : caméra vers le ciel.

- **Version 1** (champ de 324 fleurs) : limité par la **puce graphique**, scripts sous 3 ms par image. Le poste alterne entre
  un régime plein (97 à 100 % du vide, 60 images/s, plafond) et un régime bridé (environ 65 %, 20 à 25 images/s), avec le
  même code. En régime bridé, ajouter ou retirer des pièces ne changeait rien de mesurable : le coût vient de l'image
  éclairée elle-même.
- **Version 2** (page de dessins, troupe de 4, décor colorié) : 59 à 66 % du vide en régime bridé, 118 000 triangles, 1 889
  pièces. Retirer les dessins, la troupe ou le décor ne change rien de mesurable.
- **Quatre grands décors et dix-sept petits** (#46), tout colorié : 1 854 pièces, 131 900 triangles au plus (vue de l'atelier vers le nord),
  100 % du vide, 60 images/s aux trois vues mesurées, en régime plein. Avant, rien de colorié : 1 395 pièces, 93 100 triangles, 60
  images/s à deux vues et 32 (83 % du vide) à la troisième, prise en régime bridé. Les fenêtres des immeubles, plus de deux cents pièces, sont
  maintenant peintes sur leurs façades.
- **Collection** (#42), mesures alternées toutes les 0,4 s : trois gribouillis de plus et le distributeur coûtent 5,6 % de temps par
  image. Avec les grands décors, tout colorié, sept gribouillis, de l'atelier vers le nord : 1 873 pièces, 143 000 triangles, 60 images/s,
  carnet ouvert compris (régime plein).
- **Pigeon, le quai et la vanne** (#55), tout colorié, sept gribouillis : 236 pièces de plus (2 162 au total), 129 000 triangles vus de la page
  (119 000 sans eux), 158 000 de l'atelier vers le nord (146 000), 60 images/s et 100 % du vide aux quatre vues, quai compris.
- **Coups** (#43) : pilote en `farm`, sept gribouillis dont Volt, Tako et Buvard, coups coupés puis remis toutes les 5 s dans la même
  partie, 70 s : médiane 60 images/s sans et 50 avec, moyenne 51 et 46. Dans les deux cas, le poste alterne entre 60 et 30 : l'écart
  est du même ordre que ce bruit. Non mesuré sur un vrai téléphone (le simulateur n'imite que l'écran).
- **Mamie, le silo peint et la méga rampe** (#62), vus de la page, poste en régime bridé : 61 % du vide, 65 % sans Mamie, son silo ni la cuve du
  bus ; 2 189 pièces. Avant la fresque, en régime plein : 60 images/s avec et sans.
- 2 200 pièces et 160 000 triangles affichés passent sur ce poste. Non mesuré sur téléphone.
- **Mesurer** : retirer puis remettre des milliers de pièces ralentit les images suivantes. Comparer en tournant la caméra.
