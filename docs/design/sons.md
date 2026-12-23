# Sons

Fichiers, niveaux et densité sont dans `src/shared/AudioMix.luau`, joués par `src/client/Audio.luau`. **Volume général : `AudioMix.MASTER`** (1 = normal,
0 = muet).

## Règles

- **Seulement des sons publiés par le compte officiel Roblox** (créateur n° 1) : utilisables dans toute expérience, sans achat. Les sons du Creator
  Store signés par un tiers, même vérifié (Pro Sound Effects…), sont écartés.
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

## Le versement

La boucle s'installe en 0,12 s, monte un peu de hauteur à mesure que les pots se vident (de 1 à 1,25), et se tait en 0,2 s dès que l'encre est
finie ou que le joueur s'éloigne. `cash` conclut un versement complet.

## Chercher un autre son, et le mesurer

- Liste des sons du compte Roblox (302 au 23 décembre 2026) :
  `https://apis.roblox.com/toolbox-service/v1/marketplace/3?creatorType=1&creatorTargetId=1&limit=100`, puis
  `…/v1/items/details?assetIds=…` pour titres, durées et mots-clés. L'outil `search_asset` du MCP ne filtre pas par créateur.
- `loud` : `AudioPlayer:GetWaveformAsync` en mode Edit, 2 000 points par seconde, sans rien jouer. Pas par un `AudioAnalyzer` : lu une fois par
  image, il rate les sons brefs (jusqu'à 1 à 5 d'une lecture à l'autre, sur dix lectures du même son). Il convient au niveau moyen d'une partie.
- Partie entière : `tools/studio/audio.luau` (niveau moyen, crête, sons par minute).
- Une partie neuve, même pilote, à même nombre de dessins finis par minute (14) : niveau moyen 0,0094 avant, 0,0035 après (presque trois fois
  plus bas) ; crête 0,41 avant, 0,20 après. Le coup de pinceau, 114 sons par minute, a disparu.

## Limites

Choisis d'après titre, mots-clés, durée et enveloppe, **sans écoute** : le timbre reste à juger à l'oreille par le bêta-testeur.
