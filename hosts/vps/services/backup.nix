# What this host backs up. The mechanics are in modules/restic-b2.nix
{ pkgs, ... }:

{
  imports = [ ../../../modules/restic-b2.nix ];

  services.alerts.units = [ "vps-backup" ];

  services.b2Backup = {
    enable = true;
    name = "vps-backup";
    tag = "vps";
    packages = [ pkgs.docker ];

    dumps = ''
      sqlite vaultwarden.sqlite3 /opt/vaultwarden/data/db.sqlite3
      sqlite forgejo.sqlite3     /opt/forgejo/data/forgejo.db
      sqlite rustdesk.sqlite3    /opt/rustdesk/data/db_v2.sqlite3
      sqlite hermes-state.sqlite3    /var/lib/hermes/.hermes/state.db
      sqlite hermes-kanban.sqlite3   /var/lib/hermes/.hermes/kanban.db
      sqlite hermes-projects.sqlite3 /var/lib/hermes/.hermes/projects.db

      dump immich.sql docker exec immich_postgres sh -c 'pg_dumpall --clean --if-exists -U "$POSTGRES_USER"'
      dump demo.sql   docker exec teckie1-demo-postgres-1 sh -c 'pg_dumpall --clean --if-exists -U "$POSTGRES_USER"'

      MYSQL_PWD="$(docker exec seafile printenv SEAFILE_MYSQL_DB_PASSWORD)"
      export MYSQL_PWD
      dump seafile.sql docker exec -e MYSQL_PWD seafile-mysql \
        mariadb-dump -h 127.0.0.1 --protocol=tcp -u seafile --single-transaction \
        --databases ccnet_db seafile_db seahub_db
      unset MYSQL_PWD
    '';

    paths = [ "/opt" "/srv" "/etc" "/root" "/var/lib/docker/volumes" "/var/lib/hermes" ];
    exclude = [
      "/opt/containerd"
      "/srv/immich/postgres"
      "/srv/immich/library/thumbs"
      "/srv/immich/library/encoded-video"
      "/srv/seafile/db"
      "/var/lib/docker/volumes/teckie1-demo_ollama_data"
      "/var/lib/docker/volumes/teckie1-demo_postgres_data"
      "/var/lib/docker/volumes/immich_model-cache"
      "/root/.cache"
      "/var/lib/hermes/.local/share/claude"
      "/var/lib/hermes/.cache"
      "/var/lib/hermes/.npm"
    ];
  };
}
