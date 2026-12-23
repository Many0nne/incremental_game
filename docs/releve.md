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

## État (23 décembre 2026, 1 h 45)

**Dans `main`, jouable** : prototype v2 (pages, dragon, décor à colorier, quatre gribouillis), sauvegarde, lisibilité, prix du
vrai jeu. Conception de la première heure et équilibrage : `docs/design/premiere-heure.md` et `equilibrage.md`.

| Issue | Quoi | Où |
|---|---|---|
| #25 | Lot 1 : accueil et Sket. Étape 1 (règles), puis étape 2 (rendu, Studio) après relecture | `feature/25-accueil-sket` |
| #17 | Dessins des lots 1, 2 et 3a. Étape 1 validée, étape 2 en cours (sept gribouillis, boulettes, raretés) | `feature/17-dessins` |

Briefs et captures : `worktrees/.briefs/<sujet>/` (non versionné). Les threads se retrouvent par leur titre, « Gribouillis #n ».

**Jugement du pilote sur la v2, en y jouant** : geste immédiat, dessins superbes, on a envie du suivant. Plus gros défaut
restant : la carte est vide hors de la page. Chaque lot doit remplir un coin.

## Décidé à la place du bêta-testeur (à lui dire dans le bilan)

- Paillettes supprimées : un doublon donne une étoile. Cases et boulettes s'achètent séparément.
- Celui qui finit un dessin fait son « coup », différent pour chaque gribouillis.
- Pas de choix de la page suivante : simulé, il ne rapporte rien.
- 28 gribouillis au plus dans la troupe, et non 40. Un pinceau de plus vers 2 h de jeu (l'Aérographe).
- Pont à 4 pages tournées, Les Abysses à 12.

## À vérifier par lui, ou plus tard

- **Sauvegarde avec les vrais DataStores** : il doit activer File > Experience Settings > Security > Enable Studio Access to
  API Services. Scénario dans la PR #21. Interdit au pilote : c'est un réglage du jeu.
- Vrai téléphone, manette, plusieurs joueurs, sons à l'oreille.
- Joueur immobile : 7 % de l'actif avec quatre gribouillis, pour un quart visé. À remesurer après le lot 2.
- Coup de Plume presque nul à 3 h de jeu : à revoir en faisant le lot 2.

## Feuille de route

1. Lot 1 : accueil et Sket (#25).
2. Lot 3a : le Roi Rat et le Gorille DJ alternent avec le dragon.
3. Lot 2 : collection (coups, couleurs, cases, boulettes, carnet).
4. Lots 4 à 8 de `premiere-heure.md` : pont et gomme, Mamie Bombe, Les Abysses, Grosse Gomme, Aérographe.
5. Passes de qualité : téléphone, manette, plusieurs joueurs, sons, triche, revue de code, fluidité (#7).

Ne pas empiler du contenu sur un geste décevant : après chaque étape, jouer, se demander si l'on a envie de continuer, et
demander un avis extérieur à un agent quand le doute persiste. Quand il n'y a plus rien d'utile à faire sans l'avis du
bêta-testeur, s'arrêter.

## Pièges du pilotage

- `notifyOnCompletion` ne réveille que pour le **premier** tour d'un thread. Après un `t3_thread_send`, relire soi-même le
  thread à la prochaine occasion.
- Une branche créée avec `-Base origin/…` suit cette branche distante : `git branch --unset-upstream` avant de déléguer, sinon
  un `git push` peut viser la mauvaise branche.
- Une PR mergée fait supprimer son worktree, même si un délégué y travaille : ne pas merger une étape intermédiaire.
- La session du pilote ne peut pas écrire dans `%TEMP%` : utiliser `worktrees/.briefs/`.
- Juger un rendu en jouant : `tools/studio/pilot.luau` joue seul, les captures se font à la caméra du joueur.

## Ce qu'il doit trouver à son réveil

Dans le thread du pilote, un bilan court : ce qui est jouable et comment le lancer, 3 à 6 captures, ce qu'il doit
essayer, ce qui a été décidé à sa place, ce qui n'est pas vérifié, et au plus 3 questions. Studio libéré, place à jour
et sauvegardée.

## Relais suivant

Avant que le fil ne devienne lourd : mettre ce fichier à jour, lancer un thread neuf (`t3_thread_launch`, checkout
principal, Opus 5.6 effort `high`) avec « Lis `docs/releve.md` et prends la relève », puis s'arrêter.
