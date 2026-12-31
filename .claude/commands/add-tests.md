---
description: Add or complete tests for a module, file or function following the repository's testing rules, then run them.
argument-hint: "<module, file or function>"
disable-model-invocation: true
---

# Add tests

Target: $ARGUMENTS

1. Read `.claude/rules/testing.md` and the target code. Identify the behavior
   worth protecting: happy path, business errors, edge cases, the required
   cases for endpoints and interfaces, and cancellation or shutdown for tasks.
2. Check the existing tests and `tests/common/`; reuse their helpers and style.
3. Write tests:
   - unit tests in `#[cfg(test)] mod tests` of the same file, integration tests of
     the public API in `tests/`, doctests for pure public functions;
   - names that state the behavior, and assertions on the exact error variant;
   - channels and join handles for synchronization, never sleeps;
   - test doubles in the rule's order of preference
     (`.claude/commands/add-mock.md`).
4. Run `cargo test <filter>` until green. If threads or tasks are involved, repeat
   it 20 times: `for i in $(seq 20); do cargo test -q <filter> || break; done`.
5. Don't change production code to make it testable without asking. If the
   code is hard to test, report why and propose the refactor.
6. Report the cases covered, the cases deliberately left out and why, and
   the command output summary.
