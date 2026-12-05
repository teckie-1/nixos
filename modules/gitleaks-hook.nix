{ pkgs, ... }:

let
  hooks = pkgs.writeShellScriptBin "pre-commit" ''
    ${pkgs.gitleaks}/bin/gitleaks git --staged --redact --verbose || exit 1

    # core.hooksPath replaces .git/hooks, so still run a repo's own hook
    own="$(${pkgs.git}/bin/git rev-parse --git-common-dir)/hooks/pre-commit"
    if [ -x "$own" ]; then exec "$own" "$@"; fi
  '';
in
{
  environment.systemPackages = [ pkgs.gitleaks ];

  programs.git = {
    enable = true;
    config.core.hooksPath = "${hooks}/bin";
  };
}
