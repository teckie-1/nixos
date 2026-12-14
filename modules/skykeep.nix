{ pkgs, ... }:
{
    nixpkgs.overlays = [
      (final: prev: { skykeep = prev.callPackage ../pkgs/skykeep.nix {}; })
    ];

    environment.systemPackages = [ pkgs.skykeep ];
  }
