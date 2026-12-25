# Dessins du jeu

Les images 2D de la première zone : street art dans un cahier d'ado. Trait à la main au crayon de couleur, remplissage en
couleurs vives cerné d'encre noire, décor en papier blanc. Tout est visible d'un coup dans `planche.png`.

Les images présentes dans `ids.json` sont dans le jeu.

## Fabriquer les images

```bash
node assets/art/build.mjs               # tout : svg/, png/, manifest.json, planche.png
node assets/art/build.mjs dragon        # seulement les images dont le nom ou le groupe contient « dragon »
node assets/art/build.mjs krok_ sket_   # plusieurs filtres à la fois
node assets/art/build.mjs planche       # seulement la planche, à partir des PNG déjà rendus
node assets/art/controle.mjs            # contrôle par pixels des grands dessins (zones empilées, tailles des zones)
node assets/art/controle_recouvre.mjs gomme vanne   # contrôle par pixels : le rempli recouvre-t-il tout le trait ? (sans filtre : toutes les paires)
node assets/art/build.mjs vues          # seulement les planches par famille et les vues d'ambiance (vues/), à partir des PNG
node assets/art/controle_monde.mjs      # contrôle par pixels des lieux du monde ouvert (paires teinte / fixe, calques répétables, pieds)
```

Un filtre se compare au **nom** de l'image ou à son **groupe**, jamais au chemin : `fete/guirlande` ne rend rien, `guirlande` oui.

Il faut Node 22 ou plus et Chrome ou Edge (chemin forcé par la variable `CHROME_PATH`). Aucune dépendance npm.

- `src/*.mjs` : **la source**. Les formes y sont écrites à la main, pièce par pièce. Pour retoucher un dessin, c'est ici.
- `svg/` : un SVG autonome par image, **généré** (ouvrable dans un navigateur ou Inkscape). Une retouche faite dans
  `svg/` est écrasée au rendu suivant.
- `png/` : les images du jeu, fond transparent, 1024 px au plus. `manifest.json` les décrit (voir plus bas).
- `planche.html` et `planche.png` : planche contact générée à partir des PNG.
- `planche_vivants.html` et `planche_vivants.png` : seconde planche, pour le monde ouvert (monstres, Zaza et Rocky, dessins des
  nouvelles pages, tyrannosaure, butin). Chaque famille y est à taille réelle, puis à 60 px et en ombre, puis à côté de l'existant
  (`src/planche_vivants.mjs`, dont `reperes` donne la place de chaque famille pour la découper).
- `ids.json` n'appartient pas à ce dossier de dessins : il est tenu par le prototype.
- Un filtre porte sur le nom de l'image ou sur son groupe, jamais sur les deux (`page/ancre` ne trouve rien), et sur un morceau
  de nom : `os_` refait aussi tous les `…_repos_bord`.

Un rendu complet redonne les PNG existants à l'octet près (vérifié le 23 décembre 2026) : un nouveau module s'ajoute **en
fin** de la liste `modules` de `build.mjs`, sinon les identifiants internes des SVG déjà livrés changent.

## Maquettes d'interface (`maquettes/`)

