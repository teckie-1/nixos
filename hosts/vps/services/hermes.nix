# Hermes Agent
{ config, pkgs, nixpkgs-unstable, hermes-plugins, ... }: 
let
  unstable = import nixpkgs-unstable {
    system = pkgs.stdenv.hostPlatform.system;
    config.allowUnfree = true;
  };
in
{
  services.hermes-agent = {
    enable = true;
    addToSystemPackages = true;
    extraPackages = [ unstable.claude-code ];
    settings = {
      model.provider = "claude-subscription-directsdk-experimental";
      model.default = "sonnet";
    };
  };
  system.activationScripts.hermes-claude-plugin = {
    deps = [ "hermes-agent-setup" ];
    text = ''
      dest=/var/lib/hermes/.hermes/plugins/claude-subscription-directsdk
      rm -rf "$dest"
      cp -r --no-preserve=mode ${hermes-plugins}/claude-subscription-directsdk "$dest"
     chown -R hermes:hermes "$dest"
   '';
  };
  environment.systemPackages = [
    (pkgs.writeShellScriptBin "jarvis" ''
      exec sudo -u hermes env HOME=/var/lib/hermes \
       HERMES_HOME=/var/lib/hermes/.hermes \
       PATH=${unstable.claude-code}/bin:$PATH \
       hermes "$@"
    '')
  ];
}
