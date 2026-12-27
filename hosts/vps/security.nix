{ pkgs, ... }:

let
  certbot = pkgs.certbot.withPlugins (p: [ p.certbot-dns-cloudflare ]);
in
{
  # sshd jail is on by default
  services.fail2ban = {
    enable = true;
    jails.znc-adminlog.settings = {
      enabled = true;
      filter = "znc-adminlog";
      backend = "auto";
      logpath = "/opt/znc/data/moddata/adminlog/znc.log";
      port = 6697;
      # ZNC is published by Docker, so the ban has to go in Docker's chain
      action = "iptables-allports[chain=DOCKER-USER]";
      maxretry = 4;
      bantime = "1h";
      findtime = "10m";
    };
  };
  environment.etc."fail2ban/filter.d/znc-adminlog.conf".source = ./znc-adminlog.conf;
  systemd.services.fail2ban.after = [ "docker.service" ];

  # ZNC certificate: same certbot setup, /etc/letsencrypt comes back from the backup
  environment.systemPackages = [ certbot ];
  systemd.services.certbot-renew = {
    description = "Renew Let's Encrypt certificates";
    wants = [ "network-online.target" ];
    after = [ "network-online.target" "docker.service" ];
    path = [ certbot pkgs.docker ]; # the deploy hook restarts the znc container
    serviceConfig.Type = "oneshot";
    script = "certbot renew --quiet";
  };
  systemd.timers.certbot-renew = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*-*-* 00,12:00";
      RandomizedDelaySec = "1h";
      Persistent = true;
    };
  };
}
