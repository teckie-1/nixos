# Proton dev shell: nix develop ~/.nixos-config#proton
# The Wine prefix is created in whatever folder you run it from.
# Run install-git inside the shell if a Windows app needs Git.
{ nixpkgs }:
let
  pkgs = import nixpkgs {
    system = "x86_64-linux";
    config.allowUnfree = true;
  };
  portableGit = pkgs.fetchurl {
    url = "https://github.com/git-for-windows/git/releases/download/v2.56.0.windows.4/PortableGit-2.56.0.4-64-bit.7z.exe";
    sha256 = "b1f3e52216e2ed6882d1bebfd4d3fdf319bec40d2edbbf9fd26ec4fd3fce7ed1";
  };
in pkgs.mkShell {
  packages = with pkgs; [ umu-launcher winetricks mangohud git p7zip ];
  shellHook = ''
    export WINEPREFIX="$PWD/prefix"
    export PROTONPATH=GE-Proton
    export WINEPATH='C:\Git\cmd'

    install-git() {
      if [ ! -d "$WINEPREFIX/drive_c" ]; then
        umu-run wineboot -u
      fi
      7z x -y ${portableGit} -o"$WINEPREFIX/drive_c/Git" > /dev/null
      echo "Git installed in $WINEPREFIX"
    }

    echo "Proton shell ready - prefix: $WINEPREFIX"
  '';
}
