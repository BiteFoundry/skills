# Shapes seen before

Read this when arguing a specific item in a plan or diff. Do not load it into every session: an agent carrying a catalogue of "this is over-defense" starts dismissing real findings that rhyme with it.

Each shape: what was asked, what was built, what the user saw, what proportionate looks like. Observed in a Rust codebase of about one million lines.

## Over-built

**S1. Exactly-once machinery around a re-runnable local action.**
Asked: stop the running processes. Built: a request ID, a receipt, a resume token, an install-wide fence and about twenty "unknown" outcomes around a kill that is a few hundred lines. User saw: after an interrupted stop, every new start was refused until `stop --resume ID`. Proportionate: kill, report, and let the user run stop again.

**S2. Uncertain, therefore never again.**
Asked: restore sessions after a reboot. Built: an attempt marked `unknown` or `failed` is not retried in that boot; a second close after a lost response is refused permanently. User saw: sessions that did not come back and no way to ask again. Proportionate: retry is the default for anything local.

**S3. A fallback that delivers something else.**
Asked: paste multi-line text. Built: when the fast path was unsure, the text was sent line by line, so each line ran as its own command. User saw: paste that works sometimes. Proportionate: one path that delivers the paste, or a plain failure.

**S4. A refusal that explains itself.**
Asked: make the command work in case K. Built: a clearer message for why it does not work in case K. User saw: the same refusal, better worded. Proportionate: the command does what was asked through another path.

**S5. Proving identity to yourself.**
Asked: ordinary single-user, single-machine commands. Built: the same host comparison measured 6 to 25 times in one command, by nine different functions. User saw: latency and extra failure states. Proportionate: decide once on entry and pass the answer down.

**S6. The same guard repeated down the call chain.**
Built: one admission check called more than ten times on a first-run path. Proportionate: check where data enters.

**S7. Compatibility with something retired.**
Built: byte-for-byte reproduction of a predecessor's output and thousands of lines of fixtures for it, after the predecessor was removed. Proportionate: none; delete with the predecessor.

**S8. A sentence table.**
Built: about twenty-five distinct result sentences for one command, most of them shades of "could not confirm". User saw: messages they could not act on. Proportionate: done, or failed and what to do next.

## Looks similar, and stays

**K1. Identity before a destructive act.** Checking pid plus start time before killing: a reused pid kills someone else's process.

**K2. Verifying what came from outside.** Signature and digest of a downloaded update.

**K3. Duplicate protection for a delivery that cannot be undone.** A work prompt sent to an agent: sending it twice makes the agent do the job twice. Here a request ID and a receipt are the feature.

**K4. A guard for a failure that already happened.** A read-back added after a release actually shipped a stale launcher.

The test that separates the two lists: can the user simply run it again, and what do they see when the guard fires?
