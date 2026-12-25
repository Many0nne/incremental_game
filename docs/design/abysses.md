# The Deep End : la suite du monde

24 décembre 2026, issue #115. **La zone est en jeu** : la vanne s'ouvre à 14 gribouillis trouvés. « Mesuré » : simulé hors du jeu avec la zone ajoutée au chargeur de test (voir « Mesures »). « Estimé » : calculé. Le reste est un choix.

**En deux phrases** : la vanne des quais s'ouvre enfin, la mer d'encre se retire, et l'on descend à pied au fond. On y peint sur la langue d'une baleine enrhumée : on la chatouille, elle éternue, on s'envole avec ses pièces.

![Plan de la zone](abysses.svg)

## 1. Les idées, classées

| Rang | Idée | Verdict |
|---:|---|---|
| 1 | The Deep End : la mer vidée et la baleine qui éternue | **à construire cette nuit** |
| 2 | La corde à linge : un grand dessin qui sèche pendant qu'on est parti | la suivante, petite |
| 3 | La Grosse Gomme : un géant à battre à quatre | bonne, mais à tester à plusieurs |
| 4 | Neon City, sur les toits | bonne zone, pour plus tard |
| 5 | L'Espace, faible pesanteur | écartée pour l'instant |
| 6 | Le phare qui montre les trombones | écartée |

### 1. The Deep End

