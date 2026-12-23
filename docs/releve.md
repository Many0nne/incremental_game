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

## État (23 décembre 2026, 5 h 15)

**Dans `main`, jouable** : pages à farmer avec des griffonnages sur le grand dessin (#16), trois grands dessins qui alternent, Sket et
ses trois quêtes, élan, mur d'affiches, sauvegarde ; **collection** (#41, #42) : 14 gribouillis, cases, boulettes, distributeur, carnet,
équipe, étoiles ; **carte remplie** (#46) : quatre grands décors utiles et 17 petits. 239 tests, contrôles en 30 s environ.

**Dessins prêts, pas encore envoyés ni en jeu** (#38, `assets/art/`) : Pigeon, Mamie Bombe, gomme maigre et gonflée, vanne à 12 cases,
silo et sa fresque. Tous relus et validés.

**Rien n'est en cours.** Aucun délégué ne tourne, aucune PR n'est ouverte, Studio est libre. Le brief du lot suivant est écrit :
`worktrees/.briefs/lot-2c/brief.md` (#43, les coups).

Conception et ordre des lots : `docs/design/premiere-heure.md`. Prix et force des coups : `docs/design/equilibrage.md`.
Briefs, captures et vidéos : `worktrees/.briefs/<sujet>/` (non versionné) ; `lot-2b` et `carte` servent de modèles.

**Jugement du pilote** (sur captures, vidéos et mesures ; ce pilote n'a pas joué lui-même la version fusionnée) : l'ouverture d'une
boulette et le carnet sont les meilleurs moments du jeu, la carte donne envie d'aller voir partout. Points faibles :
1. **Les 14 gribouillis font tous la même chose** tant que #43 n'est pas fait : la collection n'a pas encore d'enjeu de jeu.
2. Sur téléphone, les jauges du haut cachent Sket à l'arrivée et le haut des grands décors.
3. Tout colorier dès que possible ralentit : Rouleau à 47 min au lieu de 38. Voulu (c'est un choix), à surveiller.
4. Les consignes se relaient (« Sket veut sa rampe », « va chercher ton bocal »…) : vérifier qu'un enfant sait quoi faire, maintenant
   que le carnet et les boulettes en ajoutent.

## Prochaines étapes conseillées

1. **Jouer 5 min la version fusionnée** (`tools/studio/pilot.luau`, captures à la caméra du joueur) : trois gros lots viennent d'entrer.
2. **#43, les coups** : brief prêt, Opus, effort `high`, en deux étapes. Le vrai risque : des coups qui vident la page. Exiger la mesure
   du temps sans rien à peindre avant et après.
3. **Lot 4, pont et gomme** (quêtes 4 et 5) puis **lot 5, Mamie Bombe** : issues à créer. Le lot 4 touche `Page` et `Troop` comme #43 : ne pas
   les mener en même temps.
4. En parallèle de #43 : la passe **téléphone et consignes** (points faibles 2 et 4), qui touche surtout `Hud` et `Objective`.
5. Lots 6, 7 et 8 (les dessins des Abysses et de la Grosse Gomme restent à faire, Fable 5.2, effort `high`, deux étapes comme #38), puis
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

## À vérifier par lui, ou plus tard

- **Sauvegarde avec les vrais DataStores** : il doit activer File > Experience Settings > Security > Enable Studio Access to
  API Services. Scénario dans la PR #21. Interdit au pilote : c'est un réglage du jeu.
- Vrai téléphone, manette, plusieurs joueurs (dont l'élan vu par un autre), sons à l'oreille, retour d'un joueur en jeu.
- Joueur immobile : 7 % de l'actif avec quatre gribouillis, pour un quart visé. À remesurer avec #43.
- Coup de Plume presque nul à 3 h de jeu : à régler dans #43.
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
  font à la caméra du joueur.

## Ce qu'il doit trouver à son réveil

Dans le thread du pilote, un bilan court : ce qui est jouable et comment le lancer, 3 à 6 captures, ce qu'il doit
essayer, ce qui a été décidé à sa place, ce qui n'est pas vérifié, et au plus 3 questions. Studio libéré, place à jour
et sauvegardée.

## Relais suivant

Avant que le fil ne devienne lourd : mettre ce fichier à jour, lancer un thread neuf (`t3_thread_launch`, checkout
principal, Opus 5.6 effort `high`) avec « Lis `docs/releve.md` et prends la relève », puis s'arrêter.
