{
  description = "Demonstrating usage of the CI Workflow";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/master";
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
              config.allowUnfree = true; # needed for minecraft
            }
          )
        );
    in
    {
      # By default the CI Workflow builds everything in the `checks` attribute.
      # Use `filter_builds` to change that, e.g. to also build `packages`.
      # See ../../.github/workflows/ci-example.yml for how this flake is used.
      checks = forAllSystems (
        pkgs:
        {
          inherit (pkgs) firefox hello;

          # Fails on purpose, to demonstrate `ignore_build_failures`.
          hello-fail = pkgs.hello.overrideAttrs (_: {
            postInstall = "exit 1";
          });
        }
        // nixpkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isx86_64 {
          inherit (pkgs) minecraft;
        }
      );
    };
}
