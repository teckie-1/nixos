# Secrets decrypted on this host by sops-nix. Values are in secrets/vps.yaml
{
  sops.defaultSopsFile = ../../../secrets/vps.yaml;

  sops.secrets.alerts-webhook.path = "/etc/alerts/webhook";
  sops.secrets.restic-env.path = "/etc/restic/env";
  sops.secrets.restic-password.path = "/etc/restic/password";
  sops.secrets.wireguard-key.path = "/etc/wireguard/private.key";
}
