---
name: bitefoundry-dogfood
description: Use a BiteFoundry terminal app (or any TUI/CLI with an MCP server) the way real users would, and report what gets in their way. Drives the app through tmux as four human personas plus an AI agent persona, counts the steps a newcomer needs to reach a first useful result, and returns up to 10 issues with screen evidence. Use before a release, after a feature wave, when someone asks "써봐", "사용자 입장에서 테스트", "도그푸딩", "dogfood", "first-run test", "UX 점검", or wants to know whether a new user would keep using an app.
---

# Dogfood: use it like a user, report what got in the way

You are testing as a user, not as a developer. The owner never reads the code, so your report is how they see the product. A finding counts when a real user, in ordinary use, would hit it and feel it.

## Ground rules

- **Do not read the app's source code.** Use only what a user has: the installed README or npm page (`package.json` metadata is fine), `--help`, the screen, the hint bar, error messages. Work from an empty folder outside any repository (`cd "$(mktemp -d)"`) with the installed app. If you need the code to understand something, a user would not understand it either; that is a finding.
- **Start from a fresh install**: install the way the README says, and run commands through `run_fresh` or `tui_start`, which give the app an empty home and none of your shell's environment (no API keys leak in). If the brief authorizes an already-signed-in test workspace in the real home, inspect the sign-in screen in an empty home first, then use `tui_start_real` for the signed-in jobs.
- **Writes only on the test account.** Before anything that sends, posts, changes or deletes, check `whoami` (or the account shown on screen) against the test workspace named in the brief. If the brief names none, or they differ, do only read-only flows and list the write jobs under "Not tested".
- **Keep captures out of the repository** (in the empty folder), and do not capture a screen while an API key is visible in plain text. Authenticate the way the brief says (for example an environment variable from a key file), never by pasting a key on screen. Redact personal emails if sharing captures outside.

## Setup

Always reference the helper scripts via absolute `$SKILL_DIR` so `cd "$WORK"` never breaks script paths:

```bash
SKILL_DIR=/path/to/bitefoundry-dogfood
. "$SKILL_DIR/scripts/tui.sh"
WORK=$(mktemp -d); cd "$WORK"; FRESH="$WORK/home"
tui_start dog 120 40 "$FRESH" "<app> <args>"
tui_wait dog "<text you expect on the first screen>" 15
tui_save dog out/01-first-screen
```

Helpers in `tui.sh`: `tui_send` (literal text; newline presses Enter), `tui_paste` (bracketed paste), `tui_key` (`Enter`, `Escape`, `C-c`, `Down`), `tui_click <s col row>`, `tui_wheel <s up|down col row [n]>`, `tui_drag <s c1 r1 c2 r2 [steps]>`, `tui_drag_scroll <s c1 r1 c2 r2 up|down [n]>` (all SGR 1006 1-based coords), `tui_wait` (plain text), `tui_resize`, `tui_save` (`.txt` + `.ansi`), `tui_check_ascii`, `tui_check_no_color`, `tui_stop`. When the app exits, the window shows `[exit N]`. Save a capture for every step you mention in the report.

For the agent persona: `run_fresh "$FRESH" python3 "$SKILL_DIR/scripts/mcp_call.py" --cmd "<app> mcp" --list` prints tools, argument summaries, read-only/write/destructive counts, and schema size; `--describe <tool>` prints one full schema; `--call <tool> --args '<json>' --out out/resp.json` reports `content` vs `structuredContent` sizes separately and saves the full payload.

## Tasks

Take the 3 jobs a user installs this app for from the brief. If the brief has none, take them from the README quick start and the first screen's hint bar.

## Personas

