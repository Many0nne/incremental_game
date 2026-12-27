# La boutique en Robux

27 décembre 2026, issue #180. **Articles créés le 27 décembre 2026, identifiants dans `Premium.LIST`.** Les deux passes restent **hors vente** jusqu’à la publication du jeu avec la boutique : sinon la page du jeu les vendrait à vide. Les boutiques en pièces (Art Shop, kiosque…) n'ont pas changé ; celle-ci est à part, derrière le
bouton « SHOP » de gauche.

## Ce qu'on vend, et ce qu'on ne vendra pas

Des prix bas, surtout des achats qui se répètent. **Ni pièces, ni boulettes, ni chance. Rien d'aléatoire dans aucun achat, pack compris.**

| Article | À créer comme | Nom et description à saisir (anglais) | R$ | Où coller l'identifiant (`Premium.LIST`) |
|---|---|---|---:|---|
| Double paie | produit développeur | **Double Pay** : Earn 2x coins for 15 minutes. Buy again to add more time. The timer stops when you leave. | 39 | `pay` |
| Troupe en fête | produit développeur | **Crew Party** : Your crew runs and paints much faster for 10 minutes. The timer stops when you leave. | 25 | `party` |
| Averse | produit développeur | **Paint Shower** : 40 seconds of paint rain that follows you on your page. | 15 | `shower` |
| Cuve volante | produit développeur | **Flying Vat** : Pour your ink from anywhere for 15 minutes. The timer stops when you leave. | 25 | `vat` |
| Versement éclair | game pass | **Quick Pour** : Pour your ink 2x faster, forever. | 49 | `pour` |
| Grands bocaux | game pass | **Big Jars** : Your jars hold 50% more ink, forever. | 149 | `jars` |
| Pack de départ | produit développeur | **Starter Pack** : 3 Double Pays, 3 Paint Showers and a rainbow trail only this pack gives. One per player. | 79 | `pack` |

**Mise en vente** : publier le jeu, puis mettre Quick Pour et Big Jars en vente et mettre à jour le questionnaire de maturité. Un article à 0 afficherait « Soon » ; avec son identifiant,
l'écran demande son prix à Roblox et la fenêtre d'achat s'ouvre (dans Studio, un achat de test, non débité).

**Laisser `pay`, `party`, `vat` et `pack` hors de la vente externe** (décocher « Listed », Creator Hub, Monetization, Shop). Vendus sur la page du jeu, ils échapperaient à la vérification du pays : le
serveur refuserait le reçu, et Roblox ne rembourse pas un achat resté sans réponse.

## Règles

- **Tout de suite, et rien ne se perd.** Un achat agit à l'instant. Racheter allonge la durée, ne renforce jamais l'effet. Le temps ne passe que si le joueur voit le jeu ; il est sauvegardé, au
  dixième de seconde.
- **L'averse attend le joueur** : hors d'une page, en vol, ou pendant qu'une page se tourne, son temps s'arrête. Les pluies d'une bombe, elles, partent avec la page.
- **La cuve volante ne verse que sur demande** (bouton POUR, V, L2), jusqu'à la dernière goutte. Toute seule, elle viderait des pots que le joueur garde pour un décor, le haricot ou la route du ciel.
- **Double paie : toutes les pièces**, d'où qu'elles viennent (encre, page, jetons, quêtes, commandes). « 2x coins » doit être vrai sans astérisque. Une seule porte : `Wallet.earn`. Tout nouveau gain
  passe par elle, sinon la promesse est fausse. Rendre ses quêtes pendant l'effet est permis : décidé, la phrase reste vraie.
- **La troupe en fête s'ajoute** aux boombox et au cri de Zippy, elle ne les multiplie pas : une fête à x3 passe de 2,8 à 3,8 fois la vitesse, pas à 5,6.
- **Le pack donne une réserve**, déclenchée depuis la boutique : le bouton de l'article dit « Use (3 left) » tant qu'il en reste, puis redevient un prix. La traînée arc-en-ciel se voit de tous.
- **Pastille** : après la première porte (`Premium.PACK_ZONE`), jusqu'à ce que la boutique ait été ouverte. Aucune fenêtre qui s'ouvre seule, aucun compte à rebours. Le pack est dans la boutique dès le
  départ, et en disparaît une fois acheté.

## Objets aléatoires payants

