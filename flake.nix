{
  description = "Dynamic Island style bar for niri";

  # Where CI puts what it builds, so that `nix run` needn't compile. Nix asks before using it.
  nixConfig = {
    extra-substituters = [ "https://dybdeskarphet.cachix.org" ];
    extra-trusted-public-keys = [
      "dybdeskarphet.cachix.org-1:UaYEB7vtJsZOZBQPDy/wz7BPwadZhUsTrafpsqO3eaY="
    ];
  };

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  # Audio and media libraries. nixpkgs no longer packages them.
  inputs.astal = {
    url = "github:aylur/astal";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    {
      self,
      nixpkgs,
      astal,
    }:
    let
      forAllSystems =
        f:
        nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ] (
          system: f nixpkgs.legacyPackages.${system}
        );
    in
    {
      homeModules.default = import ./nix/hm-module.nix self;

      packages = forAllSystems (pkgs: {
        default =
          let
            libraries = astal.packages.${pkgs.stdenv.hostPlatform.system};
            # It asks every player for its position each second, which nothing here shows.
            mpris = libraries.mpris.overrideAttrs (old: {
              postPatch = (old.postPatch or "") + ''
                substituteInPlace src/player.vala --replace-fail "init_position_poll();" ""
              '';
            });
          in
          pkgs.stdenv.mkDerivation {
            pname = "island";
            version = pkgs.lib.trim (builtins.readFile ./VERSION);
            src = ./.;

            nativeBuildInputs = with pkgs; [
              meson
              ninja
              pkg-config
              vala
              glib
              wrapGAppsHook4
              wayland-scanner
            ];
            buildInputs = with pkgs; [
              gtk4
              gtk4-layer-shell
              wayland
              json-glib
              # The Astal libraries list these as their own dependencies.
              wireplumber
              pipewire
              libsoup_3
              # TLS for libsoup: album art is often an https address.
              glib-networking
              libraries.wireplumber
              mpris
            ];

            nativeCheckInputs = [ pkgs.vala-lint ];
            doCheck = true;
            meta = {
              license = pkgs.lib.licenses.gpl3Plus;
              mainProgram = "island";
            };
          };
      });

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          inputsFrom = [ self.packages.${pkgs.stdenv.hostPlatform.system}.default ];
          packages = with pkgs; [
            vala-language-server
            vala-lint
            nixfmt
          ];
        };
        # For tests/sandbox: a compositor inside a compositor, and what drives it.
        sandbox = pkgs.mkShell {
          packages = with pkgs; [
            niri
            sway
            grim
            wtype
            dbus
            libnotify
            imagemagick # for the README's pictures
            pipewire
            wireplumber
            vala
            pkg-config
            (python3.withPackages (python: [ python.pywayland ]))
          ];
          buildInputs = [ pkgs.glib ];
          WAYLAND_XML = "${pkgs.wayland-scanner}/share/wayland/wayland.xml";
          WLR_PROTOCOLS = "${pkgs.wlr-protocols}/share/wlr-protocols";
        };
      });
    };
}
