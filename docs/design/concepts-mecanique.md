# Concepts partis des mécaniques

22 décembre 2026. Propositions à arbitrer, rien n'est décidé. Sources internes : `docs/research/` (mécaniques, progression, marché, direction artistique de Bee Swarm Simulator, « BSS » ci-dessous).

**Marquage** : **[V]** vérifié (source ou relevé), **[Sim]** simulation grossière faite pour ce document, **[E]** estimation ou jugement de conception, à tester.

## 1. Résumé

- La boucle de BSS tient par sa structure (troupe visible, sac, base, portes). Ses points faibles sont le **geste** (maintenir un clic), le **temps mort** (attendre à la ruche) et la **fin de partie** (plus de zéros, même geste).
- 8 boucles comparées. Deux retenues, qui réparent des maillons différents :

| | Concept 1 : **La Ronde** | Concept 2 : **Le Grand Transport** |
|---|---|---|
| Verbe | encercler | porter à plusieurs |
| Règle en une phrase | « Ta troupe te suit en file : ferme un cercle, tout ce qui est dedans est à toi. » | « Plus vous êtes nombreux, plus gros est ce que vous rapportez. » |
| Ce qu'il réinvente | la récolte, la conversion, la composition | la capacité, le retour, les portes, la base |
| Univers | apprenti sorcier et champignons qui dansent | boutons de couture vivants dans une maison géante |

- **Recommandation : La Ronde**, sous réserve d'un prototype du geste sur téléphone. Le Grand Transport est le plan B le plus sûr, mais le moins neuf : Pikmin et Tinykin existent hors de Roblox.

## 2. Diagnostic maillon par maillon

| Maillon BSS | Fort | Faible ou daté | Autres verbes et structures possibles |
|---|---|---|---|
| **Récolte active** (maintenir le clic) | la forme de l'outil change la façon de bouger | aucun choix dans le geste, donc facile à confier à une macro | encercler ; rouler ; viser et faire rebondir ; soulever à plusieurs |
| **Tokens au sol** | la troupe crée des petites décisions chaque seconde | illisible à 50 abeilles ; ramassage pénible au pouce | le pouvoir part au moment du geste du joueur ; une seule grosse opportunité à la fois |
| **Troupe autonome** | spectacle, attachement | le joueur ne commande rien ; la 37e abeille ne se remarque pas | la troupe **est** l'outil (file, équipe de porteurs, tour, projectiles) |
| **Composition** | 46 espèces, une seconde collection (gifted) | surtout des additions de bonus invisibles | la place dans la file ; un rôle choisi par trajet ; peu de vedettes, beaucoup de figurants |
| **Couleurs rouge / bleu / blanc** | donne un style de jeu | enferme dans un camp, coûteux à changer | différencier les champs par leur **disposition** plutôt que par un bonus |
| **Capacité** | rythme, objectif simple | un mur : le jeu dit « stop » | sac porté visiblement par la troupe ; bras occupés ; « encore un peu ou je rentre ? » |
| **Retour à la base** | respiration, vitrine sociale | trajet identique mille fois | descente, vol, raccourcis construits, convoi qui rentre seul |
| **Conversion** | plaisir du compteur qui monte | attendre debout sans rien faire | convertir **avec le même geste** ; l'objet rapporté construit la base |
| **Dépenses** | toujours un achat proche | boutiques de murs de chiffres | un achat = un changement visible (troupe plus longue, objet plus gros) |
| **Portes à N abeilles** | un seul nombre, lisible par un enfant | arbitraire ; plus aucune porte après 35 | porte physique : cercle assez grand, assez de bras |
| **Monstres** | danger léger, pas de combat à apprendre | rôle passif, on tourne en attendant | encercler ; faire lâcher ; se figer |
| **RNG** | jackpots mémorables | relance qui peut dégrader, 1/12 000, pas de pitié trouvée | doublon = niveau ; jauge de chance garantie ; jamais de perte |
| **Grind tardif** | but à très long terme | le geste ne change plus ; emplacements jusqu'à x2,8 | de nouvelles figures, de nouveaux trajets, des objectifs à plusieurs |
| **AFK** | jeu de fond confortable | macros massives | automatisation officielle, plus faible que le jeu actif |
| **Multijoueur** | aucune friction | on joue à côté, pas ensemble | gestes qui s'additionnent sans se parler |

