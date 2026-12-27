{ pkgs, ... }:

let
  certbot = pkgs.certbot.withPlugins (p: [ p.certbot-dns-cloudflare ]);
in
{
  # ZNC certificate: same certbot setup, /etc/letsencrypt comes back from the backup
  environment.systemPackages = [ certbot ];
  services.alerts.units = [ "certbot-renew" ];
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
