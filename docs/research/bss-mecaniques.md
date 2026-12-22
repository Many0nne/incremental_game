# Bee Swarm Simulator (Onett) : mécaniques, chiffres et analyse

Recherche du 22 décembre 2026. But : comprendre la boucle pour concevoir un jeu **original** du même type, pas pour copier. Les noms, visuels, textes et tables de BSS sont la propriété d'Onett : à ne pas reprendre.

## Comment lire ce document

| Marque | Sens |
|---|---|
| **[W]** | Relevé sur le wiki communautaire Fandom (texte des pages via l'API MediaWiki). C'est la marque par défaut de tous les tableaux sans autre indication. |
| **[S]** | Source secondaire plus fragile (site de fans, article, forum, résumé de résultats de recherche). |
| **[D]** | Déduit ou calculé par moi à partir des sources. |
| **[M]** | De mémoire ou connaissance générale, non vérifié. |
| **[NV]** | Cherché mais non vérifié. |

Limites générales : le wiki est tenu par des joueurs, plusieurs pages se déclarent incomplètes ou en retard, et beaucoup de formules viennent d'un datamining daté du 19 décembre 2024. Des équilibrages ont pu changer depuis. Rien n'a été testé en jeu.

## 0. Contexte et état du jeu

| Élément | Valeur |
|---|---|
| Sortie | 23 mars 2018, environ 3 mois de développement initial |
| Équipe | Onett (propriétaire, seul programmeur), aides ponctuelles (modèles de planters, voix, sons) |
| Fréquentation | plus de 4,6 milliards de visites, 6,5 M favoris, 3 M likes, 139 k dislikes, 95 % |
| Serveur | 6 ruches, donc 6 joueurs par serveur (36 dans le Hive Hub) |
| Serveur privé | 150 Robux par mois (commandes kick, ban, unban) |
| Concurrents (début 2025) [S] | environ 66 000, pics à 145 000 pendant Beesmas |

**État fin 2026 [S]** : fin août 2026, Onett aurait annoncé arrêter le développement (après avoir fait retirer une copie quasi 1:1 avec rebirths), sans exclure un retour. La déclaration originale n'a pas été retrouvée. Pourtant un royaume de test de Beesmas 2026 est ouvert depuis le 7 décembre, avec une sortie visée vers le 25 décembre, non officiellement datée. Ces deux informations sont en tension.

Sources : [Page principale](https://bee-swarm-simulator.fandom.com/wiki/Bee_Swarm_Simulator), [Hive](https://bee-swarm-simulator.fandom.com/wiki/Hive), [RoWatcher](https://rowatcher.com/news/onett-s-seven-year-marathon-how-one-dev-keeps-bee-swarm-simulator-s-65k-players-coming-back), [forum wiki sur l'arrêt](https://bee-swarm-simulator.fandom.com/f/p/4400000000000804265), [préparation Beesmas 2026](https://bsstools.org/guides/beesmas-2026-prep/), [guide Beesmas](https://bssmeta.org/guides/beesmas)

---

## 1. La boucle instantanée

### 1.1 Cycle

1. Entrer dans un champ (carré de cases de fleurs).
2. Cliquer ou maintenir pour récolter avec l'outil ; les abeilles récoltent en parallèle et lâchent des **tokens** au sol à ramasser en marchant.
3. Le sac se remplit (« Pollen container full. Go to your hive to make honey. »).
4. Revenir à la ruche, appuyer sur « Make Honey » : chaque abeille convertit à son propre rythme. Quitter la plateforme interrompt la conversion. Plus on est proche, plus c'est rapide.
5. Dépenser le miel (œufs, outil, sac, emplacements, équipement), ce qui débloque portes, champs et quêtes.

La mort (mobs) fait perdre le pollen du sac ; les abeilles rentrent dormir (15 s selon la page Bees, 30 s selon la page Energy : contradiction non tranchée).

### 1.2 Le tout premier cycle, chiffré [D]

Départ : Basic Egg, Pouch (200), Scooper.

| Source | Calcul | Débit |
|---|---|---|
| Scooper | 2 pollen x 2 cases / 0,8 s, fleurs simples | 5 /s |
| Basic Bee niveau 1 | 10 pollen / 4 s | 2,5 /s |
| Remplir le sac | 200 / 7,5 | **environ 27 s** |
| Convertir (Basic Bee) | 80 miel / 4 s = 20 /s | **10 s** |

Le premier aller-retour complet dure moins d'une minute, et le deuxième objectif (Jar à 650, Rake à 800) est atteint en quelques cycles. Ratio de base 1 pollen = 1 miel.

### 1.3 Fleurs

Chaque case porte une fleur avec une couleur (blanc, rouge, bleu) et une taille. Elle a un **stock** de pollen qui s'épuise puis repousse.

| Taille | Simple | Double | Triple | Large | Étoile |
|---|---|---|---|---|---|
| Multiplicateur par coup | x1 | x2 | x3 | x4 | x5 |
| Stock total | 30 | 45 | 60 | 75 | 90 |
| Apparition | naturelle | naturelle | naturelle | pollinisation seule | pollinisation seule |

- Les grandes fleurs repoussent plus vite. Sprinklers, nuages et bulles accélèrent la repousse. Vitesse de repousse exacte : **[NV]**.
- Une abeille rouge ou bleue gagne **+50 %** de récolte sur les fleurs de sa couleur. Les abeilles blanches n'ont aucun bonus.
- La composition d'un champ est tirée à la génération du serveur, selon des proportions fixes.
- Événements de champ : des « leaves » sur une case donnent objet, sticker ou puceron ; des « sparkles » donnent des objets.

### 1.4 Champs

| Champ | Abeilles requises | Dimensions (cases) | Blanc / Rouge / Bleu (%) | Simple / Double / Triple (%) |
|---|---|---|---|---|
| Sunflower | 0 | 20 x 33 = 660 | 70 / 15 / 15 | 90 / 10 / 0 |
| Dandelion | 0 | 36 x 18 = 648 | 85 / 5 / 10 | 85 / 15 / 0 |
| Mushroom | 0 | 32 x 23 = 736 | 30 / 70 / 0 | 90 / 10 / 0 |
| Blue Flower | 0 | 43 x 17 = 731 | 30 / 0 / 70 | 90 / 10 / 0 |
| Clover | 0 | 29 x 26 = 754 | 33 / 33 / 33 | 50 / 50 / 0 |
| Spider | 5 | 28 x 26 = 728 | 100 / 0 / 0 | 10 / 80 / 10 |
| Strawberry | 5 | 22 x 26 = 572 | 25 / 75 / 0 | 20 / 75 / 5 |
| Bamboo | 5 | 39 x 18 = 702 | 25 / 0 / 75 | 20 / 75 / 5 |
| Pineapple | 10 | 33 x 23 = 759 | 90 / 5 / 5 | 20 / 50 / 30 |
| Stump | 10 | 563 fleurs | 20 / 7,5 / 85 | 0 / 0 / 100 |
| Cactus | 15 | 33 x 18 = 594 | 5 / 33 / 33 | 0 / 50 / 50 |
| Pumpkin | 15 | 33 x 17 = 561 | 60 / 20 / 20 | 0 / 30 / 70 |
| Pine Tree | 15 | 31 x 23 = 713 | 15 / 0 / 85 | 5 / 45 / 50 |
| Rose | 15 | 31 x 20 = 620 | 15 / 85 / 0 | 5 / 45 / 50 |
| Ant (défi) | 20 | 32 x 12 = 384 | mixte | 100 / 0 / 0 |
| Mountain Top | 25 | 24 x 28 = 672 | 0 / 33 / 33 | 0 / 0 / 100 |
| Pepper | 35 | 27 x 21 = 567 | 15 / 85 / 0 | 0 / 0 / 100 |
| Coconut | 35 | 30 x 21 = 630 | 85 / 8 / 4 | 0 / 0 / 100 |

Les pourcentages sont ceux des fiches, dont certaines ne totalisent pas 100.

Chaque champ a aussi : sa table de drops en tokens (ex. Sunflower : graine de tournesol 1/5, huile 1/6 000, Magic Bean 1/40 000), ses mobs gardiens, le nectar qu'il donne aux planters, et les abeilles qui l'aiment ou le détestent. C'est ce qui empêche qu'un seul champ soit optimal pour tout.

### 1.5 Outils et patterns

| Outil | Prix (miel) | Pattern | Cases | Base par case | Intervalle | Base /s | Particularité |
|---|---|---|---|---|---|---|---|
| Scooper | 0 | ligne | 2 | 2 | 0,8 s | 5 | départ |
| Rake | 800 | ligne | 3 | 2 | 0,7 s | 8,6 | |
| Clippers | 2 200 | 1 case | 1 | 9 | 0,6 s | 15 | |
| Magnet | 5 500 | autour | 9 | 2 | 0,8 s | 22,5 | |
| Vacuum | 14 000 | autour | 13 | 2 | 0,8 s | 32,5 | |
| Super-Scooper | 40 000 | ligne | 5 | 4 | 0,5 s | 40 | |
| Pulsar | 125 000 | autour | 29 | 2 | 1 s | 58 | |
| Electro-Magnet | 300 000 | autour | 9 | 4 | 0,5 s | 72 | |
| Scissors | 850 000 | 1 case | 1 | tout le stock | 0,5 s | 60 à 180 | vide la fleur |
| Honey Dipper | 1,5 M | autour | 49 | 2 | 0,9 s | 109 | |
| Bubble Wand | 3,5 M | anneau | 16 | 6 | 0,8 s | 160 | bleu x2, une bulle tous les 10 coups |
| Scythe | 3,5 M | ligne | 7 | 7 | 0,47 s | 139 | rouge x2, une flamme tous les 20 coups |
| Golden Rake | 20 M | 4 lignes | 16, puis 48 au 5e coup | 7 | 0,75 s | 149 à 239 | coup « supercharged » |
| Spark Staff | 60 M | 3 fleurs les plus pleines | 3 | tout, +20 % | 0,5 s | 216 à 648 | ciblage automatique |
| Porcelain Dipper | 150 M | autour | 49 | 3 (blanc x1,5) | 0,7 s | environ 245 | pilier tous les 10 coups |
| Petal Wand | 1,5 Md + matériaux | fleur | 37 | 6, x2 | 0,7 s | 634 | shuriken tous les 3 coups |
| Tide Popper | 2,5 T + matériaux + 250 quêtes | pointe | 22 | 5 | 1 s | [NV] | vagues, orienté bleu |
| Dark Scythe | 2,5 T + matériaux + 250 quêtes | croissant | 30 à 36 | 13 | 0,5 s | [NV] | orienté rouge |
| Gummyballer | 10 T + matériaux | boule | 29 | 9, x2,5 | 1 s | [NV] | ramasse le goo |

Le Sticker-Seeker (20e outil) sert à une quête de collection. Maintenir le clic (ou le doigt) récolte en continu. Les chiffres « /s » supposent des fleurs simples ; les fleurs doubles et triples multiplient la plupart des valeurs.

**Ce qu'il faut retenir [D]** : un nouvel outil change la **forme** de ce qu'on balaie et la façon de se déplacer, pas seulement le débit. Les derniers ajoutent un rythme (coup spécial tous les N).

### 1.6 Sacs

| Sac | Capacité | Bonus de conversion et autres | Prix |
|---|---|---|---|
| Pouch | 200 | | offert |
| Jar | 750 | | 650 |
| Backpack | 3 500 | | 5 500 |
| Canister | 10 000 | +30 % | 22 000 |
| Mega-Jug | 25 000 | +40 % | 50 000 |
| Compressor | 50 000 | +55 % | 160 000 |
| Elite Barrel | 125 000 | +70 % | 650 000 |
| Port-O-Hive | 250 000 | +100 %, 5 % instantané | 1,25 M |
| Red / Blue Port-O-Hive | 400 000 | +150 %, 10 % instantané couleur | 12,5 M + cires et extraits |
| Porcelain Port-O-Hive | 600 000 | +250 %, 10 % instantané | 250 M + matériaux |
| Coconut Canister | 1 000 000 | +400 %, capacité x1,25, passifs | 25 Md + matériaux |

### 1.7 Sprinklers

Objet permanent posé sur place, qui recharge les fleurs autour. Débloqué par les badges.

| Sprinkler | Nombre | Rayon | Puissance | Cadence | Montage | Prix | Badges requis |
|---|---|---|---|---|---|---|---|
| Basic | 1 | 7 | 7 | 5 s | 6 s | 1 111 111 | 10 Cadet (accès : 15 badges) |
| Silver Soakers | 2 | 7 | 7 | 4,5 s | 5 s | 22 222 222 | 10 Hotshot |
| Golden Gushers | 3 | 8 | 8 | 4,5 s | 5 s | 333 333 333 | 10 Ace |
| Diamond Drenchers | 4 | 8 | 9 | 4 s | 4 s | 4 444 444 444 | 10 Master |
| Supreme Saturator | 1 | 16 | 10 | 1 s | 3 s | 55 555 555 555 | 10 Grandmaster |

Deux sprinklers du même joueur doivent être espacés de 8 cases.

Sources : [Pollen](https://bee-swarm-simulator.fandom.com/wiki/Pollen), [Honey](https://bee-swarm-simulator.fandom.com/wiki/Honey), [Flowers](https://bee-swarm-simulator.fandom.com/wiki/Flowers), [Fields](https://bee-swarm-simulator.fandom.com/wiki/Fields) et fiches de chaque champ, [Tools](https://bee-swarm-simulator.fandom.com/wiki/Tools) et fiches de chaque outil, [Bags](https://bee-swarm-simulator.fandom.com/wiki/Bags), [Sprinklers](https://bee-swarm-simulator.fandom.com/wiki/Sprinklers), [Tutorial](https://bee-swarm-simulator.fandom.com/wiki/Tutorial)

---

## 2. Les abeilles

### 2.1 Ruche

- 25 emplacements de base, jusqu'à **50**. 46 types d'abeilles.
- Fond de la case selon la rareté (bronze, blanc, jaune, bleu clair, violet, vert pour événement), contour doré si gifted, couleur du chiffre de niveau si mutée.
- Un œuf ou une gelée peut s'appliquer **sur une abeille existante** (depuis septembre 2019) : le type change, le **niveau est conservé**. Le gifted et la mutation sont presque toujours perdus.

| Emplacement n° (total abeilles) | Prix (miel) | Cumul |
|---|---|---|
| 26 | 3 M | 3 M |
| 30 | 37 M | 86 M |
| 35 | 209 M | 692 M |
| 40 | 895 M | 3,4 Md |
| 43 | 4,6 Md | 11,7 Md |
| 45 | 20 Md | 41 Md |
| 48 | 285 Md | 485 Md |
| 50 | 2 169 Md | 3 421 Md |

Formule approchée : `prix = 4^(-8*sin(0,1x - 1) + x + 3,8)`. La courbe est douce jusqu'à 40 puis explose : les dix dernières places sont l'objectif de fin de partie [D].

### 2.2 Œufs et gelée royale (probabilités)

| Source | Common | Rare | Epic | Legendary | Mythic | Prix |
|---|---|---|---|---|---|---|
| Basic Egg | 87 % | 10 % | 2,5 % | 0,5 % | 0 | 1 000 miel, croissant jusqu'à 10 M |
| Silver Egg | 0 | 64,9 % | 30 % | 5 % | 0,1 % | 50 tickets ou 100 Robux |
| Gold Egg | 0 | 0 | 79 % | 20 % | 1 % | 100 tickets ou 200 Robux |
| Diamond Egg | 0 | 0 | 0 | 95 % | 5 % | 400 tickets ou 400 Robux |
| Mythic Egg | 0 | 0 | 0 | 0 | 100 % | 2 500 tickets ou 1 200 Robux (3 max) |
| Royal Jelly | 0 | 69,996 % | 27 % | 3 % | 0,004 % (1/25 000) | 250 000 miel (+10 000 par achat, plafond 1 M), 45 Robux, 300 les 10 |
| Star Egg | gifted non possédée garantie (hors événement) | | | | | 800 Robux (5 max) |

- Chance de gifted à chaque œuf ou gelée : **0,4 % (1/250)**.
- Star Jelly : gifted garantie (mêmes raretés que la gelée).
- La gelée ne « monte » pas la rareté : elle retire tout au hasard, y compris vers le bas.
- **Auto-Jelly** : relance automatique jusqu'à gifted, type d'abeille, etc. (option « Until Bee Type » ajoutée en novembre 2026).
- Les abeilles **événement** (11) ne viennent que d'œufs dédiés achetés en tickets (250 à 500), Robux ou longues quêtes, une seule de chaque par ruche.
- La répartition entre abeilles d'une même rareté n'a pas été relevée **[NV]** (la boutique Robux affiche désormais les probabilités par abeille).

### 2.3 Statistiques par abeille

Raretés : 1 Common (Basic), 9 Rare, 11 Epic, puis Legendary, 6 Mythic, 11 Event.

| Abeille | Rareté / couleur | Énergie | Vitesse | Attaque | Récolte | Conversion | Bonus de ruche si gifted | Tokens |
|---|---|---|---|---|---|---|---|---|
| Basic | Common, blanc | 20 | 14 | 1 | 10 / 4 s | 80 / 4 s | pollen x1,2 | aucun |
| Rad | Rare, rouge | 20 | 14 | 1 | 13 / 4 s | 80 / 3 s | pollen rouge x1,1 | Red Boost |
| Bumble | Rare, bleu | 50 | 10,5 | 1 | 18 / 4 s | 80 / 4 s | capacité x1,1 | Blue Bomb |
| Riley | Epic, rouge | 25 | 15,4 | 5 | 10 / 2 s | 140 / 4 s | capacité champs rouges +20 % | Red Boost |
| Honey | Epic, blanc | 20 | 14 | 1 | 10 / 4 s | 360 / 2 s | miel des tokens x1,5 | Honey Gift, Honey Mark |
| Diamond | Legendary, bleu | 20 | 14 | 1 | 10 / 4 s | 1 000 / 4 s | conversion x1,2 | Honey Gift+, Blue Boost |
| Lion | Legendary, blanc | 60 | 19,6 | 9 | 20 / 4 s | 160 / 2 s | pollen gifted +5 % | Buzz Bomb+ |
| Music | Legendary, blanc | 20 | 16,1 | 1 | 16 / 4 s | 240 / 4 s | récolte des abeilles +25 % | Focus, Token Link, Melody |
| Fuzzy | Mythic, blanc | 50 | 11,9 | 3 | 100 / 6 s | 40 / 6 s | bombes x1,1 | Fuzz Bombs, Pollen Haze |
| Spicy | Mythic, rouge | 20 | 14 | 5 | 14 / 4 s | 200 / 2 s | flammes +25 % | Rage, Inferno |
| Photon | Event, blanc | illimitée | 21 | 3 | 20 / 2 s | 240 / 2 s | instantané +5 % | Haste, Beamstorm |
| Tabby | Event, blanc | 28 | 16,1 | 4 | 10 à 110 / 4 s | 160 à 1 760 / 3 s | critique +50 % | Scratch, Tabby Love |

**Gifted** : x1,5 en récolte, conversion et attaque ; bonus de ruche propre à l'espèce (non cumulable entre doublons, cumulable entre espèces) ; token Inspire ; apparence dorée. Le gifted est donc une **seconde collection** complète.

### 2.4 Niveaux, affection (bond) et treats

Le « bond » est l'expérience. Il monte en récoltant (plus dans les champs aimés, très peu dans les champs détestés), en tuant des mobs, et avec des friandises.

Par niveau au-dessus de 1 : récolte +5 %, conversion +10 %, énergie +5 %, vitesse +3 %. Niveau maximum 25 [W]. La rareté ne change pas le coût.

| Niveau | Bond requis pour ce niveau | Coût en miel (treat à 10 000 pour 10 bond) |
|---|---|---|
| 2 | 10 | 10 k |
| 4 | 200 | 200 k |
| 6 | 4 000 | 4 M |
| 8 | 60 000 | 60 M |
| 10 | 450 000 | 450 M |
| 13 | 4 M | 4 Md |
| 15 | 15 M | 15 Md |
| 17 | 450 M | 450 Md |
| 20 | 15 Md | 15 T |
| 25 | 9 x 10^15 | 9 x 10^18 |

Monter 50 abeilles au niveau 25 coûterait environ 5 x 10^20 miel : c'est un puits **sans fin pratique**.

Treats : 10 à 1 000 bond selon le type (Star Treat et Atomic Treat 1 000). La friandise préférée double le bond et peut rendre gifted :

| Rareté | Common | Rare | Epic | Legendary | Mythic |
|---|---|---|---|---|---|
| Chance par friandise préférée | 1/12 000 | 1/8 000 | 1/10 000 | 1/12 000 | 1/24 000 |

On les donne en glissant l'objet sur la case (quantité libre, « jusqu'au niveau suivant », « jusqu'à gifted » pour la préférée). Une Star Treat (1 000 tickets) garantit le gifted.

### 2.5 Mutations

| Déclencheur | Chance | Si l'abeille est radioactive |
|---|---|---|
| Bitterberry | 1/1 000 | 1/100 |
| Royal / Star Jelly | 1/5 000 | 1/100 |
| Treats ordinaires et Moon Charm | | 1/25 000 |
| Atomic Treat | 100 % | |

Une mutation ajoute à une statistique (récolte, conversion, attaque, énergie, taux de capacité, critique, instantané, vitesse). La force est tirée avec un biais vers le bas ; son plafond monte avec le niveau de l'abeille. La radioactivité est temporaire et contamine les cases voisines : le placement dans la ruche compte.

### 2.6 Énergie

Chaque récolte, attaque ou gorgée de nectar coûte 1 point. À zéro, l'abeille rentre dormir 30 s. `énergie = base x (1 + 0,05 x (niveau-1)) x Polar Power + mutation`.

### 2.7 Capacités et tokens au sol

Les tokens sont **privés** (on ne voit que les siens), disparaissent si on ne les ramasse pas, et s'activent en marchant dessus.

Apparition : quand une abeille marque une pause, chaque capacité a un délai de réutilisation, un délai entre tentatives et une chance de succès ; les réussites entrent dans un réservoir dont une est tirée. Temps moyen = `délai d'usage + délai de tentative / chance`. Durée de vie exacte d'un token en secondes : **[NV]** (un bonus peut la porter à 145 %).

| Token / buff | Effet par ramassage | Cumul max | Durée |
|---|---|---|---|
| Boost rouge/bleu/blanc | pollen de la couleur x1,2 | x3 (10) | 15 s |
| Haste | vitesse joueur x1,1 | x2 (10) | 20 s |
| Focus | critique +3 % | +30 % (10) | 20 s |
| Melody | puissance critique +100 % | non | 30 s |
| Rage | attaque +1 | +4 (4) | 45 s |
| Bomb combo | puissance des bombes x1,25 | x3,5 (10) | 5 s |
| Inspire (gifted) | pollen x2 | **x51 (50)** | 5 s |
| Baby Love | pollen x2, chance de butin +50 % | non | 30 s |
| Bear Morph | pollen x2, vitesse et saut accrus, transformation | non | 30 s |
| Pollen Mark (zone) | pollen x1,5 | x2,5 (3 liées) | tant qu'on reste dedans |
| Honey Mark (zone) | conversion x1,25 + liens de conversion sur le champ | x1,75 (3) | idem |

Autres tokens :
- **Bombes** : 7 pollen (toutes couleurs) ou 10 (rouge ou bleu) sur 13 cases, 29 pour les « + » ; +10 % par niveau.
- **Token Link** : ramasse tous les autres tokens et paie 25 + 10 x niveau miel par token.
- **Honey Gift** : 100 x niveau² miel (250 x niveau² pour la version +).
- **Capacités signature** des mythiques et événement : tornade, ballons, cibles à traverser (Target Practice), triangle entre token, abeille et joueur (Triangulate), grenouille, pluie, flammes, etc.

**Point de design majeur [D]** : la moitié du « gameplay » actif est ce ramassage. Les abeilles produisent des décisions (quel token aller chercher avant qu'il expire, quelle pile entretenir), le joueur n'est pas un simple cliqueur.

### 2.8 Abeilles temporaires

Spicy (2 Fire Bees, 15 s et plus), objets d'événement (30 min), Gummy Beacon (3 abeilles, 5 min). Elles permettent de dépasser 50 pendant un instant.

Sources : [Bees](https://bee-swarm-simulator.fandom.com/wiki/Bees), [Bee Stats Table](https://bee-swarm-simulator.fandom.com/wiki/Template:Bee_Stats_Table), [Hive Slot](https://bee-swarm-simulator.fandom.com/wiki/Hive_Slot), [Eggs](https://bee-swarm-simulator.fandom.com/wiki/Eggs), [Royal Jelly](https://bee-swarm-simulator.fandom.com/wiki/Royal_Jelly), [Bond](https://bee-swarm-simulator.fandom.com/wiki/Bond), [Treats](https://bee-swarm-simulator.fandom.com/wiki/Treats), [Gifted Bees](https://bee-swarm-simulator.fandom.com/wiki/Gifted_Bees), [Mutation](https://bee-swarm-simulator.fandom.com/wiki/Mutation), [Energy](https://bee-swarm-simulator.fandom.com/wiki/Energy), [Stats](https://bee-swarm-simulator.fandom.com/wiki/Stats), [Ability Tokens](https://bee-swarm-simulator.fandom.com/wiki/Ability_Tokens), [Buffs & Debuffs](https://bee-swarm-simulator.fandom.com/wiki/Buffs_%26_Debuffs)

---

## 3. Formules et multiplicateurs

### 3.1 Conversion à la ruche

- Base : somme sur les abeilles de `quantité / durée`.
- Niveau +10 % par niveau, gifted x1,5, puis « Convert Rate » (sacs, badges, objets : les sources **s'additionnent**), puis « Convert Rate At Hive » (multiplie en plus). Aucun plafond.
- Exemple : Basic Bee à 200 % de Convert Rate et 200 % à la ruche = 320 miel par 4 s au lieu de 80.
- **Honey Per Pollen** multiplie le miel reçu par pollen (départ 100 % ; amulette +2 à 8 %, badge goo +2 à 10 %, horloge jusqu'à +5 %).
- Ordre exact des multiplicateurs : **[NV]** au-delà de ces règles.

### 3.2 Conversion instantanée

Une part du pollen récolté devient directement du miel et n'occupe pas le sac.

- Ordre d'application : couleur, puis champ (vents), puis générale, puis goo. Chaque variante s'applique au **reste** (quatre fois 50 % ne fait pas 200 %).
- Les sources « uniques » s'appliquent séparément (deux fois 50 % = 75 %).
- Capacité effective gagnée : `x / (100 - x)` (à 50 %, le sac vaut le double).
- Sources : sacs 5 à 10 %, amulettes jusqu'à 12 %, badge 5 %, gifted 5 à 15 %, objets +10 à +20 %.
- **Micro-Converter** (consommable, 15 max, recharge 5 s) : convertit tout le sac sur place. **Instant Converter** (bornes) : 1 ticket.

### 3.3 Capacité

`capacité = (somme des bonus fixes : sac, ceinture, épaulières, masque, amulette) x (multiplicateurs : masque x1,25 à x3, amulette étoile x1,25 à x2,5, badge quêtes x1,25 à x2,25, buffs)`. La structure additif puis multiplicatif est **[D]** à partir de la liste des sources.

- Ceintures : +5 000 à +350 000 et jusqu'à +75 %.
- **Ballons** : capturent le pollen récolté dessous, le rapportent à la ruche (« ballon de ruche »). Le convertir donne « Balloon Blessing », jusqu'à x4 capacité et x2,5 miel à la ruche (100 piles, 10 000 Md de pollen). Le ballon stocké se dégonfle avec le temps (au minimum 20 % par heure).

### 3.4 Critiques

| Statistique | Effet | Maximum hors défis |
|---|---|---|
| Critique (chance) | coup doublé à la base, texte qui tremble et change de couleur | 96 % |
| Puissance critique | 300 % = x3 | 2 259 % |
| Super-critique | pollen x2 sur le critique et converti instantanément, texte violet ; +33 % en dégâts | 57 % |
| Puissance super-critique | | 2 190 % |

Chance de critique de départ : **[NV]**.

### 3.5 Boosts empilables

| Boost | Effet | Durée |
|---|---|---|
| Field Boost (machine, glitter, dés, codes) | +100 % par pile sur un champ, max x4 ; chaque ajout remet la durée à 15 min | 15 min |
| Field Wind (sanctuaire, codes) | 20 % instantané sur le champ, +5 % et +20 à 25 % pollen par pile | 30 min |
| Nectar (5 types, via planters) | `min + (max-min) x (t/86400)^0,7` ; ex. bleu x1,1 à x1,5 | jusqu'à 24 h, s'écoule même hors ligne |
| Sticker Stack | dizaines de petits bonus permanents à la collection, activés ensemble (25 tickets) | 15 min, +10 s par sticker, max 1 h |
| Consommables (Enzymes, Oil, Glue, Tropical Drink, Purple Potion, Super Smoothie) | ex. Glue : pollen outil et abeilles x1,25, 10 min ; Purple Potion : capacité x1,25, pollen rouge et bleu x1,5 pendant 15 min | |

**Boosting [D]** : les joueurs avancés empilent boost de champ, objets, tokens et sprinklers sur une fenêtre de 15 min. C'est le « mode intense » de fin de partie, préparé pendant des heures.

### 3.6 Bonus permanents par badges

Environ 155 badges (dont 30 inobtenables), la plupart sur le pollen d'un champ, en 5 rangs (Cadet, Hotshot, Ace, Master, Grandmaster) donnant 5, 10, 15, 25, 40 tickets. Exemples : miel (1 M à 20 Md) : conversion x1,3 à x2,5 ; quêtes (10 à 5 000) : capacité x1,25 à x2,25 ; combat (100 à 100 000 points) : critique +10 à +40 % ou plus. Polar Power : +5 % d'énergie par quête, permanent. Science Enhancement : +25 % de production par quête de Science Bear.

Sources : [Instant Conversion](https://bee-swarm-simulator.fandom.com/wiki/Instant_Conversion), [Capacity](https://bee-swarm-simulator.fandom.com/wiki/Capacity), [Critical Hits](https://bee-swarm-simulator.fandom.com/wiki/Critical_Hits), [System Page](https://bee-swarm-simulator.fandom.com/wiki/System_Page), [Honey Per Pollen](https://bee-swarm-simulator.fandom.com/wiki/Honey_Per_Pollen), [Field Boost](https://bee-swarm-simulator.fandom.com/wiki/Field_Boost), [Balloon](https://bee-swarm-simulator.fandom.com/wiki/Balloon), [Nectar](https://bee-swarm-simulator.fandom.com/wiki/Nectar), [Sticker Stack](https://bee-swarm-simulator.fandom.com/wiki/Sticker_Stack), [Badges](https://bee-swarm-simulator.fandom.com/wiki/Badges)

---

## 4. Équipement, matériaux et crafting

### 4.1 Familles d'équipement

| Famille | Rôle |
|---|---|
| Outil, sac | récolte et capacité (section 1) |
| Chapeaux et masques | gros multiplicateurs de fin de jeu, souvent orientés couleur (Diamond Mask : capacité x3, demande 5 Diamond Eggs ; Honey Mask : 5 Gold Eggs) |
| Ceintures | capacité, chance de butin (+25 à +102 %) |
| Bottes | récolte en marchant (+2 à +16) |
| Épaulières (guards) | capacité, critique, attaque |
| Parachute, planeur | déplacement et accès aux secrets |
| Beequips | équipement **par abeille**, statistiques aléatoires, améliorables avec des cires, échangeables |
| Cub Buddy | compagnon qui ramasse des tokens et offre des cadeaux |
| Coût type | ex. Propeller Hat : 2,5 M miel + 25 Gumdrops + 100 Pineapple + 5 Moon Charm ; pollen +15 % |

Les prix combinent miel et matériaux dès le milieu de jeu : le miel seul ne suffit plus.

### 4.2 Amulettes

Une amulette par type, obtenue par un défi (King Beetle, fourmis, Stick Bug, étoile, lune, coquille, engrenage). Statistiques **aléatoires** (groupes de stats, puis force biaisée par une « qualité » liée au score). À chaque obtention : écran comparatif « garder l'ancienne / remplacer », irréversible.

Amulette étoile (miel + nombre de gifted découvertes) :

| Rang | Gifted requises | Prix | Capacité |
|---|---|---|---|
| Bronze | 5 | 25 M | x1,25 |
| Silver | 10 | 50 M | x1,5 |
| Gold | 20 | 250 M | x1,75 |
| Diamond | 30 | 1 Md | x2 + passif |
| Supreme | 40 | 10 Md | x2,5 + passif (option 500 Md pour 2 passifs garantis) |

### 4.3 Planters (jardinage différé)

Posés dans un champ, ils mûrissent puis donnent nectar, pollen et objets. Un par type, un par champ, **3 actifs** maximum.

| Planter | Pousse | Coût |
|---|---|---|
| Paper | environ 1 h | 25 000 miel + 1 graine (usage unique) |
| Plastic | environ 2 h | 750 000 + 3 Magic Beans + 1 Soft Wax |
| Ticket | environ 2 h | boutique ; donne des tickets |
| Blue Clay | environ 6 h | favorisé près des fleurs bleues |
| Petal | environ 14 h | 5 T et matériaux |
| Sticker | environ 3 h | 100 Robux (20 abeilles requises, 10 max) |

- Pousse seulement en jeu (24 h hors ligne avec Offline Voucher). Accélérée par glitter (+25 %), nuages (+8 % chacun, max 20 %), abeilles qui « sirotent ».
- À 95 %, peut fumer et libérer un puffshroom à la récolte.
- Le champ se **dégrade** (jusqu'à 48 h), ce qui oblige à tourner. Des bonus récompensent des enchaînements de champs précis, avec délais de 1 semaine à 1 mois.

### 4.4 Blender (crafting)

Accès : Badge Bearer's Guild (15 badges). **5 minutes par objet**, un seul type à la fois, chrono actif en jeu seulement, accélération payable en tickets (1 par objet).

| Résultat | Ingrédients |
|---|---|
| Red / Blue Extract | 10 Royal Jelly + 50 fraises / myrtilles |
| Enzymes / Oil / Glue | 10 RJ + 50 ananas / graines / Gumdrops |
| Gumdrops | 3 ananas + 3 fraises + 3 myrtilles |
| Moon Charm | 1 RJ + 5 ananas + 5 Gumdrops |
| Glitter | 25 Moon Charm + 1 Magic Bean |
| Star Jelly | 100 RJ + 3 Glitter |
| Tropical Drink | 10 coco + 2 Enzymes + 2 Oil |
| Soft Wax | 5 Honeysuckle + 1 Oil + 1 Enzymes + 10 RJ |
| Field, Smooth, Loaded Dice | chaîne à 3 niveaux (cires, huiles, whirligig) |
| Turpentine | 10 Super Smoothie + 10 Caustic Wax + 100 Star Jelly + 1 000 Honeysuckle |

Les matériaux forment un **arbre à plusieurs étages** qui recycle les surplus de début (fruits, gelées) en objets de fin.

Sources : [Crafting](https://bee-swarm-simulator.fandom.com/wiki/Crafting), [Amulets](https://bee-swarm-simulator.fandom.com/wiki/Amulets), [Star Amulet](https://bee-swarm-simulator.fandom.com/wiki/Star_Amulet), [Planters](https://bee-swarm-simulator.fandom.com/wiki/Planters), [Pro Shop](https://bee-swarm-simulator.fandom.com/wiki/Pro_Shop), [Noob Shop](https://bee-swarm-simulator.fandom.com/wiki/Noob_Shop), [Shops](https://bee-swarm-simulator.fandom.com/wiki/Shops)

### 4.5 Stickers et échanges

- Collection cosmétique posée sur la ruche (50 max), **cachée dans le décor** (1 à 7 à la fois selon le nombre d'abeilles, renouvelés), obtenue par exploits, imprimante ou événements.
- Livre de 16 cases, +8 par achat en tickets (20, 50, 90... 1 000), jusqu'à 400. Boîte de réception de 200, purgée après 48 h.
- **Échanges** (janvier 2024) : stickers, Beequips, skins. Conditions : 20 abeilles, 8 h de jeu, 2 500 tokens, 1 000 points de combat. Délai de confirmation proportionnel à la valeur. Onett a coupé les échanges 93 jours (septembre à décembre 2025) puis 24 jours (juillet et août 2026), et restreint des objets créés pendant une période.
- L'imprimante à stickers exige un compte de 7 jours, contre les fermes de bots (janvier 2026).

Sources : [Stickers](https://bee-swarm-simulator.fandom.com/wiki/Stickers), [Trading](https://bee-swarm-simulator.fandom.com/wiki/Trading), [Updates](https://bee-swarm-simulator.fandom.com/wiki/Updates)

---

## 5. Quêtes et ours

| PNJ | Orientation | Récompense propre |
|---|---|---|
| Black Bear | pollen (tutoriel long) | œufs, Star Jelly, Mythic Egg |
| Mother Bear | découverte des mécaniques (abeilles, treats) | |
| Brown Bear | quêtes infinies à difficulté croissante, 1 h de délai | jalons : œufs, Micro-Converters |
| Panda Bear | combat | Silver, Gold, Diamond Egg, pass fourmis |
| Science Bear | collecte, goo, badges, traducteur | production de miel +25 % par quête |
| Polar Bear | mobs et pollen, répétables (20 modèles) | énergie permanente |
| Spirit Bear | longue histoire de fin de jeu (30), obligatoire pour certains objets | Spirit Petal, gelées |
| Dapper Bear, Robo Bear, abeilles PNJ (Bucko, Riley) | contenu avancé, couleur, défis | accès à des outils (250 quêtes) |
| Voyageurs (Bee Bear, Sun Bear, Gummy Bear) | événements | objets exclusifs |

Un « ! » flotte au-dessus du PNJ, un son signale une quête terminée. Une quête a des jauges par objectif (pollen par champ ou couleur, tokens, goo, mobs, objets à fabriquer, stickers, abeilles découvertes).

Chaîne de départ de Black Bear :

| Étape | Exemples d'objectifs | Récompense finale |
|---|---|---|
| 6 premières quêtes | 100 pollen Sunflower, 250 Dandelion, 500, 600 rouge, 1 000 bleu, 3 x 1 000 | **Silver Egg** |
| 9 suivantes | 4 000 à 25 000 + 25 000 | **Gold Egg** |
| 20 suivantes | 50 000 à 3 x 500 000 | **Diamond Egg** |
| 20 suivantes | 1 à 3 M par objectif | Star Jelly |

La première quête se termine en quelques secondes [D]. Chaque chaîne aboutit à un œuf : la quête est le principal robinet d'œufs garantis.

**Brown Bear (formule)** : pour un coefficient `x` et `n` quêtes déjà faites, `base = 2500x`, `inc = 5000x`, `max = 10^13 x` ; `requis = base + n*inc`, puis interpolation vers `max` avec le poids `(n/1000)^4` si n < 1000 (au-delà `(n/1000)^2`), arrondi à 2 chiffres significatifs. Linéaire au début, puis explosif.

Sources : [Quests](https://bee-swarm-simulator.fandom.com/wiki/Quests), [Bears](https://bee-swarm-simulator.fandom.com/wiki/Bears), [Brown Bear](https://bee-swarm-simulator.fandom.com/wiki/Brown_Bear), [Polar Bear](https://bee-swarm-simulator.fandom.com/wiki/Polar_Bear), [Science Bear](https://bee-swarm-simulator.fandom.com/wiki/Science_Bear)

---

## 6. Mobs et boss

Le joueur **n'attaque pas** : ses abeilles le défendent, il se positionne et esquive.
Chance de toucher : 100 % si niveau abeille >= niveau mob, sinon `1 / 2^(niveau mob - niveau abeille)`. Le butin tombe en anneau de tokens. La « Loot Luck » donne `1 - (1 - p)^luck`.

| Mob | Niveau | Lieu | Réapparition |
|---|---|---|---|
| Ladybug | 1-3 | Mushroom, Clover, Strawberry | 5 min |
| Rhino Beetle | 1-3, 5 | Blue Flower, Clover, Bamboo, Pineapple | 5 min |
| Spider | 4 | Spider | 30 min |
| Mantis | 4-6 | Pineapple, Pine Tree | 20 min |
| Scorpion | 5-6 | Rose | 20 min |
| Werewolf | 7 | Cactus, Pumpkin, Pine Tree | 1 h |

| Boss | PV | Niveau | Réapparition | Particularité |
|---|---|---|---|---|
| King Beetle | 2 500 | 7 | 24 h | antre ; 5 000 miel, 500 bond, amulette à 1/7 |
| Tunnel Bear | 10 000 | 9 | 48 h | tue en un coup |
| Mondo Chick | 300 000 | 8 | toutes les heures | collectif, perd 333 PV/s, bouclier |
| Coconut Crab | 250 000 | 12 | 36 h | 2 h pour le tuer, PV remis à zéro si on part |
| Stump Snail | 30 M | 6 | 96 h | PV conservés, tourne en rond |
| Commando Chick | évolutif | 3-25+ | 30 min | PV conservés |
| Rogue Vicious Bee | variable | 1-12 | 10-30 min, plutôt la nuit | pointes au sol |
| Wild Windy Bee | 500 + | sans limite | cycles jour/nuit ou offrande | monte à chaque défaite, butin limité par jour |
| Stick Bug | évolutif | 1-25+ | défi à lancer | totems, sbires |

Autres : pucerons (dans les leaves), Bean Bugs et lucioles (passifs), cogs (défi Robo). Un gifted Vicious Bee réduit les réapparitions de 15 %.

**Ant Challenge** (20 abeilles) : pass gratuit toutes les 2 h ou 10 tickets ; 5 min ; vagues de fourmis, jauge de pollen à remplir pour passer (4 000, +2 000 ou plus par vague), tondeuses à esquiver dès la vague 8 ; 1 point par fourmi. Score → rang d'amulette (0-24 bronze, 25-49 argent, 50-99 or, 100-149 diamant, 150+ suprême). Le sac est converti à l'entrée.

Autres défis : Robo Bear (manches avec améliorations à la roguelite), Stick Bug, Retro Swarm.

Sources : [Mobs](https://bee-swarm-simulator.fandom.com/wiki/Mobs), [King Beetle](https://bee-swarm-simulator.fandom.com/wiki/King_Beetle), [Coconut Crab](https://bee-swarm-simulator.fandom.com/wiki/Coconut_Crab), [Ant Challenge](https://bee-swarm-simulator.fandom.com/wiki/Ant_Challenge), [Loot Luck](https://bee-swarm-simulator.fandom.com/wiki/Loot_Luck)

---

## 7. Zones verrouillées

| Porte | Abeilles | Débloque |
|---|---|---|
| Départ | 0 | 5 champs, Noob Shop, Black, Mother, Brown Bear |
| Basic Bee Gate | 5 | Spider, Strawberry, Bamboo, Panda Bear |
| Brave Bee Gate | 10 | Pineapple, Stump, Pro Shop, Science et Dapper Bear |
| Honey Bee Gate | 15 | Cactus, Pumpkin, Pine Tree, Rose, Polar Bear, Red HQ, Guild |
| Ant Gate | 20 | Ant Challenge, Hive Hub |
| Lion Bee Gate | 25 | Mountain Top, Mountain Top Shop (emplacements de ruche), Mondo Chick |
| Bear Gate | 30 | zone 30 abeilles (Nectar Pot, etc.) |
| Windy Bee Gate | 35 | Coconut, Pepper, zone de fin |

Autres verrous : **types découverts** (plateformes à loupe : Honeystorm 4 légendaires, Special Sprout 8 légendaires, Meteor 3 mythiques, horloge 5 types), badges (Guild 15, Gummy Lair badge goo), quêtes accomplies (outils de couleur). Des jetons uniques (gelées, tickets, œuf diamant) sont cachés dans le décor, accessibles par parcours, canons et planeur selon le nombre d'abeilles.

Sources : fiches de chaque porte, ex. [Basic Bee Gate](https://bee-swarm-simulator.fandom.com/wiki/Basic_Bee_Gate), [Brave Bee Gate](https://bee-swarm-simulator.fandom.com/wiki/Brave_Bee_Gate), [Lion Bee Gate](https://bee-swarm-simulator.fandom.com/wiki/Lion_Bee_Gate), [Royal Jelly](https://bee-swarm-simulator.fandom.com/wiki/Royal_Jelly)

---

## 8. Événements récurrents et saisonniers

| Événement | Rythme | Détail |
|---|---|---|
| Puffshroom | minutes **:15 et :45** de chaque heure + planters | champ aléatoire, 5 min ; on « l'attaque » en récoltant autour (niveau 1 : 10 000 pollen ; niveau 30 : 1,3 à 4,7 T) ; 5 raretés ; essaime des spores ; butin individuel selon la contribution, avec limite quotidienne |
| Sprout | aléatoire ou Magic Bean (30 Robux) | plante à faire pousser **à plusieurs** (50 000 à 500 M pollen), explose en tokens ; 10 variantes ; annonce serveur |
| Meteor Shower | déclenchée par un joueur (3 mythiques), recharge 22 h | 3 min, 3 champs, changement chaque minute ; chacun attrape, le déclencheur gagne aussi ; objets très rares |
| Honeystorm | 4 légendaires, recharge 4 h, ou aléatoire | 20 s de pluie de tokens partout |
| Mondo Chick | toutes les heures | boss collectif |
| Jour / nuit | nuit de 2 min 35 | lucioles, Vicious Bee, Moon Sprout à 60 % |
| Wealth Clock | toutes les heures de présence | 1 à 5 tickets et +1 à +5 % miel par pollen ; remis à zéro si on quitte (15 min de grâce) |
| Field Booster, distributeurs | recharges en heures | gelées, pass, boosts |
| Classements | jour, mois, total | 64 tableaux, récompenses en tickets et objets |
| Codes | jalons de likes, visites, membres | récompenses et boosts |

**Beesmas** (annuel, environ fin décembre à mars, parfois prolongé ou rejoué en été) : quêtes de chaque PNJ qui construisent des décorations à bonus, cadeaux à ouvrir, monnaies Snowflake et Gingerbread Bear, boutique limitée (Bee Bear's Catalog), Snowstorm, Festive Nymph, Stockings, nouveaux objets permanents. C'est le **principal véhicule de mise à jour** du jeu. Autres : Egg Hunt (2019, 2020), événements Roblox (The Games, The Classic, Winter Spotlight), week-ends x2.

Sources : [Puffshrooms](https://bee-swarm-simulator.fandom.com/wiki/Puffshrooms), [Sprout](https://bee-swarm-simulator.fandom.com/wiki/Sprout), [Meteor Shower](https://bee-swarm-simulator.fandom.com/wiki/Meteor_Shower), [Honeystorm](https://bee-swarm-simulator.fandom.com/wiki/Honeystorm), [Day/Night Cycle](https://bee-swarm-simulator.fandom.com/wiki/Day/Night_Cycle), [Wealth Clock](https://bee-swarm-simulator.fandom.com/wiki/Wealth_Clock), [Leaderboards](https://bee-swarm-simulator.fandom.com/wiki/Leaderboards), [Beesmas](https://bee-swarm-simulator.fandom.com/wiki/Category:Beesmas)

---

## 9. Social et multijoueur

Le jeu est **coopératif par coexistence** : aucune pression entre joueurs, des bénéfices à être nombreux.

| Mécanique | Effet social |
|---|---|
| 6 ruches alignées au spawn | vitrine : la progression des autres est visible (abeilles, gifted, stickers) |
| Sprouts, puffshrooms, Mondo Chick, météores | objectifs partagés, butin individuel |
| Marks, ballons, sprinklers des autres | Balloon Aura bénéficie à tous ; les Pollen Marks restent personnelles |
| Festive Bee, Guiding Star | cadeaux ou bonus aux voisins |
| Annonces serveur (badge, invocation, sprout) | célébration publique des réussites |
| Échanges, Hive Hub, tableau de stickers | économie entre joueurs |
| Classements | compétition longue |
| Options | masquer les abeilles des autres (lisibilité, performance) |

Les tokens et le butin individuels évitent le vol. Le chat vocal Roblox est activé depuis juin 2025.

Sources : [Sprout](https://bee-swarm-simulator.fandom.com/wiki/Sprout), [Trading](https://bee-swarm-simulator.fandom.com/wiki/Trading), [Hive Hub](https://bee-swarm-simulator.fandom.com/wiki/Hive_Hub), [System Page](https://bee-swarm-simulator.fandom.com/wiki/System_Page), [Updates](https://bee-swarm-simulator.fandom.com/wiki/Updates)

---

## 10. Monétisation

### 10.1 Robux

| Produit | Prix | Effet |
|---|---|---|
| Bear Bee Voucher | 800 | abeille exclusive (x2 pollen en transformation) |
| Cub Buddy Voucher | 600 | compagnon |
| x2 Bee Gather Voucher | 400 | permanent |
| x2 Convert Speed Voucher | 250 | permanent |
| Ticket Voucher | 400 | 100 tickets, 1 par jour |
| Tickets | 10 (1) ; 400 (100) ; 1 700 (510) ; 4 500 (1 800) | |
| Œufs | 100 à 1 200 | plafonds sur Star (5) et Mythic (3) |
| Royal Jelly | 45 ; 300 les 10 | tirage aléatoire |
| Miel | 25 (10 k) ; 300 (250 k) ; 800 (1 M) ; 1 700 (5 M) | |
| Magic Bean | 30 ; 200 les 10 | sprout |
| Night Bell | 80 | nuit, Moon Sprout et Vicious Bee |
| Sticker Planter | 100 | 10 max |
| Packs saisonniers (anciens) | 300 à 4 500 | retirés |
| Serveur privé | 150 / mois | |

- Les anciens game passes sont devenus des **vouchers échangeables**, obtenables très rarement sans Robux. Le pass « x2 chance de ticket » (700) a été retiré.
- Les œufs de la boutique Robux sont bloqués pour les moins de 18 ans au Royaume-Uni, aux Pays-Bas, en Belgique, en Australie et au Brésil.
- Un test de décembre 2026 ajouterait le cadeau entre joueurs [S].

### 10.2 Tickets (monnaie premium gagnable)

Sources : badges (2 375 au total), quêtes, codes, horloge, mobs, fleurs (environ 1/1 000), sprouts, puffshrooms, météores, stickers cachés (1 chacun), jetons cachés (1 à 10), classements (25 à 100).
Puits : abeilles événement (250 à 500), œufs (50 à 2 500), Star Treat (1 000), pass fourmis (10), Sticker Stack (25), cases du livre de stickers, convertisseurs (1), accélération du Blender.

Presque tout ce qui se paie se gagne en jouant : la réputation de monétisation « retenue » vient de là [S].

Note pour le nouveau jeu [M] : Roblox encadre les tirages payants (affichage des probabilités, restrictions par pays via PolicyService) ; à vérifier dans la documentation officielle avant toute conception.

Sources : [Robux Shop](https://bee-swarm-simulator.fandom.com/wiki/Robux_Shop), [Tickets](https://bee-swarm-simulator.fandom.com/wiki/Tickets), [Ticket Tent](https://bee-swarm-simulator.fandom.com/wiki/Ticket_Tent), [Eggs](https://bee-swarm-simulator.fandom.com/wiki/Eggs), [RoWatcher](https://rowatcher.com/news/onett-s-seven-year-marathon-how-one-dev-keeps-bee-swarm-simulator-s-65k-players-coming-back)

---

## 11. Hors ligne, AFK et macros

| Système | Hors ligne |
|---|---|
| Récolte et conversion | aucune [D] |
| Planters, Blender | arrêtés, sauf Offline Voucher (24 h max, ajouté en décembre 2025) |
| Nectar | **continue de s'écouler** (sauf stocké dans le Nectar Pot, 5 tickets) |
| Wealth Clock | remis à zéro |

- En AFK dans un champ, les abeilles récoltent jusqu'à remplir le sac, puis tout s'arrête faute de retour à la ruche [D]. Roblox déconnecte après environ 20 minutes d'inactivité [M].
- La communauté utilise massivement des **macros**, dont **Natro Macro** (gratuit, open source, AutoHotkey) : récolte, quêtes, planters, boss, en continu [S]. Selon ses auteurs, Onett les tolère ; aucune règle officielle n'a été retrouvée [NV]. Les exploits (téléportation, clients modifiés) sont, eux, sanctionnés [S].
- Glitch connu : maintenir le clic puis changer de fenêtre garde la récolte automatique.

**Enseignement [D]** : une boucle répétitive sans automatisation intégrée se fait automatiser par des outils externes, ce qui creuse l'écart avec les joueurs honnêtes et mobiles. Décider tôt d'une automatisation ou d'un gain hors ligne officiels.

Sources : [Natro Macro](https://natromacro.app/), [FAQ Natro](https://natromacro.app/faq/), [Tools](https://bee-swarm-simulator.fandom.com/wiki/Tools), [Planters](https://bee-swarm-simulator.fandom.com/wiki/Planters), [Nectar](https://bee-swarm-simulator.fandom.com/wiki/Nectar), [Updates](https://bee-swarm-simulator.fandom.com/wiki/Updates)

---

## 12. Contrôles et interface

### 12.1 Contrôles

| Action | PC | Mobile | Console |
|---|---|---|---|
| Récolter | clic, maintien pour répéter | appui maintenu sur zone libre | gâchette [M] |
| Prendre une ruche, interagir | E | bouton à l'écran | X (Xbox), Carré (PlayStation) |
| Déplacement, saut | contrôles Roblox standard [M] | joystick Roblox [M] | stick [M] |
| Parachute / planeur | saut en l'air | idem | idem |
| Objets (sprinkler, etc.) | barre rapide en bas, raccourcis clavier | toucher | |
| Œufs, treats | glisser-déposer sur une case de la ruche | idem tactile | |

### 12.2 Interface

| Zone | Contenu |
|---|---|
| Haut centre | compteur « Pollen » (actuel / capacité), aussi visible sur le sac |
| Bas droite | notifications (miel, objets, stickers) |
| Haut droite | aide « ? » (tutoriel) |
| Menu | inventaire (œufs et objets, livre de stickers), abeilles (découvertes et gifted), quêtes, badges, système (stats détaillées, codes, réglages, classements, échanges), boutique Robux |
| Dans le monde | nombres de pollen colorés (blanc, rouge, bleu, jaune pour l'instantané), critiques animés, émotes des abeilles selon le champ, « Z » au sommeil, « ! » sur les PNJ, chronos au-dessus des boss et plantes |
| Réglages | musique, texte de pollen, abréviation des nombres, abeilles des autres, réduction des effets stroboscopiques, Auto-Jelly, échanges |

Le tutoriel est un **diaporama facultatif de 36 pages** : claim de la ruche, œuf par glisser-déposer, récolte, sommeil, conversion, mobs, types, tokens, quêtes, portes. Disposition exacte de l'écran : non vérifiée visuellement **[NV]**.

Sources : [Hive](https://bee-swarm-simulator.fandom.com/wiki/Hive), [Tools](https://bee-swarm-simulator.fandom.com/wiki/Tools), [Tutorial](https://bee-swarm-simulator.fandom.com/wiki/Tutorial), [System Page](https://bee-swarm-simulator.fandom.com/wiki/System_Page), [Capacity](https://bee-swarm-simulator.fandom.com/wiki/Capacity), [Sprinklers](https://bee-swarm-simulator.fandom.com/wiki/Sprinklers)

---

## 13. Analyse

Sauf mention contraire, cette section est **mon interprétation [D]**.

### 13.1 Pourquoi la boucle accroche

1. **Trois horloges superposées.** Secondes (coups d'outil, tokens qui expirent), minutes (sac plein, retour, achat, quête), heures et jours (boss, planters, boosts, matériaux). Il y a toujours quelque chose de presque prêt.
2. **La progression est visible et vivante.** La puissance est un essaim qui suit le joueur, pas un nombre. Chaque achat d'emplacement ou d'œuf change l'écran.
3. **Actif sans être exigeant.** La récolte se fait même en ne faisant rien de fin ; les tokens récompensent l'attention sans punir l'inattention.
4. **Collection à double fond.** 46 espèces, puis leurs versions gifted, plus mutations, stickers, badges, amulettes.
5. **Choix de build.** Rouge, bleu, blanc modifient les champs, outils, masques et quêtes pertinents [S pour l'idée des trois styles].
6. **Le nombre d'abeilles est la clé universelle.** Un seul indicateur, lisible par un enfant, ouvre la carte.
7. **Exploration.** Portes visibles depuis le départ, jetons cachés, parcours, PNJ avec personnalité.
8. **Multijoueur sans friction.** Les autres n'apportent que du bonus.

Ce qu'Onett en dit [S] : le cycle collecter, vendre, améliorer est accessible à tous les âges ; les abeilles ajoutent la collection sans complexité ; quêtes, craft, zones et combat donnent un but à la répétition ; les réapparitions font revenir ; il a consacré une conférence RDC 2022 à la curiosité dans la première session (contenu de la conférence non consulté).

### 13.2 Moments de récompense

| Fréquence | Moment | Retour |
|---|---|---|
| Chaque seconde | pollen qui monte, critique violet, token ramassé | nombres, sons, hauteur du son Inspire qui monte avec la pile |
| Toutes les minutes | sac converti, abeille qui monte de niveau | miel qui défile, son de niveau |
| 5 à 30 min | achat d'outil ou de sac, quête rendue, mob vaincu | nouveau geste, jingle, anneau de butin |
| Heures | œuf, abeille rare, nouvelle porte | écran animé, son propre à la rareté |
| Jackpot | gifted (1/250), mythique (1/25 000 en gelée), sticker rarissime | texte arc-en-ciel et musique dédiée |
| Social | badge ou invocation annoncés au serveur | reconnaissance publique |

La première session enchaîne vite : éclosion offerte, quête en quelques secondes, premier Silver Egg au bout de 6 quêtes, porte des 5 abeilles.

### 13.3 Défauts et critiques

| Critique | Ce qui est sourcé | Mon avis [D] |
|---|---|---|
| Grind | joueurs en 2021 : « endgame quests are simply insane », plusieurs heures à plusieurs jours même bien équipé, goo pénible, badges à 1 000 Md contre 5 Md ailleurs, emplacements trop chers [S] ; fin de jeu jugée répétitive [S] | les coûts croissent de plusieurs ordres de grandeur alors que le geste reste le même |
| RNG | un joueur : « my rng is dumb » [S] | gelée qui peut dégrader et faire perdre gifted et mutation, amulettes aléatoires, odds de 1/12 000 : aucun système de pitié trouvé [NV] |
| Macros, exploits | macros répandues, triche et classements falsifiés [S] | conséquence directe du grind sans hors ligne |
| Rythme des mises à jour | un seul développeur, une grosse mise à jour par an (Noël), lassitude, arrêt annoncé [S] | risque de dépendance à une personne |
| Pics de difficulté | TV Tropes cite Stick Bug à haut niveau et Coconut Crab pour les mal préparés [S] | |
| Onboarding | **aucune critique sourcée trouvée** | diaporama de 36 pages peu lu ; aucun guidage dans le monde au-delà d'une flèche ; beaucoup de systèmes invisibles (badges, planters, nectar) sans wiki |
| Mobile | un guide signale qu'il est malaisé de bouger en utilisant les menus [S] ; aucune étude trouvée | menus denses, glisser-déposer, tokens à ramasser vite, lag avec 50 abeilles par joueur |
| Lisibilité | le jeu propose de masquer les abeilles des autres et de réduire les effets stroboscopiques [W] | la surcharge visuelle est un vrai sujet en fin de jeu |
| Économie d'échange | coupée deux fois pour plusieurs semaines [W] | les objets échangeables attirent bots et abus |

### 13.4 Pistes pour un jeu original [D]

**Invariants à garder (le principe, pas l'habillage)** :
- un avatar qui récolte avec un geste spatial (formes d'outils) ;
- un essaim de compagnons autonomes, collectionnables, qui produisent des opportunités au sol ;
- un aller-retour sac / base qui rythme la session ;
- un indicateur de collection unique qui ouvre le monde ;
- des événements de serveur à butin individuel.

**À faire autrement** :
- tutoriel joué dans le monde (objectif fléché), pas de diaporama ;
- protection contre la malchance (compteur de pitié, jamais de rétrogradation sans confirmation) ;
- automatisation et gains hors ligne intégrés dès la conception ;
- mobile d'abord : ramassage à rayon généreux, gros boutons, pas de glisser-déposer obligatoire ;
- raccourcir le retour à la base en milieu de partie par une mécanique méritée ;
- contenu de fin qui change le geste au lieu de multiplier les zéros ;
- cadence de contenu soutenable, pensée pour une équipe et pilotable en direct.

**À prototyper en premier** : la boucle de 30 à 60 secondes (récolter, tokens, sac plein, conversion) avec 3 compagnons et 3 outils de formes différentes. Si elle n'est pas agréable sans les méta-systèmes, ils ne la sauveront pas.

Sources : [fil Hypixel 2021](https://hypixel.net/threads/bee-swarm-simulator-is-the-grindiest-game-i-think-ive-ever-seen.4037881/page-3), [RoWatcher](https://rowatcher.com/news/onett-s-seven-year-marathon-how-one-dev-keeps-bee-swarm-simulator-s-65k-players-coming-back), [TV Tropes YMMV](https://tvtropes.org/pmwiki/pmwiki.php/YMMV/BeeSwarmSimulator), [Developer Spotlight Onett](https://medium.com/roblox-developer/developer-spotlight-onett-1c49f4bd63de), [conférence RDC 2022](https://www.youtube.com/watch?v=TZ14iO23Bpk), [guide des contrôles](https://deltiasgaming.com/roblox-bee-swarm-simulator-controls-guide/), [guide débutant](https://rolearn.dev/guides/bee-swarm-simulator/)

---

## 14. Non vérifié ou manquant

- Déclaration d'Onett sur l'arrêt du développement : connue seulement par des relais.
- Aucun test en jeu, aucune capture : interface, sensations, animations et sons non observés.
- Critiques sur l'onboarding et le mobile : pas de source solide (Reddit, DevForum et la plupart des forums n'ont pas remonté).
- Interview Medium, TV Tropes, NamuWiki : pages refusées à la lecture directe ; leur contenu vient de résumés de recherche.
- Vitesse de repousse des fleurs, durée de vie des tokens, critique de base, ordre complet des multiplicateurs, répartition entre abeilles d'une même rareté.
- Temps de progression réels (heures pour atteindre 25 ou 50 abeilles) : aucune source chiffrée.
- Détails de Beequips, passifs, Robo Bear et Retro Swarm : survolés.
- Valeurs datées de décembre 2024 pour une partie des mécaniques.