| Persona | What they do | Record |
|---|---|---|
| **Newcomer** | All 3 jobs, following only the README and the screen (if already signed in, start counting from the post-login main screen). 1 intentional action = 1 step. Gives up on a job after two failed attempts at the same step. Also scroll the sidebar with `tui_wheel` while the main/detail pane has focus, and after any write or state-toggle action (save, mark read/unread, send, archive) confirm visible state/status feedback (silent no-op is a bug). | Per job: done or not, steps to the first useful result, wasted steps, where they gave up, silent/missing state feedback |
| **Skeptic** | One pass, no jobs: what is sent where, where tokens and caches are stored, what permissions it asks for, how to sign out and delete local data. Check whether the README has a Security & Privacy section and whether any links are broken relative paths (which 404 on npm). | Questions the app and README leave unanswered, broken npm README links |
| **Small terminal** | Main screens at 120x40, then `tui_resize` to 60x20 (smallest supported size) and send 1 key immediately (if screen only recovers after a keypress, the app missed `SIGWINCH`). **Hint & affordance click sweep**: click every visible header/footer keycap pill and status badge at 120x40 with `tui_click` (plus try the advertised keys, especially plain `,` Settings and narrow pane switches) — an unclickable visible hint (e.g. `T Theme`) or a dead-end button that opens nothing/unrelated content (e.g. `[H: HTML]` on plain text) is a finding. Test `NO_COLOR=1` with `tui_check_no_color` (color SGR codes fail; bold/reverse are fine) and the ASCII / `--no-nerd-fonts` flag with `tui_check_ascii`. | Cut-off text, overlapping panes, unclickable or dead-end hints, resize redraw bugs, `NO_COLOR`/ASCII leaks |
| **Breaker** | One mistake scenario per job: wrong keys, `Esc` repeatedly, empty input, a long URL or paragraph, a multi-line paste (`tui_paste`), `Ctrl+C` mid-edit, **quitting within 0.1s right after a save/edit** and reopening, wheeling over clickable rows in the detail pane. **Drag-select & scroll check**: on a readable/scrollable pane, run `tui_drag` across 2–3 lines and capture `.ansi` immediately after release (highlight must stay visible until `Ctrl+C`/`y` or `Esc`, not vanish on mouse-up), then run `tui_drag_scroll` down/up across a long body and verify copy/selection does not clip scrolled lines. If the app renders Markdown/HTML or uses a local SQLite cache in `$FRESH`: (a) test rich + messy content (`#`/`##`/`###` headings, CJK punctuation bold like `**한글**(괄호)` and `**굵게**,`, unclosed `<!--`, inline `<b>`/`<div>`, `- [x]` checklist, empty-alt `![](url)`) comparing **read view vs edit/raw view** (raw `##`/`**` leaking in read mode when edit renders or vice versa is a bug); (b) zero the first 4 KiB of the cache `.db` (`dd if=/dev/zero ... conv=notrunc`), run `<app> doctor` and a read command/TUI launch. | Crashes, lost/silently-dropped edits, drag-highlight disappearing or clipping offscreen text, raw markdown/CJK rendering glitches, blanked body text, wrong pane scrolled, broken corrupt-cache recovery |
| **Agent** | All 3 jobs through the `--json` CLI and the MCP server only, with no TUI. Verify `structuredContent` is present (and a JSON object) on `tools/call`; if write tools exist, test `<app> mcp --read-only` (write tools hidden/rejected) and `--max-output-chars <N>` (truncates cleanly to valid JSON). | Calls that missed on the first try, actionable errors, `--json` free of ANSI/spinners, exit codes, `structuredContent` & safety flag results |

Out of scope: screen readers, sizes below 60x20, Windows-only apps (use `windows-desktop-e2e` for Windows native GUI apps).

## What to record for each issue

- Persona and job
- Steps from a known screen, short enough to repeat
- Expected, and what the user actually sees (quote the screen)
- Capture file(s)
- Severity: **blocker** (cannot finish the job), **major** (finishes with real pain or a workaround), **minor** (noticeable, does not slow them down)

Up to 10 issues, strongest first. Fewer is fine; never pad the list. Ideas for new features go in their own short list. A screen problem that tmux itself might cause (redraw, glyph width, images) gets the note "confirm in a real terminal".

## Report

Return the full report text in your reply if the harness stops you from writing files.

1. First sentence: would a new user keep using this after the first session, and why.
2. Summary table, one row per issue: rank, severity, one-line problem, persona, confirm with real users (yes/no).
3. Newcomer result per job: done or not, steps, wasted steps or where they gave up.
4. Issues in detail, in the format above.
5. Skeptic, Small terminal & Interaction summary: unanswered privacy/storage/link checks; 60x20/resize/`NO_COLOR`/ASCII; hint-click sweep; drag-select persistence & scroll-select; Read-vs-Edit/CJK rendering pass or fail.
6. What worked well: up to 3 lines, so nobody "fixes" it.
7. Agent persona: tool count (read/write/destructive) and schema size, largest response (`content` vs `structuredContent`), `--read-only`/`--max-output-chars` results, calls that missed on the first try, `--json` output and exit codes, and any job it could not finish.
8. Not tested: only flows you could not run, one line each.

These are simulated users. Mark the 2-3 findings most worth confirming with real users; do not hedge the rest.
