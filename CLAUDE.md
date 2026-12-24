# Gribouillis (titre de travail)

## Overview

Jeu Roblox incrémental / de collection (monde dessiné à recolorier, voir `docs/design/gribouillis.md`), synchronisé par
Rojo depuis `src/`. Le préfixe neutre `game` nomme les scripts et la place. **Dépôt public** : ne jamais versionner de secret ni
de capture d'un jeu tiers (`references/` est ignoré).

Documentation : `docs/research/` (recherches) et `docs/design/` (décisions de conception). Lire le document du sujet
avant de travailler dessus, et seulement celui-là.

## Labels des issues

Toute issue créée (y compris un problème noté hors périmètre) porte **1 type, 1 ou 2 scopes et 1 priorité** :

- `type:` `bug`, `feature`, `refactor`, `docs`, `question` (analyse sans changement prévu, pas de scope ni de priorité obligatoires).
- `scope:` `gameplay` (boucle de jeu, progression), `economy` (monnaies, coûts, équilibrage), `collection`, `ui`, `art` (modèles, rendu), `animation`, `map`, `audio`, `perf`, `anticheat`, `player-data` (sauvegarde, stats), `tooling` (worktrees, CI, outils).
- `priority:` `high` (cassé ou bloquant pour jouer), `medium` (prochaines tâches), `low` (finition, confort).
- `status:` optionnel : `blocked` (attend une autre issue ou PR), `needs-ref` (référence à obtenir d'abord).

Pas de labels sur les PR : elles renvoient à leur issue par `Closes #<n>`.

## Capitaliser

Quand une tâche révèle un piège, une règle ou une piste rejetée qui resservira, l'ajouter dans la même PR au document du
domaine (le créer si le sujet revient et n'a pas de document). N'ajouter à ce fichier qu'une règle utile à presque toutes
les tâches. Si le code contredit une doc, corriger la doc.

## Workflow d'une tâche (feature, bug…)

1. Créer le worktree et démarrer son serveur Rojo : `.\scripts\game-worktree.ps1 <feature|fix>/<n>-<slug>` (le thread T3
   courant est inscrit comme propriétaire pour le nettoyage). Travailler uniquement dans ce worktree.
2. Implémenter, puis `bash tools/check.sh` dans le worktree. Vérifier en jeu via le MCP Studio si le changement le demande,
   en réservant Studio d'abord (voir « Studio et Blender partagés ») et en le libérant dès la vérification finie.
3. Besoin d'un avis de l'utilisateur (gameplay, rendu) : réserver Studio (la place se connecte seule au worktree) et lui
   donner le scénario à suivre (étapes, ce qu'il faut observer). Ne lui demander aucun branchement, sauf si
   `-AcquireStudio` annonce que la connexion automatique a échoué. Attendre son retour.
4. Fonctionnement vérifié (et validé par l'utilisateur si l'étape 3 s'appliquait) : commit, push, `gh pr create --base main`
   avec `Closes #<n>` dans la description si une issue est liée.
5. Merger soi-même, sans attendre d'ordre (règle propre à ce dépôt, elle remplace le « pas de merge sans ordre explicite »
   des consignes globales) : une fois la CI verte, `gh pr merge <n> --merge`. Aucun merge n'est soumis à l'utilisateur,
   sauf rendu ou gameplay à valider : si l'étape 3 s'appliquait, ne merger qu'après son retour positif. CI rouge :
   corriger, ne pas merger. Puis fermer le thread (settle via `t3_thread_organize`). Exception : un thread délégué par un
   relecteur (voir « Délégation ») ne merge jamais, c'est le relecteur qui merge.
6. Le nettoyage automatique arrête Rojo une fois le thread fermé, et supprime le worktree et la branche locale une fois la
   PR mergée (à la main : `.\scripts\game-worktree.ps1 <branche> -Remove`).

Rubrique « Trouvé » du compte rendu : chaque point qui mérite une tâche à part (bug, amélioration, dette, outillage)
devient une issue, créée sans demander et labellisée selon « Labels des issues ». Chercher d'abord une issue ouverte qui
le couvre (`gh issue list --search "<mots-clés>"`) et la compléter plutôt que d'en créer une en double. Le compte rendu
donne le numéro de chaque issue ; seules les remarques mineures, sans suite à donner, restent de simples mentions.

L'utilisateur est le bêta-testeur : il juge ce qui se voit en jeu (gameplay, rendu, UI, périmètre d'une feature) et ne
relit pas le code. Les choix techniques (structure, refactor, tests, outillage, doc) se tranchent sans lui être soumis ;
les comptes rendus décrivent ce qui change en jeu et comment le tester. Une action destructive (suppression de données,
force-push, modification hors du dépôt) se confirme toujours avec lui.

## Périmètre et vérification

- **Périmètre :** faire ce que l'issue demande. Un effet de bord ou un défaut constaté hors périmètre se signale, il ne
  se corrige pas en passant.
- **Mesurer avant de promettre :** tout effet de gameplay annoncé (gains, coûts, durées, probabilités) se mesure avant et
  après le changement (test Lune, sortie console), et les deux valeurs figurent dans le compte rendu ou la PR. Sans
  mesure, écrire « non mesuré », jamais « corrigé ».
- **Comparer avant de montrer :** un rendu (modèle, animation, écran) se compare soi-même à la référence, au même cadrage
  et au même FOV, avant d'être montré à l'utilisateur. Lister les écarts constatés ; ne pas lui déléguer cette première
  comparaison.
- **Relevé de référence complet, trous remontés :** avant de construire d'après une référence, la relever sur toute la
  plage visible. Tout point resté indéterminé devient une question fermée posée à l'utilisateur (gros plan, lectures
  A / B) avant de construire. Un compte rendu dit ce qui est mesuré et ce qui ne l'est pas.

## Délégation

Pour déléguer des tâches de ce dépôt (`/delegate`, `/triage`), suivre aussi le skill de projet `delegation-game`
(`.claude/skills/delegation-game/SKILL.md`) : tâches classées selon leur besoin de Studio, au plus 2 en parallèle.

**Implémentation : le thread de discussion relit, un délégué produit.** Le thread avec lequel l'utilisateur parle d'une
implémentation ne la code pas lui-même : il tranche les décisions avec l'utilisateur, délègue la production à un autre
thread, puis juge le résultat avec un regard extérieur.

- **Brief** : la demande dans les mots de l'utilisateur, les décisions prises, les références (et ce qu'il faut en
  retenir), les critères visibles de réussite, et des **étapes de livraison** : le délégué s'arrête à chacune (statut
  `A_RELIRE`) avec captures, mesures et variantes A/B/C, et ne publie aucun asset ni ne merge.
