#!/usr/bin/env bash
# Nightly VPS backup to B2 with restic.
set -uo pipefail
umask 077
. /etc/restic/env
export XDG_CACHE_HOME=/var/cache

DUMPS=/var/backups/dumps
mkdir -p "$DUMPS"
failed=0

# dump <file> <command...>  (a failed dump keeps the previous good one)
dump() {
  local out="$DUMPS/$1"; shift
  if "$@" > "$out.tmp" && [ -s "$out.tmp" ]; then
    mv "$out.tmp" "$out"
  else
    echo "DUMP FAILED: $out" >&2; rm -f "$out.tmp"; failed=1
  fi
}

# sqlite <name> <database>
sqlite() {
  if [ ! -f "$2" ]; then echo "MISSING DATABASE: $2" >&2; failed=1; return; fi
  if sqlite3 "$2" ".timeout 30000" ".backup '$DUMPS/$1.tmp'"; then
    mv "$DUMPS/$1.tmp" "$DUMPS/$1"
  else
    echo "DUMP FAILED: $2" >&2; rm -f "$DUMPS/$1.tmp"; failed=1
  fi
}

sqlite vaultwarden.sqlite3 /opt/vaultwarden/data/db.sqlite3
sqlite forgejo.sqlite3     /opt/forgejo/data/forgejo.db
sqlite rustdesk.sqlite3    /opt/rustdesk/data/db_v2.sqlite3

dump immich.sql docker exec immich_postgres sh -c 'pg_dumpall --clean --if-exists -U "$POSTGRES_USER"'
dump demo.sql   docker exec teckie1-demo-postgres-1 sh -c 'pg_dumpall --clean --if-exists -U "$POSTGRES_USER"'

MYSQL_PWD="$(docker exec seafile printenv SEAFILE_MYSQL_DB_PASSWORD)"
export MYSQL_PWD
dump seafile.sql docker exec -e MYSQL_PWD seafile-mysql \
  mariadb-dump -h 127.0.0.1 --protocol=tcp -u seafile --single-transaction \
  --databases ccnet_db seafile_db seahub_db
unset MYSQL_PWD

restic backup --tag vps \
  /opt /srv /etc /root /var/lib/docker/volumes "$DUMPS" \
  --exclude /opt/containerd \
  --exclude /srv/immich/postgres \
  --exclude /srv/immich/library/thumbs \
  --exclude /srv/immich/library/encoded-video \
  --exclude /srv/seafile/db \
  --exclude /var/lib/docker/volumes/teckie1-demo_ollama_data \
  --exclude /var/lib/docker/volumes/teckie1-demo_postgres_data \
  --exclude /var/lib/docker/volumes/immich_model-cache \
  --exclude /root/.cache
rc=$?

if [ "$rc" -eq 0 ]; then
  restic forget --tag vps --keep-daily 7 --keep-weekly 4 --keep-monthly 6 --prune || failed=1
else
  echo "RESTIC BACKUP FAILED (exit $rc)" >&2; failed=1
fi

exit "$failed"
