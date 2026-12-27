{ ... }:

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
}
