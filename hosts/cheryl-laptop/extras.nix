{ config, pkgs, ... }:
{
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Apps: GNOME Software + Flathub, auto-updated weekly
  services.flatpak.enable = true;
  services.flatpak.update.auto = {
    enable = true;
    onCalendar = "weekly";
  };

  environment.systemPackages = with pkgs; [ git rustdesk ];

  # SSH: keys only
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
    };
  };

  users.users.root.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGsTUFEZmCmOFWK4/IIFszNYGnFjEjbY5zmIAME4jyW2 yubikey-1"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIC4eoz7dCBcU3Ai0eC5ewBvZbVDO8Q8Cb4OrL2/NIq2O yubikey-2"
  ];

  # OS: pulls YOUR repo nightly, applies right away (kernel on next boot)
  system.autoUpgrade = {
    enable = true;
    flake = "github:teckie-1/nixos#cheryl-laptop";
    dates = "04:00";
    randomizedDelaySec = "5min";
    operation = "switch";
  };

  # Stay awake on AC so remote access keeps working (screen can still blank)
  programs.dconf.profiles = let
    stayAwake = {
      lockAll = true;
      settings."org/gnome/settings-daemon/plugins/power".sleep-inactive-ac-type = "nothing";
    };
  in {
    user.databases = [ stayAwake ];
    gdm.databases = [ stayAwake ];  # login screen suspends too
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };
}
