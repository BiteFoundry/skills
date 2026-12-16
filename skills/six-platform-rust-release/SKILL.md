---
name: six-platform-rust-release
description: Build, test, and release Rust apps across six platforms (Windows x64/ARM64, Linux x64/ARM64, macOS ARM64/x64) using BiteFoundry's reusable GitHub Actions workflow (reusable-rust-release.yml) or the two-host local hybrid pipeline. Use when adding or editing release.yml, running workflow_dispatch dry runs, cutting a v* tag or npm Trusted Publishing release, checking macOS/Linux/ARM64 before tagging, tuning LTO/Zig/GLIBC/Rosetta 2, or cleaning local release caches ("6플랫폼", "릴리스 빌드", "크로스 빌드", "로컬 하이브리드", "release.yml"). Do not use for single-platform unit tests, feature coding, or non-Rust projects.
---

# Six-Platform Rust Build, Test, and Release

Full benchmarks, architecture diagram, `release-hosts.v1` JSON example, and closeout receipt format live in the [Six-Platform Playbook](https://github.com/BiteFoundry/.github/blob/main/docs/six-platform-release-playbook.md). Keep those details there rather than copying them into repos or summaries.

## Rule Precedence

When two instructions disagree, the higher item wins:

1. Security, signing-key custody, and user data (never move a signing key off the signing host, never commit secrets/host addresses, never run `podman system prune -a`, never force-move published tags, never reset an active development checkout).
2. Explicit owner approval (required before cutting a public release, pushing to a new remote, or skipping a repo's `AGENTS.md` pre-commit checks).
3. Repository `AGENTS.md` verification commands (including any required env vars written outside the code block).
4. Speed and cost optimizations (cache reuse, `thin` LTO, limiting canary counts).

## 1. Choose the Mode

| Mode | Use when | Trade-off |
| --- | --- | --- |
| **Cloud CI** (`reusable-rust-release.yml`) | Public single-binary CLI/TUI/MCP apps requiring npm Trusted Publishing (`--provenance`) and GitHub Artifact Attestations | `windows-arm64` and `linux-arm64` are cross-compiled only; subject to hosted `macos-15` queue latency |
| **Local Hybrid (Approach B)** | Multi-binary/native C/Zig workspaces, 2-lane reproducibility, native/VM ARM64 QA, offline Ed25519 signing, or fast patch loops (~8–10 min, $0 CI) | Requires owned Windows x64 + Apple Silicon Mac pair; manual/separate npm publish instead of GitHub OIDC attestations |
| **Pre-push Mac check** | Checking macOS compilation/tests on a pure-Rust repo or shared crate before tagging (PR CI runs Linux only) | Uses an optional SSH tar-sync wrapper (`.git` excluded; pass commit env var explicitly if `build.rs` reads it) and does not replace release packaging |

Combine them when appropriate: run pre-push Mac checks during development, Cloud CI for standard OIDC releases (optionally `macos-x64-runner: macos-15-intel` on minor `y` bumps), and Local Hybrid for heavy workspaces.

## 2. Six-Target Mapping (Default Settings)

Execution scope below assumes default smoke inputs (`run-rosetta-smoke: true`, `run-linux-container-smoke: true`, `macos-x64-runner: macos-15`). Always report the **actual** execution scope from each run (if a smoke flag is set `false`, report it as skipped). Never label Rosetta 2 as bare-metal Intel or a QEMU/HVF VM as bare-metal ARM64.

| Target triple | Cloud CI (`v1.2.2`) | Local Hybrid (Approach B) | Default execution scope |
| --- | --- | --- | --- |
| `x86_64-pc-windows-msvc` | `windows-latest` | Windows x64 native | Native |
| `aarch64-pc-windows-msvc` | `windows-latest` cross | Windows x64 MSVC `amd64_arm64` + LLVM `clang` → SSH tar → headless QEMU/HVF Win11 ARM64 VM on Mac | Cloud: cross-compile only · Local: virtualized ARM64 VM |
| `x86_64-unknown-linux-gnu` *(or `musl`)* | `ubuntu-24.04` + Zig `0.13.0` + `cargo-zigbuild` | WSL2 Podman AlmaLinux 8 (GLIBC 2.28) | Native container (`almalinux:8`) |
| `aarch64-unknown-linux-gnu` *(or `musl`)* | `ubuntu-24.04` + Zig `0.13.0` + `cargo-zigbuild` | Mac Podman AlmaLinux 8 ARM64 (`--network=none`) | Cloud: cross-compile only · Local: native ARM64 container |
| `aarch64-apple-darwin` | `macos-15` | Apple Silicon Mac native *(serialized with `darwin-x64`)* | Native |
| `x86_64-apple-darwin` | `macos-15` cross + Rosetta 2 *(or `macos-15-intel`)* | Apple Silicon Mac cross + Rosetta 2 *(serialized with `darwin-arm64`)* | `translated_host: true` (Rosetta 2), unless `macos-15-intel` |

## 3. Cloud CI Workflow (`reusable-rust-release.yml` `v1.2.2`)

Pin to a full 40-character commit SHA (not `@v1.2.2`). Keep `name: Release` so repos with `docker.yml` (`workflow_run: workflows: [Release]`) stay wired, and register `release.yml` (the **calling** filename, not the reusable workflow) on npmjs.com for Trusted Publishing:

```yaml
name: Release

on:
  push:
    tags: ['v*']
  workflow_dispatch:

concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: false

permissions: {}

jobs:
  release:
    permissions:
      contents: write # create GitHub Release and upload release assets
      id-token: write # npm Trusted Publishing and GitHub build provenance OIDC
      attestations: write # publish GitHub artifact provenance attestations
    uses: BiteFoundry/.github/.github/workflows/reusable-rust-release.yml@c7301e4ef25c59f1fcb85a585321a4db51f67552 # v1.2.2
    with:
      binary: my-app
      release-summary: 'Prebuilt binaries for Windows, macOS, and Linux.'
```

- **Defaults & key knobs**: `lto-windows: thin`, `lto-linux: thin`, `lto-macos: fat` (omit all three to use defaults; applied via `CARGO_PROFILE_RELEASE_LTO` without editing `Cargo.toml`). The release **`build`** cache uses key `${{ matrix.target }}-lto-${{ matrix.lto }}` and saves only on `refs/tags/v*` or the default branch (non-default branch runs do not save; `reusable-rust-ci.yml`'s cache does not set `save-if`). `macos-deployment-target: "11.0"`, `linux-libc: gnu`, `glibc-version: "2.28"`, `use-cargo-auditable: true`, `run-ci: true` (`reusable-rust-ci.yml@v1.0.0`), `workspace: false`, `check-no-default-features: true`, `ci-profile: ci`, `post-check: sync-version`. Use single quotes for `release-summary` without backslash-escaped backticks.
- **`gnu` vs `musl`**: keep `linux-libc: gnu` for existing BiteFoundry apps (their `build-npm.mjs` rejects `musl` targets and most platform manifests specify `glibc`). Select `musl` only when the repo's `build-npm.mjs` target map and platform manifests support `musl`, or `publish-npm: false`.
- **Special-case inputs**:
  - `alias-binary`: both Windows targets include `<alias>.exe` inside `.zip`; raw `<alias>.exe` (with `<binary>.exe` and `LICENSE`) is staged **only for `x86_64-pc-windows-msvc` when `include-raw-windows-exe: true`**. Unix adds symlink `<alias> -> <binary>` inside `.tar.gz`; Linux x64 AlmaLinux 8 smoke runs it.
  - `cargo-package` (`-p` added only when non-empty), `package-prefix`, `root-npm-dir`, `copy-readme-to-root-npm`, `macos-x64-runner`. Workspace example (`google`): `binary: gdocs`, `cargo-package: gdocs-cli`, `root-npm-dir: npm/gdocs`, `copy-readme-to-root-npm: true`. Prefix mismatch example (`obsidian`): `binary: bitefoundry-obsidian`, `package-prefix: obsidian`. `binary: atlassian` also runs `ATLASSIAN_PERSONA=confluence` in AlmaLinux 8 smoke.
- **Tooling & runtimes**: Actions run on Node 24 (`upload-artifact@v7.0.2`, `download-artifact@v8.0.2`, `action-gh-release@v3.0.6`). `build` sets up Node `22`; `publish` sets up Node `24` (requires npm `>= 11.5.1`). Linux builds download official Zig `0.13.0` (verified with the SHA-256 pinned in `reusable-rust-release.yml`) and invoke `cargo-zigbuild` for both `gnu` and `musl`.

### Required repository files & scripts (`v1.2.2`)

| File / Script | When `reusable-rust-release.yml` requires it |
| --- | --- |
| `${root-npm-dir}/package.json` (`version`) | Always — even when `publish-npm: false` (read in `build` pre-check and archive naming) |
| `Cargo.lock`, `LICENSE` (repo root), `rust-toolchain.toml` | Always (`--locked` builds, archive packaging, `rustup toolchain install --no-self-update`) |
| `[profile.ci]` in `Cargo.toml` | When `run-ci: true` and `ci-profile: ci` (default) |
| `scripts/sync-version.mjs --check` | `ci` (`post-check: sync-version`), non-Windows `build` (`run-sync-version: true`), `publish` (`run-sync-version: true`) |
| `scripts/verify-glibc.mjs --self-test` | All OS `build` and `publish` when `linux-libc: gnu` and `run-verify-glibc: true` |
| `scripts/verify-glibc.mjs <bin> --max <ver>` | Linux `build` when `linux-libc: gnu` and `run-verify-glibc: true` |
| `scripts/build-npm.mjs --target <triple>` | `build` when `publish-npm: true` (including branch dry runs) |
| `tests/npm-launcher.test.mjs` | `publish`: mandatory when `package-prefix` (or `binary`) is `obsidian` or `workstack`; run if present for others |
| Root `package.json` `bin` & `files` (`bin/*.js`, `scripts/postinstall.mjs`) | `publish`: checked to exist as regular files |
| `release-notes/vX.Y.Z.md` | Optional; appended to generated release body if present |

### Branch dry run vs `refs/tags/v*` publishing

- **Branch `workflow_dispatch` only (dry run)**: runs `ci` (if enabled), 6-target `build`, pre-build version/GLIBC self-test (tag-match check does **not** run on branches), smoke tests, and uploads `binary-*` (plus `npm-*` when `publish-npm: true`, 5-day retention). `publish` and `release` are skipped.
- **Any run on `refs/tags/v*` (tag `push` OR `workflow_dispatch` targeting a `v*` tag)**: runs `publish` (gated by `publish-npm: true`) and `release` (gated by `publish-release: true`) in parallel once `build` succeeds and `ci` succeeds or is skipped — `download-artifact@v8.0.2` merge, `copy-readme-to-root-npm`, `tests/npm-launcher.test.mjs`, `npm publish "./${dir}" --provenance --access public` (platform + root; `./` prevents npm 11/12 from parsing relative paths as GitHub repo specs; already-published versions are skipped; up to 4 attempts total, max 3 retries, sleeps 10/20/30/40 s after failures), `SHA256SUMS.txt`, `attest-build-provenance@v4.2.2`, and `action-gh-release@v3.0.6`.
- **Downstream & post-release**: repos with `docker.yml` `workflow_run` run Docker jobs only when the upstream `Release` event was `push` (not `workflow_dispatch`). After a real tag release, `homebrew-tap` syncs on its scheduled workflow (`0 */6 * * *` or manual `workflow_dispatch` in `homebrew-tap/.github/workflows/sync-formulae.yml`), while `bitefoundry-site` catalog updates (`app.js`/`index.html` and deploy) are manual.
- **After pushing `release.yml` changes**: check both `ci.yml` and `audit.yml` on the pushed commit. For canary comparisons, record per-target `cache hit/miss`, `binary-*` upload artifact size (outer ZIP bytes, not raw exe size), and build job duration; do not treat warm vs cold duration deltas as LTO-only effects.

## 4. Local Hybrid Pipeline (Core Rules)

Keep machine-specific hosts, tool paths, and key locations in an **untracked** local config (`%LOCALAPPDATA%/<App>/release-hosts.json` or `~/.config/<app>/release-hosts.json`). The playbook's `bitefoundry.release-hosts.v1` is an example schema — match the schema your target app's loader requires (e.g. StackBite's `release_local.py` requires `stackbite.release-hosts.v1`). Serialize only lanes sharing one host build slot (`macos-arm64` → `macos-x86_64`); overlap the other four. Full diagram and schema: [Playbook §4](https://github.com/BiteFoundry/.github/blob/main/docs/six-platform-release-playbook.md#4-local-hybrid-pipeline-approach-b).

Apply these seven rules (details in [Playbook §5](https://github.com/BiteFoundry/.github/blob/main/docs/six-platform-release-playbook.md#5-seven-speed--correctness-lessons-learned)):

1. **Fixed dedicated build checkout** (`git fetch && git reset --hard <sha>` inside the dedicated build checkout only — never an active dev checkout): per-version folders alter `--remap-path-prefix` in `CARGO_ENCODED_RUSTFLAGS` and force cold rebuilds.
2. **Complete lane cache key**: hash role, target, `rustc -Vv`, `cargo -V`, sysroot, `RUSTC`, normalized `CARGO_ENCODED_RUSTFLAGS`, `CARGO_INCREMENTAL`, `CARGO_PROFILE_RELEASE_LTO`, C compiler, linker SHA-256, `clang` SHA-256, `SDKROOT`/`SDKSettings.json`, `MACOSX_DEPLOYMENT_TARGET`, and case-normalized MSVC vars (`VCToolsVersion`, `WindowsSDKVersion`). Exclude commit, version, and `SOURCE_DATE_EPOCH`.
3. **Never trust mtimes across `rsync`/tar**: read and remove `<lane>.source.json` **before** running Cargo. When `HEAD^{tree}` changed, run selective `cargo clean --release --locked --package ...` (changed local crates + transitive `normal`/`build` reverse dependents via `cargo metadata`) **only** if the prior record is valid and both shared workspace inputs and the local package set are unchanged; otherwise clean **all** local packages in that lane. Rewrite `<lane>.source.json` only after **both** lanes pass all checks.
4. **Per-OS LTO**: `thin` on Windows/Linux (cuts single-threaded `fat` tail), `fat` on macOS (avoids archive bloat). Keep LTO in the cache key.
5. **Single batch cross-verifier**: send cross-built artifacts once to `--target-verifier` (ABI + SHA-256 + `--build-info`); run Rosetta 2 packaging/QA with `--allow-translated`.
6. **Win11 ARM64 QEMU/HVF VM**: omit `swtpm` (`HV_BAD_ARGUMENT` under HVF), install with `BypassTPMCheck=1`, attach disk with `discard=unmap,detect-zeroes=unmap`, and shut down any VM started by the run on **both** success and failure paths (confirm `pgrep -f qemu-system-aarch64` returns nothing).
7. **Dependency-closed QA sharding**: Union-Find over shared `lane`/`needs` edges before LPT-packing so prerequisite chains do not duplicate across shards.

## 5. High-Hit OS & Tooling Gotchas

- **macOS `/var` and `/tmp` symlinks**: resolve to `/private/var` and `/private/tmp`; strict symlink-rejecting path checks fail on `tempfile.mkdtemp()` unless `.resolve()` is called.
- **macOS toolchain**: export `SDKROOT="$(xcrun --show-sdk-path)"` (needed by `libsqlite3-sys`), raise `ulimit -n 4096`, use Python `3.12+` (system 3.9 lacks `tomllib`), and never expand empty Bash 3.2 arrays under `set -u` (`"${arr[@]}"` fails; keep the command name inside the array).
- **Clean env isolation**: set `CARGO_INCREMENTAL=0`, `RUSTUP_AUTO_INSTALL=0`, `PYTHONUTF8=1`, `PYTHONDONTWRITEBYTECODE=1`, unset `RUSTC_WRAPPER` during 2-lane reproducibility builds, and strip parent-session routing env vars (e.g. `STACKBITE_*`). Set `TERM=xterm-256color` when running TUI border/layout tests in non-interactive shells.
- **Windows line endings**: with `core.autocrlf=true`, `git diff` normalizes CRLF and hides CR bytes. Check raw bytes or `git ls-files --eol` (not `git diff` or `Select-String -Pattern '\r\n'`). Do not bulk-rewrite JSON files; follow each repo's `scripts/sync-version.mjs --check`. Commit shell installers (`install.sh`) as LF with mode `100755`.
- **Cache quota & capacity**: GitHub Actions caps repo caches at 10 GiB by default; adding `*-lto-thin` alongside `*-lto-fat` can evict older keys. Do not assume an identical cache key guarantees a cache hit across runs.

More gotchas: [Playbook §6](https://github.com/BiteFoundry/.github/blob/main/docs/six-platform-release-playbook.md#6-os--tooling-gotchas-checklist).

## 6. Security, Hygiene & Stop Rules

- **Key custody, signing & privacy**: private signing keys never leave the signing workstation; remote hosts hold `.pub` only and return unsigned archives + `.awaiting-signature.json`. Before signing, verify `version`, `platform`, `commit`, and archive `SHA-256` against `.awaiting-signature.json`, then verify the emitted signature against the public key. Keep private IPs, SSH aliases, local usernames, and key paths out of Git.
- **Public repos**: following GitHub's security guidance, do not attach self-hosted runners to public repositories.
- **Workflow security**: follow `workflow-security.yml` (`actionlint`, `pinact`, `zizmor --persona pedantic --min-severity low`) — top-level `permissions: {}`, inline comments on write permissions, 40-char SHA pins with `# vX.Y.Z`, `persist-credentials: false`, and `env:` bindings instead of `${{ ... }}` inside `run:` ([Playbook §9](https://github.com/BiteFoundry/.github/blob/main/docs/six-platform-release-playbook.md#9-security--workflow-security-compliance)).
- **Closeout & zero-residue cleanup**: use the 3-tier layout (Tier 0 shared `rustup`/`CARGO_HOME`/VM; Tier 1 LRU-bounded per-app lanes; Tier 2 ephemeral per-run scratch deleted in `finally`/`trap EXIT`, never left until the next run). Tag Podman containers with `--rm --label org.bitefoundry.ephemeral=true` and prune only that label or dangling images — never run `podman system prune -a`. Before deleting obsolete release outputs, apply the exact-path, active-process/in-use, and latest-baseline retention rules in [Playbook §7](https://github.com/BiteFoundry/.github/blob/main/docs/six-platform-release-playbook.md#7-release-cadence-separation--closeout-hygiene) (same-volume `_trash/` → purge); storage floors and hygiene checks live in [Playbook §8](https://github.com/BiteFoundry/.github/blob/main/docs/six-platform-release-playbook.md#8-multi-product-hygiene--zero-residue-rules-shared-local-hosts).
- **Explicit skip/stop rules**:
  - Do not mint dummy `v*` tags or npm publishes to test CI.
  - Do not force-move a published tag; fix forward with a new patch tag.
  - Do not auto-fallback from a local host/VM outage to GitHub Actions or paid runners; stop and report.
  - Do not bump a `BiteFoundry/.github` tag for docs-only commits.
  - For shared workflow/LTO changes, dispatch dry-run canaries only on apps representing the changed paths (e.g. a workspace app and a large mixed-profile app) alongside `ci.yml` and `audit.yml` on every updated repo.
