# fleshfetch

fleshfetch is a free, open-source incremental clicker game and Python modding framework built with PySide6, Qt6, and QML. It is available for Windows, Linux, and Android. <sub>(Also known as Flesh Clicker. I'm putting this here for google crawlers. Please.)</sub>

Collect flesh, purchase upgrades, build click streaks, open crates, collect equipment and cosmetic skins, and rebirth to earn Flesh Tokens.

The base game is Mod #1. Developers can create their own mods and extend the game using the Python modding API.

I used to call this a joke, but I'm not so sure anymore.

This game is **IN DEVELOPMENT**.

## Download fleshfetch

- [Download fleshfetch 1.5.0](https://github.com/xtexecute/fleshfetch/releases/tag/v1.5.0) for Windows, Debian, or source.
- [Download fleshfetch 1.5.0 - Android prerelease 1](https://github.com/xtexecute/fleshfetch/releases/tag/v1.5.0-android.1) for Android.
- [Arch Linux (AUR)](https://aur.archlinux.org/packages/fleshfetch).
- [All releases](https://github.com/xtexecute/fleshfetch/releases).

Older saves still load. Mods that use GTK widgets need to switch to the [Qt API](docs/mod_ui.md).

Please report bugs in [Issues](https://github.com/xtexecute/fleshfetch/issues).

## Features

- Incremental clicker gameplay with upgrades and click streaks.
- 52 cosmetic skins, including animated skins.
- 16 pieces of equipment.
- Collectible crates, temporary potions, and run-specific upgrades.
- Rebirth progression with Flesh Tokens.
- Achievements and leaderboards.
- Extensible Python modding API.
- In-game developer console.
- Save management.
- Discord Rich Presence support on desktop.
- Cross-platform Qt interface.
- Free and open-source under the MIT license.

## Supported platforms

| Platform | Distribution | Status |
|---|---|---|
| Windows x64 | ZIP | Stable |
| Arch Linux | AUR | Available |
| Debian 13 | DEB | Stable |
| Android 9–15 (ARM64) | APK | Prerelease |
| Python source | Source archive | Available |

## Branches

- [`main`](https://github.com/xtexecute/fleshfetch/tree/main): Stable releases.
- [`experimental`](https://github.com/xtexecute/fleshfetch/tree/experimental): Changes that have passed basic testing and are ready for wider testing.
- [`bleeding-edge`](https://github.com/xtexecute/fleshfetch/tree/bleeding-edge): The newest available code. Every in-progress change may be committed here, so it may be incomplete, broken, or unable to launch.
- [`android`](https://github.com/xtexecute/fleshfetch/tree/android): Android development and mobile builds.

Changes move from `bleeding-edge` to `experimental`, then from `experimental` to `main` when they are ready. Experimental builds are published as prereleases. Use the experimental bug report form for experimental and bleeding-edge builds.

## Installation and running fleshfetch

### Windows

Download and extract the Windows release ZIP, then run `fleshfetch.exe` from its `fleshfetch` folder.

### Arch Linux

Install fleshfetch from the [Arch User Repository (AUR)](https://aur.archlinux.org/packages/fleshfetch), then run `fleshfetch`.

### Debian 13

Download the `.deb` package from the release page and install it:

```bash
sudo apt install ./fleshfetch_1.5.0-1_all.deb
```

Then run `fleshfetch`.

### Android

Download the APK from the [Android release page](https://github.com/xtexecute/fleshfetch/releases/tag/v1.5.0-android.1) and open it on your device to install it.

The Android version supports 64-bit ARM (ARM64-v8a) devices running Android 9 through 15 and uses a portrait-oriented Qt interface.

Android builds are currently in prerelease. If you encounter a bug, please include your device model, Android version, and what you were doing when the issue occurred.

### Running from source

Clone the repository:

```bash
git clone https://github.com/xtexecute/fleshfetch.git
cd fleshfetch
```

Install the required Python dependencies:

```bash
pip install -r requirements-qt.txt
```

Run the game:

```bash
python main.py
```

### Command-line options

Run `fleshfetch --info` for the terminal save and mod browser.

Run `fleshfetch --version` to check the installed version.

## Modding

fleshfetch is both an incremental clicker game and a Python modding framework. The base game itself is implemented as Mod #1.

The modding API allows developers to add custom gameplay mechanics, run goals, rewards, crates, equipment, skins, settings, and user interface elements.

Mod authors can find documentation here:

- [Current mod API](docs/mod_ui.md)
- [Live surfaces](docs/mod_surfaces.md)

### Android modding

On Android, open **Settings > Import mod** to import a mod from a ZIP archive or folder.

Mods execute Python code, so only install mods from sources you trust. Mods that depend on desktop-specific features may not work on Android.

### GTK compatibility

Starting with fleshfetch 1.5.0, the GTK4 frontend and compatibility widgets have been removed. Mods that use GTK widgets must migrate to the [Qt modding API](docs/mod_ui.md).

## Frequently asked questions

### What is fleshfetch?

fleshfetch is an open-source incremental clicker game and Python modding framework built using Qt6, QML, and PySide6. Players collect flesh, purchase upgrades, unlock equipment and cosmetic skins, and progress through rebirths.

### Is fleshfetch free?

Yes. fleshfetch is free to download and play. Its source code is available under the MIT license.

### Can I play fleshfetch on Android?

Yes. The Android prerelease supports 64-bit ARM devices running Android 9 through 15. The APK is available through GitHub Releases.

### Can I play fleshfetch on Linux?

Yes. fleshfetch is available through the Arch User Repository, as a Debian 13 package, and as Python source code.

### Does fleshfetch support mods?

Yes. fleshfetch has a Python modding API that allows developers to create custom content, gameplay mechanics, equipment, skins, and user interface elements. Mod importing is also supported on Android.

### Will my older saves work with fleshfetch 1.5.0?

Yes. Older saves still load in fleshfetch 1.5.0.

### Is fleshfetch related to fastfetch?

No. fleshfetch is an incremental clicker game and Python modding framework. fastfetch is a system information utility.

## Changelog

See the [changelog](CHANGELOG.md) for recent releases, new features, bug fixes, and compatibility changes.

## Bug reports

Report bugs, crashes, and other issues through [GitHub Issues](https://github.com/xtexecute/fleshfetch/issues).

When reporting a bug, include your fleshfetch version, operating system, and steps to reproduce the issue.

Use the experimental bug report form for experimental and bleeding-edge builds.

## License

fleshfetch is distributed under the [MIT License](LICENSE).

Third-party assets are distributed under their respective licenses.

<br><br><br><br><br><br>

<sub>The flesh image is by Sifat Wizard via Vecteezy.</sub><br>
<sub>The Bitcrush click and glass-crack sounds use Kenney's [UI Audio](https://kenney.nl/assets/ui-audio) and [Impact Sounds](https://kenney.nl/assets/impact-sounds) packs (CC0).</sub><br>
<sub>Blacksmith's hammer hit is an isolated strike from Hansjoerg Malthaner's [Smithing Sound](https://opengameart.org/content/smithing-sound) ([CC BY 3.0](https://creativecommons.org/licenses/by/3.0/)). It was trimmed and faded for the game.</sub><br>
<sub>Mint's leaf rustle is "Foliage04.wav" from Antoine Goumain's [Nature Sounds Pack](https://opengameart.org/content/nature-sounds-pack) ([CC-BY 4.0](https://creativecommons.org/licenses/by/4.0/)). The game uses the recording unmodified.</sub><br>
<sub>Squeaky Toy uses "squeak toy - squeak2.wav" by bart from [Squeak toy sounds](https://opengameart.org/content/squeak-toy-sounds) (CC0).</sub><br>
<sub>Cat's meow was rendered with the MIT-licensed [MeowSynth recreation](https://github.com/mcardonaserrano/meowsynth-mpc) by mcardonaserrano, based on the original MeowSynth by KNOBSTER.</sub>