Des écrans de jeu composés sur de vraies captures, pour choisir une direction avant de coder (#71 interface, #72 bestiaire).
Ce ne sont pas des images du jeu : rien n'entre dans `png/` ni dans `manifest.json`.

```bash
node assets/art/maquettes/fonds.mjs      # captures recadrées, ancienne interface effacée
node assets/art/maquettes/planches.mjs   # planches et écrans seuls ; un filtre en argument (« interface_A », « bestiaire », « ecrans »)
node assets/art/maquettes/essai.mjs gros # un rendu rapide pendant qu'on dessine
```

- Captures lues et images écrites dans le dossier des briefs (`worktrees/.briefs`, hors dépôt ; variable `BRIEFS` pour le forcer) :
  sorties dans `retours-1/maquettes/`. Police du jeu (Fredoka One) prise dans l'installation de Roblox du poste.
- `formes.mjs` : la traînée de pinceau, le pot d'encre et ses trois visages, la goutte, la pièce, le pinceau, dessinés avec
  `dessin` de `src/style.mjs`, donc en `trait` et en `rempli` au même cadrage, comme les décors. Encres : `ModelKit.PAINTS`.
- `hud.mjs` : les trois directions de l'interface et la place de chaque élément sur ordinateur (1280 × 720) et sur Galaxy A06
  couché (839 × 378). `bestiaire.mjs` : les deux directions du bestiaire, à partir des PNG de `gribouillis/` et de `bords/`.
- Pistes jetées : une bande de cahier scotchée coloriée au feutre (restait une barre beige à remplir) ; une tache qui grossit
  dans son tracé (deux formes l'une dans l'autre, illisible à 100 px).

## Superposition

- **Trait et rempli** d'un même dessin ont la même taille d'image et le même cadrage : on les empile sans calcul. Le
  rempli recouvre le trait (son contour noir est plus large que la mine). Pour faire monter la peinture,
  dévoiler le rempli de bas en haut par-dessus le trait. Mesuré par `controle_recouvre.mjs` (pixels du trait visibles
  à plus de 50 % là où le rempli l'est à moins de 50 %) : **0 px** pour les deux gommes et le crâne ; 1 à 89 px pour
  les autres dessins de page et les grands dessins (une frange de mine sur le bord) ; 5 202 à 9 978 px pour les quatre
  premiers décors (`rampe`, `bus`, `pont`, `distributeur`), dont l'ombre grise du papier dépasse en bas à droite du rempli
  (issue #39) ; **0 px** pour les lieux des lots 4 et 5, dont le rempli porte la même ombre que le trait.
- **Gomme** : `_trait` et `_rempli` ont exactement la même silhouette d'autocollant (0 px d'écart d'opacité), les mêmes
  formes et la même encre : seules les couleurs changent. Un rempli à moitié dévoilé reste donc un dessin juste.
- **Grands dessins** (`dragon`, `roirat`, `gorille`) : le trait et les 10 zones sont tous en 1024 × 512, au même cadrage.
  Empiler les zones peintes par-dessus le trait, dans n'importe quel ordre. Les 10 zones empilées donnent le rempli, qui
  ne sert que de référence.
- **Gribouillis** : les deux poses d'un personnage ont le même cadrage. Le sol est le bas de l'image, le personnage est
  centré en largeur : ancrer l'image par le milieu de son bord bas. Même règle pour Sket et pour les boulettes.
- **Bords de rareté** : l'image du bord (640 px) se pose **derrière** celle de l'autocollant (512 px), même centre,
  1,25 fois plus grande. Elle déborde donc de 64 px de chaque côté, y compris sous le sol.

## Gribouillis (`png/gribouillis/`, 512 × 512)

Autocollants à bord blanc, toujours face caméra. Taille conseillée : **3,4 studs** de côté pour l'image. La famille se lit
à l'objet tenu (pinceau, mégaphone, gants, seaux). La rareté n'est pas dessinée dans l'image : c'est un bord à part
(voir « Bords de rareté »).

| Nom | Rôle | `_repos` (le tic) | `_peinture` |
|---|---|---|---|
| `blot` | Peintre | lèche son pinceau | peint au sol, sourire de requin |
| `zippy` | Supporter | court, mégaphone brandi | saute et crie dans le mégaphone |
| `grumpf` | Bagarreur | boxe le vide | écrase un gant plein de peinture |
| `plume` | Porteur | casque sur les oreilles, s'emmêle les bottes, renverse un seau | porte ses deux seaux pleins |
| `krok` (agrafeuse-crocodile) | Bagarreur | claque des dents, gueule grande ouverte, une agrafe saute | croque : mâchoire fermée, la peinture gicle |
| `tako` (poulpe à béret) | Peintre | juge, tête penchée, un pinceau tendu pour prendre la mesure | deux pinceaux au sol, deux en l'air, langue tirée |
| `megalo` (mini-dinosaure couronné) | Bagarreur | rugit, tout petit, gants serrés | piétine : un pied énorme levé au-dessus de la flaque, tête rejetée en arrière, poings armés derrière lui |
| `mine` (crayon de bois à lunettes) | Peintre | se retaille la tête, taille-crayon vissé sur la mine, copeaux qui volent | penché sur son trait, une main sur ses lunettes |
| `skwiz` (tube de peinture chenille) | Peintre | étiré, hoquette une goutte par le goulot | arqué en chenille arpenteuse, la peinture gicle, une traînée derrière lui |
| `radin` (cochon tirelire à crête) | Porteur | se secoue pour s'écouter, une pièce saute par la fente, seau posé | l'anse du seau plein entre les dents, au trot |
| `boucan` (mur d'enceintes sur baskets) | Supporter | chante les yeux fermés, mégaphone collé à sa membrane, larsen en zigzag | mégaphone braqué, un poing en l'air, ça crépite |
| `buvard` (fantôme de papier taché) | Porteur | se cache derrière sa feuille, on ne voit que ses yeux | un seau plein au bout de chaque bras |
| `piko` (cactus rond en gants cloutés) | Bagarreur | tend les bras, plein d'espoir | se serre tout seul, ses piquants partent dans tous les sens |
| `volt` (anguille en zigzag) | Supporter | dressée sur sa queue, langue tirée, l'ampoule saute | lancée en éclair, un éclair sort du mégaphone |
| `kado` (bernard-l'ermite dans un pot à crayons) | Porteur | fouille : une pince au fond du pot, une gomme saute, le seau dans l'autre | un seau plein à bout de pinces, au trot |
| `plouf` (blobfish en maillot rayé) | Bagarreur | en garde, l'air d'avoir déjà perdu | à plat ventre, les pieds en l'air, la peinture gicle en couronne ; enfin heureux |
| `meduz` (méduse à crête d'éclairs) | Supporter | vient de prendre le jus, crête dressée, bouche en zigzag | hurle dans son mégaphone, crête couchée |
| `splaf` (vaguelette sur une planche) | Peintre | pose, pinceau planté comme un trident, sur sa flaque | surfe sur un trait de peinture, le pinceau en gouvernail |
| `vrill` (toupie à pointe de foret) | Peintre | a le tournis : joues vertes, une main sur la jante, le pinceau en canne | file à l'horizontale, foret en avant, un trait parfaitement droit derrière lui |
| `ouate` (mouton-nuage détrempé) | Supporter | s'essore une touffe à bout de bras, le mégaphone en chapeau de pluie | bêle : le mégaphone brumise tout |
| `bizou` (moustique pirate) | Bagarreur | plein à craquer, envoie un baiser du bout de la trompe | trompe plantée dans la page, quatre piqûres déjà faites |
| `flash` (éclair en baskets) | Peintre | à vos marques : il tremble, ses deux lacets noués ensemble | grand écart en l'air, un zigzag de peinture derrière lui |

Zippy est en l'air dans `zippy_peinture` (c'est un saut) : ses pieds ne touchent pas le bas de l'image, le sol reste le bas.
**Mégalo est dessiné plus petit que les autres** dans la même image (c'est son caractère) : ne pas le grossir pour
compenser. Skwiz, bas et allongé, paraît lui aussi plus petit. Buvard flotte : son bas dentelé ne touche pas le sol.
Méduz flotte aussi : ses filaments s'arrêtent avant le sol. Kado, Plouf, Méduz et Splaf viennent de `src/abysses_vivants.mjs` ; Vrill, Ouate,
Bizou et Flash de `src/ciel_vivants.mjs` (planches : `maquettes/ciel_vivants.mjs`).

## Bords de rareté (`png/bords/`, 640 × 640)

Un bord **n'est pas dessiné** : il est calculé sur la silhouette de l'autocollant (`bordRarete`, `src/bordure.mjs`), donc il
s'applique à n'importe quel gribouillis sans le redessiner. Chaque fonction de personnage accepte un « rendu » : le dessin
(`autocollant`) ou un bord. Changer la rareté d'un gribouillis, c'est changer un mot dans sa liste `PERSOS`, puis relancer
`node assets/art/build.mjs bords`.

| Rareté | Bord | Couleur | Gribouillis |
|---|---|---|---|
| `crayon` | gris crayonné : deux passes de mine, grenues et décalées | gris `#8a8a99` | Blot, Zippy, Grumpf, Plume, Mine |
| `feutre` | trait épais, plein, lisière plus foncée | vert `#3ddc55` | Krok, Skwiz, Radin, Boucan, Kado, Vrill |
| `aquarelle` | halo délavé : le bord bave et pâlit vers l'extérieur | turquoise `#2fc9ba` | Tako, Buvard, Piko, Plouf, Méduz, Ouate, Bizou |
| `neon` | tube lumineux : lueur, tube, cœur blanc | magenta `#ff3df2` | Volt, Mégalo, Splaf, Flash |

- `bords/<nom>_<pose>_bord` : le bord d'un gribouillis à sa rareté (44 images), `pour` et `rarete` dans le manifeste.
- `bords/boulette_<etat>_bord_<rarete>` : les quatre bords de chaque boulette (12 images), puisque la boulette prend la
  couleur de ce qu'elle contient.
- Les couleurs des raretés évitent exprès le rouge, le bleu, le jaune et le violet, qui disent déjà où court un gribouillis.

## Boulettes (`png/boulettes/`, 512 × 512)

Autocollants, sol au bas de l'image, 3 studs conseillés.

| Nom | Ce qu'on voit |
|---|---|
| `boulette_froissee` | une boule de papier à facettes, les lignes du cahier encore visibles |
| `boulette_ouverte` | à moitié ouverte : deux pans se relèvent, deux yeux regardent du fond |
| `boulette_scotchee` | la même que froissée, fermée par deux rubans adhésifs en croix (boulette offerte) |

## Sket, personnage de quête (`png/personnages/`, 512 × 640)

Squelette skateur à bonnet orange et dent en or. Taille conseillée : **5,6 × 7 studs** (non mesurée en jeu). Les trois
images ont la même tête et la même échelle. Ce qui lui manque encore est en papier gris cerné de pointillés.

| Nom | Quand | Ce qu'on voit |
|---|---|---|
| `sket_assis` | avant la quête 1 | posé au sol, pouce vers lui ; jambes et chaussures en pointillés |
| `sket_debout` | après la quête 1 | debout, il gonfle le biceps ; son skate en pointillés devant ses pieds |
| `sket_skate` | après la quête 2 | en équilibre sur les roues arrière, pouce levé |

## Pigeon et Mamie Bombe, personnages de quête (`png/personnages/`, 512 × 640)

`pigeon_tete_seule` (512 × 512, `src/envol.mjs`) : sa tête sans corps, qui vole de la gomme éclatée jusqu'à lui. Même dessin que sur ses
épaules (`teteDePigeon`).

Même méthode que Sket : sol au bas de l'image, personnage centré, même tête et même échelle d'un état à l'autre, ce qui
manque en papier gris cerné de pointillés. Pigeon, plus grand que Sket, mesure 9,6 × 12 studs en jeu ; taille de Mamie
**non mesurée en jeu** : plus petite (**4,8 × 6 studs**).

| Nom | Quand | Ce qu'on voit |
|---|---|---|
| `pigeon_sans_tete` | avant la quête 5 | pigeon videur, bras croisés ; tête, bec et cou en pointillés, **mordus** (deux morsures en haut, le bout du bec en moins : son ombre diffère de celle avec tête) ; ses lunettes noires accrochées au col, l'oreillette qui pend, des miettes de gomme roses autour |
| `pigeon_tete` | après la quête 5 | la tête de profil, menton très haut, sourcil froncé par-dessus les lunettes noires, bec qui tombe au coin, oreillette : il ne vous regarde même pas |
| `mamie_un_bras` | avant la quête 7 | appuyée sur sa canne, elle râle (une seule dent, gribouillis au-dessus d'elle, le pied qui tape) ; second bras et bombe en pointillés |
| `mamie_deux_bras` | après la quête 7 | elle tague en l'air et ricane, la langue tirée ; la bombe crache du rouge |

Pigeon : gris, plastron vert émeraude à liseré violet (le cou irisé du pigeon), col blanc et nœud papillon, cœur tatoué
sur un biceps, cicatrice de gomme sur l'autre. Ses bras, plus sombres que le ventre, se croisent en X : le gauche passe
devant, sa main de plumes posée sur le biceps droit ; la main droite disparaît sous l'aisselle. Mamie Bombe : chignon mauve traversé de deux
aiguilles à tricoter, lunettes papillon rouges, paupières fardées, anneaux dorés, foulard de bandit sous le menton, sweat
vert taché, jupe à pois, canne rafistolée au ruban adhésif. Sa bombe est un aérosol de peinture (buse, dôme, étiquette
vierge), tenue à pleine main.

## Gomme (`png/gommes/`, 512 × 512)

Gomme rose à dents et petites pattes, en autocollant, sol au bas de l'image, centrée. Deux corps, chacun en deux
versions qui s'empilent exactement. Contrairement aux autres dessins, son `_trait` est déjà à l'encre et en couleur : elle doit se
voir de loin dès sa chute. Seul le corps gonflé sert en jeu, en attendant
l'affichage des monstres (`docs/design/monstres.md`).

| Nom | Ce qu'on voit |
|---|---|
| `gomme_maigre_trait` | bloc de gomme tout en hauteur au dessus en biseau, taille creusée, gueule ouverte, langue pendante, mains en avant ; rose vif, encre noire |
| `gomme_maigre_rempli` | la même, barbouillée des trois peintures du jeu : bleu aux pieds, jaune, puis rouge |
| `gomme_gonflee_trait` | la même devenue ballon, dents serrées qui fuient, un pansement en croix ; son ventre tendu laisse voir la peinture volée (rouge, jaune, bleu), **en couleur dès le trait** |
| `gomme_gonflee_rempli` | la même, barbouillée de bleu, jaune et rouge, prête à éclater |

Dans le manifeste : `famille` `gomme`, `pose` (`maigre`, `gonflee`), `version` (`trait`, `rempli`). Les deux ont la
même hauteur dans l'image (boîtes de 349 et 348 px) : la maigre est un bloc étroit, la gonflée un ballon qui remplit la largeur.

## Monstres (`png/monstres/`, 512 × 512, `src/monstres.mjs`)

Un par zone, en autocollant, de face, sol au bas de l'image, centré. Trois poses au même cadrage : `<espèce>_repos`,
`<espèce>_attaque`, `<espèce>_touche`. Taille conseillée : **8 studs** de côté pour l'image (non mesurée en jeu). Dans le manifeste :
`famille` (l'espèce), `pose`, `anglais` (le nom à l'écran), `lieu`.

| Espèce | À l'écran | Zone | Silhouette | Repos | Attaque | Touché |
|---|---|---|---|---|---|---|
| `gomme` | Eraser | Downtown | bloc rose étroit | gueule ouverte, mains en avant (la gomme maigre) | dressée, griffes au-dessus de la tête, gueule béante | tassée de travers, la langue qui pend |
| `crabe` | Stapler Crab | The Docks | galette orange, une agrafeuse bleue dressée | l'agrafeuse entrouverte, il vous toise | dressé sur ses pattes, l'agrafeuse grande ouverte, les agrafes volent | aplati, l'agrafeuse pend, fermée |
| `clown` | Balloon Clown | Haunted Fair | boule bleu pâle, touffes orange, ficelle qui traîne | sourire trop large, dents serrées, il tient sa propre ficelle | gueule jusqu'aux oreilles, deux rangées de dents, gants en l'air | il se dégonfle, la rustine se décolle |
| `crayosaure` | Sharpenosaur | Dino Hill | tête carrée verte sur un petit corps à queue | il mâchonne un crayon, un copeau entre les dents | la gueule (le trou du taille-crayon) s'élargit, les copeaux volent | tête de travers, la lame a sauté, la vis s'envole |
| `perfo` | Punch Fish | The Deep End | grosse queue, voile à piquants, lampe de bureau, socle plat | sa langue est une feuille de classeur à deux trous | le levier et la lampe se lèvent, les poinçons sortent, les confettis volent | levier de travers, lampe éteinte |

- Un monstre **touché** porte toujours la même grammaire : un œil en croix, l'autre en spirale, des étoiles, et une éclaboussure
  de peinture (c'est le pinceau du joueur). Chaque espèce a la sienne : bleu, bleu, jaune, rouge, bleu (dans l'ordre du tableau).
- `gomme_repos` est le même dessin que `gommes/gomme_maigre_trait` (appel de `gomme('maigre', 'trait')`). Dans son image, la gomme
  au repos est plus petite qu'à l'attaque : elle se dresse.
- Punch Fish (`src/abysses_vivants.mjs`) : **la machine cache vite le poisson**. Ce sont la queue et la nageoire du dos qui le disent en ombre : ne pas les réduire.
  Il est dessiné à 0,84 dans son image (au lieu de 0,92) pour leur laisser la place : donner **8,8 × 8,8 studs** à l'image lui rend le corps qu'il aurait à 8 studs.
- Les cinq couleurs (rose, orange, bleu pâle, vert, bleu nuit) évitent celles des gribouillis voisins et se distinguent en ombre.

### Kite Bully et Big Grumble (la cité du ciel, `src/ciel_vivants.mjs`)

| Espèce | À l'écran | Image, studs conseillés | Repos | Attaque | Touché |
|---|---|---|---|---|---|
| `kite` | Kite Bully | 512 × 512, 8 × 8 | losange turquoise à houppe rouge ; sa queue porte ce qu'il a volé : casquette, chaussette, nœuds | la toile s'ouvre en deux le long de la baguette : tout le cerf-volant est une gueule | la baguette a cassé net, ses deux bouts se croisent au-dessus de lui, la toile pend |
| `grumble` | Big Grumble, mini-boss | 768 × 640, 14,4 × 12 | nuage d'orage vexé, une main sur son ventre qui gargouille, l'autre sur un éclair ; ses jambes sont deux éclairs | dents en éclair, un éclair dans chaque poing | vidé de sa pluie, et un arc-en-ciel lui sort de la tête |

Tailles non mesurées en jeu. Big Grumble reprend le nuage gris de l'image d'ambiance de la cité, qui a plu : le garder large et plat.

## Loopy (`png/personnages/loopy`, 512 × 640, `src/ciel_vivants.mjs`)

Une taupe aviatrice cramponnée à un avion en papier qui n'a pas quitté le sol : bouée, corde et piquet, au cas où. Taille conseillée : **5,6 × 7 studs**
(non mesurée en jeu). `tete` : `[96, 72, 320, 320]`.

## Zaza et Rocky, personnages des zones hautes (`png/personnages/`, 512 × 640, `src/personnages2.mjs`)

Même méthode que Sket : sol au bas de l'image, personnage centré. Une image chacun, plus deux pour le tic de Rocky. `tete` (manifeste) est le cadre de leur tête,
`[gauche, haut, largeur, hauteur]` en pixels, pour le portrait du dialogue (`faces` de `Cast.luau`).

| Nom | Zone | Studs conseillés | `tete` | Ce qu'on voit |
|---|---|---|---|---|
| `zaza` | Haunted Fair | 6,4 × 8 | `[106, 88, 300, 300]` | fantôme vert d'eau qui flotte, turban violet à rubis et plume, créoles, trois colliers, bracelets jusqu'au coude, une bague par doigt ; sa boule de cristal est fêlée et rafistolée au ruban adhésif |
| `rocky` | Dino Hill | 4 × 5 | `[102, 30, 324, 324]` | dinosaure olive voûté sur une canne en os plus grande que lui, gilet de laine, charentaises, lunettes en hublots (un œil énorme, l'autre minuscule), dentier trop grand et de travers, crête de plaques dont une ébréchée |

Deux images de plus pour le tic de Rocky (`src/tics.mjs`, `CharacterTics`) : `rocky_bouche` (lui sans son dentier, même cadrage, 0 px d'écart ailleurs qu'à la
bouche) et `rocky_dentier` (272 × 128, le dentier seul, à la même échelle ; sa place dans l'image de Rocky est centrée en x = 264, y = 319).
La carte de Zaza n'est pas une image : le jeu pose un dessin de page sur un carton blanc.

Rocky est **dessiné en grand** dans son image : c'est sa taille en studs qui le rend minuscule, et son portrait reste net.
Zaza flotte : son ourlet ne touche pas le sol. En jeu (`Cast`) : 8 × 10 studs pour elle, 4,4 × 5,5 pour lui.

## Captain Bob (`png/personnages/`, 512 × 640, `src/abysses_vivants.mjs`)

Un canard en plastique minuscule sous un chapeau de pirate immense, dans sa baignoire. Taille conseillée : **5,6 × 7 studs** (non mesurée en jeu). `tete` : `[131, 243, 250, 250]`, le même pour les deux.

| Nom | Quand | Ce qu'on voit |
|---|---|---|
| `bob` | par défaut | vexé, cache-œil, une brosse à dents en guise de sabre ; la baignoire est à sec, la bonde pend au bout de sa chaîne |
| `bob_flotte` | sa dernière quête rendue | ravi, les ailes ouvertes, le chapeau soulevé ; une flaque sous sa baignoire |

## Smudge, le vendeur de la ruelle (`png/personnages/`, 512 × 640, `src/explorer.mjs`)

Une grosse tache d'encre noire qui goutte, chapeau mou et imperméable beige (`docs/design/explorer.md`). Taille conseillée : **6,4 × 8 studs** (non mesurée en jeu).

| Nom | Quand | Ce qu'on voit |
|---|---|---|
| `smudge` | par défaut | mains au fond des poches, le manteau bâille entre les trois trombones jaunes qui le tiennent |
| `smudge_ouvert` | bouton « Show me » | il écarte les deux pans : calque, pochoir, panneau et moustache pendent dans la doublure rouge ; les trombones restent au bord du pan |

- Chapeau, visage, souliers et flaque sont dessinés au même endroit dans les deux images : on passe de l'une à l'autre sans rien recaler.
- `tete` : `[96, 40, 330, 330]`, le même pour les deux.
- La marchandise de la doublure est faite des vrais dessins des objets, réduits (`etalage`) : retoucher un objet la retouche aussi.
- Comparaison à nos autres dessins : `node assets/art/maquettes/explorer.mjs` écrit `planche.png` et `planche_petit.png` dans `retours-3/images/`
  du dossier des briefs. Piste écartée : un Smudge long et étroit qui n'ouvre qu'un pan, ses objets étaient trop petits pour se lire.

## Butin (`png/butin/`, 128 × 128, `src/butin.mjs`)

Ce que lâche un monstre vaincu. Même recette que les signes : une forme, un gros contour, un bord blanc, lisible à 24 px.

| Nom | Ce qu'on voit |
|---|---|
| `jeton_piece` | jeton d'or, une étoile frappée au milieu |
| `goutte_encre` | goutte aux trois peintures du jeu (rouge, jaune, bleu) : ne se confond pas avec `signe_bleu`, la goutte bleue |
| `mini_boulette` | boule de papier à facettes, deux yeux au fond d'un pli |
| `trombone` (`src/explorer.mjs`) | trombone jaune cerné d'encre, 2 studs : caché dans la carte, et monnaie de Smudge dans l'interface |

## Bulle de quête (`png/interface/`)

| Nom | Image | Usage |
|---|---|---|
| `bulle_fond` | 256 × 256 | fond vide, **étirable en 9 tranches** : centre `[64, 64, 192, 192]` (`tranche` dans le manifeste). Le milieu de chaque bord est droit, les coins portent l'irrégularité. Zone utile : à 28 px des bords |
| `bulle_queue` | 112 × 80 | pointe à coller sous la bulle, à la même échelle : le haut de l'image de la pointe se pose 22 px au-dessus du bas de l'image de la bulle (elle recouvre le bord) |
| `case_vide`, `case_cochee` | 128 × 128 | même cadrage ; la coche verte déborde en haut à droite |

Le jeu pose dans la bulle le `_trait` du dessin demandé et autant de cases qu'il faut (exemples dans la planche).

## Interface peinte (`png/interface/`, `src/hud.mjs`)

La jauge d'encre est une traînée de pinceau à colorier. Ses images ont toutes le même cadrage (880 × 180, affichées en 440 × 90 unités) et
s'empilent sans calcul. Les images **blanches** sont teintées par le jeu (`ImageColor3`) : le blanc prend la couleur de l'encre, le gris
son ombre, l'encre noire reste noire.

| Nom | Image | Usage |
|---|---|---|
| `jauge_papier` | 880 × 180 | la traînée vide : papier de cahier et son ombre, jamais teintée |
| `jauge_crayon` | 880 × 180 | contour et hachures au crayon, blancs : à teindre |
| `jauge_peinture` | 880 × 180 | la traînée peinte, blanche et grise : à teindre, découpée par un cadre qui s'élargit avec l'encre |
| `jauge_reflets` | 880 × 180 | reflets blancs, par-dessus la peinture, découpés avec elle |
| `jauge_bout` | 320 × 160 | bout effiloché de la peinture, blanc : posé sur la coupe (son quart gauche la recouvre), haut comme la traînée à cet endroit |
| `jauge_coulures` | 880 × 260 | coulures et gouttes du réservoir plein, même coin haut gauche que la traînée, glissées dessous |
| `eclat` | 260 × 160 | éclat jaune ; le jeu écrit « FULL! » dessus |
| `piece` | 128 × 128 | pièce du compteur |
| `quetes` | 128 × 128 | bouton de l'onglet des quêtes |
| `scotch` | 160 × 64 | scotch blanc translucide, à teindre (jaune pâle sur l'album, jaune vif pour « CREW ») |
| `entoure` | 256 × 256 | rond au feutre autour du gribouillis choisi, blanc : à teindre en rouge |

`reperes.profil` (manifeste, `jauge_papier`) donne le haut et le bas de la traînée le long de x, en unités : `InkGauge` y ajuste le bout.
Aperçu de l'assemblage hors du jeu : `node assets/art/maquettes/apercu_jauge.mjs`.

## Signes de la collection (`png/interface/`, 128 × 128, `src/signes.mjs`)

| Nom | Usage |
|---|---|
| `signe_rouge`, `signe_bleu`, `signe_jaune` | flamme, goutte, éclair : la couleur où court un gribouillis, lisible sans voir les couleurs |
| `signe_tous` | tache des trois couleurs : les violets, qui vont partout |
| `etoile`, `etoile_vide` | étoile gagnée, étoile à gagner, même cadrage |
| `carnet` | bouton qui ouvre le carnet |
| `pinceau` | plus utilisé (#68 : le pinceau n'est plus un objet d'inventaire) ; `import.mjs` ne le donne pas au jeu |

Lisibles jusqu'à 20 px : une seule forme, un gros contour.

## Dessins de page (`png/page/`)

Chaque dessin existe en `_trait` et `_rempli`. La couleur est celle du crayon du contour.

| Nom | Image | Studs conseillés | Couleur | Effet |
|---|---|---|---|---|
| `crane` (crâne à crête) | 384 × 384 | 6 × 6 | rouge | |
| `bombe` (bombe de peinture vivante) | 384 × 384 | 6 × 6 | jaune | pluie de peinture autour |
| `oeil` (œil volant) | 384 × 384 | 6 × 6 | bleu | |
| `banane` (banane punk) | 384 × 384 | 6 × 6 | jaune | |
| `skate` | 512 × 512 | 8 × 8 | rouge | |
| `boombox` | 512 × 512 | 8 × 8 | bleu | la troupe accélère |
| `rat` (rat punk) | 512 × 512 | 8 × 8 | rouge | |
| `requin` | 512 × 512 | 8 × 8 | bleu | |
| `truck` (monster truck) | 512 × 512 | 8 × 8 | jaune | |
| `chat` (chat de gouttière) | 512 × 512 | 8 × 8 | jaune | |

Toutes ces images sont à 64 pixels par stud : le trait de crayon a donc la même épaisseur d'un dessin à l'autre.

**Dessins des nouvelles zones** (`src/dessins3.mjs`, `lieu` dans le manifeste) : 4 rouges, 5 bleus, 4 jaunes. Petits : 384 × 384,
6 × 6 studs ; moyens : 512 × 512, 8 × 8 studs. Le jeu les trace sur les pages de leur zone (`kinds` de `Fields`), mêlés à deux ou
trois dessins de la ville.

| Zone | Nom | Taille | Couleur | Ce qu'on voit |
|---|---|---|---|---|
| The Docks | `ancre` | petit | rouge | ancre à œil unique, un cœur tatoué ; ses deux bras font un sourire plein de dents |
| The Docks | `bouteille` | petit | bleu | bouteille à la mer penchée sur sa vague ; la lettre roulée dedans s'ennuie ferme |
| The Docks | `mouette` | petit | jaune | mouette en ciré jaune et loup de bandit, une frite au bec, le cornet sous l'aile |
| The Docks | `poulpe` | moyen | rouge | poulpe à bonnet de marin qui gonfle le biceps, une ancre tatouée dessus |
| Haunted Fair | `fantome` | petit | bleu | drap bleu pâle aux deux trous de travers, une pièce cousue, des baskets qui dépassent |
| Haunted Fair | `popcorn` | petit | rouge | cornet rayé qui hurle, les yeux exorbités, le pop-corn qui gicle |
| Haunted Fair | `ticket` | petit | jaune | ticket à pattes, de travers, la gueule pleine de dents |
| Haunted Fair | `train` | moyen | bleu | wagon à dents sur son rail, un fantôme passager les bras en l'air |
| Dino Hill | `oeuf` | petit | jaune | œuf tacheté fêlé : deux yeux dans la fente, deux pattes et une queue ont déjà percé |
| Dino Hill | `os` | petit | rouge | os à moelle, un reste de viande grognon, un pansement, une dent plantée dedans |
| Dino Hill | `silex` | petit | bleu | hache de pierre taillée ficelée à son manche, de mauvaise humeur, deux étincelles |
| Dino Hill | `ptero` | moyen | jaune | ptérodactyle au bec plus long que lui, crête, écharpe rouge au vent |
| Dino Hill | `mammouth` | moyen | bleu | mammouth à crête rose, anneau dans la trompe, bracelet clouté, le poil qui pend |
| The Deep End | `huitre` | petit | rouge | huître avare, une dent en or, sa perle serrée à deux mains |
| The Deep End | `meduse` | petit | bleu | méduse à casque rouge, paupières tombantes ; ni crête ni éclair, pour ne pas la prendre pour Méduz |
| The Deep End | `diodon` | petit | jaune | poisson-ballon qui retient sa colère, joues pleines, lunettes noires, nageoires bleues |
| The Deep End | `scaphandre` | moyen | jaune | vieux casque de cuivre, un poisson rouge à la barre derrière le hublot |
| The Deep End | `sousmarin` | moyen | rouge | sous-marin en boîte de conserve, couvercle roulé, dents, périscope qui louche |
| Cité du ciel | `cerfvolant` | moyen | jaune | delta souriant qui tient sa propre laisse ; **ni losange, ni dents** : Kite Bully est sur la même page |
| Cité du ciel | `montgolfiere` | moyen | rouge | elle vient de voir son passager : un hérisson |
| Cité du ciel | `avionpapier` | petit | bleu | avion en papier au nez plié en deux, un pansement, ravi |
| Cité du ciel | `oiseau` | petit | bleu | les ailes derrière la tête, c'est l'hélice de sa casquette qui vole |
| Cité du ciel | `soucoupe` | petit | rouge | elle a traversé l'espace pour un beignet |

`controle_recouvre.mjs` : **0 px** à découvert pour les vingt-trois (règles de construction en tête de `dessins3.mjs`). Ceux de The Deep End sont dans
`src/abysses_vivants.mjs`, ceux de la cité du ciel dans `src/ciel_dessins.mjs`.

## Grands dessins (1024 × 512, 36 × 18 studs conseillés)

Chacun : `<nom>_trait`, `<nom>_rempli` et `<nom>_zone_01` à `_10`, dans `png/<nom>/`.

**Le dragon endormi** (`dragon`)

| Zone | Partie | Couleur | | Zone | Partie | Couleur |
|---|---|---|---|---|---|---|
| 01 | tête | rouge | | 06 | queue (base) | bleu |
| 02 | cou | jaune | | 07 | queue (bout) | jaune |
| 03 | poitrail | bleu | | 08 | patte avant | rouge |
| 04 | croupe | rouge | | 09 | patte arrière | jaune |
| 05 | aile | jaune | | 10 | tas de bombes de peinture | bleu |

**Le Roi Rat sur son trône de pneus** (`roirat`) : un sceptre-ventouse dans une main, une part de pizza dans l'autre.

| Zone | Partie | Couleur | Studs | | Zone | Partie | Couleur | Studs |
|---|---|---|---|---|---|---|---|---|
| 01 | couronne | jaune | 7,0 × 5,1 | | 06 | bras à la pizza | rouge | 10,3 × 8,1 |
| 02 | tête | rouge | 11,8 × 7,5 | | 07 | cape | jaune | 14,1 × 9,4 |
| 03 | grand pneu du dossier | bleu | 13,9 × 10,3 | | 08 | jambes | rouge | 9,9 × 5,1 |
| 04 | ventre | bleu | 9,2 × 6,7 | | 09 | siège de pneus | bleu | 22,7 × 8,6 |
| 05 | bras au sceptre | rouge | 8,2 × 15,3 | | 10 | queue | jaune | 5,9 × 6,8 |

**Le Gorille DJ derrière ses platines** (`gorille`)

| Zone | Partie | Couleur | Studs | | Zone | Partie | Couleur | Studs |
|---|---|---|---|---|---|---|---|---|
| 01 | tête | rouge | 6,3 × 6,9 | | 06 | platine gauche | jaune | 8,5 × 5,1 |
| 02 | casque audio | jaune | 10,0 × 6,8 | | 07 | platine droite | jaune | 8,7 × 5,0 |
| 03 | torse | bleu | 10,7 × 4,6 | | 08 | table de mixage | rouge | 23,1 × 7,7 |
| 04 | bras levé | rouge | 7,5 × 8,4 | | 09 | enceinte gauche | bleu | 7,5 × 16,0 |
| 05 | bras au disque | rouge | 6,3 × 7,5 | | 10 | enceinte droite | bleu | 7,5 × 16,2 |

**Le tyrannosaure en skate** (`tyranno`, `src/grands2.mjs`), pour la Grande Prairie de Dino Hill : cabré sur les roues arrière,
gueule grande ouverte, la langue au vent, ses petits bras ne servent à rien.

| Zone | Partie | Couleur | Studs | | Zone | Partie | Couleur | Studs |
|---|---|---|---|---|---|---|---|---|
| 01 | tête | rouge | 10,8 × 5,6 | | 06 | petits bras | rouge | 4,2 × 4,5 |
| 02 | mâchoire | jaune | 9,4 × 5,2 | | 07 | jambe avant | rouge | 10,2 × 6,4 |
| 03 | casque | bleu | 6,2 × 5,2 | | 08 | jambe arrière | bleu | 5,3 × 6,0 |
| 04 | cou | bleu | 5,6 × 5,6 | | 09 | queue | rouge | 9,1 × 9,5 |
| 05 | corps | jaune | 11,4 × 9,6 | | 10 | skate | jaune | 22,6 × 5,7 |

Il suit les règles ci-dessous (`controle.mjs tyranno` : 0 trou, 0 chevauchement, 13 paires voisines, aucune de même couleur ;
`controle_recouvre.mjs tyranno` : 0 px). Le jeu ne le propose que sur la Grande Prairie (`bigs` et `star` de `Fields`). Son moment (`BigMoves`) :
il pousse, glisse et rugit. Ses zones étant découpées au pixel près, une gueule qui s'ouvre laisse voir le ciel : une copie de la
mâchoire, réduite à une ombre d'encre, comble le vide derrière la tête.

**Le léviathan** (`leviathan`, `src/abysses.mjs`), pour le récif de The Deep End : un serpent de mer qui a peur de l'eau. Masque, tuba, bouée
canard, brassards, et les dents qui claquent.

| Zone | Partie | Couleur | Studs | | Zone | Partie | Couleur | Studs |
|---|---|---|---|---|---|---|---|---|
| 01 | tête | rouge | 10,1 × 6,7 | | 06 | boucle 1 | rouge | 9,0 × 9,8 |
| 02 | crête | jaune | 8,3 × 6,6 | | 07 | boucle 2 | jaune | 6,4 × 6,3 |
| 03 | masque et tuba | bleu | 11,4 × 7,8 | | 08 | brassards | rouge | 10,5 × 5,2 |
| 04 | cou | bleu | 15,3 × 10,6 | | 09 | queue | rouge | 5,6 × 11,1 |
| 05 | bouée canard | jaune | 13,7 × 5,1 | | 10 | éclaboussures | bleu | 32,0 × 5,1 |

`controle.mjs leviathan` : 0 trou, 0 chevauchement, 0 écart de couleur, 14 paires voisines, aucune de même couleur ; `controle_recouvre.mjs leviathan` : 0 px.
Le tuba et la main gauche sont tous deux bleus : la main reste loin du tuba, comme la pointe de la boucle reste loin du brassard rouge.

**Le dragon-cerf-volant** (`dragonvolant`, `src/ciel_dessins.mjs`), pour la page des cerfs-volants de la cité du ciel : un long corps de toile tendu sur des
baguettes, et le vertige. Une patte sur un œil, l'autre cramponnée à un nuage que cela amuse beaucoup.

| Zone | Partie | Couleur | Studs | | Zone | Partie | Couleur | Studs |
|---|---|---|---|---|---|---|---|---|
| 01 | tête | rouge | 7,7 × 10,5 | | 06 | toile 3 | jaune | 8,5 × 6,0 |
| 02 | crinière | bleu | 12,9 × 10,5 | | 07 | toile 4 | rouge | 6,9 × 7,6 |
| 03 | poitrine et bras | jaune | 17,3 × 15,0 | | 08 | queue | bleu | 4,8 × 12,3 |
| 04 | toile 1 | rouge | 8,8 × 12,4 | | 09 | aile | jaune | 7,5 × 5,1 |
| 05 | toile 2 | bleu | 10,0 × 8,9 | | 10 | nuage | bleu | 9,5 × 5,1 |

`controle.mjs dragonvolant` : 0 trou, 0 chevauchement, 0 écart de couleur, 12 paires voisines, aucune de même couleur ; `controle_recouvre.mjs dragonvolant` :
0 px. Le jeu ne le propose que sur la page des cerfs-volants (`bigs` et `star` de `Sky.PAGES`).

Règles du Roi Rat, du Gorille DJ, du tyrannosaure, du léviathan et du dragon-cerf-volant :

- **Aucune zone sous 4 × 4 studs** (tailles ci-dessus : boîte des pixels de la zone, mesurée par `controle.mjs`).
- **Deux zones qui se touchent n'ont jamais la même couleur** (vérifié par `controle.mjs` : contours à moins de 3 px).
  Répartition : 4 rouges, 3 bleues, 3 jaunes (dragon-cerf-volant : 3, 4, 3).
- **Découpe exacte** (`exact: true` dans `dessin`, `style.mjs`) : chaque zone est découpée dans le rempli par un masque sans
  bord adouci, chaque pixel revenant à une seule zone. Empilées, les 10 zones redonnent le rempli au pixel près : 0 trou,
  0 chevauchement, 0 écart de couleur.

Le dragon, lui, garde sa découpe d'origine. Mesuré par le même contrôle : 52 px de trous, 2 407 px de chevauchement
(1,1 %), trois zones sous 4 × 4 studs (06 : 4,0 × 4,0 ; 07 : 3,9 × 10,6 ; 08 : 5,6 × 3,4) et deux zones bleues qui se
touchent (03 et 10). Le corriger change ses images, donc leurs identifiants Roblox : `controle.mjs` sans argument
rend donc le code 1 tant que le dragon n'est pas repris.

## Décor à colorier (`png/decor/`)

`_trait` est la silhouette de papier blanc, opaque, cernée au crayon. `_rempli` est la version en couleur, au même cadrage.
Le pied du décor est au bas de l'image.

| Nom | Image | Studs conseillés |
|---|---|---|
| `rampe` (rampe de skate) | 1024 × 640 | 24 × 15 |
| `bus` (carcasse de bus tagué) | 1024 × 620 | 28 × 17 |
| `pont` (pont en ferraille) | 1024 × 600 | 24 × 14 |
| `distributeur` (distributeur de boulettes) | 640 × 800 | 8 × 10 |
| `vanne` (vanne géante du quai, `src/lieux.mjs`) | 1024 × 720 | 32 × 22,5 (50 × 35 en jeu) |
| `silo` | 1024 × 1024 | 40 × 40 |
| `fresque` (la fresque de Mamie Bombe, à poser sur le silo) | 1024 × 1024 | 40 × 40 |
| `panier` (panier de basket monstrueux) | 800 × 640 | 20 × 16 |
| `camion` (camion à pizzas) | 1024 × 640 | 28 × 17,5 |
| `enceintes` (mur d'enceintes de fête sauvage) | 1024 × 640 | 28 × 17,5 |
| `chateau` (château d'eau à tête) | 672 × 1024 | 21 × 32 |

Le distributeur ne porte ni mot ni chiffre : le jeu les écrit. `reperes` (manifeste, en pixels de l'image) donne le
`panneau` blanc des chances (`[165, 476, 189, 121]`) et le centre des 12 `pastilles` du compteur garanti (y = 413, de
x = 160 à x = 480, rayon 10).

**Lieux des lots 4 et 5** (`src/lieux.mjs`). Le panier, le camion, les enceintes et le château d'eau sont en jeu (#46) ; tailles en
studs **non mesurées en jeu** pour le silo et la fresque ; la vanne fait 50 studs de large, pour se voir de la page. Leur `_rempli` porte sous la couleur
la même ombre de papier que le `_trait` (option `ombre` de `dessin`) : empilé, il recouvre tout le trait, ombre comprise.

- **`vanne`** : porte d'écluse bleue entre deux piliers, gros volant rouge, une fuite d'encre que deux pansements ne
  retiennent pas. Ni mot ni chiffre. `reperes` donne le centre des 14 `cases` vides que le jeu remplit, une par gribouillis (deux rangées de
  sept : y = 455 et y = 565, x = 296 + 72 × rang, `rayonCase` 29) et le `volant` (centre `[512, 206]`, rayon 136) pour le faire tourner.
- **`silo`** : gris, toit rouge, échelle et tuyau, avec les repères à la craie et les trois essais de couleur de Mamie.
- **`fresque_trait`, `fresque_rempli`** : au cadrage exact du silo, fond transparent, à poser par-dessus `silo_rempli`
  (`pour` dans le manifeste). Un pavillon de pirate à sa façon : sa propre tête couronnée, langue tirée, sur deux bombes
  de peinture croisées, dans un panneau bleu à rayons qui coule par le bas. Le trait est son esquisse au crayon rouge.
- **Quatre grands décors**, un gag chacun, et une idée d'usage une fois colorié (`idee` dans le manifeste). L'usage retenu est dans
  [monde.md](../../docs/design/monde.md) :

| Nom | Le gag | Idée d'origine |
|---|---|---|
| `panier` | le panneau est une tête à cornes, le cercle sa lèvre : il a gobé le ballon, coincé entre ses dents | cible : y envoyer une boulette ou y sauter donne un bonus d'encre |
| `camion` | une part géante plantée dans le toit, dont le fromage dégouline sur le guichet | comptoir : échanger des pièces contre une part qui accélère la troupe un moment |
| `enceintes` | l'enceinte du milieu hurle, tweeters plissés, langue dehors | zone de fête : la troupe peint plus vite tant que le joueur reste à portée du son |
| `chateau` | quelqu'un lui a dessiné une tête de travers, qui tire la langue | réserve : remplit d'un coup les pots du joueur, une fois par page |

## Petits décors d'ambiance (`png/ambiance/`)

En couleur, un seul état, pied au bas de l'image, à 64 pixels par stud comme les dessins de page (`src/ambiance.mjs`).

| Nom | Image | Studs conseillés | Ce qu'on voit |
|---|---|---|---|
| `poubelle` | 256 × 320 | 4 × 5 | le couvercle se soulève, deux yeux dans le noir, elle tire la langue |
| `pneus` | 320 × 320 | 5 × 5 | trois pneus de travers, une pâquerette a poussé au milieu |
| `cone` | 224 × 288 | 3,5 × 4,5 | cône de chantier croqué sur le côté, des miettes orange |
| `lampadaire` | 288 × 640 | 4,5 × 10 | plié en S, la tête qui regarde par terre |
| `botte` | 256 × 320 | 4 × 5 | botte en caoutchouc rapiécée, une fleur dedans |
| `canape` | 512 × 320 | 8 × 5 | un coussin affaissé, un ressort qui sort, la bourre qui s'échappe |
| `borne` | 336 × 320 | 5,25 × 5 | borne d'incendie dont le jet part de travers et fait une flaque |
| `caddie` | 448 × 320 | 7 × 5 | couché sur le flanc, une roue qui tourne encore, une boîte de conserve |

## Page de cahier (`png/page/carnet_*`)

| Nom | Image | Usage |
|---|---|---|
| `carnet_fond` | 1024 × 1024, opaque | papier uni, se répète sans raccord dans les deux sens, 16 × 16 studs par répétition |
| `carnet_fond_lignes` | 1024 × 1024, opaque | le même avec les lignes du cahier, une par stud. Aucune ligne verticale : ce n'est pas un quadrillage |
| `carnet_spirale` | 1024 × 256 | 8 anneaux, se répète en largeur. Le bord haut de la page passe à y = 112 px (0,4375 de la hauteur) |
| `carnet_anneau` | 128 × 256 | un anneau seul, même repère |
| `carnet_griffonnages` | 1024 × 1024 | 16 griffonnages au stylo, un par case de 256 px, à poser sur le fond en transparence (0,3 à 0,5) |

## Lieux du monde ouvert (#73, #76)

Les quatre zones de la carte (ville, docks, fête hantée, préhistoire), l'atelier du joueur, la porte de zone, les lance-pierres
et les chaussures. Sources : `src/atelier.mjs`, `porte.mjs`, `ville.mjs`, `fete.mjs`, `prehistoire.mjs`, `docks.mjs`,
`objets.mjs`, outils communs dans `monde_kit.mjs`. **À regarder d'abord : `vues/`**, une planche par famille
(`planche_<famille>.png`, chaque lieu assemblé comme le jeu le fera, puis pièce par pièce) et une vue d'ambiance par zone
(`ambiance_<zone>.png`, 1600 × 900, avec sa palette). Montage dans `src/vues.mjs`, qui sert aussi de mode d'emploi.

Le décor se construit en boîtes et cylindres bordés d'un trait, sur lesquels on colle ces images. Leur `usage` (manifeste) dit comment :

| `usage` | Ce que c'est | Comment la poser |
|---|---|---|
| `silhouette` | carte dressée, fond transparent, pied au bas de l'image | debout, ancrée par le milieu de son bord bas |
| `calque` | dessin transparent sans fond | collé sur une face **déjà colorée** ; `repete` dit s'il se répète |
| `face` | image qui couvre toute la face d'une boîte | une par face (conteneur, caisse) |
| `sol` | à plat par terre | disque, flèche, passage piéton |
| `objet` | article de boutique | étagère et fiche |

**Paires teinte / fixe** (`version` `teinte` et `fixe`, même cadrage, ordre dans `pile`) : l'image « teinte » est blanche et prend
la couleur donnée par `Color3` (une multiplication : le trait d'encre reste noir, l'ombre suit la teinte) ; l'image « fixe »
garde ses couleurs. On empile les deux. La découpe est exacte : aucun pixel n'appartient aux deux (`controle_monde.mjs` :
0 px commun, 0 px de fente sur les cinq paires). Une seule paire sert donc toutes les couleurs. Les six couleurs d'atelier, dans
l'ordre du rang (`COULEURS`, `monde_kit.mjs`) : rouge `#ff3355`, orange `#ff8a1f`, jaune `#ffd60a`, vert `#4be04b`, bleu
`#1f8fff`, violet `#8f5bff`.

**Aucun mot n'est dessiné.** Enseignes, plaque du nom et pancartes sont vierges : le jeu écrit dedans, dans la boîte donnée
par `reperes` (`texte`, `textes`, `plaque`). Seuls les chiffres des portes sont des images.

### Atelier du joueur (`png/atelier/`)

Un petit garage d'artiste noyé sous un seau de peinture renversé : la peinture, le rideau, le cadre et le fanion prennent la
couleur du joueur. Six côte à côte (un tous les 30 studs) font un arc-en-ciel.

| Nom | Image | Studs | Usage |
|---|---|---|---|
| `facade_teinte`, `facade_fixe` | 1024 × 1004 | 24 × 23,5 | la paire. `reperes.panneau` : l'ouverture où se pose le panneau d'équipe, 7 × 4 cases de `casePx` ; `reperes.plaque` : la place de la plaque |
| `cuve` | 512 × 520 | 11 × 11,2 (6,5 de large devant un atelier) | la grosse cuve de l'atelier actuel : regard en coin, sourcils froncés, sourire de travers |
| `plaque_nom` | 512 × 128 | étirable (`tranche`) | bout de carton scotché, vierge |
| `case_vide`, `case_prise`, `case_verrou` | 256 × 256 | 2,2 | à soi et libre ; le fond sous un gribouillis (qui déborde de 12 %) ; à débloquer, au crayon gris |
| `monde/disque_teinte`, `disque_fixe` | 512 × 512 | 8 | **le code unique de ce qui s'utilise** : disque blanc, cercle de couleur |
| `monde/fleche_sol` | 256 × 256 | 3 | blanche, à teinter : mène aux ateliers libres |

### Porte de zone (`png/porte/`)

| Nom | Image | Studs | Usage |
|---|---|---|---|
| `arche_teinte`, `arche_fixe` | 940 × 1024 | 20,2 × 22 | l'arche prend la couleur de la zone ; sa clef de voûte regarde qui arrive |
| `vitre` | 940 × 1024 | même cadrage | hachures au crayon sur un voile bleu, transparente : se pose derrière l'arche, se retire quand la porte s'ouvre |
| `chiffre_0` à `chiffre_9` | 320 × 512 | 5,4 × 8,7 | blancs, à teinter ; centrés sur `reperes.chiffre.centre`, hauts de `hauteurPx`, espacés de 0,84 fois leur largeur |

Lisibilité, mesurée sur la planche (le chiffre réduit à l'échelle de l'écran, pas en jeu) : à 150 studs, 44 px de haut sur un
écran de 1080 px, 30 px sur un Galaxy A06 ; un et deux chiffres se lisent aux deux tailles.

### Ville (`png/ville/`)

Un immeuble est **une boîte de couleur** : un calque de rez-de-chaussée par colonne, un calque d'étage répété, un toit dressé au
bord. Une colonne fait 12,5 studs de large, un étage 10 de haut. Les dessins des calques ne touchent pas les bords : ils se
répètent sans raccord (0 px sur les bords, `controle_monde.mjs`).

| Nom | Image | Studs | Ce qu'on voit |
|---|---|---|---|
| `etage_a` à `etage_d` | 640 × 512 | 12,5 × 10 | volets verts et jardinière ; verrière et climatiseur qui goutte ; arches sur un balcon, deux yeux dans le noir ; petites fenêtres et linge qui sèche |
| `rdc_a` à `rdc_d` | 640 × 512 | 12,5 × 10 | le café ; le garage au rideau à moitié levé ; l'épicerie ; l'entrée d'immeuble |
| `toit_a`, `toit_b` | 640 × 280 | 12,5 × 5,5 | cheminée, antenne et chat ; château d'eau de toit et verrière |
| `reverbere`, `arbre`, `banc`, `arret_bus` | | 5 × 12 ; 10 × 12,5 ; 7 × 4,2 ; 15 × 12 | mobilier de rue |
| `panneau_rue` | 512 × 752 | 6,5 × 9,5 | deux pancartes vierges (`reperes.textes`) |
| `passage_pieton` | 512 × 512 | 8 × 8 | trois bandes, se répète en largeur |
| `artshop_devanture` | 1024 × 410 | 25 × 10 | calque de rez-de-chaussée large de deux colonnes |
| `artshop_enseigne` | 1024 × 684 | 16 × 10,7 | palette géante et pinceau qui goutte, banderole vierge (`reperes.texte`) |
| `kiosque` | 800 × 920 | 12 × 13,8 | le kiosque aux boulettes, coiffé d'une boulette géante |

### Fête hantée (`png/fete/`)

| Nom | Image | Studs | Usage |
|---|---|---|---|
| `roue` | 1024 × 1024 | 59 | **tourne** autour de `reperes.centre` ; `reperes.nacelles` : ses huit points d'accroche |
| `roue_support` | 724 × 680 | 41,7 × 39,2 | même échelle que la roue ; son centre se pose sur `reperes.axe` |
| `nacelle` | 300 × 350 | 6,4 × 7,5 | huit par roue, accrochées par `reperes.accroche`, toujours droites |
| `chapiteau` | 1024 × 780 | 50 × 38 | |
| `stand_boites`, `stand_canards`, `stand_barbe` | 640 × 640 | 10 | chamboule-tout, pêche aux canards, barbe à papa |
| `guirlande` | 1024 × 196 | 24 × 4,6 | se répète en largeur : le fil arrive à la même hauteur des deux côtés |
| `arbre_mort`, `lune` | | 12 × 14,2 ; 20 × 20,6 | la lune pend à ses ficelles depuis le haut de l'image |
| `prizebooth_devanture` | 1024 × 880 | 26 × 22,3 | porte **percée** (`reperes.porte`, transparente : on voit dedans), enseigne vierge (`reperes.texte`) |

### Préhistoire (`png/prehistoire/`) et docks (`png/docks/`)

| Nom | Image | Studs | Ce qu'on voit |
|---|---|---|---|
| `volcan` | 1024 × 800 | 90 × 70 | repère géant : il tire une langue de lave |
| `squelette` | 1024 × 640 | 40 × 25 | un grand carnassier debout, d'un seul tenant |
| `fougere`, `palmier`, `nid`, `rocher` | | 14 ; 16 × 18,5 ; 12 × 9,2 ; 10 × 7,5 | |
| `fossilshop_devanture` | 1024 × 880 | 26 × 22,3 | hutte de pierre, porte percée encadrée d'os, enseigne en os vierge |
| `grue` | 1024 × 1024 | 70 | repère géant : portique jaune, cabine rouge aux yeux clos : elle dort |
| `conteneur_teinte`, `_fixe` ; `conteneur_bout_teinte`, `_fixe` | 1024 × 410 ; 410 × 410 | 20 × 8 ; 8 × 8 | flanc et bout : une paire pour toutes les couleurs |
| `bateau`, `bouee`, `bitte` | | 44 × 28,4 ; 7 × 10 ; 5 × 4,6 | |
| `caisse` | 512 × 512 | 5 | une face de planches, pour les six faces d'une boîte |

### The Deep End (`png/abysses/`, `src/abysses.mjs`)

| Nom | Image | Studs | Ce qu'on voit |
|---|---|---|---|
| `baleine_repos`, `_louche`, `_gonfle`, `_tchoum` | 1024 × 576 | 110 × 62 | repère géant, Moby Sick : malade ; elle louche sur son nez ; elle retient tout, joues en ballons ; elle éternue |
| `dent` | 256 × 256 | 4 × 4 | molaire ébréchée dans sa gencive, à aligner au bord de la langue |
| `algue`, `corail` | 640 × 660 | 14 × 14,4 | une tignasse à barrette, deux yeux entre les mèches ; une main en branches qui fait le signe rock |
| `bouchon` | 640 × 640 | 12 × 12 | la bonde de la mer, chaîne cassée, l'air de n'avoir rien fait |
| `ancre_geante` | 640 × 740 | 18 × 20,8 | plantée de travers, un œil blasé |
| `wreckshop_devanture` | 1024 × 880 | 26 × 22,3 | coque retournée, quille en l'air ; porte percée et enseigne vierge aux repères exacts du Fossil Shop |

- **Quatre visages, un seul corps** : seuls les yeux, les joues et le nez changent (et le souffle dans la gueule de `_tchoum`). On passe de l'un à l'autre
  sans que rien d'autre ne bouge ; `_gonfle` est le seul à déborder du contour. `reperes` : `gueule` (boîte), `oeilGauche`, `oeilDroit`, `nez`, `event`.
- Son bleu est celui de la palette : derrière elle, prévoir des parois plus foncées.
- Un bouchon dont le dessus est clair se lit comme un pot de fleurs ouvert : il a un dôme plein.
- Un éclat blanc sous le nez se lit comme une moustache : l'éternuement sort de la gueule, derrière les dents.
- `eclat` prend deux rayons (extérieur, intérieur), pas une largeur et une hauteur : pour un éclat ovale, `eclatOvale`.

### Le château du ciel (`png/chateau/`) et la cité (`png/cite/`) : `src/chateau.mjs`, `ciel_lieux.mjs`, `ciel_decor.mjs`

| Nom | Image | Studs | Usage |
|---|---|---|---|
| `marches_<salle>_<salle>_trait`, `_rempli` | 1024 × 896 | 28 × 12 par salle | deux murs par image (`reperes` : un rectangle par salle, à passer à `ImageRectOffset`) ; se répète trois fois sur les 84 studs d'une marche. Le trait est transparent, à poser sur du blanc ; le rempli est opaque et se dévoile de bas en haut |
| `visage` | 1024 × 568 | œil 10,6 × 10,5 ; joue 6 × 5,6 ; dents 54 × 4 | tous les morceaux des deux visages, à prendre par `reperes` : `oeil_ferme`, `oeil_ouvert`, `joue`, `dents_endormi`, `dents_eveille`. Ils sont dessinés pour le côté gauche : à droite, les retourner. `oeil_ferme` est blanc et se teinte de la couleur de la façade ; le reste, jamais |
| `bonnet`, `toit` (`_trait`, `_rempli`) | 768 × 592 ; 512 × 592 | 46 × 35,5 ; 18 × 20,8 | cartes dressées ; un seul toit pour les quatre tours, retourné une fois sur deux |
| `moulin`, `moulin_ailes` (`_trait`, `_rempli`) | 512 × 1024 ; 512 × 512 | 16 × 31,9 ; 22 × 22 | les ailes tournent autour du centre de leur image, posé sur `reperes.moyeu`, au milieu de la calotte. Pas plus grandes : elles balaieraient son visage |
| `phare`, `beffroi`, `beffroi_cloche` (idem) | 432 × 1024 ; 208 × 208 | 16,4 × 38,9 ; 7,9 × 7,9 | la cloche pend par le haut à `reperes.cloche` du beffroi, pour balancer ; `reperes.lampe` du phare : d'où part le faisceau |
| `maison_a`, `_b`, `_c` (idem) | 384 × 512 | 9 × 12 | les vingt-six petites maisons ; en retourner une sur deux |
| `meuble_or`, `_etal`, `_lit`, `_longuevue` (idem) | 512 de large ; 352 | 14 × 7,4 ; 14 × 9,4 ; 14 × 7,6 ; 9 × 9 | contre un mur de côté ; bas ou ajourés, on voit qui passe derrière |
| `haricot_plant`, `haricot_feuille` (idem) | 256 × 304 ; 256 × 144 | 5 × 5,9 ; 7 × 3,9 | la plante avant sa première poussée ; la feuille s'attache à la tige par son bout gauche |
| `haricot_barricade` | 512 × 218 | 12 × 5,1 | une par côté du carré ; la pancarte du chiffre reste une pièce du jeu |
| `toboggan` | 512 × 512 | 11 × 11 | la rigole vue de dessus, se répète en longueur ; les chevrons descendent |
| `orage_guet`, `orage_tonne` | 768 × 500 | 31 × 20,2 | Big Grumble au-dessus de la route (`src/ciel_vivants.mjs`, mêmes formes que ses poses) ; la pluie est au jeu |
| `nuage_touffe_a`, `_b`, `nuage_panse` | 640 × 352 ; 768 × 370 | 22 × 12,1 ; 44 × 21,2 | bord des îles, puis ce qui pend dessous |
| `nuage_mer` | 768 × 768, opaque | 64 × 64 | se répète dans les deux sens, de dessus comme de dessous |

```bash
node assets/art/controle_raccord.mjs            # une image qui se répète a-t-elle une couture ? (champ `repete`)
node assets/art/maquettes/ciel_lieux.mjs        # planches, à côté des bâtiments de la ville
node assets/art/maquettes/ciel_montages.mjs     # les images posées sur les captures du jeu, à leur vraie place (caméra retrouvée : maquettes/camera.mjs)
```

- **Une image qui se répète a un tremblé qui se répète** : option `periodique` de `dessin` (`style.mjs`), et ce qui touche un bord est dessiné des deux côtés.
- **Un mur qui sert de fond se dessine ton sur ton** : cernés d'encre noire, les motifs passaient devant la troupe. Encre : la teinte, foncée de moitié (`nuances`).
- **Rien au milieu d'un nuage** : deux petits arcs s'y lisaient comme des yeux, et la même tête revenait partout. Pas d'encre noire non plus, un trait bleu pâle.
- **Un pot de peinture à anse sur le côté est une tasse** : l'anse passe devant, en ligne.
- **Une mer de nuages entiers est un pavage** : des contours fermés de même taille se comptent. Que des crêtes ouvertes, de quatre tailles, et rien d'autre.
- **Des dents larges sous une poutre sont des pots, puis des fanions** : il leur faut une gencive, et être étroites et courbes.
- **Des bosses fermées bout à bout sont un collier de perles** (toboggan) : un seul ruban festonné.
- **Juger une couleur sur un montage demande la lumière du jeu** : le ciel décale les verts vers le haut. Sans cette courbe (`maquettes/camera.mjs`), le Trésor paraissait orange alors qu'il
  était juste.

### Lance-pierres (`png/monde/`) et chaussures (`png/objets/`)

`lancepierre_support` et `lancepierre_elastique` ont le même cadrage (512 × 700, 8 × 11 studs) : on les empile, l'élastique
devant, et on l'étire seul en hauteur depuis les deux `reperes.fourches`. `baskets`, `patins`, `bottes_fusees` (512 px) : les trois
se distinguent à 64 px et en ombre (planche).

### Objets de Smudge (`png/objets/`, 512 × 512, `src/explorer.mjs`)

| Nom | Ce qu'on voit |
|---|---|
| `calque` | un monstre rose, pâle sous la feuille bleutée ; le coin soulevé montre l'original en couleur vive |
| `panneau` | panneau jaune dont la peinture rouge coule encore ; quelqu'un y a laissé sa main bleue. Pied au bas de l'image |
| `pochoir` | plaque verte, le même monstre **découpé à jour** (on voit le fond à travers), de la bombe violette autour |
| `moustache` | guidon brun collé par un bout de ruban adhésif, avec le bord blanc des autocollants : elle se porte sur des gueules noires |

La moustache sur chaque monstre en colère (`_attaque`), en pixels de son image de 512 : centre x, centre y, largeur de l'image de la moustache, rotation.
Calé sur la planche, **pas en jeu**. `gomme` 257, 262, 176, -5° ; `crabe` 249, 336, 190, 0° ; `clown` 268, 262, 220, 4° ; `crayosaure` 240, 176, 176, -6°
(au-dessus de la gueule : dessous, elle se lisait comme une barbe).

### Ciel (`png/ciel/`, 512 × 512, opaques)

La skybox du jour (`src/ciel.mjs`), pour `client/SkyView` : `jour_cote`, `jour_haut`, `jour_bas`. Un seul côté sert aux quatre : la
couleur ne dépend que de la hauteur au-dessus de l'horizon, les faces se raccordent donc sans couture.

La nuit de la fête : `nuit_cote`, `nuit_haut`, `nuit_bas`, indigo et étoilée. **Une première série, aux étoiles trop grosses, a été envoyée puis
abandonnée : ne pas reprendre** `72475911575303`, `84375748017106`, `92821589947851`. De même pour la première grue, aux yeux ouverts (`132380240204098`).

### Pièges rencontrés

- **Un trait d'encre disparaît sur la nuit** (le fil de la guirlande) : sur fond sombre, un élément fin se dessine comme une
  pièce claire cernée d'encre.
- **`version: 'zone'` est réservé aux grands dessins** (`import.mjs` et `controle.mjs` les prennent tous) : une paire à teinter
  porte `teinte` et `fixe`.
- **Un panneau de cases verrouillées pèse plus que les gribouillis** (28 cadenas gris sombre) : la case à débloquer est un
  fantôme au crayon sur papier, la case prise reste la plus colorée.
- **Rien de détaché** : la fumée du volcan et celle du bateau touchent leur cheminée, sinon la carte dressée a un morceau en l'air.
- **Un seau caché n'est pas un gag** : sur la première façade, la peinture recouvrait le seau ; il se pose par-dessus le toit, la
  peinture ne couvre que sa gueule.
- **Un trombone dont le bout s'enroule au milieu se lit « @ »** : ses deux bouts s'arrêtent droit.
- **Un trou dans une pièce** (porte percée, anneau) : un second tracé dans l'autre sens, ajouté au premier (`troue`, `anneau`).

## manifest.json

Champs propres aux lieux du monde ouvert : `usage`, `reperes`, `pile` (ordre d'empilement d'une paire), `repete`, `pied` (`false`
pour une image qui ne touche pas le sol), `note`, `quoi`, `bonus`. `version` vaut aussi `teinte`, `fixe`, `vitre`.

Une entrée par image : `fichier`, `px` (taille de l'image), `studs` (taille conseillée, absente pour l'interface), `boite`
(`[x, y, largeur, hauteur]` réellement dessinés), et selon le cas `famille`, `version` (`trait`, `rempli`, `zone`),
`taille` (`petit`, `moyen`), `couleur`, `effet`, `zone`, `partie`, `pose`, `role`, `rarete`, `quand`, `tranche`, `usage`,
`pour` (l'image qu'un bord entoure, ou le décor sur lequel se pose la fresque), `reperes`, `idee`, `opaque`. `version` vaut
aussi `bord`.

## Choix à connaître

- **Plume est violette** : elle sort du trio rouge, bleu, jaune. À revoir si la couleur d'un gribouilli doit compter en jeu.
- Les couleurs de jeu (contours, zones) restent rouge, bleu, jaune. Le vert, le rose et l'orange n'apparaissent que dans
  les détails et les décors.
- Ton : dents, crânes et cicatrices de gomme, mais ni sang, ni arme, ni alcool, ni marque, ni mot écrit.
- **Aucun doigt levé seul.** Un poing d'où dépasse un seul doigt se lit comme un geste obscène, même quand c'est un pouce.
  Un pouce levé se dessine court, épais, sur le côté du poing, les autres doigts repliés en travers (`poing`, `sket.mjs`).
- **La bombe de Mamie se tient à pleine main** : pas d'index posé sur la buse, qui se lirait comme un doigt levé.
- **Les plumes du plastron de Pigeon sont des chevrons** : trois petits arcs alignés sur un ventre clair dessinent un
  visage endormi.
- **Pas d'onomatopée ni de lettre**, même en zigzag : un « Z » à côté de la gomme se lisait comme un mot.
- **Dans un décor, un trait `fin` posé dans le vide dépasse du rempli** (la mine fait 0,62 de l'épaisseur, l'encre 0,58) :
  hors des pièces, pas de trait `fin` ; un croisillon ou un barreau se dessine comme une pièce (château d'eau, échelle du silo).
- **Pas de pièce détachée dans un décor** (un ballon en l'air à côté du panier) : en volume, elle ferait un défaut. Tout
  tient d'un seul bloc ; le ballon est dans la gueule.
- **Les vides d'un volant sont clairs** : quatre secteurs noirs dans un rond rouge se lisaient comme un pictogramme de danger.
- **Une étoile fine devient une tache d'encre** à petite taille : les fleurs ont des pétales larges et un contour `fin`.
- **Un bras se fond en une seule forme** (`unis`, `personnages.mjs`) : biceps, coude et avant-bras sous un seul contour.
  Deux tubes empilés se lisaient comme un boudin, pas comme des bras croisés.
- **Un trait posé hors de la silhouette dépasse de l'autocollant** au trait (la seconde passe de mine est décalée) :
  `controle_recouvre.mjs` l'a trouvé sur la gomme gonflée (7 px), d'où des marques de tension ramenées dans le corps.
- **Une partie manquante** (jambes puis skate de Sket, tête de Pigeon, bras et bombe de Mamie) : papier gris clair
  cerné de pointillés au crayon gris, jamais de blanc sur le bord blanc de l'autocollant, où elle disparaît.
- **Les traits d'un grand dessin passent par-dessus toutes les pièces** : un trait posé sur une pièce que d'autres
  recouvrent doit porter `sous: <pièce>`, sinon il ressort sur ce qui la cache.
- **`placer` ne comprend que les commandes absolues** : un tracé écrit en relatif (`l`, `c`) se convertit d'abord avec
  `absolu`, sinon le miroir ou la rotation l'envoient n'importe où.
- **Pour qu'un rempli recouvre tout son trait (0 px)** : aucune pièce `fin` sur le bord de la silhouette, aucun trait `fin` qui
  touche le vide ou le bord de sa pièce, et des yeux entièrement posés sur une pièce. Un dôme est plus étroit en haut qu'il n'y
  paraît : les yeux du fantôme du train dépassaient de son drap (43 px à découvert).
- **Une zone de grand dessin étirée par un détail isolé se colorie trop vite** : deux traits de vitesse derrière le skate
  allongeaient sa boîte de 110 px, et sa couleur prenait 5 points d'avance à 95 % (test `Coverage`). Une zone reste ramassée.
- **Une tête de face ne dit pas l'animal** : sans crête ni queue à plaques, Rocky se lisait comme une tortue en gilet. Des
  sourcils en étoile (`eclat`) se lisaient comme des paillettes : un sourcil est une bande.
- **Un trou rond cerclé se lit comme un objectif** : la gueule du taille-crayosaure n'a pas de bague intérieure, seulement des dents.
- **Un insecte enroulé et rayé est une crevette, et une abeille à collectionner rappelle un autre jeu** : Bizou est un moustique, au corps mince, à longues pattes
  pliées. De même, un oiseau rond, rouge et ronchon rappelait un jeu connu : le nôtre est bleu, en poire et détendu.
- **Des losanges enfilés sont des perles** : le corps du dragon-cerf-volant est continu, découpé en toiles par ses baguettes.
- **Un cerf-volant à corps bombé et ailes festonnées est un calmar** : un delta a des bords droits.
- **Une boule jaune à longs rayons est un soleil**, même avec une queue : les épines du diodon sont courtes, espacées, et ses nageoires bleues.
  Une crinière jaune en pointes autour d'une tête aussi : celle du dragon-cerf-volant est bleue.
- **Les modules ajoutés par deux tâches en même temps** se suivent en fin de liste : après la fusion, relancer un rendu complet
  remet d'accord les identifiants internes des SVG (les PNG, eux, ne changent pas).
- Les PNG sont suivis par Git LFS (règle `*.png` de `.gitattributes`).
