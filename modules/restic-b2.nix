# Nightly restic backup to Backblaze B2.
# The host needs /etc/restic/env and /etc/restic/password.
{ config, lib, pkgs, ... }:

let
  cfg = config.services.b2Backup;
  inherit (lib) mkOption mkEnableOption mkIf types escapeShellArgs concatMap;
in
{
  options.services.b2Backup = {
    enable = mkEnableOption "nightly restic backup to B2";
    name = mkOption { type = types.str; default = "b2-backup"; description = "systemd unit name"; };
    tag = mkOption { type = types.str; description = "restic snapshot tag"; };
    paths = mkOption { type = types.listOf types.str; };
    exclude = mkOption { type = types.listOf types.str; default = [ ]; };
    dumps = mkOption {
      type = types.lines;
      default = "";
      description = ''Database dumps, using: dump <file> <command...> and sqlite <file> <database>'';
    };
    packages = mkOption { type = types.listOf types.package; default = [ ]; description = "tools the dumps need"; };
    time = mkOption { type = types.str; default = "*-*-* 10:00"; };
  };

  config = mkIf cfg.enable {
    environment.systemPackages = [ pkgs.restic ];

    systemd.services.${cfg.name} = {
      description = "Backup to Backblaze B2";
      wants = [ "network-online.target" ];
      after = [ "network-online.target" "docker.service" ];
      path = [ pkgs.restic pkgs.sqlite ] ++ cfg.packages;
      serviceConfig.Type = "oneshot";
      script = ''
        set +e # keep going after a failed dump, report it at the end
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

        # sqlite <file> <database>
        sqlite() {
          if [ ! -f "$2" ]; then echo "MISSING DATABASE: $2" >&2; failed=1; return; fi
          if sqlite3 "$2" ".timeout 30000" ".backup '$DUMPS/$1.tmp'"; then
            mv "$DUMPS/$1.tmp" "$DUMPS/$1"
          else
            echo "DUMP FAILED: $2" >&2; rm -f "$DUMPS/$1.tmp"; failed=1
          fi
        }

        ${cfg.dumps}

        restic backup --tag ${cfg.tag} ${escapeShellArgs cfg.paths} "$DUMPS" \
          ${escapeShellArgs (concatMap (e: [ "--exclude" e ]) cfg.exclude)}
        rc=$?

        if [ "$rc" -eq 0 ]; then
          restic forget --tag ${cfg.tag} --keep-daily 7 --keep-weekly 4 --keep-monthly 6 --prune || failed=1
        else
          echo "RESTIC BACKUP FAILED (exit $rc)" >&2; failed=1
        fi

        exit "$failed"
      '';
    };

    systemd.timers.${cfg.name} = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = cfg.time;
        RandomizedDelaySec = "15m";
        Persistent = true;
      };
    };
  };
}
