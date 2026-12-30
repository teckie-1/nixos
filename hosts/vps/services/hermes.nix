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
    extraPlugins = [
      (pkgs.runCommand "claude-subscription-directsdk" { } ''
        cp -r ${hermes-plugins}/claude-subscription-directsdk $out
      '')
     ];
    settings = {
      plugins.enabled = [ "claude-subscription-directsdk" ];
      model.provider = "claude-subscription-directsdk-experimental";
      model.default = "sonnet";
    };
  };
}
