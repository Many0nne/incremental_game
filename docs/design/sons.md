# Sons et musique

Fichiers, niveaux et densité sont dans `src/shared/AudioMix.luau`, joués par `src/client/Audio.luau`. **Volume général : `AudioMix.MASTER`** (1 = normal,
0 = muet). La musique : `AudioMix.MUSIC`, `src/shared/MusicBox.luau` (quel morceau, quand), `src/client/MusicView.luau` (le bouton).

## Règles

- **Seulement des sons publiés par le compte officiel Roblox** (créateur n° 1) : utilisables dans toute expérience, sans achat (« Licences »). Les sons
  du Creator Store signés par un tiers, même vérifié (Pro Sound Effects…), sont écartés. **Une exception, pour la musique seulement : `APMOfficial`.**
- **Le volume se déduit du niveau du fichier** : `loud` est mesuré, `level` est ce qu'on veut entendre. Remplacer un fichier, c'est remesurer `loud`.
- **Fréquent = discret** : un son qui revient plusieurs fois par seconde (`often`) n'est jamais plus fort qu'un moment rare.
- **Densité** : 4 sons fréquents d'affilée, puis 3 par seconde au plus, tous confondus ; ils baissent en s'enchaînant. Un moment rare passe toujours.
- **Hauteur entre 0,75 et 1,5** : au-delà, l'effet se déforme. C'était le défaut des premiers sons, étirés de 0,5 à 2,5.
- **Pas de son sur le coup de pinceau, ni à l'atterrissage d'un saut** : rejetés par le bêta-testeur (« horrible »).

## Les sons du jeu

`Fichier` : RMS des 0,1 s les plus fortes de l'onde. `Joué` : le même, volume compris. `Avant` : l'ancien son, fichier de base de Roblox, calculé
de la même façon.

| Nom | Sert à | Titre | Identifiant | Créateur | Durée | Fichier | Joué | Avant |
|---|---|---|---|---|---|---|---|---|
| `pop` | dessin fini | Roblox GUI - Bubble | 17208204604 | Roblox | 0,6 s | 0,083 | 0,022 | 0,070 |
| `double` | dessin fini par la troupe (x2) | Roblox GUI - Pickup | 17208319162 | Roblox | 0,9 s | 0,097 | 0,028 | 0,113 |
| `rise` | un dessin se lève, un saut part | Roblox_UI_Whoosh_01 | 15675024286 | Roblox | 0,9 s | 0,172 | 0,014 | 0,019 |
| `coin` | pièces | CoinTransfer_01 | 127645268874265 | Roblox | 1,7 s | 0,083 | 0,022 | 0,056 |
| `splash` | peinture qui gicle (pluie, gomme, coups) | Water_Plants_01 | 103840356233584 | Roblox | 2,2 s | 0,448 | 0,018 | 0,134 |
| `spray` | bombe de Mamie, taille-crayon | Roblox GUI - Spraypaint | 17208402198 | Roblox | 1,0 s | 0,092 | 0,014 | 0,007 |
| `swish` | coup de pinceau sur une boulette | Roblox GUI - Swipe | 17208405682 | Roblox | 0,6 s | 0,045 | 0,022 | 0,007 |
| `bass` | choc, morsure, chute | Audio/Roblox_Pinball_Bumper_Weighted_Click_04 | 16480567638 | Roblox | 0,6 s | 0,262 | 0,030 | 0,043 |
| `thump` | coup de la troupe sur un monstre | le fichier de `bass`, bien plus bas | 16480567638 | Roblox | 0,6 s | 0,262 | 0,012 | - |
| `cheer` | fête : page, quête, boombox | Roblox_UI_Tonal_Stinger | 15675043410 | Roblox | 1,5 s | 0,244 | 0,036 | 0,019 |
| `page` | page tournée, carnet | Roblox_UI_Paper_Swipe | 15675037413 | Roblox | 0,6 s | 0,087 | 0,034 | 0,015 |
| `buy` | achat | Roblox GUI - Purchase | 17208380755 | Roblox | 0,9 s | 0,108 | 0,040 | 0,156 |
| `cash` | l'encre versée est payée | TutorialPurchase_01 | 99366249808641 | Roblox | 0,9 s | 0,244 | 0,036 | 0,156 |
| `deny` | refus | Roblox GUI - Negative | 17208353912 | Roblox | 0,4 s | 0,131 | 0,030 | 0,026 |
| `pour` (`AudioMix.POUR`) | l'encre qui coule, en boucle | WellWater_DrippyLoop_01 | 75232856473344 | Roblox | 5,3 s | 0,189 | 0,030 | pièces en rafale |