Une boulette est un tirage payé en pièces. La [règle de Roblox](https://create.roblox.com/docs/production/monetization/paid-random-items.md) ne dit pas si un multiplicateur de pièces acheté l'y soumet :
on fait comme si.

- **Chances exactes avant l'achat** : bouton « Odds » sur la fiche de la boulette, touche O, Y à la manette. Chaque gribouillis possible, sa chance, le total à 100 %, et la garantie en cours. Les
  chances par rareté de la fiche et de la machine sont les mêmes.
- **À jour pour ce joueur** : à la douzième sans aquarelle, crayon et feutre tombent à 0 % ; après un doublon, seuls les nouveaux restent. `shared/Odds` décide à la fois de ce qui est écrit et de ce qui
  est tiré (`Collection.open`) : l'un ne peut pas mentir sur l'autre. Toute nouvelle règle de tirage s'écrit là.
- **Arrondis** : un pour cent juste s'écrit court (12%) ; sinon quatre décimales après son premier chiffre, avec la phrase que Roblox demande.
- **`ArePaidRandomItemsRestricted`** vrai, ou sans réponse : Double paie, Troupe en fête, Cuve volante et le pack (`isRisky`) sont cachés, et le serveur les refuse, à l'achat, au reçu et dans la réserve. Le temps déjà
  acheté se met en pause. On repose la question jusqu'à avoir une réponse. Les deux passes restent en vente partout (décidé) : + 20 % de gains au plus, les deux ensemble.
- À faire à la mise en vente : mettre à jour le questionnaire de maturité.

## Où est quoi

- `shared/Premium` : articles, prix, durées, effets, identifiants. **Le seul fichier à régler.**
- `server/Purchases` : ce que donne un article, le temps qui passe. Règles pures.
- `server/Checkout` : fenêtre d'achat, reçus, passes, pays, achats simulés.
- `client/StoreView` (rangé par `shared/StoreLayout`), `client/OddsView`, `client/PerkShow` (cuve volante, traînée, fêtes), et `BuffView` pour les minuteurs.
- Tests : `Store`, `Checkout` (vrai ProfileStore sur un faux DataStore), `Odds`, `StoreScreens`.

## Reçus

`PurchaseGranted` ne part qu'une fois l'effet **et** l'identifiant de l'achat relus dans ce que le DataStore a renvoyé (`PlayerSaves:confirm`). Ils sont dans la même sauvegarde : écrits tous les deux, ou
aucun.

| Ce qui arrive | Ce que fait le jeu |
|---|---|
| DataStore en panne | l'effet agit, on réessaie toutes les 10 s, Roblox attend sa réponse |
| Serveur planté avant l'écriture | le reçu revient au retour du joueur, et donne une fois |
| Départ juste après avoir payé | le dernier enregistrement porte l'achat |
| Réponse à Roblox perdue | le reçu revient, son identifiant est connu : accepté, rien de plus |
| Achat fait sur la page du jeu | le reçu attend la sauvegarde |

Les 200 derniers identifiants sont gardés.

## Essayer dans Studio

Un article sans identifiant s'y achète pour de faux, par le même chemin qu'un vrai reçu ; la console écrit `[Store] simulated …`. **Impossible en jeu publié** : c'est le serveur qui vérifie qu'il est dans
Studio, le client n'envoie que le nom de l'article. Un pays restreint s'essaie par Test, Player Emulator.

## Mesuré

Simulé, bon joueur (`Gear.PROFILES.bon`), 27 décembre 2026 : `lune run tools/boutique.luau revenu`, `averse`, `rythme`. Mêmes graines sans et avec.

**Pièces par minute**, équipement du moment, trajets et versements compris, 6 parties de 12 min (erreur type : 1 à 4 points) :

| Moment | Sans rien | Double paie | Troupe en fête | Cuve volante | Versement éclair | Grands bocaux | Les deux passes |
|---|---:|---:|---:|---:|---:|---:|---:|
| 15 min | 1 662 | + 100 % | + 47 % | + 26 % | + 2 % | + 9 % | + 10 % |
| 45 min | 5 744 | + 100 % | + 21 % | + 61 % | + 4 % | + 15 % | + 17 % |
| 1 h 30 | 14 896 | + 100 % | + 22 % | + 54 % | + 1 % | + 15 % | + 20 % |
| 2 h | 15 908 | + 100 % | + 20 % | + 28 % | - 1 % | + 7 % | + 10 % |

**Averse**, encre gagnée dans les deux minutes qui suivent l'achat, 12 parties (écart à graine égale ± erreur type) :

| Moment | Sans averse | 20 s, essayé | 40 s, retenu |
|---|---:|---:|---:|
| 15 min | 3 790 | + 1 087 ± 124 | + 2 031 ± 132 (1,1 min de jeu) |
| 45 min | 8 784 | + 1 816 ± 277 | + 2 078 ± 229 (0,5) |
| 1 h 30 | 11 986 | + 2 544 ± 873 | + 4 221 ± 710 (0,7) |
| 2 h | 16 806 | + 1 351 ± 655 | + 3 578 ± 680 (0,4) |

**Passes et rythme**, médiane de 6 parties de 75 min : portes à 4, 8 et 11 à 8,2, 29,1 et 61,9 min sans rien ; 6,1, 30,0 et 67,4 avec les deux. Seule la première porte avance ; pour les autres, l'écart est
dans le hasard des parties (environ 5 min).

**Réglé d'après ces mesures** (relecture du 27 décembre 2026) :

- **Cuve volante : 15 min au lieu de 30**, au même prix. À + 54 %, 30 min valaient 16 min de revenu pour 25 R$, mieux que la double paie ; 15 min en valent 8. Le joueur simulé appuie dès 85 % : c'est un plafond.
  Elle devient `isRisky`.
- **Versement éclair : 49 R$ au lieu de 99.** Il ne se sent pas dans les gains (- 1 à + 4 %) : c'est du confort.
- **Averse : 40 s au lieu de 20.**

## Pièges

- **`Purchases.sync` après tout changement** : le portefeuille ne lit que `PayTimes`, `PourTimes` et `JarShare`.
- **Lire les passes avant l'encre** (`SaveFormat.read`) : sinon l'encre au-dessus du palier est perdue à chaque retour de qui a les grands bocaux.
- **Contenance d'un pot** : `Upgrades.potSize`, grands bocaux compris, pour le serveur comme pour les fiches des boutiques en pièces.
- **Au doigt, Roblox cache la barre d'une liste** tant qu'on ne la fait pas défiler : `client/ScrollCue` en dessine une qui reste. Ce qui doit être lu avant un achat (« Total: 100% ») se met hors de la liste.
- **Galaxy A06 : 705 × 280 px utiles.** Les cartes de la boutique se serrent (`StoreLayout.LEAST`) pour que les sept tiennent sans défiler.
- Le panneau d'essai (`TrialStart`) remplace la partie, pas les achats ni leurs reçus.
