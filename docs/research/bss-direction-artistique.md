# Direction artistique de Bee Swarm Simulator (Onett)

Relevé du 22 décembre 2026, à destination d'un jeu **original** dans le même genre. Les éléments de BSS (abeilles-cubes à visages, ours, noms, logo, pictogrammes) sont la propriété d'Onett : on étudie les principes, on ne recopie pas les formes.

Marquage : **[V]** observé sur une image téléchargée ou lu dans une source ; **[S]** supposé, estimé ou issu de connaissances générales non revérifiées.

## Corpus et limites

- 49 images dans `references/bss/` (liste et URL dans `references/bss/sources.tsv`) : icône et 3 miniatures officielles Roblox, et des captures extraites de vidéos YouTube (images `maxres1-3`, prises dans le flux de la vidéo).
- **Le wiki Fandom n'a pas pu être utilisé pour les images** : l'API répond, mais le CDN `static.wikia.nocookie.net` renvoie un défi Cloudflare (403). Il n'a pas été contourné.
- Manques : pas de vraie vue d'ensemble de la carte, pas de gros plan propre par espèce d'abeille ni des boss Coconut Crab / Stump Snail. À compléter par des captures faites en jeu.
- Les captures YouTube sont compressées, parfois recadrées ou couvertes d'une webcam : les couleurs sont approximatives.

## Construction des personnages

### Abeilles [V]
- Un **cube** (ou pavé très légèrement allongé), sans cou, pattes ni rayures modelées.
- Visage **2D plat** collé sur une face : deux yeux en capsules verticales et une bouche en V épais. Variantes d'expression (colère, lunettes, clin d'oeil, endormi) et de couleur.
- L'identité d'une espèce tient à trois choses : couleur du cube, visage, un accessoire simple (étoile, cornes, chapeau pointu, note de musique, cylindre).
- Deux ailes en plaques fines, pâles et semi-transparentes.
- Niveau affiché sur une plaquette plate sous ou à côté de l'abeille (« 15 », « 21 »).
- Très petites : environ un quart à un tiers de la hauteur de l'avatar **[S]**.
- Elles parlent par de grandes **bulles blanches** portant leur visage (joues roses), bien plus grosses qu'elles.

### Ours PNJ [V] (miniature 3, capture Science Bear)
- Tête = gros pavé ; oreilles rondes épaisses ; museau saillant plus clair avec truffe noire ; yeux ovales verticaux noirs.
- Corps et bras en blocs, tête surdimensionnée (environ 45 à 50 % de la hauteur visible) **[S]** pour le ratio.
- Une couleur dominante par ours (brun, noir, panda, doré) et **un seul attribut de métier** (lunettes et ordinateur pour Science Bear).
- Immobiles, posés sur un socle rond ; invite « E · Talk to Science Bear ».

### Monstres et boss [V partiel]
- Même vocabulaire : primitives (poussin vert et jaune en blocs, yeux rouges ; vers et scarabées en segments). Barre de vie flottante avec nom et niveau (« King Beetle (Lvl …) HP: 2,500 »).
- La miniature 1 les représente en dessin au crayon gras.

### Équipement [V]
- Sacs et masques **démesurés** (noix de coco dorsale plus grosse que le torse, casques à visage, outils géants). La progression se lit à la silhouette du joueur, visible par les autres.

## Palette

