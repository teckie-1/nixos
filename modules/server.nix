# Shared by every headless server
{ lib, pkgs, ... }:

{
  imports = [ ./alerts.nix ];

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = lib.mkDefault "no";
    };
  };

  environment.systemPackages = with pkgs; [ git tree wget ];
  programs.neovim = { enable = true; defaultEditor = true; };
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
}
