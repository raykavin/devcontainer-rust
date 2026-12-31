---
paths:
  - "tests/**"
  - "crates/*/tests/**"
  - "benches/**"
  - "crates/*/benches/**"
---

# Testing rules

Unit tests live next to the code, so read this file before writing one in `src/`.

## Commands

- `make check` runs formatting, compilation, Clippy, tests, documentation and
  the dependency audit. During development: `cargo test name_filter`,
  `cargo test -p crate`, `cargo test --lib`, `cargo test --test file`.
- If a step can't run (tool missing, no network), say so in the report.
  Never remove, `#[ignore]` or weaken a test to make validation pass.

## Placement

- Unit tests: `#[cfg(test)] mod tests` in the same file; they may use private
  items.
- Integration tests: `tests/*.rs`, public API only. Each file is a separate
  binary: group related cases, and share helpers in `tests/common/mod.rs`.
- Binaries: run them with `env!("CARGO_BIN_EXE_<name>")`, or keep `main.rs` thin
  and test the library.
- Doctests for pure public functions.

## Style

- Names state the behavior they protect, not the implementation.
- One behavior per test. A loop over cases needs a message that names the case.
- Assert the exact error variant (`assert!(matches!(...))`), not only `is_err()`.
- `unwrap` and `expect` are fine in tests. Return `Result` when it reads better.
- Tests run in parallel threads: no shared files, ports, environment variables
  or current directory. Use a unique temporary directory and port 0.

## Async and concurrent code

- Synchronize with channels and join handles, never with sleeps. Pause the clock
  for timers (`.claude/docs/concurrency-patterns.md`).
- Test the pure state directly; test the task for its API, cancellation and
  shutdown.

## Test doubles, in order of preference

1. Real collaborators and pure functions.
2. A small hand-written type implementing the trait, passed as an argument
   (`.claude/commands/add-mock.md`).
3. `mockall`, when the project already uses it. Adding it needs approval.

## Required tests by change type

- HTTP endpoint: unauthorized or forbidden, success, invalid input, missing
  resource when applicable.
- Interface: render, main actions, a rejected action, and an error state.
- Domain function: happy path and at least one error variant.
- Task or worker: API behavior, cancellation, and what happens on failure.
- Parser or decoder of external input: malformed, truncated and oversized input
  returns an error without a panic.
- Schema change: migrations apply cleanly on an empty database.

## Coverage

- No minimum threshold unless a task asks for one. `make coverage` measures unit
  and integration tests; doctests are not included on stable Rust.
