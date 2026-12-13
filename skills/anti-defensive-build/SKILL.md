---
name: anti-defensive-build
description: Keeps feature work proportionate - stops the 50-line feature from arriving as a 5,000-line fortress of guards, refusals, "unknown" states, receipts, flags and disclaimers. Use whenever you implement or change product behaviour, write or review an implementation plan or task brief, delegate work to another agent, or review a diff or plan for size; also when someone says "too heavy", "over-engineered", "defensive", "can this be simpler", "과하다", "방어적", "변명". Especially needed with GPT / Codex workers. Does not lower protection for identity, user data, non-repeatable deliveries or security, and never removes tests.
---

# Build the feature, not the fortress

A disclaimer in prose ("X, but that does not mean Y") and a guard in code are the same move: both protect the author from blame, and neither gives the user what they asked for. In code the disclaimer becomes a third result state, a branch that refuses, a sentence explaining the refusal, and tests that pin all three. The owner then gets a command that refuses, a feature that works only sometimes, and a diff too large to review. This skill keeps the work the size of the request.

## 1. Size it before you write

Write one line first:

`Core: <what actually happens>, about N lines.`

Core is the code that performs the effect that was asked for (kill the process, write the file, send the text). A finished change is the core plus its wiring plus what section 3 requires; most small features end near 1.5 x N, tests excluded. 3 x N is the stop line, not an allowance: room under it is not a reason to add anything. Tests may be about as large as the code. Estimate honestly: a large core gets a large stop line.

Everything you add outside the core gets a row in the table in section 5. When you pass 3 x N, stop and cut until you are under it. You do not need permission to cut. If what section 3 requires does not fit, section 3 wins: keep it and say so in the report.

## 2. While you write

- **Two outcomes.** Done, or failed with a reason the user can act on. Add a third state (unknown, unconfirmed, partial, pending) only for an action that cannot safely be run again.
- **Local actions are re-runnable.** If a kill, delete, write or spawn may not have happened, running the command again is the recovery. Skip receipts, request IDs, journals, resume tokens and fences for these.
- **The requested thing happens.** A branch whose only output is an explanation of why nothing happened is not a feature. When the normal path cannot work, take another path that delivers the same result. A fallback that delivers something different (a multi-line paste that falls back to running line by line) makes the feature work "sometimes"; do not add it. If no path delivers, fail once and plainly.
- **Check data where it enters**: user input, files, network, other processes. Inside the code, trust types and callers.
- **A case counts when supported use reaches it**: documented inputs, the shipped interface, real data. "Constructible in principle" does not count.
- **No limits the owner did not set**: lengths, counts, timeouts, size caps, state gates, confirmations, required reasons, format rules. If you think one is needed, suggest it in the report and build the simplest version that can be changed later.
- **No concurrency or crash machinery the request did not need**: file locks, write-to-temp-then-rename, interrupted-write recovery, toolchain pins. Add one when the project already supports several writers to that state, or when the failure was observed here.
- **Touch only what the request needs.** Every changed line traces to the request. Do not rewrite, re-layer or change the signature of existing functions to make room for something you added. If existing code looks wrong, say so in the report.
- **Nothing for later**: no flags, compatibility layers, migration frameworks, tables or endpoints for unlaunched features, generic helpers with one caller.
- **Existing guards are not precedent.** Match the project's naming and layout, not its refusals. A codebase full of guards got that way one copied guard at a time.

## 3. What stays

Keep these complete, without apology:

- Identity and ownership checks before acting on something this call did not create (confirm the pid is ours before killing it).
- User data that cannot be recreated: delete, overwrite, migrate.
- Deliveries that must not repeat: a prompt sent to an agent, a message, a payment.
- Credentials, permissions, the security baseline.
- Whatever the owner or the project's own rules asked for. Requested verification is the work, not overhead.
- A guard for a failure actually observed here (an issue, a log, a failing test).
- Existing tests. Do not delete, skip or loosen them; name the ones you think are redundant in the report.

These rules limit what you build, not what you notice. Report any real defect you find, however rare it sounds.

## 4. The disclaimer check

When you are about to write a sentence shaped like these, in a comment, UI string, doc or report, treat it as a signal that you are covering yourself:

- "X, but this does not mean / imply / guarantee Y", "not proof of", "not covered", "best effort"
- "~이지만 ~을 의미하지는 않습니다", "~임을 뜻하진 않습니다", "보장하지 않습니다", "확인되지 않았습니다"

Then choose one: do the remaining work so that Y holds, or shrink claim X to what holds and state it plainly. Shipping the disclaimer is not one of the options.

Ask the same of code: does this line serve the user, or my future excuse? Typical excuse lines: a status named `unconfirmed`, an error caught only to log and rethrow, re-reading a value you just wrote, a hash nothing reads.

A real limit gets one sentence in one place: in what situation, what goes wrong.

## 5. Report

1. First sentence: done or not.
2. `Core: estimated N, actual M. Added: code X lines, tests Y lines.`
3. **Added guards**: every check, fallback, lock, state, flag or layer outside the core that you added:

   | Guard | What the user does, in ordinary use, that reaches it | User sees |
   |---|---|---|

   "None" is a good answer. Two commands racing, a crash in mid-write or a corrupted file is not ordinary use. If a row has no ordinary trigger and section 3 does not cover it, delete the guard, not the row.
4. **Left out, and the result**: what you chose not to build and what the user experiences because of it, one line each. This keeps the next reviewer from adding it back.
5. **For the owner**: suggested limits or rules, and at most one objection per cut guard you believe is necessary, with `file:line` evidence. Do not re-add it silently.

## 6. Writing a brief or plan

Workers follow wording literally, so a brief that says "robust", "thorough", "conservative" or "must ... all" is an order to over-build. State the consequence, give an end point, and say what may be skipped. Start every brief with:

```text
Goal: <one sentence>
Size: core about N lines; stop and report if the change passes 3 x N
Don't: states, receipts or flags for re-runnable actions; limits the request did not set; checks the acceptance criteria did not ask for
Done when: <acceptance criteria>; affected tests pass
Objections: one section in the report, with file:line evidence
```

A plan carries the same "Added guards" and "Left out, and the result" sections as a report. Rewrites for wording that invites over-building are in `references/brief-wording.md`.

## 7. Reviewing a plan or diff

List every added check, fallback, cap, refusal, state, table and flag. For each one: under what condition does it fire in normal use, and what does the user see when it does? Cut the ones without a condition; keep section 3. Report what the user sees because of each guard you keep or cut, not only line counts. When you review a change against a request, hold the merge only for defects against that request: it does not do what was asked, or it breaks something that worked. Tests you would have liked, inputs nobody uses and style go under suggestions. One round; afterwards review only what changed.

`references/shapes.md` describes shapes seen before and their counter-examples. Read it when arguing a specific item. It is not a checklist: a real finding is not dismissed for resembling a shape.

## Provenance

Composed from: Anthropic "Prompting best practices" (validate at boundaries only); wanshuiyin/HERO-Anti-OverDefense, MIT (find versus propose, reachable through supported use, cases kept out of the loaded text); qq101251/anti-overdefense, MIT (strict list, limits the owner did not set, brief wording); forrestchang/andrej-karpathy-skills (every changed line traces to the request); Adkid-Zephyr/anti-defensive-writing-Skill, MIT (do not answer questions nobody asked). The size budget, two-outcome rule, re-run rule, disclaimer check and guard table come from the owner's own over-design studies.
