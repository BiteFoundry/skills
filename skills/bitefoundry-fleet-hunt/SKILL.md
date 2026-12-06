---
name: bitefoundry-fleet-hunt
description: Sweep a confirmed bug, bad pattern, or bitefoundry-kit bypass across all BiteFoundry product repositories in parallel, then filter false positives before reporting. Use immediately after finding a real bug in one BiteFoundry app ("다른 앱에도 있는지 확인해줘", "전 앱 점검", "fleet sweep", "variant hunt") so the same defect does not linger across sibling products.
---

# BiteFoundry Fleet Variant & Kit-Drift Hunter

When 1 bug turns up in 1 BiteFoundry app (`obsidian`, `teams`, `outlook`, etc.), sibling apps routinely harbor the exact copy or a close cousin. This skill pairs with `variant-analysis` and `fp-check` to sweep the entire BiteFoundry fleet automatically without manual per-app inspection.

## When to Use

- Immediately after confirming a real bug or UX defect in any BiteFoundry app or in `bitefoundry-kit`.
- Before a coordinated release wave to check whether apps bypassed a shared `bitefoundry-kit` crate or drifted in CI/npm/CLI/TUI conventions.
- Do not use for initial open-ended discovery with no concrete bug or invariant in hand (use `find-bugs`, `bitefoundry-contract-audit`, or `bitefoundry-dogfood` first).

## Fleet Discovery (Never Rely Only on a Stale List)

Discover active sibling repositories dynamically from the workspace parent (typically `../<repo>`):
- Include `bitefoundry-kit` plus every sibling repo whose `Cargo.toml`, `package.json`, or `AGENTS.md` belongs to BiteFoundry (`@bitefoundry/*`, `bitefoundry-*`, or `RTT` when applicable).
- Read `bitefoundry-kit/CATALOG.md` first whenever the bug touches TUI chrome, mouse/drag, HTML/Markdown rendering, HTTP/retry, SQLite, auth, daemon, or MCP.

## Five-Step Fleet Sweep

### 1. Define the Root-Cause Invariant & Search Ladder
State **why** the seed bug happens as a broken invariant (not just a symbol name). Prepare:
- **Exact seed**: matches the original bug line (verify it hits the seed repo first!).
- **Variant seeds (1–2 generalized axes)**: catch renamed helpers, sibling widgets/modals, older local copies of `bitefoundry-kit` code, or platform packaging drift (e.g., `package.json` `libc`, `doctor` RW vs RO).

### 2. Check `bitefoundry-kit` Ownership First
Before checking apps, answer:
- Does `bitefoundry-kit` already provide the fix/helper? (If yes, hunt both **outdated kit pin** AND **local copy-paste bypasses** such as bare `reqwest::Client::new()`, unvalidated `open::that(&url)`, ignored `bitefoundry-tui-preview` outcomes, or unwired `config.toml` keys like `extra_ca_pem`.)
- Should the fix be lifted into `bitefoundry-kit` once instead of patched N times?

### 3. Parallel Read-Only Fleet Fan-Out
Fan out parallel read-only subagents (or Stackbite workers) across all discovered repos (1–3 repos per worker). Every worker must report for each repo:
- Exact matches AND structural variants (`file:line` + surrounding context)
- Any local reimplementation bypassing `bitefoundry-kit`
- Explicit **`SAFE` with proof** (cite the line/guard that prevents the bug) or **`N/A`** (feature does not exist in this app)

### 4. Independent False-Positive Gate (`fp-check` Discipline)
Never trust raw grep counts or unverified worker claims. For every candidate marked `Affected` or `Variant`:
- Verify directly from the cited `file:line` that no upstream guard, feature flag, or different caller constraint already neutralizes the bug.
- Drop or downgrade unconfirmed candidates; mark unchecked repos `Unverified`.

### 5. Emit the Fleet Impact Matrix & Fix Order

Always return a compact matrix + recommended fix order:

| Repo | Status | Evidence (`file:line`) | Fix Location |
|---|---|---|---|
| `bitefoundry-kit` | Root / OK | `crates/...` | Fix first (if shared) |
| `obsidian` | Seed | `src/...:123` | App or kit bump |
| `teams` | Variant | `src/...:45` | App |
| `notion` | Safe | `src/...:88` (uses helper) | None |

Conclude with:
1. **Fix order**: `bitefoundry-kit` bump first (if shared) → parallel per-app patches.
2. **Regression guard**: The single unit test, `proptest` property, or `bitefoundry-dogfood` check that prevents the whole fleet from regressing.
