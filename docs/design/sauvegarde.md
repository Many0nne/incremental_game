# Sauvegarde du joueur

Un joueur qui revient retrouve encre, pièces, pots, pinceau et crans, collection (exemplaires, cases, équipe, compteur
garanti, boulettes achetées et offertes, encre rapportée par chacun), pages tournées, décor (fini ou en
cours), parts de pizza qui attendent au camion (`slices`), quêtes (rendues, en cours, acceptée ou non, cases cochées), affiches du mur et musique coupée ou non (`musicOff`) ; il ne revoit pas l'accueil. Ses pages repartent à neuf, mais **au niveau où il en était** : récompense et difficulté d'une page dépendent
toutes deux des pages qu'on y a tournées, une page 1 payée comme une page 8 se rejouerait en boucle. Le grand dessin de chacune (`big`) est le
même qu'au départ ; absent ou inconnu, `Page.pickBig` en choisit un.

## Où est quoi

- `src/server/SaveFormat.luau` : le contenu. Lecture bornée, migrations, écriture. Règles pures.
- `src/server/PlayerSaves.luau` : qui, quand. Charge avant d'accueillir le joueur dans `Sim`, enregistre, libère.
- `vendor/ProfileStore` : verrou de session, reprises, file de requêtes. Code tiers, jamais modifié ici.
- `tests/lib/Cloud.luau` : faux DataStore, messagerie et horloge partagés par plusieurs serveurs. Les tests font tourner le
  vrai ProfileStore dessus.

DataStore `PlayerData` (`PlayerDataStudio` depuis Studio), clé `User_<UserId>`.

## Changer le format

- **Ajouter un champ** : le lire avec une valeur par défaut dans `read`, l'écrire dans `write`. Pas de nouvelle version.
- **Renommer, déplacer ou changer le sens d'un champ** : augmenter `VERSION` et ajouter l'étape à `MIGRATIONS`. Un ancien
  serveur encore ouvert refuse alors les sauvegardes déjà migrées et invite le joueur à se reconnecter.
- **Ajouter un palier, un décor, une quête ou un grand dessin** : rien à faire. Un décor, une quête ou une affiche se retrouve
  par son `id`, jamais par son rang : ne jamais en réutiliser un. Une quête ajoutée au milieu de la liste sera demandée aussi
  aux joueurs qui ont déjà fini les suivantes.
- **Ajouter un gribouillis** : rien à faire non plus. Son `id` est aussi le nom de ses images : ne jamais le changer.
- Ce qu'un serveur ne connaît pas (champ, décor, quête, affiche, palier plus haut, gribouillis) est conservé tel quel. Un
  gribouillis inconnu garde même sa case : un autre l'y remplace à l'écran, et sa place lui est rendue à l'écriture, sauf si le
  joueur y a mis quelqu'un.
