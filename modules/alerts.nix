# Alerts to a chat webhook. The host needs the webhook URL in /etc/alerts/webhook
{ config, lib, pkgs, ... }:

let
  cfg = config.services.alerts;
  send = pkgs.writeShellApplication {
    name = "send-alert";
    runtimeInputs = [ pkgs.curl pkgs.jq ];
    text = ''
      url=$(cat /etc/alerts/webhook)
      printf 'url = "%s"\n' "$url" |
        curl -K - -fsS --retry 5 -H 'Content-Type: application/json' \
          -d "$(jq -n --arg c "[${config.networking.hostName}] $*" '{content: $c}')" >/dev/null
    '';
  };
in
{
  options.services.alerts = {
    units = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "services that send an alert when they fail";
    };
    diskPercent = lib.mkOption { type = lib.types.int; default = 85; };
  };

  config = {
    environment.systemPackages = [ send ];

    systemd.services = lib.mkMerge [
      (lib.genAttrs cfg.units (_: { onFailure = [ "alert@%n.service" ]; }))
      {
        "alert@" = {
          description = "Alert that %i failed";
          serviceConfig.Type = "oneshot";
          scriptArgs = "%i";
          script = ''${lib.getExe send} "$1 failed. Check: journalctl -u $1"'';
        };
        disk-alert = {
          description = "Alert when the root disk is nearly full";
          serviceConfig.Type = "oneshot";
          path = [ pkgs.coreutils ];
          script = ''
            used=$(df --output=pcent / | tail -1 | tr -dc '0-9')
            if [ "$used" -ge ${toString cfg.diskPercent} ]; then
              ${lib.getExe send} "disk is $used% full"
            fi
          '';
        };
      }
    ];

    systemd.timers.disk-alert = {
      wantedBy = [ "timers.target" ];
      timerConfig = { OnCalendar = "daily"; Persistent = true; };
    };
  };
}
