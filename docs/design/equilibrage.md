# Gribouillis : rythme, prix et force des coups

23 décembre 2026, issue #14. Remplace la version du 22 décembre (fleurs, bulles, paillettes). Les règles sont dans
[premiere-heure.md](premiere-heure.md). **Tout est simulé** par `tools/balance/`, sauf ce qui est marqué « en jeu ».
Durées en temps de jeu cumulé, `testCoinMultiplier` à 1.

## Réponses courtes

- **La première heure tient** : 7 cases, Rouleau à 42 min, Abysses à 45 min, 5 min au plus sans achat ni nouveauté.
- **Ensuite ça s'espace** : une zone nouvelle à 2,9 h, 5,5 h, 9,7 h et 15,5 h, mais des creux de 11 à 17 min dès la 2e heure et
  de 26 à 37 min après 10 h.
- **Trois coups sur quatorze ne servaient à rien** (Mine, Boucan, Tako) et un écrasait tout (Mégalo) : corrigés.
- **Choisir la couleur de sa page ne rapporte rien** : les coins cornés sont écartés.
- **Plafond à 28 cases**, pas 40 : avec un seul exemplaire de chacun, 40 cases obligeraient à posséder tous les néons.

## Ce qui est mesuré, ce qui ne l'est pas

| Petit pinceau, 4 gribouillis | Encre par minute | Durée d'une page |
|---|---:|---:|
| En jeu, pilote automatique | 740 | 120 s |
| Joueur moyen simulé, sans hésitation | 727 | 120 s |
| Robot simulé, sans trajets | 1 248 | 75 s |

- **Fidélité** : avec les prix du prototype, le simulateur donne 1 956 encre/min et 28 pages en une heure, contre 1 862 et 27
  pour `tools/pace.luau`. À équipement fixe, il est 4 à 11 % au-dessus ; pour le joueur immobile, 20 %.
- **Le jeu est plus lent que la simulation à cause du joueur**, pas de la troupe : elle suit les mêmes règles des deux côtés.
  Une seule valeur porte cet écart : `tempsPerdu`, 70 % du temps de peinture pour le joueur moyen.
