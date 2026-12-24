# Bee Swarm Simulator : vitesse de progression et économie

Recherche du 22/12/2026, pour calibrer le rythme d'un jeu original du même genre.

**Marquage utilisé**

- **[S]** valeur sourcée (wiki communautaire sauf mention contraire, non vérifiée en jeu).
- **[S-faible]** valeur sourcée mais fragile (anecdote isolée, ancienne, sondage, blog sans méthode).
- **[E]** estimation de ma part, à tester.
- **[T]** trou : aucune donnée fiable trouvée.

Limites générales : Reddit et le DevForum n'ont rien remonté d'exploitable ; les temps de jeu publiés sont rares et vieux de plusieurs années ; le jeu a beaucoup changé depuis 2018 et un pic d'événement (Beesmas) est en cours.

## 1. À retenir pour calibrer

1. Le coût d'un emplacement de ruche croît d'environ x2,6 au début, se tasse vers **x1,33**, puis remonte jusqu'à **x2,8** au 50e. La courbe est en S, pas exponentielle pure [S].
2. Les œufs de base croissent d'environ **x1,5** par achat et plafonnent à 10 M [S].
3. Les sacs et outils de boutique montent d'environ **x2 à x4** par palier [S, ratios calculés].
4. Les chaînes de quêtes principales montent d'environ **x25 à x50** en pollen demandé d'une chaîne à la suivante [S, sommes calculées].
5. Les cooldowns sont étagés : 45 min, 1 h, 2 h, 4 h, 8 h, 22 h, 36 h, 48 h, 96 h. Aucune récompense de connexion quotidienne n'a été trouvée [T].
6. Les gros murs signalés : milieu de partie, derniers emplacements de ruche, dépendance à l'AFK et aux macros [S-faible].

## 2. Coûts successifs

### 2.1 Emplacements de ruche (26 à 50) [S]

