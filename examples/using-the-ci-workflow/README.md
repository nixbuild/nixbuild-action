# Reusable CI Workflow Example

This directory demonstrates Method 1: Reusable CI Workflow, one of two ways to integrate nixbuild.net with GitHub Actions. See the [main README](../../README.md#which-method-should-i-choose) for a comparison of integration methods.

This example shows the reusable CI workflow (`ci-workflow.yml`) automatically evaluating and building Nix Flakes derivations on nixbuild.net across multiple system architectures.

## Files in this Example

- **[`flake.nix`](./flake.nix)**: Defines derivations under the `checks` attribute for `x86_64-linux` and `aarch64-linux`:
  - `hello` (succeeds)
  - `firefox` (succeeds)
  - `minecraft` (x86_64-linux only, succeeds)
  - `hello-fail` (fails on purpose to demonstrate failure handling)
- **[`workflow.yml`](./workflow.yml)**: The GitHub Actions workflow calling the reusable workflow. (In this repository, it runs in CI via [`.github/workflows/ci-example.yml`](../../.github/workflows/ci-example.yml)).
- **[`expected-result.json`](./expected-result.json)**: Expected build results (status and metadata) for all derivations, used to verify the reusable workflow's outputs.

## Workflow

See [`workflow.yml`](./workflow.yml). It calls the reusable workflow with a
custom `flake` path, `label_builds`, `filter_builds`, and
`ignore_build_failures: true`, then a downstream `results` job compares
`needs.checks.outputs.results` against `expected-result.json`.

## How It Works

1. **Flake Evaluation**: The `eval-flake` job in `ci-workflow.yml` evaluates `flake.nix` and produces a matrix of derivations matching `filter_builds`.
2. **Parallel Remote Builds**: Each derivation runs in its own GitHub Actions matrix job, with Nix commands configured to build on nixbuild.net using high-performance remote store building.
3. **Artifacts & Summary**: Build logs and JSON status files are automatically uploaded as workflow artifacts, and a step summary table is displayed in the GitHub Actions run overview.
