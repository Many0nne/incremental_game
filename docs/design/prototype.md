# Prototype : comment il est fait, ce qu'il a appris

Premier prototype jouable (issue #3). Le concept est dans [gribouillis.md](gribouillis.md), les prix dans
[equilibrage.md](equilibrage.md).

## Où est quoi

- **Équilibrage** : `src/shared/Balance.luau`, et lui seul. `testCoinMultiplier` accélère le prototype sans toucher aux
  prix ; le vrai jeu vaut 1.
- **Règles** : `src/server/Sim.luau` et ses modules (`Field`, `Troop`, `Brush`, `Wallet`), sans service Roblox. Le serveur
  y verse positions et coups de pinceau ; les tests y font jouer un joueur simulé.
- **Rythme** : `lune run tools/pace.luau <scénario> [minutes]`. `tests/specs/Pace.spec.luau` échoue si le premier retour
  dépasse 1 min ou le premier achat 2 min.
- **Client** : ne décide de rien. Un module par sujet affiché (`FieldView`, `TroopView`, `GearView`…).

## Choix faits en route

- Une fleur a 1 ou 2 couches **de plus que le pinceau n'en enlève** : 2 ou 3, puis 3 ou 4 avec le rouleau. À l'achat du
  rouleau, les fleurs trop fines se redessinent.
- La bulle *Splash* compte comme un travail de la troupe : elle paie **double** les fleurs fraîches. Tracer un long chemin
  puis attraper la bulle est donc le meilleur coup du jeu.
- Seules les fleurs touchées par le joueur font lâcher des bulles. Sinon, rester immobile remplissait le premier bocal en
  une minute ; c'est maintenant environ 10 % du jeu actif.
- Une fleur ne sèche pas pendant qu'un gribouillis la peint : arrivé à temps, il ne perd jamais le double.

- **Crans** : quatre accélérations entre deux pinceaux, au présentoir du chronomètre. Sans elles, plus de 4 min sans achat
  avant le rouleau ; avec elles, 2 min au plus (joueur simulé).
- La caméra n'est jamais tournée à la place du joueur : refusé à la relecture. Une flèche et des points au sol suffisent.

## Fluidité : ce qui a été mesuré

Sonde : `tools/studio/perf.luau`. Portable à puce Intel, sur batterie, Studio en qualité 21. « Vide » : caméra vers le ciel.

- Le jeu est limité par la **puce graphique** ; les scripts du client prennent moins de 3 ms par image.
- Le poste alterne entre un régime plein (jeu à 97 à 100 % du vide, 60 images/s, plafond) et un régime bridé (environ 65 %,
  20 à 25 images/s), avec le même code.
- En régime bridé, la forme du champ **ne change rien de mesurable** :

| Sur la feuille | Triangles affichés | Part du vide |
|---|---:|---:|
| rien | 85 000 | 66 % |
| 2 025 blocs | 106 000 | 67 % |
| 1 024 cylindres | 169 000 | 66 % |
| 2 025 cylindres | 251 000 | 65 % |
| champ actuel (1 950 pièces) | 311 000 | 67 % |

- Le coût vient donc de l'image éclairée elle-même. Ombres, bloom, brume, reflets, interface, contours du décor : aucun ne
  sort du bruit (53 à 65 %).
- **Pour le prochain champ** : rester sous 2 000 pièces et 300 000 triangles affichés suffit sur ce poste. Non mesuré sur
  téléphone.

## Pièges de rendu

- **Contour au feutre** (`ModelKit`) : une copie agrandie et retournée. Roblox **ignore une échelle négative sur ses formes
  de base** (Sphere, Brick, Cylinder) : la copie devient une peau opaque. Elle ne marche que sur un `FileMesh`. On emploie
  des têtes classiques livrées avec le moteur : `headL` est une sphère exacte, `headB` une boîte, `headF` un cylindre.
- Un contour ne se voit pas à travers du verre comme on l'attend : on verrait l'intérieur sombre de la copie. Les bocaux
  n'ont donc de trait que sur le couvercle et le pied.
- **`Highlight`** : plus lent d'environ 5 ms par image lors d'une première mesure, peu fiable, pour un trait fin. Écarté.
- **`BillboardGui`** : `AlwaysOnTop` le rend invisible dans les captures du MCP Studio (jamais vérifié à l'œil) ; on s'en
  passe. Ne pas changer sa taille à chaque image, et le dimensionner en pixels pour un effet bref, sinon il devient géant
  près de la caméra.
- **Champ** : 324 fleurs en disques séparés font 4 000 pièces. Les pétales d'une même couche sont fusionnés une fois au
  chargement (`GeometryService:UnionAsync`), puis clonés : moitié moins de pièces.
- **Mesurer** : retirer puis remettre des milliers de pièces ralentit les images suivantes. Comparer en tournant la caméra.
- La caméra reste souvent tournée vers le champ quand le joueur rentre à l'atelier : rien de haut entre la zone de
  versement et 25 studs au sud.
