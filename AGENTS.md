# AGENTS.md

Shared instructions for every AI coding agent working in this repository
(Claude Code, Codex, Cursor, Copilot, ...). Claude Code imports this file from
`CLAUDE.md`; other agents read it directly. Keep tool-specific guidance out of
this file.

## Purpose

Template for Rust projects: services and APIs, workers, event processors,
distributed systems, AI agent platforms, CLIs, libraries and workspaces with
several crates. It provides a single dev container, project commands, a
production image and agent instructions, and does not choose a framework, async
runtime, database or architecture. A real project is created by cloning the
template, running `make init` on the host and `make new` in the container;
confirm its business purpose in `README.md` before acting.

**Template status.** The repository ships only a Hello World starter
(`Cargo.toml`, `src/`, `tests/`). `make new` replaces it while its files are
unchanged. When you edit the starter in the template itself, update
`scripts/sh/starter.sha256`. To turn the template into a real project, follow
`.claude/skills/bootstrap-project/SKILL.md`.

## Stack

Rust 1.101 by default (other versions through `make init-project`), edition 2024 ·
Cargo · rustfmt · Clippy · rust-analyzer · cargo-deny · cargo-llvm-cov ·
CodeLLDB · Debian slim production image · VS Code dev container (Debian, fish
shell). Everything else is a project decision.

## Structure and boundaries

`make new` creates the standard Cargo layout. These are defaults for new code;
follow the structure the project already has when it differs.

| Part | Path | Responsibility |
| --- | --- | --- |
| Entry point | `src/main.rs` | Reads settings, builds dependencies, starts and stops the program. Thin. |
| Public API | `src/lib.rs` | What binaries, tests and other crates may use. |
| Domain | `src/<area>.rs` or `src/<area>/` | Types and rules of one business area. No I/O in the rules. |
| Integrations | `src/<area>/` or `src/<service>.rs` | Clients of external systems and storage; a trait when tests need a substitute. |
| Web (optional) | `src/http/` | Routes, extractors, request and response types. Translates requests to domain calls. |
| CLI (optional) | `src/cli.rs` | Argument parsing and output. |
| Interface (optional) | `frontend/`, or `templates/` and `static/` | WebAssembly or JavaScript application, or server-rendered pages. |
| Tests | `#[cfg(test)]` modules, `tests/` | Unit tests next to the code; integration tests through the public API. |
| Workspace (optional) | `crates/<crate>/` | Each crate has the layout above. |

Dependency rules:

- Rules on data are pure functions and types; I/O, time and randomness come from
  the caller.
- The domain never depends on the web framework or the database driver.
- Modules expose the minimum: private first, then `pub(crate)`, then `pub`.
- Workspace crates depend in one direction. Split a crate for a real boundary
  (separate deployment, reuse, compile time), not for code organization alone.
- Every spawned task has an owner that waits for it and a way to stop it.

## Commands

Run inside the dev container from the repository root, except `make init`,
`make build` and `make deploy`, which run on the host.

| Task | Command |
| --- | --- |
| Configure the template (host) | `make init`; one step: `make init-project`, `init-git`, `init-ai`, `init-ruflo` |
| Apply the configuration (container) | `make setup` (run on creation); one step: `make setup-git`, `setup-private`, `setup-rust`, `setup-shell` |
| Create the project | `make new [TYPE=app\|lib\|workspace] [NAME=...] [ARGS="..."]` |
| Dependencies | `make deps` · `make deps-update` |
| Compile (warnings as errors) | `make compile` |
| Format / check | `make format` · `make format-check` |
| Tests / coverage | `make test` (`ARGS="test_name"`) · `make coverage` |
| Clippy / documentation | `make lint` · `make doc` |
| Dependency audit (advisories, licenses, sources) | `make security` |
| All checks | `make check` |
| Run | `make run` (`BIN=name`, `ARGS="program arguments"`) |
| Optimized binaries / remove build artifacts | `make release` · `make clean` |
| Production image / push (host) | `make build` · `make deploy` |
| Start an AI session | `make ai` |
| Test agent orchestration offline | `make ai-test` (Node.js) |
| Test agent runtime integration | `make ai-test-cli` (Node.js, Git, Claude Code, simulated provider) |
| Repair AI tooling | `make ai-setup` |

## Agent team

Optional named sessions (`make ai-<name>`). Roles are independent of the
project type, except Vega, whose scope follows the project.

| Agent | Role | Scope |
| --- | --- | --- |
| Polaris | Tech Lead | Plans, assigns ownership, integrates, validates. |
| Sirius | Backend Engineer | Domain, async tasks, persistence, integrations, HTTP handlers, configuration. |
| Vega | Frontend Engineer | `frontend/`, templates, styles, interface text, accessibility and their tests. |
| Rigel | QA Engineer | Acceptance criteria, regressions, failure and shutdown behavior. |
| Nash | Code Reviewer | Read-only review of the integrated diff. |

