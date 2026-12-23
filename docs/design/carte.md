# Gribouillis : la carte du monde ouvert

23 décembre 2026, issue #73. **Proposition, pas encore validée par le bêta-testeur** : ne rien construire avant son accord. Une fois validée, elle
prime sur [monde.md](monde.md) et [premiere-heure.md](premiere-heure.md) pour les lieux et l'ordre d'ouverture.

## Ce qu'on retient de Bee Swarm Simulator (la structure, rien d'autre)

- Une base commune où l'on revient sans cesse, au contact de **plusieurs champs ouverts dès la première minute**.
- Des champs de tailles, de formes et de densités différentes : on choisit où aller, on n'est pas mené.
- Des paliers de plus en plus hauts et riches, visibles depuis le départ, chacun avec son personnage et sa boutique ou sa machine.
- Une carte compacte : une à deux minutes pour la traverser.

## La ville

Une ville de papier, blanche au départ, que l'on recolorie quartier par quartier. Repère de `Layout` : le parc est centré sur l'origine, le nord vers -z.

| Lieu | Page (studs) | Densité | Hauteur | Ouverture | Rôle | Personnage, repères |
|---|---|---|---|---|---|---|
| **Grand-Place** | aucune | | 0 | départ | arrivée, fontaine d'encre, magasin d'équipement, kiosque des gribouillis | la fontaine, visible de partout |
| **Parc central** | 140 × 108 | moyenne, grand dessin | 0 | départ | la grande page de tous les jours | mur des grands dessins, enceintes |
| **Ruelle** | 44 × 32 | très dense, petits dessins | 0 | départ | remplir vite un petit réservoir | canapé, poubelles, borne qui fuit |
| **Skatepark** | 84 × 60 | moyenne, surtout des skates | -4 (cuvette) | départ | premières quêtes, l'élan | Sket, ses rampes |
| **Port** | 130 × 46 | peu de dessins, moyens | 0 | passage 1 : le pont | premier vrai lieu gagné | Pigeon, le quai, la vanne |
| **Toits** | 3 × (32 × 24) | dense | +20, +28, +36 | passage 2 : la méga rampe | petites pages riches, de toit en toit | château d'eau, panier de basket |
| **Dépôt** | 96 × 72 | clairsemée, dessins moyens, grand dessin | +4 | passage 3 : la passerelle des rails | couleurs, fresque | Mamie Bombe, bus, silo |
| **Colline** | 180 × 140 | très grande, grand dessin | +24 | passage 4 : l'escalier | la page des équipes fortes | vue sur toute la ville |
| **Les Abysses** | à définir | | -20 | la vanne | plus tard | Scaph, le phare |

## Règles

- **Un passage est un dessin à plat, posé là où il servira** : le pont est couché en travers de la rivière, l'escalier contre la pente. Peint, il se lève en
  volume et on passe. Son prix se lit dessus, en encre (« 640 / 1 500 »), et l'avancée se garde. Plus aucun lieu ne s'ouvre par un nombre de pages tournées.
- **Un décor qui sert à se déplacer montre où il mène** avant d'être peint. Un décor qui ne sert à rien n'a pas de prix.
- **La fontaine** : on verse n'importe où sur son pourtour, à plusieurs. **Le magasin** vend pinceaux et réservoirs, **le kiosque** boulettes et cases, et
  c'est là que l'on change son équipe. Le carnet (N) n'est qu'un bestiaire. Le bus du Dépôt reste une deuxième cuve.
- **Chacun ses dessins** : les pages sont au même endroit pour tous, mais personne ne prend le dessin d'un autre.
- **Mise en scène** : des rues, des trottoirs, des immeubles alignés. Un petit décor a une raison d'être là.
- **Fluidité** : seules les pages proches s'affichent en détail, une page lointaine est une seule image. Le chargement par morceaux de Roblox est à étudier dès le premier lot. Mesure
  avant et après chaque lot, sur le même poste.

## Ordre de construction (chaque lot se teste seul)

1. **Le centre** : Grand-Place, Parc, Ruelle, Skatepark, rues. Le jeu change déjà de visage.
2. **Le port** : rivière, pont à plat, quai, vanne.
3. **Les toits et le dépôt.**
4. **La colline.**

Prix des passages, gains par page et minutes d'ouverture se règlent par simulation à chaque lot : aucun n'est mesuré à ce jour.