**À garder tel quel** : la troupe qui grandit à l'écran, le nombre unique qui ouvre la carte, le butin individuel, les trois horloges (secondes, minutes, heures).

**Principe retenu** : ne changer que **trois règles au maximum** par rapport à BSS. Le reste doit rester familier.

## 3. Huit boucles

Chaque boucle garde : zones, troupe, retour à la base, dépenses, collection, quêtes, monstres.

1. **La Ronde (encercler).** La troupe suit en file. Croiser sa propre file ferme un cercle : tout l'intérieur est récolté. Plus la troupe est longue, plus le cercle peut être grand. À la base, on danse autour d'un chaudron pour vider la troupe.
2. **La Boule (rouler).** La troupe pousse une boule qui grossit. La boule est le sac. La base est en bas de la pente : le retour est une descente, la boule éclate à l'arrivée. Traverser plusieurs champs ajoute des couches qui multiplient la valeur.
3. **La Tour (empiler).** La troupe s'empile sur la tête du joueur. Plus haut = on atteint des fruits plus hauts, mais on vacille.
4. **La Volée (viser).** On lance toute la troupe d'un geste ; elle ricoche sur les cibles et revient chargée.
5. **Le Relais (placer).** On aligne la troupe entre le champ et la base ; la marchandise passe de main en main. Le retour disparaît, on prolonge la chaîne.
6. **La Marée (partir à temps).** La mer se retire, tout le monde récolte sur le fond, la mer revient et tout le monde rentre. La limite est le temps, pas un sac.
7. **Le Grand Transport (porter à plusieurs).** Chaque objet affiche le nombre de bras requis. La troupe le soulève et le rapporte. La capacité est le nombre de bras libres.
8. **L'Orchestre (en rythme).** Chaque membre joue une note ; récolter sur le temps multiplie le gain.

### Évaluation [E]

Notes sur 5, jugement de conception. BSS sert de témoin.

