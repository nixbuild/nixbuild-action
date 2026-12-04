# nixbuild-action Examples

This directory contains examples demonstrating how to use [nixbuild.net](https://nixbuild.net) with GitHub Actions.

> [!NOTE]
> nixbuild.net only supports Linux builds. All examples use Linux
> runners and configure flakes to build only for Linux targets.

## Overview of Integration Methods

There are two primary ways to run Nix builds on nixbuild.net from GitHub Actions:

| Method | Directory | Description |
| :--- | :--- | :--- |
| **Method 1: Reusable CI Workflow** | [`using-the-ci-workflow/`](./using-the-ci-workflow/) | Fully automated Flake CI. Discovers `checks` and `packages`, builds each in a separate GitHub Actions job on nixbuild.net, generates build summaries, and uploads logs. |
| **Method 2: Standard Action Setup** | [`standard-action/`](./standard-action/) | Traditional step-by-step GitHub Action. Installs Nix, configures nixbuild.net as a remote builder/substituter, and lets you run any custom `nix` commands. |

---

## How Examples Connect with `.github/workflows/`

GitHub Actions requires workflows that run automatically in this repository to reside in `.github/workflows/`. For that reason:

- **Executable CI Test / Live Workflow**: [`.github/workflows/ci-example.yml`](../.github/workflows/ci-example.yml) runs in this repo's CI pipeline on every push and pull request, executing against the Flake defined in [`examples/using-the-ci-workflow/`](./using-the-ci-workflow/).
- **Self-Contained Reference Folders**: Each folder in `examples/` is designed to be self-contained, containing both the Nix Flake definitions and a copyable `workflow.yml` file that you can adapt to your own repositories.

---

## Directory Index

- [`using-the-ci-workflow/`](./using-the-ci-workflow/):
  - `flake.nix`: Example Flake defining multi-platform checks (`firefox`, `hello`, `minecraft`) and an intentional failure test (`hello-fail`).
  - `workflow.yml`: Workflow demonstrating how to call the reusable CI workflow, filter derivations, ignore failures, and process outputs.
  - `expected-result.json`: Used by CI to assert that build results match expected outputs.
- [`standard-action/`](./standard-action/):
  - `flake.nix`: Minimal Flake with packages and checks.
  - `workflow.yml`: Standalone workflow demonstrating `nixbuild/nix-quick-install-action`, `nixbuild/nixbuild-action`, build summaries, and custom settings.
- `summary.png`: Screenshot of a generated GitHub Actions build summary showing builds, CPU time, and peak memory usage.
