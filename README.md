# nixbuild.net Action

This repository provides GitHub Actions support for
[nixbuild.net](https://nixbuild.net). nixbuild.net only supports Linux builds:
**x86_64-linux**, **aarch64-linux**, **i686-linux**, and **armv7l-linux**.
Use Linux GitHub runners (e.g. `ubuntu-latest` or `ubuntu-24.04`).

> [!NOTE]
> This action and the reusable workflow are a starting point, not the
> limit of what nixbuild.net can do. nixbuild.net is a general-purpose remote
> Nix build service usable from any CI system, developer workstations, or custom
> scripts. Treat the files in this repository as inspiration and adapt them to
> your needs.

---

## Quickstart

Get your Nix builds running on nixbuild.net in three steps:

### Step 1: Create an Auth Token & Add Secret

1. If you don't already have one, register for a free account at
   [nixbuild.net](https://nixbuild.net/#register) (every account includes free
   build hours).
2. Generate an auth token:
   - **Web UI:** Go to
     [nixbuild.net/settings/tokens](https://nixbuild.net/settings/tokens) and
     create a token with `build:read`, `build:write`, `store:read`, and
     `store:write` permissions.
   - **Or via the nixbuild.net shell:**
     ```bash
     $ ssh eu.nixbuild.net
     nixbuild.net> tokens create --name github-actions -p build:read -p build:write -p store:read -p store:write
     ```
     Tokens expire after 30 days by default. Add `--ttl-seconds <n>` to set a
     different expiration time (see `tokens create --help`).
3. Add the generated token as a secret named `nixbuild_token` in your GitHub
   repository (**Settings** > **Secrets and variables** > **Actions** > **New repository secret**).

### Step 2: Add Workflow to Your Repository

Choose the integration method that best matches your project and paste the
snippet into `.github/workflows/ci.yml`:

#### Method 1: Reusable CI Workflow (Recommended for Flakes)

Zero boilerplate: automatically discovers `checks` and `packages` from
`flake.nix` and builds each derivation in parallel.

```yaml
name: Build
on:
  pull_request:
  push:

jobs:
  build:
    uses: nixbuild/nixbuild-action/.github/workflows/ci-workflow.yml@v27
    secrets:
      nixbuild_token: ${{ secrets.nixbuild_token }}
    # Optional: build both checks and packages (defaults to checks)
    with:
      filter_builds: '.top_attr == "checks" or .top_attr == "packages"'
```

#### Method 2: Standard Action Setup (Best for Custom Workflows)

Best for non-Flake projects, running custom Nix commands, or multi-step CI
pipelines.

```yaml
name: Build
on:
  pull_request:
  push:

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - uses: nixbuild/nix-quick-install-action@v36
      - uses: nixbuild/nixbuild-action@v27
        with:
          nixbuild_token: ${{ secrets.nixbuild_token }}
          generate_summary_for: "job"
      - run: nix build
```

### Step 3: Push & Enjoy Faster Builds

Commit and push your workflow file. nixbuild.net automatically provisions
dedicated resources for each build and shares cached build artifacts and results
across all workflows and local machines.

---

## Which Method Should I Choose?

| Feature             | Method 1: Reusable CI Workflow                                | Method 2: Standard Action                                |
| :------------------ | :------------------------------------------------------------ | :------------------------------------------------------- |
| **Best suited for** | Nix Flakes projects                                           | Custom pipelines, non-Flake Nix, arbitrary commands      |
| **Job structure**   | Discovers derivations and builds them in parallel matrix jobs | Runs in your existing GitHub runner job                  |
| **Setup effort**    | Minimal (single `uses` declaration)                           | Requires Nix installation step                           |
| **Build logs**      | Automatically captured and uploaded as artifacts              | Streamed directly into runner job console                |
| **Build summary**   | Generated automatically                                       | Configurable via `generate_summary_for`                  |
| **Reference**       | [Reusable Workflow Guide](#method-1-reusable-ci-workflow)     | [Standard Action Guide](#method-2-standard-action-setup) |

---

## Why nixbuild.net?

Configuring this action requires only your auth token. You immediately get the
advantages of the nixbuild.net service:

- Instead of all Nix derivations sharing the
  GitHub runner's 2 vCPUs, nixbuild.net will allocate isolated vCPUs for every
  individual derivation it builds. When doing that, past resource usage of
  similar derivations will be taken into account. This means a simple text-file
  build will probably be allocated a single vCPU, while a highly parallelizable
  build, like the Linux kernel, may get 16 vCPUs or more.

- **Zero-config shared caching:** All builds run under your nixbuild.net account
  automatically share build artifacts. Each derivation is built only once across
  any branch, PR, or workflow run, without needing to configure or pay for
  separate binary caches. This means that if you have multiple GitHub
  Action workflows triggering builds of the same derivations, nixbuild.net will
  de-duplicate them, avoiding to run multiple identical builds at the same time.
  When the build is done, all your workflows will receive the same build result.

- **Local dev machine sharing:** You can connect your local development machine
  to nixbuild.net. Derivations built by CI become instantly available locally,
  and local builds are reused in CI. See
  [nixbuild.net getting started](https://docs.nixbuild.net/getting-started/).

- **Native multi-architecture builds:** Effortlessly build for `aarch64-linux`
  and `x86_64-linux` directly from standard x86_64 GitHub runners, without slow
  emulation.

- **Full Nix compatibility:** Builds work like ordinary Nix builds. You can
  still publish to external binary caches or inspect store paths as needed.

See the [nixbuild.net FAQ](https://nixbuild.net/#faq) for more details on the
service.

---

## Method 1: Reusable CI Workflow

The [CI Workflow](.github/workflows/ci-workflow.yml) is a GitHub
[reusable workflow](https://docs.github.com/en/actions/using-workflows/reusing-workflows).
It checks out your repository, installs Nix, evaluates your `flake.nix`, and
executes builds in parallel GitHub jobs on nixbuild.net using
[remote store building](https://docs.nixbuild.net/remote-builds/#using-remote-stores).

### Minimal Example

```yaml
name: CI
on: [push, pull_request]

jobs:
  tests:
    uses: nixbuild/nixbuild-action/.github/workflows/ci-workflow.yml@v27
    secrets:
      nixbuild_token: ${{ secrets.nixbuild_token }}
```

### Filtering and Customizing Builds

You can control which flake derivations are built using expressions. During
evaluation, each derivation exposes:

- `.top_attr`: Top-level attribute name (`"checks"` or `"packages"`)
- `.system`: Target system string (e.g. `"x86_64-linux"`, `"aarch64-linux"`)
- `.attr`: Attribute name in your flake (e.g. `"my-package"`, `"unit-tests"`)
- `.name`: Derivation package name

```yaml
jobs:
  build:
    uses: nixbuild/nixbuild-action/.github/workflows/ci-workflow.yml@v27
    secrets:
      nixbuild_token: ${{ secrets.nixbuild_token }}
    with:
      # Build all checks, plus x86_64 packages
      filter_builds: >-
        .top_attr == "checks" or
        (.top_attr == "packages" and .system == "x86_64-linux")
      # Customize job labels in the GitHub Actions UI
      label_builds: '"\(.attr) [\(.system)]"'
```

### Inspecting Build Results in Downstream Jobs

Set `ignore_build_failures: true` to prevent the workflow from immediately
halting on a build error. Downstream jobs can then inspect the `results` output:

```yaml
jobs:
  checks:
    uses: nixbuild/nixbuild-action/.github/workflows/ci-workflow.yml@v27
    secrets:
      nixbuild_token: ${{ secrets.nixbuild_token }}
    with:
      ignore_build_failures: true

  report:
    runs-on: ubuntu-latest
    needs: checks
    steps:
      - name: Process results JSON
        run: echo '${{ needs.checks.outputs.results }}' | jq .
```

See [examples/using-the-ci-workflow/](examples/using-the-ci-workflow/) and
[.github/workflows/ci-example.yml](.github/workflows/ci-example.yml) for a live
working example.

### CI Workflow Reference

#### Secrets

| Secret                | Required | Description                                                                    |
| :-------------------- | :------: | :----------------------------------------------------------------------------- |
| `nixbuild_token`      | **Yes**  | Auth token for nixbuild.net with `build` and `store` read/write permissions.   |
| `github_access_token` |    No    | GitHub personal access token passed to Nix when fetching private repositories. |

#### Inputs

| Input                    |  Type   |           Default           | Description                                                                      |
| :----------------------- | :-----: | :-------------------------: | :------------------------------------------------------------------------------- |
| `flake`                  | string  |            `'.'`            | Flake directory or URI to evaluate (e.g. `./my-subfolder`).                      |
| `filter_builds`          | string  |  `'.top_attr == "checks"'`  | Boolean expression to select derivations for building.                           |
| `label_builds`           | string  | `'"\(.attr) [\(.system)]"'` | String expression defining the job label shown in the UI.                        |
| `fail_fast`              | boolean |           `false`           | Cancel remaining builds as soon as any build fails.                              |
| `ignore_build_failures`  | boolean |           `false`           | Don't fail the workflow on build errors, allowing downstream inspection.         |
| `generate_build_summary` | boolean |           `true`            | Generate a GitHub Actions step summary table for all builds.                     |
| `nix_version`            | string  |         `'2.34.9'`          | Version of Nix to install via `nix-quick-install-action`.                        |
| `nix_conf`               | string  |            `''`             | Extra Nix configuration appended to `nix.conf`.                                  |
| `nix_args`               | string  |            `''`             | Extra command-line arguments passed to `nix flake show` and `nix build`.         |
| `runs_on`                | string  |      `'ubuntu-24.04'`       | Runner platform for the build and summary jobs, and for evaluation unless `eval_runs_on` is set. |
| `eval_runs_on`           | string  |            `''`             | Runner platform for the evaluation job. If empty, `runs_on` is used.             |
| `skip_nix_install`       | boolean |           `false`           | Skip Nix installation (useful on self-hosted runners where Nix is preinstalled). |
| `oidc`                   | boolean |           `false`           | Enable automatic GitHub OIDC token exchange for Biscuit authorization.           |
| `settings`               | string  |            `''`             | Line-delimited nixbuild.net settings (`key = value`).                            |
| `tags`                   | string  |            `''`             | Line-delimited nixbuild.net tags (`key = value`).                                |
| `pre_evaluation_script`  | string  |            `''`             | Bash script to execute before evaluating the flake.                              |
| `pre_build_script`       | string  |            `''`             | Bash script to execute before each derivation build.                             |
| `lfs`                    | boolean |           `false`           | Enable Git LFS checkout for the repository.                                      |
| `nix_on_tmpfs`           | boolean |           `false`           | Put `/nix` on tmpfs on the runner for faster evaluation.                         |
| `artifact_prefix`        | string  |            `''`             | Custom prefix for workflow artifacts.                                            |

#### Outputs

| Output    | Description                                                                                            |
| :-------- | :----------------------------------------------------------------------------------------------------- |
| `success` | String `'true'` if all builds succeeded, otherwise `'false'` (requires `ignore_build_failures: true`). |
| `results` | JSON object mapping each build to its status and metadata.                                             |

---

## Method 2: Standard Action Setup

Use `nixbuild/nixbuild-action` as an ordinary step in your jobs when you need
custom Nix commands, non-Flake builds, or integration into existing workflows.

### Workflow Example

```yaml
name: Custom Build
on: [push, pull_request]

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7

      - name: Install Nix
        uses: nixbuild/nix-quick-install-action@v36

      - name: Setup nixbuild.net
        uses: nixbuild/nixbuild-action@v27
        with:
          nixbuild_token: ${{ secrets.nixbuild_token }}
          generate_summary_for: "job"

      - name: Run Nix builds
        run: nix build
```

See [examples/standard-action/](examples/standard-action/) for a complete
standalone example.

### Standard Action Reference

| Input                  | Required |       Default        | Description                                                                                                       |
| :--------------------- | :------: | :------------------: | :---------------------------------------------------------------------------------------------------------------- |
| `nixbuild_token`       | **Yes**  |          —           | Private auth token with `build` and `store` read/write permissions.                                               |
| `generate_summary_for` |    No    |         `''`         | Set to `'job'` to generate a summary for the current job, or `'workflow'` for a combined summary across all jobs. |
| `oidc`                 |    No    |       `false`        | Enable automatic GitHub OIDC token retrieval and exchange. Requires `id-token: write` permission.                 |
| `settings`             |    No    |         `''`         | Line-delimited nixbuild.net settings (`key = value`).                                                             |
| `tags`                 |    No    |         `''`         | Line-delimited custom tags (`key = value`).                                                                       |
| `ssh_address`          |    No    | `'eu.nixbuild.net'`  | SSH endpoint address (for self-hosted enterprise deployments).                                                    |
| `ssh_port`             |    No    |         `22`         | SSH port (for enterprise deployments).                                                                            |
| `ssh_public_host_key`  |    No    | `'ssh-ed25519 ...'`  | Public host key (for enterprise deployments).                                                                     |
| `http_api_host`        |    No    | `'api.nixbuild.net'` | HTTP API host (for enterprise deployments).                                                                       |
| `http_api_port`        |    No    |        `443`         | HTTP API port (for enterprise deployments).                                                                       |
| `http_api_scheme`      |    No    |      `'https'`       | HTTP API scheme (`http` or `https`).                                                                              |
| `http_api_subpath`     |    No    |         `''`         | HTTP API URL subpath.                                                                                             |

---

## Features & Configuration

### Build Summaries

`nixbuild-action` can output a markdown summary table into GitHub Actions
showing every derivation built, its status, CPU time consumed, and peak memory.

- **Job summary:** Set `generate_summary_for: "job"` in the nixbuild-action step.
- **Workflow summary:** Set `generate_summary_for: "workflow"` in the final job
  of your workflow to aggregate builds across all preceding jobs.

![summary](examples/summary.png)

### nixbuild.net Settings

Configure [nixbuild.net settings](https://docs.nixbuild.net/settings/)
dynamically using the `settings` input. Settings specified here take precedence
over account defaults:

```yaml
- uses: nixbuild/nixbuild-action@v27
  with:
    nixbuild_token: ${{ secrets.nixbuild_token }}
    settings: |
      reuse-build-timeouts = true
      max-cpu = 8
```

> [!NOTE]
> Settings passed from GitHub Actions require
> [settings-from-ssh-env](https://docs.nixbuild.net/settings/#settings-from-ssh-env)
> to be enabled on your account (the default). If disabled via the
> [nixbuild.net shell](https://docs.nixbuild.net/configuration/#settings),
> action-level settings are ignored.

### Custom and Automatic Tags

You can attach tags to your builds for tracking, billing, or audit purposes:

```yaml
- uses: nixbuild/nixbuild-action@v27
  with:
    nixbuild_token: ${{ secrets.nixbuild_token }}
    tags: |
      environment = staging
      team = platform
```

In addition to custom tags, `nixbuild-action` automatically tags all builds with
GitHub Actions metadata: `GITHUB_REPOSITORY`, `GITHUB_SHA`, `GITHUB_REF`,
`GITHUB_ACTOR`, `GITHUB_WORKFLOW`, `GITHUB_JOB`, `GITHUB_RUN_ID`,
`GITHUB_RUN_NUMBER`, `GITHUB_RUN_ATTEMPT`, and a unique invocation ID.

### GitHub OIDC Integration

If you use
[Biscuit authorization tokens](https://docs.nixbuild.net/access-control/) with
OIDC policies, enable `oidc: true`. The action fetches an OIDC ID token from
GitHub and exchanges it for a scoped nixbuild.net session token:

```yaml
jobs:
  build:
    runs-on: ubuntu-latest
    permissions:
      id-token: write # Required for GitHub OIDC
      contents: read
    steps:
      - uses: actions/checkout@v7
      - uses: nixbuild/nix-quick-install-action@v36
      - uses: nixbuild/nixbuild-action@v27
        with:
          nixbuild_token: ${{ secrets.nixbuild_token }}
          oidc: true
      - run: nix build
```

### Remote Store Building

For maximum build speed on ephemeral GitHub runners, use
[remote store building](https://docs.nixbuild.net/remote-builds/#using-remote-stores).
This instructs Nix to evaluate locally while streaming build inputs and
instructions directly to nixbuild.net without downloading intermediate files to
the GitHub runner.

The [Reusable CI Workflow](#method-1-reusable-ci-workflow) uses remote store
building automatically. In standard action setups, you can enable it by passing
these flags to `nix build`:

```bash
$ nix build \
  --print-build-logs \
  --builders "" \
  --max-jobs 2 \
  --eval-store auto \
  --store ssh-ng://nixbuild \
  .#my-package
```

> [!TIP]
> With remote store building, output binaries remain in the remote
> nixbuild store. If your workflow requires the build artifact directly on the
> runner (e.g. for packaging or deployment), fetch the output path explicitly.
> Add `--json` to the `nix build` command above to get the path:
>
> ```bash
> $ out=$(nix build --json ... .#my-package | jq -r '.[0].outputs.out')
> $ nix copy --from ssh-ng://nixbuild "$out"
> ```
>
> Pass the store path, not the flake reference: `nix copy --from ... .#my-package`
> also downloads the whole derivation closure, which is much slower.
>
> See
> [Retrieving Build Output from Remote Stores](https://docs.nixbuild.net/remote-builds/#retrieving-build-output-from-remote-stores).

Caveats:

- Remote store building only works with `nix build`, not `nix-build`.
- The store URI must use `ssh-ng://`, not `ssh://`.
- The flags above work around issues with
  [IFD](https://docs.nixbuild.net/remote-builds/#ifd-builds-import-from-derivation)
  and missing build logs.
- Nix may print `don't know how to build these paths` when starting a remote
  store build. This is harmless; see
  [NixOS/nix#8052](https://github.com/NixOS/nix/issues/8052).

### Self-Hosted Enterprise Deployments

If your organization runs an on-premise or dedicated nixbuild.net Enterprise
instance, configure the connection endpoints:

```yaml
- uses: nixbuild/nixbuild-action@v27
  with:
    nixbuild_token: ${{ secrets.nixbuild_token }}
    ssh_address: "nixbuild.internal.corp"
    ssh_port: 22
    ssh_public_host_key: "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAA..."
    http_api_host: "nixbuild-api.internal.corp"
    http_api_port: 443
    http_api_scheme: "https"
```

The reusable CI workflow accepts the same parameters.

---

## Examples Directory

Explore runnable examples in the [`examples/`](examples/) directory:

- [**`examples/using-the-ci-workflow/`**](examples/using-the-ci-workflow/):
  Multi-architecture Flake checks with intentional failure assertions, matching
  [`.github/workflows/ci-example.yml`](.github/workflows/ci-example.yml).
- [**`examples/standard-action/`**](examples/standard-action/): Self-contained
  example using `nixbuild-action` as a step in a standard GitHub Actions job.
- See the [**`examples/README.md`**](examples/README.md) for full details on
  example project structures.

---

## Support & Feedback

- **Issues & Contributions:** Open an issue or submit a pull request on the
  [GitHub repository](https://github.com/nixbuild/nixbuild-action).
- **Service Documentation:** Visit
  [docs.nixbuild.net](https://docs.nixbuild.net).
- **Customer Support:** Contact
  [support@nixbuild.net](mailto:support@nixbuild.net).
