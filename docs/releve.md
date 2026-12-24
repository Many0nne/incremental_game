# Passation de pilotage

À lire par tout thread qui prend la relève. **Tenir ce fichier à jour** : c'est la mémoire du projet entre deux pilotes.

## Mandat (23 décembre 2026, en journée)

Le mandat de nuit est terminé : le bêta-testeur a joué `main` (6b0f3c3) et rendu ses retours. Ils sont mot pour mot dans le thread T3
`f4ea56bc-455a-4638-a7d4-4b2df51968ed`, 2e message : **les lire avant tout**, ils priment sur les documents de conception. Il demande un superviseur qui
délègue à plusieurs threads.

**Consigne d'arrêt**, dans ses mots : « Une fois que toutes les corrections sur les retours que je t'ai faits ont été faites, j'aimerais que tu stoppes
l'implémentation pour que je puisse tester et te dire si jamais ça correspond à ce que j'avais en tête et si ça correspond à mon retour ou pas. »

- Périmètre : ses retours et rien d'autre, monde ouvert compris (plan de carte montré avant de construire). Toute autre idée devient une issue.
- Tout traité : on s'arrête. Pas de nouveau lot, pas de relève qui enchaîne sur autre chose.
- Il reçoit **une seule version à tester**, qui réunit toutes les corrections, prête dans Studio. Ce n'est pas un accord de merge pour le rendu ou le gameplay.
- Avec elle : une liste retour par retour (fait / fait autrement et pourquoi / pas fait / non vérifié) et un scénario de test.

Conséquences : le merge suit de nouveau `CLAUDE.md`, donc rendu et gameplay attendent son avis. Regrouper les tests pour lui en demander le moins
possible, avec un scénario clair. Un retour ambigu devient une question fermée, sans bloquer le reste.

**Décisions**, dans ses mots : « S'il y a des décisions à prendre, prends-les pour moi, moi je teste simplement et je te fais des retours. » Trancher design, rendu et
gameplay sans attendre, le lui dire dans le bilan. Suppression de données, dépense et publication se confirment toujours avec lui.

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

## État (24 décembre 2026) : troisième retour traité, il teste, on attend

**Version à tester prête : `feature/73-version-test` (303adef)**, un worktree et Studio réservés pour elle. Son troisième retour, mot pour mot, la passation et les
briefs sont dans `worktrees/.briefs/retours-3/` (non versionné). Pilote : thread `mcp:launch:1dd799f510f5e447c942c294df02edbf70fc0808f893a510148493773a876c71`. **Ne rien lancer avant son avis.**

- Ajouté par les PR #105 à #109 : effets en haut à droite et écran allégé (#102), musique (#104), vie, KO et quatre ateliers (#103), jeu qui n'avance plus tout seul et banc des
  combinaisons (#101), trombones, Smudge, objets et quêtes (#77).
- Dans `main` : seulement le moteur multi-pages (#81) et la doc. **Rendu et gameplay n'y vont qu'après son accord**, qu'il n'a pas donné.
- 712 tests réussis. Joué par le pilote sur la version réunie : partie neuve de 4 min, puis équipe de 11, fête, panneau, KO et flaque, combat à moustache, cachettes déplacées. Aucune erreur de script.
- Décrit dans `docs/design/` **de cette branche** : `equilibrage.md` (« Le jeu n'avance pas tout seul », règles pour tout nouveau personnage), `explorer.md`, `monstres.md`, `sons.md`, `carte.md`.

## Prochaines étapes

1. Lire son quatrième retour, le traduire en lots, corriger **sur la version à tester**.
2. Sur son accord : une PR de `feature/73-version-test` vers `main`, puis fermer #80, absorbée, et les issues #67 à #77, #84, #85, #101 à #104.
3. À écouter dans son retour : le rythme (première heure 29 % moins riche qu'avant, simulé), la musique (choisie sans écoute), la rareté des KO, l'intérêt des objets de Smudge.
4. Connus, non traités : fluidité (#7), console bruyante (#97), angle du Prize Booth (#99), jambes d'un dessin levé avant son corps (#110).
5. Avant une sortie : quatre joueurs au plus par serveur (Studio indique 60), un réglage du jeu qui lui revient ; relire en entier les conditions de Roblox sur la musique sous licence (`sons.md`).

À ne pas commencer : Les Abysses, la Grosse Gomme, tout nouveau contenu.

## Décidé à la place du bêta-testeur (à lui dire dans le bilan)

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

## Relais suivant

Avant que le fil ne devienne lourd : mettre ce fichier à jour, lancer un thread neuf (`t3_thread_launch`, checkout
principal, Opus 5.6 effort `high`) avec « Lis `docs/releve.md` et prends la relève », puis s'arrêter.
