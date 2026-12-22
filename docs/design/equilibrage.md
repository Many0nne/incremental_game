# Gribouillis : rythme et durée de progression

22 décembre 2026. Réponse à l'issue #4, à partir du concept ([gribouillis.md](gribouillis.md)). **Rien n'est mesuré en
jeu** : ce sont les résultats d'un simulateur dont les hypothèses (force d'un gribouillis, bulles, adresse) sont les
miennes. Les durées sont du temps de jeu cumulé. À refaire avec les mesures du prototype.

## Réponses courtes

- **Est-ce que ça tient ?** La boucle, oui, si on corrige quatre points. Le document tel quel, non : il ne prévoit que
  **44 achats** dans tout le jeu (39 gribouillis, 5 pinceaux), avec jusqu'à 1,9 h sans rien acheter.
- **Combien de temps ?** Avec les prix proposés : **21 h** de jeu actif pour 40 gribouillis, **28 h** pour le dernier gros
  achat. À 25 min par jour, environ 2 mois ; à 1 h par jour, 4 semaines. Ensuite, il ne reste que la collection.
- **Un équipement supérieur ?** 9 min, 40 min, 2 h, 3 h puis 7 h d'attente entre deux pinceaux.
- **Optimal ?** Pas encore. Deux creux : de 25 à 35 gribouillis, et surtout de 35 à 40 (11 h sans rien de neuf).
- **Stimulant ?** La première heure, oui : un achat toutes les 2 à 3 min. Après 5 h, seulement avec les ajouts ci-dessous.

## Comparé à Bee Swarm

| Troupe | Gribouillis, actif | Gribouillis, passif | Bee Swarm, même calcul | Bee Swarm, note de recherche |
|---:|---:|---:|---:|---:|
| 5 | 15 min | 54 min | 40 min | 15 à 40 min |
| 10 | 37 min | 1,9 h | 1,9 h | 1 à 2 h |
| 15 | 1,4 h | 4,3 h | 3,9 h | 2 à 4 h |
| 25 | 4,6 h | 13 h | 11 h | 7 à 15 h |
| 35 | 10 h | 35 h | 24 h | 30 à 100 h |
| 40 | 21 h | 64 h | 36 h | 80 à 200 h |

| Attente entre deux outils | Gribouillis (5 achats) | Bee Swarm (14 premiers achats) |
|---|---|---|
| Première heure | 9 min, puis 41 min | 9 à 27 min |
| De 1 à 8 h | 2,2 h, puis 2,9 h | 27 min à 1,4 h |
| Ensuite | 7,3 h | 3,4 à 5,4 h, puis 18 h |

**Lecture.** On avance environ deux fois plus vite que Bee Swarm, ce qui convient à un nouveau jeu. En revanche, nos
pinceaux sont trop rares : d'où les « crans » proposés plus bas.

**Ce qui est fragile côté Bee Swarm :**
- Les **prix** viennent du wiki : assez solides.
- Les **revenus par heure** sont une estimation de notre recherche, elle-même tirée des prix et des durées. La comparaison
  tourne donc en partie en rond, et les sources publiées se contredisent d'un facteur 10 à 100.
- Seul repère réel à 25 abeilles : le **titre** d'une vidéo (« 7 h sans Robux », vers 2020).
- Le calcul ignore matériaux, quêtes et œufs offerts : trop lent au début, beaucoup trop rapide après 25 abeilles.

## Où le design ne tient pas

1. **La règle centrale ne marche pas sur la première page.** Fleurs à une couche, pinceau à une couche : le joueur finit
   tout seul, la troupe ne finit rien, le doublé vaut **0 %** au lieu d'environ la moitié des gains. On apprendrait le
   jeu sans sa règle principale. → **2 couches minimum** partout, et toujours plus que le pinceau n'en enlève.
2. **Les pots n'ont pas de paliers.** Le document n'en parle pas. Bloqués à 2 500 d'encre, il faut **30 h** pour 25
   gribouillis au lieu de 4,6 h. → 15 tailles de pots, achetées souvent.
3. **Une collection sans tirages.** 39 boulettes en tout : le compteur garanti ne sert qu'une ou deux fois, et un brillant
   à 1 sur 100 n'apparaît que chez un joueur sur trois. → séparer la **case** (chère, agrandit la troupe) de la
   **boulette** (bon marché, remplace un gribouillis) : environ 190 tirages et 2 brillants en 25 h.
4. **De 35 à 40, aucune raison d'acheter.** Plus aucune page ne s'ouvre : la moitié du temps total passe sur les 5
   dernières cases. Bee Swarm a le même défaut après 35. → quelque chose doit s'ouvrir **à 40**.
