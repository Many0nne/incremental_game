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

## État au passage de relais

- `main` : socle, recherches, conception, plugin de connexion automatique.
- Worktree `feature/3-prototype` : prototype v1 (fleurs, abandonné) et v2 en cours par le thread
  `mcp:d48703f5-ed34-43ee-884c-cc2bb1652c18` (pages de dessins, monde à colorier). Ne pas lancer un second
  implémenteur dans ce worktree tant qu'il tourne (`t3_thread_wait`).
- `assets/art/` de ce worktree : dessins du Terrain vague, faits par Fable 5.2, à garder à ce niveau (le même auteur
  peut être relancé : thread `thread:delegated-task:command%3Amcp%3Aa34ea3a4-dbaf-4fc3-b03a-3f3d400d3d62%3Adelegate-task%3A60525f3d-5c3f-4964-85ef-01bb12510d22`).
- Issues ouvertes : #1 (tests de scripts), #3 (prototype), #7 (cadence d'images).

## Feuille de route proposée (le pilote l'ajuste)

1. Relire la v2 en jouant : est-ce beau, fluide, y a-t-il toujours quelque chose à peindre ? Corriger, merger.
2. Sauvegarde du joueur.
3. Rejouer l'équilibrage sur la nouvelle boucle (simulateur `tools/balance/`), avec les mesures réelles.
4. Première heure complète : accueil sans texte, quêtes du monde à colorier, raretés et collection de gribouillis.
5. Gommes (combat), puis un boss.
6. Deuxième zone à thème, puis les suivantes ; dessins, sons, effets.
7. Passes de qualité : téléphone, manette, plusieurs joueurs, revue de code, triche.

Ne pas empiler du contenu sur un geste décevant : après chaque étape, se demander si l'on a envie de continuer à jouer,
et demander un avis extérieur à un agent (conception, équilibrage, rendu) quand le doute persiste. Quand il n'y a plus
rien d'utile à faire sans son avis, s'arrêter.

## Ce qu'il doit trouver à son réveil

Dans le thread du pilote, un bilan court : ce qui est jouable et comment le lancer, 3 à 6 captures, ce qu'il doit
essayer, ce qui a été décidé à sa place, ce qui n'est pas vérifié, et au plus 3 questions. Studio libéré, place à jour
et sauvegardée.

## Relais suivant

Avant que le fil ne devienne lourd : mettre ce fichier à jour, lancer un thread neuf (`t3_thread_launch`, checkout
principal, Opus 5.6 effort `high`) avec « Lis `docs/releve.md` et prends la relève », puis s'arrêter.
