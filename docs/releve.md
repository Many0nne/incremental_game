# Passation de pilotage

À lire par tout thread qui prend la relève. **Tenir ce fichier à jour** : c'est la mémoire du projet entre deux pilotes.

## Mandat (23 décembre 2026, dans les mots du bêta-testeur)

« Je te laisse implémenter, moi je vais me coucher. Tu peux travailler à l'infini, entre guillemets. Pour ne pas trop
accumuler de contexte, tu peux lancer un nouveau thread qui prendra ta relève. […] S'il y a des implémentations dans les
sous-threads qui prennent trop d'allers-retours, tu les délègues à un nouveau sous-agent. […] Je ne donne pas d'avis, tu
peux prendre pour acquis les choses. Je te laisse gérer. »

Conséquences : on n'attend plus sa validation pour merger rendu et gameplay (on relit soi-même, avec exigence), et on ne
lui pose pas de question. Au début du projet il a aussi demandé à n'être interpellé que pour donner son avis, sous forme
de rétrospective de sprint.

## Limites

- Pas de dépense (Robux, crédits, services payants), pas de publication ni d'ouverture du jeu au public, pas de
  changement de permissions ou de réglages du compte. Envoyer **nos propres** images et sons sur Roblox est permis.
- Rien de destructif, rien hors de ce dépôt et de sa place (placeId `131145369943400`). La fenêtre Studio
  « Combat de surf » n'est pas à nous.
- Règles du `CLAUDE.md` : au plus 2 tâches Studio en parallèle, le délégué produit, le pilote relit ; 3 passes au plus
  par délégué, puis un thread neuf.

## Ce qu'il a dit et qui reste vrai

- Même fonctionnement que Bee Swarm, pas hyper compliqué, jeunes joueurs compris, mais pas « j'appuie et je gagne ».
- Les gens aiment améliorer leur équipement : **un seul pinceau**, jamais d'alternance.
- Le farm doit être **infini** ; il craint qu'il n'y ait pas assez à peindre ou que ça ne revienne pas assez vite.
- Dessins **vraiment dessinés, en 2D**, qui prennent du volume une fois peints ; « quadrillage + fleurs, c'est très très
  Biswarm ».
- Il aime une grande carte ouverte, des endroits différents, un monde qui reste colorié.
- Ton : pas que des trucs pour gamins, on peut être plus osé ; **plusieurs thèmes**, aucun imposé.
- Rejetés : chaussettes, récolte en fermant des boucles, changement d'outil selon le champ.
- Conception en vigueur : `docs/design/monde.md` (prime), puis `gribouillis.md`, `equilibrage.md`.

## État (23 décembre 2026, 7 h 52)

**Dans `main`, jouable** : pages à farmer avec des griffonnages sur le grand dessin, trois grands dessins qui alternent, Sket et ses trois
quêtes, élan, mur d'affiches, sauvegarde ; collection de 14 gribouillis, cases, boulettes, carnet, étoiles ; carte remplie. Entrés depuis la
dernière passation :
- **#52, téléphone et consignes** : jauges dans le bandeau de Roblox, bulle qui ne couvre plus ce qu'elle demande, une seule consigne juste.
- **#43, les coups des 14 gribouillis** : règles dans `Moves`, effets dans `client/Moves/`, coup et encre rapportée dans le carnet.
- **#55, Pigeon, le quai et la vanne** : quête 4 à 12,4 min (13 visées), vanne à 12 cases, rampe qui renvoie sur la page. Jeu bloqué en paysage (#54).

321 tests. `tools/studio/` : `pilot`, `bench`, `journal` (consignes), `blank` (temps à vide), `perf`.

**En cours : #60, la gomme**, étape 1 sur 2, thread `mcp:launch:2117b89b5fda0109889527bfd9c99c4c7ed1bc4fcbaa999aaa90e22ac2992028`, branche
`feature/60-gomme`, brief `worktrees/.briefs/lot-4b/brief.md`. Il s'arrête à la fin de l'étape 1 (branche poussée, sans PR) et envoie son compte
rendu au pilote. Étape 2 : quête 5, retouches, première rencontre, PR. Aucune PR ouverte.

**Dessins prêts, pas encore en jeu** (`assets/art/`) : Mamie Bombe, silo et fresque ; les gommes et `pigeon_tete` arrivent avec #60.

