Island needs [niri](https://github.com/YaLTeR/niri) and a [Nerd Font](https://www.nerdfonts.com) for
the icons of its ready-made modules. Wi-Fi needs [iwd](https://iwd.wiki.kernel.org), Bluetooth needs
BlueZ and the battery needs UPower. Without one of those its module stays away.

## Try it

```sh
nix run github:dybdeskarphet/island
```

## Home Manager

```nix
{
  inputs.island.url = "github:dybdeskarphet/island";
}
```

```nix
{ inputs, ... }:
{
  imports = [ inputs.island.homeModules.default ];

  programs.island = {
    enable = true;
    systemd.enable = true;
    settings.auto-hide = true;   # config.json
    style = "";                  # CSS added to the default look
  };
}
```

The island is also a notification daemon. Stop mako or dunst, or set
`settings.modules.notification.enabled = false` to keep yours.
