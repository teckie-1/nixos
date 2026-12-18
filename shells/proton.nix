# Proton dev shell: nix develop ~/.nixos-config#proton
# The Wine prefix is created in whatever folder you run it from.
{ nixpkgs }:
let
  pkgs = import nixpkgs {
    system = "x86_64-linux";
    config.allowUnfree = true;
  };
in pkgs.mkShell {
  packages = with pkgs; [ umu-launcher winetricks mangohud git ];
  shellHook = ''
    export WINEPREFIX="$PWD/prefix"
    export PROTONPATH=GE-Proton
    echo "Proton shell ready - prefix: $WINEPREFIX"
  '';
}