La ruche a 25 emplacements gratuits. Source : [Hive Slot](https://bee-swarm-simulator.fandom.com/wiki/Hive_Slot). Formule approchée donnée par le wiki : `4^(-8*sin(0,1x - 1) + x + 3,8)`. Les ratios sont calculés par moi.

| Abeilles | Coût | Ratio | Cumul |
|---:|---:|---:|---:|
| 26 | 3 000 000 | - | 3 M |
| 27 | 7 750 000 | 2,58 | 10,75 M |
| 28 | 14 562 500 | 1,88 | 25,3 M |
| 29 | 24 057 292 | 1,65 | 49,4 M |
| 30 | 37 085 938 | 1,54 | 86,5 M |
| 31 | 54 774 609 | 1,48 | 141 M |
| 32 | 78 597 363 | 1,43 | 220 M |
| 33 | 110 474 899 | 1,41 | 330 M |
| 34 | 152 902 986 | 1,38 | 483 M |
| 35 | 209 117 953 | 1,37 | 692 M |
| 36 | 283 309 237 | 1,35 | 976 M |
| 37 | 380 891 931 | 1,34 | 1,36 Md |
| 38 | 508 855 908 | 1,34 | 1,87 Md |
| 39 | 676 212 647 | 1,33 | 2,54 Md |
| 40 | 894 566 712 | 1,32 | 3,44 Md |
| 41 | 1 327 768 458 | 1,48 | 4,76 Md |
| 42 | 2 375 844 017 | 1,79 | 7,14 Md |
| 43 | 4 554 611 273 | 1,92 | 11,7 Md |
| 44 | 9 296 140 310 | 2,04 | 21,0 Md |
| 45 | 20 132 877 003 | 2,17 | 41,1 Md |
| 46 | 46 154 052 716 | 2,29 | 87,3 Md |
| 47 | 111 775 127 496 | 2,42 | 199 Md |
| 48 | 285 456 003 884 | 2,55 | 485 Md |
| 49 | 767 503 162 196 | 2,69 | 1 252 Md |
| 50 | 2 169 203 229 760 | 2,83 | 3 421 Md |

### 2.2 Œufs de base (moyen principal d'obtenir les premières abeilles) [S]

Source : [Basic Egg Shop](https://bee-swarm-simulator.fandom.com/wiki/Basic_Egg_Shop). Formule : `coût suivant = 1,5 * coût + 1000 / n`, plafond 10 M à partir du 22e.

| Œuf acheté | 1 | 2 | 3 | 4 | 5 | 8 | 10 | 12 | 15 | 18 | 20 | 22+ |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Coût | 1 000 | 2 500 | 4 250 | 6 708 | 10 313 | 35 648 | 80 506 | 181 378 | 612 527 | 2,07 M | 4,65 M | 10 M |
| Cumul (calculé) | 1 k | 3,5 k | 7,8 k | 14,5 k | 24,8 k | 100 k | 234 k | 536 k | 1,8 M | 6,2 M | 14 M | 31 M |

La gelée royale (relance du type d'abeille) coûte 250 000 miel, +10 000 par achat, plafond 1 M au 75e ([Royal Jelly Shop](https://bee-swarm-simulator.fandom.com/wiki/Royal_Jelly_Shop)) [S].

### 2.3 Sacs [S]

Source : [Bags](https://bee-swarm-simulator.fandom.com/wiki/Bags).

| Sac | Capacité | Coût miel | Ratio coût | Ratio capacité | Boutique |
|---|---:|---:|---:|---:|---|
| Pouch | 200 | 0 | - | - | départ |
| Jar | 750 | 650 | - | 3,75 | Noob |
| Backpack | 3 500 | 5 500 | 8,5 | 4,7 | Noob |
| Canister | 10 000 | 22 000 | 4,0 | 2,9 | Noob |
| Mega-Jug | 25 000 | 50 000 | 2,3 | 2,5 | Pro (10 abeilles) |
| Compressor | 50 000 | 160 000 | 3,2 | 2,0 | Pro |
| Elite Barrel | 125 000 | 650 000 | 4,1 | 2,5 | Pro |
| Port-O-Hive | 250 000 | 1 250 000 | 1,9 | 2,0 | Pro |
| Red / Blue Port-O-Hive | 400 000 | 12,5 M + matériaux | 10 | 1,6 | HQ rouge / bleu |
| Porcelain Port-O-Hive | 600 000 | 250 M + matériaux | 20 | 1,5 | Sommet (25 abeilles) |
| Coconut Canister | 1 000 000 | 25 Md + matériaux | 100 | 1,7 | Coconut Cave |

Lecture : tant que le sac est un verrou de confort, prix et capacité montent ensemble ; ensuite le prix explose et la valeur passe dans les bonus.

### 2.4 Outils de récolte [S]

Sources : [Noob Shop](https://bee-swarm-simulator.fandom.com/wiki/Noob_Shop), [Pro Shop](https://bee-swarm-simulator.fandom.com/wiki/Pro_Shop), [Mountain Top Shop](https://bee-swarm-simulator.fandom.com/wiki/Mountain_Top_Shop), [Red HQ](https://bee-swarm-simulator.fandom.com/wiki/Red_HQ), [Blue HQ](https://bee-swarm-simulator.fandom.com/wiki/Blue_HQ), [Petal Shop](https://bee-swarm-simulator.fandom.com/wiki/Petal_Shop), [Gummy Bear's Lair](https://bee-swarm-simulator.fandom.com/wiki/Gummy_Bear%27s_Lair).

| Outil | Coût miel | Ratio | Zone |
|---|---:|---:|---|
| Scooper | 0 | - | départ |
| Rake | 800 | - | Noob |
| Clippers | 2 200 | 2,75 | Noob |
| Magnet | 5 500 | 2,5 | Noob |
| Vacuum | 14 000 | 2,5 | Noob |
| Super-Scooper | 40 000 | 2,9 | Pro |
| Pulsar | 125 000 | 3,1 | Pro |
| Electro-Magnet | 300 000 | 2,4 | Pro |
| Scissors | 850 000 | 2,8 | Pro |
| Honey Dipper | 1 500 000 | 1,8 | Pro |
| Scythe / Bubble Wand | 3 500 000 | 2,3 | HQ |
| Golden Rake | 20 M | 5,7 | Sommet |
| Spark Staff | 60 M | 3 | Sommet |
| Porcelain Dipper | 150 M | 2,5 | Sommet |
| Petal Wand | 1,5 Md + matériaux | 10 | Petal Shop (35 abeilles) |
| Tide Popper / Dark Scythe | 2 500 Md + matériaux | - | HQ, verrouillés par quêtes |
| Gummyballer | 10 000 Md + matériaux | - | Gummy Lair |

### 2.5 Équipement (extrait) [S]

| Objet | Coût miel (hors matériaux) | Palier |
|---|---:|---|
| Brave / Hasty / Bomber / Looker Guard | 300 000 | 10 abeilles |
| Belt Bag | 440 000 | 10 |
| Red Guard / Blue Guard | 750 000 / 1 M | HQ |
| Hiking Boots | 2,2 M | 10 |
| Propeller Hat | 2,5 M | 10 |
| Parachute | 500 000 | 10 |
| Glider | 5 M | 25 |
| Elite Guard rouge ou bleu | 5 M | HQ |
| Mondo Belt Bag | 12,4 M | 25 |
| Beekeeper's Boots / Mask | 15 M / 20 M | 25 |
| Riley / Bucko Guard | 30 M | HQ |
| Masques Fire / Bubble | 100 M | HQ |
| Objets Gummy | 5 Md, 100 Md | badges |
| Objets Coconut | 10 Md, 25 Md, 7 500 Md | crabe vaincu |

À partir du tiers Pro, presque tout demande aussi des matériaux (baies, dards, enzymes, etc.) : c'est le deuxième verrou, après le miel.

### 2.6 Portes à N abeilles [S]

L'accès se fait sur le nombre d'abeilles, sans coût direct.

| Abeilles | Porte | Ce qu'elle ouvre (principal) | Source |
|---:|---|---|---|
| 5 | Basic Bee Gate | Champ de fraises, araignées et scarabées, Panda Bear | [wiki](https://bee-swarm-simulator.fandom.com/wiki/Basic_Bee_Gate) |
| 10 | Brave Bee Gate | Pro Shop, ananas, Science Bear | [wiki](https://bee-swarm-simulator.fandom.com/wiki/Brave_Bee_Gate) |
| 15 | Honey Bee Gate | Champs de niveau supérieur, Polar Bear | [wiki](https://bee-swarm-simulator.fandom.com/wiki/Honey_Bee_Gate) |
| 20 | Ant Gate | Ant Challenge | [wiki](https://bee-swarm-simulator.fandom.com/wiki/Ant_Gate) |
| 25 | Lion Bee Gate | Sommet : boutique, emplacements de ruche, Mondo Chick | [wiki](https://bee-swarm-simulator.fandom.com/wiki/Lion_Bee_Gate) |
| 30 | Bear Gate (exige des emplacements achetés) | Onett, Night Memory Match | [wiki](https://bee-swarm-simulator.fandom.com/wiki/Bear_Gate) |
| 35 | Windy Bee Gate | Coconut, Pepper, Spirit Bear, Petal Shop | [wiki](https://bee-swarm-simulator.fandom.com/wiki/Windy_Bee_Gate) |

Aucune porte au-delà de 35 : de 36 à 50, la motivation vient de la puissance, pas d'un nouveau lieu.

## 3. Revenu de miel par heure

**[T] Il n'existe pas de table fiable "miel/heure par nombre d'abeilles".** Les chiffres publiés se contredisent d'un facteur 10 à 100, car boosts, couleur de ruche, niveaux et macros dominent.

### 3.1 Ce que disent les sources [S-faible]

| Source | Contenu |
|---|---|
| [Blog LDPlayer sur Natro Macro](https://www.ldplayer.net/blog/roblox-bee-swarm-simulator-natro-macro-guide.html) (01/2026) | 20-30 abeilles : 200-500 M/h ; 30-40 : 0,8-1 Md/h ; 40+ : 1,5-2,5 Md/h. Aucune donnée à l'appui, avec macro. |
| [Sondage wiki, miel/h moyen](https://bee-swarm-simulator.fandom.com/f/p/4400000000000731783) (2022, 68 votes) | 0 à 1 Md/h (début à début-milieu) : 31 ; 1,1 à 500 Md/h : 22 ; 0,5-1 T/h : 4 ; 1-100 T/h : 5 ; plus : 3 ; 3 ne jouent pas |
| [Sondage wiki, miel par boost](https://bee-swarm-simulator.fandom.com/f/p/4400000000000747011) (2023, 76 votes) | moins de 10 M : 2 ; 10 M-1 Md : 16 ; 1-100 Md : 26 ; 100 Md-10 T : 25 ; plus de 10 T : 7 |
| [Message wiki](https://bee-swarm-simulator.fandom.com/f/p/4400000000000791354) (04/2025) | ruche avancée en macro : "moins de 30 Md/h", jugé très faible |
| [Message d'adieu](https://bee-swarm-simulator.fandom.com/f/p/4400000000000454710) (2020) | 48 abeilles : prochain emplacement à 800 Md = 30-40 h de jeu intensif, soit environ 20-27 Md/h |

### 3.2 Estimation de travail [E]

Jeu actif, sans macro, sans Robux, ruche non optimisée. Déduite des coûts à payer divisés par les temps connus (section 4). Elle est **bien plus basse que le blog LDPlayer**, qui décrit un jeu macro actuel.

| Étape | Miel/h [E] |
|---|---|
| 1-5 abeilles | 10 k - 80 k |
| 5-10 | 50 k - 400 k |
| 10-15 | 0,3 M - 2 M |
| 15-25 | 2 M - 20 M |
| 25-35 | 20 M - 150 M |
| 35-40 | 0,1 - 1 Md |
| 40-45 | 1 - 8 Md |
| 45-50 | 8 - 50 Md |

Le revenu croît donc d'environ un ordre de grandeur tous les 5 à 10 paliers d'abeilles.

Briques de base [S] : une [Basic Bee](https://bee-swarm-simulator.fandom.com/wiki/Basic_Bee) récolte 10 pollen en 4 s et convertit 80 miel en 4 s ; le Scooper prend 2 pollen sur 2 cases en 0,8 s.

## 4. Temps réel pour atteindre chaque palier

Recherche du 24 décembre 2026. **[C]** : calcul montré, jamais une mesure. Temps de **jeu cumulé**, pas calendaire.

### 4.1 La réponse courte

1. **Les deux, mais pas au même endroit.** Les « 70 jours » viennent de la profondeur de fin de partie. Le début était aussi 2 à 4 fois plus lent que le nôtre à nombre de personnages égal, avant #138.
2. 70 jours affichés au compteur = **1 680 h de jeu cumulées**, AFK et macro comprises. Les deux messages retrouvés avec ce chiffre exact ne disent pas « j'ai fini ».
3. Les 25 premières abeilles prennent **4 à 12 h**, souvent 7 h. C'est **moins de 1 % des 1 680 h** [C].
4. 35 abeilles, dernière porte du jeu : **40 à 100 h**, soit 2 à 6 % [C].
5. Le reste se passe **sans nouvelle porte** : coûts qui explosent, matériaux, niveaux, objets. Les 5 derniers emplacements pèsent 98,8 % du miel de tous les emplacements [C].
6. Ajouter des zones ou des abeilles ne suffirait donc pas : c'est la **pente des coûts** qui fait la durée.
7. Un joueur expert, avec codes et événement, atteint 15 à 20 abeilles en moins de 2 h.
8. **Confiance** : forte sur « les 70 jours ne viennent pas du début » ; moyenne sur le facteur 2 à 4 ; faible sur les temps à 5 et 10 abeilles.

### 4.2 Palier par palier

Remplissage et conversion : **tous calculés** (méthode en 4.5), aucune mesure trouvée avant 40 abeilles. Ils ignorent les jetons, bombes et boosts : le vrai remplissage est plus court.

| Abeilles | Temps de jeu cumulé | Remplir le sac [C] | Convertir [C] | Entre deux achats |
|---:|---|---|---|---|
| 1 | 0 | 24 s (Pouch 200) | 10 s | moins d'une minute à quelques minutes [E] |
| 5 | quelques minutes avec codes [S-faible] ; sans codes [T], 10 à 30 min [E] | 1,2 à 2,3 min (Backpack 3 500) | 32 s | œuf suivant : 3,5 min [C] |
| 10 | 1 à 2 h, avis d'un joueur sans macro [S-faible] | 1,8 min (Canister 10 000) ; 4,1 min (Mega-Jug 25 000) | 32 s ; 74 s | œuf suivant : 13 min [C] |
| 15 | moins de 2 h (expert, codes, événement) ; 2 à 4 h (avis) [S-faible] | 4,8 min (Compressor 50 000) | 83 s | œuf suivant : 46 min [C] |
| 20 | moins de 2 h (alt, événement) ; 21 abeilles en 7 h (équipement d'abord) [S-faible] | [T] | [T] | [T] |
| 25 | **1 h 48 à 12 h, le plus souvent 7 h** [S] | 11,4 min (Port-O-Hive 250 000) | 2,8 min | œuf à 10 M : 2 à 3 h [C] |
| 30 | 8 h, 13 h, 24 h, 72 h [S] | [T] | [T] | 1 à 2,5 h entre gros jalons [S] |
| 35 | **40 à 100 h** [S] | [T] | [T] | « 2 h par emplacement » [S-faible] |
| 40 | 4 à 6 j (39 à 41 abeilles, joueurs efficaces) ; 9 à 14,5 j (autres) [S] | 30 s pour 5,4 M, avec jetons [S-faible] | [T] | 1 à quelques jours de calendrier [S] |
| 47 | 9 j (alt, boosts), 17,5 j, 36 j [S] | quelques secondes à quelques minutes en boost [S-faible] | 1 à 2 min pour 200 M [S-faible] | semaines [S-faible] |
| 50 | **aucune valeur propre** [T] ; voir 4.4 | - | - | 30 à 40 h pour le 49e emplacement [S-faible] |

« j » = jours de compteur (24 h de jeu).

### 4.3 Les 70 jours

**Origine précise du témoignage rapporté : [T].** Trois occurrences voisines :

| Source | Date | Ce qui est dit |
|---|---|---|
| [« mine is 70 days »](https://bee-swarm-simulator.fandom.com/f/p/4400000000000618125) | 04/2021 | badge Playtime, sans état d'avancement. Réponses : 1, 23, 45 jours [S] |
| [« 70 days of playtime »](https://bee-swarm-simulator.fandom.com/f/p/4400000000000687806) | 01/2022 | 4 000 Md de miel au total ; ne dit pas avoir fini [S] |
| [irescuebees](https://irescuebees.com/how-long-does-it-take-to-beat-bee-swarm-simulator.html) | vers 2025 | 45 jours, ou plus de 65 avec macro ; semble recopier un fil Reddit et se contredit d'une page à l'autre [S-faible, extrait seul] |

- **Calendrier ou cumulé ?** Dans les deux fils lus, cumulé. Pour le propos rapporté, on ne peut pas trancher.
- **« Finir »** : aucune définition commune. Les vétérans parlent de l'amulette suprême, des outils à 2 500 Md, du Gummyballer ou des planters. Un joueur à 50 abeilles depuis 08/2024 dit en 02/2026 qu'il lui reste deux objets « pour finir » ([fil](https://bee-swarm-simulator.fandom.com/f/p/4400000000000800834)) [S].
- **Macro et Robux** : non précisés pour les deux « 70 jours ».

**Fourchette des compteurs déclarés [S]**

| Compteur | État | Conditions |
|---|---|---|
| [moins de 9 j](https://bee-swarm-simulator.fandom.com/f/p/4400000000000782345) | second compte très avancé | sans macro ni Robux, aidé par le compte principal et l'événement ; 2 mois réels |
| [16 j](https://bee-swarm-simulator.fandom.com/f/p/4400000000000769538) | amulette suprême | non précisé |
| [34 j](https://bee-swarm-simulator.fandom.com/f/p/4400000000000527811) | presque tous les objets de fin de 2021 | environ 20 h par jour déclarées |
| [environ 50 j](https://bee-swarm-simulator.fandom.com/f/p/4400000000000804400) | fin de partie, plusieurs masques | surtout manuel |
| [129,5 j](https://bee-swarm-simulator.fandom.com/wiki/User:NascerX) | 50 abeilles niveau 20, Tide Popper | 16 300 Robux dépensés |
| [150 j](https://bee-swarm-simulator.fandom.com/f/p/4400000000000790558), [180 j](https://bee-swarm-simulator.fandom.com/f/p/4400000000000756051) | vétérans | le second dit n'avoir jamais utilisé de macro |

Le badge Playtime le plus haut demande **100 jours** ([Badges](https://bee-swarm-simulator.fandom.com/wiki/Badges)) [S] : 70 jours est un chiffre plausible, mais ni un record ni une norme. En calendrier, un guide sans méthode annonce 3 à 6 mois ([ofzen](https://www.ofzenandcomputing.com/bee-swarm-simulator-progression-guide/)) [S-faible].

### 4.4 Temps de jeu par palier

| Abeilles | Temps | Date | Conditions | Source |
|---:|---|---|---|---|
| 5 | « presque aussitôt » | 01/2021 | codes, événement, sans Robux | [Himan](https://bee-swarm-simulator.fandom.com/f/p/4400000000000518714) |
| 10 | 1 à 2 h | 08/2024 | avis, sans macro | [liste](https://bee-swarm-simulator.fandom.com/f/p/4400000000000777953) |
| 15 | moins de 2 h | 01/2021 | même partie que ligne 1 | [Himan](https://bee-swarm-simulator.fandom.com/f/p/4400000000000518714) |
| 15 | 2 à 4 h | 08/2024 | avis, sans macro | [liste](https://bee-swarm-simulator.fandom.com/f/p/4400000000000777953) |
| 20 | moins de 2 h | 01/2023 | course entre amis, bonus Honeyday | [fil](https://bee-swarm-simulator.fandom.com/f/p/4400000000000739526) |
| 25 | 19 min | 03/2024 | exploitation de codes aujourd'hui expirés : **à écarter** | [vidéo](https://www.youtube.com/watch?v=y6eoQIDiY9U) |
| 25 | 1 h | 09/2023 | défi, codes à volonté, sans Robux | [blog](https://bee-swarm-simulator.fandom.com/wiki/User_blog:RandozYT/Bee_Swarm_1_Hour_Challange) |
| 25 | 1 h 48 ; moins de 4 h | 01 et 02/2022 | non-stop | [fil](https://bee-swarm-simulator.fandom.com/f/p/4400000000000693457), [fil](https://bee-swarm-simulator.fandom.com/f/p/4400000000000704915) |
| 25 | **7 h** | 07/2020 | actif, sans Robux (titre et description lus) | [vidéo](https://www.youtube.com/watch?v=jPg7WvosEJA) |
| 25 | **7 h** | 07/2021 | compte neuf ; une réponse : 4 h, une autre : 21 abeilles en 7 h | [fil](https://bee-swarm-simulator.fandom.com/f/p/4400000000000647983) |
| 25 | **7 h** | 07/2026 | boutique du sommet, second compte | [fil](https://bee-swarm-simulator.fandom.com/f/p/4400000000000803832) |
| 25 | « normalement moins de 12 h » ; 33 h | 01/2022 | 33 h = défi sans œufs de base | [fil](https://bee-swarm-simulator.fandom.com/f/p/4400000000000687100) |
| 30 | 8 h ; 13 h ; 24 h ; 72 h | 2021 à 2026 | alt ; alt ; non précisé ; sans aide | [1](https://bee-swarm-simulator.fandom.com/f/p/4400000000000656064), [2](https://bee-swarm-simulator.fandom.com/f/p/4400000000000803832), [3](https://bee-swarm-simulator.fandom.com/f/p/4400000000000682916), [4](https://bee-swarm-simulator.fandom.com/f/p/4400000000000785161) |
| 35 | 40 h ; 50 h | 03/2024 | avec l'équipement du sommet | [fil](https://bee-swarm-simulator.fandom.com/f/p/4400000000000767910) |
| 35 | 48 h 40 | 06/2025 | compte neuf | [fil](https://bee-swarm-simulator.fandom.com/f/p/4400000000000792496) |
| 35 | 96 h ; 99 h | 2022, 2023 | 99 h : 1 h d'AFK, 800 Robux | [fil](https://bee-swarm-simulator.fandom.com/f/p/4400000000000723782), [fil](https://bee-swarm-simulator.fandom.com/f/p/4400000000000742942) |
| 39 à 41 | 4 j ; 5 j ; 5 j 21 h | 2023, 2024, 2026 | joueurs efficaces | [1](https://bee-swarm-simulator.fandom.com/f/p/4400000000000753426), [2](https://bee-swarm-simulator.fandom.com/f/p/4400000000000777795), [3](https://bee-swarm-simulator.fandom.com/f/p/4400000000000802636) |
| 40 | 9 j ; 14,5 j | 01/2023 | presque pas d'AFK ; 1 200 et 6 000 Robux | [fil](https://bee-swarm-simulator.fandom.com/f/p/4400000000000742942) |
| 47 | 8 j 21 h | 12/2026 | second compte, gros boosts | [journal](https://bee-swarm-simulator.fandom.com/wiki/User_blog:Noobi_IOIIO/ALT_GAMING) |
| 47 | 17,5 j | 01/2023 | 1 j d'AFK, 12 210 Robux | [fil](https://bee-swarm-simulator.fandom.com/f/p/4400000000000742942) |
| 47 | 36 j | 02/2021 | fin d'événement | [fil](https://bee-swarm-simulator.fandom.com/f/p/4400000000000580734) |
| 50 | « 3-4 jours passés en macro » | 12/2022 | ambigu : probablement la dernière ligne droite, pas le total | [fil](https://bee-swarm-simulator.fandom.com/f/p/4400000000000734985) |

Repère de calendrier : la « première mondiale » à 50 emplacements est annoncée le 22/04/2019, 13 mois après la sortie ([vidéo](https://www.youtube.com/watch?v=P-lEXw8z8dk)) [S-faible, titre].

### 4.5 Remplir puis vider son sac

**Aucune mesure publiée avant 40 abeilles [T].** Calcul [C] :

- Remplissage = `capacité / (débit outil x taille moyenne des fleurs + abeilles x 3 pollen/s x (1 + 5 % par niveau))`.
- Conversion = `capacité / (abeilles x 20 miel/s x (1 + 10 % par niveau) x (1 + bonus du sac))`.
- Débits, sacs et bonus : `bss-mecaniques.md` 1.5, 1.6 et 3.1. **Hypothèses à moi [E]** : 3 pollen/s par abeille (entre Basic 2,5 et Rare 3,3), niveau 2 à 5 abeilles, 3 à 10, 4 à 15, 6 à 25, fleurs moyennes x1,1 à x2,5.

| Cas | Pollen/s | Remplir | Convertir | Part du cycle passée à convertir |
|---|---:|---:|---:|---:|
| 1 abeille, Pouch, Scooper | 8,5 | 24 s | 10 s | 30 % |
| 5, Backpack, Rake | 25 | 2,3 min | 32 s | 19 % |
| 5, Backpack, Magnet | 50 | 71 s | 32 s | 31 % |
| 10, Canister, Vacuum | 95 | 1,8 min | 32 s | 23 % |
| 10, Mega-Jug, Vacuum | 101 | 4,1 min | 74 s | 23 % |
| 15, Compressor, Pulsar | 174 | 4,8 min | 83 s | 22 % |
| 25, Port-O-Hive, Honey Dipper | 366 | 11,4 min | 2,8 min | 20 % |

Avec des abeilles deux fois meilleures à la ruche, les conversions sont divisées par deux : 10 à 18 % du cycle.

**Limite du calcul** : 25 abeilles en 7 h supposent environ 800 miel/s en moyenne (20 M / 7 h), soit plus que les 366 pollen/s calculés à l'arrivée. Jetons, quêtes, météores et codes font donc au moins la moitié du revenu. Le remplissage réel est sans doute 2 à 3 fois plus court [E].

Repères réels, tous tardifs [S-faible] : 5,4 M en 30 s à 40 abeilles en ramassant les jetons ([fil](https://bee-swarm-simulator.fandom.com/f/p/4400000000000634021)) ; 20 M en 5 min ([fil](https://bee-swarm-simulator.fandom.com/f/p/4400000000000085405)) ; 1 à 2 min pour convertir 200 M ([fil](https://bee-swarm-simulator.fandom.com/f/p/4400000000000777382)). Un guide conseille de changer de sac s'il se remplit en **moins de 60 s** ([guide](https://www.bee-swarm-simulator.wiki/guide/bee-swarm-simulator-tips)) [S-faible].

### 4.6 Pollen vers miel

**Oui, 1 pour 1 au départ** : la statistique « Honey Per Pollen » commence à 100 % ([wiki](https://bee-swarm-simulator.fandom.com/wiki/Honey_Per_Pollen)) [S]. Elle monte peu et tard :

- badge Goo +2 à 10 %, amulette de lune +2 à 8 %, abeille Gummy gifted +5 %, Wealth Clock jusqu'à x1,05, cinq nectars jusqu'à x1,05 chacun ;
- maximum théorique hors événement : environ **184 %** ;
- à la ruche seulement, « Honey at Hive » s'y multiplie : badge Dandelion +3 à 15 %, Balloon Blessing jusqu'à x2,5.

Dans une partie ordinaire, le taux reste donc proche de 1 jusqu'à 25 abeilles au moins [C]. **La croissance vient du pollen récolté, pas du taux.**

### 4.7 Le poids des quêtes

Aucune mesure de la part des quêtes [T]. Calculs à partir des récompenses du wiki :

| Chaîne Black Bear | Pollen demandé | Miel versé | Miel par pollen | Part des gains si tout le pollen sert la quête |
|---|---:|---:|---:|---:|
| Œuf d'argent | 5 450 | 3 500 | 0,64 | 39 % |
| Œuf d'or | 146 000 | 97 800 | 0,67 | 40 % |
| Œuf de diamant | 7,88 M | 5,08 M | 0,65 | 39 % |

Sources : [Black Bear](https://bee-swarm-simulator.fandom.com/wiki/Black_Bear), [Mother Bear](https://bee-swarm-simulator.fandom.com/wiki/Mother_Bear).

**Jusqu'à 25 abeilles [C]** : ces trois chaînes versent 5,2 M, et les 12 premières quêtes de Mother Bear 4,4 M, soit 9,6 M. Les dépenses vont de 20 à 30 M : 19 à 21 œufs achetés (9 à 21 M), sacs 2,1 M, outils 2,8 M, accessoires en plus. **Les quêtes pèsent donc environ 30 à 50 % du miel**, sans compter les œufs offerts. Hypothèse : ces chaînes finissent vers 25 abeilles, ce que confirme la partie de 2020 (« diamond and star egg to drop very soon »).

**Qui les ignore ?** Aucun témoignage direct [T]. Il perd ce tiers de miel, et les œufs d'argent, d'or, de diamant et étoilé. Un joueur dit avoir vite conclu que les quêtes étaient « the best way to get honey » ([fil](https://bee-swarm-simulator.fandom.com/f/p/4400000000000715499)) [S-faible].

### 4.8 Temps entre deux achats

| Moment | Écart | Marquage |
|---|---|---|
| 5 abeilles, œuf à 10 313 | 3,5 min | [C] |
| 10 abeilles, œuf à 80 506 | 13 min | [C] |
| 15 abeilles, œuf à 612 527 | 46 min | [C] |
| 24 abeilles, œuf à 10 M, à 1 000 miel/s | 2 h 47 | [C] |
| Sommet, jalons à 7 h, 8,5 h, 11 h, 12,5 h, 13 h, 13,5 h | 0,5 à 2,5 h | [S] [fil](https://bee-swarm-simulator.fandom.com/f/p/4400000000000803832) |
| 35 abeilles | 2 h par emplacement | [S-faible] [fil](https://bee-swarm-simulator.fandom.com/f/p/4400000000000715935) |
| 48 abeilles, emplacement à 800 Md | 30 à 40 h | [S-faible] [fil](https://bee-swarm-simulator.fandom.com/f/p/4400000000000454710) |

Les écarts calculés ignorent quêtes et jetons : les vrais sont sans doute 2 à 3 fois plus courts [E]. **L'écart grandit régulièrement**, de x3 à x4 tous les 5 paliers au début. Il se stabilise à quelques heures de 25 à 35 abeilles, où les emplacements prennent le relais des œufs plafonnés à 10 M, puis repart fortement après 43. Entre-temps, sacs, outils et accessoires s'intercalent : il y a presque toujours un achat plus proche que l'œuf.

### 4.9 Le rythme a-t-il changé depuis 2018 ?

**Oui, nettement plus rapide qu'en 2018 ; à peu près stable depuis 2020 pour un joueur efficace.**

- Deux vétérans disent qu'atteindre 25 abeilles prenait longtemps en 2018 et que la progression était lente ; un troisième parle de débuts « a lot slower » ([fil 2023](https://bee-swarm-simulator.fandom.com/f/p/4400000000000742496)) [S].
- 25 abeilles en 7 h : trois fois la même valeur en 2020, 2021 et 2026 [S].
- Les codes sans boost donnent environ 15 000 miel et 35 tickets au départ ([guide 2023](https://bee-swarm-simulator.fandom.com/wiki/User_blog:FilostrayaEdits/Step_by_Step_Tutorial_on_how_to_master_Bee_Swarm_Simulator)) [S] : c'est le prix cumulé des quatre premiers œufs (14 458) [C]. D'où les 5 abeilles « presque aussitôt ».
- Événements : Beesmas (miel doublé selon un guide de 12/2026, [S-faible]) et les journées Honeyday accélèrent fortement. Plusieurs temps rapides ci-dessus en profitent.
- Les coûts du début dans notre doc restent valables ; ce sont ses **temps** qui étaient estimés.

## 5. Déroulé d'un nouveau joueur

Le contenu débloqué est sourcé ; **le minutage est une estimation [E]**. Sources : [Tutorial](https://bee-swarm-simulator.fandom.com/wiki/Tutorial), [Black Bear](https://bee-swarm-simulator.fandom.com/wiki/Black_Bear), [guide débutant ObbyDesk](https://www.obbydesk.com/blog/bee-swarm-simulator-beginner-guide), [blog guide 0 à fin de partie](https://bee-swarm-simulator.fandom.com/wiki/User_blog:Notsimulator19381/From_0_honey_to_the_top_100_honeymakers,_the_TRUE_ULTIMATE_guide_to_BSS!).

### 5.1 Les 10 premières minutes

| Moment [E] | Événement | Gain |
|---|---|---|
| 0-1 min | Tutoriel, réclamer une ruche (6 par serveur), poser l'œuf gratuit | 1re abeille, Scooper, Pouch (200) |
| 1-2 min | Première récolte ; sac plein en environ 30-60 s ; "Make Honey" | premier miel, boucle complète |
| 2-4 min | Quêtes Black Bear 1 et 2 (100 puis 250 pollen) | 200 puis 400 miel |
| 3-6 min | Mother Bear : monter une abeille au niveau 2 avec une friandise | 250 miel, 3 friandises, 1 ticket |
| 4-8 min | Premiers achats : Jar 650, Rake 800 | premier saut visible |
| 6-10 min | Black Bear 3 à 5 (500, 600, 1 000 pollen), 1er œuf acheté (1 000) | 2e abeille |

Les codes ([Codes](https://bee-swarm-simulator.fandom.com/wiki/Codes)) donnent environ 20 000 miel et des tickets à qui les saisit (groupe requis) : cela court-circuite une grande partie de ces 10 minutes. Ne pas calibrer dessus.

### 5.2 La première heure

| Moment [E] | Déblocage |
|---|---|
| 10-20 min | Fin de la chaîne Black Bear "Silver Egg" (6 quêtes, 5 450 pollen au total, 3 500 miel + 1 œuf d'argent) [S pour les volumes] |
| 15-30 min | 5 abeilles : première porte, fraises, premiers monstres (réapparition 5 min pour coccinelle et scarabée [S]), Panda Bear |
| 20-45 min | Backpack 5 500, Clippers 2 200 puis Magnet 5 500 ; quêtes Panda (tuer 1, puis 2 monstres, etc.) |
| 40-60 min | 7-10 abeilles ; Canister 22 000 ; début de la chaîne "Gold Egg" (9 quêtes, 146 000 pollen) |

### 5.3 Les 10 premières heures

| Moment [E] | Déblocage |
|---|---|
| 1-2 h | 10 abeilles : Pro Shop, Science Bear (16 quêtes puis traducteur), Brown Bear (quêtes infinies horaires) |
| 2-4 h | 15 abeilles : champs supérieurs, Polar Bear ; Mega-Jug, Compressor, Super-Scooper ; Memory Match (2 h) |
| 3-6 h | Œuf d'or (fin de la 2e chaîne), premières abeilles rares et épiques, gelée royale ; chaîne "Diamond Egg" (20 quêtes, 7,9 M pollen) |
| 5-9 h | 20 abeilles : Ant Challenge ; Elite Barrel, Port-O-Hive, gardes à 300 k, Parachute |
| 4-12 h | 25 abeilles : sommet, emplacements de ruche, Glider ; premier vrai mur (3 M puis x2,6) |

## 6. Chaînes de quêtes

Comptes relevés sur les pages wiki des ours. Volumes de pollen et miel : sommes calculées sur les lignes "Collect N" (approximatives).

### 6.1 Black Bear (la colonne vertébrale du début) [S]

| Chaîne | Quêtes | Pollen total | Ratio | Miel versé | Récompense finale |
|---|---:|---:|---:|---:|---|
| Silver Egg | 6 | 5 450 | - | 3 500 | œuf d'argent |
| Gold Egg | 9 | 146 000 | x27 | 98 k | œuf d'or |
| Diamond Egg | 20 | 7,9 M | x54 | 5,1 M | œuf de diamant |
| Star Jelly | 20 | 244 M | x31 | 40 M | gelée étoilée |
| Mythic Egg | 20 | 10 Md | x41 | 2,3 Md | œuf mythique |
| Répétables | infinies | 250-500 M par quête | - | 100 M par quête | tickets, matériaux |

Le miel de quête vaut grosso modo 0,2 à 0,7 fois le pollen demandé : un accélérateur net, surtout au début.

### 6.2 Autres donneurs [S]

| Donneur | Accès | Nombre | Nature |
|---|---|---|---|
| Mother Bear | départ | 14 | nourrir et monter les abeilles |
| Panda Bear | 5 abeilles | environ 28 (8 + 4 + 15 + 1) | monstres |
| Science Bear | 10 | 16 + environ 15 (traducteur) + série Drive | découverte, badges, récolte ; bonus permanent de conversion |
| Brown Bear | champ de trèfles | infinies, 41 modèles, 1 h entre deux | volume croissant avec le nombre fait (puissance 4 jusqu'à 1 000 quêtes, puis 2) |
| Polar Bear | 15+ | infinies, une vingtaine de modèles | monstres + champs ; bonus permanent d'énergie par quête |
| Spirit Bear | 35 | 30 | très lourdes (dès la 1re : dizaines de millions de pollen), pétales spirituels |
| Riley et Bucko (abeilles) | HQ + traducteur | répétables, paliers 50 à 1 000 | verrouillent les outils à 2 500 Md |

Sources : [Quests](https://bee-swarm-simulator.fandom.com/wiki/Quests), [Brown Bear](https://bee-swarm-simulator.fandom.com/wiki/Brown_Bear), [Panda Bear](https://bee-swarm-simulator.fandom.com/wiki/Panda_Bear), [Science Bear](https://bee-swarm-simulator.fandom.com/wiki/Science_Bear), [Polar Bear](https://bee-swarm-simulator.fandom.com/wiki/Polar_Bear), [Spirit Bear](https://bee-swarm-simulator.fandom.com/wiki/Spirit_Bear).

## 7. Boucles de retour et cooldowns [S]

| Cooldown | Activité |
|---|---|
| 5 min | monstres de base (coccinelle, scarabée) |
| 30 min | Commando Chick |
| 45 min | boosts de champ (effet 15 min) |
| 1 h | distributeurs de miel et de friandises, Wealth Clock (bonus empilable, remis à zéro après 15 min d'absence), Wind Shrine, quêtes Brown Bear, Mondo Chick (heure pile) ; planter en papier : environ 1 h de jeu |
| 2 h / 4 h / 8 h | Memory Match normal / Mega / Night et Extreme |
| 4 h | distributeurs de fraises et de myrtilles ; planters intermédiaires |
| 6 h | Samovar |
| 22 h | distributeurs de colle et de gelée royale gratuite |
| 24 h | King Beetle |
| 36 h | Coconut Crab, Stick Bug |
| 48 h | Tunnel Bear |
| 96 h | Stump Snail |

Sources : [Dispensers](https://bee-swarm-simulator.fandom.com/wiki/Dispensers), [Memory Match](https://bee-swarm-simulator.fandom.com/wiki/Memory_Match), [Wealth Clock](https://bee-swarm-simulator.fandom.com/wiki/Wealth_Clock), [Wind Shrine](https://bee-swarm-simulator.fandom.com/wiki/Wind_Shrine), [Stump Snail](https://bee-swarm-simulator.fandom.com/wiki/Stump_Snail), [Coconut Crab](https://bee-swarm-simulator.fandom.com/wiki/Coconut_Crab). Les pages de certains boss indiquent des durées réduites avec une abeille particulière.

**[T]** Pas de boucle hebdomadaire formelle ni de série de connexions trouvée. Le rythme long vient des boss à 1-4 jours, des classements quotidiens et des événements saisonniers (Beesmas).

## 8. Où les joueurs décrochent [S-faible]

Témoignages du wiki, peu nombreux et biaisés vers les vétérans.

| Point | Détail | Source |
|---|---|---|
| Dès le milieu de partie | "trop de grind pour un joueur gratuit" (un joueur s'arrête au 30e emplacement) | [fil 2022](https://bee-swarm-simulator.fandom.com/f/p/4400000000000722493) |
| Derniers emplacements | 800 Md = 30-40 h d'effort ; AFK moins rentable, mises à jour rares, plus grand-chose à faire | [fil 2020](https://bee-swarm-simulator.fandom.com/f/p/4400000000000454710) |
| Fin de partie | vie scolaire, événements jugés faibles, dépendance à l'AFK et aux macros | [fil 2023](https://bee-swarm-simulator.fandom.com/f/p/4400000000000756237) |

Zones à risque déduites [E] : (a) la 1re demi-heure si le sac à 200 et les allers-retours lassent avant le Backpack ; (b) le passage à 25 abeilles, où le coût suivant change brutalement de nature (œufs à 10 M puis emplacements à x2,6 et matériaux) ; (c) après 35, plus aucune nouvelle zone ; (d) après 43, le ratio dépasse 2 à chaque achat.

**[T]** Aucune donnée d'entonnoir ni de rétention propre à Bee Swarm Simulator.

## 9. Repères Roblox

### 9.1 Benchmarks par expérience [S]

[GameAnalytics Benchmarks Hub](https://www.gameanalytics.com/benchmarks-hub), août 2025 à juillet 2026, 538 expériences de plus d'1 M de MAU (barre haute), **tous genres confondus**.

| Métrique | P25 | P50 | P75 | P90 | P95 |
|---|---:|---:|---:|---:|---:|
| D1 | 8,4 % | 10,3 % | 12,9 % | 15,9 % | 18,0 % |
| D7 | 1,0 % | 1,5 % | 2,5 % | 3,9 % | 5,3 % |
| D30 | 0,3 % | 0,5 % | 0,9 % | 2,0 % | 3,0 % |
| Session (min) | 7,3 | 9,8 | 12,0 | 14,7 | 16,6 |

[Rapport Roblox 2025](https://www.gameanalytics.com/reports/2025-roblox-report), rétention médiane selon la durée de session :

| Session | D1 P50 | D1 P90 | D7 P50 | D7 P90 |
|---|---:|---:|---:|---:|
| 7-12 min | 7,9 % | 11,6 % | 0,9 % | 2,0 % |
| 13-18 min | 10,2 % | 15,0 % | 1,2 % | 2,7 % |
| 19-24 min | 11,5 % | 18,2 % | 1,6 % | 5,2 % |
| 25+ min | 10,8 % | 18,9 % | 1,8 % | 5,9 % |

**[T]** Pas de benchmark public propre aux simulateurs ou incrémentaux. Le tableau de bord Creator Hub compare à des jeux similaires une fois le jeu assez fréquenté.

Bee Swarm lui-même : session moyenne d'environ 23-25 min ([Rolimons](https://www.rolimons.com/game/1537690962), estimation tierce, lue via un extrait de recherche).

### 9.2 Ce que dit le Creator Hub [S]

[Rétention](https://create.roblox.com/docs/production/analytics/retention) (page mise à jour le 18/12/2026), [Analytics](https://create.roblox.com/docs/production/analytics), [événements d'économie](https://create.roblox.com/docs/production/analytics/economy-events).

- **D1** : boucle de base claire, première expérience, performances. Le joueur doit atteindre le plaisir idéalement en **5 minutes ou moins** ; tutoriel court, récompense après la première boucle, aperçu de la progression future.
- **D7** : objectifs courts et longs, variété, difficulté équilibrée ; mesurer la répartition des joueurs par niveau et le temps passé à chaque niveau.
- **D30** : petites mises à jour toutes les 2 à 4 semaines, grosses tous les 2 à 3 mois, fonctions sociales.
- **Économie** : instrumenter les sources et les puits ; un solde net qui gonfle signale un manque de puits.

## 10. Ce que nous en avons retenu

Choix de conception, pas des faits sur Bee Swarm. Mesures : `docs/design/equilibrage.md`.

| | Bee Swarm | Notre cible (#138) |
|---|---|---|
| Portes | 5, 10 et 15 abeilles : 10 à 30 min [E], 1 à 2 h, 2 à 4 h [S-faible] | 4, 8, 11 et 14 personnages : 8, 25 à 35, 65 à 80 et environ 120 min |
| Écart entre deux portes | grandit à chaque fois | grandit à chaque fois : c'est ce qui manquait le plus |
| Remplir le sac | 1,8 min (10 000), 4,1 min (25 000) [C] | 18 000 en 2 min à 2 min 30 |
| Convertir | 10 à 30 % du cycle [C] | 7 à 8 % : moins d'attente, assumé |
| Quêtes | 30 à 50 % du miel jusqu'à 25 abeilles [C] | 25 à 35 %, sans être obligatoires |
| Taux de conversion | proche de 1 [C] | 1 encre = 1 pièce |

La durée totale de Bee Swarm vient de la pente des coûts après la dernière porte, pas du nombre de zones : aucun réglage du début ne la donnera.

## 11. Ce qui reste introuvable

- La source exacte des « 70 jours pour finir » et la définition de « finir ».
- Le miel par heure réel à chaque palier, et le coût des matériaux en heures de récolte.
- Un temps total propre pour 50 abeilles, sans macro ni Robux.
- Des temps mesurés, sans codes ni événement, pour 5 et 10 abeilles. Aucune course référencée sur speedrun.com.
- Toute mesure de remplissage ou de conversion entre 1 et 25 abeilles.
- La part réelle des quêtes dans le miel, et le parcours d'un joueur qui les ignore.
- Le temps d'un vrai débutant : presque tous les témoins connaissent déjà le jeu.

**Sources non lues** : Reddit (bloqué, archives publiques en panne) ; transcriptions et images des vidéos YouTube (seuls titres, descriptions et chapitres lus) ; irescuebees, ggwtb, earnaldo, sharecouponcode, newgame et NamuWiki (bloqués ou en erreur, vus au mieux par extrait) ; images jointes aux messages du forum.

**Pour combler** : jouer un compte neuf 2 h sans codes, en notant l'heure de chaque œuf, trois remplissages et trois conversions à 1, 5 et 10 abeilles. Cela remplacerait l'essentiel des [C] et [E] ci-dessus.
