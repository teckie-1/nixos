{ pkgs, modulesPath, ... }:

{
  imports = [
    (modulesPath + "/profiles/qemu-guest.nix")
    ./disko.nix
    ./security.nix
  ];

  boot.loader.grub.enable = true; # disko sets the device

  networking.hostName = "vps";
  time.timeZone = "Europe/Berlin"; # same clock as the Ubuntu install

  # Static networking, copied from netplan
  networking.useDHCP = false;
  systemd.network.enable = true;
  systemd.network.networks."10-wan" = {
    matchConfig.MACAddress = "00:50:56:68:00:dd";
    address = [ "209.145.63.234/20" "2605:a140:2363:4976::1/64" ];
    routes = [
      { Gateway = "209.145.48.1"; }
      { Gateway = "fe80::1"; GatewayOnLink = true; }
    ];
    dns = [ "195.179.224.53" "209.126.15.53" ];
  };

  # WireGuard: put the old private key in /etc/wireguard/private.key
  networking.wg-quick.interfaces.wg0 = {
    address = [ "10.99.0.2/24" ];
    listenPort = 51820;
    privateKeyFile = "/etc/wireguard/private.key";
    peers = [{
      publicKey = "iyZQzh//H67oBkxidkJqUWpwDwxTwv9RBiyMsQjS8n4=";
      allowedIPs = [ "10.99.0.1/32" "192.168.0.0/24" "10.7.0.0/24" ];
    }];
  };

  # Same ports ufw allowed. Docker-published ports bypass this, as with ufw.
  networking.firewall = {
    enable = true;
    allowedTCPPorts = [ 22 80 443 6697 21115 21116 21117 ];
    allowedUDPPorts = [ 21116 51820 ];
  };

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "prohibit-password";
    };
  };
  users.users.root.openssh.authorizedKeys.keyFiles = [ ./authorized_keys ];
  # Password for Contabo's VNC console only (SSH stays key-only)
  users.users.root.hashedPasswordFile = "/etc/root-password-hash";

  # Containers stay on Docker Compose
  virtualisation.docker.enable = true;
  # Ports bound to 10.99.0.2 need WireGuard up first
  systemd.services.docker = {
    after = [ "wg-quick-wg0.service" ];
    wants = [ "wg-quick-wg0.service" ];
  };

  # Nightly restic backup to B2
  systemd.services.vps-backup = {
    description = "VPS backup to Backblaze B2";
    wants = [ "network-online.target" ];
    after = [ "network-online.target" "docker.service" ];
    path = with pkgs; [ restic sqlite docker ];
    serviceConfig.Type = "oneshot";
    script = builtins.readFile ./vps-backup.sh;
  };
  systemd.timers.vps-backup = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*-*-* 10:00";
      RandomizedDelaySec = "15m";
      Persistent = true;
    };
  };

  environment.systemPackages = with pkgs; [ git restic sqlite tree wget ];
  programs.neovim = { enable = true; defaultEditor = true; };
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  system.stateVersion = "26.11";
}
