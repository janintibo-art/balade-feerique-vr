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

**Sur Quest 2 ou Quest 3.** Le casque doit être en mode développeur. Les deux premières étapes ne se font qu'une fois.

1. Créez un compte développeur Meta et faites-le vérifier ([marche à suivre de Meta, en anglais](https://developers.meta.com/horizon/documentation/native/android/mobile-device-setup/)). Il faut avoir au moins 18 ans.
2. Dans l'application Meta Horizon du téléphone, ouvrez les paramètres de votre casque et activez le mode développeur.
3. Branchez le casque au PC avec un câble USB. Dans le casque, autorisez le débogage USB.
4. Si une ancienne version du jeu est déjà installée, retirez-la du casque. **Vos records et vos réglages sont alors effacés.**
5. Installez `BaladeFeerique_Quest.apk` avec [SideQuest](https://sidequestvr.com). Le jeu se trouve ensuite dans la bibliothèque du casque, dans « Sources inconnues ».

## Commandes

| Activité | Avec les manettes VR | Au clavier |
| --- | --- | --- |
| Kayak | Tenez la pagaie à deux mains et plongez les pales de chaque côté | Z Q S D ou les flèches |
| Canoë | Une main en haut, une main en bas : plongez la pale et tirez l'eau | Z Q S D ou les flèches |
| Rafting | Une rame dans chaque main : levez les poignées, poussez, recommencez | Z Q S D ou les flèches |
| Canyoning | Stick gauche pour avancer, stick droit pour tourner. Nagez la brasse avec les bras, serrez la corde pour les rappels | Z Q S D ou les flèches |

- **Sans casque :** la souris fait regarder autour de soi, et tourner en canyoning. R remet la vue droite, Échap ouvre le menu.
- **Menu :** bouton menu de la manette gauche (bouton B gauche sur l'Index). Pointez avec la manette et appuyez sur la gâchette.
- **Tyrolienne :** avancez jusqu'au bord et saisissez la poignée.
- **Se reposer :** en bateau, poussez le stick gauche et les coups de pagaie se font tout seuls.
- **Aide au pilotage :** en bateau, la rivière redresse doucement la proue et vous éloigne des rives. Cette aide se coupe dans le menu.
- **Vue :** elle se recentre d'elle-même quand on met le casque ou qu'on s'assoit au départ. À tout moment, gardez le stick droit enfoncé une demi-seconde, ou passez par le menu.
- **Pause :** le jeu s'arrête de lui-même quand on retire le casque ou, sans casque, quand on passe à une autre fenêtre.
- **Confort :** la vue ne penche jamais. Elle suit le cap du bateau, et monte ou descend avec l'eau : très peu en kayak et en canoë, davantage en rafting et dans les chutes. Un tunnel sombre se referme autour de la vue dans les passages vifs et pendant les chutes ; il se coupe dans le menu. Pour une première fois en VR, commencez par le kayak ou le canoë du mode Balade.
- **Manettes prévues :** Quest, Rift, Pico, Index, Vive, Windows Mixed Reality, Reverb G2, Cosmos et Focus 3.

## Où en est le jeu

Les quatre balades et les quatre parcours extrêmes se jouent du début à la fin. Avant chaque version, des essais automatiques ouvrent le menu, le kayak et le canyoning dans un casque virtuel, avec les réglages du PC et ceux du Quest. Le `.exe` est lancé sous Windows, sans casque, et ouvre ses huit parcours. L'`.apk` est contrôlé, mais pas lancé.

**Ni le `.exe` ni l'`.apk` n'ont encore été essayés dans un vrai casque.** La fluidité sur Quest 2 et Quest 3 et le geste de la pagaie restent à régler avec [vos retours](https://github.com/janintibo-art/balade-feerique-vr/issues). Indiquez le numéro de version, écrit dans le menu du jeu.

![Le rafting avec les réglages Quest](docs/captures/quest.jpg)

Sur Quest, la lumière est calculée plus simplement et la végétation est moins dense. Si le casque peine, le jeu retire tout seul du feuillage lointain.

## Fabriquer le jeu soi-même

Il faut [Godot 4.7.2](https://godotengine.org). Ouvrez `project.godot` et lancez la scène principale.

À chaque changement sur `main`, GitHub fabrique le `.exe` et l'`.apk`, ouvre le jeu et ses huit parcours sous Windows, vérifie l'APK, puis met les deux fichiers sur la page des versions (`.github/workflows/fabrication.yml`).

Pour garder la même signature d'une version Quest à l'autre, ajoutez au dépôt les secrets `BALADE_KEYSTORE_BASE64` et `BALADE_KEYSTORE_PASSWORD` (alias de la clé : `balade`).

- `scripts/` : la rivière, les paysages (`biomes.gd` et `extremes.gd`), les bateaux, le canyoning, les courses, le menu.
- `shaders/` : eau, ciel, feuillage. Les fichiers en `_q` sont les versions Quest.
- `mondes/` : les paysages déjà générés. Après un changement dans la génération : `bash tools/tout.sh cuire kayak canoe rafting canyoning` (et les mêmes noms suivis de `_x` pour le mode Extrême).
- `assets/` : textures, musiques et sons, tous fabriqués par des programmes pour ce jeu.
- `tools/` : photos, essais de physique, casque et manettes simulés.

## Crédits

Un jeu de janintibo-art. Il est fait avec [Godot Engine](https://godotengine.org/license), un moteur libre distribué sous licence MIT ([texte de cette licence](docs/licence_godot.txt)).
