# Tower VI

**A 172 m tower you can walk into, placed in your game's city.** On-screen texts follow your game's language. *(Version française plus bas.)*

**New in 1.4:** the tower works with [Robot VI](https://github.com/romsito000/Robot-VI/releases/latest) **1.6**, and **no longer needs VI Emotes**: the armor scene uses the mod's own animations. On the helipad, hold **Triangle / Y** (**F** on keyboard) to take the armor off. If you have Robot VI, update both mods together. Already have the tower? Get the new zip and run **Installer.cmd** again.

**New in 1.3:** a **garage under the tower**, for the first flight scene of [Robot VI](https://github.com/romsito000/Robot-VI/releases/latest) 1.5: the armor wakes up there, flies over the city and lands on the terrace (**Ctrl + O** as the robot). The garage only exists during the scene. The installer's warning about VISE 1.2.1 now really shows up. Already have the tower? Get the new zip and run **Installer.cmd** again.

**New in 1.2.1** (only the installation changes): the installer no longer asks for ViceHook, which the tower does not need. It finds VISE when the Tequila 1.0 launcher installed it, and shows the build it found. New: **[install by hand](MANUAL-INSTALL.md)**.

![The terrace and helipad](images/terrasse.jpg)

*Pictures on this page are previews made outside the game.*

## What's inside
- **A solid tower** by the water, south of Shoreline Park: look for the yellow dot on your map.
- **A lobby** with a big staircase, a coffee bar and a round glass elevator.
- **A top floor** with a lounge, a bar, a workshop and armors on display. You can see the city through the windows.
- **A terrace** with a helipad, a lounge with a fire pit and an armor recharge area.
- **With [Robot VI](https://github.com/romsito000/Robot-VI)** (optional, separate mod): land on the helipad as the robot and hold **Triangle / Y** (**F** on keyboard) for half a second. Machines come out of the floor and take the armor off. **Ctrl + O** plays the first flight scene.

## Install
You need a build of your game with:
- **[VISE](https://github.com/letilav0/VISE/releases/latest) 1.2.2 or newer** (the `VISE-Runner-Bundle-...-windows-x64.zip` file);
- about **1 GB** of free disk space;
- only for the armor scene and the first flight scene: **[Robot VI](https://github.com/romsito000/Robot-VI/releases/latest) 1.6 or newer**.

Then:
1. Download **Tower-VI.zip** from the [latest release](https://github.com/romsito000/Tower-VI/releases/latest).
2. Right-click the zip > **Extract All**. Don't run anything from inside the zip.
3. Close the game and double-click **Installer.cmd**. It shows the builds it found: choose the one you play on. If yours isn't there, click **Other folder...** or drag its folder onto **Installer.cmd**.
4. Start the game and follow the yellow dot.

**For VODKA, Tequila, larp and other builds** with VISE. Tested in game on Tequila 1.0 (native version) so far, with VISE 1.2.2, 1.2.5 and 1.3.0, and game 1.0.2.1: if you try it on another build, tell us how it goes in the [Issues](https://github.com/romsito000/Tower-VI/issues). The translations and the latest small fixes were only checked outside the game: if a text shows in the wrong language, please open an issue.

## Controls
| Where | Keyboard | Pad |
| --- | --- | --- |
| In the elevator: top floor / terrace / lobby | Up / Right / Down arrow | D-pad up / right / down |
| Indoor light, brighter / darker | Home / End | |
| Armor scene (Robot VI), on the helipad | hold F | hold Triangle / Y |
| Skip the scene | Enter | Circle / B |

## Language
On-screen texts are in **English, French, Spanish, German, Italian or Portuguese**, following your game's language. Any other language shows English. To force one, edit the `CHOIX` line at the top of `scripts/lib/tower_langue.luau`. Signs on the walls and screens inside the tower are in English for everyone.

## Good to know
- If you stand where the tower goes, it asks you to step back before it appears.
- The game crashes when scripts create more than 400 objects. The tower keeps itself well under that, but another mod that spawns many objects nearby can still reach the limit.
- **Remove:** close the game and run **Desinstaller.cmd**.

---

# Tower VI (français)

**Une tour de 172 m, posée dans la ville de votre jeu, où l'on peut entrer.** Les textes à l'écran suivent la langue de votre jeu.

**Nouveau dans la 1.4 :** la tour marche avec [Robot VI](https://github.com/romsito000/Robot-VI/releases/latest) **1.6**, et **n'a plus besoin de VI Emotes** : la scène de l'armure utilise les animations du mod. Sur l'héliport, tenez **Triangle / Y** (**F** au clavier) pour enlever l'armure. Si vous avez Robot VI, mettez les deux mods à jour ensemble. Vous avez déjà la tour ? Prenez le nouveau zip et relancez **Installer.cmd**.

**Nouveau dans la 1.3 :** un **garage sous la tour**, pour la scène du premier vol de [Robot VI](https://github.com/romsito000/Robot-VI/releases/latest) 1.5 : l'armure s'y réveille, survole la ville et se pose sur la terrasse (**Ctrl + O** en robot). Le garage n'existe que pendant la scène. L'avertissement de l'installateur sur VISE 1.2.1 s'affiche vraiment. Vous avez déjà la tour ? Prenez le nouveau zip et relancez **Installer.cmd**.

**Nouveau dans la 1.2.1** (seule l'installation change) : l'installateur ne demande plus ViceHook, dont la tour n'a pas besoin. Il trouve VISE quand le launcher Tequila 1.0 l'a installé, et montre la build trouvée. Nouveau aussi : le **[guide pour installer à la main](MANUAL-INSTALL.md)**.

*Les images de cette page sont des aperçus faits hors du jeu.*

## Ce qu'il y a dedans
- **Une tour solide** au bord de l'eau, au sud de Shoreline Park : suivez le point jaune sur la carte.
- **Un accueil** avec un grand escalier, un café et un ascenseur rond en verre.
- **Un dernier étage** avec salon, bar, atelier et armures exposées. On voit la ville à travers les vitres.
- **Une terrasse** avec un héliport, un salon autour du feu et un coin de recharge d'armures.
- **Avec [Robot VI](https://github.com/romsito000/Robot-VI)** (facultatif, c'est un autre mod) : posez-vous en robot sur l'héliport et tenez **Triangle / Y** (**F** au clavier) une demi-seconde. Des machines sortent du sol et retirent l'armure. **Ctrl + O** joue la scène du premier vol.

## Installer
Il vous faut une build de votre jeu avec :
- **[VISE](https://github.com/letilav0/VISE/releases/latest) 1.2.2 ou plus récent** (le fichier `VISE-Runner-Bundle-...-windows-x64.zip`) ;
- environ **1 Go** de place libre ;
- seulement pour la scène de l'armure et celle du premier vol : **[Robot VI](https://github.com/romsito000/Robot-VI/releases/latest) 1.6 ou plus récent**.

Ensuite :
1. Téléchargez **Tower-VI.zip** dans la [dernière version](https://github.com/romsito000/Tower-VI/releases/latest).
2. Clic droit sur le zip > **Extraire tout**. Ne lancez rien depuis l'intérieur du zip.
3. Fermez le jeu et double-cliquez sur **Installer.cmd**. Il montre les builds trouvées : choisissez celle où vous jouez. Si la vôtre n'y est pas, cliquez sur **Autre dossier...** ou glissez son dossier sur **Installer.cmd**.
4. Lancez le jeu et suivez le point jaune.

**Pour VODKA, Tequila, larp et les autres builds** qui ont VISE. Testée en jeu sur Tequila 1.0 (version native) pour l'instant, avec VISE 1.2.2, 1.2.5 et 1.3.0, et le jeu 1.0.2.1 : si vous l'essayez sur une autre build, dites-nous si ça marche dans les [Issues](https://github.com/romsito000/Tower-VI/issues). Les traductions et les dernières petites corrections n'ont été vérifiées que hors du jeu : si un texte s'affiche dans la mauvaise langue, signalez-le dans les Issues.

## Commandes
| Où | Clavier | Manette |
| --- | --- | --- |
| Dans l'ascenseur : dernier étage / terrasse / accueil | Flèche haut / droite / bas | Croix haut / droite / bas |
| Lumière de l'intérieur, plus / moins | Début / Fin | |
| Scène de l'armure (Robot VI), sur l'héliport | F tenu | Triangle / Y tenu |
| Passer la scène | Entrée | Rond / B |

## Langue
Les textes à l'écran sont en **français, anglais, espagnol, allemand, italien ou portugais**, selon la langue du jeu. Pour toute autre langue, ils sont en anglais. Pour en forcer une, changez la ligne `CHOIX` en haut de `scripts/lib/tower_langue.luau`. Les panneaux sur les murs et les écrans de la tour sont en anglais pour tout le monde.

## Bon à savoir
- Si vous êtes à l'endroit de la tour, elle vous demande de vous écarter avant d'apparaître.
- Le jeu plante si des scripts créent plus de 400 objets. La tour reste bien en dessous, mais un autre mod qui crée beaucoup d'objets à côté peut atteindre la limite.
- **Retirer :** fermez le jeu et lancez **Desinstaller.cmd**.

---

## Crédits / Credits
- Armures / armors: ["Iron Man"](https://sketchfab.com/3d-models/iron-man-69dde1ad49e94852984e3d83928efd65) by [Grant Riley](https://sketchfab.com/grandriley), [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/). Modifié / changed: see `licences/MODELE-3D.txt`.
- Son de la scene / scene sound: the terrace sound is made by the mod's author.
- Canapés, bureaux, plantes / sofas, desks, plants: the game's own objects, called by name. They are not included here.

**Gratuit, interdit à la vente / Free, not for sale.**
Mod de fan, non officiel : sans lien avec Marvel, Disney, Rockstar Games ou Take-Two. / Unofficial fan mod, not affiliated with or endorsed by Marvel, Disney, Rockstar Games or Take-Two.
