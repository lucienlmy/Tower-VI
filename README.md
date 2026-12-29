# Tower VI

**A 172 m tower you can walk into, placed in your game's city.** On-screen texts follow your game's language. *(Version française plus bas.)*

![The terrace and helipad](images/terrasse.jpg)

*Pictures on this page are previews made outside the game.*

## What's inside
- **A solid tower** by the water, south of Shoreline Park: look for the yellow dot on your map.
- **A lobby** with a big staircase, a café and a round glass elevator.
- **A top floor** with a lounge, a bar, a workshop and armors on display. You can see the city through the windows.
- **A terrace** with a helipad, a lounge with a fire pit and an armor recharge area.
- **With [Robot VI](https://github.com/romsito000/Robot-VI)** (optional, separate mod): land on the helipad as the robot and press **Del**. Machines come out of the floor and take the armor off.

## Install
You need a build of your game with:
- **[ViceHook](https://github.com/0x000NULL/vicehook/releases)**;
- **[VISE](https://github.com/letilav0/VISE/releases/latest)** (the `VISE-Runner-Bundle-...-windows-x64.zip` file);
- about **1 GB** of free disk space;
- only for the armor scene: Robot VI and **[VI Emotes](https://github.com/skicarver522/VI-Emotes/releases)**, installed **before** the tower.

Then:
1. Download **Tower-VI.zip** from the [latest release](https://github.com/romsito000/Tower-VI/releases/latest).
2. Right-click the zip > **Extract All**. Don't run anything from inside the zip.
3. Close the game and double-click **Installer.cmd**. If your build isn't found, drag its folder onto **Installer.cmd**.
4. Start the game and follow the yellow dot.

**Tested in game** on Tequila 0.8.1 (native version) with VISE 1.2.0, ViceHook 0.36.0 and game 1.0.2.1. Other builds have not been tested. The translations and the latest small fixes were only checked outside the game: if a text shows in the wrong language, please open an issue.

## Controls
| Where | Keyboard | Pad |
| --- | --- | --- |
| In the elevator: top floor / terrace / lobby | Up / Right / Down arrow | D-pad up / right / down |
| Indoor light, brighter / darker | Home / End | |
| Armor scene (Robot VI), on the helipad | Del | |
| Skip the scene | Enter | Circle / B |

## Language
On-screen texts are in **English, French, Spanish, German, Italian or Portuguese**, following your game's language. Any other language shows English. To force one, edit the `CHOIX` line at the top of `scripts/lib/tower_langue.luau`. Signs painted on the walls and screens inside the tower are in French.

## Good to know
- If you stand where the tower goes, it asks you to step back before it appears.
- The game crashes when scripts create more than 400 objects. The tower keeps itself well under that, but another mod that spawns many objects nearby can still reach the limit.
- **Your own sound for the armor scene:** put a 26.4 s WAV file named `terrasse.wav` in `scripts/voltage_sons/perso`.
- **Remove:** close the game and run **Desinstaller.cmd**.

---

# Tower VI (français)

**Une tour de 172 m, posée dans la ville de votre jeu, où l'on peut entrer.** Les textes à l'écran suivent la langue de votre jeu.

*Les images de cette page sont des aperçus faits hors du jeu.*

## Ce qu'il y a dedans
- **Une tour solide** au bord de l'eau, au sud de Shoreline Park : suivez le point jaune sur la carte.
- **Un accueil** avec un grand escalier, un café et un ascenseur rond en verre.
- **Un dernier étage** avec salon, bar, atelier et armures exposées. On voit la ville à travers les vitres.
- **Une terrasse** avec un héliport, un salon autour du feu et un coin de recharge d'armures.
- **Avec [Robot VI](https://github.com/romsito000/Robot-VI)** (facultatif, c'est un autre mod) : posez-vous en robot sur l'héliport et appuyez sur **Suppr**. Des machines sortent du sol et retirent l'armure.

## Installer
Il vous faut une build de votre jeu avec :
- **[ViceHook](https://github.com/0x000NULL/vicehook/releases)** ;
- **[VISE](https://github.com/letilav0/VISE/releases/latest)** (le fichier `VISE-Runner-Bundle-...-windows-x64.zip`) ;
- environ **1 Go** de place libre ;
- seulement pour la scène de l'armure : Robot VI et **[VI Emotes](https://github.com/skicarver522/VI-Emotes/releases)**, installés **avant** la tour.

Ensuite :
1. Téléchargez **Tower-VI.zip** dans la [dernière version](https://github.com/romsito000/Tower-VI/releases/latest).
2. Clic droit sur le zip > **Extraire tout**. Ne lancez rien depuis l'intérieur du zip.
3. Fermez le jeu et double-cliquez sur **Installer.cmd**. Si votre build n'est pas trouvée, glissez son dossier sur **Installer.cmd**.
4. Lancez le jeu et suivez le point jaune.

**Testée en jeu** sur Tequila 0.8.1 (version native) avec VISE 1.2.0, ViceHook 0.36.0 et le jeu 1.0.2.1. Les autres builds n'ont pas été testées. Les traductions et les dernières petites corrections n'ont été vérifiées que hors du jeu : si un texte s'affiche dans la mauvaise langue, signalez-le dans les Issues.

## Commandes
| Où | Clavier | Manette |
| --- | --- | --- |
| Dans l'ascenseur : dernier étage / terrasse / accueil | Flèche haut / droite / bas | Croix haut / droite / bas |
| Lumière de l'intérieur, plus / moins | Début / Fin | |
| Scène de l'armure (Robot VI), sur l'héliport | Suppr | |
| Passer la scène | Entrée | Rond / B |

## Langue
Les textes à l'écran sont en **français, anglais, espagnol, allemand, italien ou portugais**, selon la langue du jeu. Pour toute autre langue, ils sont en anglais. Pour en forcer une, changez la ligne `CHOIX` en haut de `scripts/lib/tower_langue.luau`. Les panneaux peints sur les murs et les écrans de la tour sont en français.

## Bon à savoir
- Si vous êtes à l'endroit de la tour, elle vous demande de vous écarter avant d'apparaître.
- Le jeu plante si des scripts créent plus de 400 objets. La tour reste bien en dessous, mais un autre mod qui crée beaucoup d'objets à côté peut atteindre la limite.
- **Votre propre son pour la scène de l'armure :** mettez un fichier WAV de 26,4 s nommé `terrasse.wav` dans `scripts/voltage_sons/perso`.
- **Retirer :** fermez le jeu et lancez **Desinstaller.cmd**.

---

## Crédits / Credits
- Armures / armors: ["Iron Man"](https://sketchfab.com/3d-models/iron-man-69dde1ad49e94852984e3d83928efd65) by [Grant Riley](https://sketchfab.com/grandriley), [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/). Modifié / changed: see `licences/MODELE-3D.txt`.
- Son de la scène / scene sound: made for this mod from the Robot VI sounds (walking sound supplied by the mod's author), some from CC0 recordings by [BigSoundBank](https://bigsoundbank.com/servomotor-1-45-1-s2907.html) and OpenGameArt ([metal footsteps](https://opengameart.org/content/metal-footsteps-on-concrete), [mech stomp](https://opengameart.org/content/mech-stomp-step-sound)).
- Canapés, bureaux, plantes / sofas, desks, plants: the game's own objects, called by name. They are not included here.

**Gratuit, interdit à la vente / Free, not for sale.**
Mod de fan, non officiel : sans lien avec Marvel, Disney, Rockstar Games ou Take-Two. / Unofficial fan mod, not affiliated with or endorsed by Marvel, Disney, Rockstar Games or Take-Two.
