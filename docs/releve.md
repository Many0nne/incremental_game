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

## État (23 décembre 2026, 2 h 50)

**Dans `main`, jouable** : pages à farmer, trois grands dessins qui alternent (dragon, Roi Rat, Gorille DJ), décor à colorier,
quatre gribouillis, accueil sans texte, Sket et ses trois quêtes, élan des rampes, mur d'affiches, sauvegarde, prix du vrai jeu.
Tous les dessins de la collection (14 gribouillis en deux poses, boulettes, distributeur, bords de rareté) sont dans
`assets/art/`, pas encore envoyés sur Roblox.

Conception et ordre des lots : `docs/design/premiere-heure.md`. Prix et force des coups : `docs/design/equilibrage.md`.

| En cours | Quoi | Où |
|---|---|---|
| #30, PR #34 | Contrôles en 20 s au lieu de 63 : dernière passe demandée (fusion de `main`, délai de CI). À relire et merger | `fix/30-controles`, thread « Gribouillis #30 » |

Briefs, captures et vidéos : `worktrees/.briefs/<sujet>/` (non versionné) ; ceux des lots 1 et 3a servent de modèles.

**Jugement du pilote, en jouant la version mergée 3 min** : l'arrivée est excellente, le coin de Sket donne envie d'y aller, le
monde commence à vivre. Points faibles, dans l'ordre :
1. **Des moments sans rien à peindre** : 16,7 % du temps, 4,4 s au pire, surtout autour d'un grand dessin presque fini, dont le
   milieu est une surface vide (#16). C'est la crainte du bêta-testeur. Mesure faite avec un robot qui marche au hasard sur le
   grand dessin, donc un peu pessimiste.
2. La carte reste vide côté atelier, à l'est et à l'ouest. Le nord est réussi.
3. Le crayon géant cache parfois la bulle sur téléphone. L'étiquette du pont passe derrière les pneus de Sket.
4. « Sket veut sa rampe », « finis le dragon » et « va chercher ton bocal » se relaient : vérifier qu'un enfant sait quoi faire.

## Prochaines étapes conseillées

1. **#16**, avant d'ajouter du contenu. Idées : le crayon griffonne de petits dessins sur les zones déjà peintes, ou les
   dernières zones restantes attirent le joueur. Mesurer en jeu avant et après, viser moins de 8 %.
2. **Lot 2, la collection** : le plus gros morceau, à découper (règles et sauvegarde, puis carnet et boulettes, puis les coups
   avec leurs effets). Opus, effort `high`. Les coups doivent rester lisibles à sept gribouillis.
3. En parallèle, sans Studio : **dessins des lots 4 et 5** (Pigeon, gomme, vanne, Mamie Bombe, fresque) par un thread neuf en
   Fable 5.2, sur le modèle de `worktrees/.briefs/dessins-2/brief.md`. Prévoir de quoi remplir l'est et l'ouest de la carte.
4. Lots 4, 5, 6, 7 et 8 du document, puis les passes de qualité : téléphone, manette, plusieurs joueurs, sons, triche, revue
   de code, fluidité (#7).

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

## À vérifier par lui, ou plus tard

- **Sauvegarde avec les vrais DataStores** : il doit activer File > Experience Settings > Security > Enable Studio Access to
  API Services. Scénario dans la PR #21. Interdit au pilote : c'est un réglage du jeu.
- Vrai téléphone, manette, plusieurs joueurs (dont l'élan vu par un autre), sons à l'oreille, retour d'un joueur en jeu.
- Joueur immobile : 7 % de l'actif avec quatre gribouillis, pour un quart visé. À remesurer après le lot 2.
- Après le Rouleau, jusqu'à 11 min sans achat tant que les boulettes et les cases n'existent pas.
- Coup de Plume presque nul à 3 h de jeu : à revoir en faisant le lot 2.
- Avant une sortie : repartir de sauvegardes neuves et déclarer le droit à l'oubli (#22).

## Pièges du pilotage

- `notifyOnCompletion` ne réveille que pour le **premier** tour d'un thread, et prévient celui qui l'a lancé. Après un
  `t3_thread_send`, relire soi-même le thread à la prochaine occasion.
- Une branche créée avec `-Base origin/…` suit cette branche distante : `git branch --unset-upstream` avant de déléguer, sinon
  un `git push` peut viser la mauvaise branche.
- Une PR mergée fait supprimer son worktree, même si un délégué y travaille : ne pas merger une étape intermédiaire.
- Une tâche peut partir de la branche d'une autre : merger la dernière fait entrer les deux.
- La session du pilote ne peut pas écrire dans `%TEMP%` : utiliser `worktrees/.briefs/`. Python n'est pas installé, Node oui.
- RTK tronque les longs `git diff` : lire les fichiers eux-mêmes pour une relecture.
- Juger un rendu en jouant : `tools/studio/pilot.luau` joue seul, les captures se font à la caméra du joueur.

## Ce qu'il doit trouver à son réveil

Dans le thread du pilote, un bilan court : ce qui est jouable et comment le lancer, 3 à 6 captures, ce qu'il doit
essayer, ce qui a été décidé à sa place, ce qui n'est pas vérifié, et au plus 3 questions. Studio libéré, place à jour
et sauvegardée.

## Relais suivant

Avant que le fil ne devienne lourd : mettre ce fichier à jour, lancer un thread neuf (`t3_thread_launch`, checkout
principal, Opus 5.6 effort `high`) avec « Lis `docs/releve.md` et prends la relève », puis s'arrêter.
