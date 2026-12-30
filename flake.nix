{
  description = "NixOS configuration for t480, titan, thinkcentre, and cheryl-laptop";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-flatpak.url = "github:gmodena/nix-flatpak";
    nix-packages.url = "github:DanielTallon/nix-packages";
    luciole.url = "github:noctalia-dev/luciole/cachix";
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hermes-agent.url = "github:NousResearch/hermes-agent";
    hermes-plugins = {
      url = "github:NousResearch/hermes-official-plugins";
      flake = false;
    };
  };

  outputs = { self, nixpkgs, nixpkgs-unstable, home-manager, lanzaboote, nix-flatpak, nix-packages, disko, luciole, sops-nix, hermes-agent, hermes-plugins, ... }: {
    devShells.x86_64-linux.proton = import ./shells/proton.nix { inherit nixpkgs; };

    nixosConfigurations.t480 = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = { inherit nixpkgs-unstable nix-packages luciole; };
      modules = [
        ./hosts/t480/configuration.nix
        home-manager.nixosModules.home-manager
      ];
    };

    nixosConfigurations.titan = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = { inherit nixpkgs-unstable nix-packages luciole; };
      modules = [
        ./hosts/titan/configuration.nix
        home-manager.nixosModules.home-manager
        lanzaboote.nixosModules.lanzaboote
      ];
    };

    nixosConfigurations.thinkcentre = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          ./hosts/thinkcentre/configuration.nix
        ];
      };

    nixosConfigurations.vps = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = { inherit nixpkgs-unstable hermes-plugins; };
      modules = [
        disko.nixosModules.disko
        sops-nix.nixosModules.sops
        hermes-agent.nixosModules.default
        ./hosts/vps/configuration.nix
      ];
    };

    nixosConfigurations.cheryl-laptop = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = { inherit nix-packages; };
      modules = [
        nix-flatpak.nixosModules.nix-flatpak
        ./hosts/cheryl-laptop/configuration.nix
        ./hosts/cheryl-laptop/extras.nix
        ./modules/skykeep.nix
        ./modules/common-system.nix
      ];
    };
  };
}
