# Standard Action Setup Example

This directory demonstrates Method 2: Standard Action Setup, one of two ways to integrate nixbuild.net with GitHub Actions. See the [main README](../../README.md#which-method-should-i-choose) for a comparison of integration methods.

This example uses a Linux runner and configures the flake to build only for Linux targets, as nixbuild.net only supports Linux builds.

Use Method 2: Standard Action Setup when you want:
- Full control over the steps in your GitHub Actions runner
- To run arbitrary Nix commands (`nix build`, `nix flake check`, `nix develop`, `nix-shell`, etc.)
- Multi-step CI jobs where Nix is only one part of the pipeline
- Non-Flake Nix builds

## Files in this Example

- **[`flake.nix`](./flake.nix)**: A minimal Nix Flake defining a default package and a check.
- **[`workflow.yml`](./workflow.yml)**: The GitHub Actions workflow demonstrating step-by-step setup.

## Workflow

See [`workflow.yml`](./workflow.yml). Copy it to `.github/workflows/` in your
repository and add the `nixbuild_token` secret.

## How It Works

1. **Install Nix**: `nixbuild/nix-quick-install-action` installs Nix on the GitHub runner.
2. **Configure Remote Builders**: `nixbuild-action` injects SSH credentials and sets `builders` and `extra-substituters` to point to `nixbuild.net`.
3. **Run Nix Commands**: Any standard `nix` command (`nix build`, `nix flake check`) automatically offloads builds to nixbuild.net and benefits from account-wide caching and auto-scaling CPUs.
4. **Step Summary**: `generate_summary_for: 'job'` adds a summary table of builds, CPU time, and peak memory usage to the GitHub Actions run overview.
