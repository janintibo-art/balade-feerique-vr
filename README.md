# Balade féerique VR

Kayak, canoë, rafting et canyoning en réalité virtuelle, dans des paysages de conte. Le jeu est en français. Le menu propose deux façons de jouer :

- **Balade** : on pagaie, on regarde, on éveille les lotus en passant près d'eux. Aucun chrono.
- **Extrême** : quatre autres paysages, un courant rapide, de grandes chutes, des portes de lumière et un chrono.

![Menu du jeu](docs/captures/menu.jpg)

## Télécharger

| Casque | Fichier |
| --- | --- |
| PC VR (SteamVR, Quest Link, Virtual Desktop…) ou PC sans casque | [BaladeFeerique_PCVR.exe](https://github.com/janintibo-art/balade-feerique-vr/releases/latest/download/BaladeFeerique_PCVR.exe) |
| Meta Quest 2 et Quest 3 | [BaladeFeerique_Quest.apk](https://github.com/janintibo-art/balade-feerique-vr/releases/latest/download/BaladeFeerique_Quest.apk) |

Toutes les versions sont sur la [page des versions](https://github.com/janintibo-art/balade-feerique-vr/releases).

**Quel PC ?** Le jeu a été mis au point avec une GeForce RTX 4070. Avec une carte graphique moins puissante, il baisse de lui-même la finesse de l'image pour rester fluide. Le minimum n'est pas encore connu.

## Les balades

| | |
| --- | --- |
| **Kayak : la rivière aux cerisiers.** Aube rose, cerisiers en fleurs et îles suspendues. | ![Kayak](docs/captures/kayak.jpg) |
| **Canoë : la forêt des lanternes.** Nuit douce, aurore, lucioles et champignons lumineux. | ![Canoë](docs/captures/canoe.jpg) |
| **Rafting : les gorges d'or.** Soleil d'automne, rapides joyeux et grandes cascades. | ![Rafting](docs/captures/rafting.jpg) |
| **Canyoning : le canyon d'émeraude.** Bassins turquoise, sauts, rappels et toboggan. | ![Canyoning](docs/captures/canyoning.jpg) |

## Le mode Extrême

![Le menu en mode Extrême](docs/captures/menu_extreme.jpg)

| | |
| --- | --- |
| **Kayak : la vallée du volcan.** Orgues de basalte, coulées de lave et quatre chutes, la dernière de dix mètres. | ![Kayak extrême](docs/captures/kayak_x.jpg) |
| **Canoë : les glaces de l'aurore.** Glaciers bleus, toboggans de glace et grand tunnel. | ![Canoë extrême](docs/captures/canoe_x.jpg) |
| **Rafting : le canyon des géants.** Falaises rouges, vagues immenses et arcs-en-ciel. | ![Rafting extrême](docs/captures/rafting_x.jpg) |
| **Canyoning : le gouffre aux cristaux.** Sauts, rappel géant et une tyrolienne de cent mètres. | ![Canyoning extrême](docs/captures/canyoning_x.jpg) |

Au premier départ de chaque parcours, vous avez environ 7 secondes pour lire les consignes. Après le compte à rebours, passez dans les portes de lumière, à droite, à gauche et même en plein vol. Une porte manquée coûte 5 secondes. À l'arrivée, le temps donne une médaille d'or, d'argent ou de bronze, et le jeu garde votre record sur chaque parcours.

| | |
| --- | --- |
| ![Une grande chute vue d'en bas](docs/captures/chute.jpg) | ![L'arrivée et sa médaille](docs/captures/medaille.jpg) |

## Installer

**Sur PC.** Lancez d'abord le logiciel de votre casque (SteamVR, Quest Link ou Virtual Desktop), puis `BaladeFeerique_PCVR.exe`. Sans casque, le jeu s'ouvre dans une fenêtre.

- Windows peut afficher « Windows a protégé votre ordinateur », car le fichier n'a pas de signature payante. Cliquez sur « Informations complémentaires », puis sur « Exécuter quand même ».
- Si le jeu s'ouvre à l'écran alors que votre casque est branché (le menu le signale), fermez-le. Vérifiez que SteamVR, Quest Link ou Virtual Desktop est lancé et choisi comme moteur OpenXR dans ses réglages, puis relancez le jeu.

**Sur Quest 2 ou Quest 3.** Le casque doit être en mode développeur, et il faut un ordinateur. Les trois premières étapes ne se font qu'une fois.

1. Créez un compte développeur Meta et faites-le vérifier ([marche à suivre de Meta, en anglais](https://developers.meta.com/horizon/documentation/native/android/mobile-device-setup/)). Il faut avoir au moins 18 ans.
2. Dans l'application Meta Horizon du téléphone, ouvrez les paramètres de votre casque et activez le mode développeur.
3. Sur l'ordinateur, ouvrez la [page de SideQuest](https://sidequestvr.com/setup-howto) (en anglais) et installez « SideQuest desktop app », l'application pour ordinateur (bouton « Download for Windows » sur un PC).
4. Ouvrez SideQuest et branchez le casque avec un câble USB. Dans le casque, autorisez le débogage USB.
5. Si une ancienne version du jeu est déjà installée, désinstallez-la d'abord, depuis la bibliothèque du casque ou depuis SideQuest. **Vos records et vos réglages sont alors effacés.**
6. Glissez le fichier `BaladeFeerique_Quest.apk` dans la fenêtre de SideQuest, ou passez par son bouton d'installation d'un fichier APK. Le jeu se trouve ensuite dans la bibliothèque du casque, dans « Sources inconnues ».

## Commandes

**En kayak, en canoë et en raft, le plus simple** (« Conduite : facile », choisie d'office) :

| | Avec les manettes VR | Au clavier |
| --- | --- | --- |
| Avancer et accélérer | Gâchette droite : plus on appuie, plus on va vite | Z ou flèche haut, Maj pour aller plus vite |
| Freiner | Gâchette gauche | S, flèche bas ou Espace |
| Tourner | L'un des deux sticks | Q et D ou les flèches |

Les coups de pagaie se font alors tout seuls. Vous pouvez aussi pagayer vous-même : de petits gestes lents suffisent. Pour retrouver l'effort d'une vraie pagaie, choisissez « Conduite : réaliste » dans le menu ou pendant la pause.

| Activité | Avec les manettes VR | Au clavier |
| --- | --- | --- |
| Kayak | Tenez la pagaie à deux mains et plongez les pales de chaque côté | Z Q S D ou les flèches |
| Canoë | Une main en haut, une main en bas : plongez la pale et tirez l'eau | Z Q S D ou les flèches |
| Rafting | Une rame dans chaque main : levez les poignées, poussez, recommencez | Z Q S D ou les flèches |
| Canyoning | Stick gauche ou gâchette droite pour avancer, stick droit pour tourner. Nagez la brasse avec les bras, serrez la corde pour les rappels | Z Q S D ou les flèches |

- **Sans casque :** la souris fait regarder autour de soi, et tourner en canyoning. R remet la vue droite, Échap ouvre le menu.
- **Menu :** bouton menu de la manette gauche (bouton B gauche sur l'Index). Pointez avec la manette et appuyez sur la gâchette.
- **Tyrolienne :** avancez jusqu'au bord et saisissez la poignée.
- **Se reposer :** en conduite réaliste, poussez le stick gauche et les coups de pagaie se font aussi tout seuls. En rappel, le stick gauche ou une gâchette fait descendre le long de la corde.
- **Aide au pilotage :** en bateau, la rivière redresse doucement la proue et vous éloigne des rives. Cette aide se coupe dans le menu. L'eau éloigne alors encore des rives, moins fort, et le mode Extrême redresse toujours un bateau parti en travers.
- **Vue :** elle se recentre d'elle-même quand on met le casque ou qu'on s'assoit au départ. À tout moment, gardez le stick droit enfoncé une demi-seconde, ou passez par le menu.
- **Pause :** le jeu s'arrête de lui-même quand on retire le casque ou, sans casque, quand on passe à une autre fenêtre.
- **Confort :** la vue ne penche jamais. Elle suit le cap du bateau, et monte ou descend avec l'eau : très peu avec le kayak et le canoë du mode Balade, davantage en rafting, beaucoup dans les vagues et les chutes du mode Extrême. Un tunnel sombre se referme autour de la vue dans les chutes, dans les virages rapides, et pendant les sauts et les toboggans du canyoning ; il se coupe dans le menu. Pour une première fois en VR, commencez par le kayak ou le canoë du mode Balade.
- **Manettes prévues :** Quest, Rift, Pico, Index, Vive, Windows Mixed Reality, Reverb G2, Cosmos et Focus 3. Sur les manettes Vive, les pavés tactiles remplacent les sticks, et la vue se recentre depuis le menu.

## Où en est le jeu

Les quatre balades et les quatre parcours extrêmes se jouent du début à la fin. Avant chaque version, des essais automatiques ouvrent le menu, le kayak et le canyoning dans un casque virtuel, avec les réglages du PC et ceux du Quest. Le `.exe` est lancé sous Windows, sans casque, et ouvre ses huit parcours. L'`.apk` est contrôlé, mais pas lancé.

Le jeu a été essayé une première fois dans un vrai casque : il y fonctionne très bien, mais ramer était trop dur. La conduite facile vient de là. Elle n'a encore été essayée qu'avec un casque simulé, et se règle avec [vos retours](https://github.com/janintibo-art/balade-feerique-vr/issues). Indiquez le numéro de version, écrit dans le menu du jeu.

![Le rafting avec les réglages Quest](docs/captures/quest.jpg)

Sur Quest, la lumière est calculée plus simplement et la végétation est moins dense. Si le casque peine, le jeu retire tout seul du feuillage lointain.

## Crédits

Un jeu de janintibo-art. Il est fait avec [Godot Engine](https://godotengine.org/license), un moteur libre distribué sous licence MIT ([texte de cette licence](docs/licence_godot.txt)). Les licences de tous les logiciels libres utilisés sont dans [licences.txt](docs/licences.txt).

## Pour les développeurs

Avec [Godot 4.7.2](https://godotengine.org), ouvrez `project.godot` et lancez la scène principale.

**Fabriquer les deux fichiers.** Le plus simple est de copier le dépôt sur votre compte GitHub (bouton Fork), d'y activer Actions, puis de lancer « Fabrication du jeu ». Sur votre ordinateur, le `.exe` demande les modèles d'exportation de Godot. L'`.apk` demande aussi le JDK 17, le SDK Android et le plugin godot_openxr_vendors 5.1.0 : voir `.github/scripts`. Il s'installe sans SideQuest avec `adb install BaladeFeerique_Quest.apk`.

**Publier.** À chaque changement du jeu sur `main`, GitHub fabrique les deux fichiers, fait les essais décrits plus haut, puis publie une version en une dizaine de minutes (`.github/workflows/fabrication.yml`). Le début du numéro (0.2) est écrit dans `project.godot`.

**Garder la même signature** d'une version Quest à l'autre, et donc les records des joueurs : sur GitHub, ouvrez Settings > Secrets and variables > Actions, puis créez deux secrets, `BALADE_KEYSTORE_BASE64` (la clé, encodée en base64) et `BALADE_KEYSTORE_PASSWORD` (son mot de passe). L'alias de la clé est `balade`. Ne mettez jamais la clé dans les fichiers du dépôt.

- `scripts/` : la rivière, les paysages (`biomes.gd` et `extremes.gd`), les bateaux, le canyoning, les courses, le menu.
- `shaders/` : eau, ciel, feuillage. Les fichiers en `_q` sont les versions Quest.
- `mondes/` : les paysages déjà générés. Après un changement dans la génération : `GODOT=/chemin/vers/godot bash tools/tout.sh cuire kayak canoe rafting canyoning` (et les mêmes noms suivis de `_x` pour le mode Extrême).
- `assets/` : textures, musiques et sons, tous fabriqués par des programmes pour ce jeu.
- `tools/` : photos, essais de physique, casque et manettes simulés. `bash tools/tout.sh` en donne la liste.