Médianes relevées sur les images (pixels mesurés, rendu éclairé en jeu, donc pas les couleurs d'origine des pièces) :

| Rôle | Hex | Statut |
|---|---|---|
| Ciel | `#6DB6E6` à `#8DCFE4` | [V] mesuré |
| Herbe éclairée | `#418315` | [V] mesuré |
| Herbe de champ, ombrée | `#2F6937` | [V] mesuré |
| Cloison verte de boutique | `#68D963` | [V] mesuré |
| Mur miel | `#F5B707` | [V] mesuré |
| Jaune vif (masque) | `#F8ED45` | [V] mesuré |
| Rouge boutique | `#BE150E` | [V] mesuré |
| Pierre, métal sombre | `#565658` | [V] mesuré |
| Blanc ombré (barrières) | `#B6B6B6` | [V] mesuré |
| Abeille noire (icône) | `#2B3C4B` | [V] mesuré |
| Logo, vert et rouge | `#3D7132`, `#E05B58` | [V] mesuré |
| Jaune des chemins | environ `#F2D21B` | [S] à l'oeil |
| Bleu des boutons et panneaux | environ `#3A86F0` | [S] à l'oeil |

Logique **[V]** : primaires saturées en grands aplats (vert, jaune, rouge, bleu), blanc pour les repères (barrières, pastilles numérotées), gris pour la roche et les marches. Chaque champ a son motif (fleurs rouges, bleues, blanches en grille) et chaque zone sa dominante.

## Matériaux

- Plastique lisse mat presque partout **[V]**.
- Textures limitées : grain de bois (noix de coco, plancher), ondulations sur les murs miel et la roche, alvéoles **[V]**.
- Champs = **tuiles répétées** de petites fleurs plates à pétales, pas de végétation modélisée : la grille est visible et sert aussi de retour de jeu (les fleurs butinées) **[V]** pour la grille, **[S]** pour l'enfoncement au butinage.
- Accents émissifs rares : portails turquoise, pastilles, visières ; particules abondantes en fin de partie **[V]**.

## Éclairage

- Jour franc, lumière quasi uniforme, ombres douces et peu contrastées, ciel dégradé avec quelques nuages **[V]**.
- Aucun parti pris « réaliste » : la lisibilité vient des aplats, pas de la lumière **[V]**.
- Cycle jour/nuit et brume d'arrière-plan **[S]**.

## Échelle et structure de la carte

- **Verticale et compacte** : terrasses à flanc de montagne, rampes, marches de blocs, champs rectangulaires enclos **[V]**.
- Portes numérotées (« 5 », « 35 », « 40 ») et pastilles (« 8 », « 250 ») : le nombre d'abeilles requis est écrit dans le décor, l'objectif suivant se voit de loin **[V]** pour les nombres, **[S]** pour leur signification exacte.
- Les ruches des joueurs forment de grands panneaux alignés au point de départ, avec pseudo et alvéoles remplies : vitrine sociale permanente **[V]**.
- Repères surdimensionnés : tournesols géants, champignons, fraises, toile d'araignée, palmiers, boutiques à auvent rayé **[V]**.
- Serveurs de **6 joueurs** **[V]** ([API Roblox](https://games.roblox.com/v1/games?universeIds=601130232)).
- Traversée complète à pied en une à deux minutes au départ **[S]**.

## Composition du HUD [V]

| Zone | Contenu |
|---|---|
| Haut centre | Deux jauges : **Honey** (total, gain/s) et **Pollen** (contenu/capacité, barre qui se remplit et vire au rouge quand c'est plein) |
| Sous les jauges, à gauche | Rangée d'icônes de bonus actifs avec compteurs |
| Haut gauche | 6 pictogrammes blancs : oeuf, carte/quêtes, visage d'abeille, médaille, engrenage, sac « $ » |
| Haut droit | Bouton d'aide « ? » rouge |
| Bas centre | Barre d'objets (7 emplacements) surmontée de jetons ronds |
| Bas droit | Pile de notifications bleues (« +1 Strawberry (from Strawberry Field) ») |
| Contextuel | « E · Leave Shop », fiche objet bleue à droite (nom, prix rouge si trop cher, effets), flèches et bouton central d'achat en bas |

Les boutiques n'ouvrent pas un menu plein écran : la caméra se place devant l'objet en 3D sur un présentoir, on fait défiler. C'est une très bonne idée, lisible et désirable.

## Lisibilité sur mobile

Observé sur une vidéo jouée sur téléphone (`yt_P-sQtcUYBG0_*`) **[V]** :
- Ce qui marche : jauges larges et contrastées, gros emplacements d'objets, pictogrammes sans texte, abeilles identifiables à la couleur.
- Ce qui souffre : la rangée de bonus devient illisible (icônes d'une vingtaine de pixels en 720p), la barre Roblox (menu, chat, micro) recouvre le mot « Honey », les notifications en petit texte, le joystick partage le bas gauche avec le monde, les fiches d'objet sont des murs de texte.
- En fin de partie, particules, chiffres flottants et dizaines d'abeilles noient le champ (`yt_bvVeCK_O7uA_2`).

## Ce qui fait le charme

1. **Des visages partout** : abeilles, masques, tickets, bulles. Une expression en trois traits suffit à créer l'attachement **[V]** (présence), **[S]** (effet).
2. **L'essaim est le spectacle** : 40 à 50 compagnons visibles, chacun distinct, qui suivent le joueur.
3. **Un objet du quotidien agrandi** devient équipement ou repère (noix de coco, baguette à bulles, tournesol).
4. **Un style « dessin d'enfant » assumé** dans le logo et la miniature dessinée : signature immédiatement reconnaissable, à l'opposé des rendus 3D génériques.
5. **La progression est visible dans le monde** : ruche, équipement, portes chiffrées.

## Ce qui a vieilli

- Géométrie nue (barrières, blocs de montagne) et aplats sans hiérarchie : le fond rivalise avec le premier plan **[S]** (jugement).
- HUD dense, non adapté aux écrans tactiles, sans regroupement des bonus.
- Panneaux bleus à petits caractères, typographie système.
- Ciel, horizon et lisières de carte pauvres.
- Personnages non animés ou presque **[S]** (non jugeable sur images fixes).
- Miniatures actuelles confuses (la 2e est un collage illisible en petit) : elles parlent aux habitués, pas aux nouveaux **[V]**.

Le jeu reste néanmoins très fort : 127 700 joueurs simultanés relevés le 22/12/2026 et 4,8 milliards de visites **[V]** (période de Noël, donc pic saisonnier probable **[S]**).

## Pistes pour un jeu original (propositions)

- Garder les principes : créature = **une primitive + un visage + un accessoire**, lisible à 30 pixels.
- Choisir une **autre primitive de base** que le cube (goutte, boule, capsule) et une autre grammaire de visage, pour ne pas passer pour un clone.
- Réserver une gamme saturée aux objets interactifs et désaturer un peu le décor.
- HUD conçu d'abord pour le pouce : deux jauges, trois boutons, bonus repliés en un seul compteur.
- Une signature graphique 2D propre (trait, typographie) pour logo et miniatures.
- Plafonner particules et chiffres flottants, avec un réglage joueur.

## Sources

- [Page Roblox de Bee Swarm Simulator](https://www.roblox.com/games/1537690962/Bee-Swarm-Simulator)
- [Wiki Fandom](https://bee-swarm-simulator.fandom.com/wiki/Bee_Swarm_Simulator_Wiki) (images non récupérables automatiquement)
- Vidéos YouTube utilisées : voir `references/bss/sources.tsv`
