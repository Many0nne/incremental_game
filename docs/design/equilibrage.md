# Gribouillis : rythme, prix et force des coups

23 décembre 2026, issue #14. Remplace la version du 22 décembre (fleurs, bulles, paillettes). Les règles sont dans
[premiere-heure.md](premiere-heure.md). **Tout est simulé** par `tools/balance/`, sauf ce qui est marqué « en jeu ».
Durées en temps de jeu cumulé, `testCoinMultiplier` à 1.

## Réponses courtes

- **La première heure tient** : 7 cases, Rouleau à 43 min, Abysses à 46 min, environ 5 min au plus sans achat ni nouveauté.
- **Ensuite ça s'espace** : une zone nouvelle à 3,6 h, 6,6 h, 11 h et 18 h, mais des creux de 14 à 21 min dès la 2e heure et
  de 28 à 36 min après 10 h.
- **Trois coups sur quatorze ne servaient à rien** (Mine, Boucan, Tako) et un écrasait tout (Mégalo) : corrigés.
- **Choisir la couleur de sa page ne rapporte rien.** Le coin corné reste un choix de goût ou de quête, pas de stratégie.
- **Plafond à 28 cases**, pas 40 : avec un seul exemplaire de chacun, 40 cases obligeraient à posséder tous les néons.

## Ce qui est mesuré, ce qui ne l'est pas

| Petit pinceau, 4 gribouillis | Encre par minute | Durée d'une page |
|---|---:|---:|
| En jeu, pilote automatique | 740 | 120 s |
| Joueur moyen simulé | 705 | 120 s |
| Robot simulé | 1 249 | 75 s |

- **Fidélité** : avec les prix du prototype, le simulateur donne 1 956 encre/min et 28 pages en une heure, contre 1 862 et 27
  pour `tools/pace.luau`. À équipement fixe, il est 4 à 11 % au-dessus ; pour le joueur immobile, 20 %.
- **Le jeu est plus lent que la simulation à cause du joueur**, pas de la troupe : elle suit les mêmes règles des deux côtés.
  Une seule valeur porte cet écart : `tempsPerdu`, 79 % du temps de peinture pour le joueur moyen.
- **Hypothèses** : que le pilote joue comme un humain moyen ; les profils débutant et adroit ; l'aller-retour à l'atelier,
  non mesuré en jeu ; la marche à 16 studs/s ; tout ce qui suit Les Abysses (zones, quêtes, 5 gribouillis par zone).

Pour recaler : changer `config.mesures` en tête de `tools/balance/config.luau`, puis
`lune run tools/balance/run.luau calage`, et ajuster `tempsPerdu` jusqu'à retrouver les deux mesures.

## La première heure, par joueur

| | Débutant | Moyen | Adroit | Cible |
|---|---:|---:|---:|---:|
| Revenu à équipement égal, part du robot | 48 % | 61 % | 81 % | débutant : 50 % |
| Première page | 5 min | 4 min | 2 min | |
| 1re boulette (quête 3) | 11 min | 8 min | 5 min | |
| Pinceau large | 20 min | 16 min | 13 min | |
| Rouleau | 53 min | 43 min | 32 min | 40 min |
| Les Abysses | 61 min | 46 min | 35 min | 47 min |
| Cases à 60 min | 6 | 7 | 8 | 7 |
| Gribouillis différents à 60 min | 10 | 12 | 13 | |
| Plus longue attente | 5,8 min | 4,7 min | 5,1 min | 5 min |

Médianes de 9 parties. L'attente compte achats, boulettes, quêtes et nouveautés ; certaines parties montent à 6 ou 8 min.
Le joueur moyen passe un quart de l'heure hors de la page (trajets, quêtes, boulettes) et sort 1 à 2 min à la fois.

## De 1 h à 25 h (joueur moyen)

| Heure | Pièces par heure | Cases | Gribouillis | Zone | Attente la plus longue |
|---:|---:|---:|---:|---|---:|
| 1 | 98 000 | 7 | 12 | Les Abysses (46 min) | 5 min |
| 2 | 360 000 | 9 | 13 | | 14 min |
| 4 | 800 000 | 12 | 18 | Fête hantée (3,6 h) | 21 min |
| 8 | 3,4 M | 17 | 25 | Préhistoire (6,6 h) | 25 min |
| 12 | 7,3 M | 20 | 29 | Ville néon (11,4 h) | 28 min |
| 18 | 20 M | 23 | 36 | Espace (17,8 h) | 36 min |
| 25 | 60 M | 26 | 39 | | 35 min |

Pinceaux : Tampon à 3,9 h, Bombe de peinture à 11 h, Seau magique à 21 h. Bee Swarm, même calcul qu'en décembre : 10
abeilles à 1,9 h, 25 à 11 h. Nous donnons 10 cases à 2 h et 20 à 12 h : un rythme voisin.

**Trous restants**, du plus gênant au moins gênant :
1. **De 1 h à 4 h**, 14 à 21 min sans rien : c'est là qu'on perd des joueurs. Il manque des quêtes aux Abysses (une toutes les
   5 pages simulée) et un petit achat propre à la zone.
2. **Entre le Rouleau (43 min) et le Tampon (3,9 h)**, le geste ne change pas. Un pinceau intermédiaire vers 2 h le réglerait.
3. **Après 10 h**, jusqu'à 36 min entre deux achats. Acceptable pour une séance longue, pas pour 25 min par jour.
4. **À 21 h, la collection est complète** (39 sur 39) : c'est la place des versions brillantes.

## Force des 14 coups