5. **Trop de marche au début.** De 5 à 15 gribouillis, près de la moitié du temps se passe hors du champ (retour,
   versement, achats). → atelier à moins de 20 s de marche des trois premières pages.
6. **Les champs se vident.** À 40 gribouillis, un champ de 500 fleurs est repeint en 11 s seul, **2 s à six joueurs**.
   → des fleurs propres à chaque joueur, sinon un ami devient un concurrent.
7. **Rester immobile rapporte 14 à 34 %** du jeu actif, proche du quart visé, mais cela baisse avec la troupe. Acceptable
   au lancement ; à surveiller, car le passif met 3 fois plus longtemps.

## Prix et gains proposés

Règle à garder si les revenus changent : **un achat courant vaut 2 à 15 min de jeu, un gros objectif 1 à 2 h au plus**.

| Page (gribouillis) | Couches par fleur | Pièces par couche | Prix d'une boulette | Revenu actif par heure |
|---|---:|---:|---:|---:|
| Brouillon (0) | 2 | 1 | 500 | 15 000 |
| Cahier à carreaux (5) | 3 | 2 | 4 000 | 94 000 |
| Carton (10) | 4 | 4 | 15 000 | 490 000 |
| Carte au trésor (15) | 5 | 8 | 100 000 | 1,7 M |
| Papier noir (25) | 6 | 18 | 500 000 | 12 M |
| Grande affiche (35) | 8 | 40 | 2 M | 51 M |

- **Cases** : la 2e coûte 400, puis **x1,55** jusqu'à la 15e (120 000) et **x1,27** ensuite (25e : 1,3 M ; 40e : 47 M).
- **Pinceaux** : 1 500, 40 000, 800 000, 9 M, 80 M. Entre deux, **4 crans** (+12 % de vitesse chacun), à prix croissant.
- **Pots** : de 150 à 3 M d'encre en 15 tailles, de 150 pièces à 80 M. Environ x2 de place pour x2 à x4 de prix.
- **Paillettes** : +10 % par niveau, 5 paillettes puis x1,6 par niveau. Sans elles, 40 gribouillis demandent 26 h.
- **Raretés** : 72 %, 22 %, 5,5 %, 0,5 % ; aquarelle garantie tous les 20 tirages. Brillant : 1 sur 100.

| Troupe | Gros achats : attente médiane / la plus longue | Avec les boulettes |
|---|---:|---:|
| 1 à 5 | 2 min / 4 min | 2 min / 4 min |
| 5 à 10 | 3 min / 8 min | 3 min / 7 min |
| 10 à 15 | 5 min / 19 min | 3 min / 19 min |
| 15 à 25 | 11 min / 51 min | 7 min / 24 min |
| 25 à 35 | 25 min / 1,7 h | 13 min / 32 min |
| 35 à 40 | 38 min / 1,7 h | 4 min / 16 min |

Avec les boulettes, presque chaque séance de 25 min contient un achat. Le 2e gribouillis arrive à 4 min, contre 3 visées.

## Ce qui change le résultat

| Si… | 40 gribouillis |
|---|---:|
| réglage proposé | 21 h |
| joueur adroit / maladroit (70 % / 30 % des coups utiles) | 17 h / 30 h |
| aucune bulle attrapée | 32 h |
| tous les prix doublés | 40 h |
| document seul, mêmes prix, pots illimités | 11,5 h |

## Durée visée et suite

- **Lancement : 20 à 25 h** jusqu'à 40, 30 h avec la fin des achats. Inutile d'en faire plus : sur Roblox, un gros jeu médian
  garde 1,5 % des joueurs à 7 jours. **La première heure compte plus que la quarantième.**
- **Avant le lancement** : boulettes séparées des cases, crans, tailles de pots, et une petite ouverture à 20, 30 et 40
  (personnage, boutique, boss), sans nouvelle carte.
- **Première mise à jour** : 2 pages (à 40 et 45), 10 cases, 1 pinceau. Simulé : 50 gribouillis à **38 h**. Et comme 40
  ouvre enfin quelque chose, on y arrive en 15 h au lieu de 21.
- **Pour durer sans nouvelles pages** : brillants, page surprise de la semaine, boss de 30 min, quêtes du jour. Après 40,
  près de 40 h de plus n'apportent que +18 % de revenu : seule la collection peut porter cette période.

## À mesurer sur le prototype

Encre par minute avec et sans pinceau, part des fleurs finies par la troupe, durée d'un aller-retour, gain des bulles.
Reporter les valeurs dans `tools/balance/config.luau`, puis relancer `lune run tools/balance/run.luau` (environ 20 s).