Conception et ordre des lots : `docs/design/premiere-heure.md`. Prix et force des coups : `docs/design/equilibrage.md`.
Briefs, captures et vidéos : `worktrees/.briefs/<sujet>/` (non versionné) ; `lot-2c` (deux étapes) et `lot-4a` servent de modèles.

**Jugement du pilote**, après avoir joué (pilote automatique et trajets à la main) la version d'avant #52, puis celle qui réunit les coups et le
quai : l'arrivée se comprend vite, la boucle peindre, verser, acheter tient ; les meilleurs moments sont l'ouverture d'une boulette, le carnet,
Krok et Mégalo, et l'arrivée sur le quai. Points faibles :
1. Page très chargée avec sept gribouillis, surtout sur téléphone : dessins levés, crayon, coups et gains se superposent. À surveiller avec la gomme.
2. Mine, Buvard et Radin : coups justes mais peu visibles (#59). Une goutte de pluie près de la caméra remplit l'écran (#57).
3. Quêtes de Sket en avance (3,6 / 5,0 / 6,9 min pour 5 / 6 / 8 visées), et cinq premières minutes à 8,3 % de temps à vide (simulé).
4. Tout colorier dès que possible ralentissait (Rouleau à 47 min au lieu de 38, mesuré avant les coups) : à remesurer.
5. Sur Galaxy A06, le volant de la vanne n'a que 5 px de marge sous les jauges.

## Prochaines étapes conseillées

1. **Relire la gomme** (#60, étape 1). Le vrai risque : donner l'impression qu'on vous prend votre travail. Exiger les chiffres : ignorée, au plus 3 %
   d'encre en moins ; battue, 5 à 10 % de plus.
2. En parallèle, **lot 5, Mamie Bombe** (issue et brief à écrire) : quêtes 6 à 9, bus-cuve, fresque du silo, méga rampe. Il ne touche ni `Page` ni
   `Troop`, mais partage `QuestList` avec l'étape 2 de la gomme. `CharacterView` et `Cast` accueillent un personnage par des données.
3. Puis **jouer la première heure entière** (pilote automatique, par tranches) et demander un avis extérieur : a-t-on envie de continuer ?
4. Lots 6, 7 et 8 (les dessins des Abysses et de la Grosse Gomme restent à faire, Fable 5.2, effort `high`, deux étapes comme #38), puis
   manette, plusieurs joueurs, sons, triche, revue de code, fluidité (#7).

Ne pas empiler du contenu sur un geste décevant : après chaque étape, jouer, se demander si l'on a envie de continuer, et
demander un avis extérieur à un agent quand le doute persiste. Quand il n'y a plus rien d'utile à faire sans l'avis du
bêta-testeur, s'arrêter et écrire le bilan.

## Décidé à la place du bêta-testeur (à lui dire dans le bilan)

- Paillettes supprimées : un doublon donne une étoile. Cases et boulettes s'achètent séparément.
- Celui qui finit un dessin fait son « coup », différent pour chaque gribouillis.
- Pas de choix de la page suivante : simulé, il ne rapporte rien.
- 28 gribouillis au plus dans la troupe, et non 40. Un pinceau de plus vers 2 h de jeu (l'Aérographe).
- Pont à 4 pages tournées, Les Abysses à 12.
- Le pinceau est allumé dès l'arrivée ; Blot ne peint pas avant le premier geste du joueur.
- La caméra d'arrivée plonge moins et les consignes sont en bas de l'écran, pour laisser voir Sket et le mur.
- Le crayon colle de petits autocollants à peindre sur les zones finies du grand dessin, cinq ou six au plus.
- Un dessin attire d'abord les gribouillis de sa couleur.
- Usage des quatre grands décors : les enceintes accélèrent la troupe à côté d'elles, le panier recrache vers la page, le camion offre une
  part par page, le château d'eau arrose chaque nouvelle page. Écarté : qu'il remplisse les pots, trop généreux.
- La quête 3 de Sket offre une boulette au lieu de 400 pièces. Le joueur frappe lui-même la boulette, qui s'ouvre à l'écran.
- Les jauges montent dans le bandeau de Roblox, et le jeu reste en paysage sur téléphone. Quatre consignes supprimées.
- Force des coups : 3,5 % du revenu pour un crayon, 10 % pour un néon, à 40 min. L'avion de Plume paie l'encre 1,2 fois ; Volt finit 6 dessins.
- La vanne se remplit d'une case par page et paraît plus grande vue de la page que du quai. À 12, elle ne s'ouvre pas encore : « COMING SOON ».
- La rampe du quai (400 encre) renvoie sur la page par-dessus la rivière.

## À vérifier par lui, ou plus tard

- **Sauvegarde avec les vrais DataStores** : il doit activer File > Experience Settings > Security > Enable Studio Access to
  API Services. Scénario dans la PR #21. Interdit au pilote : c'est un réglage du jeu.
- Vrai téléphone, manette, plusieurs joueurs (dont l'élan vu par un autre), sons à l'oreille, retour d'un joueur en jeu.
- Joueur immobile : 29 % de l'actif à 40 min, 17 % à 3 h (simulé), pour un quart visé.
- Rembourser les doublons d'un gribouillis à quatre étoiles : prévu par `equilibrage.md`, pas fait.
- Une page du Gorille semble durer environ 5 % de plus que les autres (PR #40), proche de la marge d'erreur.
- Un joueur arrêté entre deux zones du grand dessin peut encore attendre 8 à 12 s sans rien à portée (simulé, rare).
- Avant une sortie : repartir de sauvegardes neuves et déclarer le droit à l'oubli (#22).

## Pièges du pilotage

- `notifyOnCompletion` ne réveille que pour le **premier** tour d'un thread, et prévient celui qui l'a lancé. L'alerte peut arriver
  après coup, pendant le tour suivant : lire l'état du thread et la tête de la PR avant de conclure. Pour les tours suivants,
  demander au délégué d'envoyer son compte rendu par `t3_thread_send` au thread du pilote : cela réveille.
- Un délégué finit souvent par un court message de contrôle : le vrai compte rendu est le message d'avant.
- L'outil de merge de T3 n'a pas les droits sur ce dépôt : `gh pr merge <n> --merge --match-head-commit <sha>`.
- **Regarder chaque capture en grand** : un défaut visible (décors noirs) figurait dans une livraison qui n'en parlait pas.
- Une branche créée avec `-Base origin/…` suit cette branche distante : `git branch --unset-upstream` avant de déléguer, sinon
  un `git push` peut viser la mauvaise branche.
- Une PR mergée fait supprimer son worktree, même si un délégué y travaille : ne pas merger une étape intermédiaire.
- Deux tâches qui envoient des images modifient toutes deux `ids.json` et `ArtIds.luau` : garder les deux côtés du premier, puis relancer
  `import.mjs build`. Merger l'une, puis faire intégrer `main` à l'autre avant sa vérification en jeu.
- La session du pilote ne peut pas écrire dans `%TEMP%` avec l'outil Write : utiliser `worktrees/.briefs/`. Python n'est pas installé,
  Node et ffmpeg oui (une vidéo se relit en planche : `ffmpeg -vf "fps=3,scale=480:-1,tile=5x4"`).
- RTK tronque les longs `git diff` : `rtk bypass git diff --no-ext-diff …`, ou lire les fichiers eux-mêmes.
- Relire vite : lint, types, build, tests et simulations dans des processus parallèles d'une même commande.
- Juger un rendu en jouant : `tools/studio/pilot.luau` joue seul, `bench.luau` met un joueur dans un état précis, les captures se
  font à la caméra du joueur. Copier ces outils dans `src/` le temps de l'essai (mode d'emploi en tête de chacun), puis les supprimer.
- **Jouer chaque lot avant de merger** : captures et tests ne montraient pas qu'il fallait revenir sur ses pas pour rendre la quête du pont.
- La vidéo du MCP s'arrête d'elle-même vers 30 s. Simulateur de téléphone : `samsung_galaxy_a06`, puis `StopSimulationAsync`.
- Les simulations Lune des délégués occupent le poste : le jeu tombe alors de 60 à 15 images/s dans Studio. Regarder la charge avant d'accuser le jeu,
  et limiter chaque délégué à 6 processus.
- Étape suivante d'un délégué dont le fil est lourd : `t3_thread_send` avec `freshContext`, et un brief autonome.

## Ce qu'il doit trouver à son réveil

Dans le thread du pilote, un bilan court : ce qui est jouable et comment le lancer, 3 à 6 captures, ce qu'il doit
essayer, ce qui a été décidé à sa place, ce qui n'est pas vérifié, et au plus 3 questions. Studio libéré, place à jour
et sauvegardée.

## Relais suivant

Avant que le fil ne devienne lourd : mettre ce fichier à jour, lancer un thread neuf (`t3_thread_launch`, checkout
principal, Opus 5.6 effort `high`) avec « Lis `docs/releve.md` et prends la relève », puis s'arrêter.
