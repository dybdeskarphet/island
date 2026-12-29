# Changelog

Versions follow [Semantic Versioning](https://semver.org). Until 1.0, a new minor version may
change what `config.json` or `style.css` take.

## 0.2.0

- `island show` brings a hidden island out without opening it, for as long as the new `show-ms`
  setting says.

## 0.1.2

- The time no longer breaks into two lines as the island closes.
- No scrollbar flashes as the island opens.

## 0.1.1

- `temperature` uses the processor's sensor unless told otherwise, so its alert works on a fresh
  install, which no longer logs a warning.
- `nix run` can download the island from the project's Cachix cache instead of compiling it.
- Release packages are signed by the workflow that built them.

## 0.1.0

First release.

- A pill at the top of the screen that opens into a grid of modules, with auto-hide and several
  monitors.
- Volume, brightness, microphone, media, Wi-Fi (iwd), Bluetooth, battery, system stats, tray and
  calendar.
- Notification daemon with history and do not disturb.
- Your own tiles, sliders, lists and alerts from commands.
- Packages for Arch, Debian 13 and Fedora, and a Nix flake with a Home Manager module.
- Licensed under the GPL, version 3 or later.