- **Les 740 sont supposés comprendre les trajets**, avec des pots de 1 000 (ce qu'impose l'ordre d'achat à ce stade).
- **Hypothèses** : que le pilote joue comme un humain moyen ; les profils débutant et adroit ; l'aller-retour à l'atelier,
  non mesuré en jeu ; la marche à 16 studs/s ; tout ce qui suit Les Abysses (zones, quêtes, 5 gribouillis par zone).

Pour recaler : changer `config.mesures` en tête de `tools/balance/config.luau`, puis
`lune run tools/balance/run.luau calage`, et ajuster `tempsPerdu` jusqu'à retrouver les deux mesures.

## La première heure, par joueur

| | Débutant | Moyen | Adroit | Cible |
|---|---:|---:|---:|---:|
| Revenu à équipement égal, part du robot | 49 % | 66 % | 82 % | débutant : 50 % |
| Première page | 5 min | 3 min | 2 min | |
| 1re boulette (quête 3) | 12 min | 7 min | 5 min | |
| Pinceau large | 21 min | 14 min | 12 min | |
| Rouleau | 56 min | 42 min | 34 min | 40 min |
| Les Abysses | 65 min | 45 min | 37 min | 47 min |
| Cases à 60 min | 6 | 7 | 7 | 7 |
| Gribouillis différents à 60 min | 10 | 12 | 13 | |
| Plus longue attente | 6,1 min | 4,9 min | 4,7 min | 5 min |

Médianes de 9 parties. L'attente compte achats, boulettes, quêtes et nouveautés ; certaines parties montent à 6 ou 8 min.
Le joueur moyen passe un quart de l'heure hors de la page (trajets, quêtes, boulettes) et sort 1 à 2 min à la fois.

**Dans le jeu, collection sans les coups (#41)** : `lune run tools/pace.luau collection gifts`, joueur moyen, 9 parties, 4 boulettes
offertes : celle de la quête 3, et trois aux minutes du document. À 60 min : 6 cases, 11 boulettes et 9 à 10 gribouillis, contre 7, 14 et 12 ici. L'écart vient de ce
qui manque encore au jeu : sans coups, ni gommes, ni quêtes 4 à 10, ce simulateur donne lui aussi 6 cases, et 9 boulettes dont 1
offerte (7 achetées dans le jeu). Les prix n'ont pas à bouger.

## Le jeu n'avance pas tout seul (#101)

Troisième retour du bêta-testeur : boombox à x3 « à l'infini quasiment », dessins qui « continuent de se peindre tout seuls », Buvard qui dispense de rentrer. Mesuré par
`tools/seul.luau` (`fete`, `suite`, `quete`, `encre`), une page à la fois, 15 min par partie : le joueur moyen, et un joueur équipé, sans temps mort, qui cherche les boombox.

| Page | Sous boombox, moyen | équipé | À x3, moyen | équipé |
|---|---:|---:|---:|---:|
| `first` | 10 → 5 % | 96 → 23 % | 2 → 0 % | 85 → 5 % |
| `skatepark` | 72 → 22 % | 99 → 25 % | 55 → 3 % | 97 → 15 % |
| `quay` | 77 → 20 % | 99 → 25 % | 59 → 2 % | 97 → 17 % |
| `deck` | 80 → 24 % | 99 → 25 % | 63 → 5 % | 97 → 18 % |
| `bigtop` | 9 → 5 % | 65 → 21 % | 0 → 0 % | 18 → 1 % |
| `ghosts` | 60 → 15 % | 98 → 25 % | 37 → 1 % | 93 → 13 % |
| `hill` | 9 → 4 % | 78 → 19 % | 1 → 0 % | 51 → 2 % |
| `nest` | 49 → 5 % | 96 → 27 % | 9 → 0 % | 87 → 10 % |

- **La main du joueur d'abord** : un coup, une boombox ou une bombe ne partent que s'il a touché ce dessin un jour, et s'il a peint, où que ce soit, depuis moins de 9 s
  (`Balance.page.handSeconds`). Encre de la première heure : 2 262 à 9 s, 2 237 à 12 s, soit rien. Rejeté : compter depuis sa touche sur ce dessin-là. Sur une page avancée, la troupe met plus longtemps à
  le finir, et les rares devenaient fades.
- **Une fête a une fin** : 15 s à partir de la première boombox. Les suivantes ajoutent un cran, sans rallonger. Puis un calme de 20, 30 ou 45 s selon les crans atteints
  (`Balance.beat.rest`) : les boombox quittent les pages avec la musique, le dessin commencé garde sa peinture, et le crayon n'en retrace qu'après. On n'en peint donc
  jamais une pour rien. Les parts de pizza suivent la même règle : pendant le calme, ou à x3, elles attendent au comptoir.
- **Pas de réaction en chaîne** : une goutte (bombe ou château d'eau) ne vise jamais une boombox ni une bombe. Joueur les bras ballants, le dernier coup ou la dernière goutte tombait
  jusqu'à 60 s plus tard sur presque toutes les pages ; **13,3 s au pire aujourd'hui**, partout, pour 15 permises. L'averse d'une page tournée par la troupe seule attend que le joueur repeigne ; la course de
  Skwiz se perd si elle ne part pas dans les 6 s ; Mégalo cesse de peindre quand le joueur s'arrête.
- **Toute l'encre passe par les pots.** Part payée ailleurs, avant : Buvard 41 % (joueur moyen) et 89 % (équipé, qui ne rentrait plus jamais), Plume 13 et 5 %. Aujourd'hui 0 %,
  pour les quatorze ; le test `Moves` le garde.
- **Trois boombox à la fois** (quête de Sket) : 0,1 à 1,5 min au milieu selon la page. Sauf sous le chapiteau, joueur moyen : 4,9 min. Tant que la quête en demande, le calme reste à 20 s.
- **Rejeté** : aucune boombox retracée pendant la fête. Le x3 disparaissait (0 à 2 %), et la quête devenait impossible au nid, qui n'a que deux places de cette taille.

### Portes à 4, 8 et 11

3, 5 et 8 avant. `lune run tools/portes.luau`, joueur moyen, 18 parties, avec les deux boulettes de quête du lot « explorer » (à 45 et 60 min) :

| Porte | Avant, au milieu | Après, au milieu | Au plus tôt, au plus tard |
|---|---:|---:|---:|
| Quais | 5 min | 10 min | 4 et 11 |
| Fête | 13 min | 19 min | 17 et 30 |
| Colline | 27 min | 43 min | 31 et 60 (9 sur 10 avant 50) |

- Sans ces deux boulettes, avant de relever les coups : 52 min au milieu, et pas ouverte à une heure dans certaines parties.
- **Le chiffre seul ne suffit pas**, c'est la chance des boulettes qui décide : à 3, 6 et 10, la colline s'ouvrait à 32 min au milieu, et jamais en 90 min dans certaines parties. D'où la
  garantie : **après deux doublons de suite, la boulette suivante est nouvelle** (`Balance.boulettes.newAfter`), jamais un néon promis, sinon le 1 % affiché serait faux.
  Après un seul doublon, la colline s'ouvrait à 34 min, dès 25 : trop tôt. Quatre : les cases du kiosque suffisent, sans chance.
- **Rouleau** : 38 min au lieu de 33 (il se vend à la fête) ; l'objectif était 42.
- **Revenu de la première heure** (9 parties, deux boulettes comprises, erreur type 59) : 3 238 d'encre par minute avant, **2 302 aujourd'hui (- 29 %)**. Il était tombé à 1 890 avant qu'on relève les
  coups. Le reste vient des règles, des pages riches qui s'ouvrent plus tard, du retour à pied et des KO (#103). Aucun prix n'a bougé.

### La dernière case de la vanne (#115)

La porte à 14 s'ouvrait à 86 min au milieu, et jamais en 150 min dans 4 parties sur 36. Ce n'est pas l'encre : passé 11 gribouillis, presque tout est doublon, et les boulettes 10 à 14 coûtent 19, 29, 43, 65 puis 97 k. Deux doublons de suite y prennent jusqu'à une demi-heure.
Règle ajoutée : **à 13 trouvés, vanne fermée, la boulette suivante est nouvelle** (`Balance.boulettes.late`, `Upgrades.newAfter`). Jamais un néon promis, et la garantie ordinaire revient à l'ouverture.

`tools/depart.luau`, joueur moyen, mêmes graines, 115 min :

| Essai | Parties | Porte à 14, au milieu | Ouverte en 110 min | Première heure |
|---|---:|---:|---:|---:|
| Sans rien | 24 | 71 min | 18 sur 24 | |
| Un seul doublon dès 11 trouvés | 36 | 62 | 32 sur 36 | + 5,6 % |
| **À 13, la suivante** | 36 | **58** (38 à 100) | **36 sur 36** | **+ 2,8 ± 1,2 %** |

- Portes à 4, 8 et 11 : 10, 19 et 43 min, aux mêmes minutes dans chaque partie, puisque la règle ne joue qu'après.
- **Baisser le prix, rejeté** : essayé sur les 7 parties les plus lentes. Plafond à 15 000 (`cap` 30) : 2 encore au-delà de 110 min. À 10 000 (`cap` 20) : aucune, mais 20 boulettes achetées en 110 min au lieu de 12.

### Une petite page peut être en fête sans fin

Sur une page petite et ramassée, une troupe forte finit une boombox dès que le calme cesse, et un seul cran donne le calme le plus court (15 s de fête, 20 de calme, soit 43 % au plus). Sur la langue de la baleine, ni 3, ni 4, ni 5 dessins
moyens ne passaient sous les 38 % permis. **Pour toute nouvelle petite page : essayer `tools/combos.luau equipes` sur plusieurs graines, et se passer de boombox si elle dépasse.**

### Ce qu'un coup n'a pas le droit de faire

« Il ne faut pas qu'il y ait des combinaisons […] complètement abusées », mais fortes, oui, surtout avec les plus rares. **Pour tout nouveau gribouillis, coup ou objet** :

1. Rien ne part sans la main récente du joueur : ni coup, ni effet, ni objet.
2. Un coup n'en déclenche pas un autre, et ne vise pas exprès une boombox ou une bombe pour elle.
3. Un effet qui dure a une fin, et ne se renouvelle pas tant qu'il court. Après une fête, un calme ; après un cri de Zippy, un temps de souffle.
4. L'encre ne devient des pièces qu'à la cuve (`Wallet.pour`). Un coup peut remplir les pots, les agrandir, jamais les contourner.
5. Face à un monstre, un coup part aussi sans le joueur, mais alors il le blesse et ne peint rien (`Moves.fight`, `isBlunt`).
6. Ce qui attend (une course, une averse) se perd ou attend le joueur ; cela ne part pas sans lui.
7. Il peut toucher toute la page, pas la recouvrir : six à huit cibles au plus ont un trait, un bras ou une tache, les autres sursautent, et les dessins finis se lèvent en vague
   (`Wave`), sous un seul nombre. Pour Volt et ses 17 dessins : 9 debout à la fois au lieu de 17.

**La commande à lancer**, une minute environ chacune, à 3 h puis à `40min`, sur une page de chaque zone (`first`, `quay`, `ghosts`, `hill`) :

```bash
lune run tools/combos.luau paires 3h ghosts decor <son id>   # toutes ses paires ; sans id : les 91
lune run tools/combos.luau equipes 3h ghosts                 # les équipes entières les plus prometteuses
lune run tools/moves.luau force heure 30 <son id>            # sa force, à comparer à celle de sa rareté
```

Elle échoue dès qu'une limite de `tests/lib/Combo.luau` est dépassée. **Ajouter un objet au banc** : une entrée dans `Combo.EXTRAS` (`given`, ou `step` pour le poser comme le ferait un joueur qui en
abuse), puis son nom à la place de `decor`. `Combos.spec` rejoue à chaque contrôle les six cas les plus risqués.

| Limite | Valeur | Pourquoi pas le repère de départ |
|---|---:|---|
| Dernier coup ou dernière goutte après le dernier geste | 15 s | 10 s demandées ; la main compte 9 s, puis une averse entière |
| Dessins finis de 15 à 30 s après, face à la troupe au repos | 3 fois | si peu de dessins qu'un ou deux doublent la valeur |
| Sous boombox, à x3 | 38 %, 25 % | 35 et 20 visés, et tenus (30 et 19 au plus), dans une partie sans arrêt ; au banc, chaque pause efface un calme |
| Joueur immobile dix minutes, face au même joueur actif | 35 % | jugé sur une équipe entière : dans une paire, les compagnons n'ont pas de coup. Ses pots pleins l'arrêtent |
| Sous le cri de Zippy | 50 % | 6 s de cri, 6 s de souffle |
| Revenu face aux équipes de mêmes raretés | 2 fois | |

**Trouvé et corrigé** : l'averse du château d'eau 45 s après le dernier geste, la course de Skwiz 24 s après (banc) ; les coups contre un monstre qui peignaient sans le joueur, le cri de Zippy sans fin (relecture ;
`monstre` est depuis une entrée de `Combo.EXTRAS`). **Aujourd'hui, aucun dépassement** : 273 parties en paires et 112 en équipes entières, monstres compris. Équipe la plus forte : 1,43 fois la médiane. Immobile :
3 à 16 % de l'actif à 3 h, 27 % au plus à 40 min.

## Les quatre grands décors (#46, dans le jeu simulé)

`lune run tools/pace.luau decor <plan> 9 <première graine>`, un plan par processus. Joueur moyen, 60 min, 18 parties ; il colorie un
décor au plus entre deux achats, dès que ses pots le paient. Erreur type : 10 à 30.

| Décor | Prix en encre | Fini à (médiane) | Encre par minute s'il est seul, offert au départ |
|---|---:|---:|---:|
| Aucun | | | 1 295 |
| Camion à pizzas | 1 800 | 20 min | 1 324 (+ 2 %) |
| Panier de basket | 2 200 | 23 min | 1 295 (0 : il déplace, il ne paie pas) |
| Mur d'enceintes | 2 600 | 36 min | 1 294 (0) ; 1 347 contre 1 239 (+ 9 %) pour qui peint à côté |
| Château d'eau | 3 500 | 42 min | 1 373 (+ 6 %) |

- **Les quêtes de Sket tombent aux mêmes minutes** (4,6, 6,4 et 8,5), et rien ne bouge avant le pinceau large (17 min).
- **Tout colorier dès que possible retarde la suite** : Rouleau à 47 min au lieu de 38, 1 143 d'encre par minute sur l'heure au lieu de
  1 250 avec les seuls anciens décors. C'est le choix du joueur : l'encre versée dans un décor n'achète pas de pinceau.
- **Mur d'enceintes à 2,5** : à 1,5, peindre à côté rapportait moins que peindre partout ; à 3, plus de 10 %. La troupe attend surtout
  son joueur, donc sa cadence pèse peu si l'on ne choisit pas sa place.

## Quête 4 et rampe du quai (#55, dans le jeu simulé)

- Sans les coups (#43), joueur moyen, 6 parties de 60 min, avant et après : 1 258 et 1 278 d'encre par minute (+ 1,6 %, dans le bruit), 16 pages. Quêtes de Sket
  à 4,6, 5,8 et 8,5 min (4,6, 5,9 et 8,5 avant). Le pont est rendu à 15,4 min et ses 500 pièces ne déplacent aucun prix.
- **Avec les coups**, qui accélèrent les pages (9 parties) : le pont est rendu à **12,4 min** (11,8 à 13,0), pour 13 visées ; quêtes de
  Sket à 3,6, 5,0 et 6,9 min, pour 5, 6 et 8 visées.
- **Rampe du quai : 400 encre**, entre la rampe du bord de la page (140) et le bus (600). Elle ne rapporte rien, elle déplace. Son effet sur le temps de
  trajet n'est pas mesuré.

## De 1 h à 25 h (joueur moyen)

| Heure | Pièces par heure | Cases | Gribouillis | Zone | Attente la plus longue |
|---:|---:|---:|---:|---|---:|
| 1 | 120 000 | 7 | 12 | Les Abysses (45 min) | 5 min |
| 2 | 450 000 | 9 | 15 | | 11 min |
| 4 | 1,7 M | 13 | 20 | Fête hantée (2,9 h) | 17 min |
| 8 | 5 M | 17 | 27 | Préhistoire (5,5 h) | 19 min |
| 12 | 16 M | 20 | 30 | Ville néon (9,7 h) | 28 min |
| 18 | 40 M | 24 | 38 | Espace (15,5 h) | 37 min |
| 25 | 89 M | 26 | 39 | | 31 min |

Pinceaux : Aérographe à 1,6 h, Tampon à 4 h, Bombe de peinture à 10 h, Seau magique à 19 h. Bee Swarm, même calcul qu'en
décembre : 10 abeilles à 1,9 h, 25 à 11 h. Nous donnons 10 cases à 2,2 h et 20 à 10,5 h : un rythme voisin.

**Trous restants**, du plus gênant au moins gênant :
1. **De 1 h à 4 h**, encore 11 à 17 min sans rien (21 avant l'Aérographe et le recalage). Il manque des quêtes aux Abysses :
   une toutes les 5 pages simulée.
2. **Après 10 h**, jusqu'à 37 min entre deux achats. Acceptable pour une séance longue, pas pour 25 min par jour.
3. **Vers 21 h, la collection est complète** (39 sur 39) : c'est la place des versions brillantes.

## Les coups dans le jeu (#43)

Mesurés par `tools/moves.luau` avec les vraies règles et les réglages de `Balance.moves` : part du revenu due au seul coup, dans une même équipe dont les autres n'en ont pas, joueur moyen, trajets
compris, 12 à 30 parties de 20 min. Erreur type : 1 à 1,5 point. Ce tableau prime sur le suivant, qui reste celui du simulateur du document.

| Gribouillis | Rareté | À 40 min | À 3 h | Réglage depuis #101 (avant) |
|---|---|---:|---:|---|
| Blot | crayon | 2,5 % | 3,4 % | 4 dessins, 1,3 S (2 ; 1,1) |
| Zippy | crayon | 3,4 % | 2,7 % | troupe + 100 % pendant 6 s, puis 6 s de souffle (+ 85 %, 5 s, sans souffle) |
| Grumpf | crayon | 4,0 % | 2,6 % | 4,5 S (3) |
| Plume | crayon | 3,2 % | 4,1 % | nouveau coup : 2 avions ; un seul ne valait rien |
| Mine | crayon | 3,8 % | 4,0 % | 5 S par jumeau (1,8) |
| Krok | feutre | 4,9 % | 4,9 % | 9 petits dessins (4) |
| Skwiz | feutre | 5,0 % | 10,5 % | 4 S, bande de 5,5 studs (2 ; 4) |
| Radin | feutre | 4,5 % | 5,4 % | x7, une zone ne gagne que la mesure d'un dessin moyen (x3, zones entières) |
| Boucan | feutre | 5,6 % | 9,8 % | 8 dessins, 2,4 S (5 ; 0,7) |
| Tako | aquarelle | 7,7 % | 8,6 % | 14 dessins, 0,9 S (7 ; 0,3). Sous 1 S : un petit dessin reste à finir, la troupe y court |
| Buvard | aquarelle | 6,5 % | 2,0 % | nouveau coup : feuilles de 12 %, 6 au plus. À 3 h, les trajets ne pèsent plus que 5 % du temps : il ne peut pas mieux |
| Piko | aquarelle | 7 % environ | 10 % environ | rayon 25, 2,1 S (20 ; 1,2) ; mesuré à 2 S (5,9 à 7,6) et 2,3 S (9,2) |
| Kado (#115) | feutre | 4,7 % | 4,2 % | 2 taches d'encre au sol, 10 S en tout |
| Plouf (#115) | aquarelle | 6,9 % | 9,3 % | rayon 16, 5 S |
| Méduz (#115) | aquarelle | 4,9 % | 6,2 % | pinceau du joueur : 2,2 fois plus large, 3 fois plus de couches, 10 s, puis 10 s de souffle (essai à 1,7 et 2 : 2,7 et 4,0 %) |
| Splaf (#115) | néon | 11,4 % | 9,5 % | bande de 14 studs, 12 dessins, 8 S (essai à 5 S : 10,8 et 7,6 %) |
| Volt | néon | 9,6 % | 11,5 % | 17 dessins (6) |
| Mégalo | néon | 10,1 % | 14,4 % | 7 s, rayon 7, 1,4 S (5 ; 6 ; 0,8) |

- **Moyennes à 40 min** : crayon 3,4 %, feutre 5,0, aquarelle 7,1, néon 9,9. À 3 h : 3,4, 7,7, 6,9, 13,0. À rareté égale, l'écart à 40 min ne dépasse pas 1,6 fois.
- **Pourquoi tant relever** : avant #101, une bonne part de leur force venait des chaînes. Un coup finissait des bombes et des boombox que le joueur n'avait pas touchées, et leurs effets lui étaient comptés. Pièces par
  minute de Krok, Skwiz, Boucan, Tako, Piko, Volt et Mégalo réunis, mêmes 12 parties : 896 avant, 302 une fois les chaînes coupées.
- **Les lignes ci-dessous datent d'avant #101.**

- **Moyenne par rareté**, crayon, feutre, aquarelle, néon : 3,5, 5,5, 7,1, 10,4 % à 40 min ; 2,6, 6,0, 6,4, 10,0 % à 3 h. Aucun repli de Mine ni de Radin
  n'a été nécessaire.
- **Première heure**, 40 parties, boulettes offertes comprises, médianes sans puis avec les coups (cible) : cases 6 puis 7 (7) ; boulettes 11
  puis 12 (12 à 13) ; gribouillis 10 puis 10 (11 à 12) ; pinceau large 17,8 puis 14,3 min (14) ; Rouleau 51,9 puis 41,3 min (42).
- **Pages**, avec les coups (cible) : 3,3 (3), 6,7 (6), 9,4 (10), 12,3 (13), 15,7 (17), 18,9 (20), 22,1 (24), 25,5 (29), 29,1 (32), 33,0 (36), 36,8 (41),
  40,3 (44) min. Quatre atteignent ou dépassent 10 % d'écart : la 1re (+ 10 %), la 2e (+ 12 %), la 8e (- 12 %) et la 11e (- 10 %).
- **Quêtes de Sket** : 3,6, 4,7 et 6,9 min pour 5, 6 et 8 visées. Elles suivent les premières pages, et le document se contredit : il tourne la
  page 1 à 3 min et la 2 à 6. Les ralentir demanderait de ralentir ces pages.
- **Sans rien à peindre** : 2,4 % puis 3,0 % du temps sur la page, page qui tourne comprise ; 5,4 % puis 8,3 % pendant les cinq premières
  minutes, 2,5 s d'affilée. Blot seul finit alors des dessins que le crayon n'a pas encore remplacés.
- **Joueur immobile** : aucun coup ; 29 % du joueur moyen à 40 min, 17 % à 3 h (pots vidés sur place).

## Les monstres

Mesures et réglages : `docs/design/monstres.md`. La gomme voleuse (#60), qui mangeait les dessins commencés, n'existe plus.

## Force des 14 coups

Encre par minute due au seul coup, trajets compris. À 40 min : 7 gribouillis, revenu sans coup 1 800 (±10). À 3 h : 11
gribouillis, revenu sans coup 3 824 (±33).

| Rareté | Gribouillis : à 40 min / à 3 h | Écart à rareté égale |
|---|---|---|
| Crayon | Blot 60 / 198, Plume 60 / 29, Mine 42 / 127, Zippy 35 / 70, Grumpf 34 / 164 | x1,8 / **x6,8** |
| Feutre | Radin 135 / 81, Krok 102 / 206, Boucan 58 / 117, Skwiz 53 / 273 | **x2,5 / x3,4** |
| Aquarelle | Buvard 133 / 186, Tako 105 / 148, Piko 78 / 250 | x1,7 / x1,7 |
| Néon | Volt 153 / 286, Mégalo 140 / 541 | x1,1 / x1,9 |

- **Écarts de plus de x2, non corrigés** : Plume et Radin brillent tôt puis stagnent ; Blot, Grumpf, Mine, Krok et Skwiz
  montent avec la troupe. L'ordre s'inverse entre 40 min et 3 h : corriger l'un casserait l'autre, et cela donne une raison
  de changer d'équipe. À 3 h, Plume ne se distingue plus de zéro (29 ±33) : à surveiller en jeu.
- Un crayon vaut 1 à 5 % du revenu, un néon 7 à 14 % : la rareté se sent sans devenir obligatoire.
- **Replis** (à 40 min, affaibli / renforcé) : Mine 27 / 43, Volt 119 / 246, Radin 84 / 230. Le renfort de Mine ne se
  distingue pas de sa valeur actuelle (±15).
- **Compter en S, pas en couches.** S = travail d'un petit dessin de la page. Un nombre fixe de couches ne pèse plus rien
  après dix pages ; c'est aussi vrai de la bombe de peinture actuelle (3 couches par goutte).
- **Redessiner plus vite ne vaut rien** (ancien coup de Mine) : la page garantit déjà assez de dessins.

| Page choisie, à 40 min | Équipe à 4 rouges | Équipe mélangée |
|---|---:|---:|
| Neutre | 2 312 | 2 210 |
| Rouge | 2 287 | 2 207 |
| 3 boombox gardées | 2 386 | 2 265 |

Une équipe rouge trouve déjà assez de rouge sur une page neutre. Même un coup doublé sur sa couleur n'y change rien.

## Le joueur immobile

Dans le prototype, tout équipé, il gagne 5 % du robot pour un quart visé. Réglage proposé : **`idlePace` de 0,3 à 0,55**.

| `idlePace` | À 10 min | À 40 min | À 3 h | Revenu du joueur moyen |
|---|---:|---:|---:|---:|
| 0,3 (actuel) | 14 % | 11 % | 9 % | 2 254 |
| **0,55** | 26 % | 23 % | 17 % | 2 239 |
| 0,9 | 39 % | 39 % | 26 % | 2 247 |

Parts du joueur moyen, trajets compris. Le jeu ne devient pas passif : le joueur moyen gagne encore 4 à 6 fois plus,
et l'immobile n'a ni double, ni coup, ni quête, et doit quand même rentrer vider ses pots.

## Valeurs à reporter dans `Balance.luau`

| Réglage | Aujourd'hui | Proposé |
|---|---|---|
| `testCoinMultiplier` | 9 | 1 |
| `page.work.zone` ; `page.growth.zone` | 40 ; 0,3 | 42 ; 0,75 (puis 40 ; 0,75 avec les griffonnages, #16) |
| `page.turnCoins` | 40 x pages tournées | 6 S x pièces par encre de la zone |
| `rain.work` | 3 couches | 0,3 S |
| `brushes` (prix) | 1 500, 40 000 | 1 500, **7 500**, puis **Aérographe 60 000** (nouveau : bande de 14 x 34 studs, 7 couches), Tampon 350 000, Bombe 4 M, Seau 35 M |
| `notches.after` | 800 000 | 150 M (après le Seau) |
| `pots` (contenance : prix) | 5 tailles | 400 : 150 ; 1 000 : 450 ; 2 500 : 1 300 ; 5 000 : 4 000 ; 10 000 : 10 000 ; 18 000 : 50 000 ; 30 000 : 200 000 ; 50 000 : 600 000 ; 80 000 : 2 M ; 120 000 : 6 M ; 180 000 : 20 M ; 260 000 : 60 M |
| `slots` (prix) | reporté (#41) | 400, 620, 960, 2 400, 6 000, 15 000, 45 000, puis x1,5 jusqu'à la 28e, sans dépasser le nombre de gribouillis |
| `scribble.idlePace` | 0,3 | 0,55 |
| `scenery.bridge.pages` | reporté | 4 |
| `scribble.colorPenalty` | reporté (#41) | 20 studs de détour pour rester sur sa couleur ; en jeu, un petit dessin pris par sa couleur n'attire plus les autres (voir [prototype.md](prototype.md)) |
| `boulettes` | reporté (#41), Terrain vague seulement | 500 au Terrain vague, 3 000 aux Abysses ; x1,5 par achat, au plus x200 ; compteur garanti 12 |
| `stars` | reporté (#41), sauf le remboursement | +10 % ; à 4 étoiles, un doublon rend la moitié du prix de la boulette |
| Coups, gomme, quêtes, zones (nouveau) | - | tables `coups`, `eraser`, `bigEraser`, `quests`, `zones` de `tools/balance/config.luau` |

`Pace.spec.luau` attend le Rouleau en moins de 15 min : ce test suit le multiplicateur 9 et devra changer avec lui.

## Relancer

`lune run tools/balance/run.luau` suivi de `calage`, `heure`, `longue`, `coups`, `replis`, `couleurs`, `profils`, `immobile`,
`abeilles` ou `prix`. `tests/specs/Balance.spec.luau` échoue si un réglage fait sortir la première heure de ses cibles.
