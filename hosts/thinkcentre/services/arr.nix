{ ... }:
{
  users.groups.media = { };
  users.users.admin.extraGroups = [ "media" ];

  # shared media tree, group-writable so every service can hardlink/move
  systemd.tmpfiles.rules = [
    "d /srv/media            2775 root media - -"
    "d /srv/media/tv         2775 root media - -"
    "d /srv/media/movies     2775 root media - -"
    "d /srv/media/downloads  2775 root media - -"
  ];

  services.jellyfin   = { enable = true; openFirewall = true; group = "media"; };
  services.sonarr     = { enable = true; openFirewall = true; group = "media"; };
  services.radarr     = { enable = true; openFirewall = true; group = "media"; };
  services.bazarr     = { enable = true; openFirewall = true; group = "media"; };
  services.prowlarr   = { enable = true; openFirewall = true; };
  services.jellyseerr = { enable = true; openFirewall = true; };
}
