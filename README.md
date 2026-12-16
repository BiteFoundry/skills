# BiteFoundry Skills

Agent skills for proportionate engineering (`anti-defensive-build`), QA, dogfooding, contract auditing, and cross-repo variant hunting — built for coding agents and the [BiteFoundry](https://github.com/BiteFoundry) Rust terminal & MCP suite.

## Included Skills

| Skill | Path | Purpose |
|---|---|---|
| `anti-defensive-build` | [`skills/anti-defensive-build/SKILL.md`](skills/anti-defensive-build/SKILL.md) | Keeps feature work proportionate — stops a 50-line feature from arriving as a 5,000-line fortress of guards, refusals, "unknown" states, receipts, flags, and disclaimers while preserving security, user-data, and non-repeatable delivery protections. Includes [`references/brief-wording.md`](skills/anti-defensive-build/references/brief-wording.md) and [`references/shapes.md`](skills/anti-defensive-build/references/shapes.md). |
| `bitefoundry-dogfood` | [`skills/bitefoundry-dogfood/SKILL.md`](skills/bitefoundry-dogfood/SKILL.md) | Black-box TUI/CLI/MCP dogfooding through `tmux` + stdio MCP using 4 human personas and 1 AI agent persona. Includes [`scripts/tui.sh`](skills/bitefoundry-dogfood/scripts/tui.sh) and [`scripts/mcp_call.py`](skills/bitefoundry-dogfood/scripts/mcp_call.py). |
| `bitefoundry-contract-audit` | [`skills/bitefoundry-contract-audit/SKILL.md`](skills/bitefoundry-contract-audit/SKILL.md) | Audits Rust CLI/TUI/MCP/daemon apps for silent error swallowing on write paths, non-idempotent HTTP retries, and external API contract mismatches against official upstream specs. |
| `bitefoundry-fleet-hunt` | [`skills/bitefoundry-fleet-hunt/SKILL.md`](skills/bitefoundry-fleet-hunt/SKILL.md) | Sweeps a confirmed bug, bad pattern, or `bitefoundry-kit` bypass across all sibling BiteFoundry product repositories in parallel with independent false-positive verification. |
| `six-platform-rust-release` | [`skills/six-platform-rust-release/SKILL.md`](skills/six-platform-rust-release/SKILL.md) | Builds, tests, and releases Rust apps across six platforms via `BiteFoundry/.github` `reusable-rust-release.yml` (Cloud CI, npm Trusted Publishing) or the two-host local hybrid pipeline (Approach B). |

## Install

### Via `skills` CLI (recommended)

```bash
npx skills add BiteFoundry/skills
```

Or install a single skill:

```bash
npx skills add BiteFoundry/skills --skill anti-defensive-build
npx skills add BiteFoundry/skills --skill bitefoundry-dogfood
npx skills add BiteFoundry/skills --skill bitefoundry-contract-audit
npx skills add BiteFoundry/skills --skill bitefoundry-fleet-hunt
npx skills add BiteFoundry/skills --skill six-platform-rust-release
```

### Manual Copy

Copy any folder under `skills/` into your agent's skills directory:

| Agent / CLI | Directory |
|---|---|
| Shared Agents | `~/.agents/skills/` |
| Claude Code | `~/.claude/skills/` |
| Codex | `~/.codex/skills/` |
| Gemini / Antigravity | `~/.gemini/skills/` |
| Cursor | `~/.cursor/skills/` |
| OpenCode | `~/.config/opencode/skills/` |

## Requirements (`bitefoundry-dogfood`)

- `tmux` 3.0+ (Linux / macOS / WSL)
- `python3` (standard library only)
- `bash` or `zsh`

## License

[MIT](LICENSE)