| Boucle | Compris en 30 s | Profondeur à 100 h | Mobile | Serveur (6 joueurs, centaines d'unités) | Originalité | Total |
|---|---:|---:|---:|---:|---:|---:|
| *Témoin BSS* | 4 | 5 | 3 | 4 | 1 | *17* |
| **1. Ronde** | 5 | 4 | 4 | 5 | 5 | **23** |
| **7. Grand Transport** | 5 | 5 | 4 | 4 | 3 | **21** |
| 2. Boule | 5 | 3 | 4 | 5 | 2 | 19 |
| 6. Marée | 4 | 3 | 4 | 5 | 3 | 19 |
| 4. Volée | 4 | 4 | 4 | 2 | 4 | 18 |
| 5. Relais | 3 | 4 | 3 | 4 | 4 | 18 |
| 3. Tour | 5 | 3 | 2 | 4 | 3 | 17 |
| 8. Orchestre | 4 | 3 | 2 | 3 | 4 | 16 |

### Pourquoi les autres sont écartées

- **Boule** : c'était une favorite. Une recherche a trouvé plusieurs jeux Roblox de boule de neige qui grossit puis dévale ([My Snowball](https://www.roblox.com/games/117389296130739/My-Snowball), [Snowballer](https://www.roblox.com/games/6048370697/Snowballer), deux « Roll a Snowball! ») **[V]**. À recycler : « plus gros = plus lent mais mieux payé ».
- **Marée** : impose le même rythme à des joueurs de niveaux différents, et punit celui qui arrive au mauvais moment. Bonne idée d'**événement**, pas de boucle.
- **Volée** : des centaines de rebonds à vérifier côté serveur, ou une confiance dangereuse au client.
- **Relais** : devient un jeu d'automatisation ; on perd l'aller-retour.
- **Tour** : une tour de 40 sort de l'écran du téléphone.
- **Orchestre** : dépend du son et de la latence ; beaucoup d'enfants jouent sans son **[E]**.

## 4. L'univers qui rend la mécanique évidente

### Pour la Ronde

Questions posées à chaque univers : pourquoi une file ? pourquoi un cercle ? pourquoi le contenu est-il récolté ? pourquoi tourner à la base ?

| Univers | File | Cercle | Récolte | Base | Verdict |
|---|---|---|---|---|---|
| **Champignons et apprenti sorcier** | farandole | rond de sorcière, cercle magique | la magie fait jaillir ce qui est dedans | danser autour du chaudron | **4 sur 4** |
| Lanternes, feux follets | procession | cercle de lumière | faible | feu de camp | esprit proche, visages difficiles |
| Petit train | wagons | boucle de rail | un train n'attrape pas l'intérieur | gare | bonne capacité, mauvais cercle |
| Fanfare | défilé | faible | faible | kiosque | la musique attire un autre jeu |
| Chien et moutons | non | encercler un troupeau | oui | enclos | la troupe serait la proie |

Le rond de sorcière est réel : des champignons poussent en cercle, et le folklore y voit des danses de fées (îles Britanniques) ou de sorcières (Allemagne) ([Fairy ring](https://en.wikipedia.org/wiki/Fairy_ring), [folklore](https://theherbalacademy.com/blog/mushroom-folklore-fairy-rings/)) **[V]**. Un enfant qui ne connaît pas la légende comprend quand même « cercle magique » et « chaudron ».

Marché : la recherche « mushroom » montre un jeu dédié à environ 730 joueurs (Mushrooming) et pas d'essaim ; côté potions, Wacky Wizards à environ 435 **[V, instantané du 22/12]**. Place libre, attrait non prouvé.

### Pour le Grand Transport

| Univers | Pourquoi porter à plusieurs | Pourquoi rapporter | Verdict |
|---|---|---|---|
| **Boutons vivants dans une maison géante** | tout est énorme pour eux | ils bâtissent leur village avec nos objets perdus | **évident, chaque objet est déjà connu de l'enfant** |
| Déménageurs de l'espace | caisses lourdes | livraison | objets sans charme |
| Pirates miniatures | coffres | trésor | lisible, mais déjà vu |
| Fourmis | naturel | fourmilière | thème qui se remplit vite, trop près de BSS |

Le bouton de couture a un avantage rare : **ses trous sont déjà des yeux**. Un disque, deux trous, deux jambes : le personnage existe.

## 5. Concept 1 : La Ronde

*Titre de travail : « Farandole » en français, « Toadstool Parade » en anglais. Éviter « Magic Mushroom » (double sens lié à la drogue).*

### Pitch

Tu es apprenti sorcier. Tes champignons te suivent en dansant. **Ferme le cercle : tout ce qui est dedans jaillit dans leurs chapeaux.** Rentre danser autour de ton chaudron pour en faire de l'élixir, et agrandis ta farandole.

### Les trois règles nouvelles

1. **Ferme un cercle avec ta file, tu récoltes l'intérieur.** Marcher suffit : pas de bouton de récolte.
2. **Les chapeaux sont le sac.** Ils se remplissent à vue. Pleins, on va tourner autour du chaudron : chaque champignon verse en passant.
3. **Touche une vedette pour fermer : elle lance son pouvoir, puis se repose.** Jusqu'à 5 vedettes, plus grosses et brillantes. La troisième règle n'arrive qu'après 10 minutes environ.

### Ce que la simulation a changé [Sim]

Champ de 90 x 70 studs, vitesse 20 studs/s, repousse 60 s, file de `14 + 2,5 x champignons` studs, joueur-robot qui choisit bien ses cercles. Ordres de grandeur seulement.

| Champignons | Longueur de file | Diamètre max du cercle | Temps par ronde |
|---:|---:|---:|---:|
| 3 | 21,5 | 6,8 | 1,4 à 2,1 s |
| 10 | 39 | 12,4 | 2,3 à 2,7 s |
| 25 | 76,5 | 24,4 | 4,6 à 4,8 s |
| 40 | 114 | 36,3 | 6,5 à 6,6 s |

- **Tourner sur place ne paie pas** : 3 à 11 fois moins que de se déplacer, car le sol s'épuise. La macro la plus bête est donc faible sans règle spéciale.
- **Idée rejetée** : au départ, chaque champignon ajoutait ou multipliait selon son ordre dans la file. Résultat : la ronde complète gagnait toujours, et l'ordre changeait son gain de moins de 10 %. Fausse profondeur.
- **Règle retenue (vedettes)** : avec 25 ou 40 champignons, varier la vedette qui ferme rapporte **23 à 64 % de plus** que toujours fermer au bout. À 10 champignons, 4 à 40 %. Le joueur attentif est récompensé, le joueur distrait avance quand même.
- **Limite restante** : dans un champ uniforme, les vedettes placées près de la tête servent peu ou pas, et les grouper en queue reste meilleur (environ +6 à +13 % à 40). Les petits cercles doivent donc être utiles autrement : touffes serrées, rochers, monstres rapides, pouvoirs de nature différente.

### Seconde par seconde (champ, 10 champignons)

| Temps | Joueur | Retour |
|---|---|---|
| 0 s | voit une touffe dense | elle scintille |
| 0 à 2 s | la contourne au joystick | la file dessine une traînée claire |
| 2 s | choisit : fermer court, ou aller toucher la vedette en 6e position | la vedette prête brille |
| 2,3 s | touche la file | flash, « pop » en cascade, les ingrédients sautent dans les chapeaux |
| 2,3 à 3 s | se dirige vers la suivante | gros chiffre unique, la vedette bâille et se repose |

Sur mobile : un seul pouce. La fermeture est aimantée vers la vedette la plus proche (tolérance généreuse).

### Minute par minute

1. 20 à 60 s de rondes, chapeaux de plus en plus remplis.
2. Un crapaud approche : s'il traverse la file, il la **coupe**. Les champignons détachés s'assoient ; il suffit de repasser les chercher. L'encercler complètement le chasse et donne du butin.
3. Retour au chaudron. Un à deux tours : 2 à 6 s selon la longueur **[E]**. La potion change de couleur, le compteur monte.
4. Achat ou quête, puis on repart avec une file un peu plus longue.

### Une session de 25 minutes

| Moment | Contenu |
|---|---|
| 0 à 2 min | récolte du chaudron laissé hors ligne (plafonné), choix d'une quête |
| 2 à 12 min | 6 à 8 allers-retours, 1 ou 2 spores (nouveaux champignons) |
| 12 à 15 min | **Grande Ronde** : un champignon géant pousse ; les files de plusieurs joueurs forment ensemble le cercle. Seul, on y arrive en plusieurs fois |
| 15 à 25 min | nouvelle zone, ou réglage des vedettes, et un objectif visible pour demain |

### Premières minutes

| Temps | Étape |
|---|---|
| 0 à 15 s | 3 champignons dorment en ligne ; marcher dessus les réveille, ils suivent |
| 15 à 30 s | un cercle en pointillé au sol, une touffe au milieu. Première ronde |
| 30 à 90 s | chapeaux pleins, flèche vers le chaudron, première danse |
| moins de 4 min | premier achat ; moins de 5 min : 4e champignon |
| vers 10 min | première vedette ; 10 à 15 min : première porte |

### Champs : chacun demande une autre ronde

| Zone | Disposition | Geste demandé |
|---|---|---|
| Clairière | touffes rondes | cercles simples |
| Potager de la sorcière | longues rangées | ovales étirés |
| Mare aux crapauds | nénuphars, crapauds rapides | cercles courts et vifs |
| Bois de pierres | rochers à contourner | se faufiler |
| Prairie de lune | grand espace, ingrédients qui dérivent | très grands cercles |
| Marais brumeux | trésors enfouis | deux tours au même endroit |

La porte est physique : **un anneau de pierres à encercler**. Si la file est assez longue, il s'ouvre. Le nombre de champignons requis est écrit dessus.

### Troupe

- Forme : **un pied en capsule, un chapeau, un visage**. Lisible à 30 pixels par la couleur et la forme du chapeau (dôme, cône, plat, cloche, frisé).
- Pleine charge : le chapeau déborde. Repos : yeux fermés. Vedette : 1,5 fois plus grosse, halo.
- 40 champignons maximum. Environ 25 espèces au lancement **[E]**.
- Un pouvoir par espèce, en un verbe :

| Vedette | Pouvoir quand elle ferme |
|---|---|
| Doublon | la ronde compte double |
| Printemps | l'intérieur repousse tout de suite |
| Aimant | attire aussi ce qui est juste autour |
| Boum | repousse les monstres proches |
| Ressort | toute la file accélère quelques secondes |

- Doublon d'espèce = un niveau. Version « lumineuse » (seconde collection) garantie par une jauge. Rien ne se perd jamais.

### Long terme

| Heures [E] | Ce qui change dans le geste |
|---|---|
| 0 à 2 | cercles, chaudron, 2 zones |
| 2 à 10 | 3 puis 5 vedettes, balai volant pour rentrer plus vite |
| 10 à 40 | figure du **Huit** (deux cercles d'un coup) |
| 40 à 100 | figure du **Double tour** (trésors enfouis), recettes de potions |
| 100 et plus | collection lumineuse, Grandes Rondes difficiles, saisons, concours de figures |

Une seule figure nouvelle par grande étape. La fin de partie ajoute un geste, pas des zéros.

**Repos et AFK** : immobile, la troupe se disperse et ramasse seule, à environ 25 % du rendement actif **[E]**. Plus tard, un métronome officiel fait tourner la troupe autour du joueur.

### Faisabilité

- Les champignons ne sont **jamais simulés par le serveur** : leur position se déduit du trajet du joueur. Chaque client les dessine localement. 240 champignons (6 x 40) = 0 position envoyée, seulement la composition, l'état et les coupures.
- Le serveur garde l'historique de position, détecte le croisement et compte les cases intérieures. Ordre de grandeur : environ 3 400 tests de segments par seconde pour 6 files pleines à 10 Hz **[calcul, non mesuré]**.
- Validation stricte de la boucle (aire et périmètre minimum) : un jeu de jam du même type se fait exploiter en gribouillant de gauche à droite ([retour de joueur](https://itch.io/post/13734946/view-in-topic)) **[V]**.
- Server Authority, le mode serveur avec prédiction de Roblox, bloque les triches de vitesse des personnages par défaut **[V, bonnes pratiques Roblox du 15/12/2026]**. À évaluer dès le prototype.

### Risques honnêtes

| Risque | Gravité | Parade ou test |
|---|---|---|
| **Tourner sans arrêt fatigue** ou donne le tournis | forte | caméra qui ne pivote pas avec le joueur ; dispersion passive ; test de 20 min sur téléphone |
| Toucher la bonne vedette est trop fin au pouce | forte | aimantation ; 3 vedettes seulement si besoin |
| La grande ronde reste le réflexe dominant | moyenne | dispositions de champ ; mesurer la taille des cercles joués |
| Files de 6 joueurs emmêlées dans un champ | moyenne | files des autres semi-transparentes, sans collision |
| Latence : cercle vu fermé, refusé par le serveur | moyenne | prédiction client, tolérance serveur, test en réseau dégradé |
| « Magic mushroom » en anglais | moyenne | bannir l'expression du titre et des textes |
| Le geste n'est pas inédit : [NiGHTS](https://en.wikipedia.org/wiki/Nights_into_Dreams) et [Pokémon Ranger](https://strategywiki.org/wiki/Pok%C3%A9mon_Ranger/Gameplay) encerclent déjà | faible | l'association troupe en file + cercle + collection n'est pas apparue dans nos recherches Roblox (absence non prouvée) |

## 6. Concept 2 : Le Grand Transport

*Titre de travail : « La Brigade des Boutons » / « Button Brigade ».*

### Pitch

Où vont les chaussettes perdues ? Ce sont les Boutons. **Minuscules dans une maison géante, ils soulèvent ensemble une miette, une cuillère, puis un gâteau entier**, et bâtissent leur village derrière le mur avec tout ce qu'ils rapportent.

### Les trois règles nouvelles

1. **Chaque objet affiche un nombre de bras** (« 3 », « 20 », « 150 »). Assez de bras : il se soulève.
2. **Le convoi rentre tout seul.** Rester à côté le fait aller deux fois plus vite et le protège. Il n'y a pas de sac : la limite est le nombre de bras libres.
3. **Ce que tu rapportes construit ta base.** La cuillère devient un toboggan, la chaussette un lit.

### Seconde par seconde (cuisine, 5 boutons)

| Temps | Joueur | Retour |
|---|---|---|
| 0 s | touche un sucre marqué « 3 » | trois boutons roulent dessous, compteur 1/3, 2/3, 3/3 |
| 1 s | « Ho hisse ! » | le sucre se soulève, vacille, part |
| 1 à 3 s | envoie les 2 autres sur deux miettes | chacun repart avec la sienne |
| 3 à 8 s | choix : escorter le sucre, ou repérer la suite | le convoi accélère près de lui |
| 8 s | arrivée au trou du mur | l'objet tombe dans l'atelier, pièces, boutons libres qui reviennent en roulant |

### Minute par minute

- **Petits ou gros ?** Un gros objet est lent mais paie mieux par bras. Exemple avec `valeur = bras^1,25` : 3 bras valent 3,9 ; 20 bras valent 42 ; 150 bras valent 525. Soit 1,3, puis 2,1, puis 3,5 par bras **[formule proposée]**.
- Une araignée fait lâcher un objet : il reste au sol, rien n'est perdu, il faut le reprendre.
- On ouvre un **raccourci permanent** : une ficelle, une règle en pont, une pile de livres. Le retour devient plus court parce qu'on l'a construit.
- Le bouton « Encore ! » renvoie l'équipe sur le même type d'objet, ce qui évite les appuis répétés.

### Une session de 25 minutes

| Moment | Contenu |
|---|---|
| 0 à 3 min | miettes ramassées hors ligne (plafonnées), commande du jour |
| 3 à 12 min | convois, 1 ou 2 nouveaux boutons, un meuble posé dans le village |
| toutes les 12 min environ | **Le Géant se réveille** : lumière, bruits de pas, 15 s sans bouger. Les boutons tombent à plat comme de vrais boutons. Pris sur le fait : la troupe finit dans la boîte à couture, à aller rechercher, sans perte |
| 12 à 25 min | objet géant à plusieurs (« 87 / 150 bras »), nouvelle pièce |

### Long terme

| Heures [E] | Ce qui change |
|---|---|
| 0 à 2 | chambre, puis cuisine ; objets de 1 à 10 bras |
| 2 à 10 | salle de bain (objets qui flottent), premiers raccourcis |
| 10 à 40 | salon, robot aspirateur (boss à horaire fixe), séries d'objets à compléter |
| 40 à 100 | grenier, objets fragiles à escorter, meilleur réseau de raccourcis |
| 100 et plus | jardin, objets géants coopératifs, village entièrement meublé, saisons |

Les portes sont physiques : un livre de 25 bras bloque le passage. Les anciennes pièces restent utiles, car les séries demandent des objets de partout.

### Troupe

- Forme : **un disque, ses trous pour yeux, deux jambes**. À vide il roule sur la tranche ; chargé, il marche à plat dessous.
- Deux trous = courant, quatre trous = rare, formes spéciales (étoile, cœur, fleur) = très rare. Matière : plastique, bois, nacre, métal.
- 40 boutons maximum ; leur niveau augmente les bras, ce qui permet de dépasser 150.
- Trois rôles seulement : **Costauds** (plus de bras), **Rouleurs** (convoi plus rapide), **Malins** (un effet : trouve les objets rares, résiste aux araignées).

### Faisabilité

- Le serveur ne suit que les **objets portés** : trajet, avancement, vitesse. Au plus 6 convois par joueur, soit 36 objets. Les boutons sont de la décoration locale.
- Les trajets sont tracés à la main (points de passage), pas de recherche de chemin libre.
- Sur mobile : toucher un gros objet, c'est tout. Attention aux objets proches qui se chevauchent.

### Risques honnêtes

| Risque | Gravité | Parade ou test |
|---|---|---|
| **Déjà vu** : Pikmin, et surtout [Tinykin](https://www.pcgamer.com/solve-all-your-problems-by-chucking-pocket-sized-aliens-at-them-in-tinykin/), qui se passe aussi dans une maison géante avec des porteurs | forte | miser sur la base construite, les raccourcis et le Géant ; aucun équivalent trouvé sur Roblox, mais « Be tiny and rob grandpa » (environ 1 850 joueurs) occupe le thème minuscule |
| **Coût de contenu** : l'attrait repose sur beaucoup d'objets modélisés | forte | environ 60 objets au lancement, 3 tailles et 3 matières par objet |
| Le joueur regarde ses boutons travailler | forte | bonus d'escorte sensible ; mesurer le temps passé sans action |
| Objets disputés par 6 joueurs | moyenne | objets individuels, sauf les géants |
| Le Géant agace à la longue | moyenne | récompense à qui reste immobile, fréquence réglable en direct |
| « Button » est un mot banal en anglais, difficile à trouver en recherche | faible | nom inventé à tester |

## 7. Comparaison et recommandation

| Question | La Ronde | Le Grand Transport |
|---|---|---|
| Compris sans texte ? | oui, au premier cercle | oui, au premier nombre |
| Un geste jamais vu dans ce genre ? | oui, d'après nos recherches | non |
| Une image de miniature évidente ? | cercle lumineux et champignons qui dansent | petits boutons sous un gâteau géant (plus forte) |
| Coût de contenu | modéré | élevé |
| Plus gros danger | lassitude ou inconfort du geste | passivité et ressemblance avec Tinykin |
| Jouer ensemble | les files forment un même cercle | les bras s'additionnent |

**Recommandation : La Ronde.** C'est la seule des huit où la troupe, l'outil, le sac et la base utilisent **le même geste**. C'est aussi la moins chère côté serveur. Ne pas mélanger les deux concepts : six règles nouvelles dépasseraient ce qu'un enfant de 10 ans retient.

### Test avant toute production

Prototype gris de la Ronde : un champ à touffes, 3 puis 10 puis 25 champignons, un chaudron, 3 vedettes. Pas de boutique ni de collection. À arrêter ou à revoir si, sur téléphone :

1. un nouveau joueur ne ferme pas son premier cercle en 30 s sans explication ;
2. la gêne ou l'ennui apparaît avant 10 minutes ;
3. la bonne vedette est touchée moins de 7 fois sur 10 ;
4. presque tous les cercles joués ont la même taille.

En parallèle, tester une miniature par concept : l'attrait des deux thèmes n'est pas prouvé.

### Décisions à prendre

1. **Quel concept prototyper ?** Recommandé : La Ronde.
2. **Ton de l'univers** : sorcellerie mignonne (recommandé) ou forêt féerique sans sorcière.
3. **Monnaie en Robux** : recommandé de ne jamais vendre l'élixir ni les pièces. Sinon les spores tirées au hasard deviennent des objets aléatoires payants, avec cotes et restrictions par pays.

## 8. Limites

- Les notes de la section 3 sont des jugements, pas des mesures.
- La simulation suppose un joueur parfait et des cercles parfaits. Elle classe des règles entre elles, elle ne prédit pas des revenus.
- Les recherches d'antériorité portent sur la première page de résultats Roblox et quelques recherches web. Une absence n'est pas une preuve.
- Aucun des deux gestes n'a été essayé en jeu.
