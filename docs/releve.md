# Passation de pilotage

À lire par tout thread qui prend la relève. **Tenir ce fichier à jour** : c'est la mémoire du projet entre deux pilotes.

## Mandat (24 décembre 2026, au matin)

Le mandat de nuit est terminé : corriger ses retours, puis agrandir le monde, sans attendre son avis. Il teste maintenant **une seule version** et rend un retour complet.
Ses mots (`retour-4.md`) et les briefs sont dans `worktrees/.briefs/nuit-4/` (non versionné) : **les lire avant tout**, ils priment sur les documents de conception.

- Rendu et gameplay attendent son accord avant `main`. Regrouper les tests pour lui en demander le moins possible, avec un scénario clair.
- **Décisions**, dans ses mots : « S'il y a des décisions à prendre, prends-les pour moi, moi je teste simplement et je te fais des retours. » Trancher design, rendu et gameplay sans attendre, le lui dire
  dans le bilan. Suppression de données, dépense et publication se confirment toujours avec lui.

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

## État (24 décembre 2026, 6 h 45) : la nuit est livrée, il teste

**Version à tester : `feature/73-version-test` (b90a5b0)**, un worktree et Studio réservés pour elle. Points de retour : 7c6146f (ses trois retours corrigés, sans la nouvelle zone) et 303adef (la version d'avant la nuit).

- Corrigé : touche M sur clavier AZERTY (#112), toits des boutiques et façades qui s'effacent (#113, #120, #99), huit morceaux entraînants (#114), niveaux de la musique (#117).
- Ajouté : **The Deep End** (#115), porte à 14 gribouillis : la mer se vide, on peint sur la langue d'une baleine qui éternue et envoie voler. Décrit dans `docs/design/abysses.md` **de cette branche**.
- Dans `main` : seulement le moteur multi-pages (#81) et la doc.
- 832 tests réussis. Joué par le pilote : partie neuve, puis la zone de bout en bout depuis le départ d'essai. Aucune erreur de script ; 60 images/s sur ce poste, éternuement compris.
- **Départ d'essai** : dans Studio seulement, un panneau « TEST » à droite de l'atelier met à deux heures de jeu. À retirer avant une sortie : liste en tête de `TrialStart.luau`.

## Prochaines étapes

1. Lire son retour complet, le traduire en lots, corriger **sur la version à tester**.
2. Sur son accord : une PR de `feature/73-version-test` vers `main`, puis fermer #80, absorbée, et les issues #67 à #77, #84, #85, #99, #101 à #104, #112 à #115, #117, #120.
3. À écouter dans son retour : l'éternuement (drôle ou agaçant à la longue), la musique (choisie sans écoute), le rythme de la porte à 14, la rareté des KO, l'intérêt des objets de Smudge.
4. Connus, non traités : murs de boutique qui cachent encore le joueur (#135), barre du Punch Fish (#131), console bruyante (#97), jambes d'un dessin levé avant son corps (#110), fluidité sur petit portable (#7).
5. Suite du monde, seulement s'il le demande : la corde à linge (#118) est la première idée ; la Grosse Gomme, Neon City, l'espace et le phare sont écartés ou plus tard.
6. Avant une sortie : quatre joueurs au plus par serveur (Studio indique 60), un réglage du jeu qui lui revient ; relire en entier les conditions de Roblox sur la musique sous licence (`sons.md`).

## Décidé à la place du bêta-testeur (à lui dire dans le bilan)

Nuit du 24 décembre (priment sur les lignes plus anciennes) :

- Un toit aux trois boutiques, et non au seul Art Shop ; toit et façade s'effacent quand on entre, le barrage aussi quand il cacherait le joueur.
- Les morceaux entraînants viennent quand on peint pour de bon, 2 à 3 min après le début ; en se promenant, seulement des calmes.
- Vanne à 14 gribouillis, et non plus 12 pages. À 13 trouvés, la boulette suivante est toujours nouvelle tant qu'elle est fermée.
- Éternuement tous les 84 dessins, le premier de chaque partie dès 28. La troupe seule ne le déclenche jamais.
- Quatre gribouillis de plus : Kado et Plouf dès le début, Méduz et Splaf une fois la zone ouverte.

Troisième retour (priment sur les lignes plus anciennes) :

- Un coup ou un effet ne part que si le joueur a touché le dessin et peint depuis moins de 9 s. Fête de 15 s non rallongée, puis 20, 30 ou 45 s sans boombox. Une goutte ne vise jamais un dessin à effet.
- Toute l'encre passe par les pots. Buvard ajoute des feuilles aux pots ; Plume finit au loin des dessins commencés.
- Portes à 4, 8 et 11 gribouillis ; un nouveau garanti après deux doublons de suite. Une case dont on a déjà le gribouillis donne un exemplaire de plus.
- KO : retour à l'atelier, moitié de l'encre en flaque 60 s, troupe endormie 8 s. Les lance-pierres du retour ont disparu, ceux de l'aller restent.
- Musique : catalogue sous licence de Roblox (APM), deux morceaux par zone.
- Trombones sans aucun repère à l'écran ; quatre objets, dont aucun ne peint seul ; explorer à fond coûte 13 % des gains de la première heure.

Avant :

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
- Force des coups : 3,5 % du revenu pour un crayon, 10 % pour un néon, à 40 min. Les deux avions de Plume finissent les dessins commencés au loin (#101) ; Volt finit 6 dessins.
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
- Changer de branche dans un worktree arrête son Rojo : le verrou Studio passe alors à la tâche suivante.
- **Des tests verts ne prouvent pas que le jeu marche** : 486 tests passaient alors que l'affichage s'arrêtait à la première image. Toujours lancer Play, attendre 10 s, lire la
  console, puis jouer aux vraies touches. L'écran noir à l'atelier et le distributeur muet ne se voyaient ni dans les tests, ni dans les captures.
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

- **Poste saturé** : trois délégués qui simulent en même temps ralentissent jusqu'aux garde-fous (délais dépassés, commandes bloquées). Donner à chacun un nombre de processus, 6 en tout.
- **Un délégué qui mesure contredit parfois la consigne** : c'est souvent lui qui a raison. Lui demander la mesure, pas l'obéissance.
- **Vérifier une cachette ou un décor à l'image** : se placer à côté de l'axe, avec une petite équipe ; sinon c'est le joueur lui-même qui cache la cible. Côtés dégagés : `tests/lib/Sight` (branche de test).

- **Le départ d'essai donne l'équipement de deux heures** : tout y va plus vite que pour un joueur qui arrive (premier éternuement en 14 s, contre 70 simulées). Ne pas régler un rythme d'après lui.
- **Longer les bords d'un lieu en contrebas à la caméra par défaut** : elle est au sud du joueur, et tout mur au sud le cache, même sans collision.

## Relais suivant

Avant que le fil ne devienne lourd : mettre ce fichier à jour, lancer un thread neuf (`t3_thread_launch`, checkout
principal, Opus 5.6 effort `high`) avec « Lis `docs/releve.md` et prends la relève », puis s'arrêter.
