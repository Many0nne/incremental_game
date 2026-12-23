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

Une ambiance par zone : on l'entend à l'arrêt, on l'oublie en jouant. Demande du bêta-testeur : « Il manque de la musique […] une musique chill. »

- **Fondu croisé de 2 s**, après 2,5 s passées dans la nouvelle zone : un aller-retour au bord ne relance rien. Au retour, le morceau reprend là où il
  était. Sur un pont ou un chemin, qui ne sont la zone de personne, il continue.
- **Deux morceaux par zone**, à tour de rôle, et **20 s de silence** entre deux : on joue des séances de deux heures, une boucle courte fatigue.
- **Niveau** : `mean` est le RMS de tout le fichier, `level` (0,007) celui qu'on veut entendre. Les 0,1 s les plus fortes de chaque morceau restent sous le
  `pop` d'un dessin fini (0,022).
- **Un morceau retiré par Roblox** : non chargé en 10 s, il est sauté. Plus aucun dans la zone : silence, et un nouveau regard une fois par minute.
- **Bouton** : M, croix du bas à la manette, ou un appui. Le choix est dans la sauvegarde (`musicOff`).

`Fort joué` : RMS des 0,1 s les plus fortes, volume compris. `Écart` : le plus grand entre deux tranches de 2 s voisines, fin du morceau comprise. Tempo
estimé d'après l'onde, à la moitié ou au double près. Instruments d'après le titre, l'album et les mots-clés du Creator Store.

| Zone | Titre (auteur) | Identifiant | Compte | Durée | Tempo | Instruments | `mean` | Fort joué | Écart |
|---|---|---|---|---|---|---|---|---|---|
| ville | Lakefront Days, Ukulele Underscore (Inside Tracks) | 9038622066 | APMOfficial | 138 s | 111 | ukulélé, cordes pincées, harpe | 0,1049 | 0,016 | 3,0 dB |
| ville | Roblox_UI_Loop_Calm_Music | 15675069601 | Roblox | 95 s | incertain | marimba, glockenspiel, carillon | 0,0457 | 0,021 | 4,6 dB |
| quais | Lonely Cruiser (Bilge Kosebalaban) | 1843278556 | APMOfficial | 149 s | 65 | sifflement, ukulélé, mandoline | 0,1787 | 0,010 | 3,1 dB |
| quais | Paris Accordion (Georges Bodossian) | 1835965718 | APMOfficial | 129 s | 70 | accordéon | 0,1150 | 0,010 | 1,1 dB |
| fête | The Toy Maker (c) (KPM Main Series) | 9044773664 | APMOfficial | 177 s | 107 | cordes pincées, wood-block | 0,0665 | 0,017 | 1,6 dB |
| fête | Sneaky Schemes, Alt4 NoPerc (Spot On) | 9045117617 | APMOfficial | 130 s | 111 | cordes pincées, sans percussion | 0,1437 | 0,015 | 2,9 dB |
| colline | Exploration, Alternate A (The Box) | 9043326195 | APMOfficial | 112 s | 111 | cordes pincées, clochettes | 0,1003 | 0,015 | 5,8 dB |
| colline | Calm Marimba (Philippe Guez) | 111140654260285 | APMOfficial | 99 s | 120 | marimba (d'après le titre) | 0,1559 | 0,015 | 4,8 dB |

**Remplaçants prêts**, tous chargés dans notre place. Changer un morceau : `id` et `mean` de sa ligne dans `AudioMix.MUSIC.TRACKS`.

| Zone | Titre (auteur) | Identifiant | Durée | Tempo | Instruments | `mean` | Écart |
|---|---|---|---|---|---|---|---|
| ville | Nice Weather (Lionel Wendling) | 1839493130 | 76 s | 86 | ukulélé, banjo ; album « Happy Whistling » | 0,1103 | 0,6 dB |
| ville | Peaceful Days (Franck Sarkissian) | 122584281971383 | 97 s | 103 | ukulélé (album « Ukulele Ballads ») | 0,1053 | 5,8 dB |
| quais | Happy Sailor (Lars-Luis Linek) | 1844645532 | 137 s | incertain | accordéon | 0,1108 | 2,5 dB |
| fête | Sneaky Waltz (Bruno Jose Marc Le Roux) | 73666186718581 | 89 s | 107 | album « Quirky Rural Waltz », sans mots-clés | 0,1402 | 2,5 dB |
| colline | Woodland Walks (The Box) | 9043323476 | 89 s | 61 | cordes pincées, clochettes | 0,0797 | 7,0 dB |

Énergie des morceaux retenus, en 12 tranches égales, 1 étant leur moyenne :

- Lakefront Days : 1,0 1,1 1,3 1,1 1,0 1,0 1,0 1,1 1,0 0,8 0,9 0,7
- Calm Music : 1,0 0,8 1,4 0,9 1,0 1,2 0,8 1,1 1,1 0,8 1,2 0,5
- Lonely Cruiser : 1,0 1,1 1,1 1,0 0,8 1,0 1,0 1,1 1,2 1,1 1,0 0,7
- Paris Accordion : 0,8 0,9 1,0 1,0 1,1 1,0 1,0 1,0 1,2 1,1 1,0 0,9
- The Toy Maker : 0,9 1,0 1,0 0,9 1,0 1,0 0,9 1,0 0,9 1,0 1,2 1,1
- Sneaky Schemes : 0,9 0,9 1,0 0,9 1,0 0,8 0,8 1,0 1,1 1,1 1,2 1,1
- Calm Marimba : 0,9 0,7 1,0 1,1 0,9 1,0 1,0 1,0 1,4 1,1 1,2 0,0 (ses dernières secondes sont muettes)
- Exploration : 0,6 0,6 0,8 1,2 1,1 0,6 0,9 1,2 1,2 1,2 1,3 0,8 (le moins égal : il monte peu à peu)

En jeu, sortie mesurée au début d'une partie neuve : à peindre 22 s sans musique, niveau moyen 0,0011 ; 22 s avec, 0,0058 ; à l'arrêt avec, 0,0051.
Les sons étaient plus nombreux pendant la deuxième mesure (10 contre 3) : l'écart n'est pas dû à la seule musique.

Écartés : les 15 morceaux de Bee Swarm Simulator, d'après la page Music de son wiki, sont des compositions propres à ce jeu ; aucun n'est ici.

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
- Un morceau : `tools/studio/music.luau` (durée, `mean`, passages forts, écarts, tempo), quatre à la fois. Catalogue d'APM : la même adresse avec
  `creatorTargetId=7462718749&keyword=ukulele`. Au 23 décembre 2026, le compte Roblox n'a que dix sons de 25 s ou plus, dont trois morceaux calmes.
- Partie entière : `tools/studio/audio.luau` (niveau moyen, crête, sons par minute).
- Une partie neuve, même pilote, à même nombre de dessins finis par minute (14) : niveau moyen 0,0094 avant, 0,0035 après (presque trois fois
  plus bas) ; crête 0,41 avant, 0,20 après. Le coup de pinceau, 114 sons par minute, a disparu.

## Limites

Choisis d'après titre, mots-clés, durée et enveloppe, **sans écoute** : le timbre reste à juger à l'oreille par le bêta-testeur.
Pour la musique aussi : ni la mélodie, ni le bouclage, ni l'ambiance n'ont été entendus.
