# Secrets decrypted on this host by sops-nix. Values are in secrets/vps.yaml
{ config, ... }: {
  sops.defaultSopsFile = ../../../secrets/vps.yaml;

  sops.secrets.alerts-webhook.path = "/etc/alerts/webhook";
  sops.secrets.restic-env.path = "/etc/restic/env";
  sops.secrets.restic-password.path = "/etc/restic/password";
  sops.secrets.wireguard-key.path = "/etc/wireguard/private.key";

# neededForUsers: decrypt early, before user accounts are set up
  sops.secrets.root-password-hash.neededForUsers = true;
  users.users.root.hashedPasswordFile = config.sops.secrets.root-password-hash.path;
}
