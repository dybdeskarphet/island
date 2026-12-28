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

    # Freeform, and described in the docs only: nothing here changes when a setting does.
    settings = lib.mkOption {
      type = json.type;
      default = { };
      example = {
        auto-hide = true;
        columns = 4;
        modules.memory.alert = {
          above = 80;
          title = "Memory is at {value}%";
        };
      };
      description = ''
        Anything {file}`$XDG_CONFIG_HOME/island/config.json` takes, written there as it is. The
        project's wiki lists the settings.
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