- **Relecture à chaque étape** : comparer le livrable à la demande et aux références, point par point, avec un avis franc.
  Pas au niveau : renvoyer au délégué (`t3_thread_send`) des retours précis et chiffrés, sans montrer l'étape à
  l'utilisateur. Au niveau : la montrer à l'utilisateur (captures, vidéo, scénario de test, lettres à choisir), puis
  transmettre son retour au délégué.
- **Plafond de passes par délégué** : au plus **3 passes** (livraison initiale + 2 renvois de retours). Au-delà, ou dès que
  son fil devient lourd, lancer un **thread neuf** (`t3_thread_launch`) dans le même worktree, avec un brief autonome et
  court (décisions acquises, état de la branche, ce qui reste, retours à appliquer), puis arrêter l'ancien. Le relecteur
  garde lui aussi ses comptes rendus courts et ne recopie pas captures ni sorties dans son fil.
- **Merge** : par le relecteur, une fois la CI verte (et la dernière étape validée par l'utilisateur s'il s'agit de rendu
  ou de gameplay).

## Worktrees (travail en parallèle)

Une branche = un worktree `worktrees/game-<slug>/` (slug = branche avec `/` → `-`) = un `rojo serve` sur son propre port.
Script idempotent, à relancer au début de chaque tâche (PowerShell, depuis la racine du checkout principal) :

```powershell
.\scripts\game-worktree.ps1 feature/x             # crée/réutilise, lance rojo serve, vérifie [OK (200)]
.\scripts\game-worktree.ps1 fix/y -Base feature/x # nouvelle branche depuis une autre base (défaut : main)
.\scripts\game-worktree.ps1 feature/x -NoUp       # sans démarrer Rojo
.\scripts\game-worktree.ps1 feature/x -Stop       # arrête Rojo
.\scripts\game-worktree.ps1 feature/x -Remove     # arrête Rojo, supprime le worktree (branche gardée)
```

