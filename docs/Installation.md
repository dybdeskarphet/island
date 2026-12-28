## What you need

- [niri](https://github.com/YaLTeR/niri)
- A [Nerd Font](https://www.nerdfonts.com), for the icons of the ready-made modules. Without one
  they show as boxes. "Symbols Nerd Font" is enough
- For some modules: [iwd](https://iwd.wiki.kernel.org) for Wi-Fi (not NetworkManager), BlueZ for
  Bluetooth and UPower for the battery. Without one of these its module stays away

## Arch, Debian and Fedora

Download the package from the [latest release](https://github.com/dybdeskarphet/island/releases/latest):

| Distribution | Install |
|---|---|
| Arch | `sudo pacman -U island-*.pkg.tar.zst` |
| Debian 13 | `sudo apt install ./island_*.deb` |
| Fedora | `sudo dnf install ./island-*.rpm` |

The packages are for x86_64. From the release after 0.1.0 on, each is signed by the workflow that
built it, which the [GitHub CLI](https://cli.github.com) can check:

```sh
gh attestation verify <package file> --repo dybdeskarphet/island
```

To start the island with your session:

```sh
systemctl --user enable --now island
```

Or, without systemd, add `spawn-at-startup "island"` to niri's config.

The font on Arch is `ttf-nerd-fonts-symbols`. On Debian and Fedora, download "Symbols Only" from
[nerdfonts.com](https://www.nerdfonts.com/font-downloads), unpack it into
`~/.local/share/fonts` and run `fc-cache`.

## Nix

To try it without installing:

```sh
nix run github:dybdeskarphet/island
```

CI puts its x86_64 builds in a [Cachix cache](https://dybdeskarphet.cachix.org), which saves
compiling. `nix run` asks whether to use it, and Nix only takes the answer from a
[trusted user](https://nix.dev/manual/nix/latest/command-ref/conf-file#conf-trusted-users). With
Home Manager, or to set it once, add it to your NixOS configuration:

```nix
nix.settings = {
  extra-substituters = [ "https://dybdeskarphet.cachix.org" ];
  extra-trusted-public-keys = [
    "dybdeskarphet.cachix.org-1:UaYEB7vtJsZOZBQPDy/wz7BPwadZhUsTrafpsqO3eaY="
  ];
};
```

The cache is of no use if you make the island's `nixpkgs` input follow yours, as that builds
something else.

With Home Manager:

```nix
# flake.nix
inputs.island.url = "github:dybdeskarphet/island";
```

```nix
# your Home Manager configuration
{ inputs, ... }:
{
  imports = [ inputs.island.homeModules.default ];

  programs.island = {
    enable = true;
    systemd.enable = true;      # start it with your session
    settings.auto-hide = true;  # config.json
    style = "";                 # CSS added to the default look
  };
}
```

`settings` takes anything [`config.json`](Configuration) does.

## Notifications

The island is a notification daemon. Stop mako or dunst, and it takes over. To keep yours, put
this in `config.json`:

```json
{ "modules": { "notification": { "enabled": false } } }
```

## Building it yourself

`packaging/build.sh` in the repository builds the packages, and lists what each distribution
needs to build them. With Nix, `nix build` is all it takes.
