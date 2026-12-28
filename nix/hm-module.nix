# Home Manager module for programs.island. `flake` is this project's own flake.
flake:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.island;
  json = pkgs.formats.json { };
  target = config.wayland.systemd.target;
in
{
  options.programs.island = {
    enable = lib.mkEnableOption "the Island bar";

    package = lib.mkOption {
      type = lib.types.package;
      default = flake.packages.${pkgs.stdenv.hostPlatform.system}.default;
      defaultText = lib.literalExpression "island.packages.\${system}.default";
      description = "The Island package to use.";
    };

    settings = lib.mkOption {
      type = json.type;
      default = { };
      example = {
        idle = [
          "workspaces"
          "clock"
        ];
        auto-hide = true;
        monitors = [ "eDP-1" ];
      };
      description = ''
        Written to {file}`$XDG_CONFIG_HOME/island/config.json`. Settings and their defaults:
        margin-top (6), idle ([ "workspaces" "clock" ]), expanded (module names placed into a
        grid, [ "clock" "date" "media" "volume" "brightness" "microphone" "output" "title" ]),
        popups ([ "volume" "brightness" "microphone" "media" "battery" "bluetooth" "wifi" ]), popup-ms (1500), popup-width (420), icon-theme (Adwaita), blur (true), blur-corner (18), blur-corner-open (24), modules.notification (the daemon), backlight (first
        found), columns (4), cell-size (76), gap (8), modules (settings of built-in modules and
        definitions of your own, see the project's wiki),
        monitors ([ ], meaning all), auto-hide (false), show-when-empty (true: with auto-hide,
        stay out on a screen with no window), hotspot-width (0, meaning the pill's width),
        hotspot-height (2), hide-delay-ms (600), close-delay-ms (500, 0 to stay open),
        fill-pages (false), animation ({ stiffness = 300; damping = 26; }).
      '';
    };

    style = lib.mkOption {
      type = lib.types.lines;
      default = "";
      description = "CSS added on top of the default look.";
    };

    systemd.enable = lib.mkEnableOption "running Island as a systemd user service";
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ cfg.package ];

    xdg.configFile."island/config.json" = lib.mkIf (cfg.settings != { }) {
      source = json.generate "island-config.json" cfg.settings;
    };

    xdg.configFile."island/style.css" = lib.mkIf (cfg.style != "") {
      text = cfg.style;
    };

    systemd.user.services.island = lib.mkIf cfg.systemd.enable {
      Unit = {
        Description = "Island bar";
        PartOf = [ target ];
        After = [ target ];
        ConditionEnvironment = "WAYLAND_DISPLAY";
      };
      Service = {
        ExecStart = lib.getExe cfg.package;
        Restart = "on-failure";
      };
      Install.WantedBy = [ target ];
    };
  };
}
