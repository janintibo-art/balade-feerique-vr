# Balade féerique VR

Quatre promenades au fil de l'eau en réalité virtuelle, dans des paysages de conte. On ne court pas après un chrono : on pagaie, on regarde, on éveille les lotus en passant près d'eux.

![Menu du jeu](docs/captures/menu.jpg)

## Télécharger

| Casque | Fichier |
| --- | --- |
| PC VR (SteamVR, Quest Link, Virtual Desktop…) ou PC sans casque | [BaladeFeerique_PCVR.exe](https://github.com/janintibo-art/balade-feerique-vr/releases/latest/download/BaladeFeerique_PCVR.exe) |
| Meta Quest 2 et Quest 3 | [BaladeFeerique_Quest.apk](https://github.com/janintibo-art/balade-feerique-vr/releases/latest/download/BaladeFeerique_Quest.apk) |

Toutes les versions sont sur la [page des versions](https://github.com/janintibo-art/balade-feerique-vr/releases).

## Les balades

| | |
| --- | --- |
| **Kayak : la rivière aux cerisiers.** Aube rose, cerisiers en fleurs et îles suspendues. | ![Kayak](docs/captures/kayak.jpg) |
| **Canoë : la forêt des lanternes.** Nuit douce, aurore, lucioles et champignons lumineux. | ![Canoë](docs/captures/canoe.jpg) |
| **Rafting : les gorges d'or.** Soleil d'automne, rapides joyeux et grandes cascades. | ![Rafting](docs/captures/rafting.jpg) |
| **Canyoning : le canyon d'émeraude.** Bassins turquoise, sauts, rappels et toboggan. | ![Canyoning](docs/captures/canyoning.jpg) |

## Installer

**Sur PC.** Lancez votre casque (SteamVR, Quest Link ou Virtual Desktop), puis `BaladeFeerique_PCVR.exe`. Sans casque, le jeu s'ouvre dans une fenêtre. Le fichier n'a pas de signature payante : Windows peut afficher un avertissement au premier lancement.

**Sur Quest 2 ou Quest 3.** Le casque doit être en mode développeur. Installez l'APK avec [SideQuest](https://sidequestvr.com), ou avec la commande `adb install BaladeFeerique_Quest.apk`. Le jeu se trouve ensuite dans la bibliothèque, dans « Sources inconnues ». Si une ancienne version est déjà installée, retirez-la d'abord.

## Commandes

| Balade | Avec les manettes VR | Au clavier |
| --- | --- | --- |
| Kayak | Tenez la pagaie à deux mains et plongez les pales de chaque côté | Z Q S D ou les flèches |
| Canoë | Une main en haut, une main en bas : plongez la pale et tirez l'eau | Z Q S D ou les flèches |
| Rafting | Une rame dans chaque main : levez les poignées, poussez, recommencez | Z Q S D ou les flèches |
| Canyoning | Stick gauche pour avancer, stick droit pour tourner. Nagez avec les bras, serrez la corde pour les rappels | Z Q S D ou les flèches |

- **Se reposer :** en bateau, poussez le stick gauche et les coups de pagaie se font tout seuls.
- **Menu :** bouton menu de la manette gauche, ou Échap. Pointez avec la manette et appuyez sur la gâchette.
- **Confort :** la vue suit seulement le cap du bateau, jamais le roulis des vagues. Un tunnel sombre se referme un peu dans les passages vifs (réglable). La vue se recentre depuis le menu.

## Où en est le jeu

Les quatre balades se jouent du début à la fin. Le jeu a été essayé sur PC, avec un casque et des manettes simulés. **Il n'a pas encore été essayé dans un vrai casque** : la fluidité sur Quest 2 et Quest 3 et le geste de la pagaie restent à régler avec vos retours.

![Le rafting avec les réglages Quest](docs/captures/quest.jpg)

Sur Quest, la lumière est calculée plus simplement et la végétation est moins dense. Si le casque peine, le jeu retire tout seul du feuillage lointain.

## Fabriquer le jeu soi-même

Il faut [Godot 4.7.2](https://godotengine.org). Ouvrez `project.godot` et lancez la scène principale.

À chaque changement sur `main`, GitHub fabrique le `.exe` et l'`.apk`, ouvre le jeu et ses quatre balades sous Windows, vérifie l'APK, puis met les deux fichiers sur la page des versions (`.github/workflows/fabrication.yml`).

Pour garder la même signature d'une version Quest à l'autre, ajoutez au dépôt les secrets `BALADE_KEYSTORE_BASE64` et `BALADE_KEYSTORE_PASSWORD` (alias de la clé : `balade`).

- `scripts/` : la rivière, les paysages, les bateaux, le canyoning, le menu.
- `shaders/` : eau, ciel, feuillage. Les fichiers en `_q` sont les versions Quest.
- `mondes/` : les paysages déjà générés. Après un changement dans la génération : `bash tools/tout.sh cuire kayak canoe rafting canyoning`.
- `assets/` : textures, musiques et sons, tous fabriqués par des programmes pour ce jeu.
- `tools/` : photos, essais de physique, casque et manettes simulés.

## Crédits

Un jeu de janintibo-art, fait avec [Godot Engine](https://godotengine.org/license), sous licence MIT ([texte de la licence](docs/licence_godot.txt)).
