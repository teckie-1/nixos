# App dev shell: nix develop ~/.nixos-config#app
# Native Linux build: Rust, C compiler, glslang, Radicle.
{ nixpkgs }:
let
  pkgs = import nixpkgs {
    system = "x86_64-linux";
      config.permittedInsecurePackages = [ "radicle-node-1.10.3" ];
  };
in pkgs.mkShell {
  packages = with pkgs; [ git rustup gcc pkg-config glslang radicle-node ];
  shellHook = ''
    export LD_LIBRARY_PATH="${pkgs.vulkan-loader}/lib:$LD_LIBRARY_PATH"
    echo "App shell ready"
  '';
}
