# Gribouillis : pages à farmer, monde à colorier

23 décembre 2026. Décidé après le retour sur le premier prototype. **Prime sur [gribouillis.md](gribouillis.md) et
[equilibrage.md](equilibrage.md)** en cas de désaccord.
**[carte.md](carte.md) prime sur ce document** pour les lieux, l'ouverture des zones, l'atelier, les boutiques, les quêtes et les gommes.

## Deux sortes de dessins

| | Pages à farmer (le champ) | Monde à colorier (le décor) |
|---|---|---|
| Quoi | des dessins entiers, tous différents, posés sur une page de carnet géante | arbres, maisons, ponts, personnages, en silhouettes de papier |
| Une fois peint | se lève en volume, éclate en encre, puis est redessiné | prend du volume, sa couleur déborde sur le sol, **reste pour toujours** |
| Sert à | gagner encre et pièces, sans fin | voir sa progression, ouvrir des passages, débloquer des personnages |
| Coût | rien | de l'encre |

- Le farm **ne dépend pas des monstres** : un grand crayon redessine tout seul, quelques secondes après. Il arrive, trace et s'en va :
  là en permanence, il passait pour une mission (#69).
- Il reste toujours des dessins à peindre : la cadence du crayon suit la taille de la troupe.
- Tout décor colorié **sert** ensuite : élan, deuxième cuve, passage, raccourci, et les quatre usages ci-dessous.
- Un gribouillis qui finit un dessin commencé par le joueur fait son **coup**, un seul par personnage.
- Chaque page a un **grand dessin** (8 à 12 zones). Fini, la page se tourne. Il n'y a pas de dernière page.
- Les **monstres** (`monstres.md`) ne touchent ni aux dessins, ni au décor colorié.
- Chacun voit ses propres couleurs ; les autres joueurs ne peuvent rien lui prendre.

## Quatre grands décors, quatre usages (#46)

Chacun dans la zone où il a un sens ([carte.md](carte.md)), à colorier après le bus. Chacun reprend un effet que le joueur connaît déjà, et montre d'où il
vient. Règles dans `src/server/Perks.luau`, réglages dans `Balance.perks`, affichage dans `PerkView`.

**Il dit aussi à quoi il sert** (#102) : le bêta-testeur a peint le château d'eau sans comprendre ce qu'il faisait, montrer ne suffisait pas. Une étiquette de deux lignes (`does`,
dans `Balance.scenery`) se lit de près : avec le prix au trait, sans lui une fois fini. Et chacun fait une démonstration à l'instant où il est fini : le camion sert une part, le château d'eau
crache une averse sur la page à ses pieds, le panier recrache de la peinture, les enceintes lancent une onde (`Perks.onFinish`, `PerkView.demo`).

| Décor | Où | Une fois colorié | Ce qu'on voit |
|---|---|---|---|
| Camion à pizzas | entre la page et l'atelier, à l'ouest | une part par page tournée, trois au plus ; passer à côté les donne à la troupe, une boombox chacune ; pendant le calme qui suit une fête, elles attendent | les parts flottent au comptoir, un anneau doré les signale, elles volent vers le joueur |
| Panier de basket | à l'ouest | sa gueule recrache le joueur sur la page, comme une rampe | la tête s'écrase et crie |
| Mur d'enceintes | à la fête, entre ses deux pages | la troupe peint 2,5 fois plus vite dans un rayon de 74 studs : on choisit où farmer | zone violette et ondes sur la page, gribouillis qui dansent en peignant |
| Château d'eau | en ville, au nord du skatepark | à chaque nouvelle page, une averse près du joueur | il crache une grosse goutte bleue qui éclate au-dessus de la page |

- Le camion sert une part dès qu'il est fini, pour qu'on comprenne tout de suite. Les parts qui attendent sont sauvegardées.
- Ses effets ne s'achètent pas : on n'y dépense jamais de pièces, contrairement à l'idée d'origine du dessin.
- **Petits décors** (`Layout.PROPS`) : en couleur dès le départ, sans collision, groupés en petites scènes qui racontent quelque chose
  (un salon au coin de la page, une borne qui fuit et arrose une botte fleurie, un chantier abandonné).

## L'autre rive : Pigeon, le quai et la vanne (#55)

- **Pigeon** garde l'entrée du pont dès le début, derrière un cordon de boîte de nuit. Le pont est là, il ne se colorie plus : c'est la porte « 4 », à son bout, qui
  arrête. Quatre gribouillis différents trouvés, elle s'ouvre, son tapis rouge se déroule et le cordon aussi. Il n'a toujours pas de tête, et ne dit rien de ce qui la lui a prise.
- **Le quai** est en papier blanc, et la couleur le gagne depuis le pont quand la zone s'ouvre. On y trouve un coin pêche, des barils d'encre, et une rampe à
  colorier (400 encre) qui renvoie **sur la page, par-dessus la rivière** : le raccourci pour rentrer. C'est le même élan que les autres,
  en plus long (`leap` dans `Layout`).
- **La vanne** retient la mer d'encre de The Deep End ([abysses.md](abysses.md)). Elle dépasse le mur et la palissade, donc se voit de la page dès l'arrivée ; du
  quai, elle tient entière sous les jauges. Aucune taille fixe ne fait les deux : elle rapetisse à mesure qu'on approche (`Sluice.pose`),
  sans jamais paraître plus petite à l'écran. Au trait
  d'abord, sauf son volant rouge ; chaque gribouillis différent trouvé y envoie une goutte, remplit une de ses 14 cases, fait monter la couleur et tourne le
  volant d'un cran. Pleine, elle frémit : tant que la zone est en chantier, un petit « COMING SOON » apparaît ; ensuite, elle s'ouvre à qui s'approche.

## Retiré ou remplacé

- Le quadrillage et les fleurs.
- Les bulles au sol : **le dessin terminé déclenche l'effet** (soleil : la troupe accélère ; fusée : de l'encre part à
  l'atelier ; nuage : pluie de peinture autour).
- Les paillettes et les niveaux : un **doublon** donne une étoile au gribouillis (voir [premiere-heure.md](premiere-heure.md)).

Gardé : le pinceau unique qui s'améliore, la peinture fraîche (tu touches, ils finissent, ça paie double), les pots,
l'atelier, la troupe.

## Zones à thème

**Ton :** pas un livre pour tout-petits. Un cahier d'ado couvert de griffonnages : cool, insolent, drôle, un peu rebelle,
sans gore ni arme réaliste. **Aucun thème unique imposé :** plusieurs thèmes peuvent coexister, y compris plus doux ; le tableau est une base.

| Zone | Pages | Grand dessin | Décor à colorier |
|---|---|---|---|
| Le Terrain vague (départ) | crânes à crête, skates, boombox, rats punk, requins | un dragon endormi, le Roi Rat, un gorille DJ | rampe de skate, bus tagué, pont en ferraille |
| Les Abysses | poissons-lanternes, ancres, pieuvres | un léviathan | épave, phare englouti |
| La Fête foraine hantée | fantômes, pop-corn, tickets, trains fantômes | ceux de la ville | grande roue, stands |
| La Préhistoire | œufs, os, silex, ptérodactyles, mammouths | un tyrannosaure en skate | volcan, grotte |
| La Ville néon | robots, motos, casques | un mecha | tours, enseignes |
| L'Espace | ovnis, météores, aliens | un vaisseau-mère | station, lune |

## Gribouillis : des monstres en 2D avec du caractère

Plats comme des autocollants, tournés vers la caméra, avec de l'attitude (dents, cicatrices de gomme, casquette). Chacun a un tic visible à l'arrêt.

| Nom | Famille | Caractère | Tic |
|---|---|---|---|
| Blot | Peintre | gourmand | lèche la peinture |
| Zippy | Supporter | ne tient pas en place | court en rond |
| Grumpf | Bagarreur | grognon au grand cœur | boxe le vide |
| Plume | Porteur | rêveuse, tête en l'air | trébuche avec ses pots |

Les très rares prennent du volume : c'est leur version « brillante ».
