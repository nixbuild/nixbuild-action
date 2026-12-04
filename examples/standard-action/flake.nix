{
  description = "A simple Flake demonstrating standard nixbuild-action setup";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  };

  outputs =
    { self, nixpkgs }:
    let
      # nixbuild.net builds Linux derivations; list only those systems.
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems =
        f:
        nixpkgs.lib.genAttrs systems (
          system:
          f (
            import nixpkgs {
              inherit system;
            }
          )
        );
    in
    {
      packages = forAllSystems (pkgs: {
        default = pkgs.runCommand "hello-world" { } ''
          mkdir -p $out/bin
          echo '#!/bin/sh' > $out/bin/hello-world
          echo 'echo "Hello from nixbuild.net!"' >> $out/bin/hello-world
          chmod +x $out/bin/hello-world
        '';
      });

      checks = forAllSystems (pkgs: {
        test-run = pkgs.runCommand "test-run" { } ''
          ${self.packages.${pkgs.stdenv.hostPlatform.system}.default}/bin/hello-world > $out
        '';
      });
    };
}
