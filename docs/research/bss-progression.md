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

Temps de **jeu cumulé**, pas calendaire.

| Abeilles | Estimation [E] | Ancrage disponible |
|---:|---|---|
| 5 | 15 - 40 min | [T] |
| 10 | 1 - 2 h | [T] |
| 15 | 2 - 4 h | [T] |
| 25 | 7 - 15 h | [Vidéo "25 Bees - 7 Hours, NO ROBUX"](https://www.youtube.com/watch?v=jPg7WvosEJA) [S-faible : titre seul lu, environ 2020] |
| 35 | 30 - 100 h | [Fil wiki](https://bee-swarm-simulator.fandom.com/f/p/4400000000000723782) : "4 days when I reached 35 bees" [S-faible : extrait de recherche, probablement du temps de jeu, peut-être un second compte] |
| 40 | 80 - 200 h | [T] |
| 50 | 300 - 1 000 h | [Fil "progression timeline"](https://bee-swarm-simulator.fandom.com/f/p/4400000000000800834) : un joueur de juillet 2020 à août 2024 pour le 50e [S-faible : extrait de recherche] |

Autres repères :

- [Guide Of Zen and Computing](https://www.ofzenandcomputing.com/bee-swarm-simulator-progression-guide/) : fin de partie (50 abeilles) en 3-6 mois pour un joueur assidu, 6-12 mois en occasionnel [S-faible, sans méthode].
- [Sondage "début à milieu de partie"](https://bee-swarm-simulator.fandom.com/f/p/4400000000000723782) (2022, 78 votes) : moins d'un mois 29 ; "2 à 4" 21 ; "5 à 8" 11 ; "9+" 9 ; autre 8. L'unité des options 2 à 9 n'est pas écrite (mois, vraisemblablement) et "milieu de partie" n'est pas défini [S-faible].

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
| 7-15 h | 25 abeilles : sommet, emplacements de ruche, Glider ; premier vrai mur (3 M puis x2,6) |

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

## 10. Propositions de calibrage [E]

Ce sont des choix de conception proposés, pas des faits sur Bee Swarm.

| Jalon | Cible proposée |
|---|---|
| Première boucle récolte-conversion | moins de 90 s |
| Premier achat | moins de 4 min |
| Deuxième "abeille" | moins de 5 min (plus rapide que Bee Swarm) |
| Première porte | 10-15 min |
| Deuxième porte | 30-45 min, soit avant la fin d'une 2e ou 3e session de 12 min |
| Premier vrai mur | vers 6-10 h, avec au moins trois sources parallèles (quêtes, boss, cooldowns) |
| Ratio de coût des emplacements | 1,35 à 1,6 en régime ; ne dépasser 2 qu'en fin de partie assumée |

## 11. Trous à combler

1. Miel/heure réel par palier : enregistrer des rapports horaires de macro ou jouer un compte neuf.
2. Temps réels pour 5, 10, 15, 40 abeilles : chronométrer un compte neuf sans codes, ou relever des vidéos horodatées.
3. Minutage des 10 premières heures : entièrement estimé ici.
4. Coûts de matériaux convertis en heures de récolte : non évalués.
5. Retours Reddit et DevForum : non obtenus.
