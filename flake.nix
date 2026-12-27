{
  description = "Dynamic Island style bar for niri";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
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
        default = pkgs.stdenv.mkDerivation {
          pname = "island";
          version = "0.1.0";
          src = ./.;

          nativeBuildInputs = with pkgs; [
            meson
            ninja
            pkg-config
            vala
            glib
            wrapGAppsHook4
          ];
          buildInputs = with pkgs; [
            gtk4
            gtk4-layer-shell
            json-glib
          ];

          nativeCheckInputs = [ pkgs.vala-lint ];
          doCheck = true;
          meta.mainProgram = "island";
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
      });
    };
}
