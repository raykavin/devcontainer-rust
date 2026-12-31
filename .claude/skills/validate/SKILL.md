---
name: validate
description: Runs this repository's definition-of-done checks (formatting, compilation and Clippy with warnings as errors, tests, documentation, dependency audit) and reports the results honestly. Use before declaring any code change complete, or when asked to check, verify or validate the code.
---

# Validate a change

Run each step from the repository root, in order, as separate commands so a
failure is attributable. Continue after a failure only when the remaining
steps still give useful signal. `make check` runs them all and stops at the
first failure.

1. `make format-check`
2. `make compile`
3. `make lint`
4. `make test`
5. `make doc`
6. `make security` (needs network access for the advisory database)
7. If `Cargo.toml`, a build script, startup or shutdown changed:
   `make release`, then start the binary once and stop it with SIGTERM.

For orchestration changes also run `make ai-test` and, with Claude Code
installed, `make ai-test-cli` in the repository root.
Report those offline checks separately from authenticated model runs.

## Rules

- Reuse successful checks only if the exact command, scope and relevant
  inputs are unchanged and results are available. Editor or plugin
  diagnostics are not substitutes for required checks.
- A step that can't run (tool missing, no network to fetch crates, no
  database) is reported as **not run** with the reason; never as passed.
- Never delete, `#[ignore]` or weaken a test, add `#[allow]` or a `deny.toml` exception
  to get a green result. Fix the cause, or report the failure.
- Fix only failures caused by the current change. Pre-existing failures are
  reported separately, not fixed silently.
- An intermittent test failure is a failure: repeat it
  (`cargo test <name>` in a loop, `-- --test-threads=1` to compare) and find the race.

## Report format

```
Validation
- format-check    ok | failed (<summary>) | not run (<reason>)
- compile         ...
- lint            ...
- test            ... (<n> tests, failures: <names>)
- doc             ...
- security        ...
- release         ... | n/a
```

Then list any remaining definition-of-done items from `AGENTS.md` that are
not satisfied (missing tests, docs, approvals).
