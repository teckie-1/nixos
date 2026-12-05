{ config, pkgs, ... }:
{
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Apps: Bazaar + Flathub, auto-updated weekly
  services.flatpak.enable = true;
  services.flatpak.update.auto = {
    enable = true;
    onCalendar = "weekly";
  };

  environment.systemPackages = with pkgs; [ bazaar git rustdesk ];
  services.openssh.enable = true;

  # OS: pulls YOUR repo nightly, applies on next reboot
  system.autoUpgrade = {
    enable = true;
    flake = "git+https://git.teckie1.com/prime/nixos.git#cheryl-laptop";
    dates = "04:00";
    randomizedDelaySec = "45min";
    operation = "boot";
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };
}