- **Pages** (version 2, #74) : `pages` = `{ [id de shared/Fields] = { turned, big } }`, une entrée par page visitée. `pagesTurned` reste le total du
  joueur : quêtes, pont et vanne le lisent. La version 1 n'avait qu'une page : son compte et son `big` sont passés à `first`. Une page que
  ce serveur ne connaît pas est conservée. Ajouter une page : rien à faire, mais ne jamais changer ni réutiliser un `id`.
- **Zones** (#73) : `zones` = `{ [id de shared/Zones] = true }`, celles qu'il a ouvertes. Absent : elles s'ouvrent selon les gribouillis trouvés, sans rien annoncer. Une
  zone inconnue est conservée.
- **Scènes d'ouverture vues** (#115) : `seen` = `{ [id de shared/Zones] = true }`. Absent : aucune, la scène se joue à la prochaine approche. Le client l'annonce par la
  demande `seen`, que le serveur refuse pour une zone inconnue ou fermée.
- **Version 3, monde ouvert** (#73) : le pont ne se colorie plus. Qui l'avait colorié garde les quais ouverts, même avec un seul gribouillis ; « colorier le pont »
  (`pigeonBridge`) est devenue « trouver 3 gribouillis » (`pigeonThree`), et personne ne la refait. Le pont et l'ancienne quête restent notés. Tout le reste passe tel quel.
- **Version 4, quêtes de Rocky allongées** (#138) : `rockyNest` passe de 15 à 40, `rockySharp` de 2 à 4, `rockyPage` de 1 à 3. L'avancement est converti en proportion : une quête prête à rendre le reste.
  `collection.doubles` est ramené à 1, car un seul doublon suffit désormais. Allonger une quête existante demande toujours une telle étape.
- **Quêtes en parallèle** : le format n'a pas changé (`quests[id]` = { done, count, accepted }), il y a seulement plusieurs quêtes acceptées à la fois.
- **Chaussures** : `shoeTier`, 0 à 3 ; absent, pieds nus. **Fossil Shop** : `gliderTier` et `tailTier`, 0 ou 1 ; absents, pas encore achetés.
- **Trombones** (#77) : `clips`, `clipsFound`, `clipWait`, `clipSpots`, `items`, `signWait`, `trace`, `order`, `orderTurn`, `orderSulk`, `orderDropped`, décrits dans [explorer.md](explorer.md) et lus par `server/Clips`. `clipSpots` absent : les
  trombones du départ, et quatre par zone déjà ouverte. `clipSpots` et `items` ne réécrivent que des noms et des nombres bornés ; un nom inconnu reste.
- **Feuilles de Buvard** (#101) : `sheets`, absent : 0. L'encre peut donc dépasser les pots ; un serveur d'avant la ramène à leur contenance. **Doublons de suite** :
  `collection.doubles`, absent : 0.
- **Cité du ciel** (#141) : `city` = `{ [bâtiment de Balance.city] = { floors, spent } }`, étages finis et encre versée dans le suivant. Absent : tout est blanc. Un étage fini le
  reste ; si son prix baisse sous ce qui est versé, il est fini à la lecture. Un bâtiment inconnu, ou plus d'étages que ce serveur n'en connaît, sont conservés. Ne jamais changer ni réutiliser un nom.
- **Big Grumble** (#141) : `grumble`, secondes à jouer dans la cité avant sa venue ; absent : l'attente entière. Parti pendant sa visite, le joueur l'y retrouve annoncé (0). `courtSeen` : il a déjà mis le pied au château ; absent, non, sauf si un étage y est fini.
- **Boutique en Robux** (#180) : `store` = `{ left = { [article] = secondes }, charges, owned, receipts, packSeen }` ([boutique.md](boutique.md)) ; absent : rien d'acheté. `receipts` : les 200 derniers achats
  servis ; ne jamais l'écrire à part de `left`, `charges` et `owned`, c'est ce qui empêche de perdre ou de doubler un achat. Un article inconnu est conservé. Ne jamais changer ni réutiliser un nom.
- **Un serveur en version 1 renvoie un joueur déjà passé en version 2** (« older version »). Vaut aussi dans Studio, dont les sauvegardes
  (`PlayerDataStudio`) sont communes à tous les worktrees : une branche d'avant #74 n'ouvre plus une sauvegarde jouée depuis.
- **Collection** : `collection` = `{ owned = { [id] = { copies, ink } }, team = { id ou "" par case }, pity, bought, gifts }`. Les étoiles se
  déduisent des exemplaires. `ink` : l'encre que ce gribouillis a rapportée depuis toujours ; absente (avant #43), il repart de zéro. Le nombre de cases reste dans `scribbles`, son nom d'avant la collection : le sens est le même de 1 à
  4, donc ni nouvelle version, ni refus sur un ancien serveur encore ouvert.
- **Sauvegardes d'avant la collection** : `Collection.fill` rend les gribouillis des cases achetées, les mêmes dans le même ordre.
- **Jamais de clés texte et de numéros dans une même table** : le DataStore refuserait tout l'enregistrement. `SaveFormat` retire
  les clés du mauvais type avant de compléter une table abîmée.
- **Sauvegardes d'avant les dialogues** (#70) : une quête en cours a maintenant `accepted`. Absent, il vaut vrai : seule une quête commencée était
  notée. Celle qui n'avait encore aucune case cochée est reproposée, sans rien perdre.
- **Flèche au sol** : `poured` dit si le joueur a déjà versé son encre ; « a déjà acheté » se lit dans ce qu'il possède (`Guide`). Absent (avant
  #69), `poured` se déduit de ses pièces et de ses pages : personne ne revoit une leçon apprise.
- **Sauvegardes d'avant les quêtes** : l'affiche du dragon est donnée si une page est tournée, et le joueur compte comme
  accueilli dès qu'il possède quelque chose.

## Choix

- **ProfileStore 1.0.3 plutôt qu'un verrou maison** : licence Apache 2.0, éprouvé, et il prévient l'autre serveur par
  message, ce qu'un simple verrou `UpdateAsync` ne fait pas. Deux de ses comportements sont corrigés dans `PlayerSaves` :
  - il remplace par du vide une clé au contenu inconnu : elle est alors marquée `unreadable` et le joueur renvoyé, pour
    qu'aucune partie neuve ne s'y installe (ancien contenu dans les versions du DataStore) ;
  - un joueur qui revient sur le même serveur pendant que son dernier enregistrement échoue relirait l'ancienne
    sauvegarde : on attend la confirmation, 30 s au plus.
- **Chargement impossible** : renvoi avec un message après 75 s d'essais, plus la dernière pause de ProfileStore
  (94 s mesurées sur le faux DataStore). Le délai dépasse les 47 s que met ProfileStore à reprendre le verrou d'un serveur
  planté ; le raccourcir empêcherait ces joueurs de revenir.
- **Enregistrement toutes les 2 min**, au départ, à la fermeture, et tout de suite après un achat en Robux (`PlayerSaves:confirm`). Un plantage perd le temps joué depuis le dernier.
- **Studio sans accès aux API** : tout reste en mémoire, ProfileStore l'écrit dans la console.