- Ports par slot N : checkout principal = slot 0 = `35100` (`rojo serve` lancé à la main), worktrees `35100+N`.
- Port, pid et journal du serveur d'un worktree : `worktrees/.run/<slug>.port|.pid|.log` (rien de versionné).
- Le script écrit `.claude/settings.local.json` dans le worktree (exclu de git) : la session peut écrire dans
  `worktrees/.briefs` (compte rendu du brief) et `%TEMP%`. Les réglages déjà présents sont conservés.
- Connexion de Studio : automatique (section « Connexion automatique »). Secours à la main, en mode **Edit** seulement :
  Disconnect dans le plugin Rojo, saisir le port du worktree (ou `35100`), Connect.
- Lancer `bash tools/check.sh`, `rojo build` et `lune run …` depuis le worktree concerné.
- Nettoyage auto (registre `worktrees/.owners.json`) : `scripts/game-worktree-cleanup.ps1` arrête Rojo quand les threads
  T3 du worktree ne sont plus actifs (settled, archivés), et supprime le worktree quand la PR de la branche est mergée
  (ou fermée sans merge) et que tout est poussé ; la branche locale est aussi supprimée si la PR est mergée. Une session
  qui tient le verrou Studio de la branche, inscrite ou non, garde son Rojo tant qu'elle travaille. Fermer ou archiver un
  thread ne supprime jamais rien à lui seul. Tâche planifiée « Game worktree cleanup » (toutes les 10 min, à installer une
  fois par poste) : `scripts/install-cleanup-task.ps1`. Elle avance aussi le checkout principal sur `origin/main`
  (fast-forward, seulement s'il est sur `main` sans modification).
- Tests de limites des scripts (bac à sable jetable dans `%TEMP%`, faux `gh`/T3/Rojo, Windows seulement, hors CI) :
  `Import-Module Pester -RequiredVersion 3.4.0; Invoke-Pester tests/scripts`. À lancer après toute modification de
  `scripts/game-worktree*.ps1` ; un cas limite découvert devient un test dans `tests/scripts/worktree.Tests.ps1`.

## Studio et Blender partagés

Une seule fenêtre Studio sert tous les worktrees (elle ne suit qu'un serveur Rojo à la fois) : les tâches se la relaient
par un verrou, `worktrees/.run/studio.lock`. Faire d'abord tout ce qui se passe de Studio (code, `check.sh`, tests Lune,
`rojo build`, Blender sans interface), puis ne garder Studio que le temps de la vérification :

```powershell
.\scripts\game-worktree.ps1 <branche> -AcquireStudio                # réserve, ou code 2 avec le détenteur
.\scripts\game-worktree.ps1 <branche> -AcquireStudio -WaitStudio 20 # attend jusqu'à 20 min
.\scripts\game-worktree.ps1 <branche> -ReleaseStudio                # libère (aussi fait par -Stop et -Remove)
.\scripts\game-worktree.ps1 <branche> -StudioStatus                 # détenteur et port auquel Studio est connecté
```

- Réserver avant toute action Studio (MCP, connexion du plugin, demande de test à l'utilisateur), libérer juste après.
  Code 2 : continuer le travail sans Studio et réessayer plus tard. Ne jamais déconnecter Studio d'un autre worktree sans
  le verrou.
- `-AcquireStudio` connecte la place au worktree, la libération la renvoie sur `35100` (voir « Connexion automatique »).
- Le verrou est repris d'office si son worktree est supprimé ou son Rojo arrêté, ou si ni les sessions qui le tiennent ni
  les threads inscrits de la branche ne sont plus actifs. Une session seule à le tenir peut le déplacer.
- Une tâche qui attend l'avis de l'utilisateur garde le verrou jusqu'à son retour : regrouper ces demandes.
- Blender : la session avec interface (MCP `blender`) est unique et sert une tâche à la fois. Les traitements par script
  passent par `blender -b --factory-startup`. Blender n'est pas dans le PATH : `blender` désigne
  `"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe"` (bash).

## Connexion automatique

Le plugin Rojo du poste est celui de `CSGO_surf_combat` (`tools/rojo-plugin/`, voir son README), commun à tous les projets :
chaque fenêtre Studio ne suit que la cible du projet qui a déclaré sa place. Ne pas installer de second plugin Rojo (les
deux se disputeraient la session).

- `game-worktree.ps1` inscrit le jeu (`%LOCALAPPDATA%\RojoAutoconnect\projects\gribouillis.json`, place
  `131145369943400`), écrit le port dans `worktrees/.run/studio.target` et démarre au besoin le serveur de commande
  (`34870`, partagé : ne jamais l'arrêter). Le plugin répond dans `worktrees/.run/studio.status`.
- À la libération, la place revient sur `35100` si le `rojo serve` du checkout principal répond, sinon elle est déconnectée.
- Le plugin accepte le patch de connexion sans fenêtre : une instance ajoutée à la main sous un dossier synchronisé est
  supprimée.
- Une fois par poste : `tools\rojo-plugin\install.ps1` depuis `CSGO_surf_combat`, puis redémarrer Studio (déjà fait ici).
  `rojo plugin install` remet le plugin officiel et coupe la connexion automatique.
- Si `-AcquireStudio` annonce un échec : Studio en Play, place fermée, ou plugin officiel.

## Rojo Mapping

- `src/shared` -> `ReplicatedStorage/Shared`
- `src/server` -> `ServerScriptService/Server`
- `vendor` -> `ServerScriptService/Vendor` (code tiers, jamais modifié ici ; version et licence dans chaque dossier)
- `src/client` -> `StarterPlayerScripts/Client`
- `src/first` -> `ReplicatedFirst`

Garder `default.project.json` synchronisé avec l'arborescence, et `ROOTS` de `tests/lib/Loader.luau` avec lui.

**Jamais de `sed -i` dans `src/` quand Rojo tourne** : son fichier temporaire, aussitôt disparu, fait planter `rojo serve`, et Studio garde
l'ancien code sans rien dire. Modifier avec `Edit` ou un script qui réécrit le fichier sur place.

## Common Commands

```bash
rojo serve                  # checkout principal, port 35100 (worktrees : scripts/game-worktree.ps1)
rojo build -o "Game.rbxlx"
bash tools/check.sh         # selene + stylua --check + luau-lsp analyze sur src/, puis tests Lune
lune run tests/run.luau     # tests unitaires seuls
lune run tests/run.luau Framing  # ces specs seules (plusieurs noms possibles)
bash tools/check.sh --fix   # idem, en appliquant le formatage StyLua
```

## Outillage qualité

- Outils gérés par Rokit (`rokit.toml`) : `rojo`, `stylua`, `selene`, `luau-lsp`, `lune`. Installer avec `rokit install`.
- Configs : `stylua.toml` (tabs, guillemets doubles, 120 colonnes), `selene.toml` (std roblox), `.luaurc` (`nonstrict`).
- Après toute modification de code `.luau`, lancer `bash tools/check.sh` sans introduire de nouvel avertissement. Lire sa
  sortie complète : jamais de `grep`, `tail`, `head` ni filtre par mot-clé.
- Tests unitaires (Lune, hors Roblox) dans `tests/specs/*.spec.luau` : chaque spec retourne `function(T, Loader)`.
  `Loader.new({ Players = mock }, { task = fake }?):require("src/...")` charge un module de `src/` en simulant
  `game:GetService`, `WaitForChild` et le `require` d'Instances Rojo ; les services non simulés lèvent une erreur.
- Le lanceur isole chaque spec dans son processus, au plus `CHECK_JOBS` à la fois (défaut : les cœurs du poste, 6 au plus).
  Un test long fait de cas indépendants passe par `T.itSplit(nom, cas, mesurer, juger)`, un processus par cas : un état
  qui passait d'un cas au suivant (horloge d'un module) doit être reconstitué dans `mesurer`.
- Git LFS : les binaires d'assets sont suivis par LFS via `.gitattributes` (`git lfs install` avant de cloner). Un nouveau
  format binaire y est ajouté avant son premier commit.
- CI (`.github/workflows/ci.yml`) : sur chaque PR et push sur `main`, `tools/check.sh` puis `rojo build`.

## Roblox Studio MCP

- Studio doit être ouvert avec « Enable Studio as MCP server » activé.
- **Ne jamais modifier de scripts via le MCP** : la synchro Rojo va uniquement des fichiers vers Studio. Le code se
  modifie exclusivement dans `src/`.
- **Appels MCP courts :** ne jamais attendre dans un `execute_luau` (boucle, `task.wait` long). Lancer l'action
  (`task.spawn`), puis lire le résultat par un appel suivant.
- Les éléments créés dans le workspace via le MCP ne sont pas dans `src/` : penser à sauvegarder la place dans Studio.