- **Voir, faire, ressentir** : depuis deux heures il voit une vanne géante et un chiffre. Elle se lève, la mer descend, et la baleine dont seul le dos dépassait apparaît, gueule ouverte, vexée. Sa langue est une page. Plus on y peint, plus elle gonfle les joues. « AAAH… TCHOUM ! »
- **Pourquoi il revient** : quatre nouveaux gribouillis, le pinceau suivant, les cinq quêtes de Captain Bob, et l'éternuement, toutes les 75 à 90 s de peinture sur la langue (visé).
- **Ce que ça ajoute** : une page qui réagit à ce qu'on y fait ; le premier lieu où l'on descend ; une promesse affichée qui est tenue.
- **Ce que ça risque** : un vol imposé peut lasser (on peut l'éviter en sortant de la langue) ; un sol sous zéro touche des outils écrits pour des sols en hauteur.
- **Coût** : 47 images dessinées, une règle serveur, deux vues client, un module de zone. C'est le plus gros des six.
- **Enfant de 9 ans** : « j'ai fait éternuer une baleine et je me suis envolé ». **S'il ne fait rien** : rien.

### 2. La corde à linge

- **Voir, faire, ressentir** : un grand dessin fini peut être suspendu devant son atelier. Il goutte, il sèche en 30 min de temps réel, jeu fermé compris. Sec, on le décroche contre un petit cadeau.
- **Pourquoi il revient** : c'est la seule idée qui donne une raison de revenir **demain**. Le jeu n'en a aucune.
- **Ce que ça risque** : devenir une corvée de minuteurs. Une seule corde, un seul dessin, aucun rappel à l'écran.
- **Coût** : 2 images, une date dans la sauvegarde, peu de code. Peut suivre dès la nuit prochaine.
- **Avis** : la moins spectaculaire, sans doute la plus rentable. Elle ne répond pas à « de nouvelles parties de la map », d'où sa place.

### 3. La Grosse Gomme

- **Voir, faire, ressentir** : de temps en temps, une gomme haute comme un immeuble s'assoit sur le parc. Les quatre joueurs la peignent ensemble jusqu'à ce qu'elle éclate.
- **Ce que ça ajoute** : la première raison de jouer à plusieurs.
- **Ce que ça risque** : seul sur le serveur, elle est trop longue ou trop facile ; chacun a ses propres dessins et ses propres monstres, il faudrait un état commun. Le jeu n'a jamais été essayé à plusieurs.
- **Coût** : moyen en images, élevé en règles et en réseau. À ne pas lancer sans vrais essais à deux.

### 4. Neon City

- **Voir, faire, ressentir** : des toits reliés par des câbles, de nuit. Chaque dessin fini allume une enseigne ; quand la rue entière est allumée, elle danse.
- **Ce que ça risque** : la fête est déjà la zone de nuit, et une page doit rester la chose la plus claire du cadre. Le « tout s'allume » ressemble au décor à colorier qui existe déjà.
- **Coût** : comparable à The Deep End, sans promesse visible à tenir. Bonne sixième zone.

### 5. L'Espace

- **Voir, faire, ressentir** : une lune où l'on saute dix fois plus haut.
- **Pourquoi écartée** : le serveur vérifie la place du joueur pour chaque coup de pinceau, et tout le jeu suppose qu'on peint les pieds au sol. Peindre en sautant se contrôle mal au doigt. L'éternuement donne déjà le plaisir du vol, sans ces ennuis.

### 6. Le phare qui montre les trombones

- **Voir, faire, ressentir** : un phare à colorier dont le faisceau pointe le trombone le plus proche.
- **Pourquoi écartée** : elle retire ce qui fait l'intérêt des cachettes, chercher. Une flèche déguisée.

## 2. La zone en détail

### Place et cotes

Studs, nord vers -z. Tient dans les bords actuels du monde (`Layout.EDGE` ne change pas).

| Quoi | Valeur |
|---|---|
| Zone `deep`, nom à l'écran « The Deep End » | x -120..150 ; z -335..-190 |
| Sol | **y = -12** : on descend, alors que toutes les autres zones montent |
| Porte | la vanne elle-même, (8 ; -190), passage de 14. **Ni arche, ni vitre** (`gate.isBare`) |
| Jetée | prolongée de z = -184 à -197, y 0,5 (`TERRACES` `deepJetty` et `deepSill`). Le barrage (z -196 à -192) s'ouvre sur x 0..16 |
| Rampe `deepRamp` | x 0..16, de (8 ; -197) y 0,5 à (8 ; -240) y -12. Pente 0,29, comme celle de la colline |
| Terrasse `deep` | milieu (15 ; -266,5), demi-tailles 135 × 68,5, y -12 |
| Parois ouest, nord, est | de -12 à 5,5 : **la mer debout**, en pans bleus, une crête blanche en haut |
| Murs invisibles | descendus à **-20** partout (`Layout.WALL_LOW`) |
| Boutique `wreck` | (-70 ; -210), `turn` 180, comptoir de rayon 14 |
| Captain Bob | (-36 ; -224), rayon 9 : la première chose à gauche en bas de la rampe |
| Repère `whale` | milieu (92 ; -309), 110 × 62 studs, de y -12 à 50, tourné vers le sud, fixe |

- **Retour à pied** (estimé sur le tracé, atelier du bout) : langue 435 studs, soit 21,8 s pieds nus, 17,4 s en patins ; récif 21,2 et 16,9 s. Moins que la prairie (28 s) : **pas de lance-pierres, pas de raccourci**.
- **L'éternuement ne ramène jamais** : il lance vers l'ouest, au bout du récif, à 442 studs de l'atelier pour 435 depuis la langue.
- **Vue depuis la ville** (calculé) : des ateliers, conteneurs et barrage cachent la baleine sous y = 9. On en voit donc 41 studs : le front, les yeux et le jet. À contrôler avec la vanne devant, **non mesuré**.
- **Caméra** : 24,5 studs derrière et 16,5 au-dessus. Au bord sud du récif (z -242) elle est à z -217,5 et y 4,5 : au-dessus de la boutique (façade de 13,4, sommet à 1,4). Au bord sud de la langue, rien derrière elle.
- **On ne passe pas derrière la baleine** : son image cacherait le joueur. Un mur invisible ferme la bande z < -301 entre x 37 et 150 : il s'arrête au bord de la page, là où la langue monte dans la gueule.
- **Rien du décor ne dépasse y 4,4**, sauf la baleine et l'enseigne de l'épave : la nappe d'une zone fermée doit tout recouvrir, et le fond est le même pour tous (`WorldDeep.spec`).

### Avant et après l'ouverture

| | Fermée | Ouverte |
|---|---|---|
| Vanne | au trait, une case remplie par gribouillis trouvé | levée de 12 studs, en couleur, volant qui a fini de tourner |
| Mer | une nappe d'encre à y 4,6 au-dessus de toute la fosse | descend en 3 s et disparaît |
| Baleine | un dos, deux yeux qui suivent le joueur, un petit jet | entière, gueule ouverte |

**La scène** se joue la première fois que le joueur arrive à moins de 60 studs de la vanne avec la zone ouverte : le volant tourne (1 s), la vanne se lève (1,5 s), la mer descend (3 s), la baleine cligne des yeux. La caméra reste au joueur, rien ne le bloque.
Elle ne dépend pas de l'instant de l'ouverture : **celui qui a déjà ses 14 gribouillis au chargement la verrait sinon jamais**, et c'est peut-être le cas du bêta-testeur. D'où un champ de sauvegarde `seen = { deep = true }`, absent par défaut, sans migration.

### Le chiffre de la porte : 14

Une case de la vanne = un gribouillis différent trouvé. La vanne suit donc la règle de toutes les autres portes, et ne compte plus les pages. **Elle passe de 12 à 14 cases** (deux rangées de 7), et le panneau du barrage affiche « 14 » au lieu de « 12 ».

| Essai | Colline | The Deep End | Verdict |
|---|---:|---:|---|
| 12, avec les 14 gribouillis d'aujourd'hui | 44 min | 45 min | les deux zones s'ouvriraient ensemble |
| 13, idem | 44 | 56 | exige un néon à 1 % : certains n'y arriveraient jamais |
| 13, deux nouveaux au kiosque | 34 | 47 (42 à 76) | trop près de la colline |
| **14, deux nouveaux au kiosque** | 34 | **64** (48 à plus de 110) | retenu |

Kado et Plouf sortent du kiosque dès le début : il y a alors 14 gribouillis sans aucun néon, donc **la porte reste atteignable par tous**. Ils ne dérangent pas la colline : 42 min au milieu contre 44 sans eux (mêmes 9 graines).
Méduz et Splaf ne sortent d'une boulette qu'une fois la zone ouverte.

**Après un doublon, la boulette suivante est nouvelle** (`Balance.boulettes.newAfter`), à tout moment (#138) : la règle propre à la dernière case n'existe plus. Porte à 14 : 114 min au milieu pour un bon joueur, 97 à 128. Détail dans `equilibrage.md`, « Le rythme d'aujourd'hui ».

### Les pages

| | `reef` | `tongue` |
|---|---|---|
| Nom dans les phrases | the reef | the tongue |
| Centre ; taille | (-58 ; -282) ; 112 × 80 | (92 ; -272) ; 80 × 52 |
| Dessus | y -11,6 | y -11,6 |
| Petits, moyens | 12, 6 | 9, 4 |
| Grand dessin | oui, décalé de (0 ; -22), `star = "leviathan"` | non |
| `work`, `gain`, `prize` | 4 ; 1,05 ; 6 000 | 4 ; 0,8 ; - |

Ce que rapportent ces pages face aux autres : [equilibrage.md](equilibrage.md), « Une porte doit rapporter » (#138).

- **Le grand dessin du récif était prévu à -14** : une bande de 10,5 studs restait vide au nord, et deux dessins se touchaient sur 20 pages de 200. À -22, 4 sur 200, comme au chapiteau (3).
- **Dessins** : `oyster`, `jelly`, `puffer`, `diver`, `sub`, puis trois invités de la ville : `shark`, `boombox`, `spray`. **Pas de boombox sur la langue** : la page est petite et ramassée, une troupe forte y passait 42 % du temps en fête pour 38 permis. Le repli prévu
  (3 dessins moyens au lieu de 4) n'y changeait rien : 40,5 %, sur six graines. La même équipe reste sous 34 % sur les six autres pages mesurées. Sur la langue, la fête, c'est l'éternuement.
- Couleurs mesurées avec des dessins équivalents : rouge 24, bleu 33, jaune 42 %. Un peu trop de jaune ; les trois couleurs ont du travail 98 % du temps.
- **Autour de la langue** : une bande rose de 4 à 6 studs, une rangée de dents basses (2 studs) à l'est et à l'ouest. La page reste du papier clair, la chose la plus claire du cadre.

### La mécanique : faire éternuer la baleine

1. **Elle ne parle pas, elle montre.** Chaque dessin fini sur sa langue la chatouille. À 28, elle louche. À 56, ses joues gonflent. À 84, elle inspire. **Le premier de chaque partie n'en demande que 28** (9, 19, 28) : le moment le plus drôle de la zone vient vite.
2. **L'annonce, 3 s** : « AAAH… », la langue ondule, des traits de vent filent vers sa gueule. Qui veut rester sort de la langue.
3. **« TCHOUM ! »** : qui est sur la langue s'envole avec sa troupe jusqu'au bout du récif, (-84 ; -270). Six jetons tombent autour de lui : 5 200 pièces et 2 600 d'encre en tout, deux fois un Punch Fish.
4. **Elle se mouche, 20 s** : rien ne la chatouille. Puis on recommence.

| Règle | Pourquoi |
|---|---|
| Seuls comptent les dessins que le joueur a touchés, tant qu'il peint (`Page.isInHand`) | la troupe seule ne la fait jamais éternuer (règle 1 d'`equilibrage.md`) |
| Le compte attend le joueur, et se perd s'il quitte le jeu | rien ne part sans lui (règle 6) |
| Le premier, court, paie à proportion (1 733 et 867). Rien dans la sauvegarde : il revient à chaque partie | le refaire en quittant ne rapporte rien de plus |
| Un calme après chaque éternuement | un effet a une fin (règle 3) |
| L'encre des jetons va dans les pots ; pleins, elle reste au sol | jamais de contournement (règle 4) |
| Sorti de la langue à temps, il ne vole pas et les jetons tombent autour de lui | l'éviter ne punit pas |
| À terre pendant l'annonce, elle se retient : un seul dessin de plus la relance | ses jetons seraient perdus, il se réveille à l'atelier |
| Ni boutique ni personnage à portée de la langue (test) | le vol n'arrache jamais une fiche ni un dialogue |
| Chacun a sa baleine | comme ses dessins et ses monstres ; les autres le voient seulement voler |

- **84 dessins, et non 70** : un vol imposé toutes les 50 s lasserait. Visé : un éternuement toutes les 75 à 90 s passées à peindre sur la langue. Mesuré (`tools/baleine.luau`) : 79 s, 244 éternuements sur 24 parties entières (de 59 à 111 s selon la partie). À 70, 76 s sur cinq parties, au ras de la cible.
- **Le premier** (`tools/baleine.luau rythme`, 6 parties) : après 70 s de peinture en arrivant (36 à 81 ; 60 à 100 visées), 26 s à 2 h 30, 24 s avec l'Airbrush. Il fallait 258 s en arrivant quand il demandait 84 dessins.
- **Les suivants dépendent beaucoup de l'équipement** : un toutes les 258 s en arrivant, 117 s à 2 h 30, 54 s avec l'Airbrush. Sa part du revenu sur la langue, trajets compris : 9, 14 et 17 % (14 visés). Allonger le calme de 20 à 30 s n'y changeait presque rien.
- **Troupe seule pendant 10 min** : zéro éternuement, zéro dessin compté, à ces trois moments ; un test le garde.
- **Le vol** reprend la courbe de `shared/Sling` (2,4 s, sans l'élastique) avec un point de départ libre, et non `Boost`, attaché aux décors à colorier.

### Le monstre : Punch Fish

Un gros poisson des profondeurs dont la mâchoire est une **perforatrice**, une lampe de bureau au-dessus de la tête, des confettis plein les dents. Corps bleu nuit, lampe jaune : aucune couleur déjà prise par un monstre.

| `punch` | Valeur |
|---|---|
| Niveaux et places | récif 10 (0,6 ; 0,4) et 11 (-0,6 ; -0,4) ; langue 10 (0,5 ; 0,2) |
| Vie, vitesse, rayon | 130 ; 12 ; 3 |
| Annonce, rythme, dégâts | 0,8 s ; 2,4 s ; 33 (KO au 4e coup, comme sur la colline) |
| Retour, jetons, boulette | 240 s ; 2 600 + 1 300 ; 4 % |

Mesuré avec 34 de dégâts, 8 puis 10 gribouillis : combat de 9 à 13 s au milieu, 0,6 à 1,2 coup reçu, butin 7 à 13 % du revenu, KO 0 à 0,25 fois pour 10 min. Sa mort : il se perfore lui-même, en confettis.

### Captain Bob et ses quêtes

Un **canard en plastique** de pirate, minuscule sous un chapeau immense, échoué dans sa baignoire. Il flottait, c'était tout son métier, et c'est le joueur qui a vidé sa mer. Vexé, théâtral, jamais méchant.
Dernière quête rendue, il prend sa pose `floats` : une flaque sous sa baignoire. Il est persuadé que c'est l'océan.

| `id` | But (`goal`) | Récompense |
|---|---|---|
| `bobSneeze` | `on = "sneeze"`, 1 | 20 000 + 3 trombones |
| `bobPunch` | `pop`, `monster = "punch"`, 4 | 30 000 + 3 |
| `bobPearls` | `pop`, `kind = "oyster"`, 20 (`needs`) | boulette `any` + 3 |
| `bobReef` | `turn`, `field = "reef"`, 3 | 40 000 + 4 |
| `bobFly` | `on = "sneeze"`, `flies = true`, 5 | boulette `aquarelle` + 4 |

Toutes portent `zone = "deep"`. Durée **non mesurée** : le joueur simulé ne les a pas jouées, il a reçu deux boulettes à leur place, au 1er et au 8e éternuement.

### Wreck Shop

Une épave renversée, sa coque pour façade. Quatre articles, tous dans des familles qui existent.

| Article | Prix | Ce qu'il fait | Place |
|---|---:|---|---|
| **Airbrush** (4e pinceau, vedette) | 45 000 | bande de 14 × 34 studs, 7 couches : étroite et très longue, on peint loin devant soi | milieu du fond |
| Crans de l'Airbrush, 4 | 63 000 à 180 000 | + 12 % chacun (`notches.after = 250000`) | mur gauche |
| **Monster Tanks** (8e bocal) | 120 000 | 30 000 d'encre ; au Fossil Shop jusqu'à #138, où deux bocaux s'achetaient coup sur coup | fond |
| **Bathtub** (9e bocal) | 250 000 | 50 000 d'encre : une baignoire sur le dos | fond |

- **Mesuré** (#138, bon joueur) : Airbrush à 116 min au milieu, juste après l'ouverture ; Monster Tanks à 140 min. La Bathtub est le but de la soirée suivante.

### Quatre gribouillis

| `id`, nom | Rareté, encre, famille | Caractère (`perk`) | Tic | Coup (`move`) |
|---|---|---|---|---|
| `kado` Kado, bernard-l'ermite dans un pot à crayons | feutre, rouge, porteur | Never travels light | `rummage` : fouille dans son pot, tout tombe | Drops ink blobs: go grab them! |
| `plouf` Plouf, blobfish en maillot | aquarelle, jaune, bagarreur | Belly flops everywhere | `flop` : saute, s'aplatit, se regonfle | Belly flops on everything around |
| `meduz` Méduz, méduse électrique à crête | aquarelle, bleu, supporter | Hair by lightning | `buzz` : ses mèches se dressent | Makes YOUR brush giant |
| `splaf` Splaf, vaguelette sur une planche | néon, violet, peintre | Thinks he is a tsunami | `surf` : prend une vague de 10 cm | Rides a wave across the page |

| | Règle | Force mesurée, 40 min puis 3 h | Repère de sa rareté |
|---|---|---:|---:|
| Kado | 2 taches d'encre au sol, 10 S en tout (6 depuis #138), 15 s pour les ramasser | 4,7 ± 0,8 et 4,2 ± 0,8 % | 5,0 et 7,7 |
| Plouf | rayon 16, 5 S par dessin (2 depuis #138) ; un monstre touché reste étourdi 2,5 s, puis tient bon 5 s | 6,9 ± 1,2 et 9,3 ± 1,1 % | 7,1 et 6,9 |
| Méduz | 10 s : pinceau 2,2 fois plus large, 3 fois plus de couches ; puis 10 s de souffle | 4,9 ± 0,8 et 6,2 ± 0,9 % | 7,1 et 6,9 |
| Splaf | bande de 14 studs sur toute la largeur, 12 dessins au plus, 8 S (5 depuis #138) | 11,4 ± 1,3 et 9,5 ± 1,0 % (à 5 S : 10,8 et 7,6 %) | 9,9 et 13,0 |

- **Kado et Méduz sont les plus neufs** : l'un fait bouger le joueur, l'autre renforce **sa** main. Aucun des quatorze premiers ne le fait.
- **30 parties de 20 min** par ligne, vrais coups, sur la première page, sans monstres (`tools/moves.luau`) : l'étourdissement n'y compte donc pas.
- **Combinaisons à 3 h, 51 paires** (Splaf et Méduz sur la langue, Plouf sur la prairie) : un dépassement, `boucan + meduz` sur la langue, 42 % du temps sous boombox pour 38 permis, sur une seule graine. À rejouer ; repli : 3 dessins moyens sur la langue au lieu de 4. Kado n'a été vu qu'avec les trois autres nouveaux.
  Le contrôle « pièces venues d'ailleurs » n'était pas utilisable dans mon montage (il comptait la cuve) : à relancer aussi.
- Force relative au plus haut : 1,31 fois la médiane (2 permis). Joueur immobile : 10 à 24 % (35 permis).

### Le reste

- **Trombones** : cinq cachettes, 2 000 pièces chacune.

| Place | (x ; z) | Devinette |
|---|---|---|
| `wreckBack` | (-113 ; -204) | Deep down, past the shop that forgot how to float. |
| `reefEnd` | (-112 ; -329) | The far corner of a sea with no water. |
| `bathPlug` | (24 ; -330) | Behind the plug somebody pulled. |
| `bigAnchor` | (143 ; -206) | Behind an anchor that holds nothing. |
| `whaleCheek` | (143 ; -238) | Next to a whale. Bring a tissue. |

- **Commandes de Smudge**, deux de plus : « Finish {count} drawings on the tongue » (80 ; 240) et « Beat {count} monsters in the deep » (2 ; 3).
- **Ciel** (`SkyView`) : clair, bleu profond au loin. Départ : `clock` 13, `light` 214, 224, 236, `haze` 70, 104, 190, `density` 0,2, `isNight` faux. Une zone sombre ferait oublier la page : rejeté.
- **Musique** : deux calmes et deux entraînants à elle (`shoal`, `gliding`, `bouncer`, `coins`), choisis sans écoute ([sons.md](sons.md)).
- **Sons, tous déjà dans le jeu** : « AAAH » = `rise` trois fois, de 0,75 à 1,2 ; « TCHOUM » = `bass` à 0,75 et `splash` ; la mer qui se vide = `POUR` ; la vanne = `bass` à 1,6, comme aujourd'hui.

## 3. Textes à l'écran

Zone : « The Deep End ». Boutique : « WRECK SHOP ». « COMING SOON » disparaît.

| Quête | `offer` | `deal`, `task` | `remind` | `thanks` |
|---|---|---|---|---|
| `bobSneeze` | « I'm Captain Bob. I bob. That's my whole job. And YOU drained my SEA! » / « See that whale? Moby Sick. Worst cold in the ocean. » / « Paint on the tongue until it sneezes! Maybe the sea comes back out. {coins} coins! » | « Bless you! » ; Make Moby Sick sneeze | Keep painting on the tongue! It tickles. You'll see. | No sea. Just snot. Best day of my life. |
| `bobPunch` | « Punch Fish! They punch holes in everything. My sails. My maps. My hat! » / « Two live on the reef, one on the tongue. Beat {count} for {coins} coins! » | « Aye aye! » ; Beat {count} Punch Fish | Punch Fish! Reef or tongue. Dodge the jaws, let your crew fight! | Ha! Who's full of holes NOW? Still me. |
| `bobPearls` | « A captain needs treasure. Mine sank. Everything sank. Thanks to you. » / « Oysters! I circled them in green. Paint {count}, and I'll share: one paper ball for you. » | « Treasure! » ; Paint {count} oysters | Oysters, circled in green, on the reef and the tongue. {count}! | They're all empty. Don't tell my crew. I have no crew. |
| `bobReef` | « There's a sea monster on the reef. It can't swim. Don't laugh. » / « Finish {count} giant drawings there, and it can stay on my ship. {coins} coins! » | « Poor monster! » ; Finish {count} giant drawings on the reef | Every bit of the giant drawing on the reef. {count} times! | It sat on my ship. I have no ship now. We're friends. |
| `bobFly` | « Want to feel like a cannonball? I do. My wings are plastic. » / « Stay on the tongue when it sneezes! Fly {count} times, and tell me ALL about it. » | « Launch me! » ; Fly out of the whale {count} times | Stay ON the tongue when it goes "aaah"! Don't run away! | Wind in the face? Beautiful. Look, a puddle! MY SEA IS BACK! |

Les seuls mots qui s'affichent hors dialogue sont « AAAH… » et « ACHOO! », dessinés près de la baleine, jamais au milieu de l'écran.

## 4. Les images

Même recette que `ville.mjs` et `prehistoire.mjs` : formes écrites à la main avec `style.mjs` et `monde_kit.mjs`, fond transparent, trait d'encre noire, 1024 px au plus. Modules ajoutés **en fin** de liste dans `build.mjs`.

**`abysses.mjs`, le lieu (24)**

| Nom | Contenu | Pixels ; studs |
|---|---|---|
| `abysses/baleine_repos`, `_louche`, `_gonfle`, `_tchoum` | Moby Sick de face, gueule ouverte, palais rose, une ancre en piercing, une dent en or, un mouchoir noué. Même cadrage : seuls yeux, joues et narines changent. `_tchoum` : yeux fermés, gouttelettes | 1024 × 576 ; 110 × 62 |
| `abysses/dent` | dent basse, ébréchée | 256 × 256 ; 4 × 4 |
| `abysses/algue`, `corail` | algue à mèches ; corail en doigts qui fait le signe rock | 640 × 660 ; 14 × 14 |
| `abysses/bouchon` | bonde de baignoire géante, sa chaîne, l'air coupable | 640 × 640 ; 12 × 12 |
| `abysses/ancre_geante` | ancre plantée de travers, un œil | 640 × 740 ; 18 × 21 |
| `abysses/wreckshop_devanture` | coque renversée, porte percée, enseigne vierge ; `reperes` `porte` et `texte` comme le Fossil Shop | 1024 × 880 ; 26 × 22 |
| `decor/vanne_trait`, `_rempli` | la vanne d'aujourd'hui, 2 × 7 cases : x = 296 + 72 × rang, y 455 et 565, rayon 29 | 1024 × 720 |
| `leviathan/leviathan`, `_trait`, `_zone_01` à `_10` | un serpent de mer à crête, terrifié par l'eau : masque et tuba, bouée canard à la taille, brassards. Zones : tête, crête, masque, cou, bouée, boucle 1, boucle 2, brassards, queue, éclaboussures | 1024 × 512 ; 36 × 18 |

**`abysses_vivants.mjs`, ce qui bouge (23, plus 8 bords calculés)**

| Nom | Contenu | Pixels |
|---|---|---|
| `page/huitre_trait`, `_rempli` | petit, rouge (`oyster`) : huître à dent en or, elle serre sa perle | 384 × 384 |
| `page/meduse_*` | petit, bleu (`jelly`) : méduse à écouteurs, l'air blasé | 384 × 384 |
| `page/diodon_*` | petit, jaune (`puffer`) : poisson-ballon qui retient sa colère, lunettes noires | 384 × 384 |
| `page/scaphandre_*` | moyen, jaune (`diver`) : vieux casque de cuivre, un poisson rouge le pilote | 512 × 512 |
| `page/sousmarin_*` | moyen, rouge (`sub`) : sous-marin en boîte de conserve, périscope qui louche | 512 × 512 |
| `monstres/perfo_repos`, `_attaque`, `_touche` | Punch Fish. Touché : un œil en croix, l'autre en spirale, éclaboussure bleue | 512 × 512 |
| `personnages/bob`, `bob_flotte` | dans sa baignoire à sec ; dans sa flaque, ravi. `tete` pour le portrait | 512 × 640 |
| `gribouillis/{kado, plouf, meduz, splaf}_repos`, `_peinture` | autocollants à bord blanc, l'objet de leur famille en main | 512 × 512 |

**Se réutilise tel quel** : requin, boombox, bombe, tous les grands dessins en invités, chiffres 1 et 4, caisses et bouées des docks, jetons, disques, étoiles et butin. L'Airbrush et la Bathtub sont des modèles de pièces (`BrushModel`, `PotModel`), pas des images.

## 5. Les lots

Le pilote commence par **figer le socle** : les `id` et les cotes de ce document, avec des images de remplacement déjà importées (crayosaure, Rocky, os…). Tout le reste se branche dessus en parallèle.

| Lot | Contenu | Fichiers | Studio | Dépend de |
|---|---|---|---|---|
| **0. Socle** | données seules, zone ouverte à personne (`need = 99`) tant que tout n'est pas là | `Layout`, `Zones`, `Fields`, `Species`, `Characters`, `Balance`, `Drawings`, `Clips`, `Orders` | non | rien |
| **1. Images du lieu** | 24 images | `assets/art/src/abysses.mjs`, `decor.mjs` | non | rien |
| **2. Images vivantes** | 23 images et 8 bords | `assets/art/src/abysses_vivants.mjs` | non | rien |
| **3. Règles** | éternuement, quatre coups, tirage des boulettes, quêtes de Bob, sauvegarde, joueur simulé | `server/Sneeze` (nouveau), `Moves`, `Collection`, `Sim`, `Monsters`, `SaveFormat`, `QuestList`, `tests/lib/Bot` | non | 0 |
| **4. Le lieu** | fosse, rampe, parois, barrage percé, boutique, vanne et mer qui se vide, ciel | `server/World/Deep` (nouveau), `World/init`, `Docks`, `SluiceView`, `Sluice`, `QuayView`, `ZoneView`, `SkyView` | **oui** | 0, puis 1 |
| **5. Ce qu'on voit** | baleine, vol, coups, monstre, Bob, articles, carnet à 18 | `client/WhaleView` (nouveau), `Moves/*`, `MonsterStyles`, `Cast`, `Tics`, `AlbumLayout`, `Shelves`, `BrushModel`, `PotModel` | **oui** | 0, 3, puis 2 |
| **6. Réglage** | mesures finales, page de chaque zone, partie jouée en entier, porte à 14 | `Balance`, docs | oui, après 4 et 5 | tous |

- 1 et 2 ajoutent tous deux des lignes à `build.mjs`, `ids.json` et `ArtIds` : merger 1, puis faire intégrer à 2. L'envoi des images sur Roblox attend le feu vert du pilote.
- 4 et 5 sont les deux seuls à vouloir Studio en même temps.

### Les noms du socle

Les cotes et les nombres du § 2 sont dans le code, aux endroits ci-dessous. **Le chiffre de la porte** est `need` de `deep` dans `shared/Zones` : 14. Une zone dont le chiffre est `Zones.NEVER` (99) est en chantier : `Zones.isComing(zone)` est vrai et
le jeu ne bâtit, n'affiche, ne prépare ni n'annonce rien d'elle. Les tests du monde la sautent de même ; ouverte, ils l'exigent bâtie et atteinte à pied. `tests/lib/Deep` charge au choix le jeu avec la zone ouverte ou en chantier.

| Quoi | Où, sous quel nom |
|---|---|
| Zone, porte, boutique | `deep`, `gate.isBare`, `wreck` ; `Zones.isComing(zone)`, `Zones.isShopComing(boutique)` |
| Lieu | `Layout` : `TERRACES` `deepRamp` et `deep`, `LANDMARKS` `whale` (`wide`, `tall`), `CHARACTERS.bob`, `SNEEZE` (là où l'on retombe), `WALL_LOW`, murs `Deep` ; `Zones.walls()` : les murs du moment |
| Pages et dessins | `reef`, `tongue` ; `oyster`, `jelly`, `puffer`, `diver`, `sub` ; grand dessin `leviathan`, sa cinquième affiche au mur une fois la zone ouverte (`Layout.WALL.late`) |
| Monstre | `punch` (`Species`, `MonsterStyles`) |
| Gribouillis | `kado`, `plouf` dans `Characters.LIST` ; `meduz`, `splaf`, puis `vrill`, `ouate`, `bizou` (#141, [ciel.md](ciel.md)), qui iraient dans `Characters.COMING` si la zone était en chantier ; tics `rummage`, `flop`, `buzz`, `surf`, `dizzy`, `wring`, `kiss` |
| Coups | `Balance.moves` : `kado` { drops, work, lasts }, `plouf` { radius, work, stun, rest }, `meduz` { seconds, wide, layers, rest }, `splaf` { count, width, work }, `vrill` { most, long, width, work, lands }, `ouate` { seconds, dries, near, work, rest }, `bizou` { count, work, lands } |
| Éternuement | `Balance.sneeze` : `field`, `drawings`, `faces`, `first` (dessins du premier d'une partie), `warn`, `flight`, `calm`, `coins`, `ink`, `tokens` |
| Articles | `Balance.brushes[4]` (Airbrush), `Balance.pots[9]` (Bathtub), `Balance.notches.shops[4]` ; places dans `Shelves` |
| Quêtes de Bob | récompenses dans `Balance.quests`, textes dans `QuestList` |
| Trombones, commandes | `wreckBack`, `reefEnd`, `bathPlug`, `bigAnchor`, `whaleCheek` ; commandes `tongue`, `punch` |

**Qui sort du kiosque** : Kado et Plouf dès le début, et `zone = "deep"` fait attendre Méduz et Splaf, puis Vrill, Ouate et Bizou (#141). Le carnet en compte vingt et un, mais aucune
boulette, même offerte, ne donne ces cinq-là à un joueur qui n'a pas ouvert la zone (`Characters.isOut`). La liste se fait au chargement : dans un test, changer `need` avant de charger quoi que ce soit d'autre, ou partir de `tests/lib/Deep`.

**L'éternuement** (`server/Sneeze`), à lire par le lot 5 :

| Nom | Genre | Contenu |
|---|---|---|
| `Tickle` | attribut du joueur | dessins comptés, de 0 à `TickleNeed` ; pour l'étape, lire `WhaleMood` |
| `TickleNeed` | attribut du joueur | dessins que demande cet éternuement-ci : `first` pour le premier d'une partie, `drawings` ensuite |
| `WhaleMood` | attribut du joueur | l'étape : `rest`, `squint` (dès `faces[1]`), `puff` (dès `faces[2]`), `warn` (dès `faces[3]`, l'annonce), à proportion pour le premier, `calm` (elle se mouche) |
| `sneezeWarn` | événement | l'annonce : `seconds` |
| `sneeze` | événement, vu de tous | elle éternue : `flies` (vrai s'il s'envole), `seconds` du vol, départ `x`, `y`, `z`, arrivée `toX`, `toY`, `toZ` (absents sans vol), `coins`, `ink` |
| `drop`, `take` | événements de `Drops` | ses jetons, comme ceux d'un monstre ; `drop` porte `by` = `sneeze`, et `seconds` compte le vol en plus. Il part en même temps que `sneeze` : à montrer quand le joueur retombe |
| `player.sneeze` | état du serveur | `count`, `warnUntil`, `calmUntil`, `hasSneezed` ; en vol, `player.flyingUntil`, celui des lance-pierres |
| `WideLeft` | attribut du joueur | secondes de pinceau géant (Méduz) ; son événement `move` a aussi `seconds` |
| `DampLeft` | attribut du joueur | secondes où sa peinture sèche lentement (Ouate) ; son événement `move` a aussi `seconds` |
| `move`, `from` et `to` | événement | les bouts { x, z } du couloir de Vrill et de Flash : le client suit la même ligne que le serveur |
| `drop`, `by` = `kado` | événement | les taches de Kado, juste avant son `move` |
| `monster`, `act` = `stun` | événement | étourdi par Plouf pendant `seconds` ; le coup qu'il annonçait est annulé |
| `seen.deep` | sauvegarde | la scène d'ouverture a été vue ; attribut `Seen`, zones séparées par des virgules. L'écran l'annonce par `Remotes.Collection:FireServer("seen", "deep")` : sans réponse, sans délai entre deux demandes, refusée si la zone est fermée |

But de quête : `{ on = "sneeze" }`, et `{ on = "sneeze", where = { flies = true } }` pour `bobFly`.

**Le lieu, bâti** (lot 4) : `server/World/Deep` (le fond, le même pour tous ; le modèle `Whale` porte la carte dont le visage changera), `client/SeaView` (la nappe, l'écume, la scène) et `client/SluiceView` (la vanne). `Sluice.opening` donne le déroulé.
La scène attend qu'aucune goutte ne vole plus vers la vanne ; le panneau « 14 » (`SluiceNumber`) descend dans le barrage avec elle.

**Le départ d'essai** (`server/TrialStart`), dans Studio seulement et une fois la zone ouverte : un panneau jaune et noir « TEST », devant à droite de son atelier. `E` ou le doigt : le joueur prend la partie de `server/TrialSave` (bon joueur simulé, à deux heures,
treize gribouillis), son encre déjà versée, reçoit une boulette qui donne toujours le quatorzième, et se retrouve sur le quai face à la vanne. Studio n'enregistre rien : relancer la partie le remet à zéro. Refaire la sauvegarde : `tools/depart.luau`, puis `tools/depart.mjs`.
À retirer avant une sortie : ces deux modules, `TrialStart.spec`, et la ligne `TrialStart.start` d'`init.server`.

**Fait par le lot 5a** : Punch Fish (8,8 studs, il se perfore en trois trous), Captain Bob (`dry`, puis `floats`, l'allure que donne `bobFly`), l'Airbrush et la Bathtub, la fiche « a long band », le moment du léviathan et sa cinquième affiche.
Le mur garde sa largeur : à cinq, une affiche fait 8,6 studs au lieu de 11. Le carnet garde une rangée par rareté jusqu'à seize ; à dix-huit, les raretés se suivent sur trois rangées de six, 45 px sur Galaxy A06 (34 avec une rangée par rareté), et des noms de 11 px. Mesures prises dans Studio : cet appareil ne laisse que 280 px de haut au carnet, pas 338. À vingt et un (#141) : 38 px de large, 62 de haut avec le nom et les étoiles, qui se touchent aussi.

**Fait par le lot 5b** :

- **La baleine** : `client/WhaleView` (l'affichage, chez son seul joueur) et `client/WhalePoses` (ses poses, calcul pur). Elle lit l'étape dans `WhaleMood`, jamais un nombre. Ses pupilles et ses joues sont des ronds posés devant son image : elle suit vraiment qui la chatouille.
- **Le bord de la langue ondule pendant l'annonce** : c'est lui qui montre d'où l'on s'envole. Le grand crayon s'efface pendant ce temps.
- **« AAAH... » et « ACHOO! »** tiennent chacun dans leur moitié d'écran, entre les boutons et le joueur, même quand la baleine est hors de vue.
- **Le vol** : `SlingView.onEvent(event, root, true)`, sans élastique ; chaque gribouillis part de là où il est. Un carnet ouvert se ferme ; une boulette en cours d'ouverture n'est pas coupée. Le serveur tient la caméra pendant le vol (`server/CameraHold` : un KO et un vol peuvent se chevaucher).
- **Les coups** : Kado vide son pot, Plouf ouvre une onde et fait tourner des étoiles au-dessus d'un monstre sonné (`DizzyStars`, celles du KO), Méduz électrise le pinceau (`GearView`, et son carré en haut à droite), Splaf surfe d'un bord à l'autre (`ride`, lu par `MoveView`). Chacun a son animation dans `MoveDemo`.
- **Piège** : un `Decal` ne dit pas s'il est chargé, et presque transparent il ne se charge pas toujours. Au changement de visage, la baleine disparaissait 1,5 s. Il faut des `ImageLabel` (`IsLoaded`), et garder l'ancienne image jusque-là.

**Critères visibles**

- Lot 1 : la baleine se reconnaît en ombre à 60 px ; ses quatre visages se distinguent à 440 studs, taille simulée.
- Lot 3 : troupe seule sur la langue pendant 10 min, zéro éternuement ; quatre coups dans les limites de `Combo`.
- Lot 4 : de son atelier, on voit la baleine derrière la vanne ; on descend et on remonte sans sauter ; aucun trou vers le vide.
- Lot 5 : quelqu'un qui n'a rien lu comprend au premier « ACHOO » ; sur Galaxy A06, le vol ne retourne pas la caméra.

**Tests à écrire**

- `Sneeze.spec` : seuls les dessins touchés comptent ; 70, annonce, vol, calme ; sorti à temps, pas de vol mais les jetons ; KO, dialogue ou boutique, pas de vol ; compte gardé pendant une pause ; pots pleins.
- `Collection.spec` : Méduz et Splaf ne sortent pas zone fermée, y compris d'une boulette offerte ; 14 atteignables sans néon ; 18 au total.
- `Zones.spec`, `World.spec` : sol à -12 là où `groundAt` le dit, murs jusqu'en bas, personne sous la carte, 5 cachettes atteintes à pied.
- `Quay.spec` : 14 cases, une par gribouillis ; vanne levée au-dessus de la tête du joueur.
- `Combos.spec` : `boucan + meduz` sur la langue parmi les cas rejoués.

**Pièges déjà repérés dans le code**

- **Les murs partent de y = 0** : `World/init` (`WALL_TOP / 2`) et `ZoneView` (`TALL / 2`). À -12, on passerait dessous. Les descendre à -20.
- `Docks` pose des collines d'horizon et un sol sombre (`plain`) **à l'emplacement de la fosse** : à reculer au nord de z = -400 et à découper.
- La dalle `Ground` de la ville (`Downtown`) couvre aussi la fosse, à y 0 : les tests, porte à 14, butent dessus partout. À arrêter avant z -198.
- De l'atelier 1, le bateau amarré (`Docks`, `buildBoat`) cache le milieu de la baleine : le test « La vue depuis les ateliers » le dit. À déplacer ou à baisser.
- Le bout de la bande de l'Airbrush, plus longue que large, ne peignait rien : `Brush.targets` cherchait les dessins à sa largeur près. Corrigé.
- Une quête qui demande vingt dessins d'un genre (`needs`) en aurait rempli la page : quatre à la fois au plus (`Quests.wanted`).
- `ZoneView` lit `panes[id].gate` pour chaque zone fermée : une porte sans vitre doit y être prévue.
- `Upgrades.MAX_SLOTS` vaut le nombre de gribouillis : les cases 15 à 18 s'ouvrent d'elles-mêmes, à 770 000 pièces et plus. Voulu.
- `Sluice` compte des pages (`Balance.sluice.pages`, attribut `PagesTurned`) : passer à `Found`. `monde.md` et `carte.md` disent l'inverse, à corriger dans la même PR.
- `Quay.spec` attend 12 cases.
- `Drops.loot` garde les jetons sur la page du joueur : après le vol, sa page doit déjà être `reef`.
- Tout ce qui est posé près du barrage, côté mer, doit rester sous la ligne de vue de qui est en haut de la rampe, ou s'y voir en entier : un coin du conteneur couché dépassait seul (`WorldDeep.spec`).
- Au bord sud, la caméra passe derrière et au-dessus du barrage : il s'efface alors pour ce joueur, pied (`DamFoot`, `DamRib`), berge sous le bassin (`DamBank`, à part du sol de la ville), bassin et panneau rangé compris (`Roofs.isDamAway`, `QuayView.dam`, `Dam.spec`). Une pièce ajoutée au barrage va dans cette liste ; sans son pied, les jambes restent cachées vers z = -214, sans la berge, tout le joueur dans la boutique.
- `Layout.JETTY.north` sert aussi à `QuayView` (bittes au bout de la jetée) : elles gêneraient le passage.

## 6. Ce qui peut rater

| Risque | Signe | Réponse |
|---|---|---|
| Le vol agace au bout de dix fois, même à 84 dessins | il quitte la langue pour l'éviter | monter encore `Balance.sneeze.drawings`, et le butin d'autant |
| Deux nappes d'encre et une baleine de 110 studs coûtent en fluidité | mesure avant et après au même endroit, lot 4 | une seule image de baleine visible, vagues retirées |
| La fosse se lit comme un trou vide depuis la rampe | capture du lot 4 | rapprocher les algues, baisser les parois |
| Il n'a que 10 à 13 gribouillis et ne voit rien au matin | sa sauvegarde | préparer l'essai avec `tools/studio/bench.luau`, en le lui disant |
| Trop de jaune sur les pages | relevé `tools/fields.luau` | `sub` en deux exemplaires dans `kinds`, ou `diver` en rouge |

**Version réduite**, jouable et honnête, si la nuit ne suffit pas. On retire dans cet ordre :

1. la Bathtub et les crans, il reste l'Airbrush ;
2. Méduz et Splaf : il reste 16 gribouillis, la porte tient toujours à 14 ;
3. `bobPearls` et `bobReef` ;
4. le léviathan : le récif prend les grands dessins qui existent ;
5. le récif entier : la langue seule, l'éternuement retombe sur sa propre page.

**À ne jamais retirer** : la vanne qui s'ouvre, la mer qui se vide, la baleine et son éternuement. Sans l'un des trois, garder la porte fermée et « COMING SOON ».

## 7. Mesures : comment, et leurs limites

- Montage gardé hors du dépôt, dans `worktrees/.briefs/nuit-4/lot-c/essai-deep/` : un chargeur qui ajoute zone, coups et éternuement au vrai code, et des copies des outils. Le remettre dans `tools/essai-deep/`, lancer `node tools/essai-deep/copie.mjs`, puis par exemple
  `DEEP='{"need":14,"early":["kado","plouf"]}' lune run tools/essai-deep/longue.luau 6 110`.
- Portes à 12 et 13 sans nouveaux : 16 parties de 150 min, joueur qui explore. Essais à 13 et 14 : 6 parties de 110 min, joueur qui ignore les trombones. Trois autres parties à 14, sur 150 min : 69 min au milieu.
- Dans cet essai, le joueur ne va plus sur les conteneurs, et les nouveaux dessins sont remplacés par des dessins de même taille et de même couleur. **Le joueur qui explore y reste parfois bloqué** : ses chiffres avec la zone ne sont pas donnés.
- **Non mesuré** : quêtes de Bob, première heure de qui explore, étourdissement de Plouf, fluidité, tout ce qui se juge à l'œil. Aucun humain n'a joué cette zone.
