# Bee Swarm Simulator : outils et équipement

Recherche du 22 décembre 2026, complément de [bss-mecaniques.md](bss-mecaniques.md) (sections 1.5 à 1.7 et 4). But : comprendre ce que chaque objet change dans la façon de jouer, pour un jeu **original**. Noms, visuels, textes et tables appartiennent à Onett : ne pas les reprendre.

| Marque | Sens |
|---|---|
| **[W]** | Relevé sur le wiki Fandom (wikitexte et CSS via l'API MediaWiki). Marque par défaut des tableaux. |
| **[D]** | Déduit ou calculé par moi. |
| **[S]** | Source secondaire fragile (forum, résumé de recherche). |
| **[M]** | Connaissance générale, non vérifiée. |
| **[NV]** | Cherché, non trouvé ou non vérifiable. |

Rien n'a été testé en jeu. Les formes viennent des grilles que le wiki dessine pour chaque outil : c'est un dessin de joueurs, pas la zone de collision du jeu.

## 0. À retenir

- Emplacements : outil, sac, chapeau ou masque, ceinture, bottes, épaulière gauche, épaulière droite, planeur ou parachute, amulettes. Le sprinkler est un objet posé. **Il n'y a ni gants ni ailes** (aucune catégorie de ce nom sur le wiki).
- Un outil a quatre réglages : forme, nombre de cases, pollen par case, cadence. Les derniers ajoutent un coup spécial tous les N et un multiplicateur de couleur.
- L'équipement porté ne s'active presque jamais à la main : ses capacités sont des passifs déclenchés par un compteur de tokens ramassés. Il change donc **quels tokens on court chercher**.

## 1. Où et à quelle condition

| Boutique | Accès | Contenu |
|---|---|---|
| Noob Shop | départ | Scooper à Vacuum, Pouch à Canister, Helmet, Belt Pocket, Basic Boots |
| Pro Shop | porte des 10 abeilles | Super-Scooper à Honey Dipper, Mega-Jug à Port-O-Hive, Propeller Hat, 4 épaulières, Belt Bag, Hiking Boots, parachute |
| Mountain Top Shop | porte des 25 abeilles | Golden Rake, Spark Staff, Porcelain Dipper, Porcelain Port-O-Hive, Beekeeper's Mask et Boots, Mondo Belt Bag, planeur |
| Red HQ / Blue HQ | 4 types d'abeilles de la couleur découverts (zone des 15 abeilles) | outils, sacs, masques et épaulières de couleur. Tide Popper et Dark Scythe : 250 quêtes de Gifted Bucko / Riley Bee (traducteur requis) |
| Badge Bearer's Guild | 15 badges ; salle intérieure : 1 badge Ace | sprinklers ; Honey Mask, Honeycomb Belt, Cobalt et Crimson Guard |
| Petal Shop | porte des 35 abeilles | Petal Wand, Petal Belt |
| Coconut Cave | porte des 35 abeilles **et** Coconut Crab vaincu | Coconut Canister, Belt, Clogs |
| Gummy Bear's Lair | badge de goo | Gummyballer, Gummy Mask, Gummy Boots |
| Parcours d'obstacles | parcours « lave » / « nuages » | Demon Mask / Diamond Mask |
| Boutique du Hub Field | accès au Hub ; seuil exact **[NV]** | Sticker-Seeker |

## 2. Outils de collecte

### 2.1 Chiffres

« Coup » = pollen de base sur une fleur simple. « Cases/s » = surface balayée. « /s » = coup x cases / cadence, fleurs simples sans bonus **[D]**. « Coups » = coups pour vider une fleur simple (stock 30) **[D]** ; une double (stock 45, coup x2) et une triple (stock 60, coup x3) demandent moins de coups.

| Outil | Prix (miel + matériaux) | Coup | Cases | Forme | Cadence | Cases/s | /s | Coups |
|---|---|---|---|---|---|---|---|---|
| Scooper | 0 | 2 | 2 | ligne | 0,8 s | 2,5 | 5 | 15 |
| Rake | 800 | 2 | 3 | ligne | 0,7 s | 4,3 | 8,6 | 15 |
| Clippers | 2 200 | 9 | 1 | case | 0,6 s | 1,7 | 15 | 4 |
| Magnet | 5 500 | 2 | 9 | carré | 0,8 s | 11 | 22,5 | 15 |
| Vacuum | 14 000 | 2 | 13 | carré + pointes | 0,8 s | 16 | 32,5 | 15 |
| Super-Scooper | 40 000 | 4 | 5 | ligne | 0,5 s | 10 | 40 | 8 |
| Pulsar | 125 000 | 2 | 29 | losange | 1 s | 29 | 58 | 15 |
| Electro-Magnet | 300 000 | 4 | 9 | carré | 0,5 s | 18 | 72 | 8 |
| Scissors | 850 000 | tout | 1 | case | 0,5 s | 2 | 60 à 180 | 1 |
| Honey Dipper | 1,5 M | 2 | 49 | disque | 0,9 s | 54 | 109 | 15 |
| Bubble Wand | 3,5 M | 6 (bleu 12) | 16 | anneau | 0,8 s | 20 | 120 ; bleu 240 | 5 |
| Scythe | 3,5 M | 7 (rouge 14) | 7 | longue ligne | 0,47 s | 15 | 104 ; rouge 209 | 5 |
| Sticker-Seeker | 7 M + 1 Glue, 1 Oil, 5 Soft Wax, 5 Neonberry, 10 Micro-Converter | 10 | 13 | losange devant | 1 s | 13 | 130 | 3 |
| Golden Rake | 20 M | 7 | 16 (48 au 5e coup) | 4 peignes | 0,75 s | 30 | 209 en moyenne | 5 |
| Spark Staff | 60 M | tout, +20 % | 3 les plus pleines, portée 81 | ciblage | 0,5 s (0,6 en boutique) | 6 | 216 à 648 | 1 |
| Porcelain Dipper | 150 M | 3 (blanc 4,5) | 49 | disque | 0,7 s | 70 | 210 ; blanc 315 | 10 |
| Petal Wand | 1,5 Md + 1 Spirit Petal, 10 Star Jelly, 25 Glitter, 75 Enzymes | 6 x2 = 12 | 37 | fleur | 0,7 s | 53 | 634 | 3 |
| Tide Popper | 2,5 T + 1 500 Blue Extract, 150 Stinger, 150 Tropical Drink, 75 Swirled Wax, 50 Super Smoothie, 3 Comforting Vial | 5 (blanc x1,2, bleu x2,5) | 22 (grille : 19) | pointe | 1 s, accélérable | 22 | 110 ; bleu 275 | 6 |
| Dark Scythe | 2,5 T + 1 500 Red Extract, 150 Stinger, 100 Hard Wax, 50 Caustic Wax, 50 Super Smoothie, 3 Invigorating Vial | 13 | 30 à 36 | croissant | 0,5 s | 67 | 871 | 3 |
| Gummyballer | 10 T + 1 500 Glue, 2 000 Gumdrops, 50 Caustic Wax, 50 Super Smoothie, 5 Turpentine, 3 Satisfying Vial | 9 x2,5 = 22,5 | 29 | losange devant | 1 s | 29 | 652 | 2 |

Écarts avec le wiki et avec bss-mecaniques.md **[D]** :

- Scythe 139 /s et Bubble Wand 160 /s sont des moyennes des trois couleurs ; sur fleur sans bonus, 104 et 120.
- Golden Rake : le wiki annonce 239 /s avec le coup chargé ; ses propres chiffres donnent (4 x 112 + 336) / 5 / 0,75 = 209.
- Pour Tide, Dark et Gummyballer, le wiki signale que le pollen ramassé vient d'un datamining du 19 décembre 2024.

### 2.2 Formes

Haut = devant le joueur. `#` = case touchée, `@` = case du joueur (formes centrées). Pour les formes orientées, la position exacte du joueur n'est pas indiquée par la source.

```
Scooper (2)   Rake (3)   Super-Scooper (5) [D]   Scythe (7)   Clippers / Scissors (1)
    #            #               #                   #                 #
    #            #               #                   #
                 #               #                   #
                                 #                   #
                                 #                   #
                                                     #
                                                     #

Magnet / Electro (9)   Vacuum (13)      Pulsar (29)        Honey / Porcelain Dipper (49)
      # # #                  #                #                        #
      # @ #                # # #          # # # # #                  # # #
      # # #              # # @ # #        # # # # #                # # # # #
                           # # #        # # # @ # # #              # # # # #
                             #            # # # # #              # # # @ # # #
                                          # # # # #                # # # # #
                                              #                    # # # # #
                                                                     # # #
                                                                       #

Bubble Wand (16)       Golden Rake (16 ; chargé 48)     Sticker-Seeker (13)     Tide Popper (19)
      # # #                # . # . # . #                       #                       #
    #       #              # . # . # . #                     # # #                     #
  #           #            # . # . # . #                   # # # # #                 # # #
  #     @     #            # . # . # . #                     # # #                   # # #
  #           #            (chargé : 12 de long)               #                     # # #
    #       #                                                                        # # #
      # # #                                                                        # # # # #

Petal Wand (37)              Gummyballer (29)       Dark Scythe (35 dessinées)
          #                         #                     # # # # #
        # # #                   # # # # #             # # # # # # # # #
        # # #                   # # # # #           # # # # # # # # # #
          #                   # # # # # # #         # # # # # # # #
  # #     #     # #             # # # # #           #         # #
# # # # # @ # # # # #           # # # # #
  # #     #     # #                 #
          #
        # # #                Spark Staff : disque de portée 81 cases (11 x 11),
        # # #                dans lequel seules les 3 fleurs les plus pleines sont vidées.
          #
```

Surfaces de référence : un champ compte 380 à 760 cases.

### 2.3 Capacités actives et bonus

| Outil | Capacité | Condition |
|---|---|---|
| Golden Rake | coup chargé : 4 peignes de 12 cases | 1 coup sur 5 |
| Porcelain Dipper | pilier de lumière sur 29 cases (carré 5x5 et 4 cases à 3 de distance) ; blanc x1,5 | 1 coup sur 10 |
| Bubble Wand | pose une bulle quelque part dans le champ ; bleu x2 | 1 coup sur 10 |
| Scythe | pose une flamme ; rouge x2 ; peut blesser les mobs par la flamme | 1 coup sur 20 |
| Spark Staff | fonctionne en plein saut ; pas de capacité | |
| Petal Wand | shuriken : chaque abeille touchée convertit sur place 10 000 pollen + 6 % de sa conversion (+6 % par pile de boost de champ) | 1 coup sur 3 |
| Tide Popper | vague qui ramasse, crève les bulles et convertit au contact d'une abeille. Bulles crevées : « Tide Power » (vitesse de frappe), à 500 piles « Tidal Surge » 10 s (x2,5 puis x1,5), puis « Tide Blessing » (jusqu'à x1,2 bleu, miel des tokens, conversion, abeilles, outil) | vague 1 coup sur 3 |
| Dark Scythe | transforme les flammes touchées en flammes noires : « Dark Heat », jusqu'à x6 puissance super-critique et 109 % de conversion instantanée des capacités rouges | flammes au sol |
| Gummyballer | absorbe le goo (jusqu'à 1 000 piles), lance une boule qui rebondit dans le champ, ramasse fleurs, tokens, bulles ; combo jusqu'à x11 goo | 1 000 piles ou frappe en sautant |
| Sticker-Seeker | déterre des stickers, débloque une quête de collection | hasard |
| Clippers, Scissors, Scythe | coupent les lianes d'un parcours secret | |

### 2.4 Ce que chaque achat change **[D]**

| Passage à | Ce que le joueur fait différemment |
|---|---|
| Rake | rien de neuf, on vise un peu plus loin |
| Clippers | on vise une fleur à la fois, de préférence double ou triple ; premier choix « précision contre surface » |
| Magnet, Vacuum | plus besoin de s'orienter : on marche et on frappe, l'attention passe aux tokens |
| Super-Scooper | on trace des couloirs en ligne droite, cadence plus nerveuse |
| Pulsar | très large mais lent : on se place au centre d'une zone pleine |
| Electro-Magnet | cadence doublée sur 9 cases, on repasse vite |
| Scissors | on chasse les grosses fleurs (triples, étoiles) une par une |
| Honey Dipper | on couvre une zone entière sans bouger ; la marche sert aux tokens et à fuir les cases vidées |
| Bubble Wand / Scythe | le choix du champ dépend désormais de la couleur de la ruche ; bulles et flammes à aller toucher |
| Golden Rake | rythme en 5 temps : on oriente le 5e coup vers la zone la plus pleine |
| Spark Staff | plus aucune visée, on peut récolter en sautant ; faible sur champ pauvre |
| Porcelain Dipper | rythme en 10 temps, champs blancs |
| Petal Wand | on place les abeilles et les shurikens dans le même axe : l'outil devient un convertisseur |
| Tide Popper | on entretient une jauge en crevant des bulles, on gère les ballons |
| Dark Scythe | on balaie ses propres flammes et on reste dans son « feu » |
| Gummyballer | on gère goo, marques et angle de tir (conseil du wiki : champ étroit, tir perpendiculaire au bord) |

La progression va de « viser » à « couvrir », puis à « entretenir un combo ». En fin de partie l'outil est acheté pour sa capacité autant que pour son pollen.

## 3. Sacs

Conversion = « Convert Rate » (s'additionne avec les autres sources).

| Sac | Prix | Capacité | Bonus et passifs | Ce que ça change **[D]** |
|---|---|---|---|---|
| Pouch | 0 | 200 | | retour toutes les 30 s environ |
| Jar | 650 | 750 | | retours 4 fois moins fréquents |
| Backpack | 5 500 | 3 500 | | on peut finir une quête sans rentrer |
| Canister | 22 000 | 10 000 | conversion +30 % | premier sac qui raccourcit aussi la pause à la ruche |
| Mega-Jug | 50 000 | 25 000 | +40 % | |
| Compressor | 160 000 | 50 000 | +55 % | |
| Elite Barrel | 650 000 | 125 000 | +70 % (la description promet un bonus de champ qui n'existe pas) | |
| Port-O-Hive | 1,25 M | 250 000 | +100 %, 5 % instantané | premier miel gagné sans rentrer |
| Blue Port-O-Hive | 12,5 M + 2 Blue Extract, 2 Soft Wax | 400 000 | +150 %, 10 % instantané bleu, pollen bleu +10 %, conversion des abeilles bleues +10 % | engage dans la voie bleue |
| Red Port-O-Hive | 12,5 M + 2 Red Extract, 2 Soft Wax | 400 000 | idem en rouge | engage dans la voie rouge |
| Porcelain Port-O-Hive | 250 M + 3 Glitter, 3 Soft Wax, 10 Moon Charm | 600 000 | +250 %, x1,25 à la ruche, 10 % instantané, pollen blanc +50 % | voie blanche |
| Coconut Canister | 25 Md + 250 Coconut, 150 Tropical Drink, 150 Red et 150 Blue Extract, 2 Refreshing Vial | 1 000 000 | +400 %, x1,5 à la ruche, 10 % instantané + 10 % blanc, blanc +100 %, capacité x1,25 **du champ Coconut**. Passifs : bouclier à noix de coco quand un mob frappe (défense +100 %, attaque des abeilles x1,25, 10 s, recharge 5 min) ; 5 noix de coco tous les 5 tokens Inspire | des objets tombent à rattraper au sol |

Correction pour bss-mecaniques.md : le « capacité x1,25 » du Coconut Canister ne vaut que dans le champ Coconut (mention de la fiche ; la page boutique dit encore « capacité x1,25 »). Les bonus +10 % rouge et bleu et +1 attaque que la page boutique prête au Porcelain ont été retirés le 23 mai 2024.

## 4. Sprinklers : ce qu'ils couvrent

Chiffres de base et prix : bss-mecaniques.md section 1.7. Ils ne ramassent rien, ils **rechargent** le stock des fleurs. Surface = nombre x π x rayon², recharge = surface x puissance / cadence **[D]** (le wiki confirme 1 809 et 8 042).

| Sprinkler | Surface couverte | Recharge théorique /s | Ce que ça change **[D]** |
|---|---|---|---|
| Basic | environ 154 cases (un quart de champ) | 216 | on campe une zone au lieu de tourner |
| Silver Soakers | 308 | 479 | deux zones en alternance |
| Golden Gushers | 603 (presque un champ) | 1 072 | le champ entier tient la récolte |
| Diamond Drenchers | 804 | 1 809 | pose en carré, plus de trous |
| Supreme Saturator | 804 en un seul objet | 8 042 | un seul geste, on se place au centre ; indispensable aux outils qui vident la fleur |

Montage de 6 à 3 s, le sprinkler reste jusqu'à la mort, au départ du joueur ou à son remplacement. La surface réelle est moindre aux bords et en cas de recouvrement. Condition : 10 badges du rang (Cadet, Hotshot, Ace, Master, Grandmaster).

## 5. Équipement porté

« Capa. » = capacité (fixe puis multiplicateur).

### 5.1 Chapeaux et masques

| Objet | Prix | Bonus | Passif et déclencheur | Ce que ça change **[D]** |
|---|---|---|---|---|
| Helmet | 30 000 + 5 Pineapple, 1 Moon Charm | pollen +10 %, défense +25 % | | rien, pur gain |
| Propeller Hat | 2,5 M + 25 Gumdrops, 100 Pineapple, 5 Moon Charm | pollen +15 %, taux de capacité +5 %, défense +10 %, saut +10 | | raccourcis ; exigé avec les Hiking Boots chez Dapper Bear |
| Beekeeper's Mask | 20 M + 5 Enzymes, 3 Glue, 1 Glitter | pollen +20 %, pollen des abeilles +20 %, capacités +10 %, défense +25 % | | |
| Honey Mask | 100 M + 9 999 Treat, 50 Oil, 25 Enzymes, 5 Gold Egg | pollen +25 %, abeilles +25 %, capa. x1,25, miel des tokens +50 %, conversion +80, défense +30 %, capacités +15 % | pluie de tokens de miel (300 % de la conversion) tous les 20 tokens de marque, recharge 2 min | on pose et ramasse les marques |
| Fire Mask | 100 M + 500 Strawberry, 50 Red Extract, 25 Enzymes, 15 Glue | rouge x1,5, capa. x1,5, instantané rouge 15 %, flammes instantanées +50 %, attaque +15 %, défense +35 %, capacités +15 % | 5 piliers de flammes tous les 15 tokens rouges | on priorise les tokens rouges |
| Bubble Mask | 100 M + 500 Blueberry, 50 Blue Extract, 25 Oil, 15 Glitter | bleu x1,5, capa. x1,5 (x1,25 champs bleus), bulles x1,25, défense +30 %, capacités +15 % | 25 bulles à crever tous les 25 tokens bombe, recharge 2 min | phases de « chasse aux bulles » |
| Demon Mask | 5 Md + 500 Stinger, 250 Red Extract, 150 Enzymes, 100 Glue, 1 Invigorating Vial | rouge x1,5, pollen +25 %, capa. x1,5 (x1,5 champs rouges), instantané rouge 20 %, flammes x1,25 et +50 % instantané, attaque +25 %, défense +35 %, capacités +20 % | X de 29 flammes tous les 25 tokens de combat, recharge 20 s ; hérite d'Ignite si Fire Mask possédé | on reste près des flammes (chaleur) |
| Diamond Mask | 5 Md + 250 Blue Extract, 150 Oil, 100 Glitter, 5 Diamond Egg, 1 Comforting Vial | bleu x1,5, pollen +25 %, capa. x3, instantané bleu 15 %, bulles x1,5, défense +35 %, capacités +20 % | conversion de 5 M + part de la conversion et pollinisation, tous les 30 tokens bleus, recharge 45 s ; hérite de Bubble Bombs | énorme sac, on enchaîne les tokens bleus |
| Gummy Mask | 5 Md + 250 Glue, 100 Enzymes, 100 Oil, 100 Glitter, 1 Satisfying Vial | goo +75 %, conversion goo +10 %, blanc x1,25, pollen +25 %, capa. x1,5 (champs blancs x1,5), défense +30 %, capacités +20 % | transformation après 30 Gumdrops ou 10 tokens Gummy Bee : champ couvert de goo, abeille Gummy surpuissante 10 s ; hérite de Coin Scatter | mode « rafale » déclenché en dépensant des consommables |

Masques d'événement retirés (Beesmas 2018) : B.B.M. (capa. +75 000, conversion +25, miel des tokens +50 %, attaque bleue +1) et Mondo B.B.M. (capa. +250 000 ou +500 000 selon la section de la fiche, conversion, miel des tokens, attaque +1).

### 5.2 Ceintures

Toutes donnent de la capacité, de la conversion fixe et de la « Loot Luck ».

| Ceinture | Prix | Capa. | Conv. | Loot Luck | Autres |
|---|---|---|---|---|---|
| Belt Pocket | 14 000 + 10 Sunflower Seed | +5 000 | +10 | +25 % | |
| Belt Bag | 440 000 + 50 Pineapple, 50 Seed, 3 Stinger | +25 000 | +20 | +50 % | |
| Mondo Belt Bag | 12,4 M + 1 Soft Wax, 150 Pineapple, 150 Seed, 10 Stinger | +100 000 | +50 | +75 % | Buzz Bomb +10 %, attaque +1 |
| Honeycomb Belt | 75 M + 50 Enzymes, 50 Glue, 25 Oil | +150 000, +25 % | +75 | +100 % | Buzz Bomb +20 %, miel des tokens +50 %, attaque +1 |
| Petal Belt | 15 Md + 1 Spirit Petal, 25 Star Jelly, 50 Glitter, 100 Glue | +250 000, +50 % | +100 | +101 % | miel des tokens +75 %, Buzz Bomb +25 à 30 %, attaque +1. **Petal Storm** : 30 shurikens tous les 30 tokens de boost, recharge 30 s |
| Coconut Belt | 7,5 T + 500 Coconut, 1 500 Tropical Drink, 200 Purple Potion, 200 Hard Wax, 3 Turpentine, 3 Refreshing Vial | +350 000, +75 % | +120 | +102 % | miel des tokens +100 %, champ Coconut x1,1, abeilles gifted +10 %, attaque +1. **Combo Coconuts** : 1 noix sur 40 se renvoie entre joueurs, buff jusqu'à x2 pollen et 75 % instantané. Petal Storm si Petal Belt possédée |

Effet sur le jeu **[D]** : les quatre premières sont passives ; Petal fait ramasser les boosts, Coconut crée un mini-jeu de jonglage **coopératif**.

### 5.3 Bottes

« Récolte en marchant » (Movement Collection) : ramasse pollen et goo sous les pas. Quantité par point et par case **[NV]**.

| Bottes | Prix | Récolte en marchant | Vitesse | Saut | Autres |
|---|---|---|---|---|---|
| Basic | 4 400 + 3 Seed, 3 Blueberry | +2 | +4 (boutique : +5) | | |
| Hiking | 2,2 M + 50 Strawberry, 50 Blueberry | +6 | +5 (boutique : +6) | +10 | attaque +1 |
| Beekeeper's | 15 M + 5 Oil, 3 Red Extract, 3 Blue Extract | +10 | +6 (boutique : +8) | +20 | pollen des abeilles +25 % (boutique : 27 %), attaque +1 |
| Coconut Clogs | 10 Md + 150 Coconut, 50 Tropical Drink, 100 Glue, 100 Oil, 1 Refreshing Vial | +14 | +7 | +22 | pollen +15 %, champ Coconut x1,15, miel des tokens +25 %, attaque +2. **Coconut Haste** : attraper une noix donne Haste et 2 s de sprint (abeilles x1,5, joueur +10) |
| Gummy | 100 Md + 500 Glue, 250 Glitter, 250 Red et 250 Blue Extract, 1 Motivating et 1 Satisfying Vial | +16 | +9 | +22 | goo +25 %, pollen +20 %, miel des tokens +50 %, attaque +3. Coconut Haste et **Goo Trail** (goo sur 5 cases sous les pas) |

Effet **[D]** : ramasser des tokens devient aussi une récolte ; le déplacement cesse d'être du temps perdu. Une amulette lunaire ajoute +1 à +3.

### 5.4 Épaulières (guards)

Droite = bleu, Brave, Hasty. Gauche = rouge, Bomber, Looker. Une de chaque côté.

| Épaulière | Côté | Prix | Capa. | Bonus | Passif |
|---|---|---|---|---|---|
| Brave | D | 300 000 + 3 Stinger | +15 000 | blanc +5 %, attaque blanche +1 | |
| Hasty | D | 300 000 + 5 Moon Charm | +15 000 | vitesse joueur x1,1, abeilles +1 % | |
| Bomber | G | 300 000 + 25 Seed | +15 000 | blanc +5 %, bombes +15 % | |
| Looker | G | 300 000 + 25 Seed | +15 000 | critique +1 %, puissance +25 % | |
| Red | G | 750 000 + 50 Strawberry, 1 Royal Jelly, 1 Stinger | +25 000 | rouge +15 %, défense +5 %, attaque rouge +1 | |
| Blue | D | 1 M + 50 Blueberry, 1 RJ, 3 Moon Charm | +25 000 | idem bleu | |
| Elite Red | G | 5 M + 3 Red Extract, 50 Strawberry, 5 RJ, 5 Stinger | +75 000 | rouge +25 %, défense +7 %, critique +5 %, attaque +1 | |
| Elite Blue | D | 5 M + 3 Blue Extract, 50 Blueberry, 5 RJ, 15 Moon Charm | +75 000 | bleu +25 %, défense +7 %, puissance critique +50 %, attaque +1 | |
| Riley | G | 30 M + 10 Red Extract, 100 Strawberry, 5 Glue, 25 Stinger | +150 000 | rouge +35 %, défense +10 %, critique +8 %, attaque +2, bombes rouges +10 % | |
| Bucko | D | 30 M + 10 Blue Extract, 100 Blueberry, 5 Glue, 75 Moon Charm | +150 000 | bleu +35 %, défense +10 %, puissance critique +75 %, attaque +2, bombes bleues +10 % | |
| Crimson | G | 200 M + 100 Red Extract, 100 Stinger, 50 Oil, 25 Glitter | +250 000 | rouge +50 %, bombes rouges +20 %, critique +10 %, défense +10 %, attaque +3 | **Focus Pulser** : tous les 30 tokens Focus, onde qui saute d'abeille rouge en abeille rouge en ramassant |
| Cobalt | D | 200 M + 100 Blue Extract, 100 Stinger, 50 Enzymes, 25 Glitter | +250 000 | bleu +50 %, bombes bleues +20 %, puissance critique +100 %, défense +10 %, attaque +3 | **Haste Pulser** : idem, tous les 30 tokens Haste, abeilles bleues |

Effet **[D]** : première décision « de build » du jeu (couleur à gauche contre utilitaire), qui se paie ensuite en attaque contre les mobs.

### 5.5 Parachute et planeur (tiennent lieu d'ailes)

| Objet | Prix | Vitesse | Chute | Usage |
|---|---|---|---|---|
| Parachute | 500 000 (Pro Shop) | 30, plus lent que la marche | -14 | raccourcis, jetons cachés, éviter les mobs |
| Planeur | 5 M (Mountain Top) | 70 | -24 | traversée rapide avec les canons |

Activation par un second saut. Les boosts de vitesse ne s'appliquent pas en vol.

## 6. Part du joueur contre part des abeilles

**Aucune mesure publiée trouvée.** Seuls indices **[S]** : un joueur rapporte « environ un tiers » pour l'outil, sans donnée ; des forums disent que l'outil compte au début, peu au milieu, et revient en fin de partie surtout par ses capacités ; NamuWiki (via un résumé de recherche, page non ouverte) juge que l'outil ne rattrape pas la ruche, sauf ruche très faible.

Estimation **[D]**, à prendre comme un ordre de grandeur. Hypothèses : clic maintenu en permanence sur fleurs pleines ; bonus globaux communs ignorés (ils se simplifient) ; rendement des abeilles de base réduit de 20 % pour les trajets **[M]** ; multiplicateur des capacités et tokens choisi par moi **[M]**.

| Étape | Outil | Outil /s | Ruche supposée | Abeilles /s | Part outil | Fourchette retenue |
|---|---|---|---|---|---|---|
| Premier cycle | Scooper | 5 | 1 Basic niv. 1 (10 / 4 s) | 2 | 71 % | 60 à 70 % |
| Début | Magnet à Vacuum | 22 à 32 | 5 abeilles niv. 3, 13 / 4 s | environ 14 | 60 à 70 % | 45 à 65 % |
| Milieu | Honey à Porcelain Dipper | 110 à 210 | 25 abeilles niv. 9, 15 / 4 s, capacités x2 | environ 210 | 34 à 50 % | 20 à 40 % |
| Fin | Petal à Dark Scythe | 630 à 870 | 50 abeilles niv. 17, 20 / 4 s, gifted x1,5, bonus d'abeilles x2, capacités x3 à x8 | 3 200 à 8 600 | 7 à 21 % | 5 à 20 % |

Limites : le calcul de fin n'inclut pas le pollen des capacités d'outil (boule, vagues) ; un joueur réel passe du temps à courir après les tokens, et les fleurs déjà vidées par les abeilles réduisent le rendement de l'outil. Ce qui est solide : la part directe de l'outil **baisse** quand la ruche grandit, et les bonus « outil » sont rares (Carpenter gifted, badge Stump, amulettes, consommables) comparés aux bonus d'abeilles.

Pour notre jeu **[D]** : prévoir une part outil cible par étape et la mesurer (test Lune) ; au milieu et à la fin, l'outil garde un intérêt s'il **agit sur les compagnons** (convertir, prolonger un buff, transformer un objet au sol) plutôt que par son seul débit.

## 7. Non vérifié

- Zone de collision réelle, orientation exacte et portée verticale des outils.
- Pollen des capacités d'outil (bulle, pilier, flamme, vague, boule) au-delà de ce qui est écrit ci-dessus.
- Quantité ramassée par point de récolte en marchant.
- Part réelle outil / abeilles : à mesurer en jeu (compteur de pollen avec clic, puis sans clic, même champ, même durée).
- Seuil d'accès au Hub Field pour le Sticker-Seeker.

## Sources

Wiki : `https://bee-swarm-simulator.fandom.com/wiki/<Nom_de_page>`

- Vues d'ensemble : [Tools](https://bee-swarm-simulator.fandom.com/wiki/Tools), [Bags](https://bee-swarm-simulator.fandom.com/wiki/Bags), [Sprinklers](https://bee-swarm-simulator.fandom.com/wiki/Sprinklers), [System Page](https://bee-swarm-simulator.fandom.com/wiki/System_Page), [Movement Collection](https://bee-swarm-simulator.fandom.com/wiki/Movement_Collection), [Passive Abilities](https://bee-swarm-simulator.fandom.com/wiki/Passive_Abilities), [Pollen](https://bee-swarm-simulator.fandom.com/wiki/Pollen)
- Fiches individuelles des 20 outils, 12 sacs, 5 sprinklers, 12 chapeaux, 12 épaulières, 6 ceintures, 5 bottes, [Parachute](https://bee-swarm-simulator.fandom.com/wiki/Parachute), [Glider](https://bee-swarm-simulator.fandom.com/wiki/Glider)
- Boutiques : [Noob Shop](https://bee-swarm-simulator.fandom.com/wiki/Noob_Shop), [Pro Shop](https://bee-swarm-simulator.fandom.com/wiki/Pro_Shop), [Mountain Top Shop](https://bee-swarm-simulator.fandom.com/wiki/Mountain_Top_Shop), [Red HQ](https://bee-swarm-simulator.fandom.com/wiki/Red_HQ), [Blue HQ](https://bee-swarm-simulator.fandom.com/wiki/Blue_HQ), [Petal Shop](https://bee-swarm-simulator.fandom.com/wiki/Petal_Shop), [Coconut Cave](https://bee-swarm-simulator.fandom.com/wiki/Coconut_Cave)
- Formes : [Template:Tool/styles.css](https://bee-swarm-simulator.fandom.com/wiki/Template:Tool/styles.css)
- Part outil **[S]** : [forum, argument sur le pollen d'outil](https://bee-swarm-simulator.fandom.com/f/p/4400000000000772807), [forum, « Tools aren't good at collecting pollen? »](https://bee-swarm-simulator.fandom.com/f/p/4400000000000797495), [NamuWiki](https://en.namu.wiki/w/Bee%20Swarm%20Simulator/%EC%9E%A5%EB%B9%84)