Le splash était l'un des plus forts, et il revenait à chaque saut et à chaque coup de la troupe : sept fois plus bas aujourd'hui.

## La musique

Une ambiance par zone : on l'entend à l'arrêt, on l'oublie en jouant. Demandes du bêta-testeur : « Il manque de la musique […] une musique chill »,
puis « des musiques plus dynamiques, en plus parmi celles qui existent déjà » (électronique, chiptune et ambient, mélodies simples et nostalgiques).

- **Fondu croisé de 2 s**, après 2,5 s passées dans la nouvelle zone : un aller-retour au bord ne relance rien. Au retour, le morceau reprend là où il
  était. Sur un pont ou un chemin, qui ne sont la zone de personne, il continue.
- **Deux calmes et deux entraînants par zone**, chacun son tour, et **20 s de silence** entre deux morceaux : on joue des séances de deux heures, une
  boucle courte fatigue.
- **Qui peint appelle un entraînant, qui se promène garde les calmes.** Un calme d'abord ; au morceau suivant, un entraînant si le joueur a peint au moins
  35 % des 30 dernières secondes environ (`busy`, `habit`) et entendu 60 s de calme depuis le dernier entraînant (`ease`). Un morceau n'est jamais coupé
  pour en changer : le choix se fait au bout du silence, ou en entrant dans une zone. Un morceau entamé dans une zone y reprend au retour.
- **Niveau** : `mean` est le RMS de tout le fichier (à prendre à la sortie, voir « Le niveau réel »), `level` (0,007) celui qu'on veut entendre. Les
  0,1 s les plus fortes de chaque morceau restent sous le `pop` d'un dessin fini (0,022).
- **Un morceau retiré par Roblox** : non chargé en 10 s, il est sauté. Plus aucun dans la zone : silence, et un nouveau regard une fois par minute.
- **Bouton** : M, croix du bas à la manette, ou un appui. Le choix est dans la sauvegarde (`musicOff`).

`Fort joué` : RMS des 0,1 s les plus fortes, volume compris. `Écart` : le plus grand entre deux tranches de 2 s voisines, fin du morceau comprise. Tempo
estimé d'après l'onde, à la moitié ou au double près. Instruments d'après le titre, l'album et les mots-clés du Creator Store.

