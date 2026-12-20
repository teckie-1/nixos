{ config, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../common.nix
    ../../modules/common-system.nix
  ];

  # NVMe + UEFI on this machine.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.initrd.kernelModules = [ "i915" ];

  networking.hostName = "t480";

  myconfig.kittyFontSize = 10.0;

  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;

  # Lock on lid close instead of suspending, so SSH/remote access stays up.
  services.logind.settings.Login.HandleLidSwitch = "lock";

  environment.systemPackages = [ pkgs.obs-studio ];
}
