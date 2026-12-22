# Bee Swarm Simulator : rôle des abeilles et combat

Recherche du 22 décembre 2026, complément de [bss-mecaniques.md](bss-mecaniques.md) (non répété ici). Même règle : on étudie les principes, on ne reprend ni noms, ni visuels, ni textes, ni tables.

| Marque | Sens |
|---|---|
| **[W]** | Vérifié sur le wiki Fandom (wikitext ou module de données lu via l'API). Marque par défaut des tableaux. « Vérifié » veut dire « écrit sur le wiki », pas « testé en jeu ». |
| **[S]** | Source secondaire (guides de fans, résumés de recherche). |
| **[D]** | Déduit ou calculé par moi. |
| **[M]** | Connaissance générale, non vérifiée. |
| **[NV]** | Cherché, non trouvé. |

Aucun test en jeu, aucune vidéo observée.

## 1. Ce que fait une abeille

### 1.1 Les états

| État | Déclencheur | Comportement | Marque |
|---|---|---|---|
| Suivre | le joueur se déplace | vole avec lui ; à environ **1,5 fois** sa vitesse quand elle en est loin | [W] |
| Récolter | joueur dans un champ | va sur une fleur proche, reste le temps de sa « durée de collecte » (2 à 6 s), prend son pollen, change de fleur. Coût : 1 énergie | [W], déroulé [D] |
| Attaquer | un mob menace le joueur | tire un petit « laser » rouge (dard) sur le mob. Coût : 1 énergie par attaque | [W] |
| Produire un token | pause après un mouvement (cueillir, attaquer, tourner) | pirouette avec étincelles blanches (vertes si le coup sera critique), puis le token apparaît. Gratuit en énergie | [W] |
| Ne rien faire | ni collecte, ni combat, ni conversion | certaines capacités ont un contexte « Idle » (Puppy Love, Baby Love) | [W] |
| Convertir | joueur sur la plateforme de sa ruche, « Make Honey » | fait des navettes joueur vers ruche ; chaque voyage change du pollen en miel. Être plus près de la ruche accélère. Quitter la plateforme ou sauter haut arrête tout | [W] |
| Dormir | énergie à 0 | rentre à **0,5 fois** sa vitesse, reste 30 s dans sa case (particules « Z »), puis revient | [W] |
| Mort du joueur | | toutes rentrent et dorment, sans regagner d'énergie par un simple reset | [W] |
| Rappel | joueur trop loin | les abeilles reviennent en ignorant fleurs et mobs | [W] |

Contradiction relevée : la page Bees donne 15 s de repos après la mort, les pages Energy et Stats 30 s (15 s pour la seule Shocked Bee). Retenir 30 s [D].

Le joueur ne donne **aucun ordre** aux abeilles : ni cible, ni rappel, ni formation. Il les dirige uniquement par sa **position** [D].

### 1.2 Une abeille de départ, seconde par seconde [D]

Basic Bee niveau 1 (énergie 20, vitesse 14, 10 pollen / 4 s, 80 miel / 4 s, attaque 1).

| t | Action |
|---|---|
| 0 s | suit le joueur qui entre dans le champ |
| 0 à 1 s | part vers une fleur voisine |
| 1 à 5 s | cueille, 10 pollen (hors trajet), énergie 19 |
| 5 s et suivantes | change de fleur et recommence |
| environ 80 à 100 s | 20 cueillettes faites : énergie 0, message « out of energy », rentre |
| + 30 s | dort, puis revient |

Ordre de grandeur : elle travaille environ les trois quarts du temps. Les trajets exacts ne sont pas documentés **[NV]**.

### 1.3 Statistiques et niveaux

| Statistique | Ce qu'elle change | Effet du niveau (par niveau au-dessus de 1) |
|---|---|---|
| Vitesse | déplacement **et** cadence de cueillette, d'attaque, de conversion, donc aussi fréquence des tokens | +3 % |
| Énergie | nombre d'actions avant de dormir | +5 % |
| Collecte | pollen par cueillette | +5 % (page Bond, qui cite le code de décembre 2024) ou +10 % (page Stats) : **contradiction** |
| Conversion | miel par voyage | +10 % |
| Attaque | dégâts par coup | **aucun** ; le niveau sert seulement à ne pas rater |

Gifted : collecte, conversion et attaque x1,5 [W].

Attaque : `(base + bonus additifs) x multiplicateurs x 1,5 si gifted`. Bonus : Rage +1 par pile (max +4), bottes +1 à +3, gants de couleur, dard (Stinger) x1,5 pendant 30 s [W].

## 2. Capacités et tokens

### 2.1 Règle d'apparition

Chaque capacité a une recharge, un délai entre essais et une chance. Temps moyen théorique par abeille = `recharge + délai / chance` [W, texte du wiki]. Le module d'affichage calcule `recharge + délai x (1/chance - 1)` : la vraie valeur est entre les deux **[NV]**. La vitesse de l'abeille et la stat « Ability Rate » l'accélèrent, et une seule capacité sort par pause.

« Vie » = secondes avant que le token disparaisse s'il n'est pas ramassé (champ `Dur` du module, affiché par le wiki comme durée avant disparition). Cela comble le point [NV] du premier document.

### 2.2 Par effet

| Famille | Token | Effet | Durée du buff | Fréquence moyenne (1 abeille) | Vie au sol | Contexte |
|---|---|---|---|---|---|---|
| Récolte instantanée | Bombes (rouge, bleue, toutes) | pollen sur 13 cases (29 pour « + ») | instantané | 24 s | 4 s | collecte |
| Multiplicateur de pollen | Boost rouge / bleu / blanc | x1,2 de la couleur, 10 piles (x3) | 15 s | 18 s | 4 s | collecte |
| | Inspire (gifted) | pollen x2, 50 piles (x51) | 5 s | 560 s | 8 s | collecte |
| | Baby Love | pollen x2, butin +50 % | 30 s | 105 s | 8 s | tous |
| | Bear Morph | pollen x2, vitesse et saut | 30 s | 75 s | [NV] | |
| Zone au sol | Pollen Mark | pollen x1,5 dans le cercle, 3 liables | 7 s (+0,2 par niveau) | 40 s | 8 s | collecte |
| | Honey Mark | conversion x1,25 + liens de conversion | 7 s | 40 s | 8 s | collecte |
| Mobilité | Haste | vitesse joueur x1,1, 10 piles (x2) | 20 s | 18 s | 4 s | combat (étiquette) |
| Critique / combat | Focus | critique +3 %, 10 piles | 20 s | 18 s | 4 s | collecte, combat |
| | Melody | puissance critique +100 % | 30 s | 90 s | 8 s | collecte, combat |
| | **Rage** | attaque +1, 4 piles | 45 s | 56 s | 24 s | **combat seul** |
| | **Impale** | pointes = niveau, sur les ennemis à 75 studs | instantané | 31 s | 24 s | **combat seul** |
| | **Mind Hack** | étourdit 3 ennemis ou plus 3 s, +25 % dégâts subis, moitié sur les boss | 3 s | 96 s | 16 s | **combat seul** |
| | Tornado | consomme les piles de Haste, ramasse pollen et tokens, blesse les mobs | 10 s et plus | 110 s | 24 s | collecte, combat |
| Miel | Honey Gift (+) | 100 (250) x niveau² miel | instantané | 360 s | 10 s | |
| Ramassage | Token Link | active tous les autres tokens au sol, 25 + 10 x niveau miel chacun | instantané | 20 s | 4 s | collecte, combat |
| Signature (gestes) | Target Practice | 3 cibles à traverser à pied, puis tir | | 48 s | 8 s | collecte, combat |
| | Triangulate | triangle joueur / abeille / token, ramasse dedans après 3 s | | 50 s | 4 s | collecte |
| | Fuzz Bombs | boules errantes à toucher | 8 s | 50 s | 4 s | collecte |
| | Inferno | 6 flammes + 2 abeilles temporaires | 15 s et plus | 60 s | 4 s | collecte, combat |
| | Fetch | balle à se renvoyer avec l'abeille | | 150 s | 8 s | collecte |
| Cadeau collectif | Festive Gift, Surprise Party, Map Corruption | effet pour tout le serveur | | 480 à 720 s | 24 s | collecte |

Sources : [module de données](https://bee-swarm-simulator.fandom.com/wiki/Module:Ability_Tokens/data), [Ability Tokens](https://bee-swarm-simulator.fandom.com/wiki/Ability_Tokens), [Buffs & Debuffs](https://bee-swarm-simulator.fandom.com/wiki/Buffs_%26_Debuffs). Les données techniques du wiki datent pour partie du 19 décembre 2024.

**Lecture [D]** : la plupart des tokens ne vivent que **4 secondes**. Avec 30 abeilles il y en a en permanence : le jeu actif est un « attrape ce que tu peux », pas une collecte exhaustive. Les tokens de combat vivent plus longtemps (24 s), car le joueur est occupé à esquiver.

## 3. Familles de rôles

Le jeu **n'affiche aucun rôle** : il montre rareté, couleur, statistiques et capacités [W]. Les rôles sont une grille des joueurs.

| Rôle | Ce qui le signale | Exemples (collecte par s ; conversion miel/s au niveau 1) | Marque |
|---|---|---|---|
| Collecte | gros pollen / s, bombes | Fuzzy 16,7 ; Festive 10 ; Demon 8,75 ; Puppy 6,25 ; Bumble 4,5 (Basic : 2,5) | chiffres [W], classement [D] |
| Conversion | gros miel / s, Honey Mark | Diamond 250 ; Honey 180 ; Gummy 175 ; Festive 150 ; Vector 144 ; Demo 82 (Basic : 20) | idem |
| Combat | attaque élevée, Rage, Impale | Lion 10 ; Vicious 9 ; Demon 8 ; Precise 8 ; Cobalt et Crimson 7 ; Brave 6 (Basic : 1 ; Baby : 0) | idem |
| Support / tokens | buffs au joueur | Music (Melody, Focus, Link), Baby (Baby Love), Looker (Focus), Hasty et Shocked (Haste), Rad et Cool (Boost), Stubborn et Carpenter (Marks) | capacités [W] |
| Endurance | ne dort pas ou peu | Photon et Exhausted (illimitée), Lion et Buoyant (60) | [W] |
| Couleur | +50 % sur les fleurs de sa couleur | équipes rouge, bleue, blanche | [W] |

Sources : fiches de chaque abeille, ex. [Lion Bee](https://bee-swarm-simulator.fandom.com/wiki/Lion_Bee), [Bee Attack](https://bee-swarm-simulator.fandom.com/wiki/Bee_Attack).

Écarts avec le premier document : Bumble Bee a 40 d'énergie selon sa fiche (pas 50) ; Lion Bee 10 d'attaque (pas 9) et 180 miel / 2 s dans son gabarit (160 dans son texte).

## 4. Composer une ruche

| Stade | Ce que font les joueurs | Marque |
|---|---|---|
| 1 à 15 abeilles | remplacer les Basic par mieux (gelée), sans plan | [S] |
| 15 à 25 | mélange des trois couleurs (les quêtes les demandent toutes), quelques porteuses de bombes, Haste, Focus, Boost | [S] |
| 25 à 40 | abeilles événement, début de collection gifted | [S] |
| Fin (43 à 50) | choix d'une couleur, souvent décidé par le tirage de l'amulette étoile | [S] |

| Voie | Style | Marque |
|---|---|---|
| Bleue | bulles, la plus accessible | [S] |
| Rouge | flammes et cibles, demande de jouer activement | [S] |
| Blanche | zones et bombes, puissante et chère | [S] |

Règles structurantes [W] : les doublons sont permis mais les bonus gifted ne se cumulent qu'entre espèces différentes ; les gates comptent les abeilles, certains dispositifs comptent les **types** (4 ou 8 légendaires, 3 mythiques) ; changer le type garde le niveau. Il n'y a pas de limite d'équipe : **toutes** les abeilles de la ruche sortent, il n'y a donc pas de « deck de combat » à préparer. Les guides se contredisent sur les compositions précises : à prendre comme tendance.

Sources : [guide de progression](https://www.ofzenandcomputing.com/bee-swarm-simulator-progression-guide/), [builds](https://findingdulcinea.com/best-hive-builds-in-bee-swarm-simulator/).

## 5. Le combat

### 5.1 Déroulé

1. Le joueur entre dans la zone d'un gardien ; le mob le repère (certains débordent un peu du champ : araignée, mante, loup-garou) [W].
2. Les abeilles attaquent d'elles-mêmes dès que le mob les « inquiète » (quand il attaque ou qu'on est assez près) [W].
3. Le mob **s'arrête, vise, puis bondit sur la position visée**. Bouger après la visée le fait frapper dans le vide [W].
4. Chaque coup d'abeille touche ou rate (« miss ») selon l'écart de niveau.
5. Mort du mob : anneau de tokens de butin au sol, lien (bond) pour les abeilles, points de combat.
6. Mort du joueur : sac vidé, abeilles au lit ; King Beetle retrouve tous ses PV [W].

### 5.2 Toucher et rater

`chance = 1 / 2^(niveau mob - niveau abeille)`, 100 % si l'abeille a au moins le niveau du mob [W].

| Écart | 0 ou moins | 1 | 2 | 3 | 6 |
|---|---|---|---|---|---|
| Chance | 100 % | 50 % | 25 % | 12,5 % | 1,6 % |

Critiques : dégâts x2 à la base, plus avec la puissance critique [W]. Le niveau du mob est affiché à côté de son nom ; « MISS » s'affiche à l'écran quand un coup rate [M].

### 5.3 Ce que fait le joueur

| Action | Effet | Marque |
|---|---|---|
| Sauter en continu | la plupart des gardiens de champ se figent et n'attaquent plus. Le wiki le classe comme **glitch**. Il faut que les abeilles aient commencé à attaquer avant ; ne marche pas sur les boss à antre ni les spéciaux | [W] |
| Tourner autour, stop puis départ | fait rater le bond | [W] |
| Se mettre derrière un obstacle | le mob rebondit ou reste coincé, les abeilles tuent | [W] |
| Parachute / planeur | esquive, les mobs perdent le joueur en l'air | [W] |
| Sauter par-dessus une pointe | les pointes du frelon rebelle ne touchent qu'à leur base | [W] |
| Rester à bonne distance | trop loin, les abeilles lâchent le combat pour suivre ; trop près, on prend les dégâts | [W] |
| Ramasser les tokens de combat | Rage, Focus, Melody, Haste, Link | [W] |
| Objets | dard x1,5 attaque 30 s ; noix de coco (gros dégâts au crabe) | [W] |
| Frapper soi-même | impossible, l'outil ne blesse pas | [W, tutoriel] |

Défense : réduit les dégâts en pourcentage, maximum 60 % (100 % pendant 10 s avec un passif précis) [W]. PV du joueur et régénération : **[NV]** (vraisemblablement les 100 PV standard de Roblox [M]).

### 5.4 Mobs de champ

| Mob | Niveau | PV | Dégâts | Butin garanti | Points | Bond | Retour |
|---|---|---|---|---|---|---|---|
| Ladybug | 1 à 3 | 12 / 20 / 28 | 15 | ~75 miel en 4 tokens | 1 | 5 | 5 min |
| Rhino Beetle | 1 à 3, 5 | 10 / 16 / 22 / 34 | 18 | ~75 miel | 1 | 5 | 5 min |
| Spider | 4 | 100 | 20 | 1 000 miel | 10 | 40 | 30 min |
| Mantis | 4 à 6 | 115 / 140 / 165 | 20 | 250 miel | 5 | 25 | 20 min |
| Scorpion | 5 à 6 | 170 / 200 | 25 | ~1 000 miel | 5 | 25 | 20 min |
| Werewolf | 7 | 250 | 35 | 5 000 miel | 25 | 75 | 1 h |

Butin possible (tirage en plus) : tickets (2 % sur les coccinelles, 25 % sur l'araignée, 50 % sur le loup-garou), fruits, friandises, gelées, et très rarement des œufs. La « Loot Luck » donne des tirages supplémentaires. Une page Werewolf donne aussi 50 points, 50 000 miel et 750 bond : contradiction interne.

Réapparition : affichée par un chrono ; le mob revient 5 à 10 s après zéro ; -15 % avec une Vicious Bee gifted.

Temps de combat indicatif [D, hors esquive et ratés] : coccinelle niveau 1 (12 PV) contre une seule Basic (1 dégât, environ un coup toutes les 4 s si la cadence d'attaque suit celle de la collecte, **[NV]**) = environ 50 s ; avec 5 abeilles, une dizaine de secondes.

### 5.5 Boss et défis

| Boss | Niveau / PV | Attaque et particularité | Limite | Butin | Retour |
|---|---|---|---|---|---|
| King Beetle | 7 / 2 500 | charge visée, 40 dégâts, halo dangereux au contact | PV remis à zéro si mort | miel, gelées, tickets, 500 bond, amulette 1/7 | 24 h |
| Tunnel Bear | 9 / 10 000 | avance lentement dans un tunnel qui se resserre, tue en un coup | 2 min 30 | miel, 1 000 bond, œuf gifted à la première victoire | 48 h |
| Coconut Crab | 12 / 250 000 | pinces (40, 21 coups), noix tombantes (150) ; contact 180 | 2 h, quitter remet à zéro | butin éparpillé, qualité selon le temps | 36 h |
| Mondo Chick | 8 / 300 000 | contact 75, se cache dans son œuf (bloque les coups) ; public | 15 min, perd 333 PV/s | bénédiction x1 à x10 selon la vitesse | chaque heure |
| Commando Chick | 3 à 25 / 150 à 10 M | grenades (50), œuf ; niveau monte à chaque victoire | PV conservés | paliers garantis (5e, 10e, 50e capture...) | 30 min |
| Stump Snail | 6 / 30 M | tourne en rond, ne vise pas | PV conservés | | 96 h |
| Rogue Vicious Bee | 1 à 12 | pointes annoncées par des cercles rouges (40, 50 si gifted) | repart si personne | dards, miel selon dégâts, 50+ bond | 10 à 30 min |
| Wild Windy Bee | niveau² x 250 + 250 | tornades, puis rafale qui éjecte (zone rouge 1 s avant) | 5 min, change de champ à chaque défaite | part selon les dégâts infligés, limite par jour | cycles nuit |
| Aphid | 1 à 20 | suit lentement le joueur ; public | 30 s | cires, dards, etc. | dans les feuilles (1/107) |

Ant Challenge (fourmis) : les abeilles se concentrent sur une fourmi à la fois, **la plus proche du joueur** : se rapprocher d'une cible est le seul moyen de la désigner [W]. Fourmis 40 dégâts (géante 60), traînées de feu 30, tondeuses 50.

Puffshroom : on le « combat » en **récoltant** autour, pas en attaquant.

Sources : [Mobs](https://bee-swarm-simulator.fandom.com/wiki/Mobs), [Bee Attack](https://bee-swarm-simulator.fandom.com/wiki/Bee_Attack), [Bond](https://bee-swarm-simulator.fandom.com/wiki/Bond), [System Page](https://bee-swarm-simulator.fandom.com/wiki/System_Page), [Ladybug](https://bee-swarm-simulator.fandom.com/wiki/Ladybug), [Rhino Beetle](https://bee-swarm-simulator.fandom.com/wiki/Rhino_Beetle), [Spider](https://bee-swarm-simulator.fandom.com/wiki/Spider), [Mantis](https://bee-swarm-simulator.fandom.com/wiki/Mantis), [Scorpion](https://bee-swarm-simulator.fandom.com/wiki/Scorpion), [Werewolf](https://bee-swarm-simulator.fandom.com/wiki/Werewolf), [King Beetle](https://bee-swarm-simulator.fandom.com/wiki/King_Beetle), [Tunnel Bear](https://bee-swarm-simulator.fandom.com/wiki/Tunnel_Bear), [Coconut Crab](https://bee-swarm-simulator.fandom.com/wiki/Coconut_Crab), [Mondo Chick](https://bee-swarm-simulator.fandom.com/wiki/Mondo_Chick), [Commando Chick](https://bee-swarm-simulator.fandom.com/wiki/Commando_Chick), [Rogue Vicious Bee](https://bee-swarm-simulator.fandom.com/wiki/Rogue_Vicious_Bee), [Wild Windy Bee](https://bee-swarm-simulator.fandom.com/wiki/Wild_Windy_Bee), [Aphid](https://bee-swarm-simulator.fandom.com/wiki/Aphid), [Ants](https://bee-swarm-simulator.fandom.com/wiki/Ants), [Parachute](https://bee-swarm-simulator.fandom.com/wiki/Parachute)

## 6. Les décisions réelles du joueur [D]

| Échelle | Décision | Poids |
|---|---|---|
| Secondes | quel token aller chercher avant ses 4 s ; rester sous une zone ou courir ; entretenir une pile (Boost, Focus) | fort en milieu et fin de partie |
| Secondes (combat) | où se placer : esquiver sans sortir de portée des abeilles ; sauter | moyen ; nul sur les petits mobs une fois au niveau |
| Minutes | quel champ (couleur, quête, lien des abeilles) ; rentrer maintenant ou continuer ; combattre avec un sac plein (risque de tout perdre) | moyen |
| Heures | nourrir qui ; transformer quelle abeille (risque de perdre un gifted) ; acheter emplacement, outil ou sac | fort et irréversible |
| Jours | couleur, abeilles événement, horaires des boss | fort, fin de partie |

Ce que le joueur **ne décide pas** : la cible des abeilles, leur répartition, leur repos, le déclenchement des capacités, l'équipe emmenée.

## 7. Ce qu'un joueur de 9 ans en comprend [M, hypothèse à tester]

Aucune étude ni observation trouvée : tout ce tableau est mon estimation.

| Compris vite | Pourquoi |
|---|---|
| mes abeilles me suivent et travaillent toutes seules | visible |
| je marche sur les bulles qui brillent | un geste, effet immédiat |
| sac plein, je rentre à la ruche | message explicite |
| « Zzz » : mon abeille est fatiguée | image universelle |
| les monstres me font perdre mon pollen, mes abeilles me défendent | 3 pages du tutoriel |
| plus d'abeilles, ça ouvre des portes | chiffre sur la porte |
| abeille rare ou dorée = mieux | couleur de la case |
| je saute et je cours pour ne pas me faire toucher | réflexe Roblox |

| Compris mal ou pas du tout | Pourquoi |
|---|---|
| pourquoi « MISS » | la règle de niveau n'est expliquée nulle part à l'écran (les 36 pages du tutoriel n'en parlent pas [W]) |
| effet de chaque token | 30 icônes et plus, sans texte au ramassage |
| rôles (collecte, conversion, combat) | jamais nommés ; il faut ouvrir la fiche et comparer des chiffres |
| couleur des abeilles et des fleurs | +50 % invisible |
| empilement des buffs, critiques, conversion instantanée | multiplications |
| transformer une abeille peut faire pire | irréversible et aléatoire |

Il choisit probablement ses abeilles sur **l'apparence et la rareté**, pas sur le rôle [M].

## 8. Pistes pour notre jeu [D]

- Rôle affiché par une icône et un mot sur chaque compagnon (ramasse, fabrique, défend, aide).
- Un seul état de fatigue visible, sans chiffre d'énergie.
- Ratés expliqués sur place (« trop fort : monte ton abeille niveau 4 ») plutôt qu'une probabilité cachée.
- Attaques de mobs annoncées au sol, saut et esquive voulus et non hérités d'un glitch.
- Peu de types de tokens au début, durée de vie plus longue que 4 s sur mobile.

## 9. Non vérifié

- Cadence d'attaque d'une abeille, portée d'attaque, temps de trajet : **[NV]**.
- PV du joueur, régénération : **[NV]**.
- Affichage exact du « miss » et comportement visuel pendant le combat : non observés.
- Pages NamuWiki et blog de conseils Fandom refusées à la lecture (403, 402) ; seuls des résumés de recherche.
- Formule de fréquence des tokens : deux versions sur le wiki.
- Valeurs en partie datées de décembre 2024.