**Frontend scope.** Vega edits `frontend/` (a WebAssembly crate such as Leptos,
Dioxus or Yew, or a JavaScript application), or `templates/` and `static/` when
the server renders HTML, also inside a workspace crate. Vega does not own domain
modules, persistence, async tasks or HTTP handlers. The router, `Cargo.toml`,
`package.json` and build configuration belong to the coordinator or the one
writer named in the plan. Routes, request and response types are agreed before
both writers start.

**Without a web interface** Vega works as a second backend writer for adapters,
persistence and integrations, or stays closed. The session detects an interface
by a `frontend/` or `templates/` directory; `AI_VEGA_SCOPE=frontend` or
`backend` overrides it.

## Conventions

**Implementation**
- Idiomatic Rust: types that rule out invalid states, exhaustive matches, clear
  ownership, small functions, `Result` with typed errors.
- Before writing cross-cutting code or adding a dependency, check the standard
  library and `Cargo.toml` (`.claude/docs/libraries.md`).
- Handle expected failures as values. Panics are bugs; input never causes one.
- `unsafe` is denied by the lints in `Cargo.toml`.
- Log with structured fields, not with interpolated text.

**Configuration**
- Settings are read from the environment once at startup into a typed, validated
  struct; fail fast with the variable name. New settings are documented in the
  same change.
- Real values live in the deployment environment or in gitignored files
  (`.devcontainer/.env.local`, `config/*.secret.*`).

**Security (non-negotiable)**
- Never reimplement authentication, password hashing or cryptography.
- Limit and validate untrusted input before allocating or computing with it.
- Never expose secrets in code, logs, docs, examples or responses. If you find
  a real credential anywhere, report its location without reproducing it.
- Redact personal data before logging, at any level.

**Documentation**
- Code, comments, commit messages and versioned docs in English.
- Update `README.md`, `MANUAL.md`, `///` docs and these agent
  instructions in the same change that alters what they describe.

## Rules and references

Read the rule for the area you are about to change before editing it.
Rules are short and mandatory; references hold patterns and rationale.

| Area | Rule | Reference |
| --- | --- | --- |
| Rust code, errors, logging, config, dependencies | `.claude/rules/rust.md` | `.claude/docs/libraries.md` |
| Threads, async tasks, cancellation, shutdown | `.claude/rules/concurrency.md` | `.claude/docs/concurrency-patterns.md` |
| HTTP API, frontend, templates, static assets | `.claude/rules/web.md` | `.claude/docs/web-patterns.md` |
| Queries, transactions, migrations | `.claude/rules/database.md` | `.claude/docs/database-patterns.md` |
| Auth, untrusted input, unsafe code, secrets | `.claude/rules/security.md` | — |
| Tests | `.claude/rules/testing.md` | — |
| Dockerfile, scripts, Makefile, dev container | `.claude/rules/infrastructure.md` | — |

Procedures: `.claude/skills/implement-feature/` (feature workflow),
`.claude/skills/validate/` (definition of done),
`.claude/skills/bootstrap-project/` (template → real project),
`.claude/skills/deploy/` (production image).

## Working agreement

**Sources of truth, in order:** (1) explicit requirements of the task;
(2) public contracts already implemented (public items, routes, CLI arguments, message formats, DB schema);
(3) this file and `.claude/rules/`; (4) `.claude/docs/`; (5) conventions in
the existing code; (6) general engineering practice. If two sources at the
same level conflict, stop and ask.

**Before coding:** read `README.md`, look for an equivalent implementation in
the repository and in the standard library, and identify which module or
crate the change belongs to.
Make the smallest coherent change; report unrelated improvements instead of
making them.

**Delegation:** Keep routine changes direct. For parallel work assign exact
disjoint paths, check the baseline of each isolated checkout and inspect
all changes before integrating. Hand off accepted results in dependency
order. The coordinator remains responsible for combined validation. Run
`make ai-test` when changing orchestration behavior and distinguish offline
tests from provider calls.

**Definition of done:**
1. `make check` passes (format, compile, Clippy, tests, documentation, dependency audit). If
   a step cannot run, say so explicitly; never claim it passed.
2. New or changed behavior has tests (see `.claude/rules/testing.md`).
3. Public contracts are preserved, or the break was explicitly approved.
4. Documentation is updated.
5. The final report states what changed, why, and how it was validated.

**Ask for explicit approval before:**
- Incompatible API changes (response format, removed/renamed fields, HTTP verbs).
- Changing the authentication/authorization mechanism.
- Migrations that drop/rename columns or tables, or `ALTER` tables with real data.
- Deleting relevant files or modules.
- Changing framework, async runtime, database or structural technology.
- High-impact dependencies (web framework, database, message broker).
- Allowing `unsafe` code, or adding a license or exception to `deny.toml`.
- Splitting or merging crates, or publishing one.
- Changes to the production build/deploy pipeline.
- Removing tests or reducing coverage.
- Broad changes outside the requested scope.

**Never:**
- Invent requirements or architectural decisions.
- Reimplement something the standard library or a present dependency provides.
- Skip hooks (`--no-verify`) or disable lints or tests to make a task pass.
- Delete the persistent caches `~/.cargo` (crates, credentials) or `~/.claude` (Claude Code credentials, settings and plugins).
