{ config, pkgs, lib, ... }:

let
  ns = "airvpn";
  webPort = 8080;
  # Must match the port you reserve in AirVPN's Client Area -> Forwarded ports
  torrentPort = 32544;
  resolv = pkgs.writeText "airvpn-resolv.conf" "nameserver 10.128.0.1\n";
  confine = {
    NetworkNamespacePath = "/run/netns/${ns}";
    BindReadOnlyPaths = [ "${resolv}:/etc/resolv.conf" ];
    # nscd's unix socket would otherwise resolve DNS outside the tunnel
    InaccessiblePaths = [ "-/run/nscd" ];
  };
in
{
  systemd.services."netns-${ns}" = {
    description = "Network namespace for AirVPN";
    before = [ "wireguard-${ns}.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = [
        "${pkgs.iproute2}/bin/ip netns add ${ns}"
        "${pkgs.iproute2}/bin/ip -n ${ns} link set lo up"
      ];
      ExecStop = "${pkgs.iproute2}/bin/ip netns del ${ns}";
    };
  };

  networking.wireguard.interfaces.${ns} = {
    # Copy these from the AirVPN WireGuard config file
    ips = [ "10.172.34.112/32" ];                  # Address (IPv4)
    mtu = 1320;                               # MTU
    privateKeyFile = "/etc/wireguard/airvpn.key";
    interfaceNamespace = ns;
    peers = [{
      name = "airvpn";
      publicKey = "PyLCXAQT8KkM4T+dUsOQfn+Ub3pGxfGlxkIApuig+hk=";
      presharedKeyFile = "/etc/wireguard/airvpn.psk";
      endpoint = "213.152.161.151:1637";         # Endpoint
      allowedIPs = [ "0.0.0.0/0" ];
      persistentKeepalive = 15;
    }];
  };

  systemd.services."wireguard-${ns}" = {
    requires = [ "netns-${ns}.service" ];
    after = [ "netns-${ns}.service" ];
  };

  services.qbittorrent = {
    enable = true;
    webuiPort = webPort;
    torrentingPort = torrentPort;
  };

  systemd.services.qbittorrent = {
    bindsTo = [ "netns-${ns}.service" ];
    requires = [ "wireguard-${ns}.service" ];
    after = [ "netns-${ns}.service" "wireguard-${ns}.service" ];
    serviceConfig = confine // {
      PrivateUsers = lib.mkForce false;
      UMask = "0002";
    };
  };

  # Forward localhost:8080 on the host to the web UI inside the namespace
  systemd.sockets.qbittorrent-proxy = {
    wantedBy = [ "sockets.target" ];
    listenStreams = [
      "127.0.0.1:${toString webPort}"
      "192.168.0.71:${toString webPort}"
    ];
    # bind even if the LAN address isn't up yet at boot
    socketConfig.FreeBind = true;
  };

  # allow it on the wired interface only
  networking.firewall.interfaces.enp7s0.allowedTCPPorts = [ webPort ];

  systemd.services.qbittorrent-proxy = {
    requires = [ "qbittorrent.service" "qbittorrent-proxy.socket" ];
    after = [ "qbittorrent.service" "qbittorrent-proxy.socket" ];
    serviceConfig = {
      ExecStart = "${config.systemd.package}/lib/systemd/systemd-socket-proxyd 127.0.0.1:${toString webPort}";
      NetworkNamespacePath = "/run/netns/${ns}";
      DynamicUser = true;
    };
  };

  systemd.tmpfiles.rules = [ "d /srv/torrents 2775 qbittorrent users -" ];
}
