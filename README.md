# sunmi-cli-action

GitHub Actions for publishing Android apps to the **Sunmi App Store**. They use the
[`sunmi` CLI](https://github.com/kduma-autoid/rs-sunmi-cli).

| Action | Purpose |
|---|---|
| `kduma-autoid/sunmi-cli-action@v1` (same as `/setup@v1`) | install `sunmi`, optionally export credentials |
| `kduma-autoid/sunmi-cli-action/publish@v1` | create the app or upload a new version from `sunmi.toml` |
| `kduma-autoid/sunmi-cli-action/sync-listing@v1` | update the listing (introduction, icon, screenshots, translations) |
| `kduma-autoid/sunmi-cli-action/audit@v1` | show the current audit status |

`publish`, `sync-listing` and `audit` install the CLI themselves when `sunmi` is not on `PATH`.
They download it from [GitHub releases](https://github.com/kduma-autoid/rs-sunmi-cli/releases) by default.
To use the Serverless Registry instead, set `registry`. A public package needs nothing else.
For a private package, add `registry-token` or `registry-oidc: true`.

The actions are versioned independently of the CLI. `@v1` follows the newest 1.x release of the actions.
By default they install the **latest** CLI. Pin it with `version` for reproducible builds.

## Credentials

Store the Sunmi OpenAPI App ID and App Key as repository secrets, for example `SUNMI_APP_ID` and `SUNMI_APP_KEY`.
Pass them as `app-id` / `app-key` to any action, or once to `setup`, which exports them for later steps.
The key is masked in logs.

## Publish on every tag

```yaml
name: Sunmi App Store
on:
  push:
    tags: ['v*']

jobs:
  publish:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - uses: actions/setup-java@v6
        with: { distribution: temurin, java-version: 17 }
      - run: ./gradlew assembleRelease

      - id: sunmi
        uses: kduma-autoid/sunmi-cli-action/publish@v1
        with:
          app-id: ${{ secrets.SUNMI_APP_ID }}
          app-key: ${{ secrets.SUNMI_APP_KEY }}
          apk: app/build/outputs/apk/release/app-release.apk
          update-content-file: CHANGELOG-latest.md

      - run: echo "Submitted ${{ steps.sunmi.outputs.version-name }} for review"
```

`publish` submits the version and finishes. Sunmi reviews are done by people and can take hours.
Holding a runner until the review ends would only burn CI minutes, so the actions never wait.
Check the result later, for example with a scheduled workflow:

```yaml
name: Sunmi review status
on:
  schedule:
    - cron: "0 * * * *"
  workflow_dispatch:

jobs:
  audit:
    runs-on: ubuntu-latest
    steps:
      - id: audit
        uses: kduma-autoid/sunmi-cli-action/audit@v1
        with:
          app-id: ${{ secrets.SUNMI_APP_ID }}
          app-key: ${{ secrets.SUNMI_APP_KEY }}
          packages: com.example.app
```

Alternatively, set `notify-url` (or `notify_url` in `sunmi.toml`), and Sunmi will call your endpoint with the audit result.

The app is described by a `sunmi.toml` manifest in the repository. See the
[CLI documentation](https://github.com/kduma-autoid/rs-sunmi-cli#the-manifest) and the
[example manifest](https://github.com/kduma-autoid/rs-sunmi-cli/blob/main/examples/sunmi.toml).

### Gray (staged) release

```yaml
      - uses: kduma-autoid/sunmi-cli-action/publish@v1
        with:
          app-id: ${{ secrets.SUNMI_APP_ID }}
          app-key: ${{ secrets.SUNMI_APP_KEY }}
          deployment: gray
          gray-msn: |
            MSN0001
            MSN0002
```

### Install once, run any command

```yaml
      - uses: kduma-autoid/sunmi-cli-action@v1
        with:
          version: 0.1.0
          app-id: ${{ secrets.SUNMI_APP_ID }}
          app-key: ${{ secrets.SUNMI_APP_KEY }}
      - run: sunmi appstore version list com.example.app --history
      - run: sunmi appstore version deploy com.example.app --version-code 42 --full --yes
```

### From the Serverless Registry

A public package needs no credentials:

```yaml
      - uses: kduma-autoid/sunmi-cli-action@v1
        with:
          version: ^0.1
          registry: https://packages.example.com
```

A private package needs a read token, or GitHub OIDC (`registry-oidc: true` plus `permissions: id-token: write`):

```yaml
      - uses: kduma-autoid/sunmi-cli-action@v1
        with:
          version: ^0.1
          registry: ${{ vars.REGISTRY_URL }}
          registry-token: ${{ secrets.REGISTRY_TOKEN }}
```

## Reference

### `setup` (root action)

| Input | Default | Description |
|---|---|---|
| `version` | `latest` | `latest`, an exact version, or (with `registry`) a constraint like `^0.1` |
| `registry` | | Serverless Registry URL; empty = GitHub releases |
| `registry-token` | | registry read token; leave empty for a public package |
| `registry-oidc` | `false` | authenticate to the registry with GitHub OIDC (`id-token: write`) |
| `registry-oidc-project` | | OIDC project |
| `package` | `tools/sunmi-cli` | registry package name |
| `cli-repository` | `kduma-autoid/rs-sunmi-cli` | repository with CLI releases |
| `github-token` | `github.token` | token for downloading releases |
| `app-id`, `app-key` | | exported as `SUNMI_APP_ID` / `SUNMI_APP_KEY` (key masked) |
| `base-url`, `pond` | | exported as `SUNMI_BASE_URL` / `SUNMI_POND` |
| `binary-path` | | install a local binary instead (testing) |

Outputs: `version`, `path`.

### `publish`

| Input | Default | Description |
|---|---|---|
| `manifest` | `sunmi.toml` | app manifest |
| `apk` | | APK to upload (overrides `release.apk`) |
| `update-content` / `update-content-file` | | "what's new", 3–2500 characters |
| `remarks` | | remarks for the reviewer, 10–200 characters; required unless set in the manifest (`release.remarks`) |
| `deployment` | | `full` or `gray` |
| `gray-msn` | | gray MSNs, comma or newline separated |
| `gray-percent` | | gray percentage (percentage mode) |
| `notify-url` | | audit callback URL |
| `dry-run` | `false` | print the plan, upload nothing |
| `args` | | extra CLI arguments, one per line |
| `app-id`, `app-key`, `pond` | | credentials and store pool |

The CLI installation inputs (`version`, `registry`, …) work as for `setup`.

Outputs:

- `action` (`create` / `upgrade`)
- `package-name`
- `version-code`
- `version-name`
- `apk-uuid`
- `result` (JSON)

### `sync-listing`

Inputs: `manifest`, `notify-url`, `dry-run`, plus credentials and installation inputs.

### `audit`

| Input | Default | Description |
|---|---|---|
| `packages` | | package names, comma or newline separated |

The action prints a table and checks once; it does not wait.

Outputs: `result`, the JSON returned by `getAuditResult`. Per package, it holds `ResultList[]` with:

- `audit_state`: 0 pending, 1 approved, 2 rejected
- `audit_type`: 1 new app, 2 upgrade, 3 detail
- `audit_result`: the reviewer comment

## Development

CI runs the following checks:

- actionlint and shellcheck.
- The actions against a stub CLI, on Linux, macOS and Windows.
- `setup` with the CLI built from source.
- `setup` with a download from GitHub releases, once a CLI release exists.

Releases: Actions → **Release** → choose `patch`, `minor` or `major`. The workflow updates `CHANGELOG.md`, tags `vX.Y.Z`, moves `v1` and creates a GitHub release.

## License

MIT
