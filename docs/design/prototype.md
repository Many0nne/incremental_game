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

## Pièges de rendu

- **Contour au feutre** (`ModelKit`) : une copie agrandie et retournée. Roblox **ignore une échelle négative sur ses formes
  de base** (Sphere, Brick, Cylinder) : la copie devient une peau opaque. Elle ne marche que sur un `FileMesh`. On emploie
  des têtes classiques livrées avec le moteur : `headL` est une sphère exacte, `headB` une boîte, `headF` un cylindre.
- Un contour ne se voit pas à travers du verre comme on l'attend : on verrait l'intérieur sombre de la copie. Les bocaux
  n'ont donc de trait que sur le couvercle et le pied.
- **`Highlight`** : environ 5 ms par image sur un portable à puce Intel, pour un trait fin. Écarté.
- **`BillboardGui`** : `AlwaysOnTop` le rend invisible dans les captures du MCP Studio (jamais vérifié à l'œil) ; on s'en
  passe. Ne pas changer sa taille à chaque image, et le dimensionner en pixels pour un effet bref, sinon il devient géant
  près de la caméra.
- **Champ** : 324 fleurs en disques séparés font 4 000 pièces. Les pétales d'une même couche sont fusionnés une fois au
  chargement (`GeometryService:UnionAsync`), puis clonés : moitié moins de pièces.
- La caméra reste souvent tournée vers le champ quand le joueur rentre à l'atelier : rien de haut entre la zone de
  versement et 25 studs au sud.
