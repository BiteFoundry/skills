---
name: bitefoundry-contract-audit
description: Audit Rust CLI/TUI/MCP/daemon apps for silent error swallowing on write paths, non-idempotent HTTP retries, and external API contract mismatches against official specs (Microsoft Graph, Linear, Notion, Atlassian, Google Docs). Use after implementing API mutations, before releases, or when an action appears to do nothing in real use despite passing unit tests.
---

# BiteFoundry Silent-Failure & External API Contract Audit

Catch the exact class of bugs that local HTTP mocks and unit tests miss: **discarded write errors** (`let _ =`, `.ok()`), **unsafe retries on mutations**, and **request payloads that violate the real upstream API schema**.

## When to Use

- Before releasing any BiteFoundry app or after adding/modifying external API writes, sync jobs, daemon tasks, or TUI mutation shortcuts.
- When a user action (mark read, save, reply, delete, sync) appears to do nothing or fails silently in production while tests pass.
- Do not use for pure style review or pure offline data-structure logic with no I/O boundary.

## Audit Workflow

### 1. Hunt Silent Error Swallowing on Write / State-Change Paths

Scan all non-test `.rs` files for discarded errors across HTTP, Graph/REST, SQLite, filesystem, clipboard, and background task boundaries:

```powershell
# PowerShell / ripgrep seeds (exclude tests and target)
rg -n "let _\s*=" src/
rg -n "\.ok\(\)\s*;" src/
rg -n "Err\(_\)\s*=>\s*\{\s*\}" src/
rg -n "unwrap_or_default\(\)" src/
rg -n "tokio::spawn" src/
```

For every hit, classify:
- **BUG (Report)**: Discards errors from a user-initiated write, external API call, auth/token refresh, cache commit, or state toggle (`mark_read`, `save`, `send`, `patch`, `delete`, `sync`) without surfacing status feedback or structured logging.
- **FP (Skip)**: Deliberate best-effort drops where failure cannot mislead the user (e.g., `let _ = shutdown_tx.send(())` during teardown, channel receiver already dropped on exit, optional terminal bell).

### 2. Verify External API Contracts & Local Persistence Boundaries (Not Local Mocks)

Local `wiremock` / `httpmock` tests only prove the code matches *its own assumptions*.

For every **changed or high-risk external mutation endpoint** (`POST`, `PUT`, `PATCH`, `DELETE`, GraphQL mutation):

1. Extract the exact URL template, HTTP method, headers, JSON body fields, and expected status codes (`200` vs `202` vs `204`) from source.
2. Cross-check against the **official API documentation** (Microsoft Graph, Linear, Notion, Atlassian, Google Workspace, etc.):
   - Are all **required body/header/query fields** and exact value formats present? (e.g., Graph `markChatReadForUser` requires `user.tenantId`; Graph `setReaction` requires Unicode emoji, not `"like"`; Drive `files.update` requires `removeParents` alongside `addParents`; Notion limits single-request nesting to 2 levels and requires `is_toggleable: true` on heading parents.)
   - **OAuth scope vs. API version**: Do default requested scopes actually authorize every called endpoint and API version? (e.g., Confluence Cloud v2 requires granular scopes, not classic v1 scopes; Graph `getPresencesByUserId` requires `Presence.Read.All`; Drive `drive.file` fails comments on pre-existing docs.)
   - Does the endpoint exist for all item kinds shown in the UI, and are size/limit thresholds routed through upload sessions or chunking (e.g., Graph >3 MB inline attachments, Notion >100 blocks)?
   - Does the response parser handle **`204 No Content`** / empty body, GraphQL HTTP 200 **`success: false`**, and surface `4xx`/`403`/`429` errors cleanly?
3. For **local filesystem, SQLite, daemon, and shared-crate write paths**:
   - Check symlink escapes (`safe_vault_path` vs atomic writers that follow symlinks), path/ID URL-encoding before interpolation (`group_id`/`site_id`), and whether daemon and CLI/TUI/MCP open the **exact same** SQLite DB path/scope.
   - Check for bypassed shared helpers (`reqwest::Client::new()` skipping corporate CA/timeouts, raw `open::that()` without `http://`/`https://` scheme validation, parsed `config.toml` keys never wired to runtime).
4. Mark any contract you could not verify against official docs as **Unverified** — never assume a passing mock equals API compliance.

### 3. Check Retry, Idempotency, Draft Retention & Error-Surfacing Boundaries

- **Non-idempotent retries & 401 refresh coupling**: Verify `POST` / stateful `PUT` (`Content-Range` upload chunks, `If-Match` conditional writes) / `DELETE` are NOT blindly retried on `500`/`502`/`503`/`504` or timeouts (duplicate sends/issues/pages/comments or false `412`/`416`/`404`). Conversely, ensure disabling 5xx/redirect retry does not accidentally disable safe `401 Unauthorized` token-refresh retry.
- **TUI / CLI / MCP parity & draft retention**:
  - In TUI: does a failed write show a visible status/error toast, roll back optimistic UI state, and **preserve modal/editor draft input** instead of discarding it when closing modals before the async call? Do quit/shutdown paths await or persist in-flight edits before dropping the Tokio runtime?
  - In CLI `--json`: does failure return non-zero exit code with clean JSON/stderr (never `exit 0` + empty `[]` on total auth/network failure)?
  - In MCP: does failure return `isError: true` with an actionable message, and are write tools blocked under `--read-only` (including profile-level read-only flags)?

## Output Format

Lead with a one-line verdict (`CLEAN`, `ISSUES FOUND`, or `PARTIAL — unverified contracts`). List confirmed findings highest-severity first (never pad):

- **Severity**: `Blocker` / `High` / `Medium`
- **Location**: `path/to/file.rs:line`
- **Class**: `Silent Error` | `API Contract Mismatch` | `Unsafe Retry` | `Missing Rollback/Feedback`
- **Evidence**: Exact code snippet + official API requirement or failing path
- **User Impact**: What the user actually experiences
- **Smallest Fix**: Minimal code change + regression test to add

List any external endpoints whose official spec could not be verified under **Unverified Contracts**. Do not edit code unless the user asks you to fix findings.
