# Tower VI: install by hand

*Version française plus bas.*

Use this page if you want to place the files yourself, or if **Installer.cmd** does not work for you.

## Before you start
1. Install [VISE](https://github.com/letilav0/VISE/releases/latest) **1.2.2 or newer**. The tower does not need ViceHook.
2. Close the game, and its launcher.
3. Extract the whole **Tower-VI.zip**. You need about 1 GB of free space.

## Copy the files
Open `Tower-VI\fichiers\jeu`. It holds two folders, `mods` and `scripts`. Copy both into your build's folder, the one that holds `tequila.exe`, `vodka.exe`, `larp.exe`... Windows asks to merge the folders: accept.

**On Tequila, look for `native\vise_core.dll` in your build's folder.** If it is there, VISE was installed by the Tequila launcher: copy `mods` and `scripts` into `native` as well.

Without [VI Emotes](https://github.com/skicarver522/VI-Emotes/releases), do not copy `scripts\vi_emotes`.

Start the game and follow the yellow dot on the map, by the water, south of Shoreline Park.

## If something is wrong
- **"ViceHook is missing":** that was a mistake of the older installers. Take the latest Tower-VI.zip.
- **No tower where the yellow dot is (Tequila, native version):** VISE 1.2.1 has a known problem there. Get VISE 1.2.2 or newer. If VISE came from the Tequila launcher, drop the VISE zip on the launcher's Mods page, then copy the files again. Still nothing? Open an [issue](https://github.com/romsito000/Tower-VI/issues) with your `vise.log`.

## Remove by hand
Delete the files that start with `tower` in `mods\stream\addon`, `scripts`, `scripts\lib` and `scripts\vi_emotes\poses`, and `scripts\voltage_sons\voltage_terrasse.wav`. Do the same in `native` if you copied them there.

---

# Tower VI : installer à la main

Pour placer les fichiers vous-même, ou si **Installer.cmd** ne marche pas chez vous.

## Avant de commencer
1. Installez [VISE](https://github.com/letilav0/VISE/releases/latest) **1.2.2 ou plus récent**. La tour n'a pas besoin de ViceHook.
2. Fermez le jeu et son launcher.
3. Décompressez tout **Tower-VI.zip**. Il faut environ 1 Go de place libre.

## Copier les fichiers
Ouvrez `Tower-VI\fichiers\jeu`. Il contient deux dossiers, `mods` et `scripts`. Copiez les deux dans le dossier de votre build, celui qui contient `tequila.exe`, `vodka.exe`, `larp.exe`... Windows propose de fusionner les dossiers : acceptez.

**Sur Tequila, cherchez `native\vise_core.dll` dans le dossier de votre build.** S'il y est, VISE a été installé par le launcher Tequila : copiez aussi `mods` et `scripts` dans `native`.

Sans [VI Emotes](https://github.com/skicarver522/VI-Emotes/releases), ne copiez pas `scripts\vi_emotes`.

Lancez le jeu et suivez le point jaune sur la carte, au bord de l'eau, au sud de Shoreline Park.

## Si quelque chose ne va pas
- **« Il manque ViceHook » :** c'était une erreur des anciens installateurs. Prenez le dernier Tower-VI.zip.
- **Pas de tour à l'endroit du point jaune (Tequila, version native) :** VISE 1.2.1 y a un problème connu. Prenez VISE 1.2.2 ou plus récent. Si VISE vient du launcher Tequila, glissez le zip de VISE dans la page Mods du launcher, puis recopiez les fichiers. Toujours rien ? Ouvrez une [issue](https://github.com/romsito000/Tower-VI/issues) avec votre `vise.log`.

## Retirer à la main
Supprimez les fichiers qui commencent par `tower` dans `mods\stream\addon`, `scripts`, `scripts\lib` et `scripts\vi_emotes\poses`, et `scripts\voltage_sons\voltage_terrasse.wav`. Faites pareil dans `native` si vous les y avez copiés.
