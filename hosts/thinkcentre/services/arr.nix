{ ... }:
{
  users.groups.media = { };
  users.users.admin.extraGroups = [ "media" ];

  # 1TB T7 SSD; nofail so the box still boots without it
  fileSystems."/srv/media" = {
    device = "/dev/disk/by-uuid/cdaadbd9-653b-4ad8-85f1-38b4788df06c";
    fsType = "ext4";
    options = [ "nofail" "x-systemd.device-timeout=10s" ];
  };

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
  services.seerr = { enable = true; openFirewall = true; };
}