Encre par minute due au seul coup, trajets compris. À 40 min : 7 gribouillis, revenu sans coup 1 655 (±9). À 3 h : 11
gribouillis, revenu sans coup 2 915 (±28).

| Rareté | Gribouillis : à 40 min / à 3 h | Écart à rareté égale |
|---|---|---|
| Crayon | Plume 70 / 55, Zippy 60 / 56, Blot 46 / 110, Grumpf 33 / 103, Mine 28 / 151 | **x2,5 / x2,7** |
| Feutre | Krok 79 / 121, Radin 67 / 77, Skwiz 54 / 224, Boucan 53 / 200 | x1,5 / **x2,9** |
| Aquarelle | Buvard 108 / 116, Piko 76 / 217, Tako 56 / 147 | x1,9 / x1,9 |
| Néon | Mégalo 125 / 492, Volt 123 / 327 | x1,0 / x1,5 |

- **Écarts de plus de x2, non corrigés** : les Porteurs (Plume, Radin, Buvard) et Zippy brillent tôt puis stagnent ; Mine,
  Skwiz et Boucan montent avec la troupe. L'ordre s'inverse entre 40 min et 3 h : corriger l'un casserait l'autre, et cela
  donne une raison de changer d'équipe. À surveiller en jeu.
- Un crayon vaut 2 à 4 % du revenu, un néon 7 à 17 % : la rareté se sent sans devenir obligatoire.
- **Replis** (à 40 min) : Mine 27 ou 48, Volt 79 ou 218, Radin 29 ou 137, selon qu'on affaiblit ou renforce. Pour Mine,
  l'affaiblissement ne se mesure pas (±10).
- **Compter en S, pas en couches.** S = travail d'un petit dessin de la page. Un nombre fixe de couches ne pèse plus rien
  après dix pages ; c'est aussi vrai de la bombe de peinture actuelle (3 couches par goutte).
- **Redessiner plus vite ne vaut rien** (ancien coup de Mine) : la page garantit déjà assez de dessins.

| Page choisie, à 40 min | Équipe à 4 rouges | Équipe mélangée |
|---|---:|---:|
| Neutre | 2 166 | 2 106 |
| Rouge | 2 120 | 2 096 |
| 3 boombox gardées | 2 228 | 2 156 |

Une équipe rouge trouve déjà assez de rouge sur une page neutre. Même un coup doublé sur sa couleur n'y change rien.

## Le joueur immobile

Dans le prototype, tout équipé, il gagne 5 % du robot pour un quart visé. Réglage proposé : **`idlePace` de 0,3 à 0,55**.

| `idlePace` | À 10 min | À 40 min | À 3 h | Revenu du joueur moyen |
|---|---:|---:|---:|---:|
| 0,3 (actuel) | 16 % | 12 % | 13 % | 2 105 |
| **0,55** | 29 % | 25 % | 21 % | 2 110 |
| 0,9 | 45 % | 38 % | 33 % | 2 236 |

Parts du joueur moyen, trajets compris. Le jeu ne devient pas passif : le joueur moyen gagne encore 3 à 5 fois plus,
et l'immobile n'a ni double, ni coup, ni quête, et doit quand même rentrer vider ses pots.

## Valeurs à reporter dans `Balance.luau`

| Réglage | Aujourd'hui | Proposé |
|---|---|---|
| `testCoinMultiplier` | 9 | 1 |
| `page.work.zone` ; `page.growth.zone` | 40 ; 0,3 | 42 ; 0,62 |
| `page.turnCoins` | 40 x pages tournées | 6 S x pièces par encre de la zone |
| `rain.work` | 3 couches | 0,3 S |
| `brushes` (prix) | 1 500, 40 000 | 1 500, **6 500**, puis Tampon 250 000, Bombe 4 M, Seau 35 M |
| `notches.after` | 800 000 | 150 M (après le Seau) |
| `pots` (contenance : prix) | 5 tailles | 400 : 150 ; 1 000 : 450 ; 2 500 : 1 300 ; 5 000 : 4 000 ; 10 000 : 10 000 ; 18 000 : 50 000 ; 30 000 : 200 000 ; 50 000 : 600 000 ; 80 000 : 2 M ; 120 000 : 6 M ; 180 000 : 20 M ; 260 000 : 60 M |
| `scribbles` → cases (prix) | 400, 620, 960 | 400, 620, 960, 2 300, 5 300, 12 000, 37 000, puis x1,5 jusqu'à la 28e |
| `scribble.idlePace` | 0,3 | 0,55 |
| `scenery.bridge.pages` | 2 | 4 |
| `scribble.colorPenalty` (nouveau) | - | 20 studs de détour pour rester sur sa couleur |
| Boulettes (nouveau) | - | 500 au Terrain vague, 3 000 aux Abysses ; x1,5 par achat, au plus x200 ; compteur garanti 12 |
| Étoiles (nouveau) | - | +10 % ; à 4 étoiles, un doublon rend la moitié du prix de la boulette |
| Coups, gomme, quêtes, zones (nouveau) | - | tables `coups`, `eraser`, `bigEraser`, `quests`, `zones` de `tools/balance/config.luau` |

`Pace.spec.luau` attend le Rouleau en moins de 15 min : ce test suit le multiplicateur 9 et devra changer avec lui.

## Relancer

`lune run tools/balance/run.luau` suivi de `calage`, `heure`, `longue`, `coups`, `replis`, `couleurs`, `profils`, `immobile`,
`abeilles` ou `prix`. `tests/specs/Balance.spec.luau` échoue si un réglage fait sortir la première heure de ses cibles.