| Zone | Titre (auteur) | Identifiant | Compte | Durée | Tempo | Instruments | `mean` | Fort joué | Écart |
|---|---|---|---|---|---|---|---|---|---|
| ville | Lakefront Days, Ukulele Underscore (Inside Tracks) | 9038622066 | APMOfficial | 138 s | 111 | ukulélé, cordes pincées, harpe | 0,1049 | 0,016 | 3,0 dB |
| ville | Roblox_UI_Loop_Calm_Music | 15675069601 | Roblox | 95 s | incertain | marimba, glockenspiel, carillon | 0,0629 | 0,021 | 4,6 dB |
| quais | Lonely Cruiser (Bilge Kosebalaban) | 1843278556 | APMOfficial | 149 s | 65 | sifflement, ukulélé, mandoline | 0,1787 | 0,010 | 3,1 dB |
| quais | Paris Accordion (Georges Bodossian) | 1835965718 | APMOfficial | 129 s | 70 | accordéon | 0,1150 | 0,010 | 1,1 dB |
| fête | The Toy Maker (c) (KPM Main Series) | 9044773664 | APMOfficial | 177 s | 107 | cordes pincées, wood-block | 0,0665 | 0,017 | 1,6 dB |
| fête | Sneaky Schemes, Alt4 NoPerc (Spot On) | 9045117617 | APMOfficial | 130 s | 111 | cordes pincées, sans percussion | 0,1437 | 0,015 | 2,9 dB |
| colline | Exploration, Alternate A (The Box) | 9043326195 | APMOfficial | 112 s | 111 | cordes pincées, clochettes | 0,0845 | 0,018 | 5,8 dB |
| colline | Calm Marimba (Philippe Guez) | 111140654260285 | APMOfficial | 99 s | 120 | marimba (d'après le titre) | 0,1330 | 0,018 | 4,8 dB |

**The Deep End** a ses quatre morceaux, **choisis sans écoute** (fiches et mesures), tous d'`APMOfficial`, chargés dans notre place en Edit. `mean` est
mesuré à la sortie. Ni accordéon ni sifflement : c'est la couleur des quais, juste au-dessus. `Grave` : part de l'énergie sous 150 Hz.

| Humeur | Titre (auteur) | Identifiant | Durée | Tempo (régularité) | Instruments | `mean` | Fort joué | Écart | Grave |
|---|---|---|---|---|---|---|---|---|---|
| calme | School Of Fish A (Mac Prindy) | 1847704115 | 154 s | 136 ou 68 (0,47) | synthé, sonar | 0,1759 | 0,011 | 4,5 dB | 13 % |
| calme | Gliding Scene (Milan Pilar) | 1844553880 | 97 s | incertain | orgue électronique, synthé | 0,1439 | 0,011 | 4,6 dB | 6 % |
| entraînant | Byte Sized Bouncer (b) (Jump) | 9041961753 | 142 s | 150 ou 75 (0,64) | percussions 8 bits, synthés | 0,1121 | 0,012 | 6,9 dB | 45 % |
| entraînant | Coin Bonus (b) (Skip Armstrong) | 1837768652 | 118 s | 130 ou 65 (0,53) | chiptune, piano électrique | 0,1409 | 0,010 | 2,3 dB | 45 % |

Pourquoi eux :

- **School Of Fish** : album « UNDERWATER WORLDS », étiqueté « tender » et musique de jeu, avec des sonars : le fond de l'eau, et un nom drôle. Entre doucement.
- **Gliding Scene** : album « Space & Underwater », orgue et synthé « ambient » et « tender » : rond et flottant.
- **Byte Sized Bouncer** : « Cheeky 8 bit percussion and silly synths […] off kilter and kooky, but kidsy and cool » : le plus farceur, et le plus sautillant.
- **Coin Bonus** : album « CHIPTUNE », comme quatre des autres entraînants ; le niveau le plus égal.

### Les entraînants

**Choisis sans écoute**, d'après titre, album, description, étiquettes et mesures. Tous d'`APMOfficial`, sans étiquette de voix, chargés dans notre place
(16 sur 16 en 0,4 s, en partie). `mean` est mesuré à la sortie. `Grave` : part de l'énergie sous 150 Hz.

| Zone | Titre (auteur) | Identifiant | Durée | Tempo (régularité) | Instruments | `mean` | Fort joué | Écart | Grave |
|---|---|---|---|---|---|---|---|---|---|
| ville | Painting With Pixels (Inside Tracks) | 1842912176 | 107 s | 150 ou 75 (0,50) | piano électrique, orgue, synthé | 0,2120 | 0,010 | 6,1 dB | 59 % |
| ville | Pocketful of Peanuts (a) (Peter Christiansen) | 1837768536 | 115 s | 97 (0,52) | chiptune, clochettes | 0,1634 | 0,010 | 3,8 dB | 35 % |
| quais | Bossa Me (a) (Peter Christiansen) | 1837768517 | 142 s | 107 (0,42) | chiptune, piano électrique, boîte à rythmes | 0,1802 | 0,010 | 4,7 dB | 31 % |
| quais | On Or Around (Bibliotheque) | 9042628782 | 174 s | 136 (0,34) | synthés, basse, guitare, shakers | 0,1426 | 0,012 | 6,9 dB | 34 % |
| fête | Gnomes (a) (Ded Good) | 1837768390 | 154 s | 86 (0,58) | chiptune, orgue, piano électrique | 0,1715 | 0,012 | 2,6 dB | 17 % |
| fête | Halloween Funk (Cotton Club) | 1841274055 | 125 s | 115 (0,62) | boîte à rythmes, clochettes, sonnette | 0,2203 | 0,011 | 17,4 dB, à la fin | 34 % |
| colline | Mongoose (Gooding) | 1838784945 | 158 s | 77 (0,25) | synthés, glockenspiel, boîte à rythmes | 0,1514 | 0,014 | 5,3 dB | 34 % |
| colline | Jolly Adventure (a) (Skip Armstrong) | 1837768333 | 128 s | 88 (0,36) | chiptune | 0,1767 | 0,011 | 1,9 dB | 20 % |

Pourquoi eux :

- **Painting With Pixels** : le titre est notre jeu ; étiquettes « happy », « tender », « ambient », « video game ». Commence doucement (0,6 de sa moyenne).
- **Pocketful of Peanuts**, **Bossa Me**, **Gnomes**, **Jolly Adventure** : album « CHIPTUNE », étiquetés musique de jeu. Les trois premiers « happy »,
  Bossa Me et Gnomes aussi « tender ». La bossa va au bord de l'eau, les gnomes à la fête.
- **On Or Around** : « Playful, propulsive, relaxed. Glitchy synth sustains are joined by upbeat drums, playful basslines, dreamy keys […] shakers ».
- **Halloween Funk** : album pour enfants (« KIDS CLUB »), donc une fête hantée pour rire. Ses 4 dernières secondes sont muettes, d'où l'écart.
- **Mongoose** : album « 80's Retro Synths Vol. 2: Exploration », le plus proche de « mystérieux » ; glockenspiel, comme les clochettes d'Exploration.

Les versions (b) de Bossa Me et de Pocketful of Peanuts n'ont presque pas de grave (7 % et 0 %) : sans la basse, elles entraînent moins.
Ni les attaques par seconde ni leur force ne séparent les calmes (cordes pincées, très piquées) des entraînants : **aucune mesure ne prouve l'entrain**, il
repose sur les descriptions.

**Remplaçants prêts**, tous chargés dans notre place. Changer un morceau : `id` et `mean` de sa ligne dans `AudioMix.MUSIC.TRACKS`.

| Zone | Titre (auteur) | Identifiant | Durée | Tempo | Instruments | `mean` | Écart |
|---|---|---|---|---|---|---|---|
| ville, calme | Nice Weather (Lionel Wendling) | 1839493130 | 76 s | 86 | ukulélé, banjo ; album « Happy Whistling » | 0,1103 | 0,6 dB |
| ville, calme | Peaceful Days (Franck Sarkissian) | 122584281971383 | 97 s | 103 | ukulélé (album « Ukulele Ballads ») | 0,1053 | 5,8 dB |
| quais, calme | Happy Sailor (Lars-Luis Linek) | 1844645532 | 137 s | incertain | accordéon | 0,1108 | 2,5 dB |
| fête, calme | Sneaky Waltz (Bruno Jose Marc Le Roux) | 73666186718581 | 89 s | 107 | album « Quirky Rural Waltz », sans mots-clés | 0,1402 | 2,5 dB |
| colline, calme | Woodland Walks (The Box) | 9043323476 | 89 s | 61 | cordes pincées, clochettes | 0,0797 | 7,0 dB |
| ville, entraînant | Whimsical Walk, Lite (Mpath) | 9045966579 | 89 s | 136 | synthé, piano électrique ; album « 8 Bit Days » | 0,1402 | 5,7 dB |
| ville, entraînant | 8 Bitty Kitty, Underscore (Hard) | 9039445224 | 119 s | 100 | « cute, happy and funny […] 8 bit synths » | 0,1918 | 1,9 dB |
| quais, entraînant | Free Fall Coins (Sylvain Michel Ott) | 1836039959 | 90 s | 79 | album « VIDEO GAMES », sans instruments | 0,1620 | 1,7 dB |
| quais, entraînant | Sunkissed Pixels (Inside Tracks) | 1842968837 | 160 s | 158 | guitare, marimba, synthés doux ; 65 % de grave, faible sur téléphone | 0,1913 | 3,4 dB |
| fête, entraînant | Gnomes (b) (Ded Good) | 1837768600 | 126 s | 86 | chiptune, boîte à rythmes ; le plus régulier (0,71) | 0,1340 | 3,1 dB |
| fête, entraînant | Castle Level (b) (Skip Armstrong) | 1837768619 | 118 s | 115 | chiptune, boîte à rythmes | 0,1278 | 1,5 dB |
| colline, entraînant | Ethnic Platform Game, Alt 2 (AXS) | 1836057513 | 137 s | 67 | cordes, synthé ; « works very well with platform games » | 0,1587 | 1,8 dB |
| colline, entraînant | African Jam (Afro Musique) | 1845497586 | 108 s | 73 | marimba, glockenspiel, synthé | 0,1596 | 5,6 dB |
| fond, calme | School Of Fish B (Mac Prindy) | 1847704171 | 101 s | 68 | synthé, sonar, boîte à rythmes | 0,1546 | 3,8 dB |
| fond, calme | Deep Sea Diving A (Mac Prindy) | 1847688899 | 152 s | 73 | nappes, sonar ; 43 % de grave | 0,1839 | 4,5 dB |
| fond, entraînant | My Feisty Friend, Underscore (Mpath) | 9045968929 | 114 s | 64 | piano électrique, synthé ; album « 8 Bit Days » | 0,1776 | 3,0 dB |

Le `mean` des remplaçants calmes, hors ceux du fond, vient de l'onde : le remesurer à la sortie avant de s'en servir.

### Combien on en entend

Calculé avec la vraie logique (`MusicBox`), une demi-heure par zone. Avant : aucun entraînant.

| | Entraînant | Calme | Silence | Premier entraînant |
|---|---|---|---|---|
| peint 4 s, marche 3 s | 39 à 48 % | 39 à 49 % | 11 à 14 % | entre 2 min 12 et 3 min 17, à la fin du premier calme |
| se promène | 0 % | 84 à 89 % | 11 à 16 % | jamais |

En jeu, partie neuve, bouton de peinture tenu, morceaux avancés près de leur fin pour ne pas attendre : Lakefront Days, 20 s de silence, Painting With
Pixels, 20 s, Calm Music ; aux quais 5 s plus tard, Lonely Cruiser. Avant la règle des 60 s de calme, c'était Bossa Me : deux entraînants presque
de suite. Sortie en peignant, sons du jeu compris, par tranches de 10 s : 0,0042 à 0,0050 sous Lakefront Days, 0,0039 à 0,0042 sous Painting With
Pixels (réglé 0,4 dB plus bas depuis).

### Le niveau réel

L'onde de `GetWaveformAsync` n'a pas toujours le niveau du son joué : rapport de 0,84 (Exploration) à 1,59 (Mongoose, qui serait sorti 4 dB trop fort).
`tools/studio/output.luau` lit donc le morceau entier à la sortie, sans le faire entendre. Les entraînants sont réglés ainsi, comme les deux calmes du fond et, depuis #117,
Calm Music (réglé d'après l'onde, 0,0457, il sortait à 0,0096, soit 2,8 dB trop fort), Exploration et Calm Marimba (0,0059 et 0,0060). **Les cinq autres calmes
gardent le `mean` de l'onde** : ils sortent entre 0,0067 et 0,0074.

### Énergie

Énergie des morceaux retenus, en 12 tranches égales, 1 étant leur moyenne :

- Lakefront Days : 1,0 1,1 1,3 1,1 1,0 1,0 1,0 1,1 1,0 0,8 0,9 0,7
- Calm Music : 1,0 0,8 1,4 0,9 1,0 1,2 0,8 1,1 1,1 0,8 1,2 0,5
- Lonely Cruiser : 1,0 1,1 1,1 1,0 0,8 1,0 1,0 1,1 1,2 1,1 1,0 0,7
- Paris Accordion : 0,8 0,9 1,0 1,0 1,1 1,0 1,0 1,0 1,2 1,1 1,0 0,9
- The Toy Maker : 0,9 1,0 1,0 0,9 1,0 1,0 0,9 1,0 0,9 1,0 1,2 1,1
- Sneaky Schemes : 0,9 0,9 1,0 0,9 1,0 0,8 0,8 1,0 1,1 1,1 1,2 1,1
- Calm Marimba : 0,9 0,7 1,0 1,1 0,9 1,0 1,0 1,0 1,4 1,1 1,2 0,0 (ses dernières secondes sont muettes)
- Exploration : 0,6 0,6 0,8 1,2 1,1 0,6 0,9 1,2 1,2 1,2 1,3 0,8 (le moins égal : il monte peu à peu)
- Painting With Pixels : 0,6 1,0 1,0 1,1 0,9 1,1 1,1 1,2 1,2 1,2 0,8 0,1
- Pocketful of Peanuts : 1,0 1,1 1,1 1,1 1,0 1,1 1,0 0,8 0,8 1,1 1,1 0,8
- Bossa Me : 0,8 1,2 1,2 1,1 1,1 0,8 0,8 0,9 1,1 1,1 1,2 0,4
- On Or Around : 0,3 1,0 1,1 1,1 1,0 1,0 1,2 1,1 1,2 0,9 1,1 0,8 (entre doucement)
- Gnomes : 1,0 0,9 0,9 1,1 1,0 1,2 1,2 1,2 1,1 1,0 0,8 0,6
- Halloween Funk : 0,4 0,9 1,2 1,1 1,2 0,9 1,2 1,2 1,2 1,2 0,3 0,0
- Mongoose : 0,8 1,0 1,2 1,2 0,9 0,7 0,7 1,2 1,2 1,2 0,9 0,7
- Jolly Adventure : 1,1 1,0 0,9 1,0 1,0 1,0 1,0 1,2 1,0 1,1 1,0 0,7
- School Of Fish : 0,4 0,9 1,0 1,1 1,2 1,1 1,0 0,7 1,1 1,3 1,2 0,7 (entre doucement)
- Gliding Scene : 0,6 1,0 1,0 1,0 1,2 1,0 1,1 1,1 1,1 1,1 1,1 0,4
- Byte Sized Bouncer : 0,5 0,7 0,9 0,9 1,1 1,2 1,2 1,2 1,2 0,9 1,2 0,7 (il monte)
- Coin Bonus : 0,9 0,9 1,0 1,0 1,1 0,9 1,0 1,3 1,0 1,0 1,0 0,8

En jeu, sortie mesurée au début d'une partie neuve : à peindre 22 s sans musique, niveau moyen 0,0011 ; 22 s avec, 0,0058 ; à l'arrêt avec, 0,0051.
Les sons étaient plus nombreux pendant la deuxième mesure (10 contre 3) : l'écart n'est pas dû à la seule musique.

Écartés : les 15 morceaux de Bee Swarm Simulator, d'après la page Music de son wiki, sont des compositions propres à ce jeu ; aucun n'est ici. Écartés aussi : dans l'album « AFRO 8 BIT », les chants traditionnels chargés d'histoire (Sarie Marais, Nkosi Sikelel' iAfrika…), et
les titres qui rappellent un autre jeu (« Rainbow Road », « The Plumber »).

## Licences

- **Sons et musique du Creator Store** : « free-to-use audio assets made by Roblox and the Roblox community for creators to use within their games,
  including […] sound effects and music tracks from top audio and music partners » (`create.roblox.com/docs/audio/assets`, lu le 23 décembre 2026).
  C'est la source qui vaut pour tous les sons de ce document.
- **Musique `APMOfficial`** (compte vérifié n° 7462718749), le catalogue sous licence de Roblox : conditions d'utilisation de Roblox, section 7.1
  « Licensed Music ». **Lue seulement par extraits de recherche** (la page refuse la lecture automatique, 403) : usage permis dans une expérience,
  250 morceaux au plus à la fois, retrait possible sans préavis, crédit facultatif ; interdit de les sortir de Roblox, d'en faire un juke-box ou une
  écoute payante. D'où : jamais de fichier audio dans ce dépôt, seulement des identifiants, et aucun choix de morceau offert au joueur.
- Crédit : **Courtesy of APM Music.**

## Le versement

La boucle s'installe en 0,12 s, monte un peu de hauteur à mesure que les pots se vident (de 1 à 1,25), et se tait en 0,2 s dès que l'encre est
finie ou que le joueur s'éloigne. `cash` conclut un versement complet.

## Chercher un autre son, et le mesurer

- Liste des sons du compte Roblox (302 au 23 décembre 2026) :
  `https://apis.roblox.com/toolbox-service/v1/marketplace/3?creatorType=1&creatorTargetId=1&limit=100`, puis
  `…/v1/items/details?assetIds=…` pour titres, durées et mots-clés. L'outil `search_asset` du MCP ne filtre pas par créateur.
- `loud` : `AudioPlayer:GetWaveformAsync` en mode Edit, 2 000 points par seconde, sans rien jouer. Pas par un `AudioAnalyzer` : lu une fois par
  image, il rate les sons brefs (jusqu'à 1 à 5 d'une lecture à l'autre, sur dix lectures du même son). Il convient au niveau moyen d'une partie.
- Un morceau : `tools/studio/music.luau` (durée, passages forts, écarts, tempo, silence final), quatre à la fois, cinquante en 47 s ; puis `mean` et timbre
  par `tools/studio/output.luau`. Catalogue d'APM : la même adresse avec
  `creatorTargetId=7462718749&keyword=ukulele`. Au 23 décembre 2026, le compte Roblox n'a que dix sons de 25 s ou plus, dont trois morceaux calmes.
- Les fiches (`items/details`, cinquante à la fois) donnent album, genre, étiquettes et souvent une description : balayer par mots-clés, trier hors ligne. Plus
  de deux requêtes à la fois, et le service refuse (429). Un même titre existe en plusieurs versions : les étiquettes et le grave les départagent.
- Partie entière : `tools/studio/audio.luau` (niveau moyen, crête, sons par minute).
- Une partie neuve, même pilote, à même nombre de dessins finis par minute (14) : niveau moyen 0,0094 avant, 0,0035 après (presque trois fois
  plus bas) ; crête 0,41 avant, 0,20 après. Le coup de pinceau, 114 sons par minute, a disparu.

## Limites

Choisis d'après titre, mots-clés, durée et enveloppe, **sans écoute** : le timbre reste à juger à l'oreille par le bêta-testeur.
Pour la musique aussi : ni la mélodie, ni le bouclage, ni l'ambiance n'ont été entendus.

## À écouter

Peindre sans trop s'arrêter dans une zone : le premier morceau est calme, le deuxième entraînant (2 à 3 min après l'arrivée).

| Où | Quoi | Répondre |
|---|---|---|
| ville | Painting With Pixels, puis Pocketful of Peanuts | garder, changer ou retirer, pour chacun |
| quais | Bossa Me, puis On Or Around | pareil |
| fête | Gnomes, puis Halloween Funk | pareil ; assez hanté ? trop ? |
| colline | Mongoose, puis Jolly Adventure | pareil ; ça va avec les dinosaures ? |
| fond de la mer | School Of Fish et Gliding Scene ; Byte Sized Bouncer et Coin Bonus | garder, changer ou retirer ; assez mystérieux ? assez drôle ? |
| partout | les sons aigus de vieille console | agréables, ou fatigants à la longue ? |
