---
paths:
  - "**/*.rs"
  - "**/Cargo.toml"
  - "Cargo.lock"
---

# Rust code rules

Applies to all Rust code. Project structure and boundaries: `AGENTS.md`.
Threads, async tasks and shutdown: `.claude/rules/concurrency.md`.

## Types and ownership

- Make invalid states unrepresentable: enums for alternatives, newtypes for
  identifiers and units, private fields with a validating constructor.
- Parse input once at the boundary into a domain type; inner code receives
  valid values and does not check again.
- Borrow in parameters (`&str`, `&[T]`, `&Path`); take ownership only to store
  or consume. Return owned values unless a borrow is natural.
- A `clone()` is fine when it keeps the code simple. Don't add lifetimes,
  `Rc<RefCell<_>>` or `unsafe` to avoid a cheap one, and don't clone only to
  silence the borrow checker: check who should own the value.
- Match enums of this project exhaustively, without a `_` arm, so a new variant
  is a compile error where it matters.
- Prefer iterators and combinators when they read better than a loop.

## Errors

- Expected failures return `Result`. Libraries and domain modules define error
  enums that callers can match on; binaries may collect them in one opaque
  error with context at the top level.
- Propagate with `?` and add context where the caller could not guess it.
- `unwrap()` is for tests. In production code use `expect("why this holds")`
  only for an invariant that the code itself guarantees. Never on input, I/O or
  locks shared with code that may panic without a reason written next to it.
- Panics are bugs, not control flow. Don't discard a `Result` with `let _ =`
  without a comment that says why.
- Index with `get` when the position comes from input. Watch arithmetic:
  integers wrap silently in release builds; use `checked_*` or `saturating_*`.

## Modules and API

- Start private; expose with `pub(crate)`, then `pub`. `lib.rs` is the public API
  and re-exports what callers need; `main.rs` stays thin.
- Public items carry `///` docs, with `# Errors` and `# Panics` when they apply
  and an example for pure functions (it runs as a test).
- Derive `Debug` on public types, except where it would print secrets
  (`.claude/rules/security.md`).
- Traits mark a boundary with more than one implementation or a test double.
  Prefer an enum or a function parameter otherwise. Generics for hot or
  type-preserving code, `dyn Trait` where one level of indirection is simpler.
- Macros only when functions, generics and derives cannot do the job.
- Comments explain non-obvious decisions, not what the code does.

## Unsafe

- `unsafe_code = "deny"` is set in `Cargo.toml`. Lifting it needs approval, and
  applies to one small module with a safe API: `#![allow(unsafe_code)]` there,
  a `// SAFETY:` comment on every block, and tests that also run under Miri.

## Logging

- `tracing` (or `log`) with fields over interpolated text in services:
  `info!(order_id = %id, "order placed")`. `println!` is program output only.
- Redact personal data and secrets at every level.

## Configuration

- Read the environment once at startup into a typed struct, validate it and
  fail with a message that names the variable. Pass the struct or its parts as
  arguments; no `std::env::var` in other modules and no mutable globals.
- `env!` and `option_env!` are resolved at compile time and end up in the
  binary: never for settings or secrets.

## Dependencies

- Check the standard library and `Cargo.toml` before adding a crate
  (`.claude/docs/libraries.md`). Justify each addition, enable only the features
  needed and prefer rustls to OpenSSL.
- In a workspace, share versions through `[workspace.dependencies]`.
- `Cargo.lock` is versioned. Update dependencies in their own change.
- Features are additive: enabling one never removes behavior.
- Silence a Clippy lint with `#[expect(clippy::name, reason = "...")]` on the
  smallest item, never for the whole crate.
