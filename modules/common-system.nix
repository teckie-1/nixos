{ pkgs, nix-packages, ... }:

{
    boot.plymouth = {
        enable = true;
        theme = "nixos-chase-glitch";
        themePackages = [ nix-packages.packages.${pkgs.stdenv.hostPlatform.system}.plymouth-nixos-chase-glitch];
    };
    boot.kernelParams = [ "quiet" "splash" ];
    boot.consoleLogLevel = 0;
}
