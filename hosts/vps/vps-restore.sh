#!/usr/bin/env bash
# Restore every service onto a freshly installed host. Needs /etc/restic/{env,password}.
# Usage: vps-restore.sh [snapshot-id]     (default: newest nightly backup)
set -euo pipefail
snap="${1:-latest}"

if [ -n "$(docker ps -aq)" ]; then
  echo "Containers already exist. This is only for a fresh install." >&2
  exit 1
fi

systemctl stop vps-backup.timer fail2ban
systemctl stop docker.socket docker.service
. /etc/restic/env
export XDG_CACHE_HOME=/var/cache

args=()
[ "$snap" = latest ] && args=(--tag vps)
rm -rf /var/lib/docker/volumes/backingFsBlockDev /var/lib/docker/volumes/metadata.db
restic restore "$snap" "${args[@]}" --target / \
  --include /opt --include /srv --include /var/lib/docker/volumes \
  --include /var/backups/dumps --include /etc/letsencrypt \
  --include /root/docker-networks.txt
# compose re-registers the volumes and keeps the restored data
rm -f /var/lib/docker/volumes/metadata.db
systemctl start docker.service

if [ -f /root/docker-networks.txt ]; then
  while read -r net; do
    [ -z "$net" ] || docker network create "$net"
  done < /root/docker-networks.txt
fi

# Nightly snapshots leave the raw database folders out. Note which are missing.
load_immich=false load_seafile=false load_demo=false
[ -d /srv/immich/postgres ] || load_immich=true
[ -d /srv/seafile/db ] || load_seafile=true
[ -d /var/lib/docker/volumes/teckie1-demo_postgres_data ] || load_demo=true

# immich goes first: vaultwarden's compose file joins immich_default
projects="immich/docker-compose.yml vaultwarden/docker-compose.yml forgejo/docker-compose.yml
  samba/docker-compose.yml znc/docker-compose.yml rustdesk/docker-compose.yml
  seafile/seafile-server.yml teckie1-demo/docker-compose.yml"
for f in $projects; do
  docker compose -f "/opt/$f" up --no-start
done

wait_for() {
  for _ in $(seq 90); do "$@" >/dev/null 2>&1 && return 0; sleep 2; done
  echo "Timed out waiting for: $*" >&2
  return 1
}

# load_pg <container> <dump>
load_pg() {
  local user
  docker start "$1"
  user=$(docker exec "$1" printenv POSTGRES_USER)
  wait_for docker exec "$1" pg_isready -h 127.0.0.1 -U "$user"
  sed "s/SELECT pg_catalog.set_config('search_path', '', false);/SELECT pg_catalog.set_config('search_path', 'public, pg_catalog', true);/g" \
    "/var/backups/dumps/$2" | docker exec -i "$1" psql -q -U "$user" -d postgres >/dev/null
}

if $load_immich; then load_pg immich_postgres immich.sql; fi
if $load_demo; then load_pg teckie1-demo-postgres-1 demo.sql; fi

if $load_seafile; then
  root_sql() { docker exec -i seafile-mysql sh -c 'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mariadb -uroot'; }
  docker start seafile-mysql
  wait_for docker exec seafile-mysql mariadb-admin ping -h 127.0.0.1
  root_sql < /var/backups/dumps/seafile.sql
  pw=$(docker inspect seafile --format '{{range .Config.Env}}{{println .}}{{end}}' |
    sed -n 's/^SEAFILE_MYSQL_DB_PASSWORD=//p')
  # the dump has no users, so recreate the one seafile logs in with
  {
    echo "CREATE USER IF NOT EXISTS 'seafile'@'%' IDENTIFIED BY '$pw';"
    echo "ALTER USER 'seafile'@'%' IDENTIFIED BY '$pw';"
    for db in ccnet_db seafile_db seahub_db; do
      echo "GRANT ALL PRIVILEGES ON $db.* TO 'seafile'@'%';"
    done
  } | root_sql
fi

failed=""
for f in $projects; do
  docker compose -f "/opt/$f" up -d || failed="$failed $f"
done

docker ps -a --format 'table {{.Names}}\t{{.Status}}'
if [ -n "$failed" ]; then
  echo "FAILED TO START:$failed" >&2
  exit 1
fi
systemctl start fail2ban vps-backup.timer
echo "RESTORE DONE"
